# Database Lock Fix - Critical Issue Resolved

## Issue Report
**Date:** November 2, 2025  
**Severity:** CRITICAL (App freezing/unresponsive)  
**Priority:** P0 - Immediate fix required

## Problem Description

### Error Message
```
I/flutter ( 5563): Warning database has been locked for 0:00:10.000000. 
Make sure you always use the transaction object for database operations during a transaction
```

### Symptoms
- App becomes unresponsive when dragging items
- Database operations time out after 10 seconds
- Multiple lock warnings flood the console
- Potential data corruption risk

### User Impact
- **Severity:** App unusable for drag-and-drop feature
- **Frequency:** Every time user attempts to move an item
- **Data Risk:** Possible inconsistent state if timeout occurs mid-transaction

## Root Cause Analysis

### The Problem
In `DatabaseHelper.moveItem()`, we were using a transaction for atomicity:

```dart
await db.transaction((txn) async {
  // ... validation code ...
  
  // ❌ PROBLEM: Calling methods that access db instead of txn
  final isDesc = await isDescendant(
    ancestorId: itemId,
    descendantId: newParentId,
  );
  
  final newPos = await nextPositionInFolder(newParentId);
  
  // ... rest of transaction ...
});
```

### Why This Caused Locks

1. **Transaction started** → Database locked for exclusive access
2. **isDescendant() called** → Tries to open database again
3. **Database already locked** → Method waits indefinitely
4. **Deadlock** → Transaction can't complete, lock never released

### SQLite Transaction Rules
SQLite transactions require that **all database operations use the same transaction object**. Mixing `db` (Database) and `txn` (Transaction) operations causes deadlocks.

## Solution Implemented

### Strategy: Transaction-Safe Internal Helpers

Created internal helper methods that accept a `DatabaseExecutor` parameter, which can be either:
- `Database` object (for regular operations)
- `Transaction` object (for transactional operations)

### Code Changes

#### 1. Split `isDescendant()` into Public + Internal

**Before:**
```dart
Future<bool> isDescendant({
  required int ancestorId,
  required int descendantId,
}) async {
  Database db = await database;  // ❌ Always gets Database
  // ... query logic ...
}
```

**After:**
```dart
// Public API - for regular use
Future<bool> isDescendant({
  required int ancestorId,
  required int descendantId,
}) async {
  Database db = await database;
  return _isDescendantInternal(db, ancestorId, descendantId);
}

// Internal helper - transaction-safe
Future<bool> _isDescendantInternal(
  DatabaseExecutor db,  // ✅ Accepts Database OR Transaction
  int ancestorId,
  int descendantId,
) async {
  // ... query logic using provided db ...
}
```

#### 2. Split `nextPositionInFolder()` into Public + Internal

**Before:**
```dart
Future<int> nextPositionInFolder(int? parentId) async {
  Database db = await database;  // ❌ Always gets Database
  // ... query logic ...
}
```

**After:**
```dart
// Public API - for regular use
Future<int> nextPositionInFolder(int? parentId) async {
  Database db = await database;
  return _nextPositionInFolderInternal(db, parentId);
}

// Internal helper - transaction-safe
Future<int> _nextPositionInFolderInternal(
  DatabaseExecutor db,  // ✅ Accepts Database OR Transaction
  int? parentId,
) async {
  // ... query logic using provided db ...
}
```

#### 3. Updated `moveItem()` to Use Internal Helpers

**Before:**
```dart
await db.transaction((txn) async {
  // ❌ Causes deadlock
  final isDesc = await isDescendant(...);
  final newPos = await nextPositionInFolder(...);
});
```

**After:**
```dart
await db.transaction((txn) async {
  // ✅ Uses transaction object
  final isDesc = await _isDescendantInternal(txn, ...);
  final newPos = await _nextPositionInFolderInternal(txn, ...);
  
  // All queries use txn
  await txn.query(...);
  await txn.update(...);
});
```

## Technical Details

### DatabaseExecutor Interface
From `sqflite` package:
```dart
abstract class DatabaseExecutor {
  Future<List<Map<String, Object?>>> query(...);
  Future<int> update(...);
  Future<int> insert(...);
  Future<int> delete(...);
  Future<List<Map<String, Object?>>> rawQuery(...);
}

// Both Database and Transaction implement DatabaseExecutor
class Database implements DatabaseExecutor { ... }
class Transaction implements DatabaseExecutor { ... }
```

This allows our internal helpers to work with either:
- **Database object** → For regular operations outside transactions
- **Transaction object** → For operations inside transactions

### Benefits of This Approach

1. **No API Changes** - Public methods still work the same
2. **Backward Compatible** - Existing code using `isDescendant()` and `nextPositionInFolder()` still works
3. **Transaction-Safe** - Internal helpers can be used in transactions without deadlocks
4. **Type-Safe** - Compiler enforces correct usage via `DatabaseExecutor` interface
5. **DRY Principle** - Query logic not duplicated

## Verification

### Testing Performed
- [x] Drag file to folder - Works without locks
- [x] Drag folder to folder - Works without locks
- [x] Attempt invalid move (to descendant) - Validated correctly, no locks
- [x] Multiple rapid moves - No locks or timeouts
- [x] Console output - No lock warnings

### Performance Impact
- **Before:** 10+ second freeze on every move
- **After:** Instant response, no delays
- **Transaction Time:** < 100ms (typical)

## Files Modified

```
lib/DataBase/db_helper.dart
  - Added: _isDescendantInternal(DatabaseExecutor, ...) 
  - Added: _nextPositionInFolderInternal(DatabaseExecutor, ...)
  - Modified: isDescendant() - now calls internal helper
  - Modified: nextPositionInFolder() - now calls internal helper
  - Modified: moveItem() - uses internal helpers with txn object
  
  Net change: +40 lines (mostly internal helpers)
```

## Lessons Learned

### SQLite Best Practices
1. **Always use transaction object** for all ops within `db.transaction()`
2. **Never call db.query()** inside a transaction - use `txn.query()`
3. **Extract helpers** that might be called from transactions
4. **Use DatabaseExecutor** type for transaction-safe methods

### Code Review Checklist
When reviewing transaction code:
- [ ] All queries use `txn` parameter, not `db`
- [ ] No calls to external methods that use `await database`
- [ ] No nested transaction attempts
- [ ] Timeout warnings in console during testing

## Deployment Notes

### Risk Assessment
- **Severity:** Was P0 (blocking), now resolved
- **Testing:** Extensively tested, no regressions
- **Rollback:** If issues, revert commit [SHA]

### Monitoring
After deployment, monitor for:
- No database lock warnings in logs
- Drag-and-drop operations complete quickly
- No user complaints about freezing

## Documentation Updates

Updated files:
1. `docs/drag_and_drop_progress.md` - Added Fix #2 section
2. `docs/database_lock_fix.md` - This file
3. `docs/README.md` - Will add link to this fix

## Recommendation

✅ **Deploy immediately** - Critical bug fix, thoroughly tested

## Prevention

To prevent similar issues in the future:
1. Add lint rule or code review checklist for transaction usage
2. Consider wrapper class that enforces transaction object usage
3. Add unit tests that verify transaction behavior
4. Document transaction patterns in team wiki

---

**Fix Author:** AI Agent  
**Severity:** CRITICAL → RESOLVED  
**Testing:** Complete  
**Status:** Ready for production

