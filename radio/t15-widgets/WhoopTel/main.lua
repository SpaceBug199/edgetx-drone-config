-- WhoopTel: full-screen whoop telemetry for EdgeTX colour radios (built for Jumper T15)
-- Betaflight + ELRS (CRSF) sensors: RxBt, Curr, Capa, RQly, 1RSS, RSNR, TPWR, FM, Ptch, Roll
-- Rate profile from CH10 (-100/-60/-20/+20 %), LCH on CH11, TRT on CH8.
-- VTX channel from CH12 (pot S2 through a 7-step curve), VTX power from CH7 (SC).

local name = "WhoopTel"

local options = {
  { "Cells",   VALUE, 0, 0, 6 },      -- 0 = auto detect
  { "WarnCV",  VALUE, 350, 300, 400 }, -- warning per-cell voltage x100 (350 = 3.50 V)
  { "InvPitch", BOOL, 0 },             -- flip horizon pitch direction
}

-- colours
local BG     = lcd.RGB(0x10, 0x12, 0x16)
local PANEL  = lcd.RGB(0x20, 0x24, 0x2c)
local EDGE   = lcd.RGB(0x3a, 0x40, 0x4c)
local TXT    = lcd.RGB(0xf0, 0xf0, 0xf0)
local DIM    = lcd.RGB(0x8a, 0x90, 0x9c)
local GREEN  = lcd.RGB(0x2e, 0xcc, 0x40)
local YELLOW = lcd.RGB(0xff, 0xc8, 0x00)
local RED    = lcd.RGB(0xff, 0x3b, 0x30)
local BLUE   = lcd.RGB(0x2f, 0x80, 0xed)
local SKY    = lcd.RGB(0x2a, 0x6f, 0xb8)
local GROUND = lcd.RGB(0x8a, 0x5a, 0x2b)
local ORANGE = lcd.RGB(0xff, 0x9f, 0x0a)
local PURPLE = lcd.RGB(0xaf, 0x52, 0xde)
local RATECOL = { lcd.RGB(0x2e, 0xcc, 0x40), lcd.RGB(0x2f, 0x80, 0xed),
                  lcd.RGB(0xff, 0x9f, 0x0a), lcd.RGB(0xff, 0x3b, 0x30) }

-- LiPo per-cell voltage -> %
local CURVE = { {3.30, 0}, {3.50, 5}, {3.60, 12}, {3.70, 30}, {3.75, 45},
                {3.80, 55}, {3.85, 65}, {3.90, 72}, {4.00, 84}, {4.10, 93}, {4.20, 100} }

-- VTX: Raceband R1-R7 on CH12; mirrors the radio -> ELRS Hybrid AUX8 (16 steps) -> Betaflight path
local VTX_FREQ = { 5658, 5695, 5732, 5769, 5806, 5843, 5880 }
local VTX_RANGES = { {900, 1125}, {1125, 1275}, {1275, 1400}, {1400, 1525},
                     {1525, 1675}, {1675, 1800}, {1800, 2100} }  -- same as Betaflight 'vtx 3..9'
local VTX_POWER = { "25mW", "200mW", "0mW" }  -- vtxtable levels 1-3 (HDZero: level 3 = 0 mW)

local function vtxChannelFromOutput(v)
  local crsf = 992 + math.floor(math.abs(v) * 4 / 5) * (v < 0 and -1 or 1) -- EdgeTX CRSF scaling
  local k
  if crsf <= 191 then k = 0 elseif crsf >= 1792 then k = 15
  else k = math.floor((crsf - 191) * 16 / 1602) end                        -- ELRS TX: 16 steps
  local us = math.floor(k * 1000 / 15) + 1000                              -- Betaflight decode
  for i = 1, #VTX_RANGES do
    if us >= VTX_RANGES[i][1] and us < VTX_RANGES[i][2] then return i end
  end
  return #VTX_RANGES
end

local function cellPct(v)
  if v <= CURVE[1][1] then return 0 end
  for i = 2, #CURVE do
    if v <= CURVE[i][1] then
      local a, b = CURVE[i - 1], CURVE[i]
      return math.floor(a[2] + (v - a[1]) / (b[1] - a[1]) * (b[2] - a[2]) + 0.5)
    end
  end
  return 100
end

local function num(src)
  local v = getValue(src)
  if type(v) ~= "number" then return 0 end
  return v
end

