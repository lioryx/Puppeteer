-- Mandatory Nampower v3.0+ spell DBC resolution layer.
-- Loaded directly after libs/ClientAPI.lua (before UnitProxy, Util, and Locale)
-- so every module can resolve canonical SpellIDs at file load time.

PTSpells = {}

local spells = PTSpells
local root = getfenv(0)

spells.MIN_NAMPOWER_MAJOR = 3
spells.NAMPOWER_URL = "https://gitea.com/avitasia/nampower"

local powerTypeMap = {
    [0] = "mana",
    [1] = "rage",
    [2] = "focus",
    [3] = "energy"
}

-- Shared canonical SpellIDs referenced across multiple modules.
-- Vanilla 1.12.1 Rank 1 IDs (plus known exact-match IDs).
spells.IDs = {
    AUTO_SHOT = 75,
    HEAL = 2054,
    LESSER_HEAL = 2050,
    GREATER_HEAL = 2060,
    GREATER_HEAL_HOT = 22009, -- Priest T2 8pc Renew proc
    FLASH_HEAL = 2061,
    PRAYER_OF_HEALING = 596,
    RENEW = 139,
    POWER_WORD_SHIELD = 17,
    POWER_WORD_FORTITUDE = 1243,
    DIVINE_SPIRIT = 14752,
    SHADOW_PROTECTION = 976,
    DISPEL_MAGIC = 527,
    CURE_DISEASE_PRIEST = 528,
    ABOLISH_DISEASE = 552,
    RESURRECTION = 2006,
    SPIRIT_OF_REDEMPTION = 27827,
    WEAKENED_SOUL = 6788,
    INSPIRATION = 15359,

    REJUVENATION = 774,
    REGROWTH = 8936,
    HEALING_TOUCH = 5185,
    SWIFTMEND = 18562,
    MARK_OF_THE_WILD = 1126,
    THORNS = 467,
    REMOVE_CURSE = 2782,
    CURE_POISON_DRUID = 8946,
    ABOLISH_POISON = 2893,
    REBIRTH = 20484,

    FLASH_OF_LIGHT = 19750,
    HOLY_LIGHT = 635,
    BLESSING_OF_MIGHT = 19740,
    BLESSING_OF_WISDOM = 19742,
    BLESSING_OF_SALVATION = 1038,
    BLESSING_OF_KINGS = 20217,
    BLESSING_OF_PROTECTION = 1022,
    BLESSING_OF_SACRIFICE = 6940,
    BLESSING_OF_FREEDOM = 1044,
    PURIFY = 1152,
    CLEANSE = 4987,
    REDEMPTION = 7328,
    FORBEARANCE = 25771,

    HEALING_WAVE = 331,
    LESSER_HEALING_WAVE = 8004,
    CHAIN_HEAL = 1064,
    CURE_POISON_SHAMAN = 526,
    CURE_DISEASE_SHAMAN = 2870,
    ANCESTRAL_SPIRIT = 2008,

    REMOVE_LESSER_CURSE = 475,
    POLYMORPH = 118,

    FEIGN_DEATH = 5384,
    MEND_PET = 136,

    SHACKLE_UNDEAD = 9484,
    MIND_CONTROL = 605,
    FEAR = 5782,
    SOULSTONE_RESURRECTION = 20707,
    RECENTLY_BANDAGED = 11196,

    -- Turtle WoW custom IDs (safely skipped on non-Turtle Spell.dbc)
    PROCLAIM_CHAMPION = 45562,
    REVIVE_CHAMPION = 45567,
    HOLY_CHAMPION = 45568
}

local nameCache = {}
local infoCache = {}

spells.Catalog = {}

function spells.ClearCache()
    for k in pairs(nameCache) do nameCache[k] = nil end
    for k in pairs(infoCache) do infoCache[k] = nil end
end

