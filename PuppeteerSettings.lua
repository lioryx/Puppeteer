PuppeteerSettings = {}
PTUtil.SetEnvironment(PuppeteerSettings)

local _G = getfenv(0)
local util = PTUtil
local T = PTLocale.T

local _, playerClass = UnitClass("player")

local defaultButtonNames = {
    ["LeftButton"] = "Left",
    ["MiddleButton"] = "Middle",
    ["RightButton"] = "Right",
    ["Button5"] = "Forward",
    ["Button4"] = "Back",
    ["MOUSEWHEELUP"] = "Wheel Up",
    ["MOUSEWHEELDOWN"] = "Wheel Down"
}

local defaultButtonNameAliases = {
    ["LeftButton"] = {"Left", "左"},
    ["RightButton"] = {"Right", "右"},
    ["MiddleButton"] = {"Middle"},
    ["Button5"] = {"Forward"},
    ["Button4"] = {"Back"},
    ["MOUSEWHEELUP"] = {"Wheel Up"},
    ["MOUSEWHEELDOWN"] = {"Wheel Down"}
}

local function getDefaultButtonName(button)
    return PTLocale.TranslateKey("ButtonName."..button, defaultButtonNames[button] or button)
end

local function localizeDefaultButtonNames(buttonInfo)
    for button, defaultName in pairs(defaultButtonNames) do
        local info = buttonInfo and buttonInfo[button]
        if info then
            local shouldLocalize = not info.Name or info.Name == defaultName
            if not shouldLocalize and defaultButtonNameAliases[button] then
                for _, alias in ipairs(defaultButtonNameAliases[button]) do
                    if info.Name == alias then
                        shouldLocalize = true
                        break
                    end
                end
            end
            if shouldLocalize then
                info.Name = getDefaultButtonName(button)
            end
        end
    end
end

local debuffTypeCureSpellIDs = {
    ["PALADIN"] = {
        [PTSpells.IDs.PURIFY] = {"Poison", "Disease"},
        [PTSpells.IDs.CLEANSE] = {"Poison", "Disease", "Magic"}
    },
    ["PRIEST"] = {
        [PTSpells.IDs.CURE_DISEASE_PRIEST] = {"Disease"},
        [PTSpells.IDs.ABOLISH_DISEASE] = {"Disease"},
        [PTSpells.IDs.DISPEL_MAGIC] = {"Magic"}
    },
    ["DRUID"] = {
        [PTSpells.IDs.CURE_POISON_DRUID] = {"Poison"},
        [PTSpells.IDs.ABOLISH_POISON] = {"Poison"},
        [PTSpells.IDs.REMOVE_CURSE] = {"Curse"}
    },
    ["SHAMAN"] = {
        [PTSpells.IDs.CURE_POISON_SHAMAN] = {"Poison"},
        [PTSpells.IDs.CURE_DISEASE_SHAMAN] = {"Disease"}
    },
    ["MAGE"] = {
        [PTSpells.IDs.REMOVE_LESSER_CURSE] = {"Curse"}
    }
}
function UpdateTrackedDebuffTypes()
    local trackedDebuffTypes = {}
    local classSpells = debuffTypeCureSpellIDs[playerClass]
    if classSpells then
        for spellId, types in pairs(classSpells) do
            if PTSpells.IsSpellKnown(spellId) then
                for _, debuffType in ipairs(types) do
                    trackedDebuffTypes[debuffType] = 1
                end
            end
        end
    end
    TrackedDebuffTypesSet = trackedDebuffTypes
    TrackedDebuffTypes = util.ToArray(trackedDebuffTypes)
end

function LetsCrashOut()
    local dialog
    dialog = PTGuiLib.Get("simple_dialog", UIParent)
        :SetPoint("CENTER")
        :SetTitle("Puppeteer")
        :SetText("You are using a newer settings version with an older version of Puppeteer! Either update the addon or "..
            "manually delete its data.")
        :AddButton("Okay", function()
            dialog:Dispose()
        end)
    Puppeteer.UnregisterEventHandlers()
    SeeYaImCrashingOut() -- im crashing out
