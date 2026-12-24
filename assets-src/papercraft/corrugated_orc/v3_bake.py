"""bake card colour (no light, no shadow) and a material-id map from HIGH onto the v3 uvs. arg: col | id"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from shot import *
import bmesh
mode=sys.argv[-1]; RES=2048
bpy.ops.wm.open_mainfile(filepath=f'{HERE}/out/v3_uv.blend'); s=bpy.context.scene
game={o.name:o for o in s.objects if o.type=='MESH'}
for n,o in game.items(): o.name='g_'+n
for m in list(bpy.data.materials):
    if m.name.startswith('card_'): m.name='old_'+m.name[5:]
orc.TEXDIR='tex_v3'; orc.AO='flute'; orc.BEV=1.25
orc.TSIZE=dict(olive=230.,brown=230.,tan=120.)
orc.COL.update(olive_d=(.30,.24,.07),olive_e=(.74,.63,.27),brown_e=(.70,.46,.30),tan_e=(.95,.72,.47))
hc=bpy.data.collections.new('high'); s.collection.children.link(hc); hi,_=orc.build(True,hc)
for d in(hi,game):
    for i,n in enumerate(('club','shield')): d[n].parent=None; d[n].location=(0,4+3*i,0); d[n].rotation_euler=(0,0,0)
cycles(s,16 if mode=='col' else 1); s.cycles.use_denoising=False
if mode=='col':   # heavier card for shield and club
    def swap(o,pairs):
        for i,m in enumerate(o.data.materials):
            for key,img,size in pairs:
                if m.name.startswith('card_'+key) and m.node_tree and any(x.type=='TEX_IMAGE' for x in m.node_tree.nodes):
                    c=bpy.data.materials.get(m.name+'_x') or m.copy(); c.name=m.name+'_x'
                    for x in c.node_tree.nodes:
                        if x.type=='TEX_IMAGE': x.image=bpy.data.images.load(f'{HERE}/tex_v3/{img}.png',check_existing=True)
                        if x.type=='MAPPING': x.inputs['Scale'].default_value=(orc.SC/size,)*3
                    o.data.materials[i]=c
    swap(hi['shield'],(('brown','shieldb',230.),('tan','rim',120.),('flute','rim',120.)))
for m in bpy.data.materials:
    if not m.name.startswith('card_') or not m.node_tree: continue
    nt=m.node_tree; b=nt.nodes.get('Principled BSDF'); out=[n for n in nt.nodes if n.type=='OUTPUT_MATERIAL'][0]; e=nt.nodes.new('ShaderNodeEmission'); l=b.inputs['Base Color'].links
    if mode=='id': k=orc.MATS.index(m.name[5:].replace('_x','')); e.inputs[0].default_value=((k+1)/20,0,0,1)
    elif l: nt.links.new(l[0].from_socket,e.inputs[0])
    else: e.inputs[0].default_value=b.inputs['Base Color'].default_value
    nt.links.new(e.outputs[0],out.inputs[0])
img=bpy.data.images.new('b',RES,RES,float_buffer=(mode=='id')); 
if mode=='id': img.colorspace_settings.name='Non-Color'
gm=bpy.data.materials.new('orc_card'); gm.use_nodes=True; nt=gm.node_tree; t=nt.nodes.new('ShaderNodeTexImage'); t.image=img; nt.nodes.active=t
for o in game.values():
    o.data.materials.clear(); o.data.materials.append(gm); o.visible_shadow=False; o.visible_diffuse=False; o.visible_glossy=False
    for f in o.data.polygons: f.material_index=0; f.use_smooth=False
EX=dict(chest_armour=.010,belts=.011,head=.0045,fist_L=.006,fist_R=.006,shoulder_plate_R=.006,shoulder_plate_L=.006)
def sub(o,g):
    bm=bmesh.new(); bm.from_mesh(o.data); L=bm.faces.layers.int['grp']
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if f[L]!=g],context='FACES'); me=o.data.copy(); bm.to_mesh(me)
    q=bpy.data.objects.new('sub',me); s.collection.objects.link(q); q.matrix_world=o.matrix_world.copy(); return q
bpy.context.view_layer.update()
for n,o in sorted(game.items(),key=lambda x:x[0] in ARM):
    for k in ARM: hi[k].hide_render=(n not in ARM)
    jobs=[(hi[n],o)]
    if n in('head','belts','chest_armour'):
        ids=sorted({d.value for d in o.data.attributes['grp'].data}); jobs=[(sub(hi[n],g),sub(o,g)) for g in ids]; hi[n].hide_render=True
        for a,b in jobs: b.visible_shadow=False; b.visible_diffuse=False
    for a,b in jobs:
        bpy.ops.object.select_all(action='DESELECT'); a.select_set(True); b.select_set(True); bpy.context.view_layer.objects.active=b
        bpy.ops.object.bake(type='EMIT',use_selected_to_active=True,cage_extrusion=EX.get(n,.0048),max_ray_distance=.03,use_clear=False,margin=8,margin_type='EXTEND')
    hi[n].hide_render=False
    if len(jobs)>1:
        for a,b in jobs: bpy.data.objects.remove(a); bpy.data.objects.remove(b)
import numpy as np
a=np.array(img.pixels[:],np.float32).reshape(RES,RES,4)
np.save(f'{HERE}/out/v3_{mode}.npy',a[...,:3] if mode=='col' else a[...,0]); print('OK baked',mode,a[...,:3].max())
