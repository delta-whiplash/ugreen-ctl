# ugreen-ctl

Control UGREEN Bluetooth headphones from Linux: noise control (ANC, transparency, adaptive), equalizer presets and battery level, over the headset's own Serial Port Profile (SPP) channel.

No companion app, no Android, no scanning. The socket only exists while the headset is connected, so it costs nothing when the headset is off.

## Why

UGREEN ships an Android app for these features. The protocol it speaks is a simple SPP frame with a CRC16, recovered by inspecting the APK (the full specification is in [docs/PROTOCOL.md](docs/PROTOCOL.md), including what is proven and what is still unknown). This project reimplements the client natively on Linux with BlueZ.

## Status

Tested on the UGREEN HiTune Max5c, on CachyOS with Hyprland:

| Feature | Command | Tested |
| --- | --- | --- |
| Noise control off / on / transparency | `anc off`, `anc on`, `anc trans` | yes |
| ANC levels deep / medium / light / auto | `anc on --level <level>` | yes, all four |
| Equalizer presets (8) | `eq <preset>` | yes, all eight |
| Battery left / right / case, current ANC and EQ | `status` | yes |
| Firmware version | `version` | yes |
| Raw frame send and notification dump | `--raw`, `listen` | yes |

Other UGREEN models likely share the protocol. Please open an issue with your model and a `listen` dump if something differs.

## Requirements

- Linux with BlueZ 5.7x or newer
- Python 3 with `python-dbus` and `PyGObject`
- The headset paired and connected (`bluetoothctl`)

## Install

Arch based systems, from this repo:

```sh
makepkg -si
```

Any distribution:

```sh
./install.sh
```

## Usage

```sh
ugreen-ctl status                     # JSON: battery, ANC mode and level, EQ
ugreen-ctl anc on --level deep        # or medium, light, auto
ugreen-ctl anc trans
ugreen-ctl anc off
ugreen-ctl eq vocal                   # classic bass vocal minyao dianzi liuxing gudian yaogun
ugreen-ctl --addr AA:BB:CC:DD:EE:FF status
```

The headset address can be stored once in `~/.config/ugreen-ctl.conf`:

```
address = AA:BB:CC:DD:EE:FF
```

## Desktop integration

`caelestia/` contains an optional card for the Caelestia shell (Media tab of the dashboard) with an AirPods-style listening mode selector. Caelestia has no user extension point for cards, so `apply-card.py` patches the installed QML in place, keeps backups and is idempotent:

```sh
sudo install -Dm644 caelestia/UgreenCard.qml /etc/xdg/quickshell/caelestia/modules/utilities/cards/UgreenCard.qml
sudo ./caelestia/apply-card.py
```

Run it again after every Caelestia update.

## Power model

Nothing runs in the background. Every command opens the SPP channel, exchanges one frame and exits. The card queries the headset once when it loads and once after each command, and shows the last known state from a small cache file in between. Bluetooth itself stays powered: an idle powered adapter with no scanning measured within noise of the adapter being off on this laptop (about 0.3 W or less), so there is no reason to toggle it.

## License

GPL-3.0. See [LICENSE](LICENSE).
