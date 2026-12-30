# EdgeTX Setup Guide — Jumper T15 (`EdgeTX 2.11.2`)

## Hardware & Firmware
- **Transmitter:** Jumper T15 (`board: t15`)
- **Firmware:** EdgeTX `2.11.2`
- **Internal RF Module:** ExpressLRS (`TYPE_CROSSFIRE` / CRSF)
- **Active Model File:** `MODELS/model1.yml` (sanitized reference in [radio/model1.yml.20261229-212249](../radio/model1.yml.20261229-212249))
- **Radio Config:** `RADIO/radio.yml` (sanitized reference in [radio/radio.yml.20261229-212249](../radio/radio.yml.20261229-212249))

## Channel & Mix Architecture

| Dest Ch (0-indexed in YAML) | Human Channel | Source | Notes |
|---|---|---|---|
| `0–3` | CH1–CH4 | AETR sticks | Primary flight axes |
| `4` | CH5 | `SE` | Arm |
| `5` | CH6 | `SA` | Angle mode |
| `6` | CH7 | `SC` | VTX power (`25 / 200 / 0 mW`) |
| `7` | CH8 | `SW4` | Turtle mode (`TRT`) |
| `8` | CH9 | `SB` | Pit mode + beeper |
| `9` | CH10 | `SW1/SW2/SW5/SW6` | 4-position rate profile (`R1..R4`, `-100/-60/-20/+20 %`) |
| `10` | CH11 | `SW3` | Launch control (`LCH`) |
| `11` | CH12 | `S2` (7-step curve) | VTX channel Raceband `R1–R7` (maps cleanly through ELRS Hybrid 16-step AUX8) |

## Telemetry Widget & Theme

### `WhoopTel` (`WIDGETS/WhoopTel/main.lua`)
Source: [radio/t15-widgets/WhoopTel/main.lua](../radio/t15-widgets/WhoopTel/main.lua)
- Full-screen color telemetry widget for Jumper T15.
- Reads CRSF/ELRS sensors: `RxBt`, `Curr`, `Capa`, `RQly`, `1RSS`, `RSNR`, `TPWR`, `FM`, `Ptch`, `Roll`.
- Displays battery cell voltage + LiPo % curve, rate profile (`CH10`), VTX band/channel (`CH12`) and power (`CH7`), turtle mode (`CH8`), and launch control (`CH11`).
- Options: `Cells` (`0` = auto), `WarnCV` (`350` = 3.50 V/cell), `InvPitch` (`0`/`1`).

### `WhoopDark` (`THEMES/WhoopDark/theme.yml`)
Source: [radio/t15-widgets/THEMES/WhoopDark/theme.yml](../radio/t15-widgets/THEMES/WhoopDark/theme.yml)
- Dark color scheme matched to `WhoopTel`.

## Deploying to the Jumper T15 SD Card

1. Connect the T15 via USB and select **USB Storage (SD)** on the radio.
2. **Back up** existing `RADIO/radio.yml` and `MODELS/model1.yml` to `~/t15-backup/` with a timestamp.
3. **Never overwrite** `MODELS/model1.yml` or `RADIO/radio.yml` directly with the sanitized copies from this repo — instead, apply edits to the live SD card file (preserving `modelRegistrationID` / `ownerRegistrationID` and stick calibration in `radio.yml`).
4. Copy widget/theme folders if updated:
   - `radio/t15-widgets/WhoopTel/` → `<SD>/WIDGETS/WhoopTel/`
   - `radio/t15-widgets/THEMES/WhoopDark/` → `<SD>/THEMES/WhoopDark/`
5. Sync and safely eject (`sync && udisksctl unmount ...`), disconnect USB, and verify in the T15 **Channel Monitor** that all switches and pots map cleanly to `CH5..CH12`.
