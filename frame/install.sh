#!/bin/bash
# Frame USB Link installer, run ON THE STEAM FRAME in its desktop terminal (Konsole).
#
#   bash install.sh              install or update (asks for your password once)
#   bash install.sh --uninstall  remove everything it installed (asks for your password once)
#   bash install.sh -h | --help | help
#
# What it installs
#   As root (the only system changes; both checked before they are put in place):
#     /etc/frame-usb-link/frame-usb-link-root   small helper that starts/stops the USB link
#     /etc/sudoers.d/zz-frame-usb-link           lets the wheel group run that one helper without a password
#     /etc/atomic-update.conf.d/frame-usb-link.conf   tells SteamOS to keep those two: every SteamOS update
#                                                clears /etc except what is on such a list
#   As you (your home folder):
#     ~/.local/bin/frame-usb-link, the "USB Link" app-menu entry and icon,
#     a user service that re-applies your saved mode at every boot.
# Nothing touches /usr, the boot path, or SteamOS's own files, and "Off" is held in memory (/run), so a
# reboot always clears it before the user service re-applies your choice.
set -u
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
U=$(id -un)
ROOT_DIR=/etc/frame-usb-link
SUDOERS=/etc/sudoers.d/zz-frame-usb-link     # zz-: sudo uses the LAST matching rule, so ours must sort after SteamOS's wheel rule
KEEP=/etc/atomic-update.conf.d/frame-usb-link.conf
BIN=$HOME/.local/bin/frame-usb-link
APPS=$HOME/.local/share/applications
ICONS=$HOME/.local/share/icons/hicolor
UNIT=$HOME/.config/systemd/user/frame-usb-link-apply.service

bold() { printf '\n\e[1m%s\e[0m\n' "$*"; }
die() { printf '\e[31m%s\e[0m\n' "$*" >&2; exit 1; }

case "${1:-}" in
  -h|--help|-help|help) awk 'NR>1 && /^#/{sub(/^# ?/,"");print;next} NR>1{exit}' "$0"; exit 0;;
  ""|--uninstall) ;;
  *) die "unknown option '$1' (bash install.sh -h)";;
esac

[ "$(id -u)" -ne 0 ] || die "Run this as your normal user (steamos), not with sudo. It asks for the password itself."
[ -e /usr/share/deckard/usb-ncm-gadget.sh ] || die "This is not a Steam Frame (no SteamOS Frame USB network service). On a computer use get-host.sh or host/frame-usb-link-host."

ask_password_once() {
  if sudo -n true 2>/dev/null; then return; fi
  if [ "$(passwd -S "$U" 2>/dev/null | awk '{print $2}')" != P ]; then
    bold "Your user '$U' has no password yet, and installing needs it once."
    echo "Set one now (you type it twice; nothing shows while you type):"
    passwd || die "No password set; nothing was changed."
  fi
  bold "Enter your password once to install the system part:"
  sudo -v || die "Wrong password or cancelled; nothing was changed."
}

if [ "${1:-}" = --uninstall ]; then
  ask_password_once
  [ -x "$ROOT_DIR/frame-usb-link-root" ] && sudo "$ROOT_DIR/frame-usb-link-root" allow
  systemctl --user disable --now frame-usb-link-apply.service 2>/dev/null
  sudo rm -f "$SUDOERS" "$KEEP"; sudo rm -rf "$ROOT_DIR"
  rm -f "$BIN" "$APPS/frame-usb-link.desktop" "$UNIT"
  find "$ICONS" -name 'frame-usb-link.*' -delete 2>/dev/null
  rm -rf "${XDG_CONFIG_HOME:-$HOME/.config}/frame-usb-link"
  systemctl --user daemon-reload
  bold "Frame USB Link removed. The USB link is back to SteamOS's normal behaviour."
  exit 0
fi

bold "Frame USB Link: install"
ask_password_once

# --- system part -----------------------------------------------------------------------------
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
bash -n "$here/frame-usb-link-root" || die "The helper script is damaged; nothing was changed."
echo "%wheel ALL=(root) NOPASSWD: $ROOT_DIR/frame-usb-link-root" > "$tmp/sudoers"
sudo visudo -cqf "$tmp/sudoers" || die "The sudo rule did not validate; nothing was changed."
sudo install -d -m 0755 -o root -g root "$ROOT_DIR"
sudo install -m 0755 -o root -g root "$here/frame-usb-link-root" "$ROOT_DIR/frame-usb-link-root"
sudo install -m 0440 -o root -g root "$tmp/sudoers" "$SUDOERS"
printf '%s\n' "## Frame USB Link: keep its helper and sudo rule when SteamOS updates" "$ROOT_DIR/**" "$SUDOERS" > "$tmp/keep"
sudo install -D -m 0644 -o root -g root "$tmp/keep" "$KEEP"
id -nG "$U" | grep -qw wheel || die "Your user is not in the wheel group, so the sudo rule cannot apply."
sudo -k
sudo -n -l "$ROOT_DIR/frame-usb-link-root" >/dev/null 2>&1 \
  || die "Installed, but sudo still asks for a password for the helper. Another sudo rule sorts after $SUDOERS."
echo "  system helper and sudo rule installed (and kept when SteamOS updates)"

# --- your part -------------------------------------------------------------------------------
install -D -m 0755 "$here/frame-usb-link" "$BIN"
mkdir -p "$APPS" && sed "s|@BIN@|$BIN|" "$here/frame-usb-link.desktop" > "$APPS/frame-usb-link.desktop" && chmod 0644 "$APPS/frame-usb-link.desktop"
install -D -m 0644 "$here/icon/frame-usb-link.svg" "$ICONS/scalable/apps/frame-usb-link.svg"
for png in "$here"/icon/png/*.png; do
  [ -e "$png" ] || continue
  s=$(basename "$png" .png); install -D -m 0644 "$png" "$ICONS/${s}x${s}/apps/frame-usb-link.png"
done
install -D -m 0644 "$here/frame-usb-link-apply.service" "$UNIT"
systemctl --user daemon-reload
systemctl --user enable frame-usb-link-apply.service >/dev/null 2>&1
echo "  app, menu entry and boot service installed"

# --- first mode --------------------------------------------------------------------------------
mode=${FRAME_USB_LINK_MODE:-}
if [ -z "$mode" ] && [ ! -e "${XDG_CONFIG_HOME:-$HOME/.config}/frame-usb-link/mode" ]; then
  bold "Pick the starting mode:"
  echo "  1) Off        - the USB-C port only charges until you switch it on (saves power)"
  echo "  2) Always on  - SteamOS's normal behaviour"
  read -r -p "Choice [1]: " c
  case "$c" in 2) mode=always;; *) mode=off;; esac
fi
[ -n "$mode" ] && "$BIN" "$mode" >/dev/null

if [ ! -e /etc/systemd/system/adbd.service.d/steamos-devkit-enabled ]; then
  bold "One more step: turn on Developer Mode (Settings > System). Without it the cable only charges."
fi
bold "Done. Open \"USB Link\" from the Frame's app menu to switch the link on or off."
"$BIN" status
