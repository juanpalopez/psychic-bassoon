import sys,os,random; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from shot import *
import bmesh
from mathutils.bvhtree import BVHTree
from mathutils import Euler
R=math.radians
def cull(obs):
    dirs=[]; n=160
    for i in range(n):
        z=1-2*(i+.5)/n; a=i*2.399963; q=math.sqrt(1-z*z); dirs.append(Vector((q*math.cos(a),q*math.sin(a),z)))
    dirs=[d for d in dirs if d.z>-.75]
    poses=[{}, {'upper_arm_R':(0,-60,0),'forearm_R':(0,-80,0),'upper_arm_L':(0,40,0),'forearm_L':(0,-40,0),'thigh_R':(0,30,0),'thigh_L':(0,-35,0),'shin_L':(0,40,0),'head':(0,10,15)},
           {'upper_arm_R':(20,30,0),'upper_arm_L':(-20,-60,0),'forearm_L':(0,-90,-30),'forearm_R':(0,-20,0),'thigh_R':(0,-35,0),'shin_R':(0,40,0),'thigh_L':(0,30,0),'head':(0,-10,-15),'fist_R':(0,20,0),'foot_L':(0,15,0),'foot_R':(0,-15,0)}]
    seen={n:set() for n in obs}
    for pose in poses:
        for n,o in obs.items():
            if n not in('club','shield'): o.rotation_euler=[R(a) for a in pose.get(n,(0,0,0))]
        bpy.context.view_layer.update()
        for bare in(True,False):
            use=[n for n in obs if n not in('club','shield') and not(bare and n in ARM)]
            V=[];F=[];own=[]
            for n in use:
                me=obs[n].data; b=len(V); V+=[obs[n].matrix_world@v.co for v in me.vertices]
                for f in me.polygons: F.append([b+i for i in f.vertices]); own.append((n,f.index))
            T=BVHTree.FromPolygons(V,F)
            for (n,i),f in zip(own,F):
                if i in seen[n]: continue
                P=[V[k] for k in f]; c=sum(P,Vector())/len(P); nn=(P[1]-P[0]).cross(P[2]-P[0]).normalized()
                two=n in ARM
                pts=[c]+[c.lerp(p,.8) for p in P]+[c.lerp(P[k].lerp(P[k-1],w),.975) for k in range(len(P)) for w in(0,.12,.25,.38,.5,.62,.75,.88)]
                ok=False
                for d in dirs:
                    if d.dot(nn)<.08: continue
                    if any(T.ray_cast(p+nn*.0006,d)[0] is None for p in pts): ok=True;break
                if ok: seen[n].add(i)
    for n in('club','shield'):   # alone
        me=obs[n].data; T=BVHTree.FromPolygons([v.co for v in me.vertices],[list(f.vertices) for f in me.polygons])
        for f in me.polygons:
            if any(d.dot(f.normal)>.08 and T.ray_cast(p+f.normal*.0006,d)[0] is None for d in dirs for p in [f.center]+[f.center.lerp(me.vertices[k].co,.8) for k in f.vertices]): seen[n].add(f.index)
    seen['skirt']|={f.index for f in obs['skirt'].data.polygons if f.material_index==orc.MI['bdark']}
    for n,o in obs.items():
        o.rotation_euler=(0,0,0) if n not in('club','shield') else o.rotation_euler
        bm=bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table()
        bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.index not in seen[n]],context='FACES')
        bmesh.ops.triangulate(bm,faces=bm.faces); bm.to_mesh(o.data)
if __name__=='__main__':
    s=clean(); obs,rep=orc.build(False,s.collection); before=sum(t for _,t,_ in rep)
    cull(obs); tot=0
    for n,o in obs.items(): k=len(o.data.polygons); tot+=k; print('PART',n,k)
    print('TOTAL',before,'->',tot)
    # uv
    dens=dict(head=1.3,shoulder_plate_R=1.25,shoulder_plate_L=1.25,shield=.95,club=.9,thigh_R=.7,thigh_L=.7,waist=.6,hips=.6,chest=.6,shin_R=.8,shin_L=.8,foot_R=.9,foot_L=.9)
    for o in obs.values(): o.data.uv_layers.new(name='UVMap'); 
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs.values(): o.select_set(True)
    bpy.context.view_layer.objects.active=obs['head']
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=R(50),island_margin=0,area_weight=0,correct_aspect=True,scale_to_bounds=False)
    bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
    for n,o in obs.items():
        k=dens.get(n,1)
        for l in o.data.uv_layers[0].uv: l.vector=l.vector*k
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.pack_islands(rotate=True,margin=.0025,margin_method='FRACTION',shape_method='CONCAVE'); bpy.ops.object.mode_set(mode='OBJECT')
    # proof of no overlap: rasterise at 1024
    import numpy as np
    N=1024; cov=np.zeros((N,N),np.int16)
    for o in obs.values():
        u=o.data.uv_layers[0].uv
        for f in o.data.polygons:
            t=np.array([u[i].vector[:] for i in f.loop_indices])*N
            a,b=np.floor(t.min(0)).astype(int),np.ceil(t.max(0)).astype(int); xs,ys=np.meshgrid(np.arange(a[0],b[0]+1)+.5,np.arange(a[1],b[1]+1)+.5)
            e=lambda p,q:(q[0]-p[0])*(ys-p[1])-(q[1]-p[1])*(xs-p[0]); w=[e(t[i],t[(i+1)%3]) for i in range(3)]
            m=((w[0]>1e-6)&(w[1]>1e-6)&(w[2]>1e-6))|((w[0]<-1e-6)&(w[1]<-1e-6)&(w[2]<-1e-6))
            yy,xx=np.nonzero(m); yy=yy+a[1]; xx=xx+a[0]; g=(yy>=0)&(yy<N)&(xx>=0)&(xx<N)
            if (~g).any(): print('OK outside uv!',o.name)
            cov[yy[g],xx[g]]+=1
    print('OK uv coverage %.3f overlap texels %d'%((cov>0).mean(),(cov>1).sum()))
    bpy.ops.wm.save_as_mainfile(filepath=f'{HERE}/out/game_uv.blend')
