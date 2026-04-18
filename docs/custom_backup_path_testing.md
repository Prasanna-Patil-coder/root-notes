# Custom Backup Path - Testing Guide

## Quick Test (5 minutes)

### Test 1: Default Path
```
1. Open Settings → Backup & Restore
2. Check backup location shows: "Download/Easy Notes Backup/"
3. Status shows: "Default path" (green)
4. Tap "Create Backup"
5. Open Android file manager
6. Navigate to: Download/Easy Notes Backup/
7. ✅ Verify backup ZIP file is there
```

**Expected**: Backup visible in Download folder ✅

---

### Test 2: Change to Custom Path
```
1. In Backup & Restore page
2. Tap edit icon (✏️) next to Backup Location
3. Dialog opens showing current path
4. Tap "Change Path"
5. Permission dialog may appear → Grant
6. Folder picker opens
7. Select any folder (e.g., Documents)
8. Success message: "Backup path changed to: [path]"
9. Backup location updates in UI
10. Status shows: "Custom path" (blue)
```

**Expected**: Path changed successfully ✅

---

### Test 3: Create Backup in Custom Path
```
1. With custom path set
2. Tap "Create Backup"
3. Success message appears
4. Open file manager
5. Navigate to your custom folder
6. ✅ Verify backup is in custom location
```

**Expected**: Backup in custom folder ✅

---

### Test 4: Reset to Default
```
1. Tap edit icon (✏️)
2. Dialog shows "Using custom path"
3. Tap "Reset to Default"
4. Success message: "Reset to default backup path"
5. Path updates to: "Download/Easy Notes Backup/"
6. Status shows: "Default path" (green)
7. Create new backup
8. ✅ Verify it's in Download folder
```

**Expected**: Back to default location ✅

---

## Detailed Test Scenarios

### Scenario 1: Fresh Install
```
Expected Behavior:
- Default path: Download/Easy Notes Backup/
- Status: "Default path"
- No custom path set
- Backups go to Download folder

Test Steps:
1. Fresh install app
2. Go to Backup & Restore
3. Check default path displayed
4. Create backup
5. Verify in Download/Easy Notes Backup/
```

---

### Scenario 2: Permission Denied
```
Test Steps:
1. Deny storage permission when prompted
2. Error message should appear
3. Try again, grant permission
4. Path change succeeds

Expected:
- Graceful error handling
- User can retry
- No crash
```

---

### Scenario 3: Invalid Path
```
Test Steps:
1. Try to set path to system directory (should fail)
2. Error message appears
3. Path remains unchanged

Expected:
- Validation works
- Error shown
- App doesn't crash
```

---

### Scenario 4: SD Card Path
```
Test Steps:
1. Insert SD card
2. Change path to SD card location
3. Create backup
4. Verify backup on SD card

Expected:
- SD card paths work
- Backup created successfully
- Path persists after reboot
```

---

### Scenario 5: Path Persistence
```
Test Steps:
1. Set custom path
2. Close app completely
3. Reopen app
4. Go to Backup & Restore
5. Check path still shows custom

Expected:
- Path remembered
- Status correct
- Creates backups in same location
```

---

### Scenario 6: Multiple Path Changes
```
Test Steps:
1. Change to path A
2. Create backup in A
3. Change to path B
4. Create backup in B
5. Change to path C
6. Create backup in C
7. Reset to default
8. Create backup in default

Expected:
- Each backup in correct location
- Path changes work seamlessly
- No errors
```

---

### Scenario 7: Long Path Display
```
Test Steps:
1. Create very long folder path (100+ characters)
2. Set as backup path
3. Check UI displays properly

Expected:
- Path truncated with ellipsis
- Tooltip shows full path
- No UI overflow
```

---

### Scenario 8: Restore Old Backup
```
Test Steps:
1. Create backup in old app version (if available)
2. Install new version
3. Try to restore old backup

Expected:
- Old backup still works
- Restore successful
- No compatibility issues
```

---

## Edge Cases

### Edge Case 1: No Permission
```
Scenario: User denies all storage permissions

Expected:
- Falls back to app documents directory
- Shows warning message
- Backups still work (in private directory)
```

---

### Edge Case 2: Path Deleted
```
Scenario: Custom path folder is deleted externally

Expected:
- Next backup creates folder
- Or shows error with option to change path
- No crash
```

