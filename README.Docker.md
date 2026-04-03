# Docker Setup Guide

This guide explains how to use Docker with Spacebot Crew for consistent, reproducible deployments.

## Quick Start

### 1. Build the Docker image

```bash
docker-compose build
```

### 2. Start the container

```bash
docker-compose up -d
```

The `-d` flag runs the container in detached mode (background).

### 3. Stop the container

```bash
docker-compose down
```

## File Structure

```
spacebot-crew/
├── Dockerfile              # Builds the Spacebot image with skills baked in
├── docker-compose.yml      # Defines services, volumes, and networks
├── README.Docker.md        # This documentation
└── skills/                 # Custom skills directory
    └── transcript-enrich/
```

### Dockerfile

The Dockerfile:
- Uses `spacebot:latest` as the base image
- Copies skills into `/app/skills/`
- Sets `SPACEBOT_SKILLS_DIR` environment variable
- Defaults to running the `spacebot` command

### docker-compose.yml

The compose file defines:
- Main spacebot service with volume mounts
- Optional PostgreSQL service (commented out)
- Optional Redis service (commented out)
- Network configuration for inter-service communication

## Volume Mounts

Docker volumes persist data outside the container:

| Container Path | Host Path | Purpose |
|----------------|-----------|---------|
| `/data` | `/home/adam/.spacebot` | Spacebot data directory (memories, logs, etc.) |
| `/app/skills` | `./skills` | Read-only mount of custom skills |

### Why Volume Mounts Matter

- **Data Persistence**: Your Spacebot memories and configurations survive container removal
- **Development Flexibility**: Edit skills on your host without rebuilding the image
- **Separation of Concerns**: Skills are baked into the image, data stays external

## Environment Variables

| Variable | Value | Purpose |
|----------|-------|---------|
| `SPACEBOT_SKILLS_DIR` | `/app/skills` | Tells Spacebot where to find skills |
| `SPACEBOT_DATA_DIR` | `/data` | Tells Spacebot where to store data |

## Adding PostgreSQL

To add PostgreSQL for database-backed features:

1. Uncomment the `postgres` service in `docker-compose.yml`
2. Uncomment the `volumes` section at the bottom
3. Run `docker-compose up -d`

The PostgreSQL service will be available at:
- Host: `localhost:5432`
- Inside Docker network: `postgres:5432`
- Database: `spacebot`
- Username: `spacebot`
- Password: `spacebot_password`

## Adding Redis

To add Redis for caching or pub/sub:

1. Uncomment the `redis` service in `docker-compose.yml`
2. Run `docker-compose up -d`

Redis will be available:
- Inside Docker network: `redis:6379`

## Development Workflow

### Rebuild After Skill Changes

If you modify skills in the `skills/` directory:

```bash
# Stop the container
docker-compose down

# Rebuild the image with new skills
docker-compose build

# Start again
docker-compose up -d
```

Note: Since skills are mounted as a volume (`./skills:/app/skills:ro`), you may not need to rebuild for skill changes. The read-only mount (`:ro`) ensures consistency.

### Interactive Shell Access

Debug or inspect the running container:

```bash
docker-compose exec spacebot /bin/bash
```

Once inside, you can:
- Inspect files: `ls /app/skills`
- Check Spacebot logs: `cat /data/logs/*.log`
- Run Spacebot commands manually

### View Logs

```bash
# All logs
docker-compose logs -f

# Just the spacebot service
docker-compose logs -f spacebot
```

## Troubleshooting

### Container Won't Start

Check if the base `spacebot:latest` image exists:

```bash
docker images | grep spacebot
```

If missing, pull it first:

```bash
docker pull spacebot:latest
```

### Permission Issues

If you get permission errors on the data directory:

```bash
# Ensure host directory exists and has correct permissions
mkdir -p /home/adam/.spacebot
chmod 755 /home/adam/.spacebot
```

### Container Running but Not Working

Check container status and logs:

```bash
# Check if container is running
docker-compose ps

# View recent logs
docker-compose logs --tail=50
```

### Reset Everything

Start fresh (warning: this removes container data, but volumes persist):

```bash
docker-compose down
docker-compose build --no-cache
docker-compose up -d
```

To also remove volumes (destroys persistent data):

```bash
docker-compose down -v
```

### Port Conflicts

If another service uses the same ports, modify `docker-compose.yml`:

```yaml
ports:
  - "8080:8080"  # Change host port if needed
```

## Architecture Overview

```
┌─────────────────┐
│  Host Machine   │
│                 │
│  ~/.spacebot/   │ ← Volume mount → /data (container)
│  skills/        │ ← Volume mount → /app/skills (container)
└────────┬────────┘
         │
         ▼
┌─────────────────┐     ┌─────────────┐
│  spacebot-crew  │────▶│  postgres   │ (optional)
│  (container)    │────▶│  redis      │ (optional)
└─────────────────┘     └─────────────┘
```

## Notes

### Skills: Baked vs Mounted

This setup uses a hybrid approach:

1. **Baked into Image**: Skills are copied into the Docker image during build
2. **Mounted as Volume**: The `./skills` directory is also mounted at runtime

The volume mount takes precedence, so:
- Development: Edit skills on host, changes reflect immediately (read-only mount)
- Production: Rebuild image to bake in skill updates

### Why Two PostgreSQL and Redis Examples?

PostgreSQL and Redis are commented out because:
- Spacebot may not need them yet
- Keeps the setup simple for basic use
- Easy to enable when needed

### Network Isolation

The `spacebot-network` isolates containers from your host network:
- Services communicate via service names (`postgres`, `redis`)
- External access requires explicit port mapping

## Common Commands Reference

| Command | Description |
|---------|-------------|
| `docker-compose build` | Build/rebuild the image |
| `docker-compose up -d` | Start containers in background |
| `docker-compose down` | Stop containers |
| `docker-compose ps` | List running containers |
| `docker-compose logs -f` | Follow logs |
| `docker-compose exec spacebot /bin/bash` | Interactive shell |
| `docker-compose down -v` | Remove volumes (destructive) |

## Next Steps

- Explore the [main README](README.md) for Spacebot Crew features
- Check out the [transcript-enrich skill](skills/transcript-enrich/SKILL.md)
- Configure your environment variables for production use
