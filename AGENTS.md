# Agent Instructions — EdgeTX (Jumper T15) & Betaflight Drone Configuration

This repository contains the sanitized Jumper T15 EdgeTX setup, Betaflight drone configurations, helper scripts, and standard operating procedures for configuring this FPV fleet.

> [!CAUTION]
> **HARD SAFETY RULES — READ BEFORE TOUCHING ANY HARDWARE**
> 1. **Wait for explicit user authorization before modifying the radio or any drone.** Do not make unrequested changes.
> 2. **Propellers OFF** whenever a flight controller is connected over USB or powered on the bench for switch/mode/motor testing.
> 3. **Always take a full `diff all` backup BEFORE changing any drone**, and store the raw (unblanked) backup locally outside this repo (e.g. `~/builds/bf/`).
> 4. **NEVER commit real binding IDs or hardware identifiers to Git.** Always blank ExpressLRS binding UID (`expresslrs_uid`), flight controller `mcu_id`, `modelRegistrationID`, and `ownerRegistrationID` before committing. Conversely, **NEVER restore a blanked file from this repo directly onto a radio or drone** — use local unblanked backups (`~/t15-backup/`, `~/builds/bf/`) or you will break radio↔drone binding.

---

## 1. Standard Control & Channel Map (Jumper T15, EdgeTX 2.11.2, `model1`)

All drones in the fleet should conform to this channel map:

| Radio Control | Channel | Betaflight AUX | Function | Values / Notes |
|---|---|---|---|---|
| **SE** | CH5 | AUX1 | Arm | High (`1700–2100`) = ARM |
| **SA** | CH6 | AUX2 | Angle Mode | High (`1700–2100`) = ANGLE |
| **SC** | CH7 | AUX3 | VTX Power | 3-pos: `25 mW` (`900–1300`) / `200 mW` (`1300–1700`) / `0 mW` (`1700–2100`) |
| **SW4** | CH8 | AUX4 | Flip Over After Crash (Turtle) | High (`1700–2100`) = TURTLE |
| **SB** | CH9 | AUX5 | Pit Mode + Beeper | `1750–2100` = VTX Pit Mode; `1900–2100` = Beeper |
| **SW1, SW2, SW5, SW6** | CH10 | AUX6 | Rate Profile 1–4 (Throttle Limit) | 6-pos adjrange (`rate_6pos_switch = ON`): `100% / 85% / 70% / 50%` |
| **SW3** | CH11 | AUX7 | Launch Control (`LCH`) | High (`1700–2100`) = LAUNCH CONTROL |
| **S2 knob** | CH12 | AUX8 | VTX Channel (Raceband R1–R7) | 7-step curve via ELRS Hybrid AUX8 |

- **Standard Rate Profiles (`ACTUAL` rates):** `rc_rate=10`, `srate=67`, `expo=30` on roll/pitch/yaw, `tpa_rate=80`, `tpa_breakpoint=1250`, `throttle_limit_type=SCALE` with limits `100 / 85 / 70 / 50 %` named `THR100`, `THR85`, `THR70`, `THR50`.

---

## 2. Fleet Status

| Drone | Betaflight | Standard Setup | Config Backed Up Here? |
|---|---|---|---|
| **M71S HDZERO (CrazyBee F4)** | `4.3.1` | Yes (read back) | Yes (`drones/m71s/`) |
| **65 mm HDZero AIO5** | `4.5.4` | Yes | **None** — capture `diff all` first |
| **3" HDZero AIO15** | `4.5.2` | Yes | **None** — capture `diff all` first |
| **JHEF7DUAL (F722)** | `4.5.1` | Yes | **None** — capture `diff all` first |

> Note: Before flight after any configuration edit, test all switches in Betaflight's Modes tab with propellers off.

---

## 3. Agent Workflow: Configuring a Betaflight Drone

Follow this exact sequence whenever the user asks you to inspect or update a drone:

### Step A — Read-Only Backup First (Mandatory)
1. Confirm exactly one Betaflight FC is attached on `/dev/ttyACM*` (never guess ports).
2. Capture a full `diff all` using `tools/bfcli.py` **without `--save`** (read-only; exits cleanly without writing flash):
   ```bash
   python3 tools/bfcli.py "version" "diff all" > ~/builds/bf/<drone>-before-$(date +%Y%m%d-%H%M).txt
   ```
3. Inspect the saved backup:
   - Check Betaflight version and existing `aux`, `adjrange`, `vtx`, `rateprofile`, and `osd_*` settings.

### Step B — Apply Configuration Safely
- Always test or send commands via **`tools/bfcli.py`** (bounded timeouts, detects `###ERROR` / `INVALID`, refuses to `save` on error).
- **Never paste `drones/m71s/write.txt` directly** — it contains `@@` command echoes. Send clean CLI commands only.
- **Only pass `--save`** after verifying the exact commands for the target Betaflight version.
- See [docs/betaflight-setup.md](docs/betaflight-setup.md) for the exact CLI snippets for modes, VTX power/channel tables, and scaled throttle rate profiles.

### Step C — Verify End-to-End (Read-Only Tools)
1. **Verify RC channels at the FC** with `tools/rcread.py`:
   ```bash
   python3 tools/rcread.py 30
   ```
   Toggle each switch (propellers off) and confirm `CH5..CH12` move cleanly into the expected ranges.
2. **Read back final config** (`diff all`) and save a **sanitized** copy into `drones/<drone>/` (blanking `mcu_id` and `expresslrs_uid` before committing).

---

## 4. Agent Workflow: Updating the Jumper T15 (EdgeTX 2.11.2)

See [docs/edgetx-setup.md](docs/edgetx-setup.md) for complete instructions. Key rules for agents:
1. **Always back up the live SD card** (`RADIO/radio.yml`, `MODELS/model1.yml`, `WIDGETS/WhoopTel/`, `THEMES/WhoopDark/`) to `~/t15-backup/` with a timestamp before editing.
2. Preserve `modelRegistrationID` and `ownerRegistrationID` on the live SD card (only blank them to `"REMOVED"` in copies committed to this repo).
3. Keep `WhoopTel` (`radio/t15-widgets/WhoopTel/main.lua`) and `WhoopDark` (`radio/t15-widgets/THEMES/WhoopDark/theme.yml`) in sync if channel meanings change.
4. After writing an edited `model1.yml` to the SD card, cleanly unmount/eject the radio and ask the user to power-cycle and verify on the T15 Channel Monitor screen before binding to a drone.

---

## 5. Sanitization Checklist Before Any `git commit`

Run this check before committing any new dump or radio YAML:
```bash
grep -rnE "expresslrs_uid|registrationId|ownerRegistrationID|mcu_id|bind_phrase" drones/ radio/
```
Every match must show `REMOVED` (or unrelated default `spektrum_sat_bind = 0`). Never commit raw files from `~/builds/bf` or `~/t15-backup`.
