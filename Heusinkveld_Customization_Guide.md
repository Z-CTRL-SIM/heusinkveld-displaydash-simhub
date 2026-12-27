# Heusinkveld Native Dashboard Customization Guide
**SimHub Dash Studio Customization Reference & Architecture**

---

## 1. System Architecture & How It Works

The Heusinkveld Native Secondary Dashboard uses a modular architecture consisting of a **parent dashboard** that embeds multiple instances of a **sub-dashboard (widget)**.

```
Devices -> Heusinkveld DisplayDash -> Secondary Dashboard
  │
  └── Heusinkveld Native Custom.djson (Parent Dashboard)
        │
        ├── SettingsBuilder (Defines "Edit dashboard options" UI)
        │     ├── Screen Selection (Main / Fn)
        │     ├── Row Adjustments (Sliders)
        │     └── Rotaries & Buttons (Widget, Icon, Label, Push, Color)
        │
        ├── globalThis.__settings (JS Object populated from $prop('Settings...'))
        │
        └── Embedded Widget Instances (1.1, 1.2, 1.3, etc.)
              │
              └── DataDigit.djson (Sub-Dashboard / Component)
                    ├── Dashboard Variables ([variable.Widget], [variable.Icon], ...)
                    └── Multiple Screens (NoBox, Label, Circular, Circular Push, ...)
                          └── Condition: ScreenEnabledExpression
```

### The Variable Pipeline
1. **User Options**: The user opens *Devices &rarr; Heusinkveld DisplayDash &rarr; Secondary dashboard &rarr; Edit dashboard options* and configures settings (e.g. `Widget = Circular`, `Icon = Discord`).
2. **Dashboard Variables**: In `Heusinkveld Native Custom.djson`, the `Settings` variable reads `$prop('Settings.Main.Row.Repeat00.Row.Rotaries.Repeat02.Rotary.Icon.Key')` and populates `globalThis.__settings[screen][row][rotary]`.
3. **Component Injection**: The specific widget item (e.g., `1.3`) injects these values into `DataDigit.djson` as component variables (`[variable.Widget]`, `[variable.Icon]`, `[variable.Label]`, `[variable.Push]`, `[variable.Color]`).
4. **Screen Activation**: `DataDigit.djson` evaluates the `ScreenEnabledExpression` of each screen in order. The first screen whose condition evaluates to `true` is displayed.
5. **Item Bindings**: Within the active screen, text formulas read `[variable.Push]` and `[variable.Label]`, while image formulas read `[variable.Icon]` to select the graphic.

---

## 2. Recipe: How to Add a New Widget

Follow these steps when creating a new widget layout or rotary style.

### Step 1: Create the Screen in `DataDigit.djson`
1. Open SimHub &rarr; **Dash Studio** &rarr; select **DataDigit** &rarr; click **Edit dashboard**.
2. Duplicate or copy an existing screen that is closest to your target layout (e.g., copy `Circular Push`).
3. Select your new screen tab at the bottom.
4. In the **Screen properties** panel on the right:
   * Change **Screen name** to a descriptive unique name (e.g., `Circular Push Icon`).
   * Scroll down to **Screen activation** &rarr; find **Condition** (`ScreenEnabledExpression`).

### Step 2: Set Non-Conflicting Screen Conditions
SimHub evaluates screens sequentially. If two screens share identical conditions, only the first one will ever trigger.

* **If creating a completely new dropdown widget choice:**
  ```ncalc
  [variable.Widget] == 'MyNewWidget'
  ```
* **If splitting an existing widget (e.g., showing an icon version when an icon is selected):**
  * **Screen with Icon (e.g. Screen 10):**
    ```ncalc
    [variable.Widget] == 'Circular' && [variable.Icon] != 'None' && [variable.Icon] != ''
    ```
  * **Original Screens without Icon (Screen 3 - Circular Push & Screen 4 - Circular):**
    Both text-only Circular screens must require no icon to avoid intercepting icon widgets:
    ```ncalc
    // Screen 3 (Circular Push):
    [variable.Widget] == 'Circular' && [variable.Label] != '' && ([variable.Icon] == 'None' || [variable.Icon] == '')

    // Screen 4 (Circular):
    [variable.Widget] == 'Circular' && [variable.Label] == '' && ([variable.Icon] == 'None' || [variable.Icon] == '')
    ```

### Step 3: Add the Widget to the Dashboard Options Menu
1. Open SimHub &rarr; **Dash Studio** &rarr; edit **Heusinkveld Native Custom**.
2. Click top menu: **Dashboard** &rarr; **Manage dashboard options panel ...**.
3. In the Settings Builder tree, expand:
   * **Main Settings** &rarr; **Rows** &rarr; **Rotaries** &rarr; **Rotary** &rarr; select **Widget**.
