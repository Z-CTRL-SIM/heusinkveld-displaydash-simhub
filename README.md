# Heusinkveld DisplayDash — SimHub Customization & Scripts

Scripts, SimHub formulas, and step-by-step documentation for unlocking and customizing the native **Heusinkveld DisplayDash** secondary dashboard in **SimHub Dash Studio** — completely natively, without third-party plugins or subscriptions.

> Companion repository for the **Z-CTRL SIM** YouTube tutorial.

---

## Documentation & Guides

- **[Heusinkveld Secondary Dashboard Unlocking Guide](Heusinkveld_Secondary_Dashboard_Guide.md)**  
  Step-by-step walkthrough to clone and unlock the hidden stock Heusinkveld template in SimHub Dash Studio (including `.device-scope.json` removal and GUID/Title updates).
- **[Heusinkveld Customization Guide](Heusinkveld_Customization_Guide.md)**  
  Architecture reference for `DataDigit.djson`, `SettingsBuilder`, adding new widgets/screens, preventing screen condition collisions, and custom icon standards.
- **[Layer Switching & Rotary Encoder Documentation](DisplayDash_Layer_Switching_Documentation.md)**  
  Deep dive into USB HID byte 19, hardware layer mechanics (`Main` / `Fn`), and multi-layer setups with incremental rotary encoders, Arduino, and Control Mapper.
- **[AI Assistant System Prompt](Heusinkveld_Assistant_Prompt.md)**  
  Copy-pasteable prompt containing the full DisplayDash/SimHub architecture rules so an AI assistant can help you build and troubleshoot your own widgets.

*(Note: Some guides use `Heusinkveld Native Custom` as the example folder name instead of `Heusinkveld Custom DisplayDash` — you can choose any name as long as you remove the `Vendor` prefix and match the main `.djson` filename.)*

---

## PowerShell Icon Scripts

All DisplayDash icons should be **64×64 PNG-32**, **pure white (`#FFFFFF`) silhouettes** on a **transparent background** with alpha anti-aliasing.

| Script | Purpose | Output |
|---|---|---|
| [`renderSymbol.ps1`](renderSymbol.ps1) | Renders Unicode characters (`▶\|\|`) using *Segoe UI Symbol* directly onto a transparent 64×64 PNG. | `80 ReplayPlay.png` |
| [`renderIcon.ps1`](renderIcon.ps1) | Converts any existing colored app icon (e.g. `Discord.png`, CrewChief) into a clean 64×64 white alpha silhouette. | `81 Discord.png` |

### Quick Usage (Windows PowerShell)
Place the script (and source icon, for `renderIcon.ps1`) in a folder and run:

```powershell
powershell -ExecutionPolicy Bypass -File .\renderSymbol.ps1
powershell -ExecutionPolicy Bypass -File .\renderIcon.ps1
```

---

## SimHub Formulas from the Video

### 1. Replay % Played (`Push` variable on Fn Rotary 1.1 — JavaScript)

```javascript
var framesSinceStart = $prop('GameRawData.Telemetry.ReplayFrameNum');
var framesUntilEnd = $prop('GameRawData.Telemetry.ReplayFrameNumEnd');
var totalFrames = framesSinceStart + framesUntilEnd;
if (totalFrames > 0) {
    var replayPosition = framesSinceStart / totalFrames * 100;
    return Number(replayPosition).toFixed(0) + '%';
}

// Fallback to "Edit dashboard options" ([Layer 2 = Fn][Row 1][Column 1])
return globalThis.__settings[2][1][1].push;
```

*(Sub-widget variables must return a **String** — appending ` + '%'` ensures the value displays properly.)*

---

### 2. Screen Activation Conditions (`DataDigit.djson` — NCalc)

To prevent screen condition collisions when adding `Box +- Push Icon`, make all three `Box +-` screens mutually exclusive:

- **`Box +- Push Icon`:**
  ```ncalc
  [variable.Widget] == 'Box +-' && [variable.IconLabel] != 'None' && [variable.IconLabel] != ''
  ```
- **`Box +- Push`:**
  ```ncalc
  [variable.Widget] == 'Box +-' && [variable.Label] != '' && ([variable.IconLabel] == 'None' || [variable.IconLabel] == '')
  ```
- **`Box +-`:**
  ```ncalc
  [variable.Widget] == 'Box +-' && [variable.Label] == '' && ([variable.IconLabel] == 'None' || [variable.IconLabel] == '')
  ```

---

### 3. Heusinkveld Hardware Layer Status Byte (USB HID)

```javascript
gethidmessagebyte('0x30B7,0x100C,0x0001,0x0004', '*', 19)
```

Returns `0` for **Main** (Layer 1) and `1` for **Fn** (Layer 2).

---

## License

Licensed under the [MIT License](LICENSE).
