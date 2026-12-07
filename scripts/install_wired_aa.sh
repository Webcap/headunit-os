#!/usr/bin/env bash
# ==============================================================================
#  HeadUnit OS — Wired Android Auto (Display Handover) Installer
#
#  Installs the systemd plumbing that lets the Flutter kiosk UI hand the
#  screen to openauto's autoapp for a wired Android Auto session, and take
#  it back when the session ends.
#
#  Why a handover: the kiosk runs flutter-pi directly on DRM/KMS (no window
#  system), and autoapp needs the same display. Only one process can be DRM
#  master, so projection works Crankshaft-style: starting openauto.service
#  stops headunit.service (systemd Conflicts=), and when autoapp exits the
#  unit's ExecStopPost brings headunit.service back.
#
#  Prerequisite: scripts/install_openauto.sh has been run (autoapp exists).
#  Usage: bash scripts/install_wired_aa.sh
# ==============================================================================
set -euo pipefail

CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

info()    { echo -e "${CYAN}[INFO]${NC} $*"; }
success() { echo -e "${GREEN}[OK]${NC}   $*"; }
warn()    { echo -e "${YELLOW}[WARN]${NC} $*"; }
error()   { echo -e "${RED}[ERR]${NC}  $*"; exit 1; }

if [[ "$OSTYPE" != "linux-gnu"* ]]; then
  error "This script is for Linux only."
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

AUTOAPP_BIN="/usr/local/bin/autoapp"
if [[ ! -x "$AUTOAPP_BIN" ]]; then
  error "autoapp not found at $AUTOAPP_BIN — run scripts/install_openauto.sh first."
fi

CURRENT_USER="${SUDO_USER:-$USER}"
CURRENT_UID="$(id -u "$CURRENT_USER")"
CURRENT_HOME="$(getent passwd "$CURRENT_USER" | cut -d: -f6)"
CURRENT_HOME="${CURRENT_HOME:-$HOME}"

# Ensure user has USB / DRM / input / audio permissions needed by non-root autoapp
sudo usermod -aG plugdev,video,render,input,audio "$CURRENT_USER" 2>/dev/null || true

info "Step 1/5 — Installing openauto.service (display handover unit)..."
sudo tee /etc/systemd/system/openauto.service > /dev/null << EOF
[Unit]
Description=OpenAuto Android Auto Projection (wired & wireless display handover)
# Starting this unit stops the Flutter kiosk UI — only one process can own
# the DRM display. ExecStopPost brings the kiosk back when autoapp exits.
Conflicts=headunit.service
After=headunit.service

[Service]
Type=simple
# Must run as the kiosk user, not root: autoapp's audio output connects
# to PulseAudio over the user's own session socket at
# /run/user/<uid>/pulse/native. Running as root (systemd's default with no
# User= set) has no route to that socket — pa_context_connect() fails and
# audio breaks. Same DRM/KMS access as headunit.service.
User=$CURRENT_USER
Group=$CURRENT_USER
# autoapp resolves "openauto.ini" relative to CWD (Configuration.cpp). Without
# WorkingDirectory, systemd defaults to "/" and ignores \$HOME/openauto.ini
# (falling back to broken ALSA output and 480p resolution).
WorkingDirectory=$CURRENT_HOME
Environment=QT_QPA_PLATFORM=eglfs
Environment=XDG_RUNTIME_DIR=/run/user/$CURRENT_UID
Environment=PULSE_RUNTIME_PATH=/run/user/$CURRENT_UID/pulse
ExecStartPre=/bin/sh -c 'clear > /dev/tty1 2>/dev/null || true'
ExecStart=$AUTOAPP_BIN
Restart=no
# This unit runs as the non-root user above, so the systemctl call needs
# sudo to satisfy polkit — the sudoers rule below grants it passwordless.
# The flag file tells the Flutter UI to skip the splash screen and land
# on App Connect.
ExecStopPost=/bin/sh -c 'touch /tmp/heados-return-from-aa && chmod 777 /tmp/heados-return-from-aa && sudo /usr/bin/systemctl --no-block start headunit.service'