4. In the right pane, click **Edit combobox options**.
5. Click **+** (Add) and enter:
   * **Key**: The exact identifier checked in your screen formula (e.g., `MyNewWidget`).
   * **Label**: The display name shown to the user (e.g., `My New Widget`).
6. Repeat under **Fn Settings** &rarr; **Rows** &rarr; **Rotaries** &rarr; **Rotary** &rarr; **Widget**.
7. Save the dashboard (<kbd>Ctrl</kbd>+<kbd>S</kbd>).

---

## 3. Recipe: How to Create and Add a New Icon

### Step 1: Graphic Standards & How to Make an Icon from a PNG
Dash Studio icons on the Heusinkveld hardware must match the native vector theme:
* **Background**: **100% transparent** (`Alpha = 0`). Never use solid square, colored, or rounded-box backgrounds—the dash background is pitch black and solid boxes obscure the rotary styling.
* **Color**: Pure **White (`#FFFFFF`)** silhouettes. Anti-aliasing must be done entirely through **variable alpha opacity**, NOT by coloring pixels gray. For every non-transparent pixel:
  `RGB = (255, 255, 255)` and `Alpha = opacity (0 to 255)`.
* **Dimensions**: **64x64** (matching `80 Discord` and `81 CrewChief`) or native **91x91** pixels, square, centered.
* **Visual Weight**: Centered bounding box of ~50-55 px width and ~40-50 px height ensures balanced visual proportions on the 32x32 dash canvas.

#### Image Conversion Pipeline (PowerShell)
To convert a raw colored or button-style PNG (e.g., Stream Deck icon, colored app logo):
1. Identify the emblem vs. background color (e.g. black or colored background).
2. Map pixel brightness / luminance to the **Alpha channel** (`A = brightness`).
3. Set all non-zero pixels to pure white: `Color.FromArgb(A, 255, 255, 255)`.
4. Center and crop/pad onto a clean 64x64 32-bit ARGB canvas.

```powershell
# Example: Convert a raw PNG to a Dash-standard 64x64 pure white silhouette
Add-Type -AssemblyName System.Drawing
$src = [System.Drawing.Bitmap]::FromFile("C:\Path\To\Input.png")
$out = New-Object System.Drawing.Bitmap(64, 64, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)

# Crop / center onto 64x64 (adjust offsets as needed)
$offsetX = [math]::Max(0, [int](($src.Width - 64) / 2))
$offsetY = [math]::Max(0, [int](($src.Height - 64) / 2))

for ($y = 0; $y -lt 64; $y++) {
    for ($x = 0; $x -lt 64; $x++) {
        $p = $src.GetPixel($x + $offsetX, $y + $offsetY)
        # Use grayscale/brightness for alpha, clamping noise below 10
        $bright = [int](($p.R + $p.G + $p.B) / 3)
        if ($bright -ge 10) {
            $a = [math]::Min(255, [int](($bright - 10) * 255 / 235))
            $out.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($a, 255, 255, 255))
        } else {
            $out.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(0, 0, 0, 0))
        }
    }
}
$out.Save("C:\Path\To\Output_64.png", [System.Drawing.Imaging.ImageFormat]::Png)
$out.Dispose(); $src.Dispose()
```

---

### Step 2: Making the Icon Available in SimHub

There are two ways to integrate the new icon:

#### Method A: Direct Backend File Integration (Recommended / Automated)
This is how `Discord` and `CrewChief` were integrated directly into the files:
1. **Add to ZIP Archive**:
   Open `DataDigit.djson.ressources` (standard ZIP) and inject your PNG with the sequential naming format (e.g., `81 CrewChief.png`).
2. **Register in `DataDigit.djson`**:
   In `DataDigit.djson`, add the image metadata to the `Images` array:
   ```json
   {
       "Name": "81 CrewChief",
       "Extension": ".png",
       "Modified": false,
       "Optimized": true,
       "Width": 64,
       "Height": 64,
       "Length": 1576,
       "MD5": "83ae3a401e50c483524bd2e80393c395"
   }
   ```
3. **Update Screen ImageItem Formulas**:
   In `DataDigit.djson`, update the `Image` binding formula on `Circular Push Icon` (and any other relevant screens) with a case-insensitive check:
   ```ncalc
   if(([variable.Icon] == 'Discord' || [variable.Icon] == 'discord'), '80 Discord',
   if(([variable.Icon] == 'CrewChief' || [variable.Icon] == 'crewchief'), '81 CrewChief',
   null))
   ```
