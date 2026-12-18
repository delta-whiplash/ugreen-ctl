# UGREEN HiTune control protocol

Recovered from the UGREEN Android app (UGREEN_V1.0.2_202405091050_release_HW.apk, package `com.wl.earbuds`) and validated live on a HiTune Max5c. Every claim below is marked as proven (observed on hardware or read directly in the app code) or unknown.

## Transport

Classic Bluetooth Serial Port Profile (SPP). The headset advertises the standard Serial Port UUID `00001101-0000-1000-8000-00805f9b34fb` (confirmed with `bluetoothctl info`). The Android app also references a custom UUID `66666666-6666-6666-6666-666666666666`; on Linux the standard one is what works.

On BlueZ, register a `org.bluez.Profile1` agent on the system bus and call `ProfileManager1.RegisterProfile` at `/org/bluez` (the manager is not on the adapter object in BlueZ 5.88), role `client`, then `Device1.ConnectProfile`. The `NewConnection` callback delivers the socket file descriptor.

No pairing-level secret is involved beyond normal Bluetooth bonding.

## Framing

Host to device:

```
AA BB CC | cmd (1) | len (1) | payload (len) | crc16 (2, little endian)
```

Device to host:

```
DD EE FF | cmd (1) | len (1) | payload | crc16 (2, little endian)
```

Notification frames start with `85 86 87`, Jieli OTA frames with `FE`.

The CRC is CRC-16/CCITT (init `0xFFFF`, polynomial `0x1021`) computed over `cmd | len | payload`. Proven: the headset's own reply `dd ee ff 09 01 01 a1 7d d6` carries `0xd67d` over `09 01 01 a1`, which this algorithm reproduces exactly. Note that the app's decompiled `Crc16UtilKt.crc16` does not reproduce it, so the decompiled source alone would have been misleading.

The `len` byte of device replies is unreliable: the headset announces 1 and sends 2 payload bytes. A client must find the end of a reply by validating the trailing CRC, not by trusting `len`.

## Commands

| cmd | Direction | Payload | Meaning | Proven |
| --- | --- | --- | --- | --- |
| `0x01` | set / reply | none / 7 bytes | firmware version | yes |
| `0x04` | query / reply | none / state block | full state (battery, ANC, EQ, switches) | yes |
| `0x05` | set / reply | preset id / `01 id` | equalizer preset | yes |
| `0x07` | set | action, key | find my device | app code only |
| `0x09` | set / reply | `(level << 4) \| mode` / `01 value` | noise control | yes |
| `0x0A` | set | 8 bytes | gesture configuration | app code only |
| `0x0C` | set | voice prompt id | voice prompts | app code only |
| `0x11` | set | volume | tips volume | app code only |
| `0x12` | set | 0 or 1 | spatial audio | app code only |
| `0x13` | set | wear check id | wear detection | app code only |

The reply to a set carries a `01` status byte followed by an echo of the value applied, for example `anc on --level deep` sends payload `A1` and gets `09 01 01 A1`.

## Noise control values

Mode (low nibble): `0` off, `1` ANC on, `2` transparency.

Level (high nibble): `10` deep, `11` medium, `12` light, `13` auto. The "adaptive" mode exposed by the app is ANC on with level auto.

All four levels were sent to the HiTune Max5c and echoed exactly (`A1`, `B1`, `C1`, `D1`).

## Equalizer presets

`0` classic, `1` bass, `2` vocal, `3` minyao, `4` dianzi, `5` liuxing, `6` gudian, `7` yaogun. All eight were sent and echoed (`00` to `07`).

## State block (cmd 4)

Example reply payload:

```
16 50 FF FF A1 01 00 00 00 08 00 ...
```

| Offset | Meaning | Proven |
| --- | --- | --- |
| 0 | left battery, 7 bits level, bit 7 charging | offset yes, charging bit unknown |
| 1 | right battery, same encoding | yes |
| 2 | case battery, `FF` when absent | level yes, sentinel inferred |
| 3 | unknown, `FF` observed | no |
| 4 | noise control, `(level << 4) \| mode` | yes, correlates with the last command |
| 5 | equalizer preset | yes, correlates with the last command |

Offsets 4 and 5 were validated by setting known values and reading them back (`A2` for transparency deep, `01` for bass).

## Unknowns

- The meaning of payload byte 3 in the state block.
- Charging flags: never observed while charging.
- Whether other UGREEN models use the same UUID and command set.

A `ugreen-ctl listen` dump from another model is the fastest way to extend this document.
