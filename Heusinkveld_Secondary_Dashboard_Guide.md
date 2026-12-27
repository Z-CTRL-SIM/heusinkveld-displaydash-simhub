# Unlocking and Customizing the Heusinkveld DisplayDash Secondary Dashboard in SimHub

This comprehensive step-by-step guide explains how to unlock the built-in **Heusinkveld DisplayDash Secondary Dashboard** (the lower rotary and button control screen) in **SimHub Dash Studio** for full customization—completely free of third-party subscription plugins like the Lovely Plugin.

---

## Why the Native Heusinkveld Dashboard is Hidden by Default

SimHub includes the official Heusinkveld Secondary Dashboard out of the box, and you can select it under **Devices -> Heusinkveld DisplayDash -> LCD -> Secondary dashboard (split)**. However, it does not appear in the **Dash Studio** overview for editing. 

There are two technical reasons for this:
1. **Hardware Lock (`.device-scope.json`):** The template folder contains a control file ending in `.device-scope.json`, which binds the dashboard exclusively to the hardware device and hides it from the general Dash Studio editor list.
2. **System GUID (`Id`):** The main `.djson` file uses a hardcoded internal UUID (`ca22a421-f5d7-44a1-9f5a-68f16ba045f6`) and the folder prefix `Vendor`, which flags it as a protected vendor template.

---

## Part 1: Unlocking the Dashboard for SimHub Dash Studio

Follow these steps to create an unlocked, fully editable copy of the native Heusinkveld Secondary Dashboard.

### Step 1: Duplicate the Original Vendor Template Folder
1. Open Windows File Explorer and navigate to your SimHub templates directory:
   ```text
   C:\Program Files (x86)\SimHub\DashTemplates\
   ```
2. Scroll to the very bottom of the folder list and locate the folder:
   ```text
   VendorHeusinkveldDisplayDash
   ```
3. Copy this folder (`Ctrl + C`), paste it directly into the same `DashTemplates` directory (`Ctrl + V`), and rename the new folder (making sure to **remove** the `Vendor` prefix), for example:
   ```text
   Heusinkveld Native Custom
   ```

