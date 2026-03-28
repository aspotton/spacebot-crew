# Transcript Enrichment Skill

## Overview

The `transcript-enrich` skill is a **pre-processing tool** for meeting transcripts, designed to extract, enrich, and structure unstructured transcript data before it is ingested into Spacebot's memory system.

**Key Distinction**: This skill **does not** directly create or modify memories. Instead, it prepares enriched markdown files that the built-in ingestion loop will process.

## Purpose

Meeting transcripts often contain:
- Misspelled entity names (e.g., "postgress" instead of "PostgreSQL")
- Unstructured decisions and action items
- Entities (people, projects, technologies) that should be linked to existing memories
- Implicit context that needs explicit extraction

This skill addresses these issues by:
1. **Validating** that the input file is strictly in a `transcripts/` directory (rejects all other paths)
2. **Extracting** all entities (people, projects, businesses, acronyms, technical terms)
3. **Cross-referencing** each entity against the agent's memory
4. **Correcting** terminology using memory context
5. **Structuring** content into logical sections (decisions, action items, topics)
6. **Generating** an enrichment report documenting all corrections and resolutions

**STRICT INPUT REQUIREMENT**: The skill **MUST** reject any input file that is not located in a `transcripts/` directory within the agent's workspace.

## How It Works

### Input
- A raw transcript file (`.md`, `.txt`, `.log`) **strictly from a `transcripts/` directory** in the agent's workspace.
- **Validation**: The skill MUST verify the file path resolves to a `transcripts/` directory. If not, reject immediately with a clear error message.
- **Search Fallback**: If the provided path doesn't exist, search for the nearest `transcripts/` directory under `{workspace}/transcripts/` and report what was found.

### Processing Steps
1. **Read** the transcript and identify structure
2. **Extract** all entities (5+ types: people, projects, businesses, acronyms, technical terms)
3. **Recall** memories for each entity using specific query patterns
4. **Analyze** memory content to determine resolution status (resolved/unresolved)
5. **Correct** terminology by comparing transcript terms against memory content
6. **Extract** structured information (decisions, action items, topics, summary)
7. **Generate** enriched markdown output with YAML frontmatter and enrichment report

### Output
- An enriched markdown file in the **`ingest/` folder** (NOT `transcripts/`), ready for the built-in ingestion loop.
- **CRITICAL**: Writing to `ingest/` prevents circular ingestion. The built-in ingestion loop monitors `ingest/` and will process this file into memories, then typically delete the source file.
- The output includes:
  - YAML frontmatter with entity metadata
  - Structured markdown sections (Decisions, Action Items, Topics, Summary)
  - Full original transcript (preserved)
  - Comprehensive enrichment report (corrections, resolution status, quality metrics)

## Entity Types Supported

| Entity Type | Examples | Memory Query Patterns |
|-------------|----------|----------------------|
| **People** | Adam Johnson, Josh Williams | `"person {name}"`, `"{name} role team"` |
| **Projects** | Spacebot, revival-health | `"project {name}"`, `"{name} status"` |
| **Businesses** | Acme Corp, TechCorp | `"business {name}"`, `"{name} client"` |
| **Acronyms** | API, KPI, CI/CD, REST | `"acronym {term}"`, `"{term} full form"` |
| **Technical Terms** | PostgreSQL, Docker, Kubernetes | `"technology {term}"`, `"{term} framework"` |

## Critical Implementation Notes

### Memory Recall is NOT a Boolean Check
- The LLM must **read and analyze** the content of returned memories
- Resolution status is based on **LLM analysis** of memory content, not just whether memories exist
- Each entity must include `resolution_reasoning` explaining why it was resolved or unresolved

### Terminology Correction Logic
1. Identify terms in the transcript that may be misspelled or non-standard
2. Use `memory_recall` with the term as the query
3. **Compare** the transcript term against the **content** of returned memories
4. If a memory contains the **correct form**, **correct** the term and document:
   - Original term
   - Corrected term
   - Source memory
   - Reasoning for the correction
5. If no match found, keep the original term and mark as "unresolved"

### Ingestion Loop Interaction
- The enriched YAML frontmatter and structured sections serve as **contextual hints** for the built-in ingestion loop
- The ingestion process chunks and processes **raw text**; it does **not** parse YAML as structured data
- However, the structured format helps the ingestion LLM correctly identify and categorize decisions, action items, and facts within each chunk

## Output Format

### YAML Frontmatter (Flat Structure)
```yaml
---
type: event
title: "Meeting Title"
date: "YYYY-MM-DD"
entities:
  people:
    - name: "Adam Johnson"
      type: "person"
      role: "Project Lead"
      status: "resolved"  # or "unresolved"
      memory_query: "person Adam Johnson project lead"
      resolution_reasoning: "Found memory 'Adam Johnson - Project Lead...' matching the entity"
  projects:
    - name: "Spacebot"
      type: "project"
      status: "resolved"
      memory_query: "project Spacebot agentic system"
      resolution_reasoning: "..."
  # ... other entity types
topics: ["topic1", "topic2"]
decisions_count: 3
action_items_count: 5
enrichment_summary: "Corrected 2 terms; resolved 95% entities"
quality: "high"  # high, medium, low
---
```