function spells.CheckNampower()
    if type(root.GetNampowerVersion) ~= "function" then
        return false, "Nampower v3.0+ is required, but Nampower was not detected."
    end
    local major, minor, patch = root.GetNampowerVersion()
    if type(major) ~= "number" or major < spells.MIN_NAMPOWER_MAJOR then
        local ver = tostring(major or 0).."."..tostring(minor or 0).."."..tostring(patch or 0)
        return false, "Nampower v3.0+ is required, but found v"..ver.."."
    end
    if type(root.GetSpellRecField) ~= "function"
        or type(root.GetSpellIdForName) ~= "function"
        or type(root.GetSpellSlotTypeIdForName) ~= "function" then
        return false, "Nampower v3.0+ spell DBC functions are unavailable."
    end
    return true, nil
end

function spells.GetName(spellId)
    if type(spellId) ~= "number" then
        return nil
    end
    local cached = nameCache[spellId]
    if cached ~= nil then
        return cached or nil
    end

    local name
    if type(root.GetSpellRecField) == "function" then
        local ok, value = pcall(root.GetSpellRecField, spellId, "name")
        if ok and type(value) == "string" and value ~= "" then
            name = value
        end
    end
    if not name and type(root.GetSpellNameAndRankForId) == "function" then
        local ok, value = pcall(root.GetSpellNameAndRankForId, spellId)
        if ok and type(value) == "string" and value ~= "" then
            name = value
        end
    end
    if not name and root.PTClientAPI and type(root.PTClientAPI.SpellInfo) == "function" then
        local ok, value = pcall(root.PTClientAPI.SpellInfo, spellId)
        if ok and type(value) == "string" and value ~= "" then
            name = value
        end
    end

    nameCache[spellId] = name or false
    return name
end

function spells.IsReady()
    local ok = spells.CheckNampower()
    if not ok then
        return false
    end
    return spells.GetName(spells.IDs.POWER_WORD_SHIELD) ~= nil
end

function spells.GetMissingReason()
    local ok, reason = spells.CheckNampower()
    if not ok then
        return reason
    end
    if spells.GetName(spells.IDs.POWER_WORD_SHIELD) == nil then
        return "Nampower Spell.dbc lookup failed for baseline spell ID 17."
    end
    return nil
end

function spells.GetInfo(spellId)
    if type(spellId) ~= "number" then
        return nil, nil, nil
    end
    local cached = infoCache[spellId]
    if cached ~= nil then
        if cached == false then
            return nil, nil, nil
        end
        return cached.name, cached.rank, cached.icon
    end

    local name = spells.GetName(spellId)
    local rank, icon

    if type(root.GetSpellRecField) == "function" then
        local ok, value = pcall(root.GetSpellRecField, spellId, "rank")
        if ok and type(value) == "string" then
            rank = value
        end
    end

    if root.PTClientAPI and type(root.PTClientAPI.SpellInfo) == "function" then
        local ok, apiName, apiRank, apiIcon = pcall(root.PTClientAPI.SpellInfo, spellId)
        if ok then
            if not name and type(apiName) == "string" and apiName ~= "" then
                name = apiName
            end
            if (not rank or rank == "") and type(apiRank) == "string" then
                rank = apiRank
            end
            if apiIcon then
                icon = apiIcon
            end
        end
    end

    if not icon and type(root.GetSpellRecField) == "function" and type(root.GetSpellIconTexture) == "function" then
        local okId, iconId = pcall(root.GetSpellRecField, spellId, "spellIconID")
        if okId and type(iconId) == "number" and iconId > 0 then
            local okTex, tex = pcall(root.GetSpellIconTexture, iconId)
            if okTex and tex then
                icon = tex
            end
        end
    end

    if not name then
        infoCache[spellId] = false
        return nil, nil, nil
    end

    infoCache[spellId] = { name = name, rank = rank or "", icon = icon }
    return name, rank or "", icon
end

function spells.GetResourceCost(spellNameOrId)
    local spellId
    if type(spellNameOrId) == "number" then
        spellId = spellNameOrId
    elseif type(spellNameOrId) == "string" and spellNameOrId ~= "" and type(root.GetSpellIdForName) == "function" then
        local ok, id = pcall(root.GetSpellIdForName, spellNameOrId)
        if ok then
            spellId = id
        end
    end
    if not spellId or spellId == 0 or type(root.GetSpellRecField) ~= "function" then
        return "unknown", nil
    end
    local okCost, cost = pcall(root.GetSpellRecField, spellId, "manaCost")
    local okType, powerType = pcall(root.GetSpellRecField, spellId, "powerType")
    if not okCost or cost == nil then
        return "unknown", nil
    end
    if okType and powerType == 1 then
        cost = cost / 10
    end
    return cost, okType and powerTypeMap[powerType] or nil