### Step 2: Rename the Main Dashboard File
1. Open your newly created folder `C:\Program Files (x86)\SimHub\DashTemplates\Heusinkveld Native Custom\`.
2. Rename the main dashboard file inside from `VendorHeusinkveldDisplayDash.djson` (or `Heusinkveld Display Dash.djson`) to match your new folder name exactly:
   ```text
   Heusinkveld Native Custom.djson
   ```
   > **Important:** Do **not** rename the sub-widget files `DataDigit.djson` and `DataDigit Small.djson`! The main dashboard references these exact filenames internally for the 12 rotaries and 5 bottom buttons.

### Step 3: Delete the Hardware Lock and Cache Files
Inside your new `Heusinkveld Native Custom` folder, delete the following files:
1. **Delete the `.device-scope.json` file:** (e.g., `VendorHeusinkveldDisplayDash.djson.device-scope.json`). As long as a `.device-scope.json` file exists in this folder, SimHub will hide the dashboard in Dash Studio.
2. **Delete any `.metadata` files:** (e.g., `*.djson.metadata`). Deleting the cached metadata forces SimHub to re-index the `.djson` file on the next startup.

### Step 4: Assign a Unique GUID (`Id`) and Title in the `.djson` File
1. Open `Heusinkveld Native Custom.djson` in a text editor (such as Notepad, VS Code, or Emacs).
   *(Tip: If the file is a single minified line, you can format it in Emacs using `M-x json-pretty-print-buffer` or in PowerShell).*
2. Search (`Ctrl + F`) for the dashboard `"Id"`:
   ```json
   "Id": "ca22a421-f5d7-44a1-9f5a-68f16ba045f6"
   ```
   Change a few characters in this UUID (or replace it with a new GUID) so it does not collide with the built-in Heusinkveld template, for example:
   ```json
   "Id": "ee30d1c4-346a-4612-8007-404b5a049c88"
   ```
3. Scroll to the very end of the file into the `"Metadata"` block and update the `"Title"` (and optionally `"Author"`):
   ```json
   "Title": "Heusinkveld Native Custom",
   "Description": "Display Dash SimHub Dashboard",
   "Author": "Custom",
   ```
4. Save the file (`Ctrl + S`).

### Step 5: Restart SimHub and Assign the Secondary Dashboard
1. Restart SimHub completely.
2. Go to **Dash Studio -> Dashboards** on the left sidebar. Your new **Heusinkveld Native Custom** dashboard will now appear in the list with an **Edit dashboard** button.
3. Go to **Devices -> Heusinkveld DisplayDash -> LCD** and select **Heusinkveld Native Custom** in the **Secondary dashboard (split)** dropdown menu.

---

## Part 2: Understanding the Dashboard Architecture

Before customizing, it helps to understand how Heusinkveld structured this dashboard:

1. **Main Dashboard (`Heusinkveld Native Custom.djson`):**
   * Contains two screens: **`Main`** (Layer 1) and **`Fn`** (Layer 2). They switch automatically by reading the DisplayDash hardware layer button state via HID byte:
     ```javascript
     var layer = gethidmessagebyte('0x30B7,0x100C,0x0001,0x0004', '*', 19);
     ```
   * Uses SimHub's `SettingsBuilder` (accessible via **Edit dashboard options** under Devices) to store user settings in a global JavaScript object `globalThis.__settings[Layer][Row][Column]`.
   * Contains 12 embedded widget instances (`1.1` to `3.4`) pointing to `DataDigit.djson` (for the 12 rotaries) and 5 instances (`4.1` to `4.5`) pointing to `DataDigit Small.djson` (for the bottom button row).
2. **Sub-Widgets (`DataDigit.djson` & `DataDigit Small.djson`):**
   * Receive five variables from the parent dashboard: `Push`, `Label`, `Color`, `Widget`, and `Icon`.
   * Contain individual screens for each widget style (`NoBox`, `Label Push`, `Circular Push`, `Box +- Push`, `Brake Bias`, `TC`, `ABS`, `None`) activated via `[variable.Widget] == '...'`.

---

## Part 3: Replacing Static Push/Label Text with Live SimHub Telemetry

You can display live telemetry (e.g., iRacing Force Feedback strength, Engine Map, Fuel Laps, or System/App Volume) inside any standard rotary box (`Box`, `Box +-`, `Circular`) while keeping the static text from **Edit dashboard options** as a fallback when no game is running.

### Step-by-Step in Dash Studio
1. In SimHub, go to **Dash Studio**, find **Heusinkveld Native Custom**, and click **Edit dashboard**.
2. In the **Overview** panel (bottom left), select either **Main** (Layer 1) or **Fn** (Layer 2).
3. In the **Screen hierarchy** tree (right side) or directly on the canvas, click the desired rotary widget (e.g., `1.1` under `Top Row` for Row 1, Column 1).
4. In the **Properties** panel (bottom right), scroll down to the bottom and click **EDIT VARIABLES TO BE PASSED TO THE WIDGET** next to *Variables*.
5. In the **Widgets variables** popup window, locate **Push** (lower value text) or **Label** (upper title text) and click **EDIT**.
6. Make sure the formula editor is set to **JS (JavaScript)** mode (bottom left) and replace the default expression with your custom code.

> **Important Note on Data Types:** SimHub sub-widget variables (`variable.Push` and `variable.Label`) strictly require a **String** return value. If a property returns a raw number, convert it using `+ ''`, `+ '%'`, or `.toFixed(1)`, otherwise the text field will remain blank.

### Universal JavaScript Template (with Menu Fallback)
```javascript
// 1. Check if a game is running
if ($prop('DataCorePlugin.GameRunning')) {
    
    // 2. Fetch the SimHub property
    var val = $prop('YOUR_PROPERTY_NAME_HERE');
    
    // 3. Verify value is valid and return as a String
    if (val !== null && val !== undefined && val !== '') {
        return String(val);
    }
}

