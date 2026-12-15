from pathlib import Path
import re
import unittest
from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]


def strip_lua_strings_and_comments(src: str) -> str:
    out = []
    i = 0
    n = len(src)
    while i < n:
        ch = src[i]
        if ch == "-" and i + 1 < n and src[i + 1] == "-":
            if i + 3 < n and src[i + 2] == "[" and src[i + 3] == "[":
                end = src.find("]]", i + 4)
                i = n if end == -1 else end + 2
            else:
                nl = src.find("\n", i + 2)
                i = n if nl == -1 else nl + 1
                out.append("\n")
        elif ch in ("'", '"'):
            quote = ch
            i += 1
            while i < n:
                if src[i] == "\\":
                    i += 2
                elif src[i] == quote:
                    i += 1
                    break
                else:
                    i += 1
            out.append('""')
        else:
            out.append(ch)
            i += 1
    return "".join(out)


class SpellsTests(unittest.TestCase):
    def make_env(self, with_nampower=True, version=(3, 1, 0)):
        l = LuaRuntime(unpack_returned_tuples=True)
        major, minor, patch = version
        l.execute(
            f"""
            table.getn = table.getn or function(t) return #t end
            table.setn = table.setn or function() end
            function GetLocale() return "zhCN" end

            DBC = {{
                [17] = {{ name = "真言术：盾", rank = "等级 1", manaCost = 45, powerType = 0, spellIconID = 101 }},
                [139] = {{ name = "恢复", rank = "等级 1", manaCost = 30, powerType = 0, spellIconID = 102 }},
                [774] = {{ name = "回春术", rank = "等级 1", manaCost = 25, powerType = 0, spellIconID = 103 }},
                [2006] = {{ name = "复活术", rank = "等级 1", manaCost = 500, powerType = 0, spellIconID = 104 }},
                [7328] = {{ name = "救赎", rank = "等级 1", manaCost = 400, powerType = 0, spellIconID = 105 }},
                [6673] = {{ name = "战斗怒吼", rank = "等级 1", manaCost = 100, powerType = 1, spellIconID = 106 }},
                [10927] = {{ name = "恢复", rank = "等级 9", manaCost = 365, powerType = 0, spellIconID = 102 }},
            }}
            NAME_TO_ID = {{
                ["真言术：盾"] = 17,
                ["恢复"] = 139,
                ["战斗怒吼"] = 6673,
            }}
            KNOWN = {{
                ["真言术：盾"] = {{ 3, "spell", 17 }},
                ["复活术"] = {{ 8, "spell", 2006 }},
            }}
            DBC_CALLS = 0
            """
        )
        if with_nampower:
            l.execute(
                f"""
                function GetNampowerVersion() return {major}, {minor}, {patch} end
                function GetSpellRecField(id, field)
                    DBC_CALLS = DBC_CALLS + 1
                    local rec = DBC[id]
                    if not rec then return nil end
                    return rec[field]
                end
                function GetSpellIdForName(name)
                    return NAME_TO_ID[name] or 0
                end
                function GetSpellSlotTypeIdForName(name)
                    local entry = KNOWN[name]
                    if not entry then return 0, "unknown", 0 end
                    return entry[1], entry[2], entry[3]
                end
                function GetSpellIconTexture(iconId)
                    return "Interface\\\\Icons\\\\Icon_"..tostring(iconId)
                end
                """
            )
        l.execute((ROOT / "libs/Spells.lua").read_text(encoding="utf-8"))
        return l

    def test_spells_lua_is_lua50_clean(self):
        refactored_files = [
            "libs/Spells.lua",
            "libs/Util.lua",
            "libs/AuraTracker.lua",
            "libs/HealPredict.lua",
            "Puppeteer.lua",
            "PuppeteerSettings.lua",
            "PTUnitFrame.lua",
            "core/Bindings.lua",
            "core/SpellsTooltip.lua",
            "core/Command.lua",
            "gui/component/SpellLine.lua",
            "gui/component/uf/CastIcon.lua",
            "gui/Settings.lua",
            "locale/Locale.lua",
        ]
        l = LuaRuntime(unpack_returned_tuples=True)
        for rel in refactored_files:
            src = (ROOT / rel).read_text(encoding="utf-8")
            ok, err = l.eval("function(s, n) local fn, e = loadstring(s, n); return fn ~= nil, e end")(src, rel)
            self.assertTrue(ok, f"Syntax error in {rel}: {err}")

            cleaned = strip_lua_strings_and_comments(src)
            self.assertIsNone(re.search(r"(?<![\w])#(?=[A-Za-z_\(\{])", cleaned), f"Lua 5.1 '#' in {rel}")
            self.assertIsNone(re.search(r"\bstring\.match\b", cleaned), f"Lua 5.1 string.match in {rel}")
            self.assertIsNone(re.search(r"(?<![\w\.])select\s*\(", cleaned), f"Lua 5.1 select() in {rel}")
            self.assertIsNone(re.search(r"%", cleaned), f"Lua 5.1 '%' in {rel}")

    def test_resurrection_table_ready_before_spells_tooltip_loads(self):
        l = self.make_env()
        l.execute(
            """
            local resIDs = {
                PRIEST = PTSpells.IDs.RESURRECTION,
                PALADIN = PTSpells.IDs.REDEMPTION
            }
            local resSpells = PTSpells.ResolveClassMap(resIDs)
            local special = {}
            for _, spell in pairs(resSpells) do
                special[spell] = { Type = "SPELL", Data = spell }
            end
            assert(resSpells.PRIEST == "复活术")
            assert(special[resSpells.PRIEST] ~= nil and special[resSpells.PRIEST].Data == "复活术")
            """
        )

    def test_nampower_boundary_checks(self):
        missing = self.make_env(with_nampower=False)
        self.assertFalse(missing.eval("PTSpells.IsReady()"))
        self.assertIsNotNone(missing.eval("PTSpells.GetMissingReason()"))
        self.assertIsNone(missing.eval("PTSpells.GetName(139)"))

        old = self.make_env(with_nampower=True, version=(2, 18, 0))
        self.assertFalse(old.eval("PTSpells.IsReady()"))
        self.assertIn("2.18.0", old.eval("PTSpells.GetMissingReason()"))

        ok = self.make_env(with_nampower=True, version=(3, 0, 0))
        self.assertTrue(ok.eval("PTSpells.IsReady()"))
        self.assertIsNone(ok.eval("PTSpells.GetMissingReason()"))

    def test_name_lookup_and_negative_caching(self):
        l = self.make_env()
        l.execute(
            """
            assert(PTSpells.GetName(139) == "恢复")
            local c1 = DBC_CALLS
            assert(PTSpells.GetName(139) == "恢复")
            assert(DBC_CALLS == c1, "cached name must not re-query DBC")

            assert(PTSpells.GetName(99999) == nil)
            local c2 = DBC_CALLS
            assert(PTSpells.GetName(99999) == nil)
            assert(DBC_CALLS == c2, "missing spell ID must be negatively cached")
            """
        )

    def test_get_info_and_resource_cost_and_known(self):
        l = self.make_env()
        l.execute(
            """
            local name, rank, icon = PTSpells.GetInfo(139)
            assert(name == "恢复" and rank == "等级 1" and icon == "Interface\\\\Icons\\\\Icon_102")

            local cost, ptype = PTSpells.GetResourceCost("恢复")
            assert(cost == 30 and ptype == "mana")

            local rageCost, rageType = PTSpells.GetResourceCost("战斗怒吼")
            assert(rageCost == 10 and rageType == "rage")

            local unkCost, unkType = PTSpells.GetResourceCost("不存在的技能")
            assert(unkCost == "unknown" and unkType == nil)

            local known, slot, bookType, sid = PTSpells.IsSpellKnown(17)
            assert(known == true and slot == 3 and bookType == "spell" and sid == 17)
            assert(PTSpells.IsSpellKnown(774) == false)
            """
        )

    def test_collection_resolvers_skip_missing_and_deduplicate(self):
        l = self.make_env()
        l.execute(
            """
            local arr = PTSpells.ResolveArray({139, 10927, 99999, 774})
            assert(table.getn(arr) == 2 and arr[1] == "恢复" and arr[2] == "回春术")

            local set = PTSpells.ResolveSet({139, 99999, 774})
            assert(set["恢复"] == true and set["回春术"] == true and set[""] == nil)

            local map = PTSpells.ResolveMap({[139] = 15, [99999] = 99})
            assert(map["恢复"] == 15)
            local count = 0
            for _ in pairs(map) do count = count + 1 end
            assert(count == 1)

            local cmap = PTSpells.ResolveClassMap({PRIEST = 2006, PALADIN = 7328, MAGE = 99999})
            assert(cmap.PRIEST == "复活术" and cmap.PALADIN == "救赎" and cmap.MAGE == nil)

            assert(PTSpells.ResolveNameOrString(139) == "恢复")
            assert(PTSpells.ResolveNameOrString("自定义光环") == "自定义光环")
            assert(PTSpells.ResolveNameOrString(99999) == nil)
            """
        )

    def test_audit_catalog_and_dump_ids(self):
        l = self.make_env()
        l.execute(
            """
            PTSpells.RegisterCatalog("sample", {17, 139, 99999})
            local total, resolved, missing = PTSpells.AuditCatalog()
            assert(total == 3 and resolved == 2 and table.getn(missing) == 1)
            assert(missing[1].group == "sample" and missing[1].id == 99999)

            local dump, err = PTSpells.DumpIDsForNames({["恢复"] = "Renew", ["缺失法术"] = "MissingSpell"}, 11000)
            assert(err == nil and dump ~= nil)
            assert(table.getn(dump.found["Renew"]) == 2)
            assert(table.getn(dump.missing) == 1 and dump.missing[1] == "MissingSpell")
            """
        )


if __name__ == "__main__":
    unittest.main()
