# Graph Report - app_spec  (2026-08-20)

## Corpus Check
- 16 files · ~32,150 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 241 nodes · 251 edges · 16 communities (12 shown, 4 thin omitted)
- Extraction: 70% EXTRACTED · 30% INFERRED · 0% AMBIGUOUS · INFERRED: 76 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `bf0933f2`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Prompt สำหรับสร้างแอป "Space / Time" ใน Claude Design
- data.jsx
- ui.jsx
- Handoff README — ChronoShift (Claude Design → Claude Code)
- design-canvas.jsx
- sheet.jsx
- sub.jsx
- browser-window.jsx
- time.jsx
- space.jsx
- CODING AGENTS: READ THIS FIRST
- chat1.md

## God Nodes (most connected - your core abstractions)
1. `Prompt สำหรับสร้างแอป "Space / Time" ใน Claude Design` - 64 edges
2. `Handoff README — ChronoShift (Claude Design → Claude Code)` - 17 edges
3. `parseISO()` - 5 edges
4. `addDays()` - 4 edges
5. `offsetISO()` - 4 edges
6. `diffDays()` - 4 edges
7. `CODING AGENTS: READ THIS FIRST` - 4 edges
8. `dcFlatten()` - 3 edges
9. `startOfToday()` - 3 edges
10. `toISO()` - 3 edges

## Surprising Connections (you probably didn't know these)
- None detected - all connections are within the same source files.

## Import Cycles
- None detected.

## Communities (16 total, 4 thin omitted)

### Community 0 - "Prompt สำหรับสร้างแอป "Space / Time" ใน Claude Design"
Cohesion: 0.03
Nodes (64): Assistant, Assistant, Assistant, Assistant, Assistant, Assistant, Assistant, Assistant (+56 more)

### Community 1 - "data.jsx"
Cohesion: 0.07
Nodes (34): addDays(), addDaysDate(), busyInterval(), CYCLE, DARK, dateStatus(), daysRemaining(), diffDays() (+26 more)

### Community 2 - "ui.jsx"
Cohesion: 0.06
Nodes (4): haptic(), RevealView(), Switch(), useReveal()

### Community 3 - "Handoff README — ChronoShift (Claude Design → Claude Code)"
Cohesion: 0.11
Nodes (18): Accessibility & haptics, Appendix — Keep-alive cron (do this LAST, after deploy), Approved packages (use these, ask before adding others), Backend & data (Supabase, free tier — M7 future reference), Configuration (env), Definition of done, Goal, Handoff README — ChronoShift (Claude Design → Claude Code) (+10 more)

### Community 4 - "design-canvas.jsx"
Cohesion: 0.19
Nodes (7): DC, DCArtboardFrame(), DCCtx, dcExport(), dcFlatten(), DCSection(), DesignCanvas()

### Community 5 - "sheet.jsx"
Cohesion: 0.18
Nodes (3): fieldLabel, inputBase, textareaBase

### Community 7 - "sub.jsx"
Cohesion: 0.36
Nodes (4): daysChipStyle(), daysLabel(), SubCard(), SummaryCard()

### Community 13 - "CODING AGENTS: READ THIS FIRST"
Cohesion: 0.40
Nodes (4): About the design files, Bundle contents, CODING AGENTS: READ THIS FIRST, What you should do — IMPORTANT

## Knowledge Gaps
- **108 isolated node(s):** `CHROME_C`, `DC`, `DCCtx`, `PROJECT_COLORS`, `INBOX_COLOR` (+103 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **4 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Prompt สำหรับสร้างแอป "Space / Time" ใน Claude Design` connect `Prompt สำหรับสร้างแอป "Space / Time" ใน Claude Design` to `chat1.md`?**
  _High betweenness centrality (0.075) - this node is a cross-community bridge._
- **What connects `CHROME_C`, `DC`, `DCCtx` to the rest of the system?**
  _108 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Prompt สำหรับสร้างแอป "Space / Time" ใน Claude Design` be split into smaller, more focused modules?**
  _Cohesion score 0.03125 - nodes in this community are weakly interconnected._
- **Should `data.jsx` be split into smaller, more focused modules?**
  _Cohesion score 0.06504065040650407 - nodes in this community are weakly interconnected._
- **Should `ui.jsx` be split into smaller, more focused modules?**
  _Cohesion score 0.06050420168067227 - nodes in this community are weakly interconnected._
- **Should `Handoff README — ChronoShift (Claude Design → Claude Code)` be split into smaller, more focused modules?**
  _Cohesion score 0.10526315789473684 - nodes in this community are weakly interconnected._