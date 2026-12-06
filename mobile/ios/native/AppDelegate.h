#pragma once
#include "cocos2d.h"

class AppDelegate : private cocos2d::Application {
public:
    AppDelegate() = default;
    ~AppDelegate() override;
    void initGLContextAttrs() override;
    bool applicationDidFinishLaunching() override;
    void applicationDidEnterBackground() override;
    void applicationWillEnterForeground() override;
};

std::string GachaDocumentsPath();
std::string GachaBundlePath();
void GachaBootLog(const std::string& message);
void GachaReportStartupFailure(const std::string& message);
