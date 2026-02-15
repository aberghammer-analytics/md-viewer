# Fix Close Protection Bug

## Problem

When editing a file and closing the window without saving, the app shows a dialog with "OK" and "Cancel" buttons that don't work. The expected behavior is a custom modal with "Cancel", "Don't Save", and "Save As" options.

## Root Cause

The Tauri capabilities file (`src-tauri/capabilities/default.json`) is missing the `core:window:allow-on-close-requested` permission. Without it, `appWindow.onCloseRequested()` silently fails to register, so the custom close intercept never fires. The dialog users see is a native webview fallback, not the custom HTML modal.

## Secondary Issues

1. **`pendingClose` flag gets stuck** — Only the Cancel button resets `pendingClose = false`. If a close attempt fails (e.g., Save As cancelled), the flag remains `true` and the modal never shows again on subsequent close attempts.

2. **Save As cancellation still closes** — The Save As handler calls `appWindow.close()` unconditionally, even when the user cancels the file picker dialog.

## Design

### Change 1: Add missing permission

**File:** `src-tauri/capabilities/default.json`

Add `"core:window:allow-on-close-requested"` to the permissions array.

### Change 2: Fix pendingClose flag management

**File:** `src/main.js` — `setupCloseProtection()`

Reset `pendingClose = false` in all three modal button handlers (Cancel, Don't Save, Save As), not just Cancel. This ensures the flag is clean regardless of outcome.

### Change 3: Guard Save As close behind successful save

**File:** `src/main.js` — Save As modal button handler

Only call `appWindow.close()` if `saveFileAs()` returns a valid path and the save succeeds. If the user cancels the file picker, reset `pendingClose` so the modal can trigger again on the next close attempt.

## Files Changed

| File | Change |
|------|--------|
| `src-tauri/capabilities/default.json` | Add `core:window:allow-on-close-requested` |
| `src/main.js` | Fix `pendingClose` reset + guard Save As close |
