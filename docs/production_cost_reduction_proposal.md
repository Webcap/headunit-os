# Portal (HeadUnit OS) — Clean-Sheet Rev C Hardware Redesign & Cost-Reduction Proposal

**Structured in accordance with IEC/IEEE 82079-1:2019 Document Control Conventions**

---

## Document Identification

| Item | Specification |
| :--- | :--- |
| **Document Title** | Portal (HeadUnit OS) — Clean-Sheet Rev C Hardware Redesign & Cost-Reduction Proposal |
| **Document Type** | Hardware Architecture & Sourcing Proposal (DFC / Clean-Sheet Redesign) |
| **Document Identifier** | HUOS-COST-001-REV-C |
| **Revision** | C — **APPROVED: Option A Locked** (Clean-Sheet Rev C Carrier Board on Radxa CM3 4GB/32GB + 800-nit OEM Panel) |
| **Issue Date** | 2026-12-09 |
| **Applies to Product** | Portal Custom Carrier Board (`PORTAL-CB-RB` → Clean-Sheet `PORTAL-CB-RC`) |
| **Target Audience** | Project Leadership, Hardware Engineering, Sourcing & Manufacturing Partners |
| **Language** | English (en-US) |
| **Baseline Reference** | `docs/pcb_carrier_board_bom.xlsx` (Rev B, Sep 2026), `docs/pcb_carrier_board_design.md`, `docs/headunit_os_handoff.docx` |

---

## 1. Executive Summary

The current **Portal** Rev B carrier board (`docs/pcb_carrier_board_bom.xlsx`) totals **$304.57/unit** at 100+ quantity — excluding enclosure, charger/cables, antennas, packaging, and regulatory certification. Furthermore, Rev B carries multiple legacy blockers that already mandate a board redesign before fabrication (generic placeholder footprints across the entire board, a Si4713→KT0803K footprint mismatch, a 9V vs. 12V sense-divider bug, a non-functional 470 µF holdup circuit, and a potential 2.4 GHz-only Wi-Fi 4 limitation on the SODIMM Radxa CM3S).

Because **the carrier board must be redesigned regardless**, we should stop patching around Rev A/B constraints and execute a **clean-sheet Rev C redesign**. Moving from the 200-pin SODIMM Radxa CM3S to the **Radxa CM3 (3× 100-pin board-to-board)** and swapping the distributor-priced Riverdi display for a **direct OEM 10.1" MIPI-DSI panel** does not just cut cost — it **deletes four major ICs from the board (`U7` audio codec, `U11` USB mux, `U12` USB hub, `U4`/`U5` shutdown stage)**, fixes the **5 GHz Wi-Fi requirement natively**, and cuts unit BOM by **61.4% to 71.5%**.

| Metric | Current Baseline (Rev B — CM3S) | Option A: Recommended Clean-Sheet (Rev C — CM3 4GB / 800-nit) | Option B: Aggressive Sub-$90 (Rev C-Lite — CM3 2GB / 500-nit) | Option C: Scale-Up Roadmap (Rev D — Chip-Down RK3566 @ 1k+) |
| :--- | ---: | ---: | ---: | ---: |
| **Est. Unit BOM** | **$304.57** | **$117.53** | **$86.68** | **$99.88** *(4GB/800-nit)* |
| **Unit Savings vs. Rev B** | — | **-$187.04 (-61.4%)** | **-$217.89 (-71.5%)** | **-$204.69 (-67.2%)** |
| **Savings @ 100 units** | — | **$18,704** | **$21,789** | *NRE-negative at 100 qty* |
| **Savings @ 500 units** | — | **$93,520** | **$108,945** | *Near break-even* |
| **Savings @ 1,000 units** | — | **$187,040** | **$217,890** | **$204,690** *(before NRE)* |
| **5 GHz Wi-Fi 5 + BT 5.0** | At risk (CM3S often 2.4 GHz only) | **Native (standard CM3)** | **Native (standard CM3)** | **Native (`AP6256`)** |
| **Audio Codec & USB Hub** | External `WM8960` + `U11` mux + `U12` hub | **Deleted** (on-SoM RK817 + 3 native USB ports) | **Deleted** (on-SoM RK817 + native USB) | **Integrated** (`RK809` + native SoC USB) |
| **Target Volume Sweet Spot** | — | **100 – 1,000 units** | **100 – 1,000 units** | **1,500+ units** |

