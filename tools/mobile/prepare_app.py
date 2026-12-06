"""Gera um projeto iOS isolado, sem copiar as artes privadas para o Mac."""
from __future__ import annotations
import argparse
import hashlib
import json
from pathlib import Path
import plistlib
import subprocess

ROOT = Path(__file__).resolve().parents[2]
FRAMEWORKS = (
    'UIKit', 'Foundation', 'CoreFoundation', 'CoreGraphics', 'QuartzCore',
    'OpenGLES', 'OpenAL', 'AudioToolbox', 'AVFoundation', 'CoreText', 'ImageIO',
    'Security', 'MediaPlayer', 'CoreMotion', 'CFNetwork', 'SystemConfiguration',
    'UniformTypeIdentifiers', 'GameController',
)


def project_document(engine, libraries, config, root=ROOT):
    """Plist PBX padrao; somente fontes nativas e pasta Lua entram nos recursos."""
    objects = {}

    def add(label, isa, **values):
        key = hashlib.sha256(label.encode()).hexdigest()[:24].upper()
        if key in objects:
            raise ValueError('Objeto PBX duplicado: ' + label)
        objects[key] = dict(isa=isa, **values)
        return key

    def reference(label, path, kind, tree='<absolute>'):
        return add(label, 'PBXFileReference', path=str(path), sourceTree=tree,
                   lastKnownFileType=kind)

    def phase(label, isa, refs):
        files = [add(label + ':' + ref, 'PBXBuildFile', fileRef=ref) for ref in refs]
        return add(label, isa, buildActionMask=2147483647, files=files,
                   runOnlyForDeploymentPostprocessing=0)

    native = root / 'mobile/ios/native'
    sources = [reference('source:' + name, native / name, kind) for name, kind in (
        ('main.m', 'sourcecode.c.objc'), ('AppController.mm', 'sourcecode.cpp.objcpp'),
        ('AppDelegate.cpp', 'sourcecode.cpp.cpp'),
        ('ResourceImporter.mm', 'sourcecode.cpp.objcpp'),
    )]
    resources = [
        reference('lua', root / 'cliente/src', 'folder'),
        reference('launch', root / 'mobile/ios/LaunchScreen.storyboard', 'file.storyboard'),
    ]
    links = [reference('lib:' + str(path), path, 'archive.ar') for path in libraries]
    links += [reference('framework:' + name,
                        'System/Library/Frameworks/' + name + '.framework',
                        'wrapper.framework', 'SDKROOT') for name in FRAMEWORKS]
    links += [reference('system:' + name, 'usr/lib/lib' + name + '.tbd',
                        'sourcecode.text-based-dylib-definition', 'SDKROOT')
              for name in ('z', 'iconv', 'sqlite3', 'c++')]
    phases = [phase('Sources', 'PBXSourcesBuildPhase', sources),
              phase('Frameworks', 'PBXFrameworksBuildPhase', links),
              phase('Resources', 'PBXResourcesBuildPhase', resources)]
    app = reference('app', 'GachaTeste.app', 'wrapper.application', 'BUILT_PRODUCTS_DIR')
    products = add('products', 'PBXGroup', children=[app], name='Products', sourceTree='<group>')
    group = add('main-group', 'PBXGroup', children=sources + resources + links + [products],
                sourceTree='<group>')
    includes = [native, engine, engine / 'cocos', engine / 'cocos/platform', engine / 'cocos/platform/ios',
                engine / 'cocos/audio/include', engine / 'cocos/editor-support',
                engine / 'extensions', engine / 'external',
                engine / 'external/chipmunk/include/chipmunk',
                engine / 'external/lua/luajit/include', engine / 'external/lua/tolua',
                engine / 'cocos/scripting/lua-bindings/manual',
                engine / 'cocos/scripting/lua-bindings/auto',
                engine / 'templates/lua-template-default/frameworks/runtime-src/Classes']
    settings = dict(
        SDKROOT='iphoneos', ARCHS='arm64', VALID_ARCHS='arm64', ALWAYS_SEARCH_USER_PATHS='NO',
        PRODUCT_NAME='GachaTeste', PRODUCT_BUNDLE_IDENTIFIER=config['bundle_id'],
        INFOPLIST_FILE=str(root / 'mobile/ios/Info.plist'),
        IPHONEOS_DEPLOYMENT_TARGET=config['deployment_target'],
        TARGETED_DEVICE_FAMILY='1,2', CLANG_ENABLE_OBJC_ARC='YES',
        CLANG_CXX_LANGUAGE_STANDARD='gnu++11', CLANG_CXX_LIBRARY='libc++',
        GCC_C_LANGUAGE_STANDARD='gnu11', CODE_SIGNING_ALLOWED='NO',
        CODE_SIGNING_REQUIRED='NO', CODE_SIGN_IDENTITY='', ENABLE_BITCODE='NO',
        GCC_PREPROCESSOR_DEFINITIONS=['NDEBUG', 'USE_FILE32API', 'CC_LUA_ENGINE_ENABLED=1',
                                      'CC_ENABLE_CHIPMUNK_INTEGRATION=1', 'CC_TARGET_OS_IPHONE'],
        HEADER_SEARCH_PATHS=[str(path) for path in includes],
        LIBRARY_SEARCH_PATHS=sorted({str(path.parent) for path in libraries}),
        OTHER_LDFLAGS=['-ObjC'], DEBUG_INFORMATION_FORMAT='dwarf',
        ENABLE_USER_SCRIPT_SANDBOXING='YES', GENERATE_INFOPLIST_FILE='NO',
    )
    build = add('release', 'XCBuildConfiguration', name='Release', buildSettings=settings)
    configurations = add('configurations', 'XCConfigurationList', buildConfigurations=[build],
                         defaultConfigurationIsVisible=0, defaultConfigurationName='Release')
    target = add('target', 'PBXNativeTarget', name='GachaTeste', productName='GachaTeste',
                 productReference=app, productType='com.apple.product-type.application',
                 buildConfigurationList=configurations, buildPhases=phases,
                 buildRules=[], dependencies=[])
    project_config = add('project-release', 'XCBuildConfiguration', name='Release', buildSettings={})
    project_configs = add('project-configs', 'XCConfigurationList',
                         buildConfigurations=[project_config], defaultConfigurationIsVisible=0,
                         defaultConfigurationName='Release')
    project = add('project', 'PBXProject', buildConfigurationList=project_configs,
                  compatibilityVersion='Xcode 14.0', developmentRegion='pt_BR',
                  hasScannedForEncodings=0, knownRegions=['pt_BR', 'en', 'Base'],
                  mainGroup=group, productRefGroup=products, projectDirPath='',
                  projectRoot='', targets=[target])
    return dict(archiveVersion='1', classes={}, objectVersion='56', objects=objects, rootObject=project)


def ios_libraries(engine, output):
    libraries = []
    for name in ('libcocos2d iOS.a', 'libluacocos2d iOS.a'):
        matches = list((output / 'build').rglob(name))
        if len(matches) != 1:
            raise ValueError('Biblioteca compilada ausente ou ambigua: ' + name)
        libraries.append(matches[0])
    for path in sorted((engine / 'external').rglob('*.a')):
        if path.parent.name != 'ios':
            continue
        architectures = subprocess.check_output(['xcrun', 'lipo', '-archs', str(path)], text=True).split()
        if 'arm64' in architectures:
            libraries.append(path)
    if not any(path.name == 'liblua.a' for path in libraries):
        raise ValueError('Runtime Lua arm64 ausente')
    return libraries


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--engine', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    engine, output = args.engine.resolve(), args.output.resolve()
    config = json.loads((ROOT / 'mobile/ios/build-config.json').read_text(encoding='utf-8'))
    project = output / 'app-project/GachaTeste.xcodeproj'
    project.mkdir(parents=True, exist_ok=True)
    document = project_document(engine, ios_libraries(engine, output), config)
    (project / 'project.pbxproj').write_bytes(plistlib.dumps(document, sort_keys=False))
    print(project)


if __name__ == '__main__':
    main()
