import bpy,sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from orc import HERE
A=os.path.join(os.environ['KINGDOM_ART'],'foes/corrugated-orc/')
import glob
for n,d in (('body','v2/models/raw/body'),('chest_armour','v2/models/raw/chest_armour'),('belts_skirt','v2/models/raw/belts_skirt'),('shoulder_plate','v2/models/raw/shoulder_plate'),('shield','models/raw/shield'),('club','models/raw/club')):
    L=glob.glob(A+d+'/*.glb') or glob.glob(A+'v2/'+d+'/*.glb')
    print('OK',n,[os.path.basename(x) for x in L])
    for p in L[:1]:
        bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=p)
        for o in bpy.data.objects:
            if o.type=='MESH':
                W=[o.matrix_world@v.co for v in o.data.vertices]; print('OK  ',o.name[:20],len(o.data.polygons),[round(min(p[i] for p in W),3) for i in range(3)],[round(max(p[i] for p in W),3) for i in range(3)])
        for i in bpy.data.images:
            if i.size[0]>0: print('OK   img',i.name[:30],list(i.size)); i.filepath_raw=f'{HERE}/tripo/{n}_{i.name[:12].replace("/","_")}.png'; i.file_format='PNG'; i.save()
        bpy.ops.object.select_all(action='DESELECT'); bpy.ops.wm.save_as_mainfile(filepath=f'{HERE}/tripo/{n}.blend')