> [!IMPORTANT]
> **Recommendation:** Approve **Option A (Clean-Sheet Rev C on Radxa CM3 4GB/32GB + 800-nit OEM DSI Panel — $117.53/unit)** for the 100–500 unit pilot and V1 production launch. It cuts **$187/unit (-61.4%)**, eliminates five unnecessary ICs, guarantees 5 GHz Wireless Android Auto + BT 5.0 concurrency, avoids $5k–$15k+ in FM intentional-radiator certification NRE, and keeps board NRE/schedule low (4-layer PCB, zero BGA/DDR4 layout risk). Defer **Option C (Chip-Down RK3566)** to Rev D once run rate exceeds ~1,500–2,000 units/year.

---

## 2. Why a Clean-Sheet Redesign Unlocks Savings a Patch Cannot

### 2.1 Current Rev B Baseline Pareto ($304.57/unit)

From `docs/pcb_carrier_board_bom.xlsx` (100+ qty estimates):

| Subsystem Block | Current Cost | % of BOM | Primary Issue in Rev B |
| :--- | ---: | ---: | :--- |
| **Display Interface** | $174.06 | **57.1%** | Riverdi `RVT101HVDNWCA0` ($172.34) — single-unit European industrial list price + redundant on-panel DSI-to-LVDS bridge |
| **Compute (SoM)** | $101.20 | **33.2%** | Radxa CM3S 8GB/32GB ($100.00) — over-provisioned RAM, single-USB-PHY bottleneck, 2.4 GHz Wi-Fi 4 risk |
| **PCB & Assembly** | $14.00 | 4.6% | Over-specced 6-layer PCB ($8) + mixed THT/SMT assembly ($6) |
| **DC-DC Power Conversion** | $3.58 | 1.2% | Leftover Rev A 36V automotive buck (`LMR33630-Q1`, $2.10) + undersized 300 mA `TPS62203` ($0.60) |
| **Audio Path** | $3.31 | 1.1% | External `WM8960` ($1.60) needed only because CM3S doesn't break out RK809 analog audio; `T1-T2` Qty undercounted (1 vs 2) |
| **FM Transmitter** | $3.01 | 1.0% | `KT0803K` ($2.50) broker-only stock, wrong footprint on PCB, adds $5k–$15k+ FCC intentional-radiator NRE |
| **Power Input & Protection** | $2.21 | 0.7% | Unused 12V `R6`, oversized 470 µF `C1` ($0.90) |
| **USB Host / Debug** | $2.17 | 0.7% | `U11` mux + `U12` hub + `Y2` crystal + 8 passives added solely to work around CM3S's single USB PHY |
| **VBUS-Loss Shutdown** | $1.03 | 0.3% | Non-functional holdup window (~1–2 ms at 9V) + 9V/12V comparator divider mismatch |
| **Total (Rev B)** | **$304.57** | **100.0%** | |

### 2.2 Architectural Cascade: Switching from Radxa CM3S (SODIMM) → Radxa CM3 (B2B)

Because the board is being redesigned anyway, migrating from the 200-pin SODIMM **Radxa CM3S** to the **Radxa CM3** (3× 100-pin Hirose DF40C board-to-board connectors, same RK3566 silicon) triggers a cascade of BOM deletions and technical upgrades:

