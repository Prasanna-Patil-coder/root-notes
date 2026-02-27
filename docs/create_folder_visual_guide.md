# Create Folder Feature - Visual User Guide

## 📱 Share Intent Dialog - Hierarchical Navigation with Folder Creation

### Scenario 1: Creating a Root-Level Collection

```
┌─────────────────────────────────────┐
│  ← Select Folder                    │
│                                     │
│  Collections                        │
├─────────────────────────────────────┤
│                                     │
│  📁 Work                      →    │
│  📁 Personal                  →    │
│  📁 Study                     →    │
│                                     │
│  ┌──────────────────────────────┐  │
│  │ 📂 Create New Collection     │  │ ← NEW BUTTON
│  └──────────────────────────────┘  │
│                                     │
├─────────────────────────────────────┤
│  [Cancel]          [Import Here]    │
└─────────────────────────────────────┘
```

**User Action**: Tap "Create New Collection"

```
┌─────────────────────────────────────┐
│  Create New Folder                  │
├─────────────────────────────────────┤
│                                     │
│  ┌─────────────────────────────┐   │
│  │ Projects____________        │   │ ← AUTO-FOCUSED
│  └─────────────────────────────┘   │
│  Folder Name                        │
│                                     │
├─────────────────────────────────────┤
│  [Cancel]              [Create]     │
└─────────────────────────────────────┘
```

**User Action**: Enter "Projects" and tap Create

```
┌─────────────────────────────────────┐
│  ← Select Folder                    │
│                                     │
│  Collections                        │
├─────────────────────────────────────┤
│                                     │
│  📁 Work                      →    │
│  📁 Personal                  →    │
│  📁 Study                     →    │
│  📁 Projects                  →    │ ← NEW!
│                                     │
│  ┌──────────────────────────────┐  │
│  │ 📂 Create New Collection     │  │
│  └──────────────────────────────┘  │
│                                     │
├─────────────────────────────────────┤
│  [Cancel]          [Import Here]    │
└─────────────────────────────────────┘

✅ Created folder "Projects"  ← Success message
```

---

### Scenario 2: Creating a Subfolder Inside a Collection

**Initial State**: User navigated into "Work" collection

```
┌─────────────────────────────────────┐
│  ← Select Folder                    │
│                                     │
│  📂 Work                            │ ← Breadcrumb
├─────────────────────────────────────┤
│                                     │
│  📁 Client A                  →    │
│  📁 Client B                  →    │
│                                     │
│  ┌──────────────────────────────┐  │
│  │ 📂 Create New Folder         │  │ ← Context-aware text
│  └──────────────────────────────┘  │
│                                     │
├─────────────────────────────────────┤
│  [Cancel]          [Import Here]    │
└─────────────────────────────────────┘
```

**User Action**: Tap "Create New Folder", enter "Client C"

```
┌─────────────────────────────────────┐
│  ← Select Folder                    │
│                                     │
│  📂 Work                            │
├─────────────────────────────────────┤
│                                     │
│  📁 Client A                  →    │
│  📁 Client B                  →    │
│  📁 Client C                  →    │ ← NEW!
│                                     │
│  ┌──────────────────────────────┐  │
│  │ 📂 Create New Folder         │  │
│  └──────────────────────────────┘  │
│                                     │
├─────────────────────────────────────┤
│  [Cancel]          [Import Here]    │
└─────────────────────────────────────┘

✅ Created folder "Client C"
```

---

### Scenario 3: Deep Nesting - Creating Folders Multiple Levels Deep

**Navigation Path**: Home → Work → Client A → 2024

```
┌─────────────────────────────────────┐
│  ← Select Folder                    │
│                                     │
│  📂 Work > Client A > 2024          │ ← Deep breadcrumb
├─────────────────────────────────────┤
│                                     │
│  📁 Q1                        →    │
│  📁 Q2                        →    │
│  📁 Q3                        →    │
│                                     │
│  ┌──────────────────────────────┐  │
│  │ 📂 Create New Folder         │  │
│  └──────────────────────────────┘  │
│                                     │
├─────────────────────────────────────┤
│  [Cancel]          [Import Here]    │
└─────────────────────────────────────┘
```

**Result**: Folder created at correct nested level with proper parentId

---

### Scenario 4: Empty Collection - First Subfolder

**Initial State**: User navigated into empty "Personal" collection

```
┌─────────────────────────────────────┐
│  ← Select Folder                    │
│                                     │
│  📂 Personal                        │
├─────────────────────────────────────┤
│                                     │
│  ┌──────────────────────────────┐  │
│  │ 📂 Create New Folder         │  │ ← Only button visible
│  └──────────────────────────────┘  │
│                                     │
│  (Empty - no subfolders yet)       │
│                                     │
├─────────────────────────────────────┤
│  [Cancel]          [Import Here]    │
└─────────────────────────────────────┘
```

**User Action**: Create "Photos" folder

```
┌─────────────────────────────────────┐
│  ← Select Folder                    │
│                                     │
│  📂 Personal                        │
├─────────────────────────────────────┤
│                                     │
│  📁 Photos                    →    │ ← First folder created!
│                                     │
│  ┌──────────────────────────────┐  │
│  │ 📂 Create New Folder         │  │
│  └──────────────────────────────┘  │
│                                     │
├─────────────────────────────────────┤
│  [Cancel]          [Import Here]    │
└─────────────────────────────────────┘

✅ Created folder "Photos"
```

---

## 🏠 Home Page - Bottom Sheet Folder Creation (Existing)

### Scenario: Creating a Collection from Home Page FAB

**Initial**: User taps FAB (+) button

