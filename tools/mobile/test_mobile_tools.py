from pathlib import Path
import tempfile
import unittest
import zipfile
import prepare_engine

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

if __name__=='__main__':unittest.main()