end

function ShowMissingNampowerDialog(reason)
    local msg = (reason or "Nampower v3.0+ is required.").."\n\n"..PTSpells.NAMPOWER_URL
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage(util.Colorize("[Puppeteer] ", 1, 0.4, 0.4)..util.Colorize(msg, 1, 0.3, 0.3))
    end
    if PTGuiLib and UIParent then
        local dialog
        dialog = PTGuiLib.Get("simple_dialog", UIParent)
            :SetPoint("CENTER")
            :SetTitle("Puppeteer - Nampower Required")
            :SetText(msg)
            :AddButton("Okay", function()
                dialog:Dispose()
            end)
    end
    if Puppeteer and Puppeteer.UnregisterEventHandlers then
        Puppeteer.UnregisterEventHandlers()
    end
end

function SetDefaults()
    if not PTOptions then
        _G.PTOptions = {}
    end

    if not PTGlobalOptions then
        _G.PTGlobalOptions = {}
    end
    
    local OPTIONS_VERSION = 4

    if PTOptions.OptionsVersion and (PTOptions.OptionsVersion > OPTIONS_VERSION) then
        LetsCrashOut()
    end

    if PTGlobalOptions.OptionsVersion and (PTGlobalOptions.OptionsVersion > OPTIONS_VERSION) then
        LetsCrashOut()
    end

    local isHealer = util.IsHealerClass("player")
    local isManaUser = util.ClassPowerTypes[util.GetClass("player")] == "mana"
    do
        local defaults = {
            ["ShowTargets"] = {
                ["Friendly"] = isHealer,
                ["Hostile"] = false
            },
            ["AlwaysShowTargetFrame"] = false,
            ["TargetWhileCasting"] = false,
            ["TargetAfterCasting"] = false,
            ["FrameDrag"] = {
                ["MoveAll"] = false,
                ["AltMoveKey"] = "Shift"
            },
            ["DisablePartyFrames"] = {
                ["InParty"] = false,
                ["InRaid"] = false
            },
            ["SpellsTooltip"] = {
                ["Enabled"] = isHealer,
                ["AttachTo"] = "Button", -- "Button", "Frame", "Group", "Screen"
                ["OffsetX"] = 0,
                ["OffsetY"] = 0,
                ["Anchor"] = "Top Right", -- "Top Left", "Top Right", "Bottom Left", "Bottom Right"
                ["ShowManaCost"] = false,
                ["ShowManaPercentCost"] = true,
                ["HideCastsAbove"] = 3,
                ["CriticalCastsLevel"] = 3,
                ["AbbreviatedKeys"] = false,
                ["ColoredKeys"] = true,
                ["ShowPowerBar"] = true,
                ["ShowPowerAs"] = isManaUser and "Power %" or "Power", -- "Power", "Power/Max Power", "Power %"
                ["ShowItemCount"] = false
            },
            ["ShowAuraTimesAt"] = {
                ["Short"] = 5, -- <1 min
                ["Medium"] = 10, -- <=2 min
                ["Long"] = 60 * 2 -- >2 min
            },
            ["Tracking"] = {
                ["EvaluateInterval"] = 1.25, -- How often everyone is fully scanned to determine if they should be closely tracked
                ["DistanceUpdateInterval"] = 0.1, -- How often distance tracked units are updated
                ["SightUpdateInterval"] = 0.1, -- How often sight tracked units are updated
                ["MinDistanceTracking"] = 0, -- The minimum distance to start closely tracking distance
                ["MaxDistanceTracking"] = 80, -- The maxmimum distance to start closely tracking distance
                ["MaxSightTracking"] = 80 -- The maximum distance to closely track sight
            },
            ["CastWhen"] = "Mouse Up", -- Mouse Up, Mouse Down
            ["CastWhenKey"] = "Key Up", -- Key Up, Key Down
            ["AutoResurrect"] = util.ResurrectionSpells[util.GetClass("player")] ~= nil,
            ["UseHealPredictions"] = true,
            ["PVPFlagProtection"] = true,
            ["SetMouseover"] = true,
            ["LFTAutoRole"] = true, -- Turtle WoW
            ["TestUI"] = false,
            ["Hidden"] = false,
            ["HideWhileSolo"] = false,
            ["OutOfRangeArrow"] = true,
            ["MinimapButton"] = {
                ["Enabled"] = true,
                ["Position"] = 225
            },
            ["ChosenProfiles"] = {
                ["Party"] = PTProfileManager.DEFAULT_PROFILE_NAME,
                ["Pets"] = PTProfileManager.DEFAULT_PROFILE_NAME,
                ["Raid"] = "Small",
                ["Raid Pets"] = "Small",
                ["Target"] = "Long",
                ["Raid Mark"] = "Small",
                ["Focus"] = PTProfileManager.DEFAULT_PROFILE_NAME,
                ["Enemy"] = "Enemy"
            },
            ["StyleOverrides"] = {},
            ["FrameOptions"] = {},
            ["Scripts"] = {
                ["OnLoad"] = "",
                ["OnPostLoad"] = ""
            },
            ["Experiments"] = {
                ["Enemy"] = false,
                ["CastIcons"] = false
            },
            ["OptionsVersion"] = OPTIONS_VERSION
        }
        local specialDefaults = {
            ["Buttons"] = {
                "LeftButton",
                "MiddleButton",
                "RightButton",
                "Button5",
                "Button4",
                "MOUSEWHEELUP",
                "MOUSEWHEELDOWN"
            },
            ["ButtonInfo"] = {
                ["LeftButton"] = {
                    ["Name"] = getDefaultButtonName("LeftButton"),
                    ["ShowUnbound"] = true
                },
                ["MiddleButton"] = {
                    ["Name"] = getDefaultButtonName("MiddleButton"),
                    ["ShowUnbound"] = true
                },
                ["RightButton"] = {
                    ["Name"] = getDefaultButtonName("RightButton"),
                    ["ShowUnbound"] = true
                },
                ["Button5"] = {
                    ["Name"] = getDefaultButtonName("Button5"),
                    ["ShowUnbound"] = true
                },
                ["Button4"] = {
                    ["Name"] = getDefaultButtonName("Button4"),
                    ["ShowUnbound"] = true
                },
                ["MOUSEWHEELUP"] = {
                    ["Name"] = getDefaultButtonName("MOUSEWHEELUP"),
                    ["ShowUnbound"] = false
                },
                ["MOUSEWHEELDOWN"] = {
                    ["Name"] = getDefaultButtonName("MOUSEWHEELDOWN"),
                    ["ShowUnbound"] = false
                },
            }
        }

        if PTOptions.OptionsVersion and PTOptions.OptionsVersion < OPTIONS_VERSION then
            local optionsUpgrades = {
                {
                    version = 2,
                    upgrade = function(self, options)
                        local upgraded = util.CloneTable(options, true)
                        if options["ShowSpellsTooltip"] ~= nil then
                            if not options["SpellsTooltip"] then
                                upgraded["SpellsTooltip"] = {}
                            end
                            upgraded["SpellsTooltip"]["Enabled"] = options["ShowSpellsTooltip"]
                            upgraded["ShowSpellsTooltip"] = nil
                        end
                        if options["ChosenProfiles"] ~= nil then
                            local groupNames = {"Party", "Pets", "Raid", "Raid Pets", "Target"}
                            local changedProfileNames = {
                                ["Compact"] = "Default",
                                ["Compact (Small)"] = "Small",
                                ["Compact (Short Bar)"] = "Default (Short Bar)"
                            }
                            for _, name in ipairs(groupNames) do
                                local currentlySelected = options["ChosenProfiles"][name]
                                if changedProfileNames[currentlySelected] then
                                    upgraded["ChosenProfiles"][name] = changedProfileNames[currentlySelected]
                                end
                            end
                        end
                        upgraded["OptionsVersion"] = self.version
                        return upgraded
                    end,
                    shouldUpgrade = function(self, options)
                        return options.OptionsVersion < self.version
                    end
                },
                { -- HealersMate -> Puppeteer 1.0.0
                    version = 3,
                    upgrade = function(self, options)
                        local upgraded = util.CloneTable(options, true)
                        if options["AutoTarget"] then
                            upgraded["TargetWhileCasting"] = true
                            upgraded["TargetAfterCasting"] = true
                        end
                        if options["Scripts"] then
                            local guard = "-- Auto-generated guard to prevent errors in new addon version, remove if you're sure "..
                                "your script won't produce errors\nif true then return end\n\n"
                            if options["Scripts"]["OnLoad"] ~= nil and options["Scripts"]["OnLoad"] ~= "" then
                                upgraded["Scripts"]["OnLoad"] = guard..options["Scripts"]["OnLoad"]
                            end
                            if options["Scripts"]["OnPostLoad"] ~= nil and options["Scripts"]["OnPostLoad"] ~= "" then
                                upgraded["Scripts"]["OnPostLoad"] = guard..options["Scripts"]["OnPostLoad"]
                            end
                        end
                        upgraded["OptionsVersion"] = self.version
                        return upgraded
                    end,
                    shouldUpgrade = function(self, options)
                        return options.OptionsVersion < self.version
                    end
                },
                { -- Puppeteer 1.0.5 -> 1.1.0
                    version = 4,
                    upgrade = function(self, options)
                        local upgraded = util.CloneTable(options, true)
                        if options["Tracking"] then
                            if options["Tracking"]["MinDistanceTracking"] == 20 then
                                upgraded["Tracking"]["MinDistanceTracking"] = 0
                            end
                            if options["Tracking"]["MaxDistanceTracking"] == 60 then
                                upgraded["Tracking"]["MaxDistanceTracking"] = 80
                            end
                        end
                        if options["ChosenProfiles"] and not options["ChosenProfiles"]["Enemy"] then
                            upgraded["ChosenProfiles"]["Enemy"] = "Enemy"
                        end
                        if options["ChosenProfiles"] and not options["ChosenProfiles"]["Raid Mark"] then
                            upgraded["ChosenProfiles"]["Raid Mark"] = "Small"
                        end
                        upgraded["OptionsVersion"] = self.version
                        return upgraded
                    end,
                    shouldUpgrade = function(self, options)
                        return options.OptionsVersion < self.version
                    end
                }
            }
            for _, upgrade in ipairs(optionsUpgrades) do
                if upgrade:shouldUpgrade(PTOptions) then
                    local prevVersion = PTOptions.OptionsVersion
                    _G.PTOptions = upgrade:upgrade(PTOptions)
                    Puppeteer.Info(string.format(T("Upgraded options from version %s to %s"), prevVersion, upgrade.version))
                end
            end
        end

        ApplyDefaults(PTOptions, defaults)
        -- Special defaults
        if not PTOptions["Buttons"] then
            PTOptions["Buttons"] = util.CloneTable(specialDefaults["Buttons"])
        end
        if not PTOptions["ButtonInfo"] then
            PTOptions["ButtonInfo"] = util.CloneTable(specialDefaults["ButtonInfo"])
        else
            localizeDefaultButtonNames(PTOptions["ButtonInfo"])
        end
    end

    do
        local defaults = {
            ["ShowLoadMessage"] = true,
            ["Experiments"] = {
                ["AutoRole"] = false
            },
            ["OptionsVersion"] = OPTIONS_VERSION
        }
        ApplyDefaults(PTGlobalOptions, defaults)
    end