4. **Dual-Register in SettingsBuilder (`Heusinkveld Native Custom.djson` & `.metadata`)**:
   Add the combobox entry under `Icon` for both **Main Settings** and **Fn Settings** in BOTH:
   - `root.SettingsBuilder`
   - `root.Metadata.SettingsBuilder` (and in `.djson.metadata`)
   ```json
   {
       "Key": "CrewChief",
       "Label": "Crew Chief"
   }
   ```

#### Method B: GUI Integration (Dash Studio)
1. Open **DataDigit** in Dash Studio &rarr; menu **Dashboard** &rarr; **Dashboard images** &rarr; **Add image** &rarr; import your PNG.
2. In `DataDigit`, select the `ImageItem` on `Circular Push Icon` &rarr; click `fx` next to **Image** &rarr; add your icon check.
3. Open **Heusinkveld Native Custom** in Dash Studio &rarr; menu **Dashboard** &rarr; **Manage dashboard options panel ...**.
4. Under `Main Settings` and `Fn Settings` &rarr; `Rows` &rarr; `Rotaries` &rarr; `Rotary` &rarr; `Icon` &rarr; click **Edit combobox options** &rarr; add Key and Label.
5. Save both dashboards.

---

## 4. Key Lessons, Gotchas & Troubleshooting

### 1. SettingsBuilder Dual-Storage in JSON
When editing `Heusinkveld Native Custom.djson` directly outside SimHub:
* SimHub stores the SettingsBuilder schema in **two locations** inside the file:
  1. `root.SettingsBuilder` (used at runtime)
  2. `root.Metadata.SettingsBuilder` (and in `.djson.metadata`)
* **Gotcha**: If an option is added to `Metadata` but omitted from `root.SettingsBuilder`, SimHub's runtime will reject the option and evaluate it as `null` (causing the widget or icon to fail / remain black). Always update both!

### 2. Widget Instance Variables vs. Global Dashboard Variables
* Top Menu **Dashboard &rarr; Dashboard variables** only manages the dashboard's global variables (`Speed`, `Settings`).
* To edit the variables passed to an embedded widget (e.g., `1.3`):
  1. Click on the widget item `1.3` on the canvas or screen hierarchy.
  2. Look at the right panel &rarr; scroll to category **Widget**.
  3. Click the **`...`** button next to **Variables**.
  4. Edit `Push`, `Label`, `Widget`, or `Icon`.

### 3. Early `return` in JavaScript Formulas
* In JavaScript formulas, any `return` statement immediately exits the function.
* **Gotcha**: Putting `return 'Discord';` at the top of an `Icon` formula meant it never reached `return globalThis.__settings[...].icon;`, ignoring the user's dashboard options entirely.

### 4. SimHub Hierarchy Copy / Paste Quirks
* In Dash Studio's **Screen hierarchy** panel, right-clicking an item **does not have a Paste option**.
* To paste an item or folder copied from another screen:
  1. Select the item &rarr; press <kbd>Ctrl</kbd>+<kbd>C</kbd>.
  2. Switch to the target screen.
  3. **Click directly onto the visual canvas** in the center so the canvas receives keyboard focus.
  4. Press <kbd>Ctrl</kbd>+<kbd>V</kbd>.
  5. The item will appear at the root level; drag and drop it into the desired layer/group in the hierarchy.

### 5. NCalc String Comparison Case-Sensitivity
* NCalc string equality (`==`) is strict and case-sensitive (`'discord' == 'Discord'` is `false`).
* When checking variables set by dropdown keys or scripts, handle case differences:
  ```ncalc
  [variable.Icon] == 'Discord' || [variable.Icon] == 'discord'
  ```

---

## 5. File Locations Reference

| Component | Path |
| :--- | :--- |
| **Parent Dashboard** | `C:\Program Files (x86)\SimHub\DashTemplates\Heusinkveld Native Custom\Heusinkveld Native Custom.djson` |
| **Parent Metadata** | `...\Heusinkveld Native Custom\Heusinkveld Native Custom.djson.metadata` |
| **Sub-Dashboard (Widget)** | `...\Heusinkveld Native Custom\DataDigit.djson` |
| **Widget Resources (Images)** | `...\Heusinkveld Native Custom\DataDigit.djson.ressources` (ZIP archive) |
| **Automatic Backups** | `...\Heusinkveld Native Custom\_Backups\` |
| **Hardware Device Settings** | `C:\Program Files (x86)\SimHub\PluginsData\Common\Devices\...\settings.json` |
