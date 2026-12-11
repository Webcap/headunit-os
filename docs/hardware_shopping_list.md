# Portal (HeadUnit OS) — Master Bill of Materials (BOM) & Hardware List (Rev C)

**Information for Use (Instructions for Use) — Structured in accordance with IEC/IEEE 82079-1:2019 Standard**

---

## Document Identification

| Item | Specification |
| :--- | :--- |
| **Document Title** | Portal (HeadUnit OS) — Master Bill of Materials (BOM) & Hardware List (Rev C) |
| **Document Type** | Hardware Reference / Production BOM Specification |
| **Document Identifier** | HUOS-HW-001-REV-C |
| **Revision** | C — Clean-Sheet Cost-Down Baseline (**Option A Locked**, Radxa CM3 4GB/32GB + 800-nit OEM Panel) |
| **Issue Date** | 2026-12-09 |
| **Applies to Product** | Portal Custom Carrier Board Rev C (`PORTAL-CB-RC`) |
| **Target Audience** | Hardware Engineers, Manufacturing Partners, Sourcing Specialists |
| **Language** | English (en-US) |
| **Companion Files** | `docs/pcb_carrier_board_bom_revC.xlsx`, `docs/production_cost_reduction_proposal.md` |

---

## Engineering & Compliance Notices

> [!IMPORTANT]
> **OverlayFS Read-Only Requirement (No Hardware Holdup Circuit):**
> Rev C removes the non-functional Rev B VBUS-loss comparator/load-switch stage (`U4`, `U5`, 470 µF `C1`) because USB-C PD has no constant battery backup wire. **OverlayFS read-only rootfs must be enabled** in the production Linux image alongside atomic config writes (`settings_storage_service.dart`) so hard cable unplugs never corrupt eMMC storage.

> [!NOTE]
> **100% Single-Pass SMT Design & Deleted Rev B ICs:**
> Migrating from Radxa CM3S (SODIMM) to **Radxa CM3 (3× 100-pin B2B)** natively provides dual-band **5 GHz Wi-Fi 5 + BT 5.0**, onboard **RK817 analog audio**, and **3 independent USB ports** (OTG + USB2 Host + USB3 Host). This permanently eliminates `U4`, `U5`, `U7` (external audio codec), `U8` (broker-only FM transmitter & its $5k–$15k+ FCC intentional-radiator NRE), `U11` (USB mux), `U12` (USB hub), `Y1`, and `Y2`. All remaining connectors and audio transformers are **SMD** for single-pass reflow assembly.

---

## 1. Bill of Materials (BOM) Breakdown — Rev C (`PORTAL-CB-RC`)

### 1.1 Power Input & Protection
Total Block Cost: **$1.74**

| Ref Des | Component | Part Number / Target Spec | Function | Qty | Est. Unit Cost (USD) | Est. Line Cost (USD) | Manufacturer | Sourcing Notes & Flags |
| :--- | :--- | :--- | :--- | ---: | ---: | ---: | :--- | :--- |
| **U10** | USB-C PD sink/trigger IC | `CH224K` | Negotiates fixed 9V from USB-C PD charger (CFG1/2/3 tied to GND). | 1 | $0.35 | $0.35 | WCH | ESSOP-10. LCSC C970725. Unused Rev B `R6` removed. |
| **D1** | TVS transient clamp diode | `SMAJ24A` / `SMAJ26A` | Clamps voltage transients on post-negotiation rail (>20V PD ceiling). | 1 | $0.15 | $0.15 | Littelfuse | DO-214AC (SMA) SMD. |
| **F1** | Resettable PTC fuse (3A) | `MF-MSMF300X-2` | Overcurrent protection downstream of PD sink. | 1 | $0.20 | $0.20 | Bourns | 1812 SMD active part. |
| **C1** | Bulk input filter cap (47 µF, 25V) | Generic 47 µF 25V SMD | Input PD-negotiation transient filtering (downsized from 470 µF). | 1 | $0.43 | $0.43 | Panasonic / Nichicon | SMD aluminum/polymer capacitor. |
| **C2** | Input bypass cap (0.1 µF, 50V) | Generic 0402 X7R | High-frequency VBUS decoupling. | 1 | $0.02 | $0.02 | Yageo / Murata | 0402 SMD. |
| **J8** | USB-C receptacle (16-pin, SMD) | `USB4105-GF-A` | Sole power input (9V PD) + dedicated native USB 2.0 OTG flashing/debug. | 1 | $0.55 | $0.55 | GCT | Right-angle mid-mount SMD. |
| **R4-R5** | CC1/CC2 5.1 kΩ resistors (1%) | `RC0402FR-075K1L` | Legacy USB-C CC fallback pull-down pair. | 2 | $0.02 | $0.04 | Yageo | 0402 1% thick-film SMD. |