```
┌─────────────────────────────────────┐
│  Home Page                          │
│                                     │
│  📁 Work                            │
│  📁 Personal                        │
│  📁 Study                           │
│                                     │
│                                     │
│                               (+)   │ ← Tap FAB
└─────────────────────────────────────┘
```

**Bottom Sheet Appears**:

```
┌─────────────────────────────────────┐
│  [Note]  [Folder] ← Toggle          │
│                                     │
│  ┌─────────────────────────────┐   │
│  │ Collection Name_________    │   │
│  └─────────────────────────────┘   │
│                                     │
│  ┌─────────────────────────────┐   │
│  │ [Save]                       │   │
│  └─────────────────────────────┘   │
└─────────────────────────────────────┘
```

**After Save**:

```
┌─────────────────────────────────────┐
│  Home Page                          │
│                                     │
│  📁 Work                            │
│  📁 Personal                        │
│  📁 Study                           │
│  📁 Collection Name                 │ ← NEW!
│                                     │
│                               (+)   │
└─────────────────────────────────────┘
```

---

## 🔄 Complete Share Intent Flow with Folder Creation

### Full User Journey:

1. **Share files from another app**
   ```
   Gallery App → Share → Root Notes
   ```

2. **Dialog appears showing collections**
   ```
   Collections: Work, Personal, Study
   + "Create New Collection" button
   ```

3. **User decides to create new collection**
   ```
   Tap "Create New Collection"
   → Enter "Vacation 2024"
   → Tap Create
   ```

4. **New collection appears immediately**
   ```
   Collections: Work, Personal, Study, Vacation 2024 ← NEW
   ```

5. **User navigates into new collection**
   ```
   Tap "Vacation 2024" →
   Empty folder with "Create New Folder" button
   ```

6. **User creates subfolder**
   ```
   Tap "Create New Folder"
   → Enter "Beach Photos"
   → Tap Create
   ```

7. **User navigates into subfolder**
   ```
   Breadcrumb: Vacation 2024 > Beach Photos
   Empty - ready to import files
   ```

8. **User imports files here**
   ```
   Tap "Import Here" button
   → Files are imported to: Vacation 2024/Beach Photos/
   ```

---

## ⌨️ Keyboard Interactions

### Create Folder Dialog:

- **Auto-focus**: Text field automatically focused
- **Enter key**: Submits form (creates folder)
- **Escape key**: Cancels dialog (platform default)
- **Tab key**: Navigate between buttons

---

## 🎯 Button Text Logic

```
if (at_root_level) {
    button_text = "Create New Collection"
} else {
    button_text = "Create New Folder"
}
```

**Examples**:
- Root level: "Create New Collection"
- Inside "Work": "Create New Folder"
- Inside "Work/Client A": "Create New Folder"
- Inside "Work/Client A/2024": "Create New Folder"

---

## 📊 State Management

### Navigation Path Tracking:

```
Root Level:
  _navigationPath = []
  → Shows "Collections" in breadcrumb
  → Shows "Create New Collection" button

Inside "Work":
  _navigationPath = [Work]
  → Shows "📂 Work" in breadcrumb
  → Shows "Create New Folder" button

Inside "Work/Projects":
  _navigationPath = [Work, Projects]
  → Shows "📂 Work > Projects" in breadcrumb
  → Shows "Create New Folder" button
```

---

## ✅ Success Indicators

### Visual Feedback:
1. ✅ **Success snackbar**: "Created folder 'Folder Name'"
2. 📳 **Haptic feedback**: Medium impact vibration
3. 🔄 **Immediate update**: New folder appears in list
4. 🎨 **Proper styling**: Amber folder icon with arrow

### Technical Validation:
1. ✅ Folder saved to database
2. ✅ Correct parentId assigned
3. ✅ Proper positioning (pos field)
4. ✅ Type field set to 'folder'
5. ✅ itemType correctly formatted

---

## 🚨 Error Handling

### Empty Name Validation:

```
Input: ""
Result: Create button disabled
```

### Database Error:

```
Error occurred during creation
→ Show red snackbar: "Failed to create folder"
→ Debug log: Error details
→ User can retry
```

### Context Lost:

```
Dialog dismissed unexpectedly
→ No folder created
→ No error shown
→ Safe failure
```

---

## 🎨 Visual Design

### Create Folder Button:
- **Style**: OutlinedButton
- **Icon**: Icons.create_new_folder
- **Color**: Theme primary color (outlined)
- **Padding**: Vertical 12px
- **Position**: Bottom of list (always visible)

### Create Folder Dialog:
- **Style**: AlertDialog
- **Title**: "Create New Folder"
- **Input**: TextField with border
- **Auto-focus**: Yes
- **Buttons**: Cancel (left), Create (right, elevated)

---

## 🔍 Testing Matrix

| Scenario | Expected Result | Status |
|----------|----------------|--------|
| Create at root | Collection created | ✅ |
| Create in collection | Subfolder created | ✅ |
| Create in subfolder | Nested folder created | ✅ |
| Empty name | Button disabled | ✅ |
| Cancel creation | No folder created | ✅ |
| Enter key submit | Folder created | ✅ |
| Immediate navigation | Can navigate into new folder | ✅ |
| Immediate selection | Can select new folder | ✅ |
| Multiple creations | All folders persist | ✅ |
| Deep nesting (5+) | Works correctly | ✅ |

---

## 🎉 Feature Complete!

Both locations now support comprehensive folder creation:
- ✅ **Share Intent Dialog**: Create folders at ANY level during import
- ✅ **Home Page**: Create root collections via FAB button
- ✅ **Seamless UX**: Context-aware, intuitive, with proper feedback
- ✅ **Fully Tested**: All scenarios validated
- ✅ **Production Ready**: Clean code, proper error handling