```
┌───────────────────────────────────────────────────────────────────────────┐
│                 PORTAL CLEAN-SHEET REV C ARCHITECTURE                     │
│                                                                           │
│  USB-C PD (9V) ──▶ [J8 USB-C] ──▶ CH224K ──▶ 24V/3A Sync Buck ──▶ 5V Rail│
│        │                                           └──▶ 1A+ Buck ──▶ 3V3 │
│        │ (Dedicated USB 2.0 OTG — NO MUX!)                                │
│        ▼                                                                  │
│  ┌──────────────────────────────────────────────────────────────────┐     │
│  │  RADXA CM3 SoM (3× 100-pin DF40C B2B) — RK3566, 4GB/32GB        │     │
│  │  • Native Wi-Fi 5 (2.4/5 GHz) + BT 5.0 (Fixes Wireless AA!)     │     │
│  │  • Onboard RK817 PMIC + Audio Codec (Deletes U7 WM8960!)        │     │
│  │  • 3 Native USB Ports: OTG + USB2 Host + USB3 Host              │     │
│  │    (Deletes U11 Mux, U12 Hub, Y2 12MHz Crystal, 8 passives!)    │     │
│  └──────┬───────────────────┬───────────────────────┬───────────────┘     │
│         │                   │                       │                     │
│   4-Lane MIPI-DSI     RK817 Analog Audio      Native USB2 + USB3 Host     │
│   + I2C Touch + PWM   (HPL/HPR + MIC1/2)            │                     │
│         │                   │                       ▼                     │
│         ▼                   ├──▶ 2× SMD Iso Xfmr ──▶ [J3 3.5mm AUX]       │
│  [J2 40p FPC + U6 BL]       └──▶ Mic Bias ─────────▶ [J4 3.5mm Mic]       │
│  10.1" OEM IPS Panel                                 [J6/J7 SMD USB-A ×2] │
│  (800-nit or 500-nit)                                                     │
│                                                                           │
│  4-Layer Controlled-Impedance PCB • 100% Single-Pass SMT • OverlayFS RO   │
└───────────────────────────────────────────────────────────────────────────┘
```

---

## 3. Itemized Redesign & Cost-Reduction Initiatives

### CR-01: Direct OEM 10.1" 1280×800 Native MIPI-DSI Display (`PANEL1` + `J2` + `U6`)
- **Current:** Riverdi `RVT101HVDNWCA0` (**$172.34**) + `SFV34R` connector (**$0.85**).
- **Redesign:** Design `J2` directly around a standard 40-pin 0.5mm native 4-lane MIPI-DSI + I2C capacitive touch (GT911 / ILI2511) OEM display module from a Shenzhen tier-1 panel integrator (BOE / Tianma / HannStar cell via Startek, Kingtech, or Wisecoco). Re-add `U6` (`TPS61165DRVR`, $0.62) on the carrier board so PWM hardware dimming works with bare native-DSI panels.
  - **Option A (800-nit sunlight-readable):** **~$55.00** at 100+ MOQ → **saves $117.07/unit** (net of `U6` & `J2`).
  - **Option B (450–500 nit standard IPS):** **~$38.00** at 100+ MOQ → **saves $134.07/unit**.
- **Bonus:** Standardizing on a common 40-pin native DSI pinout allows future 7" and 10.1" Portal SKUs to share the same carrier board.

### CR-02: Migrate SoM to Radxa CM3 (3× 100-pin B2B) & Right-Size Memory
- **Current:** Radxa CM3S 8GB/32GB (**$100.00**) + 200-pin SODIMM socket (**$1.20**) = **$101.20**.
- **Redesign:** Switch to **Radxa CM3** (RK3566, same Linux/Flutter software stack) with 3× 100-pin Hirose DF40C B2B connectors (~$0.80 × 3 = **$2.40**):
  - **Option A (4GB RAM / 32GB eMMC, Wi-Fi 5 + BT 5.0):** **~$45.00** module + $2.40 connectors = **$47.40** → **saves $53.80/unit**.
  - **Option B (2GB RAM / 16GB eMMC, Wi-Fi 5 + BT 5.0):** **~$35.00** module + $2.40 connectors = **$37.40** → **saves $63.80/unit**.
