#import "AppController.h"
#import "ResourceImporter.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#include "AppDelegate.h"
#include "platform/ios/CCEAGLView-ios.h"
#include <memory>

std::string GachaDocumentsPath() {
    return std::string([NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject UTF8String]) + "/";
}
std::string GachaBundlePath() { return std::string(NSBundle.mainBundle.resourcePath.UTF8String) + "/"; }

@interface GameController : UIViewController
@property(nonatomic,strong) UIView *glView;
@end
@implementation GameController
- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return UIInterfaceOrientationMaskLandscape; }
- (BOOL)prefersStatusBarHidden { return YES; }
- (BOOL)prefersHomeIndicatorAutoHidden { return YES; }
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.glView.frame = UIEdgeInsetsInsetRect(self.view.bounds, self.view.safeAreaInsets);
}
@end

@interface AppController ()
@property(nonatomic,strong) UILabel *status;
@property(nonatomic,strong) UIButton *importButton;
@property(nonatomic,assign) BOOL gameStarted;
- (void)showStartupFailure:(NSString *)message;
@end

@implementation AppController {
    std::unique_ptr<AppDelegate> _game;
}

- (NSURL *)documents {
    return [NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    NSDictionary *info = NSBundle.mainBundle.infoDictionary;
    NSString *build = [NSString stringWithFormat:@"Aplicativo: abertura; versao %@; build %@",
        info[@"CFBundleShortVersionString"], info[@"CFBundleVersion"]];
    GachaBootLog(build.UTF8String);
    _game.reset(new AppDelegate());
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    GameController *controller = [GameController new];
    controller.view.backgroundColor = [UIColor colorWithRed:.08 green:.10 blue:.15 alpha:1];
    self.window.rootViewController = controller;
    UILabel *title = [UILabel new]; title.text = @"Gacha — teste pessoal";
    title.font = [UIFont boldSystemFontOfSize:25]; title.textColor = UIColor.whiteColor;
    self.status = [UILabel new]; self.status.text = @"Importe o arquivo GachaResources.zip preparado no computador.\nAs ilustrações e os sons permanecem os originais do seu protótipo.";
    self.status.numberOfLines = 0; self.status.textAlignment = NSTextAlignmentCenter;
    self.status.textColor = [UIColor colorWithWhite:.9 alpha:1];
    self.importButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.importButton setTitle:@"Importar recursos do jogo" forState:UIControlStateNormal];
    self.importButton.titleLabel.font = [UIFont boldSystemFontOfSize:19];
    [self.importButton addTarget:self action:@selector(chooseResources) forControlEvents:UIControlEventTouchUpInside];
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[title,self.status,self.importButton]];
    stack.axis = UILayoutConstraintAxisVertical; stack.spacing = 20; stack.alignment = UIStackViewAlignmentCenter;
    stack.translatesAutoresizingMaskIntoConstraints = NO; [controller.view addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.centerXAnchor constraintEqualToAnchor:controller.view.safeAreaLayoutGuide.centerXAnchor],
        [stack.centerYAnchor constraintEqualToAnchor:controller.view.safeAreaLayoutGuide.centerYAnchor],
        [stack.widthAnchor constraintLessThanOrEqualToConstant:620],
        [stack.leadingAnchor constraintGreaterThanOrEqualToAnchor:controller.view.safeAreaLayoutGuide.leadingAnchor constant:24],
        [stack.trailingAnchor constraintLessThanOrEqualToAnchor:controller.view.safeAreaLayoutGuide.trailingAnchor constant:-24]
    ]];
    [self.window makeKeyAndVisible];
    NSURL *pending = [self.documents URLByAppendingPathComponent:@"GachaResources.zip"];
    NSURL *installed = [self.documents URLByAppendingPathComponent:@"res/gacha-resources.json"];
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([NSFileManager.defaultManager fileExistsAtPath:pending.path]) [self importArchive:pending];
        else if ([NSFileManager.defaultManager fileExistsAtPath:installed.path]) [self startGame];
    });
    return YES;
}

- (void)chooseResources {
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc]
        initForOpeningContentTypes:@[UTTypeZIP] asCopy:YES];
    picker.delegate = self;
    [self.window.rootViewController presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    if (urls.count) [self importArchive:urls.firstObject];
}