end

function ApplyDefaults(t, defaults)
    for field, value in pairs(defaults) do
        if type(value) == "table" then
            t[field] = t[field] or {}
            ApplyDefaults(t[field], value)
        elseif t[field] == nil then
            t[field] = value
        end
    end
end

function TraverseOptions(location)
    local path = util.SplitString(location, ".")
    local currentTable = PTOptions
    if path[1] == "Global" then
        currentTable = PTGlobalOptions
        table.remove(path, 1)
    end
    for i = 1, table.getn(path) - 1 do
        currentTable = currentTable[path[i]]
    end
    return currentTable, path[table.getn(path)]
end

function GetOption(location)
    local optionTable, location = TraverseOptions(location)
    return optionTable[location]
end

function SetOption(location, value)
    local optionTable, location = TraverseOptions(location)
    optionTable[location] = value
end

local DefaultTrackedHealingBuffIDs = {
    1008, 604, 23759, 52964
}
local DefaultTrackedHealingDebuffIDs = {
    12294, 13218, 13583, 7068, 25646, 19716, 28776, 20572, 29184, 23169,
    57084, 57056, 52791, 52812
}
local DefaultTrackedBuffIDs = {
    1022, 498, 642, 19752, 51346, 6940,
    10060, 52962, 27827, 14751, 552, 17, 605,
    871, 1719, 12975,
    5277, 1856,
    19263, 5384, 136,
    740, 22842, 26296, 22812, 45718, 29166, 2893,
    20707, 7812, 1949, 755,
    11958, 12051, 11426, 1463,
    46021, 46042, 20577,
    746, 433, 430, 3169, 24364, 26467, 24546
}
local DefaultClassTrackedBuffIDs = {
    ["PALADIN"] = {
        19742, 19740, 1038, 20911, 20217, 19977,
        25894, 25782, 25895, 25899, 25898, 25890,
        50931, 1044, 20127, 20925
    },
    ["PRIEST"] = {
        21562, 1243, 27681, 14752, 27683, 976,
        724, 45568, 45563, 45565, 45564, 6346,
        588, 139, 2060, 27873, 14892, 586, 21853, 15270, 20210
    },
    ["WARRIOR"] = {6673},
    ["DRUID"] = {21849, 1126, 467, 774, 8936, 1850, 52347},
    ["SHAMAN"] = {546, 29206, 16177},
    ["MAGE"] = {23028, 1459, 168, 7302, 6117, 543, 6143, 12042},
    ["WARLOCK"] = {706, 687, 5697, 6229, 2947, 17767},
    ["HUNTER"] = {3045, 6150, 45976, 13159, 20043, 19574, 1539}
}
local DefaultTrackedDebuffIDs = {
    25771, 853,
    15487, 605, 8122,
    2094, 6770, 1833,
    12328, 16508,
    17056, 339,
    122, 118,
    5782, 6358, 1098,
    11196, 24360, 15822, 15007, 8326, 6533,
    3589, 13608, 15474, 22744, 9591,
    6982, 45997, 23918, 11641, 11836, 11020, 5484,
    20475, 19365, 19367, 18431, 14100, 24673, 19386,
    23170, 23401, 23340,
    21099, 6789, 57062, 57096, 57083, 57100,
    24839, 46079, 56500, 45858,
    52797, 3609, 33046, 49042, 23861, 34766, 34774, 34772, 37080, 12021,
    29636, 22997,
    29184, 27808, 28350, 28622, 28431, 28542, 20253,
    51079, 51078, 24322, 52386, 52381, 51175, 51181
}
local DefaultClassTrackedDebuffIDs = {
    ["PRIEST"] = {6788, 52961}
}
local DefaultImportantDebuffIDs = {
    20475, 22997, 28622, 27808, 28431, 52797, 33046, 24322, 51175
}
local DefaultIgnoredDispellableDebuffIDs = {
    116, 11131, 24360, 15822, 56508, 56512, 56516, 8056, 41694, 40004
}

