"""Verifica erros reais de entrada Lua sem abrir o jogo ou acessar saves."""
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from validate_game import ROOT, load_lupa


class BootTests(unittest.TestCase):
    def runtime(self):
        return load_lupa().LuaRuntime(unpack_returned_tuples=True)

    def run_entry(self, failure=None):
        lua = self.runtime()
        lua.globals().failure = failure
        lua.execute('''
            opened, logged, drawn, ran = {}, {}, false, false
            local director = {
                getWinSize = function() return {width=1136, height=640} end,
                runWithScene = function() drawn = true end,
            }
            local label = {
                setDimensions=function() end, setPosition=function() end,
            }
            cc = {
                FileUtils={getInstance=function() return {
                    setPopupNotify=function() end, addSearchPath=function() end,
                    getWritablePath=function() return "/teste/" end,
                } end},
                Director={getInstance=function() return director end},
                Scene={create=function() return {addChild=function() end} end},
                Label={createWithSystemFont=function() return label end},
            }
            io.open = function(path) opened[#opened+1] = path; return nil end
            os.getenv = function() return nil end
            print = function() end
            require = function(name)
                if failure == name then error("falha injetada: " .. name) end
                if name == "app.fonts" then return {install=function() end} end
                if name == "app.log" then return {
                    write=function(message) logged[#logged+1] = message end,
                } end
                if name == "app.MyApp" then return {create=function() return {
                    run=function(_, name) ran = name end,
                } end} end
                return true
            end
        ''')
        source = (ROOT / 'cliente/src/main.lua').read_text(encoding='utf-8-sig')
        return lua, lua.eval('function(source) return pcall(assert(loadstring(source))) end')(source)

    def test_boot_reports_failures_before_and_after_framework(self):
        for module in ('config', 'cocos.init', 'app.fonts', 'app.MyApp'):
            with self.subTest(module=module):
                lua, result = self.run_entry(module)
                self.assertFalse(result[0])
                self.assertIn('falha injetada: ' + module, result[1])
                self.assertTrue(lua.globals().drawn)
                self.assertEqual(lua.globals().opened[1], '/teste/gacha_boot.txt')
                self.assertIn(module, lua.globals().logged[1])

    def test_success_opens_main_scene_without_error_screen(self):
        lua, result = self.run_entry()
        self.assertTrue(result)
        self.assertEqual(lua.globals().ran, 'MainScene')
        self.assertFalse(lua.globals().drawn)
        self.assertIsNone(lua.globals().opened[1])

    def app(self):
        lua = self.runtime()
        lua.execute('''
            attempts = {}
            local base = {enterScene=function(_, name)
                attempts[#attempts+1] = name
                if name == "MainScene" and not breakMain then return "main view" end
                error("falha na cena " .. name)
            end}
            class = function(_, super) return {super=super} end
            cc = {load=function() return {AppBase=base} end}
            require = function() return {write=function() end} end
        ''')
        app = lua.execute((ROOT / 'cliente/src/app/MyApp.lua').read_text(encoding='utf-8-sig'))
        return lua, app

    def test_main_scene_failure_reaches_bootstrap(self):
        lua, app = self.app()
        lua.globals().breakMain = True
        ok, problem = lua.eval('function(app) return pcall(app.enterScene, app, "MainScene") end')(app)
        self.assertFalse(ok)
        self.assertIn('falha na cena MainScene', problem)
        self.assertIsNone(lua.globals().attempts[2])

    def test_navigation_failure_keeps_main_scene_fallback(self):
        lua, app = self.app()
        self.assertEqual(app.enterScene(app, 'ShopScene'), 'main view')
        self.assertEqual(list(lua.globals().attempts.values()), ['ShopScene', 'MainScene'])


if __name__ == '__main__':
    unittest.main()
