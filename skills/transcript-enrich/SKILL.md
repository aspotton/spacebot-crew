---
name: transcript-enrich
description: Pre-process and enrich meeting transcripts by extracting and cross-referencing all entities against memory, correcting terminology, and structuring content for optimal memory ingestion.
homepage: https://github.com/spacedriveapp/spacebot
---

# Transcript Enrichment Skill

## When to Use

Use this skill **ONLY** when:
- You have a raw transcript file located **strictly within a `transcripts/` directory** in the agent's workspace (e.g., `./transcripts/meeting-2026-03-28.md`).
- The transcript contains entities (people, projects, businesses, acronyms, technical terms) that should be cross-referenced with existing memories.
- You want to correct terminology or spelling using memory context.
- You need to extract structured information (decisions, action items, topics) from unstructured transcript text.
- You want to create a comprehensive enrichment report documenting all corrections and entity resolutions.

**STRICT INPUT REQUIREMENT**:
- **Input Path Must**: Resolve to a file inside a `transcripts/` directory (e.g., `{workspace}/transcripts/...`).
- **Reject Immediately**: If the provided path is NOT in a `transcripts/` directory, reject the request with a clear error message. Do NOT attempt to process files from other directories.
- **Search Fallback**: If the provided path doesn't exist, search for the nearest `transcripts/` directory under the workspace and report what was found.

**Important**: This skill is a **pre-processing** step. It prepares transcripts for Spacebot's built-in ingestion loop, which handles the actual memory persistence. Do NOT use this skill to directly create or modify memories.

## How to Execute

### Step 1: Validate and Read the Transcript

**CRITICAL PATH VALIDATION RULES**:
1. **Input Restriction**: The transcript file **MUST** be located in a `transcripts/` directory within the agent's workspace.
   - **Valid paths**: `./transcripts/meeting.md`, `/workspace/transcripts/file.txt`, `./transcripts/subfolder/file.md`
   - **Invalid paths**: `./ingest/file.md`, `./docs/meeting.md`, `/any/other/path.md`
   - **Action**: If the provided path does NOT resolve to a `transcripts/` directory, **REJECT** the request immediately with: "Error: Input file must be located in a `transcripts/` directory. The provided path '{path}' is invalid."

2. **Directory Existence Check**:
   - If the provided path does not exist, **search** for the nearest `transcripts/` directory under the agent's workspace (`{workspace}/transcripts/`).
   - If found, list the available transcript files and ask the user to select one.
   - If NOT found, report: "No `transcripts/` directory found in the workspace. Please create `{workspace}/transcripts/` and add your transcript files there."

3. **File Reading**:
   - Once a valid path in `transcripts/` is confirmed, use `file_read` to load the content.
   - Identify the file format (`.md`, `.txt`, `.log`, etc.).
   - Parse the content to understand:
     - Speaker labels and timestamps
     - Meeting metadata (date, participants, duration if available)
     - Overall structure and flow

**Error Handling**:
- **Invalid Path**: "Error: Input file must be located in a `transcripts/` directory. The provided path '{path}' is invalid."
- **File Not Found**: "Error: Transcript file '{path}' not found. Please verify the file exists in the `transcripts/` directory."
- **Directory Missing**: "Error: No `transcripts/` directory found in the workspace. Please create `{workspace}/transcripts/` and add your transcript files there."
- **Read Failure**: "Failed to read transcript at {path}. Please verify the file exists and has correct permissions."
- **Do NOT** attempt to process further if the file is unreadable or the path is invalid.

### Step 2: Extract All Entities

Identify and extract **ALL** entity types from the transcript:

#### People
- Look for speaker names, participants mentioned in the conversation
- Extract full names and any role information (e.g., "Adam, the project lead")

#### Projects
- Look for project names, initiatives, or programs mentioned
- Extract project names and any status/context (e.g., "Spacebot project is active")

#### Businesses/Organizations
- Look for company names, client names, partner organizations
- Extract business names and relationships (e.g., "Acme Corp, our client")

#### Acronyms
- Look for all-uppercase terms or terms with periods (e.g., "API", "KPI", "CI/CD")
- Extract the acronym and attempt to identify its full form from context

#### Technical Terms
- Look for technology names, frameworks, libraries, tools (e.g., "PostgreSQL", "Docker", "Kubernetes")
- Extract the term and any context about its usage

**Note**: Be comprehensive. If you see a potential entity, extract it even if you're unsure. You'll verify it in the next step.

### Step 3: Memory Recall for Each Entity

For **each** extracted entity, use `memory_recall` to search for related memories. Use these specific query patterns:

#### People Queries
```
"person {name}"
"{name} role team"
"{name} position"
```

