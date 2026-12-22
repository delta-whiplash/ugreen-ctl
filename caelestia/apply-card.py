#!/usr/bin/env python3
"""Install the UGREEN control card into Caelestia (idempotent).

Caelestia has no user-extension point for utility cards, so this patches
modules/utilities/Content.qml in place. Run again after a Caelestia update
(sudo): it re-copies the card and re-applies the patch only if missing.
"""
import os
import pathlib
import pwd
import shutil
import subprocess
import sys

# Under sudo HOME is /root; resolve the real user's home instead.
USER_HOME = pathlib.Path(pwd.getpwnam(os.environ.get("SUDO_USER") or pwd.getpwuid(os.getuid()).pw_name).pw_dir)

BASE = pathlib.Path("/etc/xdg/quickshell/caelestia/modules/utilities")
CONTENT = BASE / "Content.qml"
CARD = BASE / "cards/UgreenCard.qml"
# The AUR package owns the card under /usr/share; the per-user copy is the
# fallback for source checkouts and install.sh setups.
PACKAGED_CARD = pathlib.Path("/usr/share/ugreen-ctl/caelestia/UgreenCard.qml")
USER_CARD = USER_HOME / ".local/share/caelestia-ugreen-card/UgreenCard.qml"
SOURCE_CARD = PACKAGED_CARD if PACKAGED_CARD.exists() else USER_CARD

if not SOURCE_CARD.exists():
    sys.exit(f"card source missing: {SOURCE_CARD}")

shutil.copy(SOURCE_CARD, CARD)
text = CONTENT.read_text()

marker = "// ugreen-card"
if marker in text:
    print("already patched")
    sys.exit(0)

backup = CONTENT.with_suffix(".qml.ugreen-bak")
if not backup.exists():
    shutil.copy(CONTENT, backup)

replacements = [
    (
        "readonly property int enabledCards: (idleInhibit.active ? 1 : 0) + (record.active ? 1 : 0) + (toggles.active ? 1 : 0)",
        "readonly property int enabledCards: (idleInhibit.active ? 1 : 0) + (record.active ? 1 : 0) + (toggles.active ? 1 : 0) + (ugreen.active ? 1 : 0) // ugreen-card",
    ),
    (
        "((toggles.item as Toggles)?.implicitHeight ?? 0) + layout.spacing * Math.max(0, enabledCards - 1)",
        "((toggles.item as Toggles)?.implicitHeight ?? 0) + ((ugreen.item as UgreenCard)?.implicitHeight ?? 0) + layout.spacing * Math.max(0, enabledCards - 1)",
    ),
    (
        "    RecordingDeleteModal {",
        """    Loader {
        id: ugreen

        Layout.fillWidth: true
        active: true
        visible: item ? item.visible : false

        sourceComponent: UgreenCard {}
    }

    RecordingDeleteModal {""",
    ),
]

for old, new in replacements:
    if old not in text:
        sys.exit(f"ERROR: anchor not found, file unchanged: {old[:60]}")
    text = text.replace(old, new, 1)

CONTENT.write_text(text)
print("patched", CONTENT)
subprocess.run(["hyprctl", "reload"], check=False)
