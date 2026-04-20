# Drag-and-Drop Move: Implementation Plan (Agent-Ready)

## Goal
- Enable moving files and folders into a folder by dragging and dropping within the app.
- Primary scope: inside a folder view (NotesView) for files and subfolders. Optional: from Home (root) view to nest folders.

## Success criteria
- Dragging an item (file or folder) over a folder shows a valid-highlight and dropping moves it there.
- Database reflects the move (parentId updated, itemPosition set correctly, legacy itemType kept consistent for files).
- UI refreshes without app restart; haptics and SnackBar confirm success.
- Safeguards prevent illegal moves (into itself or its descendant).

## Key files in this repo
- UI
  - `lib/NotesPage/notes_view.dart` (folder contents page)
  - `lib/HomePage/home_view.dart` (root folders list)
  - `lib/Utils/haptic_feedback.dart` (haptics)
- Data
  - `lib/DataBase/db_helper.dart` (SQL operations)
  - `lib/DataBase/item.dart` (Item model + helpers)

## Constraints and data notes
- Items table (SQLite) with columns: id, itemName, itemType (legacy), itemPath, itemPosition, type ('folder'|'file'), parentId.
- Legacy compatibility: some queries still use itemType for files (e.g., searchFilesInCollection). When moving files we must update both parentId and legacy itemType string using ItemType.buildFileType(newParentId).

## Phased plan with tasks (checklist)

### Phase 0 — Prep and branch
- [ ] Create a feature branch and a progress log (see Progress Log Template).
- [ ] Skim-test: app builds and navigates to NotesView correctly pre-change.

### Phase 1 — Database helpers (move + safeguards + positions)
Add robust helpers to `DatabaseHelper`.

#### 1.1 Add method: getItemById
- [ ] Add `Future<Item?> getItemById(int id)` that queries `Items` and returns `Item.fromMap` or null.

#### 1.2 Add method: isDescendant
- [ ] Add `Future<bool> isDescendant({required int ancestorId, required int descendantId})`.
  - Walk up the parent chain starting at descendantId: `SELECT parentId FROM Items WHERE id = ?` repeatedly until null or ancestorId is found. Limit hops (e.g., <= 1000) to avoid cycles; return true if an ancestor match is found.

#### 1.3 Add method: nextPositionInFolder
- [ ] Add `Future<int> nextPositionInFolder(int? parentId)`.
  - `SELECT MAX(itemPosition) FROM Items WHERE parentId IS ?` (use IS for null) and return `(max ?? -1) + 1`.

#### 1.4 Add method: normalizePositions
- [ ] Add `Future<void> normalizePositions(int? parentId)` that re-numbers `itemPosition` for all items in the container (parentId), ordered by current `itemPosition`, to 0..n-1.

#### 1.5 Add method: moveItem
- [ ] Add
  - `Future<void> moveItem({required int itemId, int? newParentId})` that:
    - Opens a transaction.
    - Loads the item; early return if item not found.
    - If moving into the same parent, do nothing.
    - If item is a folder, prevent moving into itself or any of its descendants using `isDescendant`.
    - Compute `newPos = await nextPositionInFolder(newParentId)`.
    - Build update map: `parentId: newParentId, itemPosition: newPos`.
    - If the item is a file (Item.isFile), also set `itemType = ItemType.buildFileType(newParentId!)` for legacy compatibility.
    - Update row by id.
    - Normalize positions in the source folder (old parent) to close any gaps. Optionally normalize dest folder too.

### Acceptance for Phase 1
- [ ] New methods compile (types correct) and are unused yet.
- [ ] Unit sanity test (optional quick dev script) can insert 2-3 items, move one, and verify positions and parentId.

### Phase 2 — NotesView UI: Draggable + DragTarget
Implement drag and drop in `lib/NotesPage/notes_view.dart`.

#### 2.1 Make items draggable
- [ ] In grid view (`_buildGridView`), wrap the interactive child of each item with `LongPressDraggable<Item>` (or `Draggable<Item>` if immediate). Suggested:
  - data: the `Item` instance.
  - feedback: a Material widget mimicking the item at 0.9 scale with opacity 0.85.
  - childWhenDragging: reduce opacity or show a placeholder.
  - Only enable when `_isSelectionMode == false`.
- [ ] In list view path, do the same for the ListTile child.

