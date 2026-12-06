#include "AppDelegate.h"
#include "CCLuaEngine.h"
#include "SimpleAudioEngine.h"
#include "lua_module_register.h"

USING_NS_CC;
using CocosDenshion::SimpleAudioEngine;

AppDelegate::~AppDelegate() { SimpleAudioEngine::end(); }

void AppDelegate::initGLContextAttrs() {
    GLContextAttrs attrs = {8, 8, 8, 8, 24, 8};
    GLView::setGLContextAttrs(attrs);
}

bool AppDelegate::applicationDidFinishLaunching() {
    Director::getInstance()->setAnimationInterval(1.0 / 60.0);
    auto files = FileUtils::getInstance();
    files->addSearchPath(GachaDocumentsPath(), true);
    files->addSearchPath(GachaDocumentsPath() + "res/", true);
    files->addSearchPath(GachaBundlePath(), false);
    files->addSearchPath(GachaBundlePath() + "src/", false);
    auto engine = LuaEngine::getInstance();
    ScriptEngineManager::getInstance()->setScriptEngine(engine);
    lua_module_register(engine->getLuaStack()->getLuaState());
    return engine->executeScriptFile("src/main.lua") == 0;
}

void AppDelegate::applicationDidEnterBackground() {
    Director::getInstance()->stopAnimation();
    SimpleAudioEngine::getInstance()->pauseBackgroundMusic();
}

void AppDelegate::applicationWillEnterForeground() {
    Director::getInstance()->startAnimation();
    SimpleAudioEngine::getInstance()->resumeBackgroundMusic();
}
