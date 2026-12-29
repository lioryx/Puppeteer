-- DEPRECATION NOTICE
-- UI Profiles as they currently stand will be retired in a future update for a more modular system

PTProfileManager = {}

PTUtil.SetEnvironment(PTProfileManager)
local _G = getfenv(0)

local util = PTUtil

-- The profile name used for fallback
DEFAULT_PROFILE_NAME = "Default"

-- Profiles that have not had style overrides applied
DefaultProfiles = {}
-- Profiles that have had style overrides applied
Profiles = {}

DefaultProfileOrder = {
    "Default", "Default (Short Bar)", "Small", "Very Small", "Very Small (Horizontal)", "Long", "Long (Small)", 
    "Long (Integrated)", "Enemy", "Enemy (Small)", "Legacy"
}
DefaultProfileOrder = util.ToSet(DefaultProfileOrder, true)

-- Tries to get profile with overrides applied, or the default one if none is found
function GetProfile(name)
    return Profiles[name or DEFAULT_PROFILE_NAME] or DefaultProfiles[name or DEFAULT_PROFILE_NAME]
end

function GetDefaultProfile(name)
    return DefaultProfiles[name or DEFAULT_PROFILE_NAME]
end

function GetProfileNames()
    local names = util.ToArray(DefaultProfiles)
    table.sort(names, function(a, b)
        return (DefaultProfileOrder[a] or 1000) < (DefaultProfileOrder[b] or 1000)
    end)
    return names
end

function CreateProfile(name, baseName, diff, useDefault)
    local profileGetter = (useDefault ~= false) and GetDefaultProfile or GetProfile
    DefaultProfiles[name] = PTUIProfile:New(profileGetter(baseName or DEFAULT_PROFILE_NAME), diff)
    if useDefault ~= false then
        ApplyOverrides(name)
    end
    return DefaultProfiles[name]
end

function ApplyOverrides(profileName)
    local profile = GetDefaultProfile(profileName)
    if not profile then
        return
    end
    local overrides = PTOptions and PTOptions.StyleOverrides and PTOptions.StyleOverrides[profileName]
    if overrides then
        Profiles[profileName] = PTUIProfile:New(profile, overrides)
    else
        Profiles[profileName] = PTUIProfile:New(profile)
    end
end