#### 2.2 Make folders into drop targets
- [ ] Wrap folder tiles/cards in `DragTarget<Item>`.
  - onWillAccept: return true iff target.isFolder && dragged.id != target.id && !(await databaseHelper.isDescendant(ancestorId: dragged.id!, descendantId: target.id!))
  - onAccept: await `databaseHelper.moveItem(itemId: dragged.id!, newParentId: target.id!)`; call `AppHaptics.success()`; show SnackBar; call `_loadSavedPdfPaths()`.
  - Provide visual hover state (e.g., color/border change). You can manage a local bool hover state inside item builder or compute using `candidateData.isNotEmpty` from DragTarget builder.

#### 2.3 Optional: Enable drop on the empty area to cancel or move to current folder
- [ ] Not required for “move into folder”. Keep scope minimal.

### Acceptance for Phase 2
- [ ] Dragging an item over a folder shows hover highlight.
- [ ] Dropping moves the item into that folder and refreshes the UI.
- [ ] Illegal drops are ignored (no-op) with a subtle haptic or SnackBar.

### Phase 3 — HomeView (optional nesting from root)
If you want to let users nest a root folder into another folder directly from Home.

#### 3.1 Gating to avoid ReorderableListView conflicts
- [ ] Add a toggle or only enable drag-to-nest when `_collectionSortOrder == 'alphabetical'` (since ReorderableListView is active in position mode). Or implement two gesture areas so they don’t conflict.

#### 3.2 Wrap Home items
- [ ] Wrap each folder tile in `LongPressDraggable<Item>` and `DragTarget<Item>` similar to Phase 2.
- [ ] onAccept calls `moveItem(itemId: dragged.id!, newParentId: target.id!)` then calls `loadItems()`.

### Acceptance for Phase 3
- [ ] You can drag one root folder onto another to nest it; it disappears from root and appears inside the target when you open it.

### Phase 4 — Edge cases, UX polish, and legacy compatibility
- [ ] Prevent cycles and self-drops (see Phase 1.5).
- [ ] Update legacy `itemType` for files on move (Phase 1.5), because `searchFilesInCollection` relies on legacy strings.
- [ ] Haptics: success on accept; selection haptics already exist.
- [ ] Snackbars for success and errors; keep brief.
- [ ] Performance: debounce list reloads if needed; current `_loadSavedPdfPaths()` is fine.

### Phase 5 — Tests and smoke checks
- [ ] Unit: quick db move test using a dev harness or sqflite in-memory DB (optional but recommended).
- [ ] Widget: smoke test a DragTarget accepting an Item and calling a mock move method (can be a golden test or simple pumpWidget with a fake helper).
- [ ] Manual QA matrix:
  - Move file → folder in same parent.
  - Move file → nested folder.
  - Move folder → another folder.
  - Attempt move folder → itself (block).
  - Attempt move folder → its descendant (block).
  - Verify order after move (appears at end of target folder).
  - Verify search still finds moved files (`searchFilesInCollection`).

## Implementation details (snippets to adapt)

### DatabaseHelper additions (pseudocode signatures)
- In `lib/DataBase/db_helper.dart` add:
  - `Future<Item?> getItemById(int id)`
  - `Future<bool> isDescendant({required int ancestorId, required int descendantId})`
  - `Future<int> nextPositionInFolder(int? parentId)`
  - `Future<void> normalizePositions(int? parentId)`
  - `Future<void> moveItem({required int itemId, int? newParentId})`

### Move logic notes
- Use a transaction to read current item and oldParentId, validate, compute new position, update, and normalize source positions.
- When updating legacy `itemType` for files: `ItemType.buildFileType(newParentId!)`.
- For folders, keep `itemType` as-is; the app uses `type='folder'` for modern queries.

### UI integration notes
- Use `LongPressDraggable<Item>` to avoid interfering with scroll.
- The DragTarget builder provides `candidateData` to know hover state. Prefer a Container with a border or color change to indicate a valid target.
- Disable dragging when `_isSelectionMode` is true.

## Rollout and revert
- Small feature flag (optional): keep a local bool `enableDnD = true` and gate new widgets to revert quickly if needed.
- Revert path: remove DragTarget/Draggable wrappers; DB helpers can remain unused.

## Time estimate
- Phase 1: 1–2 hours
- Phase 2: 2–4 hours
- Phase 3 (optional): 2 hours
- Phase 4/5: 1–2 hours

## How to log progress
- Use `docs/drag_and_drop_progress.md` (template below) and update after each task. Include commit SHAs and screenshots if possible.

## Appendix — Progress Log Template
See `docs/drag_and_drop_progress.md` created alongside this plan.
