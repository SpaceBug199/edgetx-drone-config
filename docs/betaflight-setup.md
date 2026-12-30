# Betaflight Drone Configuration Guide

## 1. Standard Fleet Setup (All Drones)

Every drone in the fleet shares the same switch/mode layout, VTX switch bands/powers, and 4 scaled throttle rate profiles.

### Modes (`aux`)
> Remember: Betaflight `aux` channel index is `AUX - 1` (so `CH5` = `AUX1` = `0`, `CH11` = `AUX7` = `6`).

| Slot | Mode ID | Meaning | Channel Index | Range |
|---|---|---|---|---|
| `aux 0` | `0` | ARM | `0` (CH5 / SE) | `1700–2100` |
| `aux 1` | `1` | ANGLE | `1` (CH6 / SA) | `1700–2100` |
| `aux 2` | `13` | BEEPER | `4` (CH9 / SB) | `1900–2100` |
| `aux 3` | `35` | FLIP OVER AFTER CRASH (Turtle) | `3` (CH8 / SW4) | `1700–2100` |
| `aux 4` | `39` | VTX PIT MODE | `4` (CH9 / SB) | `1750–2100` |
| `aux 5` | `49` | LAUNCH CONTROL | `6` (CH11 / SW3) | `1700–2100` |

### VTX Power (`CH7` / `SC`) & Channel (`CH12` / `S2`)
The HDZero VTX supplies its own power table (`1` = 25 mW, `2` = 200 mW, `3` = 0 mW):
```text
vtx 0 2 0 0 1 900 1300
vtx 1 2 0 0 2 1300 1700
vtx 2 2 0 0 3 1700 2100
vtx 3 7 5 1 0 900 1125
vtx 4 7 5 2 0 1125 1275
vtx 5 7 5 3 0 1275 1400
vtx 6 7 5 4 0 1400 1525
vtx 7 7 5 5 0 1525 1675
vtx 8 7 5 6 0 1675 1800
vtx 9 7 5 7 0 1800 2100
```

### Rate Profiles 1–4 (`CH10` / `SW1, SW2, SW5, SW6`)
```text
set rate_6pos_switch = ON
adjrange 0 0 5 900 2100 12 5 0 0
```
Profiles `0..3` all use `ACTUAL` rates (`rc_rate=10`, `srate=67`, `expo=30`, `tpa_rate=80`, `tpa_breakpoint=1250`, `throttle_limit_type=SCALE`) with:
- `rateprofile 0`: `THR100`, `throttle_limit_percent = 100`
- `rateprofile 1`: `THR85`, `throttle_limit_percent = 85`
- `rateprofile 2`: `THR70`, `throttle_limit_percent = 70`
- `rateprofile 3`: `THR50`, `throttle_limit_percent = 50`

---

## 2. Helper Tools

| Tool | Mode | Usage |
|---|---|---|
| [tools/bfcli.py](../tools/bfcli.py) | Read-only default; writes only with `--save` | `python3 tools/bfcli.py "version" "diff all"` (add `--save` to persist; aborts save if FC returns `###ERROR` or `INVALID`) |
| [tools/rcread.py](../tools/rcread.py) | Read-only | `python3 tools/rcread.py 30` — prints `CH5..CH12` whenever any channel moves by `>40 µs` |

## 3. Pre-Flight Checklist After Any Change
1. Propellers OFF.
2. Connect battery/USB and verify **every** switch (`SE`, `SA`, `SC`, `SW4`, `SB`, `SW1/2/5/6`, `SW3`, `S2`) in Betaflight **Receiver** and **Modes** tabs (or `tools/rcread.py`).
3. Save final `diff all` locally (`~/builds/bf/`) and commit a **sanitized** copy (`mcu_id REMOVED`, `expresslrs_uid` removed) to `drones/<drone>/`.
