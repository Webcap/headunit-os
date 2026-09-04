# HeadUnit OS — Device Identity (Serial Number / Model Number / MAC) Implementation Plan

**Information for Use (Instructions for Use) — Structured in accordance with IEC/IEEE 82079-1:2019 Standard**

---

## Document Identification

| Item | Specification |
| :--- | :--- |
| **Document Title** | HeadUnit OS — Device Identity Implementation Plan (Serial / Model Number for Portal) |
| **Document Type** | Software Design Plan |
| **Document Identifier** | HUOS-DEVID-001-REV-B |
| **Revision** | B — corrects Rev A, which mistakenly assumed "Portal" was a fleet-management backend. Portal is the product name of this headunit device. |
| **Issue Date** | 2026-09-04 |
| **Applies to Product** | Portal (HeadUnit OS headunit device) — Settings & Device Identity Subsystem |
| **Target Audience** | Software Developers |
| **Language** | English (en-US) |
| **Related Documents** | `docs/brand_identity_guide.md`, `SOFTWARE_TODO.md` |

---

## 1. Purpose & Scope

**Portal** is the product name of the headunit device this repo builds (Carrier Board Rev B
production track + Raspberry Pi dev track), running **HeadUnit OS (HUOS)**. HUOS is intended as
a shared software platform across a small product line — Portal today, with a Bluetooth speaker
running HUOS planned as the next product (name TBD).

Today the app has no concept of a unique, stable device identity, and no formal product/model
code — `SystemInfoService` only reports a descriptive hardware string (e.g.
`/proc/device-tree/model`).

This plan covers:

1. Generating/deriving and persisting a **Serial Number** unique to each physical unit.
2. Defining and surfacing a formal **Model Number** that identifies both the product (Portal)
   and its hardware variant/revision — designed so the next HUOS product (the speaker) gets its
   own code under the same scheme without a redesign.
3. Reading the device's **MAC Address**.
4. Displaying all three in the app's existing "System & Hardware Diagnostics" panel
   (`lib/screens/settings_screen.dart`).

There is no external "portal" server/backend in this project — that terminology in an earlier
draft of this doc was a misunderstanding and has been corrected. This is on-device identity
only: what a unit can report about itself (useful for support, warranty/RMA lookups, and
on-screen diagnostics), not a network reporting feature.

---

## 2. Design

### 2.1 Model Number

Format: `<PRODUCT>-<HW-VARIANT>`, where `PRODUCT` is a short product-line code and `HW-VARIANT`
identifies the hardware build/revision:

| Build target | Proposed Model Number |
| :--- | :--- |
| Portal, Carrier Board Rev B (USB-C PD, production) | `PORTAL-CB-RB` |
| Portal, Raspberry Pi (dev/bring-up track) | `PORTAL-RPI-DEV` |
| Portal, Windows/macOS/Linux desktop (simulator) | `PORTAL-SIM` |
| *(reserved)* Bluetooth speaker, once named | `<SPEAKER-CODE>-...` — same scheme, new product code |

Introduce a single build-time define, `PRODUCT_NAME` (default `"Portal"`), so the same HUOS
codebase can later be compiled for the speaker product just by overriding this one value —
that's the actual reuse hook the multi-product roadmap needs, rather than hardcoding "Portal"
throughout the app.

Resolution order (first match wins):
1. **Build-time override** — `--dart-define=HUOS_MODEL_NUMBER=PORTAL-CB-RB`, set from the
   production flashing step in `scripts/install_huos.sh`, so each manufactured image is tagged
   correctly at build/provisioning time.
2. **Runtime auto-detect fallback** (dev convenience) — reuse the existing
   `/proc/device-tree/model` read in `SystemInfoService` to guess RPi vs. non-RPi Linux,
   defaulting to `PORTAL-SIM` on Windows/macOS.

### 2.2 Serial Number

Must be unique per physical unit and stable for the unit's lifetime. Layered resolution, most
authoritative first:

1. **Factory-provisioned serial file** — `/etc/headunit/serial` (plain text, one line). Written
   once during manufacturing/flashing by `scripts/install_huos.sh` (see §2.4). This is the
   authoritative identity for a unit — tying it to a physical asset tag/QR code recorded at
   build time, useful for support and warranty/RMA lookups.