// 4. Fallback to the default value set in "Edit dashboard options"
// Array indices: [Layer (1=Main, 2=Fn)][Row (1-3)][Column (1-4)]
return globalThis.__settings[1][1][1].push;
```

### Ready-to-Use Code Examples
* **Windows System Master Volume (Always active, no `GameRunning` check needed):**
  ```javascript
  var val = $prop('DataCorePlugin.SystemVolume');
  if (val !== null && val !== undefined && val !== '') {
      return Math.round(Number(val)) + '%';
  }
  return globalThis.__settings[1][1][1].push;
  ```
* **iRacing Game Volume (Active when game is running):**
  ```javascript
  if ($prop('DataCorePlugin.GameRunning')) {
      var gameVol = $prop('DataCorePlugin.GameVolume');
      if (gameVol !== null && gameVol !== undefined) {
          return Math.round(Number(gameVol)) + '%';
      }
  }
  return globalThis.__settings[1][1][2].push;
  ```
* **iRacing Peak Force Feedback (Nm):**
  ```javascript
  if ($prop('DataCorePlugin.GameRunning')) {
      var ffb = $prop('GameRawData.Telemetry.dcPeakForceNm');
      if (ffb !== null && ffb !== undefined) {
          return Number(ffb).toFixed(1) + ' Nm';
      }
  }
  return globalThis.__settings[1][1][1].push;
  ```
* **External App Volume (e.g., CrewChief / Discord via `readtextfile`):**
  ```javascript
  var rawVol = readtextfile('C:\\Path\\To\\SoundVolumeView\\vol_cc.txt');
  if (rawVol !== null && rawVol !== undefined && rawVol.trim() !== '') {
      return rawVol.trim() + '%';
  }
  return globalThis.__settings[1][1][1].push;
  ```

---

## Part 4: Adding a Completely New Reusable Widget to the Dropdown Menu

If you want to create a dedicated telemetry widget (like the built-in `Brake Bias`, `TC`, and `ABS` widgets with animated pop-up numbers) and make it selectable in the **Edit dashboard options** dropdown menu for all rotaries:

### Step 1: Create the Widget Screen in `DataDigit.djson`
1. Open **Heusinkveld Native Custom** in Dash Studio, select any rotary widget (e.g., `1.1`), and click the blue **Edit widget** button in the **Properties** panel. This opens `DataDigit.djson` in a new editor tab.
2. In the **Overview** panel of `DataDigit`, right-click an existing telemetry screen (such as **TC** or **ABS**), duplicate it, and rename the new screen (e.g., `FFB`).
3. Select the new `FFB` screen, open the **Screen properties** tab on the right, and change its **Screen enabled** expression to:
   ```ncalc
   [variable.Widget] == 'FFB'
   ```
4. Expand the `FFB` screen in the **Screen hierarchy**, select the text items inside `Label` and `Push`, and update their text bindings (e.g., change `"TC"` to `"FFB"` and `[TCLevel]` to your desired SimHub property).
5. Save `DataDigit` (`Ctrl + S`).

### Step 2: Register the New Widget in `Heusinkveld Native Custom.djson`
To make your new widget (`FFB`) appear in the **Edit dashboard options** dropdown menu and work properly with visibility rules, open `Heusinkveld Native Custom.djson` in a text editor and use **Search & Replace** across all 6 occurrences of `ABS` (Main, Fn, and their mirrored Metadata blocks):

1. **Add to Dropdown Option Lists:**
   Search for:
   ```json
   {"Key":"ABS","Label":"ABS"}
   ```
   Replace with:
   ```json
   {"Key":"ABS","Label":"ABS"},{"Key":"FFB","Label":"FFB"}
   ```
2. **Update Visibility Formulas (`IsVisibleFormula`):**
   Search for:
   ```text
   [ScopedSettings.Widget.Key] == 'ABS'
   ```
   Replace with:
   ```text
   [ScopedSettings.Widget.Key] == 'ABS' || [ScopedSettings.Widget.Key] == 'FFB'
   ```
3. Save `Heusinkveld Native Custom.djson` and restart SimHub (or re-save the dashboard in Dash Studio to refresh the metadata). Your new widget is now selectable in the **Widget** dropdown menu under **Edit dashboard options**.