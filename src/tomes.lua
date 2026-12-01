-- Where each spell tome is shelved, and how to spot it.
--
-- Sources: the dwmud.fyi wiki (https://dwmud.fyi/wiki/<Tome_Name>, plus the
-- Unseen University and Bes Pelargic L-space Bubble pages), cross-checked
-- against the `Book: <name>` room notes in tt_dw's map. The wiki's spell
-- lists for every tome agree with spelldata.lua.
--
-- Keyed by the LOWERCASED tome name, because sources disagree on
-- capitalisation ("Thee Dyscyplyne of Thee Stoane" vs "...of thee Stoane").
-- Display names come from spelldata.lua, not from here.
--
-- Fields:
--   where  — list of places the tome is shelved (most have one)
--   looks  — what it's called in the room ("It appears as ..."), optional
--   notes  — extra directions, optional
--
-- UU library numbers ("#4") are the wiki's library map numbering
-- (Zari's map, on the Unseen University page).

local function uu(n)
  return string.format("Unseen University library, Ankh-Morpork (#%d on the library map)", n)
end

local BES = "Bes Pelargic L-space Bubble library (enter from the bookshop on Diamond Place)"
local BES_NOTE = "Randomly placed in one of the library's four tome spots."
local IIL = "Institute of Illusory Learning library, Djelibeybi"

return {
  ["begynners' magick"] = {
    where = {
      "the gym of each major wizardly institution, e.g. Unseen University (Ankh-Morpork)",
      "Sto Plains Wizard Outpost, the eerie gymnasium",
    },
    looks = "a tome",
  },
  ["invoakatyons in thee mysterie of wynd"] = { where = { uu(3) },  looks = "a rather torn volume" },
  ["spelles of thee arte of fyre"]          = { where = { uu(4) },  looks = "a slightly charred grimoire" },
  ["thee dyscyplyne of thee stoane"]        = { where = { uu(6) },  looks = "a closed weighty tome" },
  ["cunjuryng for begynners"]               = { where = { uu(7) },  looks = "a nice and shiny book" },
  ["introeductyon too thee strukture of thee multyverss"] =
                                              { where = { uu(8) },  looks = "a well-read volume" },
  ["ae thouesand and onne thyngs ae boye cann do with corpse partes"] =
                                              { where = { uu(9) },  looks = "a skin-bound grimoire" },
  ["everything you ever wanted to know about everything"] =
                                              { where = { uu(10) }, looks = "a closed mysterious book" },
  ["the olde arte of foode"]                = { where = { uu(11) }, looks = "a sticky grimoire" },
  ["weather magick"]                        = { where = { uu(12) }, looks = "a closed impressive grimoire" },
  ["intermediate artifact magic, fourth ed."] =
                                              { where = { uu(13) }, looks = "a solid book" },
  ["body parts for the advanced student"]   = { where = { uu(14) }, looks = "a bone book" },
  ["my firste demon-summoning booke!"]      = { where = { uu(15) }, looks = "a cheerful yellow book" },
  ["spells of thee moste ceremonious rite of ashkente"] =
                                              { where = { uu(16) } },

  ["ye booke of polymorphe"] = {
    where = { IIL },
    notes = "Its appearance changes from time to time, like the spells inside.",
  },
  ["spelles of thee oryent"] = { where = { IIL }, looks = "a date encrusted grimoire" },

  ["thee secrets of artifyce and crafte"] = {
    where = { "Academy of Artificers library, Sto Lat" },
    looks = "an imposing bronze book",
    notes = "Take the second aisle, then the first, then the first again "
         .. "(counting exits as listed, not by their names).",
  },

  ["pracktical hedgecrafte"] = {
    where = { "Hedge Wizard Outpost northeast of Pekan Ford, the raised platform inside a tree" },
  },

  ["advanced arts and sciences of the cunning artificer"] =
    { where = { BES }, looks = "a filigreed hardcover", notes = BES_NOTE },
  ["divinational arts"] = { where = { BES }, looks = "an origami tome",      notes = BES_NOTE },
  ["heavenly arts"]     = { where = { BES }, looks = "a gemmed volume",      notes = BES_NOTE },
  ["illusionary arts"]  = { where = { BES }, looks = "a shimmering grimoire", notes = BES_NOTE },
}
