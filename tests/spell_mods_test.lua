-- Behaviour tests for stat modifiers ("+2i", "-1d") on /spell and
-- /spellskill. Run from project root: `lua tests/spell_mods_test.lua`.
--
-- Modifiers need three things from discworld-vitals: the skills snapshot,
-- its `stat_codes`, and the base stats from `stats.updated`. Helpers and
-- harness usage follow tests/spell_skills_test.lua.

package.path = "./src/?.lua;./tests/?.lua;" .. package.path
local h = require("harness")
local SKILL_PATHS = require("skill_paths")

local SKILLS_UPDATED = "net.mallard.discworld.skills.updated"

local passed = 0
local function test(name, fn)
  h.reset()
  package.loaded["spell"] = nil
  require("spell")
  local ok, err = pcall(fn)
  if ok then
    passed = passed + 1
    print("PASS: " .. name)
  else
    print("FAIL: " .. name .. " — " .. tostring(err))
    os.exit(1)
  end
end

-- ---------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------

-- Inject a skills snapshot: { fire = { level = 128, bonus = 150 }, ... }.
local function set_skills(tbl)
  local level, bonus = {}, {}
  for short, v in pairs(tbl) do
    local path = SKILL_PATHS[short] or error("no path for skill: " .. short)
    level[path], bonus[path] = v.level, v.bonus
  end
  h.dispatch(SKILLS_UPDATED, {
    charname = "Quackpaddle",
    snapshot = { level = level, bonus = bonus },
  })
end

local function run(cmd, args)
  h.notes = {}
  h.fire_command(cmd, args)
end

