# Breadcrumb Drag & Drop - Quick Guide

## 🎯 What It Does
Drag files or folders onto breadcrumb navigation items to quickly move them to parent folders.

## 📱 How to Use

### Step 1: Long Press & Drag
```
Current Location: Home > Documents > Work > Projects

[📁 Report.pdf]  ← Long press this file
```

### Step 2: Drag Over Breadcrumb
```
Breadcrumb Trail:
[Home] > [Documents] > [Work] > Projects
         ↑
    Drag file here
    (highlights when hovering)
```

### Step 3: Drop
```
✅ Success!
"Moved Report.pdf to Documents"

File is now at: Home > Documents > Report.pdf
```

## ✨ Visual Feedback

### When Dragging
```
Before:
[Home] > [Documents] > [Work] > Projects
         ─────────

While Hovering:
[Home] > [Documents] > [Work] > Projects
         ┏━━━━━━━━━┓
         ┃Documents┃  ← Blue border + light background
         ┗━━━━━━━━━┛
```

### Feedback Messages

**Success** (Green):
```
✓ Moved "Report.pdf" to Documents
```

**Error** (Red):
```
✗ Failed to move item: Database error
```

**Warning** (Orange):
```
⚠ Cannot move a folder into its own subfolder
```

## 🚫 What You Can't Do

### 1. Drop on Current Folder
```
Current: Home > Documents > Work > [Projects]
                                    ─────────
                                    Can't drop here
                                    (Use folder items instead)
```

### 2. Move Folder Into Itself
```
❌ Can't do this:
Drag: [Projects] folder
Drop on: Projects > Subfolder
         (Projects is ancestor of Subfolder)
```

### 3. Drop on Same Location
```
❌ Can't do this:
Current: Home > Work
Drag: file.pdf (already in Work)
Drop on: [Work] breadcrumb
```

## 💡 Pro Tips

### 1. Quick Move to Root
```
Anywhere in the app → Drag to [Home] breadcrumb
```

### 2. Move Multiple Levels Up
```
Current: Home > A > B > C > D > E
Drag file from E → Drop on [A] breadcrumb
Instant 4-level move!
```

### 3. Reorganize Efficiently
```
1. Navigate deep: Home > Work > 2024 > Q4 > Reports
2. Drag old reports to [2024] or [Work]
3. No need to navigate back manually
```

### 4. Works with Folders Too
```
Drag entire folder hierarchies:
[ProjectArchive] folder → [Home] breadcrumb
Moves folder + all its contents
```

## 🎨 Theme Support

### Light Mode
- Border: Blue (#2196F3)
- Background: Light blue (30% opacity)
- Text: Primary color

### Dark Mode
- Border: Light blue
- Background: Dark blue (30% opacity)
- Text: Light primary color

## ⌨️ Keyboard & Accessibility

- **Touch**: Long-press and drag
- **Navigation**: Breadcrumbs still clickable for navigation
- **Screen Readers**: Maintains semantic structure
- **Large Touch Targets**: 48px minimum

## 🔧 Technical Features

### Performance
- ⚡ Instant visual feedback (<200ms)
- ⚡ Smooth animations
- ⚡ No lag during drag operations

### Safety
- 🛡️ Validates all moves before executing
- 🛡️ Prevents circular folder references
- 🛡️ Handles database errors gracefully
- 🛡️ Supports undo (via system back)

### Integration
- ✅ Works with existing drag-to-folder feature
- ✅ Compatible with search/filter
- ✅ Disabled during selection mode
- ✅ Respects folder permissions

## 📊 Common Use Cases

### Case 1: File Organization
```
Scenario: Organize downloaded files
1. Files in: Home > Downloads > [file1.pdf, file2.pdf]
2. Drag file1.pdf → [Home] breadcrumb
3. Drag file2.pdf → [Work] folder in list
4. Result: Organized in seconds!
```

### Case 2: Archive Old Projects
```
Scenario: Move old project folders
1. In: Home > Projects > ActiveProjects > OldProject
2. Create Archive folder in Projects
3. Drag OldProject → [Projects] breadcrumb
4. Then drag into Archive folder
5. Clean workspace!
```

### Case 3: Fix Misplaced Items
```
Scenario: File in wrong nested folder
Current: Home > A > B > C > D > file.pdf
Should be: Home > A > file.pdf
Solution: Drag file.pdf → [A] breadcrumb
Done in one step!
```

## 🎓 Learning Curve

**Beginner**: Discover by accident while dragging
**Intermediate**: Use occasionally for quick moves
**Advanced**: Primary method for file organization

---

**Tip**: The breadcrumb trail shows your path. Think of it as both navigation AND a quick-move target!