---

### Edge Case 3: Full Storage
```
Scenario: Storage full, cannot create backup

Expected:
- Error message: "Storage full"
- Suggests freeing space
- No partial backup created
```

---

### Edge Case 4: Rapid Path Changes
```
Scenario: User changes path multiple times quickly

Expected:
- No race conditions
- Last path wins
- No crashes
```

---

## Verification Checklist

### UI Verification:
- [ ] Path displayed correctly in summary card
- [ ] Status indicator shows correct state (default/custom)
- [ ] Edit icon visible and clickable
- [ ] Dialog opens properly
- [ ] Buttons work correctly
- [ ] Success/error messages appear
- [ ] Long paths truncated properly

### Functionality Verification:
- [ ] Default path is Download/Easy Notes Backup/
- [ ] Custom path can be set
- [ ] Backups created in correct location
- [ ] Path persists after app restart
- [ ] Reset to default works
- [ ] Permission handling works
- [ ] Error handling works

### File System Verification:
- [ ] Backups visible in file manager
- [ ] Can copy/move backups
- [ ] Can share backups
- [ ] Backups survive app uninstall
- [ ] Multiple backups organized properly
- [ ] ZIP files are valid

### Compatibility Verification:
- [ ] Old backups still accessible
- [ ] Can restore from any location
- [ ] Import backup works
- [ ] Export backup works
- [ ] No data loss

---

## Performance Testing

### Test 1: Path Change Speed
```
Expected: < 1 second
Actual: ___________
```

### Test 2: Backup Creation (Large DB)
```
Test with: 1000+ items
Expected: Completes successfully
Time: ___________
```

### Test 3: UI Responsiveness
```
Path loading should not block UI
Expected: Immediate display
Actual: ___________
```

---

## Bug Report Template

If you find issues, report using this format:

```
**Issue**: [Brief description]

**Steps to Reproduce**:
1. 
2. 
3. 

**Expected**: 
**Actual**: 

**Device**: 
**Android Version**: 
**App Version**: 

**Screenshots**: (if applicable)

**Logs**: (if available)
```

---

## Success Criteria

All of the following must pass:

- ✅ Default path is Download/Easy Notes Backup/
- ✅ Backups visible in file manager
- ✅ Can change to custom path
- ✅ Can reset to default
- ✅ Path persists after restart
- ✅ Permission handling works
- ✅ Error handling works
- ✅ UI displays correctly
- ✅ No crashes
- ✅ No data loss

---

## Known Issues (To Be Monitored)

### Issue 1: Android 11+ Scoped Storage
- Some paths may require additional permission
- User may need to grant in system settings

### Issue 2: SD Card Detection
- SD card paths vary by device
- May not work on all devices

### Issue 3: Cloud Folders
- Google Drive/OneDrive folders may have sync delays
- Not recommended for primary backup location

---

## Regression Testing

After fixing bugs, re-test:

- [ ] All basic scenarios (1-4)
- [ ] Failed edge case
- [ ] Related functionality
- [ ] Full test suite

---

## Automated Testing (Future)

Consider adding:
- Unit tests for path logic
- Integration tests for file operations
- UI tests for path dialog
- Permission flow tests

---

## Test Results Log

**Date**: ___________  
**Tester**: ___________  
**Device**: ___________  
**Android Version**: ___________

| Test | Result | Notes |
|------|--------|-------|
| Default Path | ☐ Pass ☐ Fail | |
| Change Path | ☐ Pass ☐ Fail | |
| Custom Backup | ☐ Pass ☐ Fail | |
| Reset Default | ☐ Pass ☐ Fail | |
| Path Persistence | ☐ Pass ☐ Fail | |
| Permission Handling | ☐ Pass ☐ Fail | |
| Error Handling | ☐ Pass ☐ Fail | |
| UI Display | ☐ Pass ☐ Fail | |

**Overall**: ☐ All Pass ☐ Some Fail ☐ Major Issues

**Critical Bugs**: ___________________________________________

**Minor Issues**: ___________________________________________

**Recommendations**: ___________________________________________

---

**Testing Status**: Ready  
**Priority**: HIGH (affects data backup)  
**Time Required**: 30-60 minutes for full test

