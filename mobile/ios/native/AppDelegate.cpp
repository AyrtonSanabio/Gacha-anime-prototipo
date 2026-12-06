#include "AppDelegate.h"
#include "CCLuaEngine.h"
#include "SimpleAudioEngine.h"
#include "lua_module_register.h"
#include <fstream>

USING_NS_CC;
using CocosDenshion::SimpleAudioEngine;

namespace {
std::string startupError;

int startupTraceback(lua_State *state) {
    const char *message = lua_tostring(state, 1);
    lua_getglobal(state, "debug");
    if (lua_istable(state, -1)) {
        lua_getfield(state, -1, "traceback");
        if (lua_isfunction(state, -1)) {
            lua_pushstring(state, message ? message : "Erro Lua sem descricao");
            lua_pushinteger(state, 2);
            lua_call(state, 2, 1);
            startupError = lua_tostring(state, -1);
            return 1;
        }
    }
    startupError = message ? message : "Erro Lua sem descricao";
    lua_pushstring(state, startupError.c_str());
    return 1;
}
}

void GachaBootLog(const std::string& message) {
    std::ofstream log(GachaDocumentsPath() + "gacha_native_boot.txt", std::ios::app);
    if (log) log << message << "\n";
}

AppDelegate::~AppDelegate() { SimpleAudioEngine::end(); }

void AppDelegate::initGLContextAttrs() {
    GLContextAttrs attrs = {8, 8, 8, 8, 24, 8};
    GLView::setGLContextAttrs(attrs);
}

bool AppDelegate::applicationDidFinishLaunching() {
    GachaBootLog("Motor: iniciando Lua");
    Director::getInstance()->setAnimationInterval(1.0 / 60.0);
    auto files = FileUtils::getInstance();
    files->addSearchPath(GachaDocumentsPath(), true);
    files->addSearchPath(GachaDocumentsPath() + "res/", true);
    files->addSearchPath(GachaBundlePath(), false);
    files->addSearchPath(GachaBundlePath() + "src/", false);
    auto engine = LuaEngine::getInstance();
    ScriptEngineManager::getInstance()->setScriptEngine(engine);
    auto stack = engine->getLuaStack();
    auto state = stack->getLuaState();
    lua_module_register(state);
    GachaBootLog("Motor: modulos Lua registrados");
    // A entrada deve pertencer a este instalador. Um main.lua temporario em
    // Documents/src, usado no diagnostico USB, nao pode ocultar uma atualizacao.
    const auto entry = files->fullPathForFilename(GachaBundlePath() + "src/main.lua");
    if (entry.empty()) {
        GachaReportStartupFailure("O aplicativo nao encontrou src/main.lua no instalador.");
        return false;
    }
    const auto source = files->getStringFromFile(entry);
    if (source.empty()) {
        GachaBootLog("ERRO: entrada Lua ausente ou vazia");
        GachaReportStartupFailure("O aplicativo nao encontrou src/main.lua.");
        return false;
    }
    startupError.clear();
    lua_pushcfunction(state, startupTraceback);
    lua_setglobal(state, "__G__TRACKBACK__");
    const int initialTop = lua_gettop(state);
    const int loadStatus = stack->luaLoadBuffer(state, source.data(), (int)source.size(), entry.c_str());
    if (loadStatus != 0) {
        const char *message = lua_tostring(state, -1);
        startupError = message ? message : "Nao foi possivel compilar a entrada Lua";
    } else {
        // executeFunction retorna zero inclusive em caso de erro no Cocos 3.5.
        // O callback acima preserva o erro antes de o motor limpar a pilha.
        stack->executeFunction(0);
    }
    lua_settop(state, initialTop);
    if (!startupError.empty()) {
        GachaBootLog("ERRO LUA: " + startupError);
        GachaReportStartupFailure(startupError);
        return false;
    }
    GachaBootLog("Motor: entrada Lua executada");
    return true;
}

void AppDelegate::applicationDidEnterBackground() {
    Director::getInstance()->stopAnimation();
    SimpleAudioEngine::getInstance()->pauseBackgroundMusic();
}

void AppDelegate::applicationWillEnterForeground() {
    Director::getInstance()->startAnimation();
    SimpleAudioEngine::getInstance()->resumeBackgroundMusic();
}
