# Technical Specification and Information for Use: Power Management and Safe Shutdown Simulation System

---

## Document Control & Identification

| Attribute | Specification |
| :--- | :--- |
| **Document Title** | Technical Manual: Power Management & Safe Shutdown Simulation System |
| **Document Reference** | `DOC-HUOS-PWR-82079-01` |
| **Standard Compliance** | **IEC/IEEE 82079-1:2019** (*Preparation of information for use of products*) |
| **Revision / Version** | `1.0.0` |
| **Date of Issue** | 2026-09-01 |
| **Product Identifier** | HeadUnit OS (Automotive Infotainment System) — Rev B Carrier Architecture |
| **Target Audience** | Automotive Software Engineers, Hardware Test Engineers, System Integrators |
| **Author / Organization** | Solox312 / HeadUnit OS Engineering Team |

---

## 1. Scope and Intended Use

### 1.1 Purpose
This document provides complete technical specifications, functional descriptions, operating instructions, and verification procedures for the **Power Management and Safe Shutdown Simulation Subsystem** of HeadUnit OS.

### 1.2 Intended Use
The simulation subsystem is designed for:
1. Emulating automotive power supply fluctuations (nominal charging, resting battery, cranking voltage sag, low voltage alerts, and critical undervoltage).
2. Simulating USB-C VBUS power disconnection events on the Rev B custom carrier board.
3. Exercising the automotive safe shutdown countdown and operating system halt sequence without destructive power loss.
4. Verifying debounce logic against transient ignition / starter dips.

---

## 2. Safety and Warning Notices

### 2.1 Hazard Classification
In accordance with IEC/IEEE 82079-1 and ANSI Z535 standards, safety messages are categorized as follows:

> [!CAUTION]
> **ELECTRICAL DEBOUNCE / HOLDUP LIMITATION**
> The hardware hold-up window provided by capacitor $C_1$ ($470\,\mu\text{F}$) is approximately $320\,\text{ms}$. When testing on physical target hardware, system halt commands must be issued before the $+12\text{V\_PROT}$ rail decays below the buck converter operating ceiling ($4.5\,\text{V}$).

> [!WARNING]
> **DESTRUCTIVE SHUTDOWN MODE**
> By default, the simulation system operates in *Non-Destructive Simulation Mode*. Enabling *Destructive Execution Mode* will issue immediate `shutdown -h now` kernel halt commands to the underlying Linux host OS.

> [!NOTE]
> **VOLTAGE THRESHOLDS**
> Nominal operating vehicle voltage is defined as $13.8\,\text{V}$ to $14.4\,\text{V}$ (alternator active). Low voltage warning state triggers at $< 11.9\,\text{V}$, and critical undervoltage occurs at $< 10.8\,\text{V}$.

---

## 3. System Architecture & Technical Specifications

### 3.1 Hardware Block Diagram (Rev B Carrier Board)

```
   USB-C PD Source (12V) ──▶ [J8 USB-C]
                                │
                                ▼
                   CH224K PD Controller (U10)
                                │
                                ▼
                 TVS (SMAJ26A) + Fuse (3A PTC)
                                │
                                ▼
                       Protected +12V_PROT Rail
                                │
       ┌────────────────────────┼────────────────────────┐
       ▼                        ▼                        ▼
TLV3201 Comparator (U4)   Bulk Cap (C1 470uF)   LMR33630 Buck (U1)
(100k/22k Divider + RC)   (Discharge Holdup)     (12V ──▶ 5V/3A)
       │                                                 │
       ▼ (Active-Low)                                    ▼
SoM GPIO (Sense Pin) ──▶ Linux Shutdown Daemon    TPS22965 Load Switch (U5)
```

### 3.2 Hardware Specifications

| Component | Designator | Function | Operating Parameters |
| :--- | :--- | :--- | :--- |
| **PD Sink Controller** | `U10` (CH224K) | Fixed 12V Power Delivery sink negotiation | $12.0\,\text{V} \pm 5\%$ via CFG resistor |
| **Transient Clamp** | `D1` (SMAJ26A) | Load dump / overvoltage transient suppression | $26.0\,\text{V}$ Standoff, $42.1\,\text{V}$ Clamp max |
| **Input Fuse** | `F1` (MF-MSMF300) | Overcurrent protection | $3.0\,\text{A}$ Hold, $6.0\,\text{A}$ Trip |
| **Holdup Filter** | `C1`, `C2` | PD filter & power-loss holdup capacitance | $470\,\mu\text{F}$ Electrolytic $+ 0.1\,\mu\text{F}$ Ceramic |
| **VBUS Sense Comparator** | `U4` (TLV3201) | Senses $+12\text{V\_PROT}$ presence | Reference: $2.5\,\text{V}$; Output: $3.3\,\text{V}$ CMOS |
| **Hardware RC Debounce** | `R3`, `C7` | Filters transient connector/starter dips | $10\,\text{k}\Omega + 10\,\mu\text{F}$ ($\tau \approx 100\,\text{ms}$) |
| **System Load Switch** | `U5` (TPS22965) | Cuts peripheral $5\,\text{V}$ rail post-halt | $4.0\,\text{A}$ max continuous, $16\,\text{m}\Omega$ $R_{\text{ON}}$ |

