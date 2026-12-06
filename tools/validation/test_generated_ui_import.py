"""Contratos do importador para arquivos recebidos durante a geracao externa."""
from io import BytesIO
from pathlib import Path
import os
import sys
import tempfile
import time
import unittest
from PIL import Image

sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import import_generated_ui as importer

def fixture(mode):
    image=Image.new(mode,(12,10),(50,80,120,0) if mode=='RGBA' else (50,80,120))
    if mode=='RGBA':
        image.putpixel((5,4),(255,255,255,255))
    out=BytesIO();image.save(out,format='PNG');return out.getvalue()

class GeneratedImportTests(unittest.TestCase):
    def test_opaque_background_keeps_full_canvas(self):
        crop=importer.image_crop(fixture('RGB'),{'id':'BACKGROUND','width':12,'height':10,'alpha_requested':False})
        self.assertEqual(crop,{'x':0,'y':0,'width':12,'height':10})

    def test_icon_requires_alpha_and_crop_keeps_padding(self):
        job={'id':'ICON','width':12,'height':10,'alpha_requested':True}
        self.assertEqual(importer.image_crop(fixture('RGBA'),job),{'x':3,'y':2,'width':5,'height':5})
        with self.assertRaisesRegex(ValueError,'Transparencia obrigatoria'):
            importer.image_crop(fixture('RGB'),job)

    def test_dimensions_and_missing_iend_are_rejected(self):
        with self.assertRaisesRegex(ValueError,'Dimensoes'):
            importer.image_crop(fixture('RGB'),{'id':'WRONG','width':8,'height':8,'alpha_requested':False})
        with self.assertRaisesRegex(ValueError,'IEND'):
            importer.image_crop(fixture('RGB')[:-12],{'id':'PARTIAL','width':12,'height':10,'alpha_requested':False})

    def test_scan_distinguishes_recent_and_incomplete_files(self):
        temporary_root=importer.ROOT/'tmp';temporary_root.mkdir(exist_ok=True)
        with tempfile.TemporaryDirectory(dir=temporary_root) as folder:
            root=Path(folder).resolve();self.assertTrue(root.is_relative_to(temporary_root.resolve()))
            recent=root/'recent.png';recent.write_bytes(fixture('RGBA'))
            partial=root/'partial.png';partial.write_bytes(fixture('RGB')[:-12])
            old=time.time()-10;os.utime(partial,(old,old))
            states={row['file']:row['status'] for row in importer.scan(root)}
            self.assertEqual(states['recent.png'],'EM_GRAVACAO')
            self.assertEqual(states['partial.png'],'INCOMPLETO')

if __name__=='__main__':unittest.main()
