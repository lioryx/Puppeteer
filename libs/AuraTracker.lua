-- Detects casts and records the aura times in PTUnit

if not PTUtil.HasGUIDUnits() then
    return
end

local turtle = PTUtil.IsTurtleWow()
local trackedCastedAuraIDs = {
    [774] = 12,
    [8936] = turtle and 20 or 21,
    [1126] = 30 * 60,
    [21849] = 60 * 60,
    [467] = 10 * 60,
    [2893] = 8,
    [29166] = 20,
    [22812] = 15,
    [45718] = 12,
    [8921] = 18,
    [5570] = 18,
    [770] = 40,
    [16857] = 40,
    [1243] = 30 * 60,
    [14752] = 30 * 60,
    [976] = 10 * 60,
    [21562] = 60 * 60,
    [27681] = 60 * 60,
    [27683] = 20 * 60,
    [139] = 15,
    [17] = 30,
    [6788] = 15,
    [586] = 10,
    [6346] = 10 * 60,
    [45563] = 30 * 60,
    [45565] = 10 * 60,
    [45564] = 10 * 60,
    [27827] = 10,
    [552] = 20,
    [588] = 10 * 60,
    [589] = 18,
    [14914] = 10,
    [605] = 60,
    [1022] = 10,
    [498] = 8,
    [642] = 12,
    [20925] = 10,
    [51346] = 12,
    [25771] = 60,
    [6940] = 30,
    [19752] = 3 * 60,
    [19742] = (turtle and 10 or 5) * 60,
    [19740] = (turtle and 10 or 5) * 60,
    [1038] = (turtle and 10 or 5) * 60,
    [20911] = (turtle and 10 or 5) * 60,
    [20217] = (turtle and 10 or 5) * 60,
    [19977] = (turtle and 10 or 5) * 60,
    [25894] = (turtle and 30 or 15) * 60,
    [25782] = (turtle and 30 or 15) * 60,
    [25895] = (turtle and 30 or 15) * 60,
    [25899] = (turtle and 30 or 15) * 60,
    [25898] = (turtle and 30 or 15) * 60,
    [25890] = (turtle and 30 or 15) * 60,
    [546] = 10 * 60,
    [1459] = 30 * 60,
    [23028] = 60 * 60,
    [168] = 30 * 60,
    [7302] = 30 * 60,
    [6117] = 30 * 60,
    [11426] = 60,
    [1463] = 60,
    [543] = 30,
    [6143] = 30,
    [11958] = 10,
    [12042] = 20,
    [118] = 50,
    [20707] = 30 * 60,
    [5697] = 10 * 60,
    [687] = 30 * 60,
    [706] = 30 * 60,
    [2947] = 3 * 60,
    [172] = 18,
    [348] = 15,
    [980] = 24,
    [1714] = 30,
    [704] = 2 * 60,
    [5277] = 15,
    [5384] = 6 * 60,
    [19263] = 10,
    [3045] = 15,
    [1130] = 2 * 60,
    [1978] = 15,
    [3043] = 20,
    [3034] = 8,
    [6673] = 2 * 60,
    [871] = 10,
    [12975] = 20,
    [12328] = 30,
    [772] = 21,
    [12294] = 10,
    [46021] = 5,
    [46042] = 15,
    [20572] = 25,
    [746] = 8,
    [11196] = 60,
    [24546] = 15,
    [46079] = 10,
    [56500] = 10,
    [28350] = 7,
    [13583] = 2 * 60
}
local trackedCastedAuras = PTSpells.ResolveMap(trackedCastedAuraIDs)
PuppeteerSettings.TrackedCastedAuras = trackedCastedAuras

local additionalAuras = PTSpells.ResolveMap({
    [498] = {PTSpells.IDs.FORBEARANCE},
    [642] = {PTSpells.IDs.FORBEARANCE},
    [1022] = {PTSpells.IDs.FORBEARANCE},
    [746] = {PTSpells.IDs.RECENTLY_BANDAGED},
    [17] = {PTSpells.IDs.WEAKENED_SOUL}
})

