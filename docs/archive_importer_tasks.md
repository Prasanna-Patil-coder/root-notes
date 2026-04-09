# Archives (ZIP) Importer — AI Task Plan

Audience: Automated AI coding agent working in this repository.
Goal: Implement an app-specific ZIP importer, lister, sharer, and extractor, exposed via a new "Archives" section. RAR is explicitly out of scope.

Scope Rules (must-follow)
- ZIP only. Do not implement, reference, or stub RAR handling.
- Use only current, stable, non-deprecated libraries. Verify versions locally before pinning.
- Integrate with existing app architecture, styles, and utilities (DatabaseHelper, Item, EmptyStateWidget, haptics, transitions, etc.).
- No breaking changes to existing features or schemas; additive changes only.

Deliverables Checklist
- Data model: ArchiveItem created and wired.
- Database: archives table + CRUD + migration path.
- Storage: /archives for imported zips; /files/{folderId}/ for extracted content.
- UI: ArchivesView (list, empty state, FAB), navigation entry from Home.
- Features: Import (.zip), Share archive, Extract to new collection (preserve folder structure).
- Quality gates: Analyze = PASS, build = PASS, basic extraction smoke tests = PASS.
- Docs: Update README “Features”, keep this task file and original guide.

Constraints and Guardrails
- No RAR: Do not add file pickers for .rar; allowedExtensions must only include ['zip'].
- Avoid deprecated/old packages: Check for updates locally before adding dependencies; prefer latest stable 3.x/2.x/7.x where applicable.
- Memory safety: For extraction use streaming APIs (archive_io) instead of loading the whole zip into memory for large archives.
- Platform safety: All file operations stay within app sandbox; handle missing permissions via file_picker only.

High-level Implementation Plan
1) Dependencies (pubspec.yaml)
   - Add: archive (ZIP handling), file_picker (choose files), path_provider (app dirs), share_plus (share files), filesize (display sizes).
   - Validate: Run local dependency health checks (no deprecated APIs), ensure analyzer clean.
   - Pin versions to recent stable within major versions; do not lock to outdated versions.

2) Data Model
   - Create file: lib/DataBase/archive_item.dart with fields:
     - id (int?), name (String), path (String), size (int), createdAt (DateTime).
     - toMap()/fromMap() with createdAt ISO8601.
   - Unit tests (optional but preferred): fromMap/toMap roundtrip.

3) Database Layer (DatabaseHelper)
   - Create table archives(id PK AI, name TEXT, path TEXT, size INTEGER, createdAt TEXT).
   - Add CRUD methods: insertArchive, getArchives (ordered by createdAt desc), deleteArchive(id), updateArchive(ArchiveItem).
   - Migration: If DB has versions, add guarded CREATE TABLE IF NOT EXISTS or bump version with onUpgrade.
   - Verify with a quick DAO smoke test (insert + read + delete).

4) Storage Layout
   - Imported archives stored under <appDocs>/archives/.
   - Extraction target under <appDocs>/files/<newFolderId>/.
   - Sanitize names: remove path separators; for duplicates append (1), (2), etc.

5) UI — Archives Section
   - Create: lib/ArchivesPage/archives_view.dart
     - AppBar: title "Archives".
     - Body: shows list of ArchiveItem(s): icon, file name, size (filesize package), created date (optional).
     - Empty state: use existing EmptyStateWidget if available; otherwise minimal placeholder.
     - FAB: "Import Archive" -> triggers file pick and import.
     - Row menu per item: Share, Extract, Delete.
   - Navigation hook:
     - Add an entry point from the Home screen (menu item or dedicated section).
     - On select, push ArchivesView using the project’s SlideTransitionPage if appropriate.

6) Import Flow (ZIP-only)
   - File picker: FileType.custom, allowedExtensions: ['zip'].
   - On selection: copy file into <appDocs>/archives/; compute size; create ArchiveItem; insert into DB; refresh list.
   - Handle duplicates by renaming (append counter).
   - Errors: show SnackBar; leave DB consistent (no partial insertions).

7) Share Flow
   - Use share_plus: Share.shareXFiles([XFile(archive.path)], text: '...').
   - Ensure platform file URIs resolve correctly (share_plus handles FileProvider, but verify Android/iOS configuration is OK).

8) Extract Flow (ZIP-only)
   - Ask for destination collection name (pre-fill from file name without .zip); validate non-empty.
   - Create new root folder Item in DB (type: 'folder', ItemType.mainFolder, parentId: null) and capture folderId.
   - Prefer streaming extraction via archive_io:
     - import 'package:archive/archive_io.dart';
     - Use InputFileStream(sourceZipPath) + ZipDecoder().decodeBuffer for iterating entries.
   - For each file entry:
     - Recreate subdirectories under <appDocs>/files/<folderId>/ preserving structure.
     - Write file via OutputFileStream; avoid holding whole file bytes in memory.
     - Insert DB Item for each file with: itemName = basename, itemType = ItemType.buildFileType(folderId), itemPath = absolute path, type = 'file', parentId = folderId, pos = 0 (or append index).
   - Optional: For directory entries, create folders in filesystem; creating folder Items in DB is optional unless nested folder UI is desired later.
   - Completion: SnackBar success; navigate to new NotesView for the folder (optional), or remain and show toast.

9) Error Handling & Edge Cases
   - Cancel import: no DB writes.
   - Corrupt ZIP: catch and show error; no partial DB writes.
   - Name conflicts on extraction: auto-rename files/folders using suffixes to avoid overwrites.
   - Large archives: display determinate/indeterminate progress; keep UI responsive.
   - Missing archive file at share/extract time: offer to remove stale entry from the list/DB.

10) Performance & UX Enhancements
   - Use SkeletonLoader and existing animated list widgets where possible.
   - Debounce list refreshes.
   - For progress: show modal with progress bar and cancel button (optional in v1).

11) Coding Standards (Project-aligned)
   - Follow existing style: AppHaptics, SlideTransitionPage, EmptyStateWidget, thematic colors.
   - No dead code, no TODOs left behind; use AppLogger if available for actions/errors.
   - Prefer const where possible; avoid blocking the UI thread.

12) Quality Gates — Must Pass Before Done
   - flutter analyze: PASS (no errors; warnings triaged).
   - Build Android debug: PASS.
   - Basic smoke test script: import zip -> see list -> share -> extract -> open extracted file in NotesView.
   - Database integrity: archives visible after app restart; extracted content persists.

13) Tests (Minimal)
   - Unit: ArchiveItem toMap/fromMap roundtrip.
   - Integration (optional): mock small zip with two files + one folder, verify files created and DB items inserted under new collection.

14) Post-merge Tasks
   - Update docs/README: add "Archives (ZIP)" feature overview and link to this task file.
   - Add known limitations: ZIP only, no RAR.

Acceptance Criteria
- Users can import, view, share, and extract ZIP archives via the Archives section.
- RAR files are not accepted by the picker and are not mentioned in UI or code.
- Extraction preserves folder structure and inserts DB Items pointing to extracted files.
- The feature is stable, performant for typical ZIP sizes, and matches the app’s look-and-feel.

Notes for the Agent
- If any API is ambiguous, inspect existing code first (db_helper.dart, item.dart, NotesPage/notes_view.dart, Widgets/*).
- Prefer additive changes: don’t break or refactor existing flows unless required.
- If you need to add platform configuration (e.g., for share_plus on Android), do so minimally and verify no regressions.
- When uncertain about a dependency version, check locally for the latest stable within the same major version; avoid pinning to obviously outdated releases.

