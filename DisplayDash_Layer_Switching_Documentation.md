# Heusinkveld DisplayDash Layer Switching & Rotary Encoder Integration

This document details the hardware layer mechanics of the **Heusinkveld DisplayDash**, how SimHub reads its state, and how to implement multi-layer switching using **incremental rotary encoders**, **Arduino**, **Control Mapper**, and **Donutz Mode Switcher**—all without third-party tools like vJoy or Joystick Gremlin.

---

## 1. Hardware Architecture & The "Hidden Message Byte"

### How the Hardware Works
The Heusinkveld DisplayDash features an onboard microcontroller that manages inputs, LEDs, and hardware layer state independently of the PC:
* **Physical Controls:** 47 physical inputs (12 push-rotary encoders, 4 push buttons, 1 seven-way switch).
* **Layer Toggle:** Holding the bottom-left push button (**Button 13**, first button on the bottom row) for **1 to 3 seconds** toggles the microcontroller's internal state between **Layer 0 (Main)** and **Layer 1 (Fn)**.
* **Button ID Shift:** In Layer 1 (Fn), the onboard firmware shifts all physical input IDs by **+48** (buttons 1–47 output as buttons 49–94 to Windows).
* **Hardware Limitation:** The firmware only supports two hardcoded layers (0 and 1). You cannot add a 3rd or 4th layer directly inside the device firmware, nor can you reassign the long-press toggle function to another button or rotary on the hardware itself.

### The Raw HID Status Byte
To let SimHub synchronize its dashboard screen and button LEDs with the hardware state, the firmware reports the current layer in its USB HID input report:

```javascript
gethidmessagebyte('0x30B7,0x100C,0x0001,0x0004', '*', 19)
```

| Parameter | Value | Meaning |
| :--- | :--- | :--- |
| **Vendor ID (VID)** | `0x30B7` | Heusinkveld Engineering |
| **Product ID (PID)** | `0x100C` | DisplayDash |
| **Usage Page / Usage** | `0x0001, 0x0004` | Generic Desktop / Joystick |
| **Device Match** | `'*'` | Wildcard (any connected instance) |
| **Byte Offset** | `19` | 20th byte (0-indexed) in the raw USB input report packet (`0` = Main, `1` = Fn) |

---

## 2. Multi-Layer Switching with an Incremental Rotary Encoder

Because an incremental rotary encoder only emits **short momentary pulses** (e.g. 50 ms tick on CW or CCW), whereas layer states must remain active continuously, a state machine is needed to convert rotational ticks into layer states ($0 \to 1 \to 2 \to 3$).

### Method A: Handled in Arduino (for Control Mapper)

If your rotary encoder is connected to an Arduino (or Teensy) running as a USB controller:

#### 1. Arduino Sketch State Machine
Maintain a counter variable that clamps between 0 and your maximum layer count, setting dedicated virtual joystick buttons to hold active:

```cpp
// Layer 0 = Default, 1 = FN1, 2 = FN2, 3 = FN3
int currentLayer = 0;
const int MAX_LAYERS = 3;

void onRotaryCW() {
  if (currentLayer < MAX_LAYERS) {
    currentLayer++;
    updateLayerButtons();
  }
}

void onRotaryCCW() {
  if (currentLayer > 0) {
    currentLayer--;
    updateLayerButtons();
  }
}

void updateLayerButtons() {
  // Virtual joystick button IDs mapped to FN roles (e.g., buttons 10, 11, 12)
  Joystick.setButton(10, currentLayer == 1 ? 1 : 0); // FN1
  Joystick.setButton(11, currentLayer == 2 ? 1 : 0); // FN2
  Joystick.setButton(12, currentLayer == 3 ? 1 : 0); // FN3
}
```

#### 2. SimHub Control Mapper Configuration
In SimHub $\to$ **Control Mapper** $\to$ your Arduino controller:
* Map Arduino **Button 10** $\to$ **`Special : FN1 button`** (Normal hold)
* Map Arduino **Button 11** $\to$ **`Special : FN2 button`** (Normal hold)
* Map Arduino **Button 12** $\to$ **`Special : FN3 button`** (Normal hold)

*Turning right steps $0 \to \text{FN1} \to \text{FN2} \to \text{FN3}$. Turning left steps back down to $0$ (Default layer).*

---

### Method B: Native SimHub Integration via `Donutz Mode Switcher`

If the rotary encoder is **on the Heusinkveld DisplayDash itself** (sending USB signals directly to PC):

SimHub includes the **`DonutzModeSwitcherPlugin`** (`DonutzModeSwitcherPlugin.dll`), specifically built to step through layers using incremental encoders without external virtual joystick drivers.

#### 1. Map the Rotary in Controls and Events
Go to **SimHub $\to$ Controls and Events**:
1. Add Mapping:
   * **Action:** `DonutzModeSwitcher.NextMode`
   * **Input:** Turn DisplayDash Rotary **CW (Right)**
2. Add Mapping:
   * **Action:** `DonutzModeSwitcher.PreviousMode`
   * **Input:** Turn DisplayDash Rotary **CCW (Left)**