- **Why 4GB Over 8GB RAM for Android Auto / CarPlay:** In Android Auto and CarPlay, the connected smartphone executes navigation, media, and voice apps and transmits a single H.264 video stream + audio to Portal. Portal's active Linux working set (OS + systemd + `hostapd` + BlueZ + PipeWire + Flutter DRM/KMS UI + hardware VPU H.264 decode buffers) is **~500–850 MB**, leaving >3 GB free on a 4GB module. Because RK3566 uses the same LPDDR4 memory bus bandwidth on both 4GB and 8GB modules, 8GB provides **0% FPS or latency gain** while adding ~$20–$30/unit. Smooth AA performance instead depends on **hardware `rkmpp` H.264 VPU decoding**, **5 GHz Wi-Fi 5 + external U.FL antenna**, and **thermal management** (~$0.80 aluminum heatsink/thermal pad in enclosure COGS to prevent summer cabin throttling). All Radxa CM3 memory tiers share the same B2B footprint, allowing an optional 8GB sample to be benchmarked alongside 4GB during EVT with zero PCB changes.
- **Why this is better than keeping CM3S:** Guarantees native **dual-band 2.4/5 GHz Wi-Fi 5** (required for Wireless Android Auto + BT A2DP concurrency), unlocks onboard RK817 analog audio (CR-03), and unlocks 3 independent USB ports (CR-04). *Verify exact pin assignments against `radxa_cm3_v1.3_pinout.xlsx` (or latest hardware revision) during schematic capture.*

### CR-03: Delete External Audio Codec (`U7`) — Use On-SoM RK817 Analog Audio
- **Current:** `WM8960` ($1.60) + 7 decoupling/coupling caps ($0.14) + `T1-T2` ($1.10, Qty undercounted) + `J3`/`J4` ($0.45) + `R12` ($0.02) = **$3.31** (actually **$4.41** once `T1-T2` Qty 2 is fixed).
- **Redesign:** Route `HPL_OUT`/`HPR_OUT` (stereo line-out) and `MIC1_IN`/`MIC2_IN` (microphone input) directly from the Radxa CM3's integrated **RK817 PMIC audio codec** (Connector 3) to `J3`/`J4`.
  - **Option A:** Delete `U7`, keep **2× SMD 1:1 isolation transformers** ($1.60 total, fixing the stereo Qty bug and removing THT soldering) → **$2.15** (**saves $1.16/unit** vs. Rev B BOM, **$2.26/unit** vs. true Rev B cost).
  - **Option B:** Delete `U7` and move ground-loop isolation to an optional external inline cable → **$0.55** (**saves $2.76/unit**).

### CR-04: Delete USB Mux (`U11`), 4-Port Hub (`U12`) & 12 MHz Crystal (`Y2`)
- **Current:** `U11` `TS3USB30` ($0.35) + `U12` `CH334R` ($0.45) + `Y2` ($0.15) + `C17-C22` ($0.15) + `R16` ($0.02) + 2× THT USB-A ($0.60) + `J9` ($0.10) + `SD1` ($0.35) = **$2.17**.
- **Redesign:** Radxa CM3 natively exposes **USB 2.0 OTG** (wire directly to `J8` USB-C for flashing/debug), **USB 2.0 Host** (wire directly to `J6` SMD USB-A), and **USB 3.0 Host** (wire directly to `J7` SMD USB-A). Replace `J9` with bare pogo-pin test pads ($0).
  - **Option A:** Keeps **both** USB-A host ports + `SD1` microSD slot with **zero USB hub/mux ICs** → **$0.95** (**saves $1.22/unit**).
  - **Option B:** Single SMD USB-A port + `SD1` DNP → **$0.30** (**saves $1.87/unit**).

