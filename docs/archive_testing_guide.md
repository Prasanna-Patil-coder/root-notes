# Archive Feature Testing Guide

## Overview
This document provides a comprehensive testing checklist for the ZIP archive import/export functionality in Root Notes.

## Prerequisites
- Flutter environment set up correctly
- Android device/emulator running
- Test ZIP files prepared

## Test Categories

### 1. Archive Import Tests

#### Test 1.1: Basic Import
**Steps:**
1. Navigate to Archives section from home page
2. Tap "Import" FAB button
3. Select a valid ZIP file from file picker
4. Wait for import to complete

**Expected Results:**
- Progress dialog shows "Importing archive..."
- Archive appears in the list
- Success snackbar displays
- Archive shows correct name, size, and date

#### Test 1.2: Import Multiple Archives
**Steps:**
1. Import 3-5 different ZIP files one by one
2. Verify each import

**Expected Results:**
- All archives appear in list
- No duplicates if same file imported twice (should get (1), (2) suffix)
- Each archive displays unique information

#### Test 1.3: Import Large Archive
**Steps:**
1. Import a ZIP file > 50MB
2. Monitor progress

**Expected Results:**
- Import completes successfully
- No app crashes or ANR
- File size displayed correctly

#### Test 1.4: Import Invalid File
**Steps:**
1. Try to import a non-ZIP file

**Expected Results:**
- File picker should only show ZIP files
- If somehow selected, error message shown

### 2. Archive Display Tests

#### Test 2.1: Archive List Display
**Steps:**
1. Import several archives
2. Observe the list

**Expected Results:**
- Each archive shows:
  - Folder zip icon
  - Archive name (max 2 lines, ellipsis if longer)
  - File size (human-readable format)
  - Creation date (formatted as "MMM d, yyyy")
- Cards are properly spaced
- Scroll works smoothly

#### Test 2.2: Empty State
**Steps:**
1. Delete all archives
2. View empty state

**Expected Results:**
- Empty state widget displays
- Shows folder_zip icon
- Shows "No Archives" title
- Shows helpful message
- "Import Archive" button visible and functional

#### Test 2.3: Search Functionality
**Steps:**
1. Tap search icon in app bar
2. Enter archive name (partial or full)
3. Try various search terms

**Expected Results:**
- Search field appears in app bar
- Results filter in real-time (debounced)
- Partial matches work
- Case-insensitive search
- Clear search returns to full list
- Shows "No archives found" if no matches

### 3. Archive Operations Tests

#### Test 3.1: Extract Archive
**Steps:**
1. Tap on an archive's menu (3 dots)
2. Select "Extract"
3. Enter a collection name
4. Tap "Extract"

**Expected Results:**
- Dialog shows with default name (ZIP filename without extension)
- Progress dialog shows "Extracting archive..."
- Files extracted to app storage
- New collection created in database
- Success snackbar with "Open" action
- All files from ZIP are accessible

#### Test 3.2: Extract Archive with Folders
**Steps:**
1. Create a ZIP with folder structure:
   ```
   test.zip
   ├── folder1/
   │   ├── file1.txt
   │   └── file2.pdf
   └── folder2/
       └── file3.txt
   ```
2. Import and extract

**Expected Results:**
- All files extracted successfully
- Folder structure preserved on disk
- All files accessible in the app
- No duplicate folders created

#### Test 3.3: Share Archive
**Steps:**
1. Tap archive menu
2. Select "Share"
3. Choose share target

**Expected Results:**
- Android share sheet appears
- ZIP file shared correctly
- Recipient can open the file

#### Test 3.4: Rename Archive
**Steps:**
1. Tap archive menu
2. Select "Rename"
3. Enter new name
4. Tap "Rename"

**Expected Results:**
- Dialog shows with current name
- New name saved to database
- .zip extension automatically added if missing
- List updates immediately
- Success snackbar shown

#### Test 3.5: Delete Single Archive
**Steps:**
1. Tap archive menu
2. Select "Delete"
3. Confirm deletion

**Expected Results:**
- Confirmation dialog appears
- After confirmation:
  - Archive removed from list
  - File deleted from storage
  - Database entry removed
  - Success snackbar shown

### 4. Selection Mode Tests

#### Test 4.1: Enter Selection Mode
**Steps:**
1. Long press on any archive

**Expected Results:**
- Selection mode activated
- Close icon appears in app bar (replaces back button)
- Delete icon appears in app bar
- Checkbox appears on all items
- Selected item is checked
- Haptic feedback triggered

#### Test 4.2: Multi-Select and Delete
**Steps:**
1. Enter selection mode
2. Select multiple archives (tap on items)
3. Tap delete icon in app bar
4. Confirm deletion