#### 2. Configure Modes in Donutz Mode Switcher
In the Donutz Mode Switcher plugin tab:
* Set your required mode count (e.g. 3 or 4 modes).
* Define the actions triggered for each mode.
* Turning the rotary right steps `CurrentMode` up ($1 \to 2 \to 3$); turning left steps it down.

---

## 3. Combining Donutz Modes with the Physical DisplayDash Layer

You can combine software Donutz modes with the hardware 3-second long press in three distinct ways:

### Strategy 1: Master Override (Recommended)
Use rotary Donutz modes for normal driving adjustments (Dry, Wet, Qualifying). Use the physical 3-second long press on the bottom-left button as a **Master Override** for emergency or pit adjustments.

#### LED Profile Formula:
In the SimHub LED Editor, put the hardware check first:

```javascript
var hwFn = (gethidmessagebyte('0x30B7,0x100C,0x0001,0x0004', '*', 19) == 1);
var mode = $prop('DonutzModeSwitcher.CurrentMode');

// 1. Hardware override takes precedence
if (hwFn) {
    return 1; // Animation/color for physical FN layer
}

// 2. Otherwise follow the active Donutz rotary mode
return (mode == 1); // Repeat group condition for Mode 2, Mode 3, etc.
```

#### DashStudio Screen Enabled Expression:
* **Physical FN Screen:**
  ```javascript
  return (gethidmessagebyte('0x30B7,0x100C,0x0001,0x0004', '*', 19) == 1);
  ```
* **Donutz Mode 1 Screen:**
  ```javascript
  var hwFn = (gethidmessagebyte('0x30B7,0x100C,0x0001,0x0004', '*', 19) == 1);
  return !hwFn && ($prop('DonutzModeSwitcher.CurrentMode') == 1);
  ```
* **Donutz Mode 2 Screen:**
  ```javascript
  var hwFn = (gethidmessagebyte('0x30B7,0x100C,0x0001,0x0004', '*', 19) == 1);
  return !hwFn && ($prop('DonutzModeSwitcher.CurrentMode') == 2);
  ```

---

### Strategy 2: 2-Tier Multiplied Layering ($2 \times N$)
Since the physical hardware layer shifts all physical button outputs by `+48`, you can maintain independent Donutz modes within both physical states:

| Hardware Layer | Button IDs Output | Donutz Mode | Effective Purpose |
| :--- | :--- | :--- | :--- |
| **Main (`byte 19 == 0`)** | 1 – 47 | Mode 1 | Race setup adjustments |
| **Main (`byte 19 == 0`)** | 1 – 47 | Mode 2 | Qualifying / Hotlap |
| **Fn (`byte 19 == 1`)** | 49 – 94 | Mode 1 | In-car Black Box & Pit Stop |
| **Fn (`byte 19 == 1`)** | 49 – 94 | Mode 2 | Telemetry, Spotter, Discord |

#### Combined Javascript Condition:
```javascript
var isHwFn = (gethidmessagebyte('0x30B7,0x100C,0x0001,0x0004', '*', 19) == 1);
var mode = $prop('DonutzModeSwitcher.CurrentMode');

// Example: Hardware Main + Donutz Mode 1
return (!isHwFn && mode == 1);

// Example: Hardware FN + Donutz Mode 1
return (isHwFn && mode == 1);
```

---

### Strategy 3: Auto-Syncing Donutz to the Physical Button
If you want the 3-second physical button hold to automatically switch the Donutz mode:

1. Open **SimHub $\to$ Controls and Events $\to$ Events**.
2. Click **Add Event Trigger**:
   * **Source:** Property change.
   * **Property / Expression:** `gethidmessagebyte('0x30B7,0x100C,0x0001,0x0004', '*', 19)`
   * **Action on True (`1`):** `DonutzModeSwitcher.SetMode2`
   * **Action on False (`0`):** `DonutzModeSwitcher.SetMode1`

*Result:* A physical long press automatically switches Donutz modes, and your rotary can still step between sub-modes at any time.

---

## 4. Quick Reference: Formulas Cheat Sheet

### Control Mapper Active FN Checks
* **Default Layer (No FN):**
  ```javascript
  return !$prop('ControlMapperPlugin.FN1Active') && !$prop('ControlMapperPlugin.FN2Active') && !$prop('ControlMapperPlugin.FN3Active');
  ```
* **FN1 Layer:**
  ```javascript
  return $prop('ControlMapperPlugin.FN1Active') == true;
  ```
* **FN2 Layer:**
  ```javascript
  return $prop('ControlMapperPlugin.FN2Active') == true;
  ```
* **FN3 Layer:**
  ```javascript
  return $prop('ControlMapperPlugin.FN3Active') == true;
  ```

### Donutz Mode Switcher Checks
* **Mode 1:**
  ```javascript
  return $prop('DonutzModeSwitcher.CurrentMode') == 1;
  ```
* **Mode 2:**
  ```javascript
  return $prop('DonutzModeSwitcher.CurrentMode') == 2;
  ```
* **Mode 3:**
  ```javascript
  return $prop('DonutzModeSwitcher.CurrentMode') == 3;
  ```
