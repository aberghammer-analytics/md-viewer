# Fix Close Protection Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Fix the broken close protection so the custom "Unsaved Changes" modal appears and functions correctly when closing with unsaved edits.

**Architecture:** Three targeted fixes — one Tauri permission addition and two JS logic fixes in the same function. No new files, no architectural changes.

**Tech Stack:** Tauri v2 capabilities (JSON), vanilla JavaScript

---

### Task 1: Add missing Tauri permission

**Files:**
- Modify: `src-tauri/capabilities/default.json:6-17`

**Step 1: Add the permission**

In `src-tauri/capabilities/default.json`, add `"core:window:allow-on-close-requested"` to the permissions array after `"core:window:allow-set-title"`:

```json
{
  "$schema": "https://schemas.tauri.app/capability/2",
  "identifier": "default",
  "description": "Default capabilities for the markdown viewer",
  "windows": ["main"],
  "permissions": [
    "core:default",
    "core:window:default",
    "core:window:allow-close",
    "core:window:allow-destroy",
    "core:window:allow-set-title",
    "core:window:allow-on-close-requested",
    "dialog:default",
    "dialog:allow-confirm",
    "dialog:allow-save",
    "dialog:allow-ask",
    "opener:default"
  ]
}
```

**Step 2: Verify the JSON is valid**

Run: `python3 -c "import json; json.load(open('src-tauri/capabilities/default.json'))"`
Expected: No output (valid JSON).

**Step 3: Commit**

```bash
git add src-tauri/capabilities/default.json
git commit -m "fix: add on-close-requested permission for close protection"
```

---

### Task 2: Fix pendingClose flag and Save As cancellation

**Files:**
- Modify: `src/main.js:261-293` (the `setupCloseProtection` function)

**Step 1: Rewrite the setupCloseProtection function**

Replace the entire `setupCloseProtection` function (lines 261-293 of `src/main.js`) with this corrected version:

```javascript
async function setupCloseProtection() {
  if (!appWindow) return;

  // Modal button handlers
  elements.modalSaveAs.addEventListener('click', async () => {
    elements.unsavedModal.hidden = true;
    pendingClose = false;
    const path = await saveFileAs();
    if (path) {
      await invoke('save_file', { path, content: state.currentContent });
      state.originalContent = state.currentContent;
      updateDirtyState();
      await appWindow.close();
    }
    // If user cancelled the file picker, do nothing — they stay in the app
    // pendingClose is already reset so the modal can trigger again
  });

  elements.modalDontSave.addEventListener('click', async () => {
    elements.unsavedModal.hidden = true;
    pendingClose = false;
    state.isDirty = false;
    await appWindow.close();
  });

  elements.modalCancel.addEventListener('click', () => {
    elements.unsavedModal.hidden = true;
    pendingClose = false;
  });

  // Window close handler
  appWindow.onCloseRequested(async (event) => {
    if (state.isDirty && !pendingClose) {
      event.preventDefault();
      pendingClose = true;
      elements.unsavedModal.hidden = false;
    }
  });
}
```

Key changes from the original:
1. **Save As handler:** `pendingClose = false` reset added. `appWindow.close()` only called if save succeeds. Also updates `originalContent` and dirty state after save.
2. **Don't Save handler:** `pendingClose = false` reset added (was missing).
3. **Cancel handler:** Unchanged (already correct).

**Step 2: Verify no syntax errors**

Open the app to confirm it loads without console errors:

Run: `cd src-tauri && cargo tauri dev`

Open browser dev tools (Cmd+Option+I in the Tauri window) and check for JS errors in the console.

**Step 3: Commit**

```bash
git add src/main.js
git commit -m "fix: reset pendingClose flag and guard Save As close"
```

---

### Task 3: Manual verification

**Step 1: Test normal dirty close shows custom modal**

1. Run: `cd src-tauri && cargo tauri dev`
2. Open a markdown file
3. Switch to edit mode (Cmd+E)
4. Type some text
5. Click the window close button (red X)
6. **Expected:** Custom modal appears with "Cancel", "Don't Save", "Save As" buttons

**Step 2: Test Cancel button**

1. With the modal open, click "Cancel"
2. **Expected:** Modal closes, window stays open, edits preserved
3. Click close again
4. **Expected:** Modal appears again (pendingClose was properly reset)

**Step 3: Test Don't Save button**

1. Make edits, click close
2. Click "Don't Save"
3. **Expected:** Window closes immediately without saving

**Step 4: Test Save As with successful save**

1. Make edits, click close
2. Click "Save As", pick a file path, confirm
3. **Expected:** File saved, window closes

**Step 5: Test Save As with cancelled file picker**

1. Make edits, click close
2. Click "Save As", then cancel the file picker dialog
3. **Expected:** Modal is gone, window stays open
4. Click close again
5. **Expected:** Modal appears again (not stuck)

**Step 6: Test clean close (no edits)**

1. Open a file, don't edit
2. Click close
3. **Expected:** Window closes immediately, no modal
