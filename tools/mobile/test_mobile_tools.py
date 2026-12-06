from pathlib import Path
import tempfile
import unittest
import zipfile
import prepare_engine
import resource_pack
import prepare_app
import plistlib
import artifact
import struct

class EnginePreparationTests(unittest.TestCase):
    def setUp(self):
        root=prepare_engine.ROOT/'tmp/mobile-ios/tests';root.mkdir(parents=True,exist_ok=True)
        self.temp=tempfile.TemporaryDirectory(dir=root)
        self.root=Path(self.temp.name).resolve()
        self.assertTrue(self.root.is_relative_to(root.resolve()))

    def tearDown(self):self.temp.cleanup()

    def test_zip_cannot_escape_destination(self):
        archive=self.root/'bad.zip'
        with zipfile.ZipFile(archive,'w') as z:z.writestr('../outside.txt','invalid')
        with self.assertRaises(ValueError):prepare_engine.extract(archive,self.root/'output')
        self.assertFalse((self.root/'outside.txt').exists())

    def test_dependency_extraction_keeps_ios_and_headers(self):
        archive=self.root/'vendor.zip'
        with zipfile.ZipFile(archive,'w') as z:
            z.writestr('vendor/lib/include/header.h','header')
            z.writestr('vendor/lib/prebuilt/ios/lib.a','ios')
            z.writestr('vendor/lib/prebuilt/win32/lib.a','windows')
        output=self.root/'out';prepare_engine.extract(archive,output,True,True)
        self.assertTrue((output/'lib/include/header.h').exists())
        self.assertTrue((output/'lib/prebuilt/ios/lib.a').exists())
        self.assertFalse((output/'lib/prebuilt/win32/lib.a').exists())

    def test_storage_patch_is_ios_only_and_idempotent(self):
        target=self.root/'extensions/assets-manager/AssetsManager.cpp';target.parent.mkdir(parents=True)
        target.write_text('#if (CC_TARGET_PLATFORM == CC_PLATFORM_WINRT) || (CC_TARGET_PLATFORM == CC_PLATFORM_WP8)\n    FileUtils::getInstance()->removeDirectory(_storagePath.c_str());\n#else\n    system(command.c_str());\n#endif',encoding='utf-8')
        prepare_engine.patch_sources(self.root);first=target.read_bytes()
        prepare_engine.patch_sources(self.root);self.assertEqual(target.read_bytes(),first)
        self.assertIn(b'CC_PLATFORM_IOS',first)
        self.assertIn(b'FileUtils::getInstance()->removeDirectory',first)
        self.assertIn(b'system(command.c_str())',first)

    def test_resource_pack_preserves_bytes_and_excludes_save(self):
        source=self.root/'res';(source/'hud').mkdir(parents=True)
        original=b'original-resource-contents'
        (source/'hud/item.bin').write_bytes(original)
        (source/'gacha_save.lua').write_text('private-player-save',encoding='utf-8')
        output=self.root/'GachaResources.zip'
        manifest=resource_pack.create_pack(source,output,'test-revision')
        self.assertEqual(manifest['file_count'],1)
        with zipfile.ZipFile(output) as archive:
            self.assertEqual(archive.read('res/hud/item.bin'),original)
            self.assertNotIn('res/gacha_save.lua',archive.namelist())
        with self.assertRaises(ValueError):resource_pack.create_pack(source,source/'wrong.zip')

    def test_ios_project_does_not_include_private_art_or_windows_runtime(self):
        document=prepare_app.project_document(self.root/'engine', [self.root/'public-engine.a'],
            {'bundle_id':'com.example.test','deployment_target':'15.0'}, self.root)
        document=plistlib.loads(plistlib.dumps(document))
        objects=document['objects']
        resources=next(o for o in objects.values() if o['isa']=='PBXResourcesBuildPhase')
        paths=[objects[objects[file]['fileRef']]['path'] for file in resources['files']]
        self.assertEqual({Path(p).name for p in paths},{'src','LaunchScreen.storyboard'})
        self.assertFalse(any('cliente/res' in p or 'runtime/win32' in p for p in paths))
        target=next(o for o in objects.values() if o['isa']=='PBXNativeTarget')
        self.assertEqual(target['dependencies'],[])

    def test_ipa_validation_rejects_wrong_architecture_and_private_resources(self):
        ipa=self.root/'test.ipa'
        def write(cpu=0x100000c, resource=False):
            with zipfile.ZipFile(ipa,'w') as archive:
                prefix='Payload/GachaTeste.app/'
                archive.writestr(prefix+'Info.plist',plistlib.dumps({'CFBundleExecutable':'GachaTeste'}))
                archive.writestr(prefix+'GachaTeste',struct.pack('<II',0xfeedfacf,cpu))
                archive.writestr(prefix+'src/main.lua','return true')
                if resource:archive.writestr(prefix+'res/private.bin','local-only')
        write();self.assertEqual(artifact.validate_ipa(ipa)['CFBundleExecutable'],'GachaTeste')
        write(cpu=7)
        with self.assertRaises(ValueError):artifact.validate_ipa(ipa)
        write(resource=True)
        with self.assertRaises(ValueError):artifact.validate_ipa(ipa)

    def test_private_key_is_never_created_inside_repository(self):
        key=self.root/'artifact-private.pem'
        with self.assertRaises(ValueError):artifact.initialize(key,self.root/'cert.pem')
        self.assertFalse(key.exists())

if __name__=='__main__':unittest.main()
