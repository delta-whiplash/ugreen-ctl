#!/bin/sh
# Install ugreen-ctl for the current user.
set -eu

bindir="${HOME}/.local/bin"
mkdir -p "$bindir"
install -m755 ugreen-ctl "$bindir/ugreen-ctl"

conf="${HOME}/.config/ugreen-ctl.conf"
if [ ! -f "$conf" ]; then
    mkdir -p "$(dirname "$conf")"
    printf '# Headset MAC, for example:\n# address = AA:BB:CC:DD:EE:FF\naddress =\n' > "$conf"
    echo "Created $conf, fill in your headset address (bluetoothctl devices)."
fi

echo "Installed $bindir/ugreen-ctl"
