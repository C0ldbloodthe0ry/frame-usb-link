#!/bin/bash
# make-release.sh: build dist/frame-usb-link-<version>.tar.gz and its SHA256SUMS from this tree.
#   bash make-release.sh            build
#   bash make-release.sh -h | --help | help
set -eu
case "${1:-}" in -h|--help|-help|help) awk 'NR>1 && /^#/{sub(/^# ?/,"");print;next} NR>1{exit}' "$0"; exit 0;; esac
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
v=$(sed -n 's/^VERSION=//p' frame/frame-usb-link)
[ "$v" = "$(sed -n 's/^VERSION=//p' host/frame-usb-link-host)" ] || { echo "frame and host versions differ" >&2; exit 1; }
name=frame-usb-link-$v
rm -rf "dist/$name" && mkdir -p "dist/$name"
cp -r README.md LICENSE LICENSE-VALVE.md CHANGELOG.md frame host "dist/$name/"
(cd dist && tar --owner=0 --group=0 -czf "$name.tar.gz" "$name" && sha256sum "$name.tar.gz" > SHA256SUMS && rm -rf "$name")
echo "dist/$name.tar.gz"