PTSpells.RegisterCatalog("TrackedHealingBuffs", DefaultTrackedHealingBuffIDs)
PTSpells.RegisterCatalog("TrackedHealingDebuffs", DefaultTrackedHealingDebuffIDs)
PTSpells.RegisterCatalog("TrackedBuffs", DefaultTrackedBuffIDs)
PTSpells.RegisterCatalog("TrackedDebuffs", DefaultTrackedDebuffIDs)
PTSpells.RegisterCatalog("ImportantDebuffs", DefaultImportantDebuffIDs)
PTSpells.RegisterCatalog("IgnoredDispellableDebuffs", DefaultIgnoredDispellableDebuffIDs)

DefaultTrackedHealingBuffs = PTSpells.ResolveArray(DefaultTrackedHealingBuffIDs)
DefaultTrackedHealingDebuffs = PTSpells.ResolveArray(DefaultTrackedHealingDebuffIDs)
DefaultTrackedBuffs = PTSpells.ResolveArray(DefaultTrackedBuffIDs)
DefaultClassTrackedBuffs = {}
for class, ids in pairs(DefaultClassTrackedBuffIDs) do
    PTSpells.RegisterCatalog("ClassBuffs."..class, ids)
    DefaultClassTrackedBuffs[class] = PTSpells.ResolveArray(ids)