### 1.2 DC-DC Power Conversion
Total Block Cost: **$1.05**

| Ref Des | Component | Part Number / Target Spec | Function | Qty | Est. Unit Cost (USD) | Est. Line Cost (USD) | Manufacturer | Sourcing Notes & Flags |
| :--- | :--- | :--- | :--- | ---: | ---: | ---: | :--- | :--- |
| **U1** | Synchronous buck (9V→5V, 3A) | `TPS54302DDCR` | Main 5V rail for CM3 SoM + display + USB ports (28V-rated input). | 1 | $0.35 | $0.35 | Texas Instruments | SOT-23-6. Survives 20V USB-PD fault (replaces $2.10 `LMR33630-Q1`). |
| **U2** | Synchronous buck (5V→3.3V, 2A) | `TPS562201DDCR` | 3.3V rail for display logic, touch, ALS, pull-ups (EN sequenced off CM3 `+3V3`). | 1 | $0.12 | $0.12 | Texas Instruments | SOT-23-6 SMD. Higher current margin than Rev B `TPS62203` (300 mA). |
| **L1** | Power inductor (10 µH, $I_{\text{sat}} > 4.5\text{ A}$) | `SRP7028A-100M` (10 µH, 3.5 A Irms, 6 A Isat, 7.3×6.6×2.8 mm) | Shielded SMD inductor for `TPS54302` (5V/3A @ 400 kHz per TI §7.2.3.5.1). | 1 | $0.35 | $0.35 | Bourns | 10 µH per `U1_TI_TPS54302_28V_3A_Buck.pdf`. `SRP4020TA-100M` (1.8 A Irms / 2.3 A Isat) and `SRP5030T-100M` (2.75 A / 3.5 A, being discontinued) are too small for 3 A. **Unit cost is still the old estimate — re-quote.** |
| **L2** | Power inductor (2.2 µH, $I_{\text{sat}} > 2\text{ A}$) | `SRN3015-2R2M` | Shielded SMD inductor for U2 (3.3V rail). | 1 | $0.15 | $0.15 | Bourns | Compact 3×3×1.5 mm semi-shielded SMD. |
| **R8-R9** | U1/U2 feedback divider resistors | Generic 0402 1% | Output voltage feedback setpoints. | 2 | $0.02 | $0.04 | Yageo | 0402 1% SMD. |
| **C8-C9** | Regulator input/output MLCCs | Generic 0402/0603 X5R | Decoupling & bulk filtering per U1/U2 datasheets. | 2 | $0.02 | $0.04 | Murata / Samsung | SMD MLCC. |

### 1.3 VBUS-Loss Sense & Safe Shutdown
Total Block Cost: **$0.00** *(Removed in Rev C)*

- `U4` (`TLV3201`), `U5` (`TPS22965`), `R1-R3`, `R10-R11`, and `C7` are **deleted**. Storage integrity is guaranteed via **OverlayFS read-only rootfs** + atomic `settings.json` writes.

### 1.4 Compute (SoM & B2B Connectors)
Total Block Cost: **$47.40**