local function fmtTime(s)
  local neg = s < 0
  if neg then s = -s end
  local str = string.format("%02d:%02d", math.floor(s / 60), s % 60)
  if neg then str = "-" .. str end
  return str
end

local function create(zone, opts)
  return { zone = zone, options = opts, cells = 0 }
end

local function update(w, opts)
  w.options = opts
  w.cells = 0
end

local function ctext(cx, cy, s, flags)
  -- centre text in both axes using the real rendered size (CENTER misplaces bold/large fonts)
  if lcd.sizeText then
    local tw, th = lcd.sizeText(s, flags)
    lcd.drawText(math.floor(cx - tw / 2), math.floor(cy - th / 2), s, flags)
  else
    lcd.drawText(math.floor(cx), math.floor(cy - 10), s, flags + CENTER)
  end
end

local function panel(x, y, ww, hh)
  lcd.drawFilledRectangle(x, y, ww, hh, PANEL)
  lcd.drawRectangle(x, y, ww, hh, EDGE)
end

local function bar(x, y, ww, hh, pct, col)
  lcd.drawFilledRectangle(x, y, ww, hh, EDGE)
  local f = math.floor(ww * math.max(0, math.min(100, pct)) / 100)
  if f > 0 then lcd.drawFilledRectangle(x, y, f, hh, col) end
end

local function readTelemetry(w)
  local t = {}
  t.link   = getRSSI() > 0
  t.vbat   = num("RxBt")
  t.vmin   = num("RxBt-")
  t.curr   = num("Curr")
  t.capa   = math.floor(num("Capa"))
  t.lq     = math.floor(num("RQly"))
  t.rssi   = math.floor(num("1RSS"))
  t.snr    = math.floor(num("RSNR"))
  t.tpwr   = math.floor(num("TPWR"))
  t.pitch  = num("Ptch")
  t.roll   = num("Roll")
  local fm = getValue("FM")
  if type(fm) ~= "string" or fm == "" then fm = "----" end
  t.disarmed = string.sub(fm, -1) == "*"
  t.fm = string.gsub(fm, "%*", "")
  t.armed = t.link and not t.disarmed and t.fm ~= "!ERR" and t.fm ~= "WAIT" and t.fm ~= "----"

  -- cell count: option, else auto-detect once from first real reading
  local optCells = w.options.Cells or 0
  if optCells > 0 then
    w.cells = optCells
  elseif w.cells == 0 and t.vbat > 2.5 then
    w.cells = math.ceil(t.vbat / 4.35)
  end
  t.cells = math.max(1, w.cells)
  t.cellV = t.vbat / t.cells
  t.cellMin = t.vmin / t.cells

  -- rates and toggles from the mixer outputs
  local r = num("ch10")
  t.rate = math.max(1, math.min(4, math.floor((r + 1024) / 409.6 + 0.5) + 1))
  t.lch = num("ch11") > 0
  t.trt = num("ch8") > 0
  -- switch indicators, same thresholds as Betaflight modes (us = 1500 + v/2)
  t.angle = num("ch6") > 400   -- SA: ANGLE above 1700us, else ACRO
  local sb = num("ch9")         -- SB: PIT above 1750us, BEEPER above 1900us
  t.pit = sb > 500
  t.beep = sb > 800
  -- VTX: power follows SC (CH7) any time; channel locks at first arm until the quad reboots
  local sc = num("ch7")
  t.vpwr = (sc < -341) and 1 or ((sc > 341) and 3 or 2)
  t.vknob = vtxChannelFromOutput(num("ch12"))
  local now = getTime()
  if t.link then w.lastLink = now end
  if w.lastLink == nil or now - w.lastLink > 300 then w.lockCh = nil end  -- no telemetry 3 s: quad off/rebooted
  if t.armed and w.lockCh == nil then w.lockCh = t.vknob end
  t.vch = w.lockCh or t.vknob
  t.vlocked = w.lockCh ~= nil and w.lockCh ~= t.vknob
  return t
end

