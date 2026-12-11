# Portal Rev C (`PORTAL-CB-RC`) — Technical Datasheets & Pinout Package

All official manufacturer datasheets, mechanical drawings, and module pinout files for the locked **Option A Rev C BOM** (`docs/pcb_carrier_board_bom_revC.xlsx` / `docs/hardware_shopping_list.md`). Every linked file below has been downloaded and content-verified against its target part number. Rows marked ⚠️ are still missing their datasheet.

---

## 1. Master Datasheet Index

| Ref Des | Subsystem | Component / Part Number | Local File | Key Design / Footprint Notes |
| :--- | :--- | :--- | :--- | :--- |
| **SOM-MOD** | Compute | Radxa CM3 (RK3566, 4GB/32GB, Wi-Fi 5 + BT 5.0) | [SOM-MOD_Radxa_CM3_Datasheet.pdf](./SOM-MOD_Radxa_CM3_Datasheet.pdf) | 64p Rev 1.2 datasheet; includes mechanical dimensions & DF40C mating spec (p.12) |
| **SOM-MOD** | Compute | Radxa CM3 Product Brief (Latest v2.5) | [SOM-MOD_Radxa_CM3_Product_Brief_v2.5.pdf](./SOM-MOD_Radxa_CM3_Product_Brief_v2.5.pdf) | 10p SKU matrix, wireless & electrical overview |
| **SOM-MOD** | Compute | Radxa CM3 v1.3 Pinout Spreadsheet | [SOM-MOD_Radxa_CM3_v1.3_Pinout.xlsx](./SOM-MOD_Radxa_CM3_v1.3_Pinout.xlsx) | Definitive 3× 100-pin B2B pin map (MIPI-DSI, RK817 audio, USB OTG/2.0/3.0, I2C, PWM) |
| **SOM-MOD** | Compute | Radxa CM3 v1.31A Module Schematic | [SOM-MOD_Radxa_CM3_v1.31A_Schematic.pdf](./SOM-MOD_Radxa_CM3_v1.31A_Schematic.pdf) | 23p official module schematic showing internal RK817 PMIC/codec & B2B routing |
| **SOM1-SOM3** | Compute | Hirose `DF40C-100DS-0.4V(51)` (3× 100-pin B2B) | [SOM1-SOM3_Hirose_DF40C-100DS_Ref_CM4_Datasheet.pdf](./SOM1-SOM3_Hirose_DF40C-100DS_Ref_CM4_Datasheet.pdf) | 30p reference with official Hirose `DF40C-100DS-0.4V(51)` footprint & mating layout |
| **U10** | Power Input | WCH `CH224K` USB-C PD Sink Controller | [U10_WCH_CH224K_Datasheet.pdf](./U10_WCH_CH224K_Datasheet.pdf) | 8p v1F; ESSOP-10; CFG1/2/3 = GND selects fixed 9V PDO |
| **J8** | Power / OTG | GCT `USB4105-GF-A` 16-pin SMD USB-C | [J8_GCT_USB4105-GF-A_Drawing.pdf](./J8_GCT_USB4105-GF-A_Drawing.pdf) | 2p mechanical drawing & PCB land pattern; 5A VBUS, right-angle SMD |
| **D1** | Protection | Bourns `SMAJ24A-Q` / `SMAJ26A-Q` TVS Diode | [D1_SMAJ24A_SMAJ26A_TVS.pdf](./D1_SMAJ24A_SMAJ26A_TVS.pdf) | 6p AEC-Q101 400W DO-214AC (SMA); 24V/26V standoff above 20V USB-PD ceiling |
| **F1** | Protection | Bourns `MF-MSMF300X-2` 3A PTC Fuse | [F1_Bourns_MF-MSMF_PTC_Fuse.pdf](./F1_Bourns_MF-MSMF_PTC_Fuse.pdf) | 16p AEC-Q200 1812 SMD resettable fuse |
| **U1** | DC-DC 5V | TI `TPS54302` (28V/3A Synchronous Buck — Primary) | [U1_TI_TPS54302_28V_3A_Buck.pdf](./U1_TI_TPS54302_28V_3A_Buck.pdf) | 32p SOT-23-6; 4.5–28V input (survives 20V PD fault), 3A continuous |
| **U1 (Alt)** | DC-DC 5V | TI `TPS563201` (17V/3A Synchronous Buck — Alt) | [U1_alt_TI_TPS563201_17V_3A_Buck.pdf](./U1_alt_TI_TPS563201_17V_3A_Buck.pdf) | 30p SOT-23-6 ultra-low-cost alternate (17V max input — use `TPS54302` for 20V PD margin) |
| **U2** | DC-DC 3.3V | TI `TPS562201` (17V/2A Synchronous Buck) | [U2_TI_TPS562201_17V_2A_Buck.pdf](./U2_TI_TPS562201_17V_2A_Buck.pdf) | 28p SOT-23-6; 5V→3.3V @ 2A with ample peripheral headroom |
| **L1** | DC-DC 5V | Bourns `SRP7028A-100M` Shielded Inductor (10 µH, 3.5 A Irms, 6 A Isat) | ⚠️ **Not yet in package** — add `L1_Bourns_SRP7028A_Inductor.pdf` | 7.3×6.6×2.8 mm SMD. 6 A Isat covers the `TPS54302` high-side current limit (6 A max). |
| **L1 (Superseded)** | DC-DC 5V | Bourns `SRP4020TA` series | [L1_Bourns_SRP4020TA_Inductor.pdf](./L1_Bourns_SRP4020TA_Inductor.pdf) | Kept for reference only: the 10 µH `SRP4020TA-100M` is rated 1.8 A Irms / 2.3 A Isat, too small for the 3 A rail |
| **L2** | DC-DC 3.3V | Bourns `SRN3015-2R2M` Shielded Inductor | [L2_Bourns_SRN3015_Inductor.pdf](./L2_Bourns_SRN3015_Inductor.pdf) | 3p 3.0×3.0×1.5 mm semi-shielded SMD inductor |
| **U6** | Display BL | TI `TPS61165DRVR` PWM Backlight Boost Driver | [U6_TI_TPS61165_Backlight_Driver.pdf](./U6_TI_TPS61165_Backlight_Driver.pdf) | 38p WSON-6 (2×2 mm); PWM dimming directly from CM3 GPIO |
| **U9** | Display ALS | Vishay `VEML7700-TR` I2C Ambient Light Sensor | [U9_Vishay_VEML7700_ALS.pdf](./U9_Vishay_VEML7700_ALS.pdf) | 15p Rev 1.8; I2C address `0x10`, SMD optical package |
| **T1-T2** | Audio Path | Triad `TY-250P` Full-Band Audio Isolation Transformer | [T1-T2_Triad_TY-250P_Audio_Transformer.pdf](./T1-T2_Triad_TY-250P_Audio_Transformer.pdf) | 1p **20 Hz–20 kHz (±1 dB)** hi-fi audio response *(see Engineering Note below)* |
| **J3-J4** | Audio Path | Same Sky `SJ2-35954A-SMT-TR` 3.5mm SMD Audio Jack | [J3-J4_SameSky_SJ2-3595X-SMT_Audio_Jack.pdf](./J3-J4_SameSky_SJ2-3595X-SMT_Audio_Jack.pdf) | 4p right-angle reflow-compatible SMD 3.5mm jack & land pattern |
| **J6-J7** | USB Host | GCT `USB1070` SMD USB Type-A Receptacle | [J6-J7_GCT_USB1070_SMD_USB-A.pdf](./J6-J7_GCT_USB1070_SMD_USB-A.pdf) | 2p SMD USB 3.0 Type-A horizontal drawing & footprint |
| **D3-D4** | USB ESD | ST `USBLC6-2SC6` USB 2.0 ESD Array | [D3-D4_ST_USBLC6-2SC6_USB_ESD.pdf](./D3-D4_ST_USBLC6-2SC6_USB_ESD.pdf) | 20p SOT-23-6 low-capacitance ESD clamp for `J8` OTG & `J6` USB2 |
| **D5** | USB3 ESD | TI `TPD4E05U06DQAR` USB 3.0 ESD Array | [D5_TI_TPD4E05U06_USB3_ESD.pdf](./D5_TI_TPD4E05U06_USB3_ESD.pdf) | 39p USON-10 flow-through 0.5 pF ESD clamp for `J7` USB3 SS pairs |
| **U15-U16** | USB Power | Silergy `SY6280AAC` 5V Current-Limited Switch (Primary) | ⚠️ **Not yet in package** — add `U15-U16_Silergy_SY6280AAC_USB_Power_Switch.pdf` | SOT-23-5; `R_iset` sets limit. **Confirm the current rating** (some copies of the datasheet say 1 A) before relying on the plan's ~1.45 A limit. |
| **U15-U16 (Alt)** | USB Power | TI `TPS2553` 5V Current-Limited Switch (Alt) | [U15-U16_alt_TI_TPS2553_USB_Power_Switch.pdf](./U15-U16_alt_TI_TPS2553_USB_Power_Switch.pdf) | 46p SOT-23-6 — **not footprint-compatible** with the SOT-23-5 `SY6280AAC`; pick one before layout |
| **U14** | Offline RTC | NXP `PCF8563T` I2C RTC (Primary) | ⚠️ **Not yet in package** — add `U14_NXP_PCF8563T_I2C_RTC.pdf` (source: [nxp.com PCF8563.pdf](https://www.nxp.com/docs/en/data-sheet/PCF8563.pdf)) | SOIC-8, I2C `0x51`, Linux `rtc-pcf8563`; supercap charged externally via `D2` `BAT54C` + `1 kΩ` |
| **U14 (Alt)** | Offline RTC | TI `BQ32000` I2C RTC (Alt) | [U14_alt_TI_BQ32000_I2C_RTC.pdf](./U14_alt_TI_BQ32000_I2C_RTC.pdf) | 34p SOIC-8, **not a drop-in swap**: I2C `0x68`, different registers (Linux `rtc-bq32k`), built-in supercap trickle charger |
| **SD1** | Recovery | GCT `MEM2055` Push-Push SMD microSD Slot | [SD1_GCT_MEM2055_SMD_microSD.pdf](./SD1_GCT_MEM2055_SMD_microSD.pdf) | 2p 1.90 mm profile SMD push-push microSD connector & PCB footprint |

---

## 2. Pending / Action Items Before Rev C Layout Freeze

1. **`PANEL1` & `J2` (10.1" 1280×800 800-nit OEM MIPI-DSI Panel + 40-pin FPC):**
   - Awaiting Phase 1 Shenzhen OEM RFQ selection (BOE / Tianma / HannStar cell via Startek, Kingtech, or Wisecoco).
   - Once the display SKU is chosen, drop the vendor's **panel datasheet** (verifying 4-lane DSI pinout, backlight LED string voltage/current for `U6`, and I2C touch IC) and the matching **40-pin 0.5mm FPC connector drawing** into this folder before routing `J2`.
2. **`T1-T2` Audio Isolation Transformer Bandwidth Note (Engineering Catch):**
   - Reviewing the datasheet for Bourns `SM-LP-5001` showed it is a **200 Hz–4 kHz voiceband telecom transformer** — unsuitable for full-range music playback (it rolls off bass <200 Hz and treble >4 kHz).
   - Included here is **Triad `TY-250P`** (**20 Hz–20 kHz ±1 dB**, true hi-fi audio), which is THT. Before Rev C layout freeze, either:
     - Confirm an **SMD 20 Hz–20 kHz** 1:1 audio transformer (e.g., Jensen/Lundahl/Shenzhen SMD hi-fi 600:600Ω core) during Phase 1 sourcing, **or**
     - Keep `T1-T2` as a single selective-soldered THT `TY-250P` pair, **or**
     - Move galvanic isolation to an external inline 3.5mm isolator cable for vehicles with ground-loop whine.
3. **`U1` Recommendation:**
   - Prefer **TI `TPS54302`** (28V max input, SOT-23-6) over `TPS563201` (17V max input) so the 5V buck survives a 20V USB-PD charger fault cleanly alongside the 24V/26V `SMAJ` TVS diode.
