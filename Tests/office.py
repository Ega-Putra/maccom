from PIL import Image
from docx import Document
from openpyxl import Workbook,load_workbook
from openpyxl.drawing.image import Image as SheetImage
from pptx import Presentation
from zipfile import ZipFile
import sys,os
if len(sys.argv)==1:
 im=Image.effect_noise((2900,1700),45)
 im.save('photo.jpg',quality=96)
 im.save('art.png')
 d=Document();d.add_paragraph('Maccom');d.add_picture('photo.jpg');d.save('Word.docx')
 w=Workbook();w.active['A1']='=SUM(1,2)';w.active.add_image(SheetImage('art.png'),'B4');w.save('Excel.xlsx')
 p=Presentation();s=p.slides.add_slide(p.slide_layouts[0]);s.shapes.title.text='Maccom';s.shapes.add_picture('photo.jpg',0,0);p.save('Slide.pptx')
else:
 for name,reader in [('Word.docx',Document),('Excel.xlsx',load_workbook),('Slide.pptx',Presentation)]:
  for n in ['',' 2',' 3']:
   out=name.replace('.',f' - Compressed{n}.')
   with ZipFile(name) as a, ZipFile(out) as b:
    assert not b.testzip() and set(a.namelist())==set(b.namelist())
    for key in a.namelist():
     if '/media/' not in key: assert a.read(key)==b.read(key)
   r=reader(out)
   if name.startswith('Word'):assert r.paragraphs[0].text=='Maccom'
   if name.startswith('Excel'):assert r.active['A1'].value=='=SUM(1,2)'
   if name.startswith('Slide'):assert r.slides[0].shapes.title.text=='Maccom'
   print(out,os.stat(name).st_size,os.stat(out).st_size)