local function drawHorizon(x, y, ww, hh, t, inv)
  local cx, cy = x + ww / 2, y + hh / 2
  local pitch = t.pitch
  if inv then pitch = -pitch end
  pitch = math.max(-1.2, math.min(1.2, pitch))
  local off = pitch * (hh / 2) / 0.8
  local slope = math.tan(math.max(-1.3, math.min(1.3, t.roll)))
  for i = 0, ww - 1, 2 do
    local hy = cy + off - (i - ww / 2) * slope
    hy = math.max(y, math.min(y + hh, math.floor(hy)))
    if hy > y then lcd.drawFilledRectangle(x + i, y, 2, hy - y, SKY) end
    if hy < y + hh then lcd.drawFilledRectangle(x + i, hy, 2, y + hh - hy, GROUND) end
  end
  -- aircraft marker
  lcd.drawFilledRectangle(cx - 22, cy - 1, 16, 3, YELLOW)
  lcd.drawFilledRectangle(cx + 6, cy - 1, 16, 3, YELLOW)
  lcd.drawFilledRectangle(cx - 2, cy - 2, 5, 5, YELLOW)
  lcd.drawRectangle(x, y, ww, hh, EDGE)
end

local function refreshFull(w, t)
  local z = w.zone
  local X, Y, W, H = z.x, z.y, z.w, z.h
  local warnV = (w.options.WarnCV or 350) / 100
  if warnV < 3.0 then warnV = 3.5 end
  local stale = t.link and 0 or BLINK

  lcd.drawFilledRectangle(X, Y, W, H, BG)

  -- header: arm state, flight mode, timer
  local hh = 46
  local armCol = t.armed and RED or (t.link and GREEN or DIM)
  local armTxt = t.armed and "ARMED" or (t.link and "SAFE" or "NO LINK")
  lcd.drawFilledRectangle(X + 4, Y + 4, 130, hh - 8, armCol)
  ctext(X + 69, Y + hh / 2, armTxt, MIDSIZE + BOLD + (t.armed and TXT or BG))
  lcd.drawText(X + 146, Y + 6, t.fm, MIDSIZE + BOLD + TXT + stale)
  -- VTX box: channel, frequency, power
  local vx, vw = X + 222, 142
  panel(vx, Y + 4, vw, hh - 8)
  ctext(vx + 24, Y + hh / 2, "R" .. t.vch, MIDSIZE + BOLD + BLUE)
  if t.vlocked then
    ctext(vx + 66, Y + hh / 2, "LOCK", SMLSIZE + BOLD + YELLOW + BLINK)
  end
  lcd.drawText(vx + vw - 6, Y + 6, tostring(VTX_FREQ[t.vch]), RIGHT + SMLSIZE + TXT)
  lcd.drawText(vx + vw - 6, Y + 22, VTX_POWER[t.vpwr], RIGHT + SMLSIZE + (t.vpwr == 2 and ORANGE or TXT))
  local tm = model.getTimer(0)
  local tval = math.floor(tm and tm.value or 0)
  lcd.drawText(X + W - 8, Y + 2, fmtTime(tval), RIGHT + DBLSIZE + (tval < 0 and RED or TXT))

  -- battery panel
  local py = Y + hh + 4
  local ph = 96
  local bw = math.floor(W / 2) - 6
  panel(X + 4, py, bw, ph)
  local pct = cellPct(t.cellV)
  local bcol = (t.cellV >= warnV + 0.2) and GREEN or ((t.cellV >= warnV) and YELLOW or RED)
  if not t.link then bcol = DIM end
  local warn = (t.link and t.vbat > 0.5 and t.cellV < warnV) and BLINK or 0
  lcd.drawText(X + 12, py + 4, "BATTERY", SMLSIZE + DIM)
  lcd.drawText(X + 12, py + 18, string.format("%.2fV", t.cellV), DBLSIZE + bcol + warn + stale)
  lcd.drawText(X + bw - 4, py + 6, string.format("%dS  %.1fV", t.cells, t.vbat), RIGHT + SMLSIZE + TXT)
  lcd.drawText(X + bw - 4, py + 24, pct .. "%", RIGHT + MIDSIZE + bcol)
  bar(X + 12, py + 62, bw - 20, 12, pct, bcol)
  local extra = string.format("min %.2fV", t.cellMin)
  if t.curr > 0 or t.capa > 0 then
    extra = extra .. string.format("   %.1fA  %dmAh", t.curr, t.capa)
  end
  lcd.drawText(X + 12, py + 78, extra, SMLSIZE + DIM)

  -- link panel
  local lx = X + bw + 12
  local lw = W - bw - 16
  panel(lx, py, lw, ph)
  local lqcol = (t.lq >= 80) and GREEN or ((t.lq >= 50) and YELLOW or RED)
  if not t.link then lqcol = DIM end
  lcd.drawText(lx + 8, py + 4, "LINK QUALITY", SMLSIZE + DIM)
  lcd.drawText(lx + 8, py + 18, t.lq .. "%", DBLSIZE + lqcol + stale)
  lcd.drawText(lx + lw - 6, py + 6, string.format("%d dBm", t.rssi), RIGHT + SMLSIZE + TXT)
  lcd.drawText(lx + lw - 6, py + 22, string.format("SNR %d", t.snr), RIGHT + SMLSIZE + TXT)
  lcd.drawText(lx + lw - 6, py + 38, string.format("%d mW", t.tpwr), RIGHT + SMLSIZE + TXT)
  bar(lx + 8, py + 62, lw - 16, 12, t.lq, lqcol)
  local rssiPct = math.max(0, math.min(100, (t.rssi + 110) * 100 / 70))
  lcd.drawText(lx + 8, py + 78, "RSSI", SMLSIZE + DIM)
  bar(lx + 48, py + 82, lw - 56, 6, t.link and rssiPct or 0, BLUE)

  -- bottom row: rates + switch indicators | horizon
  local by = py + ph + 4
  local bh = Y + H - by - 4
  local hw = math.floor(W * 0.36)
  local rw = W - hw - 16
  panel(X + 4, by, rw, bh)
  lcd.drawText(X + 12, by + 3, "RATES", SMLSIZE + DIM)
  local gap = 6
  local inner = rw - 16
  local rowh = 22
  local row2 = by + bh - rowh - 6
  local row1 = row2 - rowh - 4
  local boxy = by + 18
  local boxh = math.max(20, row1 - 6 - boxy)
  local boxw = math.floor((inner - gap * 3) / 4)
  for i = 1, 4 do
    local bx = X + 12 + (i - 1) * (boxw + gap)
    if t.rate == i then
      lcd.drawFilledRectangle(bx, boxy, boxw, boxh, RATECOL[i])
      ctext(bx + boxw / 2, boxy + boxh / 2, "R" .. i, MIDSIZE + BOLD + BG)
    else
      lcd.drawRectangle(bx, boxy, boxw, boxh, EDGE, 2)
      ctext(bx + boxw / 2, boxy + boxh / 2, "R" .. i, MIDSIZE + DIM)
    end
  end
  -- indicator: filled = on, outlined = off
  local function tag(tx, ty, tw, label, on, col)
    if on then
      lcd.drawFilledRectangle(tx, ty, tw, rowh, col)
      ctext(tx + tw / 2, ty + rowh / 2, label, BOLD + BG)
    else
      lcd.drawRectangle(tx, ty, tw, rowh, EDGE)
      ctext(tx + tw / 2, ty + rowh / 2, label, DIM)
    end
  end
  -- row 1: ANGLE | ACRO (SA) as one segmented control, then BEEPER and PIT (SB)
  local segw = math.floor((inner - gap) / 2)
  local half = math.floor(segw / 2)
  tag(X + 12, row1, half, "ANGLE", t.angle, BLUE)
  tag(X + 12 + half, row1, segw - half, "ACRO", not t.angle, ORANGE)
  local qw = math.floor((inner - segw - gap * 2) / 2)
  tag(X + 12 + segw + gap, row1, qw, "BEEP", t.beep, YELLOW)
  tag(X + 12 + segw + gap * 2 + qw, row1, inner - segw - gap * 2 - qw, "PIT", t.pit, PURPLE)
  -- row 2: LAUNCH and TURTLE (middle buttons)
  local tw = math.floor((inner - gap) / 2)
  tag(X + 12, row2, tw, "LAUNCH", t.lch, ORANGE)
  tag(X + 12 + tw + gap, row2, inner - tw - gap, "TURTLE", t.trt, RED)

  drawHorizon(X + W - hw - 4, by, hw, bh, t, w.options.InvPitch == 1)
end

local function refreshSmall(w, t)
  local z = w.zone
  local col = t.link and TXT or DIM
  lcd.drawText(z.x + 2, z.y + 2, string.format("%.2fV  %d%%", t.cellV, t.lq), MIDSIZE + col)
  lcd.drawText(z.x + 2, z.y + 30, t.fm .. "  R" .. t.rate, col)
end

local function refresh(w, event, touchState)
  local t = readTelemetry(w)
  if w.zone.w >= 380 and w.zone.h >= 200 then
    refreshFull(w, t)
  else
    refreshSmall(w, t)
  end
end

local function background(w) end

return { name = name, options = options, create = create, update = update,
         refresh = refresh, background = background }