-- All recorded lines as plain text.
local function lines()
  local out = {}
  for _, n in ipairs(h.notes) do out[#out + 1] = n.text end
  return out
end

-- The data rows only: indented two spaces and starting with a nick, i.e.
-- everything between the header row and the footers.
local function data_rows()
  local out, started = {}, false
  for _, text in ipairs(lines()) do
    if text:match("^  nick%s") then started = true
    elseif started then
      if text:match("^  %(") then break end   -- a footer / tip
      out[#out + 1] = text
    end
  end
  return out
end

-- Nick of each data row, in render order.
local function row_nicks()
  local out = {}
  for _, r in ipairs(data_rows()) do out[#out + 1] = r:match("^  (%S+)") end
  return out
end

local function find_row(nick)
  for _, r in ipairs(data_rows()) do
    if r:match("^  " .. nick .. "%s") then return r end
  end
  return nil
end

local function has_line(pattern)
  for _, text in ipairs(lines()) do
    if text:find(pattern, 1, true) then return text end
  end
  return nil
end

local function assert_eq(got, want, what)
  if got ~= want then
    error(string.format("%s: got %q, want %q", what or "value",
      tostring(got), tostring(want)), 2)
  end
end

local function index_of(list, value)
  for i, v in ipairs(list) do if v == value then return i end end
  return nil
end

local STATS_UPDATED = "net.mallard.discworld.stats.updated"

-- Vitals' codes for the skills these tests touch.
local STAT_CODES = {
  ["magic.methods.elemental.fire"] = "IICCC",
}

-- Like set_skills, but as a current vitals sends it: with stat codes.
local function set_skills_with_codes(tbl)
  local level, bonus = {}, {}
  for short, v in pairs(tbl) do
    local path = SKILL_PATHS[short]
    level[path], bonus[path] = v.level, v.bonus
  end
  h.dispatch(SKILLS_UPDATED, {
    charname = "Quackpaddle",
    snapshot = { level = level, bonus = bonus },
    stat_codes = STAT_CODES,
  })
end

local function set_stats()
  h.dispatch(STATS_UPDATED, { charname = "Quackpaddle", snapshot = { stats = {
    constitution = 14, dexterity = 13, intelligence = 18, strength = 16, wisdom = 17 } } })
end

local function ready()
  set_skills_with_codes({ fire = { level = 128, bonus = 150 } })
  set_stats()
end

local function header_bonus()
  local l = has_line("Bonus: ")
  return l and tonumber(l:match("Bonus: (%d+)")), l
end

-- ---------------------------------------------------------------------
-- /spellskill
-- ---------------------------------------------------------------------

test("/spellskill +3c raises the bonus, shows the change and the banner", function()
  ready()
  run("spellskill", "fire")
  local base = header_bonus()
  assert_eq(base, 150, "unmodified bonus")
  assert(not has_line("assuming"), "no banner without modifiers")

  run("spellskill", "fire +3c")
  local b, line = header_bonus()
  assert(b and b > 150, "bonus raised: " .. tostring(line))
  assert(line:find("(+" .. (b - 150) .. ")", 1, true), "change shown: " .. line)
  assert(has_line("assuming +3 Con (14→17)"), "banner")
end)

test("/spellskill modifiers move chance and need", function()
  ready()
  run("spellskill", "fire")
  local plain = find_row("fnp")
  run("spellskill", "fire +3c+2i")
  local buffed = find_row("fnp")
  assert(plain:find("90%", 1, true), plain)
  -- fnp tops out at 160; +3 Con +2 Int clears the remaining 10.
  assert(buffed:find(">99%", 1, true) and buffed:find("done", 1, true), buffed)
end)

test("/spellskill keeps tm alongside modifiers, in either order", function()
  ready()
  run("spellskill", "fire tm +2i")
  assert(has_line("TM likelihood"), "tm mode")
  assert(has_line("assuming +2 Int"), "banner")
  run("spellskill", "+2i fire tm")
  assert(has_line("TM likelihood") and has_line("assuming +2 Int"), "modifier first")
end)

test("a stat the skill doesn't use leaves the bonus alone", function()
  ready()
  run("spellskill", "fire +3d")
  local b, line = header_bonus()
  assert_eq(b, 150, "unchanged")
  assert(not line:find("(", 1, true), "no change shown: " .. line)
end)

test("need shows the levels to close the gap", function()
  ready()
  run("spellskill", "fire")
  local fnp = find_row("fnp")
  assert(fnp:match("%+10b %(%+%d+ lvl%)"), "levels alongside +10b: " .. fnp)
end)

-- ---------------------------------------------------------------------
-- /spell card and delegation
-- ---------------------------------------------------------------------

test("/spell <nick> +3c re-reads the spellcheck table", function()
  ready()
  run("spell", "fnp +3c")
  assert(has_line("assuming +3 Con (14→17)"), "banner on the card")
  local row
  for _, t in ipairs(lines()) do
    if t:match("^%s+fire%s") then row = t end
  end
  assert(row and row:match("%d+ %(%+%d+%)"), "bonus cell shows its change: " .. tostring(row))
end)

test("/spell <skill> +2i delegates with the modifiers", function()
  ready()
  run("spell", "fire +2i")
  assert(has_line("Spells using"), "skill listing")
  assert(has_line("assuming +2 Int"), "banner carried through")
end)

test("clicking a nick from a modified listing keeps the modifiers", function()
  ready()
  run("spellskill", "fire +3c")
  local click
  for _, n in ipairs(h.notes) do
    for _, sp in ipairs(n.spans or {}) do
      if sp.text == "fnp" and sp.opts and sp.opts.on_click then click = sp.opts.on_click end
    end
  end
  assert(click, "fnp is clickable")
  h.notes = {}
  click()
  assert(has_line("assuming +3 Con"), "card rendered under the same modifiers")
  -- And the module state is back to normal afterwards.
  run("spellskill", "fire")
  assert(not has_line("assuming"), "no leak into the next command")
end)

-- ---------------------------------------------------------------------
-- Errors
-- ---------------------------------------------------------------------

test("modifiers without stats point at /stats-refresh", function()
  set_skills_with_codes({ fire = { level = 128, bonus = 150 } })
  run("spellskill", "fire +2i")
  assert(has_line("/stats-refresh"), "asks for stats")
  assert(not has_line("Spells using"), "nothing rendered")
end)

test("modifiers with an older vitals (no stat codes) say so", function()
  set_skills({ fire = { level = 128, bonus = 150 } })
  set_stats()
  run("spellskill", "fire +2i")
  assert(has_line("newer discworld-vitals"), "asks for a vitals update")
end)

test("bad modifiers are rejected", function()
  ready()
  run("spell", "fnp +2q")
  assert(has_line("unknown stat 'q'"), "unknown letter")
  run("spellskill", "fire -14c")
  assert(has_line("would be 0"), "stat to zero")
end)

print(string.format("\n%d spell modifier tests passed.", passed))