end

function spells.IsSpellKnown(spellIdOrName)
    local name = spells.ResolveNameOrString(spellIdOrName)
    if not name or type(root.GetSpellSlotTypeIdForName) ~= "function" then
        return false, nil, nil, nil
    end
    local ok, slot, bookType, spellId = pcall(root.GetSpellSlotTypeIdForName, name)
    if not ok or not bookType or bookType == "unknown" then
        return false, nil, bookType, nil
    end
    return true, slot, bookType, spellId
end

function spells.ResolveNameOrString(value)
    if type(value) == "number" then
        return spells.GetName(value)
    end
    if type(value) == "string" and value ~= "" then
        return value
    end
    return nil
end

function spells.ResolveArray(spellIds, out)
    out = out or {}
    local seen = {}
    for _, existing in ipairs(out) do
        seen[existing] = true
    end
    for _, id in ipairs(spellIds) do
        local name = spells.GetName(id)
        if name and not seen[name] then
            seen[name] = true
            table.insert(out, name)
        end
    end
    return out
end

function spells.ResolveSet(spellIds, value, out)
    out = out or {}
    if value == nil then
        value = true
    end
    for _, id in ipairs(spellIds) do
        local name = spells.GetName(id)
        if name then
            out[name] = value
        end
    end
    return out
end

function spells.ResolveMap(idToValue, out)
    out = out or {}
    for id, val in pairs(idToValue) do
        local name = spells.GetName(id)
        if name then
            out[name] = val
        end
    end
    return out
end

function spells.ResolveClassMap(classToId, out)
    out = out or {}
    for class, id in pairs(classToId) do
        local name = spells.GetName(id)
        if name then
            out[class] = name
        end
    end
    return out
end

function spells.RegisterCatalog(groupName, spellIds)
    spells.Catalog[groupName] = spellIds
end

function spells.AuditCatalog()
    local total, resolved = 0, 0
    local missing = {}
    for groupName, ids in pairs(spells.Catalog) do
        for _, id in ipairs(ids) do
            total = total + 1
            if spells.GetName(id) then
                resolved = resolved + 1
            else
                table.insert(missing, { group = groupName, id = id })
            end
        end
    end
    return total, resolved, missing
end

-- Phase 0 helper: scan client Spell.dbc for a set of target spell names
-- lookupMap: { [localizedOrEnglishName] = canonicalEnglishKey }
function spells.DumpIDsForNames(lookupMap, maxId)
    if type(root.GetSpellRecField) ~= "function" then
        return nil, "GetSpellRecField is unavailable (Nampower v3.0+ required)"
    end
    maxId = maxId or 65535
    local found = {}
    local counts = {}
    for id = 1, maxId do
        local name = root.GetSpellRecField(id, "name")
        if name and name ~= "" then
            local canonical = lookupMap[name]
            if canonical then
                local bucket = found[canonical]
                if not bucket then
                    bucket = {}
                    found[canonical] = bucket
                    counts[canonical] = 0
                end
                if counts[canonical] < 12 then
                    counts[canonical] = counts[canonical] + 1
                    local rank = root.GetSpellRecField(id, "rank")
                    if rank and rank ~= "" then
                        table.insert(bucket, id.." ("..rank..")")
                    else
                        table.insert(bucket, id)
                    end
                end
            end
        end
    end

    local missing = {}
    local seenCanonical = {}
    for _, canonical in pairs(lookupMap) do
        if not seenCanonical[canonical] then
            seenCanonical[canonical] = true
            if not found[canonical] then
                table.insert(missing, canonical)
            end
        end
    end
    table.sort(missing)
    return { found = found, missing = missing, maxId = maxId, locale = root.GetLocale and root.GetLocale() or "unknown" }, nil
end
