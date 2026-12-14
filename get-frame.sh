#!/bin/bash
# Frame USB Link: one-line installer / updater / uninstaller for the STEAM FRAME.
# Run it in a terminal (Konsole) on the Frame's desktop:
#
#   curl -fsSL https://raw.githubusercontent.com/C0ldbloodthe0ry/frame-usb-link/main/get-frame.sh | bash
#
# Not installed yet: downloads the latest release, checks its checksum, and installs it.
# Already installed: asks whether to update (reinstall the latest), uninstall, or cancel.
# For scripts: FRAME_USB_LINK_CHOICE=install|update|uninstall|cancel skips the question.
set -euo pipefail
REPO=C0ldbloodthe0ry/frame-usb-link

bold() { printf '\n\e[1m%s\e[0m\n' "$*"; }
die()  { printf '\e[31m%s\e[0m\n' "$*" >&2; exit 1; }
tty_in() { if { : </dev/tty; } 2>/dev/null; then exec </dev/tty; fi; }   # piped from curl: read answers from the keyboard

[ "$(id -u)" -ne 0 ] || die "Run this as your normal user (no sudo). It asks for the password itself."
if [ ! -e /usr/share/deckard/usb-ncm-gadget.sh ]; then
  die "This is not a Steam Frame. On a Steam Deck, Steam Machine or Linux PC use:
  curl -fsSL https://raw.githubusercontent.com/$REPO/main/get-host.sh | bash"
fi

download() {   # sets $pkg to the extracted release folder
  local tag ver   # tmp stays global: the EXIT trap still needs it
  tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
  tag=$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -1)
  [ -n "$tag" ] || die "Could not find the latest release on GitHub. Check the Frame's internet connection."
  ver=${tag#v}
  echo "Downloading Frame USB Link $ver..."
  curl -fsSL -o "$tmp/frame-usb-link-$ver.tar.gz" "https://github.com/$REPO/releases/download/$tag/frame-usb-link-$ver.tar.gz"
  curl -fsSL -o "$tmp/SHA256SUMS" "https://github.com/$REPO/releases/download/$tag/SHA256SUMS"
  (cd "$tmp" && sha256sum -c --quiet SHA256SUMS) || die "The download failed its checksum; nothing was changed."
  tar -xzf "$tmp/frame-usb-link-$ver.tar.gz" -C "$tmp"
  pkg=$tmp/frame-usb-link-$ver
}

# All of it runs from main, so bash has read the whole script before it starts (curl | bash).
main() {
  local installed=no choice c
  { [ -e /etc/frame-usb-link/frame-usb-link-root ] || [ -e "$HOME/.local/bin/frame-usb-link" ]; } && installed=yes

  choice=${FRAME_USB_LINK_CHOICE:-}
  tty_in
  if [ -z "$choice" ]; then
    if [ $installed = yes ]; then
      bold "Frame USB Link is already installed on this Frame."
      echo "  1) Update (install the latest version, keeps your mode)"
      echo "  2) Uninstall"
      echo "  3) Cancel"
      read -r -p "Choice [1]: " c
      case "$c" in 2) choice=uninstall;; 3) choice=cancel;; *) choice=update;; esac
    else
      choice=install
    fi
  fi

  case "$choice" in
    cancel) echo "Nothing changed."; exit 0;;
    install|update) download; bash "$pkg/frame/install.sh";;
    uninstall)      download; bash "$pkg/frame/install.sh" --uninstall;;
    *) die "unknown FRAME_USB_LINK_CHOICE '$choice' (install, update, uninstall or cancel)";;
  esac
}
main "$@"