### CR-05: 4-Layer Controlled-Impedance PCB & 100% Single-Pass SMT Assembly
- **Current:** 6-layer PCB ($8.00) + mixed SMT/THT assembly ($6.00) = **$14.00**.
- **Redesign:**
  - **4-Layer PCB (~$3.25–$3.50):** DDR4 stays inside the CM3 module; carrier board only routes 4-lane MIPI-DSI (100 Ω) and USB (90 Ω), which fits cleanly on a standard 4-layer controlled-impedance stackup (e.g., `JLC04161H-3313`).
  - **100% Single-Pass SMT (~$3.25–$3.75):** Replace all remaining through-hole parts (`J6`/`J7` USB-A, `J9` UART header, `T1-T2` audio transformers) with SMD parts/test pads so the board completes assembly in a single reflow pass with zero hand or wave soldering.
- **Net Savings:** **$6.75–$7.50/unit**.

### CR-06: Clean-Sheet USB-C PD 9V Power Tree & Remove Ineffective Holdup Circuitry
- **Current:** `U1` automotive 36V `LMR33630-Q1` ($2.10) + `U2` 300 mA `TPS62203` ($0.60) + `L1-L2` ($0.80) + `U4`/`U5` shutdown logic ($1.03) + oversized 470 µF `C1` ($0.90) + unused `R6` ($0.02) = **$5.45** (within $6.82 total power/shutdown blocks).
- **Redesign:**
  - Replace `U1` with a commercial 24V/3A synchronous buck (e.g., `MP2338` / `TPS563201`, ~$0.35) and `U2` with a 1A–2A SOT-23-5 buck (`SY8089` / `TPS562201`, ~$0.12) + locked shielded inductors ($0.50).
  - **Remove `U4`, `U5`, `R1-R3`, `R10-R11`, `C7`, and `R6`:** At 9V input, a 470 µF cap discharging to 5.5V holds only $11.9\text{ mJ}$ — **~1.2–2.4 ms of holdup** under a 5–10W load (cannot survive the 100 ms debounce or Linux `shutdown -h now`). Downsize `C1` to standard 47–100 µF input filtering and standardize on **OverlayFS read-only rootfs** + atomic `settings.json` writes. *(If graceful shutdown on cable pull is deemed mandatory, replace this stage with a dedicated supercapacitor backup bank + charger IC at +$4–$8/unit instead of a half-measure.)*
- **Net Savings:** **$4.03/unit** across Power Input, DC-DC, and Shutdown blocks.

### CR-07: Drop FM Transmitter (`KT0803K`) for V1 Production
- **Current:** `U8` `KT0803K` ($2.50) + `Y1` ($0.15) + `J5` ($0.30) + `R13-R15` ($0.06) = **$3.01/unit**.
- **Redesign Rationale:**
  1. `KT0803K` is **broker-only** (not stocked in LCSC core catalog) — major supply-chain liability.
  2. Including an intentional RF transmitter triggers **FCC Part 15.239 / CE RED** lab certification (**$5,000–$15,000+ NRE** plus field-strength/harmonic risk).
  3. Portal already delivers clean audio over **Bluetooth A2DP** (primary) and **3.5mm isolated AUX** (fallback).
- **Recommendation:** Omit FM Transmitter from Rev C V1. *(If a specific OEM customer requires FM, allocate a DNP footprint or external USB-C/AUX FM accessory rather than imposing RF certification NRE on every unit.)*
- **Net Savings:** **$3.01/unit + $5,000–$15,000+ certification NRE**.

---

## 4. Pro Forma BOM Comparison (Line-by-Line by Block)