### Markdown Sections
- **Meeting Summary**: Key decisions, action items table, topics discussed, executive summary
- **Full Transcript**: Original transcript content (preserved)
- **Enrichment Report**:
  - Terminology Corrections table (Original, Corrected, Source, Reasoning)
  - Entity Resolution Status (with checkmarks and explanations)
  - Memory Recall Summary (by entity type)
  - Quality Assessment (transcription quality, entity resolution, decision clarity, etc.)

## What to Avoid

❌ **Do NOT**:
- Use internal memory IDs (e.g., `mem_abc123`) - LLMs cannot access these
- Create associations directly - the ingestion loop handles this based on content
- Modify the original transcript file
- Use numeric confidence scores (use qualitative: high/medium/low)
- Skip the enrichment report section
- Create nested YAML beyond 2 levels

✅ **DO**:
- Use `memory_query` fields with original query strings
- Include `resolution_reasoning` for each entity
- Use qualitative assessments (high/medium/low, resolved/unresolved)
- Provide explicit correction source and reasoning
- Preserve the full original transcript
- Generate comprehensive enrichment reports

## Error Handling

| Error Condition | Response |
|----------------|----------|
| **Path not in transcripts/** | "Error: Input file must be located in a `transcripts/` directory. The provided path '{path}' is invalid." |
| File not found | "Error: Transcript file '{path}' not found. Please verify the file exists in the `transcripts/` directory." |
| Directory missing | "Error: No `transcripts/` directory found in the workspace. Please create `{workspace}/transcripts/` and add your transcript files there." |
| Empty file | "Transcript file is empty. Please provide a valid transcript with content." |
| Memory recall fails | "Memory recall failed for {entity}. Continuing processing with unresolved status." |
| Output directory missing | "Failed to write enriched output to {ingest_path}. Ensure the `ingest/` directory exists and has write permissions." |
| Write permission denied | "Failed to write enriched output to {path}. Ensure you have write permissions to the directory." |

## Testing

### Test Data Location
- **Sample Transcript**: `.sisyphus/test-data/transcripts/team-sync-2026-03-28.md`
- **Expected Output**: `.sisyphus/test-data/enriched/team-sync-2026-03-28-enriched.md`

### Test Scenarios
1. **Happy Path**: Valid transcript with all entities resolved
2. **Memory-Based Correction**: Transcript with misspellings that exist in memory
3. **Unresolved Entities**: Transcript with unknown entities not in memory
4. **File I/O Errors**: Non-existent file path or permission issues
5. **Complex Transcript**: Long transcript with multiple topics and decisions

### Validation Checklist
- [ ] All entity types extracted (people, projects, businesses, acronyms, technical terms)
- [ ] Memory recall performed for each entity with appropriate queries
- [ ] Resolution status based on analysis of memory content
- [ ] Terminology corrections documented with source and reasoning
- [ ] YAML frontmatter is flat and valid (no nested structures beyond 2 levels)
- [ ] All markdown sections present (Decisions, Action Items, Topics, Summary, Transcript, Enrichment Report)
- [ ] Original transcript fully preserved
- [ ] No internal memory IDs in output
- [ ] No numeric confidence scores
- [ ] Enrichment report includes corrections table, resolution status, and quality metrics

## Dependencies

- **Spacebot Memory System**: `memory_recall` and `memory_save` tools
- **File Tools**: `file_read` and `file_write`
- **Built-in Ingestion Loop**: Processes the enriched output

## Integration with Spacebot

1. **Placement**: Skill file located at `.agents/skills/transcript-enrich/SKILL.md`
2. **Activation**: Skill is automatically loaded when referenced in agent configuration
3. **Execution**: Worker receives the skill instructions and executes the workflow
4. **Output**: Enriched files are written to the `ingest/` folder
5. **Follow-up**: Built-in ingestion loop automatically processes the enriched files

## Example Usage

### Correct Usage
```
/transcript-enrich ./transcripts/meeting-2026-03-28.md
```
**Result**: ✅ File validated (in `transcripts/`), processing begins.

### Incorrect Usage Examples
```
/transcript-enrich ./ingest/meeting-2026-03-28.md
```
**Result**: ❌ **REJECTED** with error: "Error: Input file must be located in a `transcripts/` directory. The provided path './ingest/meeting-2026-03-28.md' is invalid."

```
/transcript-enrich ./docs/meeting-2026-03-28.md
```
**Result**: ❌ **REJECTED** with error: "Error: Input file must be located in a `transcripts/` directory. The provided path './docs/meeting-2026-03-28.md' is invalid."

### Expected Result (for valid input)
- Enriched file created at: **`./ingest/meeting-2026-03-28-enriched.md`** (NOT in `transcripts/`)
- All entities extracted and cross-referenced
- Terminology corrected based on memory
- Comprehensive enrichment report generated
- File automatically picked up by the built-in ingestion loop for memory creation

## Maintenance Notes

- **Skill Format**: Compatible with Spacebot's skill loading system and skills.sh registry
- **Updates**: Modify `SKILL.md` to update instructions; no code changes required
- **Testing**: Use the test data in `.sisyphus/test-data/` for validation
- **Documentation**: Keep this `AGENTS.md` file updated with any workflow changes

## Related Documentation

- Spacebot Memory System: `docs/memory.md`
- Ingestion Loop: `src/agent/ingestion.rs`
- Skill System: `src/skills.rs`
- Memory Types: `src/memory/types.rs`