| Ref Des | Component | Part Number / Target Spec | Function | Qty | Est. Unit Cost (USD) | Est. Line Cost (USD) | Manufacturer | Sourcing Notes & Flags |
| :--- | :--- | :--- | :--- | ---: | ---: | ---: | :--- | :--- |
| **SOM1-SOM3** | 100-pin 0.4mm B2B receptacles | `DF40C-100DS-0.4V(51)` | Mating 3-connector footprint for Radxa CM3 (exposes DSI, RK817 audio, 3× USB). | 3 | $0.80 | $2.40 | Hirose | Verify pin mapping against `radxa_cm3_v1.3_pinout.xlsx`. |
| **SOM-MOD** | Radxa CM3 Compute Module | `Radxa CM3 (4GB / 32GB / Wi-Fi 5)` | RK3566 quad-core Cortex-A55, 4GB LPDDR4, 32GB eMMC, dual-band 2.4/5 GHz Wi-Fi 5 + BT 5.0, onboard RK817 PMIC/codec. | 1 | $45.00 | $45.00 | Radxa | Request 100+ MOQ quote from Allnet / Arace / Radxa direct. Pin-compatible with 2GB/8GB tiers. |

### 1.5 Display Interface
Total Block Cost: **$56.99**

| Ref Des | Component | Part Number / Target Spec | Function | Qty | Est. Unit Cost (USD) | Est. Line Cost (USD) | Manufacturer | Sourcing Notes & Flags |
| :--- | :--- | :--- | :--- | ---: | ---: | ---: | :--- | :--- |
| **J2** | 40-pin 0.5mm ZIF FPC connector | Standard 40p 0.5mm bottom-contact SMD | Native 4-lane MIPI-DSI + I2C touch + backlight interface. | 1 | $0.50 | $0.50 | Molex / Amphenol / FH | Lock exact pinout to selected OEM panel datasheet before layout. |
| **PANEL1** | 10.1" IPS 1280×800 MIPI-DSI + CTP (800-nit) | Shenzhen OEM (BOE / Tianma cell) | High-brightness sunlight-readable automotive touchscreen, native 4-lane MIPI-DSI, I2C capacitive touch (GT911 / ILI2511). | 1 | $55.00 | $55.00 | Startek / Kingtech / Wisecoco | Replaces Riverdi `RVT101HVDNWCA0` ($172.34). RFQ 3 vendors at 100+ MOQ. |
| **U6** | Backlight boost LED driver | `TPS61165DRVR` | Hardware PWM-dimmed backlight driver fed from CM3 PWM GPIO. | 1 | $0.62 | $0.62 | Texas Instruments | WSON-6 2×2mm SMD. Re-added for bare native-DSI OEM panels. |
| **U9** | Ambient light sensor (I2C) | `VEML7700-TR` | Cabin lux sensing for automatic day/night display brightness. | 1 | $0.85 | $0.85 | Vishay | SMD optical sensor on shared I2C bus. |
| **R7** | Touch reset pull-up (10 kΩ) | `RC0402FR-0710KL` | Pulls `TOUCH_RST` to 3.3V. | 1 | $0.02 | $0.02 | Yageo | 0402 SMD. |

### 1.6 Audio Path (On-SoM RK817 Analog)
Total Block Cost: **$2.15**

- `U7` (`WM8960` / `ES8388`) is **deleted** — audio routes directly from Radxa CM3's integrated **RK817** PMIC codec (`HPL_OUT`/`HPR_OUT`/`MIC1_IN`/`MIC2_IN` on B2B Connector 3).

| Ref Des | Component | Part Number / Target Spec | Function | Qty | Est. Unit Cost (USD) | Est. Line Cost (USD) | Manufacturer | Sourcing Notes & Flags |
| :--- | :--- | :--- | :--- | ---: | ---: | ---: | :--- | :--- |
| **T1-T2** | SMD 1:1 audio isolation transformers | `SM-LP-5001` / 600:600Ω SMD class | Stereo galvanic ground isolation on AUX line-out (eliminates alternator whine). | 2 | $0.80 | $1.60 | Bourns / Triad | **Qty 2** (stereo pair); SMD package eliminates THT soldering pass. |
| **J3** | 3.5mm TRS AUX output jack (SMD) | `SJ2-35954A-SMT-TR` class | Stereo line-out to vehicle AUX input. | 1 | $0.25 | $0.25 | Same Sky (CUI) | SMD low-profile audio jack. |
| **J4** | 3.5mm microphone input jack (SMD) | Same Sky SMD 3.5mm jack | External hands-free voice assistant mic input into RK817 `MIC1_IN`/`MIC2_IN`. | 1 | $0.20 | $0.20 | Same Sky (CUI) | Matches J3 housing height. |
| **R12, C10-C13** | Mic bias & AC coupling passives | Generic 0402 SMD | RK817 mic bias resistor (`2.2 kΩ`) + audio coupling/EMI filter passives. | 5 | $0.02 | $0.10 | Yageo / Murata | 0402 SMD. |

### 1.7 FM Transmitter
Total Block Cost: **$0.00** *(Dropped for V1 Production)*

- `U8` (`KT0803K`), `Y1` (32.768 kHz crystal), `J5` (U.FL), and `R13-R15` are **removed** to eliminate broker-only silicon risk and avoid $5,000–$15,000+ in FCC Part 15.239 / CE RED intentional-radiator certification NRE. Audio output uses Bluetooth A2DP (primary) and isolated 3.5mm AUX (fallback).

### 1.8 USB Host, ESD/Power Protection, RTC & Debug
Total Block Cost: **$2.05**

- `U11` (`TS3USB30` mux), `U12` (`CH334R` 4-port hub), `Y2` (12 MHz crystal), `C17-C22`, and `R16` are **deleted** — Radxa CM3 natively provides dedicated `USB 2.0 OTG` (`J8`), `USB 2.0 Host` (`J6`), and `USB 3.0 Host` (`J7`).

| Ref Des | Component | Part Number / Target Spec | Function | Qty | Est. Unit Cost (USD) | Est. Line Cost (USD) | Manufacturer | Sourcing Notes & Flags |
| :--- | :--- | :--- | :--- | ---: | ---: | ---: | :--- | :--- |
| **J6-J7** | USB Type-A host receptacles (SMD) | `USB1070` (GCT SMD) | Wired Android Auto / CarPlay dongle or USB accessories (driven by native CM3 USB2 + USB3 hosts). | 2 | $0.30 | $0.60 | GCT | 100% SMD (replaces THT Rev B USB-A connectors). |
| **D3-D4** | USB 2.0 ESD protection arrays | `USBLC6-2SC6` (SOT-23-6) | Automotive cabin ESD clamp on `J8` USB-C OTG and `J6` USB 2.0 `DP/DM`. | 2 | $0.08 | $0.16 | STMicroelectronics | Place directly adjacent to `J8` and `J6` pins. |
| **D5** | USB 3.0 SuperSpeed ESD array | `TPD4E05U06DQAR` (USON-10) | Flow-through ESD clamp on `J7` USB 3.0 `SSTX`/`SSRX` pairs. | 1 | $0.14 | $0.14 | Texas Instruments | Ultra-low 0.5 pF capacitance preserves 90 Ω diff impedance. |
| **U15-U16** | Current-limited 5V USB power switches | `SY6280AAC` / `TPS2553` | 1.5 A current-limited VBUS switches on `J6`/`J7` preventing short-circuit CM3 brownouts. | 2 | $0.10 | $0.20 | Silergy / TI | SOT-23-5/6 SMD; programmable `R_iset` limit. |
| **U14, Y3, BT1, D2** | Offline I2C Real-Time Clock + Supercap | `PCF8563T` + `32.768 kHz` + `0.22F 5.5V` + `BAT54C` | Keeps accurate dashboard clock/date offline across vehicle key-off cycles on `I2C2` (`0x51`). | 1 | $0.60 | $0.60 | NXP / Seiko | Zero coin-cell battery replacement; trickle-charged via `1 kΩ` + `BAT54C`. |
| **J9** | UART console test pads | Bare PCB pogo-pin pads | Factory serial debug access (`GND`/`TX`/`RX`/`3V3`). | 1 | $0.00 | $0.00 | — | Replaces THT 0.1" Molex pin header. |
| **SD1** | microSD recovery slot (SMD) | `MEM2055` (GCT SMD) | Field recovery / alternate image boot (optional DNP at volume). | 1 | $0.35 | $0.35 | GCT | Push-push SMD slot, 1.90 mm profile. |

