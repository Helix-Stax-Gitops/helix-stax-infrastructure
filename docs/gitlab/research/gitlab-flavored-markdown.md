# GitLab Flavored Markdown (GLFM) Quick Reference

Source: https://docs.gitlab.com/user/markdown/

## Key Extensions Beyond Standard Markdown

- **Alerts**: `> [!note]`, `> [!tip]`, `> [!important]`, `> [!caution]`, `> [!warning]`
- **Task lists**: `- [x] Done`, `- [ ] Todo`, `- [~] N/A`
- **Mermaid diagrams**: ` ```mermaid ` code blocks
- **Math (LaTeX)**: `$` inline `$` or ` ```math ` blocks
- **Table of contents**: `[[_TOC_]]` or `[TOC]`
- **Color chips**: `` `#FF0000` ``, `` `RGB(0,255,0)` ``, `` `HSL(540,70%,50%)` ``
- **Inline diff**: `{+ addition +}`, `{- deletion -}`
- **Description lists**: Term on one line, `: description` on next
- **Collapsible sections**: `<details><summary>Title</summary>content</details>`
- **Footnotes**: `[^1]` reference, `[^1]: text` definition
- **Front matter**: YAML `---`, TOML `+++`, JSON `;;;`
- **Includes**: `::include{file=example.md}`
- **Placeholders**: `%{project_name}`, `%{default_branch}`, `%{latest_tag}`

## GitLab-Specific References

| Reference | Syntax | Cross-project |
|-----------|--------|---------------|
| User | `@user_name` | |
| Issue | `#123` | `namespace/project#123` |
| MR | `!123` | `namespace/project!123` |
| Snippet | `$123` | `namespace/project$123` |
| Label | `~bug` or `~"feature request"` | `namespace/project~bug` |
| Milestone | `%v1.23` | `namespace/project%v1.23` |
| Commit | `9ba12248` | `namespace/project@9ba12248` |

- Append `+` for title: `#123+` renders as "The issue title (#123)"
- Append `+s` for summary with assignees/milestone: `#123+s`

## JSON Tables

```json:table
{
  "fields": [{"key": "a", "label": "Name", "sortable": true}],
  "items": [{"a": "Value"}],
  "filter": true
}
```

## Diagrams

- **Mermaid**: ` ```mermaid ` (built-in)
- **PlantUML**: ` ```plantuml ` (needs admin enable)
- **Kroki**: Multiple diagram types (needs admin enable)

## Media

- Images: `![alt](path)` — append `{width=100 height=100px}` for dimensions
- Videos: Same syntax, auto-converts for `.mp4`, `.webm`, `.mov`
- Audio: Same syntax, auto-converts for `.mp3`, `.ogg`, `.wav`

## Accessibility

- One `# H1` per page, don't skip heading levels
- No empty table cells (use "N/A")
- Always add alt text to images