function InitializeDefaultProfiles()
    DefaultProfiles["Default"] = PTUIProfile:New({
        ["HorizontalSpacing"] = 2,
        ["AlertPercent"] = 100,
        ["PVPIcon"] = {
            ["PaddingH"] = 0,
            ["Opacity"] = 100,
            ["OffsetX"] = -6,
            ["Anchor"] = "Container",
            ["PaddingV"] = 0,
            ["AlignmentH"] = "LEFT",
            ["Width"] = 14,
            ["ObjectType"] = "Sized",
            ["Height"] = 14,
            ["OffsetY"] = 2,
            ["AlignmentV"] = "TOP",
        },
        ["Flash"] = {
            ["PaddingH"] = 4,
            ["Opacity"] = 100,
            ["OffsetX"] = 0,
            ["Anchor"] = "Health Bar",
            ["PaddingV"] = 4,
            ["AlignmentH"] = "CENTER",
            ["Width"] = "Anchor",
            ["ObjectType"] = "Sized",
            ["Height"] = "Anchor",
            ["OffsetY"] = 0,
            ["AlignmentV"] = "CENTER",
        },
        ["FlashOpacity"] = 70,
        ["OutOfRangeOpacity"] = 50,
        ["AuraTracker"] = {
            ["PaddingH"] = 0,
            ["Opacity"] = 100,
            ["OffsetX"] = 0,
            ["Anchor"] = "Health Bar",
            ["PaddingV"] = 0,
            ["AlignmentH"] = "LEFT",
            ["Width"] = "Anchor",
            ["ObjectType"] = "Sized",
            ["Height"] = 14,
            ["OffsetY"] = 0,
            ["AlignmentV"] = "BOTTOM",
        },
        ["AlwaysShowMissingHealth"] = false,
        ["PowerText"] = {
            ["Outline"] = true,
            ["FontSize"] = 8,
            ["PaddingH"] = 4,
            ["Opacity"] = 100,
            ["OffsetX"] = 0,
            ["Anchor"] = "Power Bar",
            ["PaddingV"] = 0,
            ["AlignmentH"] = "CENTER",
            ["ObjectType"] = "Text",
            ["OffsetY"] = 0,
            ["AlignmentV"] = "CENTER",
        },
        ["RoleIcon"] = {
            ["PaddingH"] = 4,
            ["Opacity"] = 100,
            ["OffsetX"] = 0,
            ["Anchor"] = "Health Bar",
            ["PaddingV"] = 4,
            ["AlignmentH"] = "LEFT",
            ["Width"] = 12,
            ["ObjectType"] = "Sized",
            ["Height"] = 12,
            ["OffsetY"] = 0,
            ["AlignmentV"] = "TOP",
        },
        ["SortUnitsBy"] = "ID", -- "ID", "Name", "Class Name"
        ["IncomingHealText"] = {
            ["Outline"] = true,
            ["FontSize"] = 9,
            ["PaddingH"] = 4,
            ["Color"] = {
                0.38,
                0.94,
                0.56,
            },
            ["Opacity"] = 100,
            ["OffsetX"] = 0,
            ["Anchor"] = "Health Bar",
            ["PaddingV"] = 4,
            ["AlignmentH"] = "RIGHT",
            ["IndirectColor"] = {
                0.26,
                0.78,
                0.44,
            },
            ["ObjectType"] = "Text",
            ["OffsetY"] = 0,
            ["AlignmentV"] = "TOP",
        },
        ["NameText"] = {
            ["Outline"] = true,
            ["FontSize"] = 11,
            ["PaddingH"] = 5,
            ["Color"] = "White",
            ["Opacity"] = 100,
            ["OffsetX"] = 0,
            ["Anchor"] = "Health Bar",
            ["PaddingV"] = 4,
            ["AlignmentH"] = "LEFT",
            ["MaxWidth"] = 104,
            ["ObjectType"] = "Text",
            ["OffsetY"] = 0,
            ["AlignmentV"] = "TOP",
        },
        ["HealthBarColor"] = "Class", -- "Class", "Green", "Green To Red", "Hostile"
        ["Width"] = 114,
        ["HealthDisplay"] = "Health", -- "Health", "Health/Max Health", "% Health", "Hidden"
        ["ShowDistanceThreshold"] = {
            ["Friendly"] = 30,
            ["Hostile"] = 30,
        },
        ["MissingHealthDisplay"] = "-Health", -- "Hidden", "-Health", "-% Health"
        ["IncomingHealDisplay"] = "Overheal", -- "Overheal", "Heal", "Hidden"
        ["PowerDisplay"] = "Hidden", -- "Power", "Power/Max Power", "% Power", "Hidden"
        ["ShowEnemyMissingHealth"] = false,
        ["RangeText"] = {
            ["Outline"] = true,
            ["FontSize"] = 9,
            ["PaddingH"] = 4,
            ["Opacity"] = 100,
            ["OffsetX"] = 0,
            ["Anchor"] = "Health Bar",
            ["PaddingV"] = 4,
            ["AlignmentH"] = "RIGHT",
            ["ObjectType"] = "Text",
            ["OffsetY"] = 0,
            ["AlignmentV"] = "TOP",
        },
        ["NameDisplay"] = "Name", -- Unimplemented
        ["TargetOutline"] = {
            ["PaddingH"] = 0,
            ["Opacity"] = 100,
            ["OffsetX"] = 0,
            ["Anchor"] = "Button",
            ["PaddingV"] = 0,
            ["AlignmentH"] = "CENTER",
            ["Height2"] = 2,
            ["Width"] = "Anchor",
            ["Thickness"] = 2,
            ["ObjectType"] = "Sized",
            ["Height"] = "Anchor",
            ["Width2"] = 2,
            ["OffsetY"] = 0,
            ["AlignmentV"] = "CENTER",
        },
        ["HealthTexts"] = {
            ["Normal"] = {
                ["Outline"] = true,
                ["FontSize"] = 10,
                ["PaddingH"] = 5,
                ["Opacity"] = 100,
                ["OffsetX"] = 0,
                ["Anchor"] = "Health Bar",
                ["PaddingV"] = 5,
                ["AlignmentH"] = "LEFT",
                ["ObjectType"] = "Text",
                ["OffsetY"] = 0,
                ["AlignmentV"] = "BOTTOM",
            },
            ["Missing"] = {
                ["Outline"] = true,
                ["FontSize"] = 10,
                ["PaddingH"] = 5,
                ["Color"] = {
                    1.0,
                    0.70,
                    0.70,
                },
                ["Opacity"] = 100,
                ["OffsetX"] = 0,
                ["Anchor"] = "Health Bar",
                ["PaddingV"] = 5,
                ["AlignmentH"] = "RIGHT",
                ["ObjectType"] = "Text",
                ["OffsetY"] = 0,
                ["AlignmentV"] = "BOTTOM",
            },
            ["WithMissing"] = {
                ["Outline"] = true,
                ["FontSize"] = 10,
                ["PaddingH"] = 5,
                ["Opacity"] = 100,
                ["OffsetX"] = 0,
                ["Anchor"] = "Health Bar",
                ["PaddingV"] = 5,
                ["AlignmentH"] = "LEFT",
                ["ObjectType"] = "Text",
                ["OffsetY"] = 0,
                ["AlignmentV"] = "BOTTOM",
            },
        },
        ["OutOfRangeThreshold"] = {
            ["Friendly"] = 41,
            ["Hostile"] = 41,
        },
        ["HealthBarStyle"] = "Modern", -- "Modern", "Solid", "Blizzard", "Blizzard Raid", "Puppeteer"
        ["Orientation"] = "Vertical", --"Vertical", "Horizontal"
        ["NotAlertedOpacity"] = 60,
        ["MinUnitsX"] = 0,
        ["PaddingBottom"] = 0,
        ["TrackedAurasSpacing"] = 1,
        ["HealthBarHeight"] = 36,
        ["EnemyHealthBarColor"] = "Hostile",
        ["BorderStyle"] = "Flat", -- "Flat", "Tooltip", "Dialog Box", "Borderless"
        ["PaddingTop"] = 0,
        ["PowerBarHeight"] = 5,
        ["SplitRaidIntoGroups"] = true,
        ["MaxUnitsInAxis"] = 5,
        ["PowerBarStyle"] = "Modern",
        ["FlashThreshold"] = 25,
        ["TrackAuras"] = true,
        ["TrackedAurasAlignment"] = "BOTTOM",
        ["ShowDebuffColorsOn"] = "Health Bar", -- "Health Bar", "Name", "Health", "Hidden"
        ["MinUnitsY"] = 0,
        ["MissingHealthInline"] = false,
        ["BarsOffsetY"] = 0,
        ["VerticalSpacing"] = 2,
        ["BackgroundOpacity"] = 78,
        ["LineOfSightIcon"] = {
            ["PaddingH"] = 4,
            ["Opacity"] = 80,
            ["OffsetX"] = 0,
            ["Anchor"] = "Health Bar",
            ["PaddingV"] = 4,
            ["AlignmentH"] = "CENTER",
            ["Width"] = 20,
            ["ObjectType"] = "Sized",
            ["Height"] = 20,
            ["OffsetY"] = 0,
            ["AlignmentV"] = "CENTER",
        },
        ["RaidMarkIcon"] = {
            ["PaddingH"] = 4,
            ["Opacity"] = 100,
            ["OffsetX"] = 0,
            ["Anchor"] = "Health Bar",
            ["PaddingV"] = 4,
            ["AlignmentH"] = "RIGHT",
            ["Width"] = 12,
            ["ObjectType"] = "Sized",
            ["Height"] = 12,
            ["OffsetY"] = 0,
            ["AlignmentV"] = "TOP",
        },
    })
    ApplyOverrides("Default")

    CreateProfile("Default (Short Bar)", "Default", {
        ["AuraTracker"] = {
            ["Height"] = 13,
        },
        ["IncomingHealText"] = {
            ["PaddingV"] = 2,
            ["OffsetY"] = 0,
            ["AlignmentV"] = "TOP",
        },
        ["NameText"] = {
            ["Anchor"] = "Container",
            ["FontSize"] = 10,
            ["PaddingH"] = 4,
            ["PaddingV"] = 0,
        },
        ["RangeText"] = {
            ["PaddingV"] = 2,
            ["OffsetY"] = 0,
        },
        ["HealthTexts"] = {
            ["Missing"] = {
                ["OffsetY"] = 0,
                ["PaddingV"] = 0,
                ["AlignmentV"] = "CENTER",
            },
            ["Normal"] = {
                ["OffsetY"] = 0,
                ["PaddingV"] = 0,
                ["AlignmentV"] = "CENTER",
            },
            ["WithMissing"] = {
                ["OffsetY"] = 0,
                ["PaddingV"] = 0,
                ["AlignmentV"] = "CENTER",
            },
        },
        ["PaddingTop"] = 12,
        ["HealthBarHeight"] = 24,
    })

    CreateProfile("Small", "Default", {
        ["HorizontalSpacing"] = 2,
        ["VerticalSpacing"] = 2,
        ["AuraTracker"] = {
            ["Height"] = 12,
        },
        ["PowerText"] = {
            ["AlignmentH"] = "RIGHT",
        },
        ["RoleIcon"] = {
            ["PaddingH"] = 3,
            ["PaddingV"] = 3,
            ["Width"] = 11,
            ["Height"] = 11,
        },
        ["IncomingHealText"] = {
            ["FontSize"] = 8,
            ["PaddingH"] = 3,
            ["PaddingV"] = 3,
            ["OffsetY"] = 0,
        },
        ["NameText"] = {
            ["FontSize"] = 10,
            ["AlignmentH"] = "LEFT",
            ["AlignmentV"] = "TOP",
            ["PaddingH"] = 4,
            ["PaddingV"] = 3,
            ["MaxWidth"] = 72,
        },
        ["Width"] = 80,
        ["PowerDisplay"] = "Hidden",
        ["RangeText"] = {
            ["FontSize"] = 8,
            ["PaddingH"] = 3,
            ["PaddingV"] = 3,
            ["OffsetY"] = 0,
        },
        ["HealthTexts"] = {
            ["Normal"] = {
                ["FontSize"] = 9,
                ["AlignmentH"] = "LEFT",
                ["AlignmentV"] = "BOTTOM",
                ["PaddingH"] = 4,
                ["PaddingV"] = 4,
                ["OffsetY"] = 0,
            },
            ["Missing"] = {
                ["FontSize"] = 9,
                ["AlignmentH"] = "RIGHT",
                ["AlignmentV"] = "BOTTOM",
                ["PaddingH"] = 4,
                ["PaddingV"] = 4,
                ["OffsetY"] = 0,
            },
            ["WithMissing"] = {
                ["FontSize"] = 9,
                ["AlignmentH"] = "LEFT",
                ["AlignmentV"] = "BOTTOM",
                ["PaddingH"] = 4,
                ["PaddingV"] = 4,
                ["OffsetY"] = 0,
            },
        },
        ["HealthBarHeight"] = 32,
        ["PowerBarHeight"] = 4,
        ["LineOfSightIcon"] = {
            ["Opacity"] = 70,
        },
        ["RaidMarkIcon"] = {
            ["PaddingH"] = 3,
            ["PaddingV"] = 3,
            ["Width"] = 11,
            ["Height"] = 11,
        },
    })

    CreateProfile("Very Small", "Default", {
        ["PVPIcon"] = {
            ["Width"] = 12,
            ["Height"] = 12,
        },
        ["AuraTracker"] = {
            ["Height"] = 11,
        },
        ["PowerText"] = {
            ["AlignmentH"] = "RIGHT",
        },
        ["RoleIcon"] = {
            ["PaddingH"] = 2,
            ["PaddingV"] = 2,
            ["Width"] = 10,
            ["Height"] = 10,
        },
        ["IncomingHealText"] = {
            ["FontSize"] = 7,
            ["PaddingH"] = 2,
            ["PaddingV"] = 2,
            ["OffsetY"] = 0,
        },
        ["NameText"] = {
            ["FontSize"] = 9,
            ["PaddingH"] = 3,
            ["PaddingV"] = 2,
            ["OffsetX"] = 0,
            ["AlignmentH"] = "LEFT",
            ["MaxWidth"] = 50,
        },
        ["Width"] = 58,
        ["MissingHealthDisplay"] = "Hidden",
        ["IncomingHealDisplay"] = "Hidden",
        ["PowerDisplay"] = "Hidden",
        ["RangeText"] = {
            ["FontSize"] = 7,
            ["PaddingH"] = 2,
            ["PaddingV"] = 2,
            ["OffsetY"] = 0,
        },
        ["HealthTexts"] = {
            ["Normal"] = {
                ["FontSize"] = 8,
                ["PaddingH"] = 3,
                ["PaddingV"] = 2,
                ["OffsetY"] = 0,
            },
            ["Missing"] = {
                ["FontSize"] = 8,
                ["PaddingH"] = 3,
                ["PaddingV"] = 2,
                ["OffsetY"] = 0,
                ["AlignmentV"] = "BOTTOM",
            },
            ["WithMissing"] = {
                ["FontSize"] = 8,
                ["PaddingH"] = 3,
                ["PaddingV"] = 2,
                ["AlignmentH"] = "LEFT",
                ["OffsetY"] = 0,
                ["AlignmentV"] = "BOTTOM",
            },
        },
        ["HealthBarHeight"] = 28,
        ["PowerBarHeight"] = 4,
        ["LineOfSightIcon"] = {
            ["Opacity"] = 70,
            ["Width"] = 16,
            ["Height"] = 16,
        },
        ["RaidMarkIcon"] = {
            ["PaddingH"] = 2,
            ["PaddingV"] = 2,
            ["AlignmentH"] = "RIGHT",
            ["Width"] = 10,
            ["Height"] = 10,
            ["OffsetY"] = 0,
        },
    })

    CreateProfile("Very Small (Horizontal)", "Very Small", {
        ["Orientation"] = "Horizontal"
    })

    CreateProfile("Long", "Default", {
        ["PVPIcon"] = {
            ["OffsetY"] = -5,
        },
        ["AuraTracker"] = {
            ["Anchor"] = "Container",
            ["AlignmentH"] = "LEFT",
            ["AlignmentV"] = "BOTTOM",
            ["OffsetY"] = -18,
            ["Height"] = 16,
            ["Width"] = "Anchor",
        },
        ["PowerText"] = {
            ["FontSize"] = 9,
            ["AlignmentH"] = "RIGHT",
        },
        ["RoleIcon"] = {
            ["Anchor"] = "Health Bar",
            ["AlignmentH"] = "LEFT",
            ["AlignmentV"] = "CENTER",
            ["PaddingH"] = 5,
            ["PaddingV"] = 0,
            ["OffsetX"] = 0,
            ["OffsetY"] = 0,
            ["Width"] = 13,
            ["Height"] = 13,
        },
        ["IncomingHealText"] = {
            ["PaddingH"] = 5,
            ["AlignmentH"] = "RIGHT",
            ["OffsetY"] = 0,
            ["AlignmentV"] = "BOTTOM",
        },
        ["NameText"] = {
            ["FontSize"] = 11,
            ["AlignmentH"] = "LEFT",
            ["AlignmentV"] = "CENTER",
            ["PaddingH"] = 7,
            ["PaddingV"] = 0,
            ["MaxWidth"] = 108,
        },
        ["Width"] = 176,
        ["PowerDisplay"] = "Hidden",
        ["IncomingHealDisplay"] = "Hidden",
        ["RangeText"] = {
            ["OffsetY"] = 0,
            ["AlignmentH"] = "RIGHT",
            ["AlignmentV"] = "TOP",
            ["PaddingH"] = 5,
            ["PaddingV"] = 2,
        },
        ["HealthTexts"] = {
            ["Normal"] = {
                ["FontSize"] = 11,
                ["AlignmentH"] = "RIGHT",
                ["AlignmentV"] = "CENTER",
                ["PaddingH"] = 7,
                ["PaddingV"] = 0,
                ["OffsetY"] = 0,
            },
            ["WithMissing"] = {
                ["FontSize"] = 10,
                ["AlignmentH"] = "RIGHT",
                ["AlignmentV"] = "TOP",
                ["PaddingH"] = 7,
                ["PaddingV"] = 3,
                ["OffsetY"] = 0,
            },
            ["Missing"] = {
                ["FontSize"] = 9,
                ["AlignmentH"] = "RIGHT",
                ["AlignmentV"] = "BOTTOM",
                ["PaddingH"] = 7,
                ["PaddingV"] = 3,
                ["OffsetY"] = 0,
            },
        },
        ["PaddingBottom"] = 0,
        ["TrackedAurasSpacing"] = 2,
        ["HealthBarHeight"] = 30,
        ["PowerBarHeight"] = 6,
        ["TrackedAurasAlignment"] = "TOP",
        ["LineOfSightIcon"] = {
            ["Anchor"] = "Button",
            ["Width"] = 20,
            ["Height"] = 20,
        },
        ["RaidMarkIcon"] = {
            ["Anchor"] = "Health Bar",
            ["AlignmentH"] = "LEFT",
            ["AlignmentV"] = "CENTER",
            ["PaddingH"] = 5,
            ["PaddingV"] = 0,
            ["OffsetX"] = 0,
            ["OffsetY"] = 0,
            ["Width"] = 13,
            ["Height"] = 13,
        },
    })

    CreateProfile("Long (Small)", "Long", {
        ["AuraTracker"] = {
            ["OffsetY"] = -16,
            ["Height"] = 14,
        },
        ["PowerText"] = {
            ["FontSize"] = 8,
        },
        ["RoleIcon"] = {
            ["PaddingH"] = 4,
            ["Width"] = 11,
            ["Height"] = 11,
        },
        ["NameText"] = {
            ["FontSize"] = 10,
            ["PaddingH"] = 6,
            ["MaxWidth"] = 82,
        },
        ["Width"] = 136,
        ["HealthTexts"] = {
            ["Missing"] = {
                ["FontSize"] = 8,
                ["PaddingH"] = 6,
                ["PaddingV"] = 2,
            },
            ["Normal"] = {
                ["FontSize"] = 10,
                ["PaddingH"] = 6,
            },
            ["WithMissing"] = {
                ["FontSize"] = 9,
                ["PaddingH"] = 6,
                ["PaddingV"] = 2,
            },
        },
        ["PaddingBottom"] = 0,
        ["PowerBarHeight"] = 5,
        ["HealthBarHeight"] = 24,
        ["RaidMarkIcon"] = {
            ["PaddingH"] = 4,
            ["Width"] = 11,
            ["Height"] = 11,
        },
    })

    CreateProfile("Long (Integrated)", "Long", {
        ["AuraTracker"] = {
            ["Anchor"] = "Health Bar",
            ["AlignmentH"] = "LEFT",
            ["AlignmentV"] = "BOTTOM",
            ["OffsetY"] = 0,
            ["Width"] = 108,
            ["Height"] = 15,
        },
        ["RoleIcon"] = {
            ["AlignmentV"] = "TOP",
            ["PaddingV"] = 4,
            ["OffsetY"] = 0,
        },
        ["RaidMarkIcon"] = {
            ["AlignmentV"] = "TOP",
            ["PaddingV"] = 4,
            ["OffsetY"] = 0,
        },
        ["NameText"] = {
            ["AlignmentV"] = "TOP",
            ["PaddingV"] = 4,
        },
        ["HealthTexts"] = {
            ["Missing"] = {
                ["FontSize"] = 9,
                ["PaddingV"] = 4,
            },
            ["Normal"] = {
                ["AlignmentV"] = "TOP",
                ["PaddingV"] = 4,
            },
            ["WithMissing"] = {
                ["FontSize"] = 10,
                ["PaddingV"] = 4,
            },
        },
        ["PaddingBottom"] = 0,
        ["TrackedAurasAlignment"] = "BOTTOM",
        ["HealthBarHeight"] = 36,
    })

    CreateProfile("Enemy", "Default", {
        ["HorizontalSpacing"] = 2,
        ["VerticalSpacing"] = 2,
        ["PVPIcon"] = {
            ["OffsetX"] = -8,
            ["OffsetY"] = -4,
        },
        ["OutOfRangeThreshold"] = {
            ["Hostile"] = 31,
        },
        ["AuraTracker"] = {
            ["Height"] = 12,
        },
        ["RoleIcon"] = {
            ["Anchor"] = "Health Bar",
            ["AlignmentH"] = "LEFT",
            ["AlignmentV"] = "CENTER",
            ["PaddingH"] = 4,
            ["PaddingV"] = 0,
            ["OffsetX"] = 0,
            ["OffsetY"] = 0,
            ["Width"] = 11,
            ["Height"] = 11,
        },
        ["IncomingHealText"] = {
            ["FontSize"] = 8,
            ["AlignmentH"] = "RIGHT",
            ["OffsetY"] = 0,
        },
        ["NameText"] = {
            ["FontSize"] = 10,
            ["AlignmentH"] = "LEFT",
            ["AlignmentV"] = "CENTER",
            ["PaddingH"] = 6,
            ["PaddingV"] = 0,
            ["MaxWidth"] = 84,
        },
        ["Width"] = 136,
        ["ShowDistanceThreshold"] = {
            ["Hostile"] = 20,
        },
        ["EnemyHealthBarColor"] = "Hostile",
        ["MissingHealthDisplay"] = "Hidden",
        ["PowerDisplay"] = "Hidden",
        ["RangeText"] = {
            ["FontSize"] = 9,
            ["PaddingH"] = 4,
            ["PaddingV"] = 2,
            ["OffsetY"] = 0,
            ["AlignmentH"] = "RIGHT",
            ["AlignmentV"] = "BOTTOM",
        },
        ["HealthTexts"] = {
            ["Missing"] = {
                ["FontSize"] = 9,
                ["PaddingH"] = 5,
            },
            ["Normal"] = {
                ["FontSize"] = 10,
                ["AlignmentH"] = "RIGHT",
                ["AlignmentV"] = "CENTER",
                ["PaddingH"] = 6,
                ["PaddingV"] = 0,
                ["OffsetY"] = 0,
            },
            ["WithMissing"] = {
                ["FontSize"] = 9,
                ["PaddingH"] = 6,
                ["AlignmentH"] = "RIGHT",
                ["AlignmentV"] = "TOP",
                ["PaddingV"] = 2,
            },
        },
        ["PowerText"] = {
            ["AlignmentH"] = "RIGHT",
        },
        ["LineOfSightIcon"] = {
            ["Opacity"] = 70,
        },
        ["MaxUnitsInAxis"] = 10,
        ["PowerBarHeight"] = 0,
        ["HealthBarHeight"] = 24,
        ["RaidMarkIcon"] = {
            ["Anchor"] = "Health Bar",
            ["AlignmentH"] = "LEFT",
            ["AlignmentV"] = "CENTER",
            ["PaddingH"] = 4,
            ["PaddingV"] = 0,
            ["OffsetX"] = 0,
            ["OffsetY"] = 0,
            ["Width"] = 12,
            ["Height"] = 12,
        },
    })

    CreateProfile("Enemy (Small)", "Enemy", {
        ["AuraTracker"] = {
            ["Height"] = 11,
        },
        ["NameText"] = {
            ["FontSize"] = 9,
            ["PaddingH"] = 5,
            ["MaxWidth"] = 66,
        },
        ["Width"] = 112,
        ["HealthTexts"] = {
            ["Normal"] = {
                ["FontSize"] = 9,
                ["PaddingH"] = 5,
            },
        },
        ["RaidMarkIcon"] = {
            ["Width"] = 10,
            ["Height"] = 10,
        },
        ["HealthBarHeight"] = 20,
    })

    CreateProfile("Legacy", "Default", {
        ["PVPIcon"] = {
            ["OffsetY"] = -4,
        },
        ["AuraTracker"] = {
            ["Anchor"] = "Container",
            ["AlignmentH"] = "CENTER",
            ["Height"] = 20,
        },
        ["PowerText"] = {
            ["FontSize"] = 10,
            ["AlignmentH"] = "RIGHT",
        },
        ["RoleIcon"] = {
            ["AlignmentH"] = "RIGHT",
            ["Width"] = 16,
            ["Height"] = 16,
        },
        ["IncomingHealText"] = {
            ["PaddingH"] = 4,
            ["OffsetY"] = 0,
        },
        ["NameText"] = {
            ["FontSize"] = 12,
            ["Anchor"] = "Container",
            ["PaddingV"] = 4,
            ["AlignmentH"] = "LEFT",
            ["MaxWidth"] = 200,
        },
        ["Width"] = 200,
        ["HealthDisplay"] = "Health/Max Health",
        ["PowerDisplay"] = "Hidden",
        ["RangeText"] = {
            ["OffsetY"] = 0,
            ["AlignmentV"] = "TOP",
        },
        ["HealthTexts"] = {
            ["Normal"] = {
                ["FontSize"] = 12,
                ["OffsetY"] = 0,
            },
            ["Missing"] = {
                ["FontSize"] = 13,
                ["PaddingH"] = 4,
                ["OffsetY"] = 0,
                ["AlignmentV"] = "BOTTOM",
            },
            ["WithMissing"] = {
                ["PaddingH"] = 4,
                ["AlignmentH"] = "RIGHT",
                ["OffsetY"] = 0,
                ["AlignmentV"] = "TOP",
            },
        },
        ["HealthBarStyle"] = "Blizzard",
        ["PaddingBottom"] = 20,
        ["TrackedAurasSpacing"] = 2,
        ["HealthBarHeight"] = 25,
        ["BorderStyle"] = "Hidden",
        ["PaddingTop"] = 20,
        ["PowerBarHeight"] = 5,
        ["PowerBarStyle"] = "Blizzard",
        ["TrackedAurasAlignment"] = "TOP",
        ["MissingHealthInline"] = true,
        ["LineOfSightIcon"] = {
            ["Anchor"] = "Button",
            ["Width"] = 24,
            ["Height"] = 24,
        },
        ["RaidMarkIcon"] = {
            ["OffsetX"] = -18,
            ["Width"] = 16,
            ["Height"] = 16,
        },
    })
end