from pathlib import Path
import re
import unittest
from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

LOCALE_FILES = [
    "locale/Locale.lua",
    "locale/esES.lua",
    "locale/ptBR.lua",
    "locale/deDE.lua",
    "locale/ruRU.lua",
    "locale/zhCN.lua",
    "locale/UI.lua",
]

ADDON_LUA_FILES = [
    "Puppeteer.lua",
    "PTUnitFrame.lua",
    "PTUnitFrameGroup.lua",
    "Profile.lua",
    "ProfileManager.lua",
    "PuppeteerSettings.lua",
] + sorted(
    str(p.relative_to(ROOT)).replace("\\", "/")
    for folder in ("core", "gui")
    for p in (ROOT / folder).rglob("*.lua")
)


def make_lua_locale_env(locale: str) -> LuaRuntime:
    l = LuaRuntime(unpack_returned_tuples=True)
    l.execute(
        f"""
        table.getn = table.getn or function(t) return #t end
        table.setn = table.setn or function() end
        function GetLocale() return "{locale}" end
        PTUtil = {{
            SetEnvironment = function(tbl)
                setmetatable(tbl, {{ __index = _G }})
                setfenv(2, tbl)
            end,
            ArrayContains = function(arr, val)
                for _, v in ipairs(arr) do
                    if v == val then return true end
                end
                return false
            end,
            ToSet = function(arr)
                local s = {{}}
                for _, v in ipairs(arr) do s[v] = true end
                return s
            end,
            RunLater = function() end,
        }}
        function AceLibrary(name)
            if name == "Compost-2.0" then
                return {{
                    GetTable = function() return {{}} end,
                    Reclaim = function() end,
                }}
            end
            return {{}}
        end
        """
    )
    for rel in LOCALE_FILES:
        l.execute((ROOT / rel).read_text(encoding="utf-8"))
    return l


class LocalizationTests(unittest.TestCase):
    def test_all_locales_load_cleanly_in_lua(self):
        for loc in ("enUS", "zhCN", "esES", "ptBR", "deDE", "ruRU"):
            l = make_lua_locale_env(loc)
            if loc == "enUS":
                self.assertFalse(l.eval("PTLocale.IsUsingTranslations()"))
                self.assertEqual(l.eval('PTLocale.TK("Distance.Yd", "yd")'), "yd")
            else:
                self.assertTrue(l.eval("PTLocale.IsUsingTranslations()"))
                self.assertNotEqual(l.eval('PTLocale.TK("Distance.Yd", "yd")'), "yd")
                self.assertNotEqual(l.eval('PTLocale.T("Caster: ")'), "Caster: ")

    def test_zhcn_no_empty_values_and_no_exact_duplicates(self):
        src = (ROOT / "locale/zhCN.lua").read_text(encoding="utf-8")
        seen = {}
        duplicates = []
        for idx, line in enumerate(src.splitlines(), 1):
            m = re.match(r'^\s*\["((?:[^"\\]|\\.)*)"\]\s*=', line)
            if m:
                key = m.group(1)
                if key in seen:
                    duplicates.append((key, seen[key], idx))
                seen[key] = idx
        self.assertEqual(duplicates, [], f"Duplicate keys in zhCN.lua: {duplicates}")

        l = make_lua_locale_env("zhCN")
        empty_keys = list(
            l.eval(
                """
                (function()
                    local out = {}
                    for k, v in pairs(PTLocale.Translations) do
                        if type(v) ~= "string" or v == "" then
                            table.insert(out, k)
                        end
                    end
                    return out
                end)()
                """
            ).values()
        )
        self.assertEqual(empty_keys, [], f"Empty translations in zhCN.lua: {empty_keys}")

    def test_zhcn_format_specifier_parity(self):
        l = make_lua_locale_env("zhCN")
        mismatches = []
        trans = l.eval("PTLocale.Translations")
        for k, v in trans.items():
            k_specs = re.findall(r"%[sd]", k)
            v_specs = re.findall(r"%[sd]", v)
            if k_specs != v_specs:
                mismatches.append((k, v, k_specs, v_specs))
        self.assertEqual(mismatches, [], f"Format specifier mismatches: {mismatches}")

    def test_no_legacy_aura_localization_remains(self):
        l = make_lua_locale_env("zhCN")
        for sym in ("TA", "TranslateAura", "AuraArray", "AuraKeys", "AuraValues"):
            self.assertIsNone(l.eval(f"PTLocale.{sym}"), f"Legacy symbol PTLocale.{sym} should be removed")

        trans = l.eval("PTLocale.Translations")
        aura_keys = [k for k in trans.keys() if k.startswith("Aura.")]
        self.assertEqual(aura_keys, [], f"Legacy Aura.* keys remain in locale tables: {aura_keys}")

        offenders = []
        for rel in ADDON_LUA_FILES:
            src = (ROOT / rel).read_text(encoding="utf-8")
            if re.search(r"\bPTLocale\.(?:TA|TranslateAura|AuraArray|AuraKeys|AuraValues)\b", src):
                offenders.append(rel)
        self.assertEqual(offenders, [], f"Legacy PTLocale aura calls remain in: {offenders}")

    def test_all_explicit_translation_calls_covered_in_zhcn(self):
        l = make_lua_locale_env("zhCN")
        trans = set(l.eval("PTLocale.Translations").keys())
        missing = []
        for rel in ADDON_LUA_FILES:
            src = (ROOT / rel).read_text(encoding="utf-8")
            for m in re.finditer(r'\bT\(\s*"((?:[^"\\]|\\.)*)"\s*\)', src):
                key = bytes(m.group(1), "utf-8").decode("unicode_escape")
                if key not in trans:
                    missing.append((rel, f'T("{key}")'))
            for m in re.finditer(r'\bTK\(\s*"((?:[^"\\]|\\.)*)"', src):
                key = bytes(m.group(1), "utf-8").decode("unicode_escape")
                if key.endswith("."):
                    continue
                if key not in trans:
                    missing.append((rel, f'TK("{key}")'))
        self.assertEqual(missing, [], f"Missing explicit zhCN keys: {missing}")

    def test_override_bindings_localized_in_zhcn(self):
        l = make_lua_locale_env("zhCN")
        l.execute(
            """
            Puppeteer = {}
            function CreateFrame()
                return { SetScript = function() end, RegisterEvent = function() end }
            end
            """
        )
        l.execute((ROOT / "core/OverrideBindings.lua").read_text(encoding="utf-8"))
        self.assertEqual(l.eval("BINDING_HEADER_PUPPETEER"), "Puppeteer（请勿手动修改）")
        self.assertEqual(l.eval("BINDING_NAME_PUPPETEERBINDING1"), "动态绑定 1")
        self.assertEqual(l.eval("BINDING_NAME_PUPPETEERBINDING24"), "动态绑定 24")

    def test_self_bordered_buffs_uses_ptspells(self):
        src = (ROOT / "PTUnitFrame.lua").read_text(encoding="utf-8")
        self.assertIn("PTSpells.ResolveSet", src)
        self.assertNotIn("PTLocale.AuraKeys(selfBorderedBuffs)", src)

    def test_toc_has_zhcn_metadata(self):
        toc = (ROOT / "Puppeteer.toc").read_text(encoding="utf-8")
        self.assertIn("## Title-zhCN:", toc)
        self.assertIn("## Notes-zhCN:", toc)


if __name__ == "__main__":
    unittest.main()