local aoeAuras = PTSpells.ResolveMap({
    [21562] = 100,
    [27681] = 100,
    [27683] = 100,
    [23028] = 100,
    [21849] = 100,
    [6673] = 20
})

local aoeClassAuras = PTSpells.ResolveSet({
    25894, 25782, 25895, 25899, 25898, 25890
})

local function applyTimedAura(spellName, id, owner, units, duration)
    for _, unit in ipairs(units) do
        if PTUnit.Get(unit) then
            PTUnit.Get(unit):ApplyTimedAura(spellName, id, owner, duration or trackedCastedAuras[spellName], duration ~= nil)
        end
    end
end

local castEventFrame = CreateFrame("Frame", "PTAuraTrackingCasts")
if PTUtil.IsSuperWowPresent() then castEventFrame:RegisterEvent("UNIT_CASTEVENT") end
castEventFrame:SetScript("OnEvent", function()
    local caster, target, event, spellID, duration = arg1, arg2, arg3, arg4, arg5

    if event == "CAST" or event == "CHANNEL" then
        local spellName = SpellInfo(spellID)
        if trackedCastedAuras[spellName] then
            if target == "" then
                target = caster
            end
            local units = PTGuidRoster.GetUnits(target)
            if not units then
                return
            end
            if aoeAuras[spellName] then
                local targets = PTUtil.GetSurroundingPartyMembers(target, aoeAuras[spellName])
                for _, unit in ipairs(targets) do
                    local units = PTGuidRoster.GetAllUnits(unit)
                    applyTimedAura(spellName, spellID, caster, units)
                end
            elseif aoeClassAuras[spellName] then
                local class = PTUtil.GetClass(target)
                local targets = PTUtil.GetSurroundingRaidMembers(target, 100)
                for _, unit in ipairs(targets) do
                    if PTUtil.GetClass(unit) == class then
                        local units = PTGuidRoster.GetAllUnits(unit)
                        applyTimedAura(spellName, spellID, caster, units)
                    end
                end
            else
                applyTimedAura(spellName, spellID, caster, units)
            end

            if additionalAuras[spellName] then
                for _, auraId in ipairs(additionalAuras[spellName]) do
                    local auraName = PTSpells.GetName(auraId)
                    if auraName then
                        applyTimedAura(auraName, auraId, caster, units)
                    end
                end
            end
        end
    end
end)

local nampowerAuraFrame = CreateFrame("Frame", "PTNampowerAuras")
nampowerAuraFrame:RegisterEvent("AURA_CAST_ON_SELF")
nampowerAuraFrame:RegisterEvent("AURA_CAST_ON_OTHER")
nampowerAuraFrame:SetScript("OnEvent", function()
    local spellID, caster, target, _, _, _, _, duration = arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8
    if not caster or not target then
        return
    end
    if duration <= 0 then
        return
    end
    local spellName = PTSpells.GetName(spellID)
    if spellName then
        applyTimedAura(spellName, spellID, caster, {target}, duration / 1000)
    end
end)

local inspirationTracker = CreateFrame("Frame", "PTInspirationTracker")
inspirationTracker:RegisterEvent("SPELL_HEAL_BY_SELF")
inspirationTracker:RegisterEvent("SPELL_HEAL_BY_OTHER")
local inspirationProcSpells = PTSpells.ResolveSet({
    PTSpells.IDs.HEAL,
    PTSpells.IDs.GREATER_HEAL,
    PTSpells.IDs.FLASH_HEAL,
    PTSpells.IDs.PRAYER_OF_HEALING
})
local inspirationName = PTSpells.GetName(PTSpells.IDs.INSPIRATION)
inspirationTracker:SetScript("OnEvent", function()
    local target, caster, spellID, amount, crit, periodic = arg1, arg2, arg3, arg4, arg5, arg6

    local spellName = PTSpells.GetName(spellID)

    if crit == 1 and spellName and inspirationProcSpells[spellName] then
        if PTUnit.Get(target) then
            PTUnit.Get(target):ApplyTimedAura(inspirationName or spellName, PTSpells.IDs.INSPIRATION, caster, 15, true)
        end
    end
end)