[Install]
# Intentionally not enabled at boot — started on demand by USB hotplug,
# the wireless handoff daemon, or manually via: sudo systemctl start openauto.service
EOF
success "openauto.service installed."

info "Step 2/5 — Installing standalone aa-wireless-handoff.service..."
# Must run as its own unit (NOT a child of headunit.service) so that starting
# openauto.service (which Conflicts=headunit.service) does NOT kill the RFCOMM
# handoff daemon mid-handshake before WIFI_CONNECT_STATUS finishes.
if [[ -f "$SCRIPT_DIR/aa_wireless_handoff.py" ]]; then
  sudo install -m 755 "$SCRIPT_DIR/aa_wireless_handoff.py" /usr/local/bin/aa_wireless_handoff.py
fi
sudo tee /etc/systemd/system/aa-wireless-handoff.service > /dev/null << EOF
[Unit]
Description=HeadUnit OS Wireless Android Auto Bluetooth RFCOMM Handoff Daemon
After=bluetooth.service NetworkManager.service
Wants=bluetooth.service

[Service]
Type=simple
User=$CURRENT_USER
Group=$CURRENT_USER
ExecStart=/usr/bin/python3 /usr/local/bin/aa_wireless_handoff.py --ssid HeadUnit-OS --psk headunit2024 --ip 192.168.50.1 --port 50001
Restart=always
RestartSec=3
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF
sudo systemctl daemon-reload
sudo systemctl enable --now aa-wireless-handoff.service || warn "Could not start aa-wireless-handoff.service yet (ensure python3-dbus and python3-gi are installed)."
success "aa-wireless-handoff.service installed and enabled."

info "Step 3/5 — Installing USB udev permissions for non-root AOAP access..."
if [[ -f "$SCRIPT_DIR/udev/99-headunit-usb-hotplug.rules" ]]; then
  sudo install -m 644 "$SCRIPT_DIR/udev/99-headunit-usb-hotplug.rules" /etc/udev/rules.d/99-headunit-usb-hotplug.rules
  if [[ -f "$SCRIPT_DIR/headunit-usb-notify.sh" ]]; then
    sudo install -m 755 "$SCRIPT_DIR/headunit-usb-notify.sh" /usr/local/bin/headunit-usb-notify.sh
  fi
  sudo udevadm control --reload-rules
  sudo udevadm trigger --subsystem-match=usb || true
  success "USB udev rules active."
else
  warn "99-headunit-usb-hotplug.rules not found alongside script — run scripts/install_usb_hotplug.sh."
fi

info "Step 4/5 — Granting the app and handoff daemon permission to trigger handover..."
sudo tee /etc/sudoers.d/headunit-projection > /dev/null << EOF
$CURRENT_USER ALL=(ALL) NOPASSWD: /usr/bin/systemctl start openauto.service, /usr/bin/systemctl --no-block start openauto.service, /usr/bin/systemctl restart openauto.service, /usr/bin/systemctl --no-block restart openauto.service, /usr/bin/systemctl stop openauto.service, /usr/bin/systemctl start headunit.service, /usr/bin/systemctl --no-block start headunit.service, /usr/bin/nmcli
EOF
sudo chmod 440 /etc/sudoers.d/headunit-projection
success "Sudoers rule installed for user '$CURRENT_USER'."

info "Step 5/5 — Sanity checks..."
systemctl cat openauto.service > /dev/null || error "Unit not readable after install."
sudo -n systemctl start headunit.service --dry-run 2> /dev/null \
  || warn "Passwordless systemctl check inconclusive (dry-run unsupported on this systemd) — continuing."
success "Android Auto handover services installed."

echo ""
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}  Test manually:   sudo systemctl start openauto.service      ${NC}"
echo -e "${GREEN}  (kiosk UI stops, autoapp takes the screen; plug phone in)   ${NC}"
echo -e "${GREEN}  End session:     sudo systemctl stop openauto.service       ${NC}"
echo -e "${GREEN}  (kiosk UI restarts automatically)                           ${NC}"
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
echo ""
