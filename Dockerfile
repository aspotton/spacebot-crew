# Spacebot Crew Docker Image
# Inherits from spacebot:latest and includes custom skills

FROM spacebot:latest

# Set working directory
WORKDIR /app

# Install Node.js/npm for Oh-My-OpenAgent, then install both tools in correct order
# 1. Install opencode binary first
# 2. Install oh-my-opencode via npm
# 3. Initialize oh-my-opencode (requires opencode to be installed first)
RUN apt-get update -qq && \
    apt-get install -y -qq nodejs npm curl && \
    curl -fsSL https://github.com/anomalyco/opencode/releases/download/v1.3.13/opencode-linux-x64.tar.gz | tar -xzf - -C /usr/local/bin && \
    chmod +x /usr/local/bin/opencode && \
    npm install -g oh-my-opencode && \
    oh-my-opencode install --no-tui --claude=no --openai=no --gemini=no --copilot=no && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

# Copy and make opencode debug wrapper script executable
COPY opencode-debug-wrapper.sh /usr/local/bin/opencode-debug-wrapper
RUN chmod +x /usr/local/bin/opencode-debug-wrapper

ENV PATH="/usr/local/bin:$PATH"

# Copy skills directory
COPY skills/ /app/skills/

# Copy README for reference
COPY README.md /app/

# Set environment variable for skills directory
ENV SPACEBOT_SKILLS_DIR=/app/skills

# Let the base image's entrypoint handle startup
CMD ["spacebot", "start", "--foreground"]