#### Project Queries
```
"project {name}"
"{name} status"
"{name} initiative"
```

#### Business Queries
```
"business {name}"
"{name} client"
"{name} partner organization"
```

#### Acronym Queries
```
"acronym {term}"
"{term} full form"
"{term} meaning"
```

#### Technical Term Queries
```
"technology {term}"
"{term} framework library"
"{term} database tool"
```

**Critical**: After receiving memory recall results:
1. **READ** the content of returned memories carefully
2. **ANALYZE** whether the memory matches the entity you're looking for
3. **DETERMINE** resolution status:
   - **Resolved**: A memory clearly matches the entity (correct name, role, context found in memory content)
   - **Unresolved**: No matching memories or ambiguous results after analysis
4. **DOCUMENT** your reasoning for each decision

### Step 4: Terminology Correction

For each entity, check if the transcript term matches the correct form found in memories:

1. **Compare** the transcript term against the **content** of returned memories
2. If a memory contains the **correct form** (e.g., "PostgreSQL") and the transcript has a variation (e.g., "postgress"):
   - **Correct** the term to the standard form
   - Record the correction with:
     - Original term from transcript
     - Corrected term from memory
     - Source memory (name or description)
     - Reasoning (why this is a correction)
3. If no match found, keep the original term and mark as "unresolved"

**Example Correction Logic**:
```
Transcript term: "postgress"
Memory recall query: "technology PostgreSQL database"
Memory content: "We use PostgreSQL as our primary database"
Action: Correct "postgress" to "PostgreSQL"
Source: Memory 'Database Technologies'
Reasoning: Memory contains "PostgreSQL" as the standard database term; "postgress" is a clear misspelling
```

### Step 5: Extract Structured Information

From the transcript content, extract:

#### Decisions
- Look for statements of commitment, choices made, conclusions reached
- Extract: decision statement, context/timestamp, decision maker (if known)
- Memory type: `decision`

#### Action Items
- Look for tasks assigned to specific people with due dates
- Extract: task description, owner, due date, priority (if indicated)
- Memory type: `todo`

#### Topics
- Identify main discussion themes
- Extract topic names and brief descriptions
- Memory type: `observation` or `fact`

#### Summary
- Create a concise summary of the meeting's key points
- Include: main decisions, action items, overall outcome
- Memory type: `event` or `fact`

### Step 6: Generate Enriched Output

Create an enriched markdown file with the following structure:

#### YAML Frontmatter
```yaml
---
type: event
title: "{Meeting Title}"
date: "YYYY-MM-DD"
time: "HH:MM-HH:MM"
timezone: "America/New_York"
duration_minutes: {duration}
entities:
  people:
    - name: "{name}"
      type: "person"
      role: "{role if known}"
      status: "resolved" or "unresolved"
      memory_query: "{original query used}"
      resolution_reasoning: "Explanation of why resolved/unresolved"
  projects:
    - name: "{name}"
      type: "project"
      status: "resolved" or "unresolved"
      memory_query: "{original query used}"
      resolution_reasoning: "..."
  businesses:
    - name: "{name}"
      type: "organization"
      status: "resolved" or "unresolved"
      memory_query: "{original query used}"
      resolution_reasoning: "..."
  acronyms:
    - acronym: "{acronym}"
      full_form: "{full form}"
      status: "resolved" or "unresolved"
      memory_query: "{original query used}"
      correction_applied: true or false
      correction_source: "Memory name if correction was made"
  technical_terms:
    - name: "{term}"
      type: "technology"
      status: "resolved" or "unresolved"
      memory_query: "{original query used}"
      correction_applied: true or false
      correction_source: "Memory name if correction was made"
topics:
  - "{topic1}"
  - "{topic2}"
decisions_count: {number}
action_items_count: {number}
enrichment_summary: "Brief summary of enrichment results"
quality: "high" or "medium" or "low"
---
```

#### Markdown Sections