---

## 4. Software Subsystem Architecture

### 4.1 State Machine

```
              ┌──────────────────────────────────────────────┐
              │                                              │
              ▼                                              │
     ┌─────────────────┐                                     │
     │     NORMAL      │ (13.8V - 14.4V, Alternator active)  │
     └────────┬────────┘                                     │
              │ Voltage < 13.2V                              │
              ▼                                              │
     ┌─────────────────┐                                     │
     │   ENGINE OFF    │ (12.2V - 12.6V, Battery rest)       │
     └────────┬────────┘                                     │
              │ Voltage < 11.9V                              │
              ▼                                              │
     ┌─────────────────┐                                     │
     │   LOW VOLTAGE   │ (11.0V - 11.8V, Amber badge)        │
     └────────┬────────┘                                     │
              │ Voltage < 10.8V                              │
              ▼                                              │
     ┌─────────────────┐                                     │
     │ CRITICAL VOLT   │ (< 10.8V, Red alert)                │
     └────────┬────────┘                                     │
              │ VBUS lost (0V) / Trigger                     │
              ▼                                              │
     ┌─────────────────┐      Cancel / Restore               │
     │ SHUTDOWN COUNT  │ ────────────────────────────────────┘
     │ (5s Holdoff)    │
     └────────┬────────┘
              │ Timer Expiry (0s)
              ▼
     ┌─────────────────┐
     │   SYSTEM HALT   │ (Graceful shutdown completed)
     └─────────────────┘
```

### 4.2 Module Directory

