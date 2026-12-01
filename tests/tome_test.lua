-- Behaviour tests for tome summaries: /tome and the clickable Tome line on
-- a /spell card. Run from project root: `lua tests/tome_test.lua`.

package.path = "./src/?.lua;./tests/?.lua;" .. package.path
local h = require("harness")
local spells = require("spelldata")
local TOMES = require("tomes")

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

local function run(cmd, args)
  h.notes = {}
  h.fire_command(cmd, args)
end

local function text()
  local out = {}
  for _, n in ipairs(h.notes) do out[#out + 1] = n.text end
  return table.concat(out, "\n")
end

-- The on_click of the first recorded span whose text is exactly `t`.
local function click_for(t)
  for _, n in ipairs(h.notes) do
    for _, sp in ipairs(n.spans or {}) do
      if sp.text == t and sp.opts and sp.opts.on_click then return sp.opts.on_click end
    end
  end
  error("no clickable span " .. string.format("%q", t))
end

local function has(s) assert(text():find(s, 1, true), "missing: " .. s .. "\n" .. text()) end

test("every tomes.lua key names a tome some spell uses", function()
  local used = {}
  for _, s in pairs(spells) do
    if s.tome and s.tome ~= "" then used[s.tome:lower()] = true end
  end
  for key in pairs(TOMES) do assert(used[key], "orphan tome location: " .. key) end
end)

test("every tome some spell uses has a location", function()
  for _, s in pairs(spells) do
    if s.tome and s.tome ~= "" then
      local info = TOMES[s.tome:lower()]
      assert(info and info.where and #info.where > 0, "no location for: " .. s.tome)
    end
  end
end)

test("the Tome line on a /spell card is clickable and opens the summary", function()
  run("spell", "wgs")
  local tome = spells.wgs.tome
  local click = click_for(tome)
  h.notes = {}
  click()
  local first = h.notes[1].text
  assert(first == tome, "header: " .. first)
  has("Spells (")
  has("wgs")
end)

test("summary shows location and lists the tome's spells", function()
  run("tome", "arte of fyre")
  has("Spelles of thee Arte of Fyre")
  has("Location: Unseen University library")
  has("Spells (4):")
  for _, s in pairs(spells) do
    if s.tome == "Spelles of thee Arte of Fyre" then has(s.name) end
  end
end)

test("a tome on several shelves lists every location", function()
  run("tome", "begynners' magick")
  has("Unseen University (Ankh-Morpork)")
  has("Sto Plains Wizard Outpost, the eerie gymnasium")
end)

test("capitalisation mismatch with the map still finds the location", function()
  run("tome", "stoane")
  has("Location: Unseen University library")
end)

test("summary shows appearance and directions when known", function()
  run("tome", "heavenly arts")
  has("Bes Pelargic L-space Bubble library")
  has("Looks like: a gemmed volume")
  has("four tome spots")
end)

test("UU tomes carry their library map number", function()
  run("tome", "weather magick")
  has("#12 on the library map")
end)

test("spell nicks in the summary click through to their card", function()
  run("tome", "arte of fyre")
  local nick
  for _, s in pairs(spells) do
    if s.tome == "Spelles of thee Arte of Fyre" then nick = s.nick break end
  end
  local click = click_for(nick)
  h.notes = {}
  click()
  assert(h.notes[1].text == spells[nick].name .. " (" .. nick .. ")",
    "card header: " .. h.notes[1].text)
end)

test("/tome with no args lists every tome, clickable", function()
  run("tome", "")
  has("Spell tomes (22):")
  local click = click_for("Weather Magick")
  h.notes = {}
  click()
  assert(h.notes[1].text == "Weather Magick")
end)

test("ambiguous fragment lists matches; no match errors", function()
  run("tome", "magick")
  has("tomes match")
  run("tome", "zzz")
  has("No tome matches zzz")
end)

test("multi-nick spells list under one nick, aligned with the rest", function()
  run("tome", "secrets of artifyce")
  local starts = {}
  for _, n in ipairs(h.notes) do
    local nick, name = n.text:match("^  (%S+)%s+(.+)$")
    if nick and spells[nick] then
      assert(name == spells[nick].name, "misaligned row: " .. n.text)
      starts[#starts + 1] = n.text:find(spells[nick].name, 1, true)
    end
  end
  assert(#starts == 5, "expected 5 spell rows, got " .. #starts)
  for _, c in ipairs(starts) do assert(c == starts[1], "names not aligned") end
  assert(not text():find("cmseq cms2", 1, true), text())
end)

test("card header shows the canonical nick and its alternates", function()
  run("spell", "eha2")
  assert(h.notes[1].text == "Ellamandyr's Hyaline Amulet (eha2; also ehai, eham)",
    h.notes[1].text)
  run("spell", "cmseq")
  assert(h.notes[1].text == "Crondor's Marvellous Sequestration (cmseq; also cms2)",
    h.notes[1].text)
end)

test("single-nick card header is unchanged", function()
  run("spell", "wgs")
  assert(h.notes[1].text == spells.wgs.name .. " (wgs)", h.notes[1].text)
end)

test("an alternate nick is an exact lookup", function()
  for alt, key in pairs({ ehai = "eha2", cms2 = "cmseq", sfper = "sfp2", sssu = "sss2" }) do
    run("spell", alt)
    assert(h.notes[1].text:find(spells[key].name, 1, true) == 1,
      alt .. " → " .. h.notes[1].text)
  end
end)

print(string.format("\n%d passed", passed))