**Expected Results:**
- Multiple items can be selected
- Checkboxes update correctly
- Confirmation shows correct count
- All selected archives deleted
- Selection mode exits automatically
- Success message shows count

#### Test 4.3: Exit Selection Mode
**Steps:**
1. Enter selection mode
2. Tap close icon in app bar

**Expected Results:**
- Selection mode exits
- Checkboxes hidden
- Normal icons restored in app bar
- Selections cleared

### 5. Edge Cases Tests

#### Test 5.1: File Not Found
**Steps:**
1. Import an archive
2. Manually delete the file from storage (using file manager)
3. Try to share or extract

**Expected Results:**
- "File Not Found" dialog appears
- Option to remove from list offered
- If removed, list updates

#### Test 5.2: Empty Archive
**Steps:**
1. Create an empty ZIP file
2. Import and try to extract

**Expected Results:**
- Import succeeds
- Extraction completes without error
- Empty collection created

#### Test 5.3: Archive with Special Characters
**Steps:**
1. Create ZIP with name containing special chars: `test@#$%.zip`
2. Import

**Expected Results:**
- Import succeeds
- Name sanitized if needed
- Display shows correct name

#### Test 5.4: Duplicate Archive Names
**Steps:**
1. Import same file twice

**Expected Results:**
- Second import gets "(1)" suffix
- Third import gets "(2)" suffix
- No file overwrites

### 6. Performance Tests

#### Test 6.1: Import Speed
**Steps:**
1. Import various archive sizes
2. Measure time taken

**Expected Results:**
- Small files (< 1MB): < 2 seconds
- Medium files (1-10MB): < 5 seconds
- Large files (> 10MB): Reasonable time, no ANR

#### Test 6.2: Extraction Speed
**Steps:**
1. Extract archives with different file counts
2. Monitor performance

**Expected Results:**
- Progress dialog stays responsive
- No app freeze or ANR
- UI updates after completion

#### Test 6.3: Large List Scrolling
**Steps:**
1. Import 20+ archives
2. Scroll through list quickly

**Expected Results:**
- Smooth scrolling (60fps)
- No jank or stutters
- All items render correctly

### 7. UI/UX Tests

#### Test 7.1: Loading State
**Steps:**
1. Open Archives section
2. Observe initial load

**Expected Results:**
- Skeleton loader shows while loading
- Smooth transition to actual content
- FAB doesn't appear until loaded

#### Test 7.2: Haptic Feedback
**Steps:**
1. Perform various actions (import, delete, select, etc.)

**Expected Results:**
- Light haptic on icon taps
- Medium haptic on important actions
- Selection haptic when toggling items
- Success haptic on completion
- Error haptic on failures

#### Test 7.3: Dark/Light Theme
**Steps:**
1. Switch between dark and light themes
2. Verify all UI elements

**Expected Results:**
- All colors adapt correctly
- Text remains readable
- Icons use theme colors
- Cards have proper elevation

### 8. Integration Tests

#### Test 8.1: Navigation
**Steps:**
1. Navigate from Home → Archives
2. Navigate back
3. Navigate again

**Expected Results:**
- Smooth page transitions
- State preserved correctly
- No memory leaks

#### Test 8.2: Extract and Open
**Steps:**
1. Extract an archive
2. Tap "Open" on success snackbar
3. Verify navigation to collection

**Expected Results:**
- Navigation works (when implemented)
- Files are accessible
- All extracted files visible

#### Test 8.3: Share Intent (if supported)
**Steps:**
1. Share a ZIP file to Root Notes from another app

**Expected Results:**
- File imported automatically
- User notified of import
- File appears in archives list

## Bug Reporting Template

When reporting a bug, include:

```markdown
**Bug Title:** [Clear, descriptive title]

**Steps to Reproduce:**
1. Step 1
2. Step 2
3. Step 3

**Expected Behavior:**
[What should happen]

**Actual Behavior:**
[What actually happens]

**Environment:**
- Device: [Model]
- Android Version: [Version]
- App Version: [Version]

**Logs:**
[Include relevant logs if available]

**Screenshots/Videos:**
[Attach if applicable]
```

## Success Criteria

All tests should pass with:
- ✅ No crashes
- ✅ No data loss
- ✅ Correct functionality
- ✅ Good performance
- ✅ Proper error handling
- ✅ Intuitive UX

## Known Limitations

1. Only ZIP format supported (not RAR, 7z, etc.)
2. Very large archives (> 500MB) may take significant time
3. Archives with password protection not supported
4. Extraction preserves folder structure on disk but displays flat in UI

## Future Enhancements

- [ ] Support for more archive formats
- [ ] Progress percentage during extraction
- [ ] Archive preview before extraction
- [ ] Batch import from folder
- [ ] Export collections as ZIP
- [ ] Automatic cleanup of old archives

---

**Last Updated:** November 3, 2025
**Version:** 1.0