```markdown
# Meeting Summary

**Key Decisions**
1. **{Decision statement}** ({timestamp})
   - Context: {context}
   - Decision maker: {decision maker or "Team consensus"}
   - Related entities: {related entity names}

**Action Items**
| Owner | Task | Due Date | Priority | Related Entity |
|-------|------|----------|----------|----------------|
| {owner} | {task} | {due date} | {priority} | {entity} |

**Topics Discussed**
- **{Topic}**: {description}

**Summary**
{Concise summary of the meeting}

---

# Full Transcript

{Original transcript content preserved here with speaker labels and timestamps}

---

# Enrichment Report

## Terminology Corrections
| Original | Corrected | Source | Reasoning |
|----------|-----------|--------|-----------|
| {original} | {corrected} | {source memory} | {reasoning} |

## Entity Resolution Status
- ✅ **{Name}** ({type}): Resolved - {reasoning}
- ⚠️ **{Name}** ({type}): Unresolved - {reasoning}

## Memory Recall Summary
- **People**: {X}/{Y} resolved
- **Projects**: {X}/{Y} resolved
- **Businesses**: {X}/{Y} resolved
- **Acronyms**: {X}/{Y} resolved
- **Technical Terms**: {X}/{Y} resolved
- **Overall**: {percentage}% entity resolution rate

## Quality Assessment
- **Transcription quality**: {high/medium/low} - {explanation}
- **Entity resolution**: {high/medium/low} - {explanation}
- **Decision clarity**: {clear/unclear} - {explanation}
- **Action item completeness**: {complete/incomplete} - {explanation}
- **Corrections applied**: {number} terms corrected based on memory content
```

### Step 7: Write Output File

1. **Target Directory**: Save the enriched content to the agent's **`ingest/` directory**.
   - **Path Format**: `{agent_workspace}/ingest/{original_filename}-enriched.md`
   - **CRITICAL**: Do NOT write to `transcripts/` or `transcripts/enriched/`. Writing to `transcripts/` causes circular ingestion issues.
   - **Filename**: Append `-enriched` to the original filename to distinguish it (e.g., `meeting-2026-03-28-enriched.md`).

2. Ensure the file is valid markdown with proper YAML frontmatter.
3. Verify all sections are present and populated.

**Error Handling**:
- If the output cannot be written, report: "Failed to write enriched output to {ingest_path}. Ensure the `ingest/` directory exists and has write permissions."
- Do not create partial output files.

## Important Notes

### Memory Recall is NOT a Boolean Check
- You must **read and analyze** the content of returned memories
- Resolution status is based on your analysis of memory content, not just whether memories exist
- Document your reasoning for each resolution decision

### Terminology Correction Logic
- Compare transcript terms against **memory content**, not just memory titles
- Only correct terms when you have clear evidence from memory
- Always document the source memory and reasoning for corrections

### Ingestion Loop Interaction
- The enriched format provides **contextual hints** for the built-in ingestion loop
- The ingestion process chunks and processes **raw text**, not YAML
- However, the structured format helps the ingestion LLM correctly categorize memories

### What NOT to Do
- ❌ Do NOT use internal memory IDs (e.g., `mem_abc123`) - you cannot access these
- ❌ Do NOT create associations directly - the ingestion loop handles this
- ❌ Do NOT modify the original transcript file
- ❌ Do NOT use numeric confidence scores (use high/medium/low)
- ❌ Do NOT skip the enrichment report section

## Example

### Input (Raw Transcript)
**File Location**: `transcripts/meeting-transcript-2026-03-28.md`  
**CRITICAL**: The file **MUST** be in a `transcripts/` directory. If the user provides a path outside `transcripts/`, reject it immediately.

Content:
```
[00:00] Adam: Let's start the team sync. Today we're discussing the Spacebot project.
[00:15] Adam: We decided to use postgress for the database instead of MySQL.
[00:30] Josh: Agreed. PostgreSQL will work better for our needs.
[01:00] Adam: Sarah, can you create wireframes for the new interface?
[01:15] Sarah: Sure, I'll have them done by Friday.
...
```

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

```
/transcript-enrich ./meeting-2026-03-28.md
```
**Result**: ❌ **REJECTED** with error: "Error: Input file must be located in a `transcripts/` directory. The provided path './meeting-2026-03-28.md' is invalid."

### Output (Enriched)
**File Location**: `ingest/meeting-transcript-2026-03-28-enriched.md`  
**Note**: This file is written to the `ingest/` directory, not `transcripts/`, to allow the built-in ingestion loop to process it without circular references.