2. **SoC hardware serial fallback** — if the factory file doesn't exist yet, read a
   hardware-backed ID: `/proc/cpuinfo` `Serial` line (RPi), or
   `/sys/firmware/devicetree/base/serial-number` (common on Rockchip/RK3566 boards — needs
   confirming against the real Radxa CM3S once hardware is in hand, same caveat already flagged
   in `SOFTWARE_TODO.md` for `GPIO_PWR_SENSE`).
3. **Generated + persisted fallback** — for dev/simulator builds with neither of the above,
   generate a UUID once and persist it to `~/.config/headunit-os/device_identity.json` (a
   **separate file** from `settings.json`, so a user-facing "reset settings" action doesn't
   silently mint a new serial).

### 2.3 MAC Address

Read from the network interface, not from `dart:io`'s `NetworkInterface` (which doesn't expose
hardware address on Linux). On Linux, enumerate `/sys/class/net/*/address`, skip
`lo`/virtual interfaces, and prefer `wlan0` (the primary radio Portal units connect over) with a
fallback to the first non-loopback interface found. Display `Not Available` rather than
throwing if no interface is up (e.g. Wi-Fi disabled, or running the desktop simulator).

### 2.4 Provisioning hook (production units)

Add a step to `scripts/install_huos.sh` (or a new `scripts/provision_identity.sh` invoked by
it) that, during manufacturing flash:
- Prompts the operator for (or reads from a manufacturing CSV / scanned QR/barcode) the unit's
  serial number.
- Writes `/etc/headunit/serial` and `/etc/headunit/model` (or a combined
  `/etc/headunit/identity.json`) as root-owned, read-only files.
- Gives every shipped Portal unit a stable, factory-recorded identity for support/warranty
  purposes, independent of any future network features.

### 2.5 New service: `DeviceIdentityService`

New file `lib/services/device_identity_service.dart`, mirroring the existing
`SystemInfoService` pattern:

```dart
class DeviceIdentityData {
  final String serialNumber;
  final String modelNumber;
  final String macAddress;
  // ...
}

class DeviceIdentityService {
  static Future<DeviceIdentityData> getDeviceIdentity() async { ... }
  Map<String, dynamic> toJson() => {
    'serial_number': serialNumber,
    'model_number': modelNumber,
    'mac_address': macAddress,
  };
}
```

`toJson()` is included so the identity has one well-defined shape wherever it's needed next
(diagnostics export, support tooling, etc.) rather than ad hoc field access everywhere.

### 2.6 UI changes

In `lib/screens/settings_screen.dart`, `_showSystemInfoDialog()` (~line 174): add three rows to
the existing `_buildSystemSpecRow` list, alongside the current OS Version / Hardware Model /
Kernel / CPU / RAM / Network rows:

- `Serial Number`
- `Model Number`
- `MAC Address`

Keep the existing `Hardware Model` row as-is (it's a human-readable description like
"Raspberry Pi 4 Model B Rev 1.4"); `Model Number` is the new formal product code — the two serve
different purposes and both are useful in the diagnostics panel.

### 2.7 Testing

Add `test/device_identity_service_test.dart` following the existing
`test/system_info_service_test.dart` pattern — assert all three fields are non-empty strings and
that repeated calls return the same serial (persistence check).

---

## 3. Phased Rollout

- **Phase 1 (this TODO pass):** `DeviceIdentityService` with the generated/persisted UUID
  fallback + hardware-serial read + MAC read; wire into the Settings diagnostics dialog. Ships
  immediately on existing dev hardware, no manufacturing process changes required.
- **Phase 2:** Provisioning hook in `install_huos.sh` / `provision_identity.sh` for
  factory-set serial + model, once the production flashing workflow is finalized.

No Phase 3 network-reporting step is planned here — there's no external system to report to.
If a remote registration/telemetry need comes up later (e.g. for the speaker product, or for
Portal), it's a separate, future decision with its own design.

---

## 4. Open Questions

1. ~~Is `PORTAL-CB-RB` / `PORTAL-RPI-DEV` / `PORTAL-SIM` the Model Number naming convention
   you want?~~ **Confirmed 2026-09-04** — use this naming scheme.
2. Confirm the RK3566/Radxa CM3S device-tree serial-number path once real production hardware
   is available (same caveat as the open `GPIO_PWR_SENSE` item already in `SOFTWARE_TODO.md`).
3. What's the source of truth for serial numbers at manufacturing time — a QR/barcode on the
   enclosure, a spreadsheet, or something else? Determines the provisioning script's input
   method in Phase 2.
4. Any naming/numbering conventions worth reserving now for the upcoming Bluetooth speaker
   product, so the Model Number scheme doesn't need to change again once it's named?
