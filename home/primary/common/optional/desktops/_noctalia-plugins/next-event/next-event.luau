-- Bar widget: the meeting in progress or the next within the lookahead ("Standup · 25m"), else the bare calendar icon.

local function getInt(key, fallback)
  local v = noctalia.getConfig(key)
  if type(v) == "number" then
    return v
  end
  return fallback
end

local function relTime(d)
  if d <= 0 then
    return "now"
  elseif d < 3600 then
    return string.format("%dm", math.floor(d / 60))
  elseif d < 86400 then
    return string.format("%dh%dm", math.floor(d / 3600), math.floor((d % 3600) / 60))
  end
  return string.format("%dd", math.floor(d / 86400))
end

local function applyEmpty()
  barWidget.setGlyph("calendar-month")
  barWidget.setText("")
  barWidget.clearTooltip()
  barWidget.setVisible(true)
end

-- The earliest-started unfinished timed event, and the earliest one not yet started; times in seconds.
local function ongoingAndUpcoming(events, now)
  local ongoing, upcoming = nil, nil
  for _, e in ipairs(events) do
    if not e.allDay and e.endMs // 1000 > now then
      local event = { start = e.startMs // 1000, finish = e.endMs // 1000, title = e.title, location = e.location }
      if event.start <= now then
        if ongoing == nil or event.start < ongoing.start then ongoing = event end
      elseif upcoming == nil or event.start < upcoming.start then
        upcoming = event
      end
    end
  end
  return ongoing, upcoming
end

local function render(events, now)
  local lookahead = getInt("lookahead_minutes", 30) * 60
  local maxChars = getInt("max_chars", 22)
  local ongoing, upcoming = ongoingAndUpcoming(events, now)

  local function close(e)
    return e ~= nil and (lookahead == 0 or (e.start - now) <= lookahead)
  end

  -- Primary line: the meeting we're in, else the next one once it's in the window.
  local primary = ongoing
  if primary == nil and close(upcoming) then
    primary, upcoming = upcoming, nil
  end
  if primary == nil then
    return applyEmpty()
  end

  local function trunc(t)
    t = t or ""
    if #t > maxChars then
      t = string.sub(t, 1, maxChars)
    end
    return t
  end

  local function tipFor(e)
    local s = string.format("%s — %s–%s", e.title or "", os.date("%a %I:%M %p", e.start), os.date("%I:%M %p", e.finish))
    if e.location and e.location ~= "" then
      s = s .. " @ " .. e.location
    end
    return s
  end

  local text = string.format("%s · %s", trunc(primary.title), relTime(primary.start - now))
  local tip = tipFor(primary)
  -- While in a meeting, also flag the next one when it's close (back-to-back heads-up).
  if ongoing ~= nil and close(upcoming) then
    text = text .. string.format(" → %s · %s", trunc(upcoming.title), relTime(upcoming.start - now))
    tip = tip .. "\n" .. tipFor(upcoming)
  end

  barWidget.setVisible(true)
  barWidget.setGlyph("calendar-month")
  barWidget.setText(text)
  barWidget.setTooltip(tip)
end

barWidget.setGlyph("calendar-month")

function update()
  noctalia.setUpdateInterval(getInt("refresh_seconds", 30) * 1000)
  -- nil before the first sync or with the calendar disabled; either way nothing to show.
  local events = noctalia.calendarEvents()
  if events == nil then
    return applyEmpty()
  end
  render(events, noctalia.nowMs() // 1000)
end

-- Reuse the panel the clock opens, so the widget doubles as a calendar button.
function onClick()
  noctalia.runAsync("@noctalia@ msg panel-toggle control-center calendar")
end