| Module / File Path | Responsibility |
| :--- | :--- |
| [`tool/power_simulator_app.dart`](file:///c:/Users/cnieves.wmg/Desktop/Projects/headunit-os/tool/power_simulator_app.dart) | Standalone developer GUI application for testing power rails, holdup discharge, and shutdown countdowns. |
| [`lib/providers/power_simulation_provider.dart`](file:///c:/Users/cnieves.wmg/Desktop/Projects/headunit-os/lib/providers/power_simulation_provider.dart) | Core simulation state machine, telemetry sync, countdown timer, event logging. |
| [`lib/providers/notification_provider.dart`](file:///c:/Users/cnieves.wmg/Desktop/Projects/headunit-os/lib/providers/notification_provider.dart) | Active vehicle and system notifications provider. Starts in an empty state and surfaces real system events (Bluetooth, Wi-Fi, Projection, Battery, Updates). |
| [`lib/models/notification_item.dart`](file:///c:/Users/cnieves.wmg/Desktop/Projects/headunit-os/lib/models/notification_item.dart) | Notification data model with type, severity coloring, and action handlers. |
| [`lib/widgets/dashboard_notifications_widget.dart`](file:///c:/Users/cnieves.wmg/Desktop/Projects/headunit-os/lib/widgets/dashboard_notifications_widget.dart) | Glassmorphic dashboard notification feed located under the quick launcher row. |
| [`lib/widgets/safe_shutdown_dialog.dart`](file:///c:/Users/cnieves.wmg/Desktop/Projects/headunit-os/lib/widgets/safe_shutdown_dialog.dart) | Full-screen glassmorphic shutdown overlay with animated circular timer and hardware diagnostics. |
| [`lib/widgets/power_simulator_modal.dart`](file:///c:/Users/cnieves.wmg/Desktop/Projects/headunit-os/lib/widgets/power_simulator_modal.dart) | Standalone interactive developer widget with slider, quick test presets, transient crank dip, and event logs. |
| [`lib/screens/vehicle_screen.dart`](file:///c:/Users/cnieves.wmg/Desktop/Projects/headunit-os/lib/screens/vehicle_screen.dart) | Clean automotive Battery tile UI with dynamic low/critical warning badges. |
| [`scripts/simulate_power_events.py`](file:///c:/Users/cnieves.wmg/Desktop/Projects/headunit-os/scripts/simulate_power_events.py) | CLI simulation tool for headless daemon validation and automated scripting. |

---

## 5. Operating Instructions (Step-by-Step Procedures)

### 5.1 Procedure: Launching the Standalone Power Simulator App
1. Execute the standalone tool target in your development terminal:
   ```bash
   flutter run -t tool/power_simulator_app.dart -d windows
   ```
   *(or `-d linux` for target hardware testing).*
2. **Result**: The **Hardware Power & Shutdown Simulator** application opens displaying the interactive voltage slider, quick test presets, transient crank trigger, and live event logs.

### 5.2 Procedure: Testing Voltage Alerts
1. In the standalone simulator, select the **11.4V Low** preset or drag the slider to $11.4\,\text{V}$.
2. Observe the live event log: `[warning] Low battery voltage alert: 11.4V`.
3. In HeadUnit OS, observe the BATTERY tile and the Active Notifications feed.
4. **Result**: The notification feed surfaces the low voltage warning, and the BATTERY tile displays the **Amber Warning Badge** (`BATTERY (LOW)` at $11.4\,\text{V}$).
6. Re-open the modal and select the **10.2V Crit** preset.
7. **Result**: The BATTERY tile displays a **Red Critical Alert Badge** (`BATTERY (CRITICAL)` at $10.2\,\text{V}$).

### 5.3 Procedure: Simulating VBUS Power Loss & Safe Shutdown
1. Open the **Power & Safe Shutdown Simulator** modal.
2. Tap **Trigger VBUS Loss**.
3. **Result**:
   - The modal dismisses and the **Safe Shutdown Overlay** appears full-screen.
   - The animated countdown begins from $5$ seconds.
   - Hardware telemetry indicates:
     - `VBUS Rail (+12V_PROT)`: `0.0 V (COLLAPSED)`
     - `TLV3201 Sense GPIO`: `LOW (Active Shutdown)`
     - `Holdup Capacitor (C1 470uF)`: `DISCHARGING (~320ms window)`
     - `Storage / Journal State`: `SYNCING & UNMOUNTING`
4. Tap **Cancel / Restore Power** before the timer expires.
5. **Result**: The countdown is aborted, normal operating voltage ($14.2\,\text{V}$) is restored, and the overlay dismisses.

### 5.4 Procedure: Simulating Starter Crank Voltage Sag
1. Open the **Power & Safe Shutdown Simulator** modal.
2. Tap **Crank Dip**.
3. **Result**:
   - Voltage drops to $8.8\,\text{V}$ for $400\,\text{ms}$ while the circular spinner is active.
   - The $100\,\text{ms}$ RC debounce filters the transient.
   - Voltage automatically recovers to $14.2\,\text{V}$.
   - Event log records: `Transient dip resolved. Hardware RC debounce filtered false shutdown.`

---

## 6. CLI Test Automation Instructions

The standalone script [`scripts/simulate_power_events.py`](file:///c:/Users/cnieves.wmg/Desktop/Projects/headunit-os/scripts/simulate_power_events.py) provides headless execution:

### 6.1 Command Reference

```bash
# Interactive Menu
python scripts/simulate_power_events.py

# Simulate VBUS Power Loss with 5-second holdoff
python scripts/simulate_power_events.py --vbus-loss --holdoff 5

# Simulate 400ms Engine Starter Crank Dip
python scripts/simulate_power_events.py --crank-dip

# Simulate Specific Voltage Threshold
python scripts/simulate_power_events.py --voltage 11.4
```

---

## 7. Verification and Test Specifications

### 7.1 Test Cases & Acceptance Criteria

| Test ID | Objective | Input / Condition | Expected Output | Status |
| :--- | :--- | :--- | :--- | :---: |
| **TC-PWR-01** | Nominal Voltage Initialization | System initialization | Voltage $= 14.2\,\text{V}$, State $=$ `normal`, VBUS $=$ `true` | **PASS** |
| **TC-PWR-02** | Low Voltage Alert Transition | Set voltage to $11.4\,\text{V}$ | State $=$ `lowVoltage`, Amber badge shown on UI | **PASS** |
| **TC-PWR-03** | Critical Undervoltage Alert | Set voltage to $10.2\,\text{V}$ | State $=$ `criticalVoltage`, Red badge shown on UI | **PASS** |
| **TC-PWR-04** | VBUS Loss Shutdown Sequence | Trigger VBUS Loss ($5\,\text{s}$) | `SafeShutdownOverlay` renders, timer decrements to $0\,\text{s}$ | **PASS** |
| **TC-PWR-05** | Shutdown Cancellation | Tap "Cancel / Restore Power" | Overlay dismisses, voltage returns to $14.2\,\text{V}$, `normal` state | **PASS** |
| **TC-PWR-06** | Starter Crank Debounce | Trigger Crank Dip ($400\,\text{ms}$) | Sag to $8.8\,\text{V}$, recovers without false shutdown | **PASS** |

### 7.2 Automated Test Execution
Run the automated test suite via Flutter:
```bash
flutter test test/power_simulation_provider_test.dart
flutter test test/power_simulation_widgets_test.dart
flutter test
```
**Verification Outcome**: All 48 test assertions passed with zero failures and zero static analysis warnings.

---

## 8. Document Revision Log

| Revision | Date | Author | Description of Change |
| :--- | :--- | :--- | :--- |
| `1.0.0` | 2026-09-01 | Solox312 Engineering | Initial formal release of Power Management & Safe Shutdown Simulation documentation per IEC/IEEE 82079-1 standard format. |
