# Quick Test Checklist - Create Folder Feature

## 🚀 Quick Test Guide

### Test 1: Create Collection from Share Intent
**Steps**:
1. Share a file from Gallery/Files app to Root Notes
2. Hierarchical dialog appears
3. Tap "Create New Collection" button
4. Enter "Test Collection"
5. Tap Create

**Expected**: 
- ✅ Dialog closes
- ✅ "Created folder 'Test Collection'" snackbar appears
- ✅ New folder appears in list immediately
- ✅ Can tap to navigate into it

---

### Test 2: Create Subfolder Inside Collection
**Steps**:
1. Share a file to Root Notes
2. Tap on "Test Collection" to navigate into it
3. Tap "Create New Folder" button
4. Enter "Subfolder 1"
5. Tap Create

**Expected**:
- ✅ Breadcrumb shows "Test Collection"
- ✅ Button text says "Create New Folder" (not Collection)
- ✅ New subfolder appears
- ✅ Can navigate into subfolder

---

### Test 3: Deep Nesting (3+ Levels)
**Steps**:
1. Share file → Navigate into Test Collection
2. Create "Level 1" folder → Navigate into it
3. Create "Level 2" folder → Navigate into it
4. Create "Level 3" folder

**Expected**:
- ✅ Breadcrumb shows: "Test Collection > Level 1 > Level 2"
- ✅ All folders persist
- ✅ Can navigate back through hierarchy
- ✅ Back button works at each level

---

### Test 4: Empty Name Validation
**Steps**:
1. Tap "Create New Collection"
2. Leave name field empty
3. Try to tap Create button

**Expected**:
- ✅ Create button is enabled (will check on tap)
- ✅ If empty, nothing happens OR validation shown

---

### Test 5: Cancel Creation
**Steps**:
1. Tap "Create New Collection"
2. Enter name "Cancel Test"
3. Tap Cancel button

**Expected**:
- ✅ Dialog closes
- ✅ No folder created
- ✅ List unchanged
- ✅ No error messages

---

### Test 6: Enter Key Submission
**Steps**:
1. Tap "Create New Collection"
2. Enter name "Quick Create"
3. Press Enter/Return key

**Expected**:
- ✅ Dialog closes (submits form)
- ✅ Folder created
- ✅ Same result as clicking Create button

---

### Test 7: Long Press to Select
**Steps**:
1. Share file to Root Notes
2. Create a new collection "Quick Select"
3. Long-press on "Quick Select"

**Expected**:
- ✅ Immediately selects folder
- ✅ Dialog closes
- ✅ Files import to that folder

---

### Test 8: Import to Newly Created Folder
**Steps**:
1. Share a PDF file to Root Notes
2. Create "PDF Folder"
3. Navigate into "PDF Folder"
4. Tap "Import Here"

**Expected**:
- ✅ Import dialog shows
- ✅ File imports successfully
- ✅ Success message: "Imported 1 file(s) to PDF Folder"
- ✅ File appears in "PDF Folder" on home page

---

### Test 9: Multiple Folders in Sequence
**Steps**:
1. Create "Folder 1"
2. Create "Folder 2"
3. Create "Folder 3"

**Expected**:
- ✅ All folders appear in list
- ✅ Correct order (by position)
- ✅ Each folder independently navigable
- ✅ All persist after app restart

---

### Test 10: Home Page Collection Creation
**Steps**:
1. Go to Home page
2. Tap FAB (+) button
3. Toggle to "Folder" mode
4. Enter "Home Test Collection"
5. Tap Save

**Expected**:
- ✅ Bottom sheet closes
- ✅ New collection appears on home page
- ✅ Can tap to open in Notes view
- ✅ Same result as share intent creation

---

## 🔍 Edge Cases to Test

### Edge Case 1: Special Characters in Name
**Test**: Create folder with name "Work/Projects 2024 (NEW!)"
**Expected**: Should work (no path issues since folders stored by ID)

---

### Edge Case 2: Very Long Name
**Test**: Create folder with 100+ character name
**Expected**: Should work (database accepts it)

---

### Edge Case 3: Emoji in Name
**Test**: Create folder "📁 Work Files 🎯"
**Expected**: Should work (UTF-8 supported)

---

### Edge Case 4: Whitespace Only
**Test**: Create folder with name "   " (spaces only)
**Expected**: Trimmed to empty, validation should prevent OR create with spaces

---

### Edge Case 5: Duplicate Names
**Test**: Create two folders with same name "Duplicate"
**Expected**: Both created (database allows, differentiated by ID)

---

### Edge Case 6: Rapid Creation
**Test**: Create 5 folders very quickly in succession
**Expected**: All should be created, no race conditions

---

### Edge Case 7: Create While Loading
**Test**: Navigate to folder, immediately tap Create before list loads
**Expected**: Should handle gracefully (button might be disabled during load)

---

## 🐛 Bug Scenarios to Verify Fixed

### Bug 1: Folder Not Appearing After Creation
**Verify**: After creation, list is reloaded and new folder is visible

---

### Bug 2: Wrong Parent ID Assigned
**Verify**: Check database - parentId matches current navigation path

---

### Bug 3: Create Button Not Responding
**Verify**: Button always clickable unless loading

---

### Bug 4: Dialog Not Closing After Creation
**Verify**: Create folder dialog closes automatically after Create

---

### Bug 5: Haptic Feedback Not Working
**Verify**: Phone vibrates on creation (medium impact)

---

## ✅ Success Criteria

All tests should pass with:
- ✅ No crashes or errors
- ✅ Immediate visual feedback
- ✅ Proper database persistence
- ✅ Correct parent-child relationships
- ✅ Intuitive user experience
- ✅ Consistent behavior across all scenarios

---

## 📱 Test Environments

### Devices to Test:
- [ ] Android 11+
- [ ] Different screen sizes (phone/tablet)
- [ ] Different manufacturers (Samsung, Google, etc.)

### Scenarios to Test:
- [ ] Fresh install (no existing data)
- [ ] Existing collections (with data)
- [ ] After app restart
- [ ] With/without internet
- [ ] Low storage conditions

---

## 🎯 Critical Path Test (2 minutes)

Quick smoke test:
1. Share file → Dialog opens ✅
2. Create collection → Appears ✅
3. Navigate in → Works ✅
4. Create subfolder → Appears ✅
5. Import file here → Success ✅

**If all 5 steps pass → Feature is working!**

---

## 📊 Test Results Template

```
Test Date: ____________
Tester: _______________
Device: _______________
Android Version: ______

Test 1: ☐ Pass ☐ Fail - Notes: ________________
Test 2: ☐ Pass ☐ Fail - Notes: ________________
Test 3: ☐ Pass ☐ Fail - Notes: ________________
Test 4: ☐ Pass ☐ Fail - Notes: ________________
Test 5: ☐ Pass ☐ Fail - Notes: ________________
Test 6: ☐ Pass ☐ Fail - Notes: ________________
Test 7: ☐ Pass ☐ Fail - Notes: ________________
Test 8: ☐ Pass ☐ Fail - Notes: ________________
Test 9: ☐ Pass ☐ Fail - Notes: ________________
Test 10: ☐ Pass ☐ Fail - Notes: ________________

Overall: ☐ All Pass ☐ Some Fail ☐ Major Issues

Critical Bugs Found: _______________________
Minor Issues: _____________________________
Recommendations: __________________________
```

---

## 🚀 Ready for Testing!

Run through the quick test checklist above to verify the feature works correctly.

