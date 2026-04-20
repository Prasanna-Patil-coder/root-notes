# Drag-and-Drop Move: Progress Log

Instructions
- Update this log as you complete tasks from `docs/drag_and_drop_plan.md`.
- Keep entries short, factual, and include commit SHAs.
- One section per phase; add dated checkpoints as needed.

Legend
- [ ] = Pending
- [~] = In progress
- [x] = Done

## Phase 0 — Prep and branch
- Status: [ ]
- Notes:
- Commits:

## Phase 1 — Database helpers (move + safeguards + positions)
- 1.1 getItemById: [ ]
- 1.2 isDescendant: [ ]
- 1.3 nextPositionInFolder: [ ]
- 1.4 normalizePositions: [ ]
- 1.5 moveItem: [ ]
- Tests: [ ]
- Notes:
- Commits:

## Phase 2 — NotesView UI: Draggable + DragTarget
- 2.1 Make items draggable (grid + list): [ ]
- 2.2 Make folders DragTarget (accept + hover): [ ]
- 2.3 Optional empty-area drop: [ ]
- Notes:
- Commits:

## Phase 3 — HomeView (optional)
- 3.1 Gating vs ReorderableListView: [ ]
- 3.2 Wrap Home items: [ ]
- Notes:
- Commits:

## Phase 4 — Edge cases and polish
- Self/descendant prevention: [ ]
- Legacy itemType update for files: [ ]
- Haptics and snackbars: [ ]
- Performance (reloads/debounce): [ ]
- Notes:
- Commits:

## Phase 5 — Tests and smoke checks
- Unit DB move test: [ ]
- Widget DnD smoke: [ ]
- Manual QA checklist
  - File → folder (same parent): [ ]
  - File → nested folder: [ ]
  - Folder → another folder: [ ]
  - Folder → itself (blocked): [ ]
  - Folder → descendant (blocked): [ ]
  - Order after move correct: [ ]
  - Search still finds moved files: [ ]
- Notes:
- Commits:

