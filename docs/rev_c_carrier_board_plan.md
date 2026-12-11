# Portal (HeadUnit OS) — Rev C Custom Carrier Board Architecture & Layout Plan

**Structured in accordance with IEC/IEEE 82079-1:2019 Engineering Documentation Conventions**

---

## Document Identification

| Item | Specification |
| :--- | :--- |
| **Document Title** | Portal — Rev C Clean-Sheet Carrier Board Architecture, Pin Map & PCB Plan |
| **Document Type** | Hardware Engineering Design Plan (Schematic & PCB Layout Spec) |
| **Document Identifier** | HUOS-HW-PLAN-001-REV-C |
| **Revision** | C — Clean-Sheet Redesign (**Option A Locked**: Radxa CM3 4GB/32GB + 800-nit OEM Panel) |
| **Issue Date** | 2026-12-09 |
| **Model Number** | `PORTAL-CB-RC` |
| **Target Unit BOM** | **$127.63** (100+ qty, Full-Screen 218 × 138 mm PCB + RTC + USB Protection) — see `docs/pcb_carrier_board_bom_revC.xlsx` |
| **Datasheet Package** | `docs/datasheets/` (20 verified manufacturer PDFs + Radxa CM3 v1.3 pinout) |

---

## 1. Design Objectives & Architectural Overview

Rev C is a **clean-sheet, 4-layer, 100% single-pass SMT, full-screen (218 × 138 mm)** carrier board built around the **Radxa CM3 (RK3566 + RK817 PMIC/Audio Codec, 4GB LPDDR4, 32GB eMMC, dual-band 2.4/5 GHz Wi-Fi 5 + BT 5.0)**. Compared to Rev B (`PORTAL-CB-RB`, $304.57), Rev C cuts BOM cost by **58.1% (-$176.94/unit)** while eliminating nine Rev B ICs/crystals/resistors (`U4`, `U5`, `U7`, `U8`, `U11`, `U12`, `Y1`, `Y2`, `R6`) and resolving every Rev B hardware blocker. *(Rev B designators `U11`, `U12` and `Y1` are retired and never reused in Rev C; new Rev C parts take fresh designators `U14`–`U16` and `Y3`.)*

```
┌──────────────────────────────────────────────────────────────────────────────┐
│                 PORTAL REV C CARRIER BOARD (PORTAL-CB-RC)                    │
│                 4-Layer Controlled Impedance • Single-Pass SMT               │
│                                                                              │
│  [J8 USB-C 16p] ──(CC1/CC2)──▶ [U10 CH224K] (6.8kΩ CFG1 → 9V, DP=DM short)  │
│        │                                                                     │
│        ├──(VBUS 9V)──▶ [F1 3A PTC] + [D1 SMAJ24A-Q] + [C1 47µF]             │
│        │                    │                                                │
│        │                    ▼                                                │
│        │             [U1 TPS54302] (28V/3A Sync Buck, 10µH) ──▶ +5V_SYS     │
│        │                    │                                                │
│        │                    ├──▶ CM3 +5V_INPUT (6 pins) + USB VBUS + U6 BL  │
│        │                    └──▶ [U2 TPS562201] (EN ← CM3 +3V3) ──▶ +3V3_IO │
│        │                                                                     │
│        └──(D+/D- direct, NO MUX!)────────────────────────────────────┐      │
│                                                                      ▼      │
│  ┌─────────────────────────────────────────────────────────────────────┐    │
│  │  RADXA CM3 SoM (3× 100-pin Hirose DF40C-100DS-0.4V(51) B2B)         │    │
│  │  Conn 1 (J69): +5V_IN, +3V3_OUT, I2C2, PWM4, UART2, SDMMC0, PWR/RST │    │
│  │  Conn 2 (J68): USB_OTG0, MIPI_DSI_TX1 (All 4 Lanes + CLK)           │    │
│  │  Conn 3 (J1) : RK817 Audio (HPL/HPR/MIC1/2), USB3_HOST1, USB2_HOST2 │    │
│  │                LCD/Touch GPIOs, SARADC_VIN0 Recovery                │    │
│  └───┬──────────────────┬────────────────────┬────────────────────┬────┘    │
│      │                  │                    │                    │         │
│  MIPI_DSI_TX1     RK817 Analog         USB2_HOST2 +         SDMMC0 + UART2  │
│  + I2C2 + PWM4    HPL/HPR/MIC1         USB3_HOST1           + Recovery      │
│      │                  │                    │                    │         │
│      ▼                  ▼                    ▼                    ▼         │
│  [J2 40p FPC]    [T1-T2 Iso Xfmr]     [J6 USB2-A SMD]      [SD1 MEM2055]   │
│  [U6 TPS61165]   [J3 3.5mm AUX]       [J7 USB3-A SMD]      [J9 UART Pads]  │
│  [U9 VEML7700]   [J4 3.5mm Mic]       (w/ ESD + VBUS lim)  [SW1 Recovery]  │
│  10.1" 800-nit   (Spare SPK pads)                                           │
└──────────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Verified Radxa CM3 (v1.3) 3× 100-Pin B2B Pin Map

All pin numbers below are extracted directly from `docs/datasheets/SOM-MOD_Radxa_CM3_v1.3_Pinout.xlsx` and cross-checked against `docs/datasheets/SOM-MOD_Radxa_CM3_v1.31A_Schematic.pdf`.

### 2.1 Power & Control (Connector 1 `J69` + Connector 3 `J1`)

| Connector | Pin(s) | CM3 Signal Name | Carrier Net | Direction | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Conn 1 (`J69`) | 77, 79, 81, 83, 85, 87 | `+5V_INPUT` | `+5V_SYS` | **Input** | Main 5.0V/3A supply from `U1` (`TPS54302`). Place 2× 22 µF + 0.1 µF close to pins. |
| Conn 1 (`J69`) | 84, 86 | `+3V3` (`VCC_3V3`) | `CM3_3V3_OUT` | **Output** | **DO NOT short to `U2` output!** Wire Pin 84 via 10 kΩ to `U2` (`TPS562201`) `EN` so `+3V3_IO` sequences strictly after CM3 PMIC startup (prevents back-powering latchup). |
| Conn 1 (`J69`) | 99 | `PWRON_KEY` | `PWRON_BTN` | Input | Optional tactile power button to GND (or test pad). |
| Conn 1 (`J69`) | 100 | `PMIC_RESET_KEY` | `RESET_BTN` | Input | Optional tactile reset button / test pad to GND. |
| Conn 3 (`J1`) | 26 | `SARADC_VIN0_KEY/RECOVERY` | `RECOVERY_KEY` | Input | Add miniature SMD tactile switch (`SW1`) to GND for Maskrom/Loader eMMC flashing over `J8` USB-C. |
| Conn 3 (`J1`) | 97 | `USB_OTG0_VBUSDET` | `USB_OTG_VBUS` | Input | Tie via 10 kΩ / voltage divider (≤5V max!) to `J8` VBUS so CM3 detects USB-C host/PC connection during flashing. |
| All 3 Conns | All GND pins | `GND` | `GND` | Power | Tie **every** GND pin directly via short vias to Layer 2 solid GND plane. |

### 2.2 Display, Touch & Auto-Brightness (Connector 2 `J68`, Connector 1 `J69`, Connector 3 `J1`)

> [!NOTE]
> **MIPI-DSI Channel Selection (verified 2026-12-10):** `MIPI_DSI_TX1` places **all 4 data lanes + clock contiguously on Connector 2 (`J68`)**, yielding the cleanest, shortest parallel 100 Ω differential routing. Radxa's own CM3 IO board 10" panel overlays (`radxa-cm3-io-radxa-display-10fhd.dts`, `radxa-cm3-io-radxa-10p1inch-display.dts` in `radxa-pkg/radxa-overlays`) also drive **`dsi1`**, so TX1 is the supported path. TX1 is also not shared with LVDS (TX0 is).
>
> **Control GPIOs differ from Radxa's overlay.** That overlay uses `PWM2` for backlight, `GPIO3_D7` backlight enable, `GPIO0_D6` panel power, `GPIO4_A1` touch power, `GPIO4_A0` panel reset, `I2C2_M1` for touch, and `GPIO0_B3`/`GPIO0_B4` for touch INT/RST. The pins in the table below are a different set. Either works, because Portal will ship its own overlay, but this board must have one. **The table also has no panel reset line — add one once the panel datasheet confirms the panel needs it.**

| Connector | Pin(s) | CM3 Signal Name | Carrier Net | Target | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Conn 2 (`J68`) | 175 / 177 | `MIPI_DSI_TX1_D0N` / `D0P` | `DSI_D0_N` / `P` | `J2` FPC | 100 Ω diff pair |
| Conn 2 (`J68`) | 181 / 183 | `MIPI_DSI_TX1_D1N` / `D1P` | `DSI_D1_N` / `P` | `J2` FPC | 100 Ω diff pair |
| Conn 2 (`J68`) | 187 / 189 | `MIPI_DSI_TX1_CLKN` / `CLKP` | `DSI_CLK_N` / `P` | `J2` FPC | 100 Ω diff pair (reference length) |
| Conn 2 (`J68`) | 193 / 195 | `MIPI_DSI_TX1_D2N` / `D2P` | `DSI_D2_N` / `P` | `J2` FPC | 100 Ω diff pair |
| Conn 2 (`J68`) | 194 / 196 | `MIPI_DSI_TX1_D3N` / `D3P` | `DSI_D3_N` / `P` | `J2` FPC | 100 Ω diff pair |
| Conn 1 (`J69`) | 56 / 58 | `I2C2_SCL_M0` / `SDA_M0` | `I2C2_SCL` / `SDA` | `J2` Touch + `U9` ALS + `U14` RTC | Shared I2C2 bus (4.7 kΩ pull-ups to `+3V3_IO`); `VEML7700` = `0x10`, `PCF8563` = `0x51`, GT911 = `0x5D`/`0x14` |
| Conn 1 (`J69`) | 46 | `PWM4` (`GPIO0_C3`) | `BL_PWM` | `U6` (`TPS61165` CTRL) | Hardware PWM backlight dimming (`10 kΩ` pull-down so backlight stays off during boot) |
| Conn 3 (`J1`) | 4 | `GPIO3_A1` (`LCD1_PWREN_H`) | `LCD_PWR_EN` | Panel VDD load switch / EN | Portal overlay assignment (Radxa's 10" overlay uses `GPIO0_D6` instead) |
| Conn 3 (`J1`) | 6 | `GPIO3_B4` (`TP_RST_L`) | `TOUCH_RST` | `J2` Touch RST | `R7` 10 kΩ pull-up to `+3V3_IO` |
| Conn 3 (`J1`) | 8 | `GPIO3_C1` (`TP_INT_L`) | `TOUCH_INT` | `J2` Touch INT | Capacitive touch interrupt |

### 2.3 On-SoM RK817 Analog Audio (Connector 3 `J1`)

| Connector | Pin(s) | CM3 Signal Name | Carrier Net | Target | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Conn 3 (`J1`) | 50 | `HPL_OUT` | `AUD_L_RAW` | `T1` Pri+ → `J3` Tip | Left stereo line-out via AC coupling cap + isolation xfmr |
| Conn 3 (`J1`) | 54 | `HPR_OUT` | `AUD_R_RAW` | `T2` Pri+ → `J3` Ring | Right stereo line-out via AC coupling cap + isolation xfmr |
| Conn 3 (`J1`) | 52 | `HP_SNS` | `AUD_GND_SNS` | `T1`/`T2` Pri- return | Ground sense reference for RK817 headphone stage |
| Conn 3 (`J1`) | 36 | `HP_DET_L` (`GPIO4_C6`) | `AUX_DET_N` | `J3` Detect (optional) | Detects 3.5mm AUX cable insertion |
| Conn 3 (`J1`) | 64 | `MIC1_IN` | `MIC_P` | `J4` Mic Tip | External hands-free voice mic input + `2.2 kΩ` bias network |
| Conn 3 (`J1`) | 66 | `MIC2_IN` | `MIC_N` | `J4` Mic Return / GND | Pseudo-differential return for low cabin noise |
| Conn 3 (`J1`) | 58 / 60 | `SPKN_OUT` / `SPKP_OUT` | `SPK_N` / `SPK_P` | 2-pin DNP test pads | Free 1.3W Class-D mono output for optional internal chime speaker |

### 2.4 Native USB Ports, microSD & Debug (Connectors 1, 2, 3)

| Connector | Pin(s) | CM3 Signal Name | Carrier Net | Target | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Conn 2 (`J68`) | 105 / 103 / 101 | `USB_OTG0_DP` / `DM` / `ID` | `OTG_DP` / `DM` / `ID` | `J8` USB-C | 90 Ω diff pair direct to `J8` (zero mux!) |
| Conn 3 (`J1`) | 63 / 65 | `USB2_HOST2_DP` / `DM` | `USB2_DP` / `DM` | `J6` SMD USB-A | 90 Ω diff pair — wired AA/CarPlay dongle or accessory |
| Conn 3 (`J1`) | 45 / 47 | `USB3_HOST1_DP` / `DM` | `USB3_DP` / `DM` | `J7` SMD USB-A | 90 Ω diff pair — high-speed USB 3.0 host port |
| Conn 3 (`J1`) | 51/53, 57/59 | `USB3_HOST1_SSTXP/N`, `SSRXP/N` | `USB3_TX/RX` | `J7` (`USB1070`) | 90 Ω diff pairs w/ 0.1 µF AC coupling caps on TX pair! |
| Conn 1 (`J69`) | 57, 62, 63, 67, 69, 61, 75, 76 | `SDMMC0_CLK/CMD/D0-D3/PWREN/DET` | `SD_*` | `SD1` (`MEM2055`) | 50 Ω single-ended, series 22–33 Ω on CLK |
| Conn 1 (`J69`) | 55 / 51 | `UART2_TX` / `UART2_RX` | `DBG_TX` / `DBG_RX` | `J9` Pogo Pads | 1.5 Mbps Rockchip console (`GND`, `TX`, `RX`, `CM3_3V3_OUT`) |

---

## 3. Datasheet-Verified Circuit Design Specifications (5-Sheet Hierarchy)

### Sheet 1 — Power Input (`J8`, `U10`) & DC-DC Regulation (`U1`, `U2`)

1. **USB-C PD 9V Trigger (`U10` `CH224K` — per `U10_WCH_CH224K_Datasheet.pdf` §5.2.1 & §5.5):**
   - **Pure-PD Mode (critical so `J8` USB-C OTG flashing works with zero mux!):** Leave `U10` Pins 4 & 5 (`DP`/`DM`) **disconnected** from `J8`, and **short `U10` Pin 4 (`DP`) directly to Pin 5 (`DM`)** per CH224K datasheet §5.5. Leave Pin 8 (`VBUS`) NC or via `10 kΩ` to `VBUS_IN`.
   - **9V Voltage Request:** Connect `CFG1` (Pin 2) through **`6.8 kΩ` 1%** to GND (`CFG2` Pin 3 = NC, `CFG3` Pin 9 = NC).
   - **CH224K Supply:** `VDD` (Pin 1) through **`1 kΩ`** series resistor to `VBUS_IN` + **`1 µF` 0402** decoupling cap to GND; `EPAD` (Pin 0) to GND.
   - **CC Lines:** Connect `J8` `CC1`/`CC2` directly to `U10` Pins 6/7 (`CC1`/`CC2`). *(Do not add conflicting pull-ups; CH224K manages CC negotiation internally.)*
   - **Input Protection:** `VBUS_IN` → `F1` (`MF-MSMF300X-2`, 3A PTC) → `D1` (`SMAJ24A-Q`, 24V standoff) + `C1` (`47 µF/25V` SMD) + `C2` (`0.1 µF/50V` 0402) → **`+VBUS_9V`**.

2. **Main 5.0V / 3A Buck (`U1` TI `TPS54302` — per `U1_TI_TPS54302_28V_3A_Buck.pdf` Fig. 7-1):**
   - Input range: **4.5V – 28V** (handles 9V PD nominal, 5V bench/fallback, and 20V PD fault without damage!).
   - **`L1` Inductor (locked):** Bourns **`SRP7028A-100M`** — `10 µH`, 3.5 A Irms, 6 A Isat, 7.3×6.6×2.8 mm shielded SMD. Per TI §7.2.3.5.1 (5.08 V out, 400 kHz): ripple ≈ 0.55 A and peak ≈ 3.28 A at 9 V in, peak ≈ 3.47 A at a 20 V PD fault, RMS ≈ 3.0 A. The 6 A Isat also covers the `TPS54302` high-side current limit (4–6 A, 5 A typ) during a short. *(The earlier picks are too small: `SRP4020TA-100M` is 1.8 A Irms / 2.3 A Isat; `SRP5030T-100M` is 2.75 A / 3.5 A and being discontinued.)*
   - **Feedback Divider ($V_{\text{ref}} = 0.596\text{ V}$):** `R_top = 100 kΩ` 1%, `R_bot = 13.3 kΩ` 1% → $V_{\text{out}} = 5.08\text{ V}$ (slight headroom compensates trace/connector IR drop), `C_ff = 75 pF` (or 68 pF) across `R_top`, `C_boot = 0.1 µF` (`BOOT` Pin 6 to `SW` Pin 2).
   - **Bulk Caps:** `10 µF/35V` + `0.1 µF` on `VIN`; `2× 22 µF/10V` MLCC on `+5V_SYS`. Leave `EN` (Pin 5) floating (internal pull-up) for auto-start.

3. **Peripheral 3.3V / 2A Buck (`U2` TI `TPS562201` — per `U2_TI_TPS562201_17V_2A_Buck.pdf`):**
   - Fed from `+5V_SYS` → **`+3V3_IO`**.
   - **Sequenced Enable:** Drive `EN` from `CM3_3V3_OUT` (Conn 1 Pin 84) via `10 kΩ` (with `100 kΩ` pull-down) so peripherals never back-power CM3 I/O pins during boot/reset.
   - **Feedback Divider ($V_{\text{FB}} = 0.768\text{ V}$):** `R_top = 33.2 kΩ` 1%, `R_bot = 10.0 kΩ` 1% → $V_{\text{out}} = 3.32\text{ V}$.
   - **Inductor & Caps:** `L2 = 2.2 µH` (`SRN3015-2R2M`), `C_boot = 0.1 µF`, `10 µF` input, `2× 22 µF` output.

### Sheet 2 — Radxa CM3 Compute Module (`SOM1`–`SOM3`)
- Three `Hirose DF40C-100DS-0.4V(51)` 100-pin receptacles positioned to exact Radxa CM3 mechanical coordinates (verify spacing against `SOM-MOD_Radxa_CM3_Datasheet.pdf` p.12 & `SOM1-SOM3_Hirose_DF40C-100DS_Ref_CM4_Datasheet.pdf`).
- Include 4× M2.5 mounting standoff pads matching CM3's 4 corners (grounded via 1 MΩ // 0.1 µF or direct GND depending on EMI plan).
- Local decoupling: `2× 22 µF` + `4× 0.1 µF` directly adjacent to Conn 1 `+5V_INPUT` pins 77–87.

### Sheet 3 — Display Interface (`J2`, `U6`, `U9`)
- **`J2` (40-pin 0.5mm ZIF FPC):** Pinout locked once Phase 1 OEM 10.1" 800-nit panel datasheet arrives. Place `J2` directly adjacent to CM3 Connector 2 (`MIPI_DSI_TX1` pins 175–196) to keep DSI traces <50 mm.
- **`U6` (`TPS61165DRVR` WSON-6):** Powered from `+5V_SYS`, `CTRL` driven by `BL_PWM` (Conn 1 Pin 46, `10 kΩ` pull-down), `10 µH` boost inductor, `40V` Schottky diode (`MBR0540` / `B5819W`), `Rset` sized to OEM panel backlight string current ($I_{\text{LED}} = 0.200\text{ V} / R_{\text{set}}$).
- **`U9` (`VEML7700-TR`):** Positioned near the front bezel light-pipe opening, on `I2C2` (`0x10`) powered by `+3V3_IO` with `0.1 µF` bypass.

### Sheet 4 — RK817 Analog Audio (`T1-T2`, `J3`, `J4`)
- Route `HPL_OUT` / `HPR_OUT` / `HP_SNS` cleanly away from switching nodes (`U1`, `U2`, `U6`) over a clean quiet ground return.
- **`T1-T2` Audio Isolation Transformers:** Place 1:1 **20 Hz–20 kHz** full-band transformers inline before `J3` (`SJ2-35954A-SMT-TR`), keeping `J3`'s output ground **galvanically isolated** from carrier board `GND` (minimum 1.5 mm copper clearance moat around `J3` secondary side!).
- **`J4` Microphone Input:** Route to `MIC1_IN`/`MIC2_IN` with RC RF-noise filter (`100 Ω` + `1 nF`) and `2.2 kΩ` bias per RK817 reference schematic (`SOM-MOD_Radxa_CM3_v1.31A_Schematic.pdf` p.19).

### Sheet 5 — Native USB Host (`J6`, `J7`), ESD & Power Switches, I2C RTC (`U14`), microSD (`SD1`) & Debug (`J9`)
- **Locked USB Protection (+\$0.50 total):**
  - **ESD diode arrays:** `D3`/`D4` (`USBLC6-2SC6`, SOT-23-6) directly adjacent to `J8` USB-C OTG and `J6` USB 2.0 `DP/DM`, plus `D5` (`TPD4E05U06`, USON-10) flow-through ESD on `J7` USB 3.0 `SSTX`/`SSRX` pairs.
  - **Current-limited 5V USB power switches:** `U15`/`U16` (`SY6280AAC`, SOT-23-5, `R_iset = 4.7 kΩ` → ~1.45 A limit) on `J6` and `J7` VBUS with `22 µF` output bulk caps so a shorted USB cable/dongle cannot brown out the Radxa CM3.
- **Locked Offline Real-Time Clock (+\$0.60 total):**
  - **`U14` (`PCF8563T`, SOIC-8) on `I2C2` (address `0x51`)** with `Y3` (`32.768 kHz` SMD crystal + `12.5 pF` load caps) and **`BT1` (`0.22F` 5.5V SMD supercapacitor)** charged from `+3V3_IO` via dual Schottky diode `D2` (`BAT54C`) + `1 kΩ` current-limiting resistor. Keeps accurate dashboard time/date offline across vehicle key-off cycles with zero coin-cell battery replacement!
- **USB 3.0 TX AC Coupling:** Place `0.1 µF` 0402 X7R caps in series on `USB3_HOST1_SSTXP` and `SSTXN` close to `J7` (`USB1070`).
- **`SD1` (`GCT MEM2055`):** Keep `SDMMC0` traces short (<40 mm), matched within ±5 mm, `22 Ω` series resistor on `SDMMC0_CLK`, `10 µF` + `0.1 µF` at `SD1` VDD.
- **`J9` UART Console:** Four 1.2 mm exposed bottom-side gold pogo pads (`GND`, `UART2_TX`, `UART2_RX`, `CM3_3V3_OUT`) spaced on 2.54 mm centers.

---

## 4. 4-Layer PCB Stackup & High-Speed Layout Rules

Target stackup: **JLCPCB `JLC04161H-3313`** (1.6 mm FR4, 1 oz outer / 0.5 oz inner, controlled impedance):

| Layer | Role | Routing Rules |
| :--- | :--- | :--- |
| **L1 (Top)** | Primary Signal & Components | CM3 B2B connectors, high-speed `MIPI_DSI_TX1` (100 Ω diff) and `USB` (90 Ω diff) with zero layer transitions if possible, DC-DC bucks (`U1`, `U2`, `U6`) with tight hot loops. |
| **L2 (Inner 1)** | **Unbroken Solid `GND` Plane** | Continuous reference plane under ALL MIPI-DSI, USB, and SDMMC0 traces. **No splits** except the galvanic isolation moat strictly under `J3` AUX secondary pins. |
| **L3 (Inner 2)** | Power Polygons + Low-Speed | Wide `+5V_SYS`, `+VBUS_9V`, `+3V3_IO` copper pours; low-speed I2C, PWM, GPIO, audio signals. |
| **L4 (Bottom)** | Secondary Signal & Test Pads | `J9` UART pogo pads, `SW1` recovery access (or edge-mounted), thermal vias under `U1`/`U6`/`U10`, secondary ground pour stitched to L2. |

### Locked Mechanical Envelope — Option 1: Full-Screen Carrier PCB (`218.0 × 138.0 mm`)
- **Board Dimensions:** **`218.0 mm × 138.0 mm`** (300.8 cm², 1.6 mm FR4, 4-layer `JLC04161H-3313`), inset ~6 mm per side inside the **230 × 149 mm** 10.1" portable enclosure wall/bezel.
- **Mounting & Anti-Warp Standoffs:** **6× M2.5 plated mounting holes** (4× perimeter corners + 2× mid-edge top/bottom standoffs flanking the CM3 & FPC zone) to eliminate reflow/handling warp across the 218 mm span and protect the 0.4 mm pitch `DF40C` B2B connectors.
- **Locked Edge & Zone Placement:**
  - **Left-Center:** `SOM1`–`SOM3` (Radxa CM3 55 × 40 mm + 4× corner M2.5 bosses + low-profile aluminum heatsink) + metal-free left-edge channel for U.FL dual-band 5 GHz Wi-Fi/BT antenna routing.
  - **Top-Center:** `J2` (40-pin 0.5 mm MIPI-DSI FPC connector aligned to LCD ribbon exit) + `U9` (`VEML7700-TR` ambient light sensor positioned directly at the top bezel light-pipe).
  - **Bottom-Center:** `J8` (`USB4105-GF-A` 16-pin USB-C PD + OTG) flush on bottom enclosure wall, flanked by `U10` (`CH224K`), `F1`, `D1`, `U1` (`TPS54302` w/ `10 µH` `L1`), and `U2` (`TPS562201`).
  - **Right Edge:** `J6` (`USB2`), `J7` (`USB3`), `J3` (3.5mm AUX w/ `T1-T2` + 1.5 mm galvanic isolation moat), and `J4` (3.5mm Mic) — all flush with enclosure cutouts, zero internal extension cables.
  - **Service / Bottom Access:** `SD1` (`MEM2055` microSD recovery slot), `J9` (4-pin UART2 pogo pads), and `SW1` (Maskrom/Recovery switch).

### Signal Integrity & Mechanical Constraints
- **MIPI-DSI (`100 Ω ±10%` diff):** Trace width/spacing calculated against `JLC04161H-3313` (~0.13 mm width / 0.16 mm gap on L1 over L2 GND — confirm in fab calculator); intra-pair skew **≤ 0.15 mm**, inter-pair skew (D0–D3 vs. CLK) **≤ 0.50 mm**; ≥ 3× trace width spacing between adjacent pairs.
- **USB 2.0 / 3.0 (`90 Ω ±10%` diff):** Intra-pair skew **≤ 0.25 mm** (≤ 0.15 mm on USB 3.0 SS pairs); avoid 90° bends; stitch GND return vias adjacent to any via transitions.
- **5 GHz Wi-Fi / BT Keepout:** Route external U.FL coaxial pigtail cleanly away from `U1`/`U6` switching inductors; leave copper/metal keepout if CM3 onboard PCB antenna is ever tested.
- **Thermal Path:** Reserve unobstructed clearance above RK3566 SoC die on the CM3 top face for a **low-profile aluminum heatsink / silicone thermal pad** mating to the enclosure.
- **Connector Edge Placement:** Group external-facing ports (`J8` USB-C, `J6`/`J7` USB-A, `J3` AUX, `J4` Mic) along the designated enclosure edge(s); keep `J2` display FPC positioned centrally on the rear side facing the 10.1" panel ribbon exit.

---

## 5. Pre-Layout Gate & Step-by-Step KiCad Execution Plan

### Gate Checks Before Freezing KiCad Layout
1. **Lock `PANEL1` & `J2` Pinout:** Receive Phase 1 Shenzhen OEM 10.1" 800-nit panel datasheet (confirm 4-lane DSI pin order, backlight voltage/current for `U6`, and touch I2C controller).
2. **Lock `T1-T2` Isolation Transformer Footprint:** Choose between sourcing a true 20 Hz–20 kHz SMD transformer, keeping THT Triad `TY-250P` (20 Hz–20 kHz), or moving isolation to an external inline cable.
3. ~~**Confirm `L1` 10 µH Update in BOM**~~ **Closed (C.4):** `L1` = Bourns `SRP7028A-100M` (10 µH, 6 A Isat) in the BOM; still re-quote its price and add its datasheet. *(USB hardening — `D3`–`D5` ESD arrays + `U15`/`U16` `SY6280` current-limit switches, +$0.50 — was approved and locked in Rev C.2.)*

### KiCad 10 Execution Sequence (`hardware/pcb_revC/`)
1. **Create KiCad 10 Project (`portal_carrier_revC.kicad_pro`)** with 5 hierarchical schematic sheets matching Section 3.
2. **Build/Verify Real Symbols & Footprints** directly from `docs/datasheets/` (zero generic placeholder footprints — assign exact `DF40C-100DS-0.4V(51)`, `USB4105-GF-A`, `USB1070`, `MEM2055`, `SJ2-35954A-SMT-TR`, `SOT-23-6`, `ESSOP-10`, `WSON-6`, `SMA`, `1812` footprints).
3. **Run ERC to Zero Errors** across all 5 sheets (verify power flags, no-connects on unused CM3 pins, and `U10` `DP=DM` short).
4. **Board Outline, 4-Layer Stackup & Placement:** Lock enclosure board dimensions and mounting holes, place edge connectors + `SOM1-SOM3` + `J2` + power stages.
5. **Controlled-Impedance Routing & DRC:** Route MIPI-DSI & USB diff pairs first over solid L2 GND, then power pours, audio (with `J3` isolation moat), and slow I/O; pass full KiCad DRC + JLCPCB DFM rules.
6. **Generate Manufacturing Outputs & EVT Bring-Up:** Export Gerbers, Excellon drills, IPC-2581/BOM CSV, and CPL pick-and-place; bring up 5 EVT units through six validation stages in order: (1) 9V PD + 5V/3.3V rails (CM3 unpopulated), (2) CM3 boot + UART2 console + Maskrom USB-C flash, (3) MIPI-DSI 800-nit display + touch + `U6` PWM + `U9` ALS, (4) 5 GHz Wireless AA + BT 5.0 concurrency, (5) RK817 AUX + Mic audio test, (6) 100× OverlayFS hard power-pull test.

---

## Document Revision History

| Revision | Date | Description of Change | Author |
| :--- | :--- | :--- | :--- |
| C | 2026-12-09 | Initial datasheet-verified Clean-Sheet Rev C (`PORTAL-CB-RC`) architecture, Radxa CM3 v1.3 pin map, 5-sheet circuit spec, 4-layer stackup, and KiCad execution plan. | HeadUnit OS Engineering |
| C.1 | 2026-12-09 | Locked **Option 1 Full-Screen PCB envelope (`218.0 × 138.0 mm`, 6× M2.5 standoffs)** and edge connector zones; updated Rev C BOM target to $126.53/unit (-58.5% vs. Rev B). | HeadUnit OS Engineering |
| C.2 | 2026-12-09 | Added locked `U14` `PCF8563T` I2C RTC + supercap (`+$0.60`) and `D3-D5` USB ESD + `U15-U16` `SY6280` 5V current-limit switches (`+$0.50`); updated Rev C BOM to $127.63/unit (-58.1% vs. Rev B). | HeadUnit OS Engineering |
| C.3 | 2026-12-10 | Corrected Section 1 savings to -$176.94 (-58.1%) to match C.2 BOM; re-designated new Rev C parts to avoid reusing retired Rev B designators (RTC `U11`→`U14`, USB switches `U12-U13`→`U15-U16`, RTC crystal `Y1`→`Y3`; C.2 entry updated to match); marked USB hardening gate as closed; clarified 5 EVT units / 6 stages. | HeadUnit OS Engineering |
| C.4 | 2026-12-10 | Locked `L1` = Bourns `SRP7028A-100M` (10 µH, 3.5 A Irms, 6 A Isat) after sizing against TPS54302 §7.2.3.5.1, since the earlier `SRP4020TA-100M`/`SRP5030T-100M` picks are under-rated for 3 A; confirmed `MIPI_DSI_TX1` against Radxa's CM3 IO 10" overlays and noted that the control GPIOs differ from that overlay (custom Portal overlay required) and that no panel reset line is assigned yet; closed gate check 3. | HeadUnit OS Engineering |