### 1.9 PCB & Assembly
Total Block Cost: **$16.25**

| Component | Part / Service | Function | Qty | Est. Unit Cost (USD) | Est. Line Cost (USD) | Manufacturer | Sourcing Notes & Flags |
| :--- | :--- | :--- | ---: | ---: | ---: | :--- | :--- |
| **PCB** | 4-layer controlled-impedance PCB (**218 × 138 mm Full-Screen**) | 100 Ω MIPI-DSI & 90 Ω USB diff-pair routing (`JLC04161H-3313` class), 6× M2.5 standoffs. | 1 | $12.50 | $12.50 | JLCPCB / PCBWay | Option 1 full-screen envelope (301 cm²); ports flush on enclosure edges. |
| **ASSY** | 100% single-pass SMT assembly + test | Automated pick-and-place + reflow + pogo-pin functional test (100+ qty). | 1 | $3.75 | $3.75 | Contract SMT fab | Eliminates THT hand/wave soldering pass (was $6.00). |

---

## 2. Budget & Cost Summary

| Summary Metric | Rev B Baseline (`PORTAL-CB-RB`) | Rev C Locked (`PORTAL-CB-RC`, Full-Screen + Hardened) | Delta |
| :--- | ---: | ---: | ---: |
| **Estimated Unit BOM (100+ qty)** | **$304.57** | **$127.63** | **-$176.94 (-58.1%)** |
| **100-Unit Pilot BOM Spend** | $30,457 | $12,763 | **-$17,694** |
| **1,000-Unit Production BOM Spend** | $304,570 | $127,630 | **-$176,940** |

### Out-of-BOM Landed Accessories & Mechanical COGS (Budget Separately)
Not included in the $127.63 PCBA + SoM + Display BOM above:
- **Thermal pad / low-profile aluminum heatsink** for RK3566 SoM (~$0.80 — recommended for sustained 60 fps in hot cabin ambient)
- **Dual-band U.FL external Wi-Fi/BT antenna** (~$1.00–$2.00)
- **Display mating FFC ribbon cable** (~$1.50–$3.00)
- **USB-C PD 30W car charger + braided USB-C cable** (~$4.00–$7.00)
- **Portable enclosure + dash/vent mount** (~$8.00–$20.00 at 100–500 qty)
- **Packaging, serial/model barcode labels, freight & FCC/CE testing**

---

## Document Revision History

| Revision | Date | Description of Change | Approved By |
| :--- | :--- | :--- | :--- |
| A | 2026-08-08 | Initial Master Hardware Shopping List (RPi 4/5 + HAT DIY). | HeadUnit OS Team |
| B | 2026-08-15 | Updated to custom Rev B carrier board Bill of Materials (CM3S SODIMM). | HeadUnit OS Team |
| C | 2026-12-09 | Locked Clean-Sheet Rev C Option A BOM (`PORTAL-CB-RC`, Full-Screen 218 × 138 mm PCB, $126.53/unit): Radxa CM3 4GB/32GB (Wi-Fi 5, RK817 audio, 3× native USB), 800-nit OEM MIPI-DSI panel, `TPS54302` (10 µH `L1`), `TPS562201`, 4-layer all-SMT, OverlayFS, FM Tx dropped. | HeadUnit OS Team |