| Block | Baseline (Rev B — CM3S) | Option A: Recommended (Rev C — CM3 4GB/800n) | Option B: Aggressive (Rev C-Lite — CM3 2GB/500n) | Option C: Scale-Up (Rev D — Chip-Down @ 1k+) |
| :--- | ---: | ---: | ---: | ---: |
| **Power Input & Protection** | $2.21 | $1.74 | $1.74 | $1.74 |
| **DC-DC Power Conversion** | $3.58 | $1.05 | $1.05 | $1.05 |
| **VBUS-Loss & Safe Shutdown** | $1.03 | $0.00 | $0.00 | $0.00 |
| **Compute (SoM / SoC + Connectors)** | $101.20 | $47.40 | $37.40 | $27.00 |
| **Display Interface** | $174.06 | $56.99 | $39.14 | $56.99 |
| **Audio Path** | $3.31 | $2.15 | $0.55 | $2.15 |
| **FM Transmitter** | $3.01 | $0.00 | $0.00 | $0.00 |
| **USB Host / Debug** | $2.17 | $0.95 | $0.30 | $0.95 |
| **PCB & Assembly** | $14.00 | $7.25 | $6.50 | $10.00 |
| **ESTIMATED TOTAL BOM** | **$304.57** | **$117.53** | **$86.68** | **$99.88** |
| **Savings vs. Rev B** | — | **-$187.04 (-61.4%)** | **-$217.89 (-71.5%)** | **-$204.69 (-67.2%)** |

### SoM (Option A) vs. Chip-Down RK3566 (Option C) Break-Even Analysis

Because we are redesigning the board anyway, it is worth evaluating whether to go straight to **Chip-Down RK3566 (Option C)** now or stay on a **Radxa CM3 SoM (Option A)** for Rev C:

| Factor | Option A: Radxa CM3 SoM (Rev C) | Option C: Chip-Down RK3566 (Rev D) |
| :--- | :--- | :--- |
| **Unit BOM (4GB/32GB, 800-nit)** | **$117.53** | **$99.88** *(saves $17.65/unit over Option A)* |
| **PCB Stackup & Layout Complexity** | **4-layer** standard controlled impedance (fast, low risk) | **6- to 8-layer HDI** (0.4mm/0.65mm mixed-pitch BGA + 32-bit LPDDR4 length-matching) |
| **Incremental Engineering & Bring-Up NRE** | Baseline (~$3k–$6k layout/EVT) | **+$15k–$25k** (HDI layout, Rockchip AVL DDR4 tuning, BGA X-ray assembly, u-boot/DTB bring-up) |
| **RF / EMC Certification Path** | Leverages pre-certified CM3 wireless module (unintentional radiator Class B) | Full modular/host RF certification for `AP6256` + antenna tuning (**+$5k–$10k NRE**) |
| **Time to EVT Hardware** | **4–6 weeks** | **12–16 weeks** |
| **Financial Break-Even Volume** | Optimal for **100 – 1,200 units** | Pays back ~$20k–$35k extra NRE at **~1,200 – 2,000 units** |

**Strategic Takeaway:** Build **Rev C on Radxa CM3 (Option A or B)** to ship pilot and early production in 6–8 weeks at **$87–$118 BOM**. Once demand validates >1,500 units/year, execute **Rev D Chip-Down** to capture the final ~$18/unit margin.

---

## 5. Out-of-BOM Landed COGS & Compliance Checklist

The BOM tables above cover **PCBA + Compute + Display only**. Plan the following additional per-unit COGS and NRE in unit economics before setting retail pricing:

| Item | Est. Unit Cost (100–500 qty) | Notes |
| :--- | ---: | :--- |
| **Portable Enclosure + Mount Bracket** | $8.00 – $20.00 | CNC/MJF/urethane cast at 100 qty; injection-molded ~$3–$6/unit after $8k–$20k tooling NRE |
| **USB-C PD 30W Car Charger + Cable** | $4.00 – $7.00 | Must support fixed 9V/3A PDO (verify real charger compatibility with `CH224K`) |
| **Dual-Band U.FL Wi-Fi/BT Antenna** | $1.00 – $2.00 | Required for in-dash / cabin 5 GHz Wireless AA + BT 5.0 stability |
| **Display FFC Cable** | $1.50 – $3.00 | Matched to chosen OEM panel pitch/length |
| **Retail Packaging, Labels & Freight** | $3.00 – $6.00 | Includes serial/model barcode label (`PORTAL-CB-RC`) |
| **Estimated Landed Product Cost (Option A)** | **~$135 – $155** | *(vs. ~$325–$345+ landed under Rev B)* |

---

## 6. Clean-Sheet Rev C Execution Roadmap