end
DefaultTrackedDebuffs = PTSpells.ResolveArray(DefaultTrackedDebuffIDs)
DefaultClassTrackedDebuffs = {}
for class, ids in pairs(DefaultClassTrackedDebuffIDs) do
    PTSpells.RegisterCatalog("ClassDebuffs."..class, ids)
    DefaultClassTrackedDebuffs[class] = PTSpells.ResolveArray(ids)
end
DefaultImportantDebuffs = PTSpells.ResolveArray(DefaultImportantDebuffIDs)
DefaultIgnoredDispellableDebuffs = PTSpells.ResolveArray(DefaultIgnoredDispellableDebuffIDs)

-- The baked aura sets
TrackedBuffs = {}
TrackedDebuffs = {}
TrackedDebuffTypes = {}
ImportantDebuffs = {}
IgnoredDispellableDebuffs = {}
TrackedHealingBuffs = {}
TrackedHealingDebuffs = {}

function BakeTrackedAuras()
    util.ClearTable(TrackedBuffs)
    util.ClearTable(TrackedDebuffs)
    util.ClearTable(TrackedHealingBuffs)
    util.ClearTable(TrackedHealingDebuffs)
    util.ClearTable(ImportantDebuffs)
    util.ClearTable(IgnoredDispellableDebuffs)

    local trackedBuffsArray = {}
    if DefaultClassTrackedBuffs[playerClass] then
        util.AppendArrayElements(trackedBuffsArray, DefaultClassTrackedBuffs[playerClass])
    end
    util.AppendArrayElements(trackedBuffsArray, DefaultTrackedHealingBuffs)
    util.AppendArrayElements(trackedBuffsArray, DefaultTrackedBuffs)
    util.ToSet(trackedBuffsArray, true, TrackedBuffs)

    local trackedDebuffsArray = {}
    if DefaultClassTrackedDebuffs[playerClass] then
        util.AppendArrayElements(trackedDebuffsArray, DefaultClassTrackedDebuffs[playerClass])
    end
    util.AppendArrayElements(trackedDebuffsArray, DefaultTrackedHealingDebuffs)
    util.AppendArrayElements(trackedDebuffsArray, DefaultTrackedDebuffs)
    util.ToSet(trackedDebuffsArray, true, TrackedDebuffs)

    util.ToSet(DefaultTrackedHealingBuffs, false, TrackedHealingBuffs)
    util.ToSet(DefaultTrackedHealingDebuffs, false, TrackedHealingDebuffs)

    util.ToSet(DefaultImportantDebuffs, false, ImportantDebuffs)
    util.ToSet(DefaultIgnoredDispellableDebuffs, false, IgnoredDispellableDebuffs)
