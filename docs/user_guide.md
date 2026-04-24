# Drag-and-Drop: User Guide

## How to Move Files and Folders

### Quick Start
1. **Long-press** on any file or folder (hold for ~1 second)
2. Item becomes draggable and follows your finger
3. **Drag over a folder** - watch for the blue border
4. **Release** to drop the item into that folder
5. Success! The item is now inside the folder

### Visual Cues

#### When You Start Dragging
- 🎯 Original item becomes semi-transparent (ghosted)
- 📱 A copy follows your finger
- ✋ Slight haptic vibration confirms drag started

#### When Hovering Over a Folder
- 🔵 **Blue border** appears around the folder
- 💡 This means "drop here to move inside"

#### When You Drop
- ✅ **Green notification** appears: "Moved 'File.pdf' to 'Folder Name'"
- 📱 Success haptic vibration
- 🔄 List refreshes automatically

#### If Drop is Invalid
- ⚠️ **Orange notification** explains why (e.g., "Cannot move folder into itself")
- 📱 Error haptic vibration
- ↩️ Item returns to original position

## Where It Works

✅ **Grid View** - Drag between folder cards  
✅ **List View (Alphabetical)** - Drag between list items  
✅ **List View (Position)** - Drag to folders (reordering still works separately)  
✅ **Search Results** - Can drag search results to folders  

❌ **Selection Mode** - Drag disabled when checkboxes are visible

## What You Can Move

✅ **Files** → Into folders  
✅ **Folders** → Into other folders (creates nesting)  
❌ **Folder into itself** - Blocked  
❌ **Folder into its own subfolders** - Blocked  

## Selection Mode vs. Drag Mode

### ❓ How do I select multiple items now?

**Before the fix:** Long-press activated selection mode  
**After the fix:** Long-press starts drag-and-drop

**To access selection mode:** Tap the **checklist icon** (📋) in the top toolbar

### Selection Mode Features
When in selection mode (after tapping 📋):
- ✅ Tap items to check/uncheck them
- ✅ "Select All" button in toolbar
- ✅ "Delete" button for selected items
- ❌ Drag-and-drop is disabled in this mode

To exit selection mode: Tap the ❌ in the top-left

## Tips & Tricks

### 💡 Quick Tips
- **Hold longer:** If drag doesn't start, hold a bit longer (~1 second)
- **Smooth drag:** Keep your finger on the item while dragging
- **Check the border:** Blue border = valid drop target
- **Watch notifications:** They confirm successful moves

### ⚡ Power User Tips
1. **Organize on the go:** Drag files into folders as you review them
2. **Create folder hierarchies:** Nest folders by dragging one into another
3. **Bulk operations:** Use selection mode (📋) for moving many items at once
4. **Undo a move:** Just drag the item back to where it was

## Troubleshooting

### Problem: Drag doesn't start
**Solutions:**
- Hold longer (full 1 second)
- Make sure you're not in selection mode (no checkboxes visible)
- Try in a different view mode (grid vs list)

### Problem: Can't drop on a folder
**Check:**
- Is there a blue border? (If not, it won't accept the drop)
- Are you trying to drop a folder into itself or its subfolder? (Not allowed)

### Problem: Item disappeared
**Steps:**
1. Check inside the folder you dropped on
2. If not there, close and reopen the app
3. Check the database or contact support

### Problem: "Cannot move folder into its own subfolder"
**Explanation:**
You're trying to move a parent folder into one of its children. This would create an impossible loop.

**Example:**
```
Folder A
  └─ Folder B
      └─ Folder C

❌ Can't drag Folder A into Folder C (C is inside A)
✅ Can drag Folder A into a different folder
```

## Examples

### Example 1: Organize PDF Files
```
Before:
📁 Documents (root)
  📄 Invoice-2024.pdf
  📄 Receipt-March.pdf
  📁 Receipts/

After dragging receipts into folder:
📁 Documents (root)
  📄 Invoice-2024.pdf
  📁 Receipts/
    📄 Receipt-March.pdf
```

### Example 2: Create Nested Folders
```
Before:
📁 Projects (root)
  📁 Project-A/
  📁 Archive/

After dragging Project-A into Archive:
📁 Projects (root)
  📁 Archive/
    📁 Project-A/
```

### Example 3: Bulk Move with Selection Mode
```
For moving many files:
1. Tap 📋 (checklist) in toolbar
2. Tap each file to select it
3. Tap "Move" or use menu option
4. Select destination folder

For moving one file:
1. Just long-press and drag it
```

## Keyboard/Mouse Support (if applicable)
- **Desktop:** Right-click → "Move to..." (future enhancement)
- **Tablet:** Stylus long-press works same as finger
- **Accessibility:** Voice commands TBD

## Need Help?
- See **[Testing Guide](drag_and_drop_testing.md)** for detailed scenarios
- See **[Long-Press Fix](long_press_fix.md)** for recent changes
- Contact support if issues persist

---

**Last Updated:** November 2, 2025  
**Feature Version:** 1.0 (with long-press conflict fix)

