# EdgeTX & Drone Config (`SpaceBug199`)

Sanitized Jumper T15 (EdgeTX 2.11.2) configuration, Betaflight drone setups, telemetry widget/theme, helper tools, and agent instructions for configuring the FPV fleet.

> **For AI agents:** Read **[AGENTS.md](AGENTS.md)** first before touching any radio, flight controller, or config file.

## Quick Reference — Channel Map (Jumper T15, `model1`)

| Control | Channel | AUX | Function |
|---|---|---|---|
| **SE** | CH5 | AUX1 | Arm |
| **SA** | CH6 | AUX2 | Angle mode |
| **SC** | CH7 | AUX3 | VTX power (`25 / 200 / 0 mW`) |
| **SW4** | CH8 | AUX4 | Turtle mode (Flip Over After Crash) |
| **SB** | CH9 | AUX5 | Pit mode & beeper |
| **SW1, SW2, SW5, SW6** | CH10 | AUX6 | Rate profile 1–4 (`100 / 85 / 70 / 50 %` throttle scale) |
| **SW3** | CH11 | AUX7 | Launch control (`LCH`) |
| **S2 knob** | CH12 | AUX8 | VTX channel (Raceband `R1–R7`) |

## Repository Layout

| Path | Description |
|---|---|
| [AGENTS.md](AGENTS.md) | Step-by-step agent instructions, safety gates, and sanitization checklist |
| [docs/edgetx-setup.md](docs/edgetx-setup.md) | Jumper T15 EdgeTX 2.11.2 setup, `model1.yml` mixes, `WhoopTel` widget & `WhoopDark` theme |
| [docs/betaflight-setup.md](docs/betaflight-setup.md) | Standard Betaflight setup (modes, VTX tables, 4 rate profiles) and verification steps |
| [radio/](radio/) | Sanitized `model1.yml` backups, `radio.yml`, `t15-widgets/WhoopTel`, `t15-widgets/THEMES/WhoopDark` |
| [drones/m71s/](drones/m71s/) | Sanitized M71S (CrazyBee F4, BF 4.3.1) backups, diffs, and CLI logs |
| [tools/bfcli.py](tools/bfcli.py) | Bounded Betaflight USB CLI helper (read-only unless `--save` is passed; aborts save on error) |
| [tools/rcread.py](tools/rcread.py) | Read-only MSP `CH5..CH12` live monitor |

## Sanitization Notice

**Hardware/RF identifiers are blanked (`REMOVED`) in all files in this repository** (ExpressLRS binding UID, FC `mcu_id`, radio `ownerRegistrationID`, model `modelRegistrationID`). Do **not** restore these files directly onto hardware — use the unblanked local backups (`~/builds/bf` and `~/t15-backup`) on the bench PC to preserve radio↔drone binding.