```yaml
---
type: event
title: "Team Sync - March 28, 2026"
date: "2026-03-28"
time: "09:00-10:30"
timezone: "America/New_York"
duration_minutes: 90
entities:
  people:
    - name: "Adam"
      type: "person"
      role: "Project Lead"
      status: "resolved"
      memory_query: "person Adam project lead"
      resolution_reasoning: "Found memory 'Adam Johnson - Project Lead at Spacebot' matching the entity"
    - name: "Josh"
      type: "person"
      role: "Developer"
      status: "resolved"
      memory_query: "person Josh developer"
      resolution_reasoning: "Found memory 'Josh - Developer on Spacebot team' matching the entity"
    - name: "Sarah"
      type: "person"
      role: "Designer"
      status: "unresolved"
      memory_query: "person Sarah designer"
      resolution_reasoning: "No matching memories found for 'Sarah designer'; may be new contact"
  projects:
    - name: "Spacebot"
      type: "project"
      status: "resolved"
      memory_query: "project Spacebot agentic system"
      resolution_reasoning: "Found active project memory with matching description"
  technical_terms:
    - name: "postgress"
      type: "technology"
      status: "resolved"
      memory_query: "technology PostgreSQL database"
      correction_applied: true
      correction_source: "Memory 'Database Technologies' contains 'PostgreSQL'"
topics:
  - "database-selection"
  - "interface-design"
decisions_count: 1
action_items_count: 1
enrichment_summary: "Corrected 1 term (postgress→PostgreSQL); resolved 3/4 entities"
quality: "high"
---

# Meeting Summary

**Key Decisions**
1. **Use PostgreSQL for the database** (00:15)
   - Context: Discussed as better alternative to MySQL
   - Decision maker: Team consensus
   - Related entities: Spacebot (project), PostgreSQL (technology)

**Action Items**
| Owner | Task | Due Date | Priority | Related Entity |
|-------|------|----------|----------|----------------|
| Sarah | Create wireframes for new interface | 2026-03-31 | High | Spacebot |

**Topics Discussed**
- **Database Selection**: Choosing PostgreSQL over MySQL
- **Interface Design**: Creating new wireframes

**Summary**
The team discussed database selection and interface design. Key decision includes using PostgreSQL instead of MySQL. Sarah assigned to create wireframes by Friday.

---

# Full Transcript

[00:00] Adam: Let's start the team sync. Today we're discussing the Spacebot project.
[00:15] Adam: We decided to use postgress for the database instead of MySQL.
[00:30] Josh: Agreed. PostgreSQL will work better for our needs.
...

---

# Enrichment Report

## Terminology Corrections
| Original | Corrected | Source | Reasoning |
|----------|-----------|--------|-----------|
| "postgress" | "PostgreSQL" | Memory 'Database Technologies' | Memory content contains "PostgreSQL" as the standard database term; "postgress" is a clear misspelling |

## Entity Resolution Status
- ✅ **Adam** (person): Resolved - Found memory "Adam Johnson - Project Lead at Spacebot"
- ✅ **Josh** (person): Resolved - Found memory "Josh - Developer on Spacebot team"
- ⚠️ **Sarah** (person): Unresolved - No existing memory found; may be new contact
- ✅ **Spacebot** (project): Resolved - Active project memory found
- ✅ **PostgreSQL** (technology): Resolved - Corrected from "postgress" based on memory

## Memory Recall Summary
- **People**: 2/3 resolved (1 unresolved)
- **Projects**: 1/1 resolved
- **Technical Terms**: 1/1 resolved (with correction)
- **Overall**: 80% entity resolution rate

## Quality Assessment
- **Transcription quality**: High - clear speaker identification and timestamps
- **Entity resolution**: High - most entities resolved with clear reasoning
- **Decision clarity**: Clear - decision explicitly stated with context
- **Action item completeness**: Complete - task identified with owner and due date
- **Corrections applied**: 1 term corrected based on memory content
```

## Validation Checklist

Before completing, verify:
- [ ] All entity types extracted (people, projects, businesses, acronyms, technical terms)
- [ ] Memory recall performed for each entity with appropriate queries
- [ ] Resolution status based on analysis of memory content
- [ ] Terminology corrections documented with source and reasoning
- [ ] YAML frontmatter is flat and valid (no nested structures beyond 2 levels)
- [ ] All markdown sections present (Decisions, Action Items, Topics, Summary, Transcript, Enrichment Report)
- [ ] Original transcript fully preserved
- [ ] No internal memory IDs in output
- [ ] No numeric confidence scores (use qualitative assessments)
- [ ] Enrichment report includes corrections table, resolution status, and quality metrics

## Error Handling Reference

| Error Condition | Response |
|----------------|----------|
| **Path not in transcripts/** | "Error: Input file must be located in a `transcripts/` directory. The provided path '{path}' is invalid." |
| File not found | "Error: Transcript file '{path}' not found. Please verify the file exists in the `transcripts/` directory." |
| Directory missing | "Error: No `transcripts/` directory found in the workspace. Please create `{workspace}/transcripts/` and add your transcript files there." |
| Empty file | "Transcript file is empty. Please provide a valid transcript with content." |
| Memory recall fails | "Memory recall failed for {entity}. Continuing processing with unresolved status." |
| Output directory missing | "Failed to write enriched output to {ingest_path}. Ensure the `ingest/` directory exists and has write permissions." |
| Write permission denied | "Failed to write enriched output to {path}. Ensure you have write permissions to the directory." |
