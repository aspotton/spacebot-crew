# Spacebot Crew

A collection of custom skills and agents designed to extend and enhance the Spacebot agentic system.

## Overview

This repository hosts specialized skills and agents that work alongside the core Spacebot system to provide advanced capabilities like transcript enrichment, entity extraction, and memory-based knowledge synthesis.

## What is Spacebot?

**Spacebot** is a Rust-based agentic system that replaces monolithic LLM sessions with specialized, purpose-built processes. Each process has a dedicated role:

- **Channels**: User-facing conversations with personality and context
- **Branches**: Forked contexts for deep thinking and memory operations
- **Workers**: Independent processes that execute specific tasks
- **Cortex**: System-level observer that synthesizes memories and insights
- **Compactor**: Context manager that prevents context overflow

Learn more about Spacebot:
- [Official Documentation](https://github.com/spacedriveapp/spacebot)
- [Architecture Overview](https://github.com/spacedriveapp/spacebot/blob/main/README.md)

## Repository Structure

```
spacebot-crew/
├── README.md                 # This file
├── skills/
│   └── transcript-enrich/
│       ├── SKILL.md      # Skill instructions for LLMs
│       └── AGENTS.md     # Documentation for developers
└── docs/                 # Additional documentation (coming soon)
```

## Skills

### Transcript Enrichment

The `transcript-enrich` skill is a pre-processing tool for meeting transcripts that:

1. **Extracts Entities**: Identifies people, projects, businesses, acronyms, and technical terms
2. **Cross-References**: Validates entities against existing agent memories
3. **Corrects Terminology**: Fixes misspellings using memory context
4. **Structures Content**: Organizes decisions, action items, and topics
5. **Generates Reports**: Creates comprehensive enrichment documentation

**Key Features**:
- Multi-entity extraction (5+ entity types)
- Memory-based terminology correction
- Structured output with YAML frontmatter
- Comprehensive enrichment reports
- Integration with Spacebot's built-in ingestion loop

**Usage**:
```bash
# Via agent chat
/transcript-enrich ./transcripts/meeting-2026-03-28.md

# Result: Enriched file created in ./ingest/
```

**Documentation**:
- [Skill Instructions](.agents/skills/transcript-enrich/SKILL.md)
- [Developer Guide](.agents/skills/transcript-enrich/AGENTS.md)

## Installation

To use these skills with your Spacebot instance:

1. **Copy Skills**: Copy the `.agents/skills/` directory to your Spacebot agent workspace:
   ```bash
   cp -r .agents/skills/* ~/.spacebot/agents/<agent-id>/skills/
   ```

2. **Restart Spacebot**: The skills will be automatically loaded on restart.

3. **Verify**: Check that the skills are available via the agent's skill listing.

## Configuration

No additional configuration is required. The skills follow Spacebot's standard skill format and will be automatically discovered.

## Contributing

This repository is currently under development. Contributions and feedback are welcome.

## License

This project follows the same licensing as the core Spacebot project.

## Related Resources

- [Spacebot Official Repo](https://github.com/spacedriveapp/spacebot)
- [Spacebot Documentation](https://docs.spacebot.sh/)

---

*This is a community-maintained collection of skills for Spacebot. Not officially supported by the core Spacebot team.*