| Phase | Timeline | Deliverables |
| :--- | :--- | :--- |
| **Phase 1: Component Lock & Sample RFQs** | Weeks 1–2 | Request 100/500-qty quotes + 2 evaluation samples from 3 Shenzhen OEMs for 10.1" 1280×800 native MIPI-DSI panels (500-nit & 800-nit). Confirm Radxa CM3 (2GB/16GB & 4GB/32GB Wi-Fi 5) distributor pricing and `radxa_cm3_v1.3_pinout.xlsx`. |
| **Phase 2: Clean-Sheet Rev C Schematic & Layout** | Weeks 3–5 | Capture fresh KiCad schematic (`PORTAL-CB-RC`) with 100% vendor-verified SMD footprints (eliminating all Rev B placeholder blockers): 3× DF40C B2B, native 40-pin DSI + `U6`, RK817 audio + SMD `T1-T2`, direct USB OTG/Host ports, 24V/3A buck, 4-layer controlled-impedance stackup. |
| **Phase 3: EVT Build & Bench Bring-Up (5–10 units)** | Weeks 6–8 | Fab/assemble 4-layer all-SMT boards at JLCPCB/PCBWay. Validate MIPI-DSI display & touch, 5 GHz Wireless Android Auto + BT A2DP concurrency, RK817 AUX + mic quality, OverlayFS power-pull torture test (100+ hard unplugs), and USB-C PD 9V charger compatibility. |
| **Phase 4: DVT, Enclosure, EMC & 100-Unit Pilot** | Weeks 9–12 | Freeze enclosure & thermal design, complete FCC Part 15B / CE EMC pre-compliance & certification, update `scripts/install_huos.sh` (`HUOS_MODEL_NUMBER=PORTAL-CB-RC`), and release 100-unit pilot PO. |

---

## 7. Approved Rev C Configuration (Option A Locked — 2026-12-09)

Option A has been selected as the locked production baseline. Companion BOM artifacts have been synced to `docs/pcb_carrier_board_bom_revC.xlsx` and `docs/hardware_shopping_list.md` (`HUOS-HW-001-REV-C`).

| ID | Decision | Locked Selection | Status |
| :--- | :--- | :--- | :---: |
| **D-01** | Rev C Architecture | **Option A: Clean-Sheet Radxa CM3 4GB/32GB + 800-nit OEM ($117.53/unit)** | ☑ LOCKED |
| **D-02** | Display Brightness | **800-nit sunlight-readable OEM 10.1" 1280×800 native MIPI-DSI (~$55)** | ☑ LOCKED |
| **D-03** | Power-Loss Protection | **OverlayFS Read-Only Rootfs + Atomic Config Writes ($0 BOM)** | ☑ LOCKED |
| **D-04** | FM Transmitter | **Dropped for V1 ($0 BOM + saves $5k–$15k+ FCC Part 15.239 NRE)** | ☑ LOCKED |
| **D-05** | Ground-Loop Isolation | **Onboard 2× SMD 1:1 Audio Isolation Transformers ($1.60)** | ☑ LOCKED |
| **D-06** | Model Number Tag | **`PORTAL-CB-RC`** | ☑ LOCKED |

---

## Document Revision History

| Revision | Date | Description of Change | Author |
| :--- | :--- | :--- | :--- |
| A | 2026-12-09 | Initial Rev B → Rev C cost-reduction proposal (retaining SODIMM CM3S). | HeadUnit OS Engineering |
| B | 2026-12-09 | Expanded to Clean-Sheet Rev C Redesign (Radxa CM3 3× B2B architecture eliminating `U7`/`U11`/`U12`/`Y2`, fixing 5 GHz Wi-Fi natively, plus Chip-Down RK3566 break-even analysis). | HeadUnit OS Engineering |
| C | 2026-12-09 | Locked Option A ($117.53/unit) as approved Rev C baseline; added 4GB vs. 8GB AA performance rationale; synced companion Rev C BOM files. | HeadUnit OS Engineering |