end

BakeTrackedAuras()

function AddTrackedBuffs(...)
    for _, buff in ipairs(arg) do
        local resolved = PTSpells.ResolveNameOrString(buff)
        if resolved then
            table.insert(DefaultTrackedBuffs, resolved)
        end
    end
    BakeTrackedAuras()
end

function RemoveTrackedBuffs(...)
    for _, buff in ipairs(arg) do
        local resolved = PTSpells.ResolveNameOrString(buff)
        if resolved then
            util.RemoveElement(DefaultTrackedBuffs, resolved)
            util.RemoveElement(DefaultClassTrackedBuffs[playerClass], resolved)
        end
    end
    BakeTrackedAuras()
end

function AddTrackedDebuffs(...)
    for _, debuff in ipairs(arg) do
        local resolved = PTSpells.ResolveNameOrString(debuff)
        if resolved then
            table.insert(DefaultTrackedDebuffs, resolved)
        end
    end
    BakeTrackedAuras()
end

function RemoveTrackedDebuffs(...)
    for _, debuff in ipairs(arg) do
        local resolved = PTSpells.ResolveNameOrString(debuff)
        if resolved then
            util.RemoveElement(DefaultTrackedDebuffs, resolved)
            util.RemoveElement(DefaultClassTrackedDebuffs[playerClass], resolved)
        end
    end
    BakeTrackedAuras()
