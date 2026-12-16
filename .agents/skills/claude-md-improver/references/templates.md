# CLAUDE.md Templates

## Key Principles

- **Every token must earn its place**: If content doesn't save future sessions more time than it costs to read, remove it
- **Non-obvious**: Focus on patterns, gotchas, and guidance that isn't trivially discoverable from package.json or README
- **Project-specific**: Document patterns unique to this project, not generic advice
- **Current**: All info should reflect actual codebase state

---

## Recommended Sections

Use only the sections relevant to the project. Not all sections are needed.

### Non-Obvious Commands & Workflows

Document commands and workflows that aren't trivially discoverable. Do NOT list routine commands like `npm install`, `npm test`, `npm run build`, or `npm run lint` — those are in `package.json` or README and don't earn their place in the context window.

```markdown
## Non-Obvious Commands & Workflows

- `<command-with-required-flag>` — <why the flag matters>
- <cross-tool workflow or ordering requirement>
- <hook behavior or pre-push convention>
```

### Architecture

Describe the project structure so Claude understands where things live.

```markdown
## Architecture

```
<root>/
  <dir>/    # <purpose>
  <dir>/    # <purpose>
  <dir>/    # <purpose>
```
```

### Key Files

List important files that Claude should know about.

```markdown
## Key Files

- `<path>` - <purpose>
- `<path>` - <purpose>
```

### Code Style

Document project-specific coding conventions.

```markdown
## Code Style

- <convention>
- <convention>
- <preference over alternative>
```

### Environment

Document required environment variables and setup.

```markdown
## Environment

Required:
- `<VAR_NAME>` - <purpose>
- `<VAR_NAME>` - <purpose>

Setup:
- <setup step>
```

### Testing

Document non-obvious testing conventions and patterns. Skip routine test commands — those are in `package.json`.

```markdown
## Testing

- <testing convention or pattern that isn't obvious from code>
- <pitfall to avoid>
```

### Gotchas

Document non-obvious patterns, quirks, and warnings.

```markdown
## Gotchas

- <non-obvious thing that causes issues>
- <ordering dependency or prerequisite>
- <common mistake to avoid>
```

### Workflow

Document development workflow patterns.

```markdown
## Workflow

- <when to do X>
- <preferred approach for Y>
```

---

## Template: Project Root (Minimal)

```markdown
# <Project Name>

<One-line description>

## Architecture

```
<structure>
```

## Gotchas

- <gotcha>
```

---

## Template: Project Root (Comprehensive)

```markdown
# <Project Name>

<One-line description>

## Architecture

```
<structure with descriptions>
```

## Key Files

- `<path>` - <purpose>

## Non-Obvious Commands & Workflows

- <gotcha command or flag>
- <cross-tool workflow>

## Code Style

- <convention>

## Environment

- `<VAR>` - <purpose>

## Testing

- <non-obvious testing pattern>

## Gotchas

- <gotcha>
```

---

## Template: Package/Module

For packages within a monorepo or distinct modules.

```markdown
# <Package Name>

<Purpose of this package>

## Usage

```
<import/usage example>
```

## Key Exports

- `<export>` - <purpose>

## Dependencies

- `<dependency>` - <why needed>

## Notes

- <important note>
```

---

## Template: Monorepo Root

```markdown
# <Monorepo Name>

<Description>

## Start Here

- <where to begin for the most common task>

## Cross-Package Patterns

- <shared pattern>
- <generation/sync pattern>

## Non-Obvious Commands & Workflows

- <gotcha command or flag>
- <cross-tool workflow or hook behavior>
```

> ⚠️ **When SuPi is active:** Package names and paths are already visible in the first-turn code-intelligence overview; manifest facts are routine `code_orientation` output. Omit name/path tables; keep only a short package-purpose list (no paths) and human guidance.

---

## Template: SuPi-Optimized Project Root

For projects using SuPi extensions (`code-intelligence`, `claude-md`). Assumes heavy `code_orientation` use and keeps only compressed human guidance beyond first-turn and on-demand facts.

```markdown
# <Project Name>

<One-line description — what makes this project unique>

## Start Here

- <where to begin for the most common task>
- <entry point or file to read first>

## Packages (optional)

- `<package>` — <purpose, ownership, or boundary; omit when names make it obvious>

## Non-Obvious Commands & Workflows

- <gotcha command or required flag>
- <cross-tool workflow or hook behavior>

## Cross-Package Patterns

- <pattern that isn't obvious from code>
- <convention that required a decision>

## Gotchas

- <non-obvious thing that causes issues>
- <ordering dependency or prerequisite>

## Workflow

- <when to do X>
- <preferred approach for Y>
```

**What's intentionally absent:**
- Module/package tables with paths — the first-turn topology overview and workspace Orientation cover them; `## Packages` lists purposes only, because the overview shows no descriptions
- Static `## Project structure` / `## Architecture` trees — repeated focused Orientation covers them
- `## Dependencies` table — workspace/package Orientation reports manifest-declared relationships
- Routine `## Commands` listing `npm install`/`npm test`/`npm run build` — those are in `package.json`

If you keep any structure section in a SuPi-enabled root doc, make it short and opinionated: explain where to start, why boundaries exist, or which exception matters. After the baseline review, split the redundant tree/inventory portion from the unique guidance portion instead of keeping both together. Do not paste the tree unless the tree itself carries human-only meaning.

---

## Update Principles

When updating any CLAUDE.md:

1. **Be specific**: Use actual file paths, real commands from this project
2. **Be current**: Verify info against the actual codebase
3. **Be brief**: One line per concept when possible
4. **Be useful**: Would this help a new Claude session understand the project?
