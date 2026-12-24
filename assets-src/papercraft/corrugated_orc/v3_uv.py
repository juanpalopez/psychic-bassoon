"""re-pack the GAME uvs for a 512 atlas: more texels for eyes, plates, arrow; fewer for hidden and dark faces"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from shot import *
import bmesh, numpy as np
bpy.ops.wm.open_mainfile(filepath=f'{HERE}/out/game_uv.blend'); s=bpy.context.scene; bpy.context.view_layer.update()
obs={o.name:o for o in s.objects if o.type=='MESH'}
def weight(n,o,f,c,nn,mat,g):
    if mat=='cream': return 3.2
    if mat in('dark','bdark','lining'): return .22
    if n=='chest_armour': return 1.7 if g==1 else 1.0
    if n=='head': return 1.5 if mat=='olive_d' else 1.2 if mat!='tusk' else 1.0
    cc=o.matrix_world.inverted_safe()
    if n.startswith('shoulder'):
        ctr=orc.P(424 if n.endswith('R') else 966,721,350)/1057
        big=f.area*1057**2>2500
        return 1.55 if big and nn.dot(c-ctr)>.02 else .4
    if n in('belts','skirt'):
        ax=Vector((orc.S0-690,0,0))/1057; r=Vector((c.x-ax.x,c.y,0))
        return 1.15 if nn.dot(r)>0 else .3
    if n=='shield': return 1.3 if f.normal.x>-.5 else .4
    if n=='club': return .85
    k=dict(chest=.42,waist=.35,hips=.4,thigh_R=.7,thigh_L=.7,shin_R=.85,shin_L=.85,foot_R=.95,foot_L=.95).get(n,1.0)
    return k*(.45 if nn.z<-.8 or (n[:4] in('foot','shin','fist','fore') and nn.z>.8 and mat!='olive_e' and n[:4]!='fore') else 1)
for n,o in obs.items():
    bm=bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table(); L=bm.loops.layers.uv[0]; G=bm.faces.layers.int['grp']; done=set()
    for f0 in bm.faces:
        if f0.index in done: continue
        isl=[f0]; done.add(f0.index)
        for f in isl:
            for l in f.loops:
                a,b=l[L].uv,l.link_loop_next[L].uv
                for l2 in l.link_loops:
                    f2=l2.face
                    if f2.index in done: continue
                    if (l2[L].uv-b).length<1e-5 and (l2.link_loop_next[L].uv-a).length<1e-5: isl.append(f2); done.add(f2.index)
        A=sum(f.calc_area() for f in isl); U=0; w=0
        M=o.matrix_world; R3=M.to_3x3()
        for f in isl:
            p=[l[L].uv for l in f.loops]; U+=abs((p[1]-p[0]).cross(p[2]-p[0]))/2
            w+=f.calc_area()*weight(n,o,type('F',(),dict(area=f.calc_area(),normal=f.normal))(),M@f.calc_center_median(),(R3@f.normal).normalized(),orc.MATS[f.material_index],f[G])
        k=(w/A)*math.sqrt(A/max(U,1e-12)); cu=sum((l[L].uv for f in isl for l in f.loops),Vector((0,0)))/sum(3 for f in isl)
        for f in isl:
            for l in f.loops: l[L].uv=(l[L].uv-cu)*k*.2+cu
    bm.to_mesh(o.data)
bpy.ops.object.select_all(action='DESELECT')
for o in obs.values(): o.select_set(True)
bpy.context.view_layer.objects.active=obs['head']
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
bpy.ops.uv.pack_islands(rotate=True,margin=.0034,margin_method='FRACTION',shape_method='CONCAVE'); bpy.ops.object.mode_set(mode='OBJECT')
N=1024; cov=np.zeros((N,N),np.int16)
for o in obs.values():
    u=o.data.uv_layers[0].uv
    for f in o.data.polygons:
        t=np.array([u[i].vector[:] for i in f.loop_indices])*N
        a,b=np.floor(t.min(0)).astype(int),np.ceil(t.max(0)).astype(int); xs,ys=np.meshgrid(np.arange(a[0],b[0]+1)+.5,np.arange(a[1],b[1]+1)+.5)
        e=lambda p,q:(q[0]-p[0])*(ys-p[1])-(q[1]-p[1])*(xs-p[0]); w=[e(t[i],t[(i+1)%3]) for i in range(3)]
        m=((w[0]>1e-6)&(w[1]>1e-6)&(w[2]>1e-6))|((w[0]<-1e-6)&(w[1]<-1e-6)&(w[2]<-1e-6)); yy,xx=np.nonzero(m); yy+=a[1]; xx+=a[0]
        if len(yy) and (yy.min()<0 or xx.min()<0 or yy.max()>=N or xx.max()>=N): print('OK OUTSIDE',o.name); continue
        cov[yy,xx]+=1
print('OK v3 uv coverage %.3f overlap %d'%((cov>0).mean(),(cov>1).sum()))
bpy.ops.wm.save_as_mainfile(filepath=f'{HERE}/out/v3_uv.blend')
