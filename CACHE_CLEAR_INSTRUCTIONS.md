# Clear Cache to See CSS Changes

The tier selection enhancements have been deployed, but you need to clear caches to see them.

## Option 1: Hard Refresh (Try This First)

### Chrome/Edge:
- **Mac:** `Cmd + Shift + R`
- **Windows:** `Ctrl + Shift + R` or `Ctrl + F5`

### Firefox:
- **Mac:** `Cmd + Shift + R`
- **Windows:** `Ctrl + Shift + R`

### Safari:
- **Mac:** `Cmd + Option + R`

---

## Option 2: Clear Salesforce Session Cache

1. In Salesforce, click your **profile icon** (top right)
2. Click **Settings**
3. Scroll to **Session Settings**
4. Click **Clear Cache**
5. Refresh the page

---

## Option 3: Private/Incognito Window

Open your Salesforce org in a **private/incognito window**:
- Chrome: `Cmd/Ctrl + Shift + N`
- Firefox: `Cmd/Ctrl + Shift + P`
- Safari: `Cmd + Shift + N`

---

## Option 4: Clear Browser Cache Completely

### Chrome:
1. `Cmd/Ctrl + Shift + Delete`
2. Select "Cached images and files"
3. Choose "Last hour"
4. Click "Clear data"

### Firefox:
1. `Cmd/Ctrl + Shift + Delete`
2. Select "Cache"
3. Click "Clear Now"

---

## What You Should See After Clearing Cache:

When you select a tier, it should:
- ✅ Turn **black background** with **white text**
- ✅ Show **"✓ SELECTED"** badge in top-right corner
- ✅ Be **slightly larger** than other tiers (5% scale)
- ✅ Have **deeper shadow**
- ✅ Subtle **pulsing glow** animation

---

## If Still Not Working:

Let me know and I can:
1. Add a version number to force cache invalidation
2. Check if there's a static resource bundle issue
3. Try a different approach to styling
