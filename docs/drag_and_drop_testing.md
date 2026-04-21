# Drag-and-Drop Testing Quick Start

## How to Test the Feature

### Prerequisites
- App built and running on device or emulator
- At least one folder with some files and/or subfolders

### Basic Test Scenarios

#### Scenario 1: Move a File into a Folder
1. Open any folder that contains both files and subfolders
2. **Long-press** on a file (hold for ~1 second)
3. The file becomes semi-transparent and follows your finger
4. Drag it over a folder icon
5. The folder should get a **blue border** (hover indicator)
6. Release to drop
7. **Expected:** 
   - Success SnackBar appears
   - File disappears from current list
   - Open the target folder to verify file is there
   - File appears at the bottom of the target folder's list

#### Scenario 2: Move a Folder into Another Folder
1. In a view with multiple folders
2. Long-press on folder A
3. Drag over folder B
4. Blue border appears on folder B
5. Drop
6. **Expected:**
   - Success SnackBar: "Moved 'FolderA' to 'FolderB'"
   - Folder A disappears from current list
   - Open folder B to see folder A nested inside

#### Scenario 3: Invalid Move - Self Drop
1. Long-press on a folder
2. Try to drop it on itself
3. **Expected:**
   - No blue border appears (onWillAccept returns false)
   - Nothing happens on drop

#### Scenario 4: Invalid Move - Into Descendant
1. Create hierarchy: Folder A > Folder B > Folder C
2. Long-press on Folder A (the parent)
3. Navigate into Folder A, then into Folder B
4. Try to drop Folder A onto Folder C
5. **Expected:**
   - Error SnackBar: "Cannot move a folder into its own subfolder"
   - Folder A stays where it was

#### Scenario 5: Grid View
1. Switch to grid view (top toolbar icon)
2. Long-press on any item (file or folder)
3. Drag over a folder card
4. Blue border appears on the card
5. Drop
6. **Expected:** Same behavior as list view

#### Scenario 6: Alphabetical Sort
1. Switch to alphabetical sort (A-Z icon in toolbar)
2. Perform drag-and-drop as above
3. **Expected:** Works the same, but list doesn't reorder automatically (it's alphabetical)

#### Scenario 7: Reorderable View (Position Sort)
1. Switch to position sort (⇅ icon)
2. Note: This view has TWO drag gestures
   - Short drag on item = reorder within list
   - Long-press drag = move to folder (our new feature)
3. Test both
4. **Expected:** Both work independently

### Edge Cases to Verify

- [ ] **During selection mode**: Long-press should NOT activate drag (should toggle checkbox instead)
- [ ] **During search**: Drag-and-drop should work on search results
- [ ] **Empty folders**: Can still be drag targets
- [ ] **Files with long names**: Name doesn't break layout in feedback widget
- [ ] **Rapid moves**: Move several items quickly without lag
- [ ] **After move, search**: Search in original folder should NOT find moved file; search in new folder SHOULD find it

### Visual Feedback Checklist

✅ **Drag starts:**
- Light haptic feedback
- Item becomes semi-transparent
- Draggable copy follows finger

✅ **Hover over folder:**
- Blue border (2px) appears on folder

✅ **Drop success:**
- Success haptic
- Green SnackBar with message
- List refreshes
- Item appears in new location

✅ **Drop error:**
- Error haptic
- Orange/red SnackBar with explanation
- Item returns to original position

### Performance Checklist

- [ ] No visible lag when starting drag
- [ ] Smooth following of finger during drag
- [ ] Instant hover feedback
- [ ] Quick SnackBar appearance
- [ ] List refresh < 500ms

### If Something Goes Wrong

#### Drag doesn't start
- Make sure you're not in selection mode (no checkboxes visible)
- Make sure you're holding for full 1 second (it's a long-press)
- Try in different view mode (grid vs list)

#### Drop doesn't work
- Check if blue border appears (if not, it's not accepting the drop)
- Check for error SnackBar explaining why
- Verify the folder you're dropping on is actually a folder (has folder icon)

#### Item disappears but isn't in target folder
- Close and reopen the app (potential state sync issue)
- Check database directly using SQLite viewer
- Check app logs for error messages

## Quick Verification Commands

### Check database state
```sql
-- See all items and their parent IDs
SELECT id, itemName, type, parentId, itemPosition FROM Items ORDER BY parentId, itemPosition;

-- See items in a specific folder (replace 5 with folder ID)
SELECT * FROM Items WHERE parentId = 5 ORDER BY itemPosition;
```

### Check logs
Look for these patterns in app logs:
- "Moving item [id] to parent [id]"
- "Moved ... to ..."
- "Cannot move folder into its own subfolder"

## Summary Test Report Template

Copy this and fill in your results:

```
# Drag-and-Drop Test Report

**Date:** ___________
**Tester:** ___________
**Device:** ___________
**App Version:** ___________

## Test Results

### Scenario 1: Move File to Folder
- Result: ☐ Pass  ☐ Fail
- Notes: 

### Scenario 2: Move Folder to Folder
- Result: ☐ Pass  ☐ Fail
- Notes: 

### Scenario 3: Self-drop Prevention
- Result: ☐ Pass  ☐ Fail
- Notes: 

### Scenario 4: Descendant Prevention
- Result: ☐ Pass  ☐ Fail
- Notes: 

### Scenario 5: Grid View
- Result: ☐ Pass  ☐ Fail
- Notes: 

### Scenario 6: Alphabetical Sort
- Result: ☐ Pass  ☐ Fail
- Notes: 

### Scenario 7: Reorderable View
- Result: ☐ Pass  ☐ Fail
- Notes: 

## Visual Feedback
- Drag feedback: ☐ Good  ☐ Issues
- Hover indicator: ☐ Good  ☐ Issues
- SnackBars: ☐ Good  ☐ Issues
- Haptics: ☐ Good  ☐ Issues

## Performance
- Drag start: ☐ Instant  ☐ Laggy
- Hover response: ☐ Instant  ☐ Laggy
- Drop response: ☐ Fast  ☐ Slow
- List refresh: ☐ Fast  ☐ Slow

## Bugs Found
1. 
2. 
3. 

## Overall Assessment
☐ Ready for production
☐ Needs minor fixes
☐ Needs major work

## Recommendations

```