- (void)importArchive:(NSURL *)url {
    self.importButton.enabled = NO; self.status.text = @"Verificando e importando os recursos…";
    BOOL scoped = [url startAccessingSecurityScopedResource];
    NSURL *documents = self.documents;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0), ^{
        NSError *error = nil;
        BOOL installed = [ResourceImporter install:url documents:documents progress:^(double value) {
            dispatch_async(dispatch_get_main_queue(), ^{ self.status.text = [NSString stringWithFormat:@"Importando recursos: %.0f%%",value*100]; });
        } error:&error];
        if (scoped) [url stopAccessingSecurityScopedResource];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (installed) {
                if ([url.path isEqualToString:[documents URLByAppendingPathComponent:@"GachaResources.zip"].path])
                    [NSFileManager.defaultManager removeItemAtURL:url error:nil];
                [self startGame];
            } else { self.status.text = error.localizedDescription ?: @"Não foi possível importar o pacote."; self.importButton.enabled = YES; }
        });
    });
}

- (void)startGame {
    if (self.gameStarted) return;
    self.gameStarted = YES;
    GachaBootLog("Aplicativo: preparando contexto grafico");
    cocos2d::Application::getInstance()->initGLContextAttrs();
    cocos2d::GLViewImpl::convertAttrs();
    GameController *controller = [GameController new]; controller.view.backgroundColor = UIColor.blackColor;
    self.window.rootViewController = controller; [self.window layoutIfNeeded]; [controller.view layoutIfNeeded];
    CGRect frame = UIEdgeInsetsInsetRect(controller.view.bounds,controller.view.safeAreaInsets);
    if (frame.size.width <= 0 || frame.size.height <= 0) {
        GachaReportStartupFailure("A area de desenho do jogo ficou sem tamanho.");
        return;
    }
    CCEAGLView *view = [CCEAGLView viewWithFrame:frame pixelFormat:(__bridge NSString *)cocos2d::GLViewImpl::_pixelFormat
        depthFormat:cocos2d::GLViewImpl::_depthFormat preserveBackbuffer:NO sharegroup:nil multiSampling:NO numberOfSamples:0];
    if (!view) {
        GachaReportStartupFailure("Nao foi possivel criar o contexto grafico do jogo.");
        return;
    }
    view.multipleTouchEnabled = YES; controller.glView = view; [controller.view addSubview:view];
    cocos2d::Director::getInstance()->setOpenGLView(cocos2d::GLViewImpl::createWithEAGLView((__bridge void *)view));
    cocos2d::Application::getInstance()->run();
}

- (void)showStartupFailure:(NSString *)message {
    self.gameStarted = NO;
    UIViewController *controller = [GameController new];
    controller.view.backgroundColor = [UIColor colorWithRed:.08 green:.10 blue:.15 alpha:1];
    UITextView *report = [UITextView new];
    report.backgroundColor = UIColor.clearColor;
    report.textColor = UIColor.whiteColor;
    report.font = [UIFont systemFontOfSize:17];
    report.editable = NO;
    report.text = [@"Nao foi possivel iniciar o jogo.\n\n" stringByAppendingString:message];
    report.translatesAutoresizingMaskIntoConstraints = NO;
    [controller.view addSubview:report];
    [NSLayoutConstraint activateConstraints:@[
        [report.topAnchor constraintEqualToAnchor:controller.view.safeAreaLayoutGuide.topAnchor constant:20],
        [report.bottomAnchor constraintEqualToAnchor:controller.view.safeAreaLayoutGuide.bottomAnchor constant:-20],
        [report.leadingAnchor constraintEqualToAnchor:controller.view.safeAreaLayoutGuide.leadingAnchor constant:20],
        [report.trailingAnchor constraintEqualToAnchor:controller.view.safeAreaLayoutGuide.trailingAnchor constant:-20]
    ]];
    self.window.rootViewController = controller;
}

- (void)applicationDidEnterBackground:(UIApplication *)application {
    if (self.gameStarted) cocos2d::Application::getInstance()->applicationDidEnterBackground();
}
- (void)applicationWillEnterForeground:(UIApplication *)application {
    if (self.gameStarted) cocos2d::Application::getInstance()->applicationWillEnterForeground();
}
@end

void GachaReportStartupFailure(const std::string& message) {
    GachaBootLog("Falha de inicializacao: " + message);
    NSString *text = [[NSString alloc] initWithBytes:message.data() length:message.size() encoding:NSUTF8StringEncoding];
    dispatch_async(dispatch_get_main_queue(), ^{
        AppController *delegate = (AppController *)UIApplication.sharedApplication.delegate;
        [delegate showStartupFailure:text ?: @"Erro de inicializacao sem descricao."];
    });
}