end

DebuffTypeColors = {
    ["Magic"] = {0.24, 0.58, 0.96},
    ["Curse"] = {0.64, 0.34, 0.92},
    ["Disease"] = {0.74, 0.54, 0.24},
    ["Poison"] = {0.26, 0.76, 0.34}
}

function GetSelectedProfileName(frame)
    local selected = PTOptions.ChosenProfiles[frame]
    if not PTProfileManager.GetProfile(selected) then
        selected = "Default"
    end
    return selected
end

function GetSelectedProfile(frame)
    return PTProfileManager.GetProfile(GetSelectedProfileName(frame))
end

local function validateFrameOptionsExistence(frameName)
    if not PTOptions.FrameOptions[frameName] then
        PTOptions.FrameOptions[frameName] = {}
    end
end

function IsFrameHidden(frameName)
    return PTOptions.FrameOptions[frameName] and PTOptions.FrameOptions[frameName].Hidden
end

function SetFrameHidden(frameName, hidden)
    validateFrameOptionsExistence(frameName)
    PTOptions.FrameOptions[frameName].Hidden = hidden
    PTSettingsGui.UpdateFrameOptions()
end

function IsFrameLocked(frameName)
    return PTOptions.FrameOptions[frameName] and PTOptions.FrameOptions[frameName].Locked
end

function SetFrameLocked(frameName, locked)
    validateFrameOptionsExistence(frameName)
    PTOptions.FrameOptions[frameName].Locked = locked
    local group = Puppeteer.UnitFrameGroups[frameName]
    if group then
        group:UpdateHeaderColor()
    end
    PTSettingsGui.UpdateFrameOptions()
end

function IsTitleHidden(frameName)
    return PTOptions.FrameOptions[frameName] and PTOptions.FrameOptions[frameName].TitleHidden
end

function SetTitleHidden(frameName, hidden)
    validateFrameOptionsExistence(frameName)
    PTOptions.FrameOptions[frameName].TitleHidden = hidden
    local group = Puppeteer.UnitFrameGroups[frameName]
    if group then
        group:UpdateUIPositions()
    end
    PTSettingsGui.UpdateFrameOptions()
end

function GetFramePosition(frameName)
    if not (PTOptions.FrameOptions[frameName] and PTOptions.FrameOptions[frameName].Position) then
        return "TOPLEFT", (GetScreenWidth() / 2), -(GetScreenHeight() / 2)
    end
    return unpack(PTOptions.FrameOptions[frameName].Position)
end

function SaveFramePositions()
    for frameName, group in pairs(Puppeteer.UnitFrameGroups) do
        if not PTOptions.FrameOptions[frameName] then
            PTOptions.FrameOptions[frameName] = {}
        end
        local anchor, _, _, x, y = group:GetContainer():GetPoint(1)
        PTOptions.FrameOptions[frameName].Position = {anchor, x, y}
    end
end

function IsExperimentEnabled(experiment)
    return PTOptions.Experiments[experiment] or PTGlobalOptions.Experiments[experiment]
end