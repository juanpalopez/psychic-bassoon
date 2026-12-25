"""Corrugated Orc, every shape by script. All numbers are pixels of the approved pictures:
f = x in the front picture, s = x in the side picture, y = picture row."""
import bpy, bmesh, math, random
from mathutils import Vector, Matrix
SC=1057.0; F0=695.0; S0=688.0; Y0=1085.0
MATS=['olive','olive_e','olive_d','brown','brown_e','tan','tan_e','tusk','tusk_e','dark','violet','cream','eyedark','bdark','lining','flute']
MI={n:i for i,n in enumerate(MATS)}
def P(f,s,y): return Vector((S0-s,f-F0,Y0-y))
class Part:
    def __init__(s,name,pivot,parent=None): s.name=name;s.pivot=P(*pivot);s.parent=parent;s.shells=[];s.grp=[]
    def add(s,bm,g=0): s.shells.append(bm); s.grp.append(g); return s
HIGH=True
BEV=1.0; QF={}; TEXDIR='tex'; AO='all'; TSIZE={}; EDGEMIX=False
rnd=random.Random(7)
# ---------- primitives ----------
def finish(bm,mat,bevel=1.7,ang=14,segs=2):
    m=MI[mat]
    for f in bm.faces: f.material_index=m
    if HIGH and bevel>0:
        e=[e for e in bm.edges if len(e.link_faces)==2 and e.calc_face_angle(0)>math.radians(ang)]
        em=MI.get(mat+'_e',m)
        bmesh.ops.bevel(bm,geom=e,offset=bevel*BEV,offset_type='OFFSET',segments=segs,profile=.6,affect='EDGES',clamp_overlap=True,material=em)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    return bm
def rawhull(pts,dis=5):
    bm=bmesh.new()
    for p in pts: bm.verts.new(p)
    r=bmesh.ops.convex_hull(bm,input=bm.verts)
    bad=[v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm,geom=bad,context='VERTS')
    bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=.5)
    bmesh.ops.dissolve_limit(bm,angle_limit=math.radians(dis),verts=bm.verts,edges=bm.edges)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    return bm
def hull(pts,mat,bevel=1.7,dis=5,ang=14): return finish(rawhull(pts,dis),mat,bevel,ang)
def prism(poly,off,mat,bevel=0):
    bm=bmesh.new(); off=Vector(off)
    a=[bm.verts.new(p) for p in poly]; b=[bm.verts.new(p+off) for p in poly]
    n=len(poly); bm.faces.new(a); bm.faces.new(b[::-1])
    for i in range(n): bm.faces.new((a[i],b[i],b[(i+1)%n],a[(i+1)%n]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    return finish(bm,mat,bevel)
def bridge(polys,mat,bevel=0,close=True):
    """loft of equal-length closed loops"""
    bm=bmesh.new(); V=[[bm.verts.new(p) for p in l] for l in polys]; n=len(V[0])
    for A,B in zip(V,V[1:]):
        for i in range(n): bm.faces.new((A[i],A[(i+1)%n],B[(i+1)%n],B[i]))
    if close: bm.faces.new(V[0]); bm.faces.new(V[-1])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    return finish(bm,mat,bevel)
def slab(quad,th,mat,bevel=0,grow=0):
    """quad = outer face corners in order; th inward. grow widens the back so the cut edge shows."""
    n=(quad[1]-quad[0]).cross(quad[-1]-quad[0]).normalized()
    c=sum(quad,Vector())/len(quad)
    back=[p-n*th+(p-c).normalized()*grow for p in quad]
    return bridge([quad,back],mat,bevel),n
def boolean(bm,cut):
    me=bpy.data.meshes.new('a'); bm.to_mesh(me); a=bpy.data.objects.new('a',me)
    mc=bpy.data.meshes.new('b'); cut.to_mesh(mc); b=bpy.data.objects.new('b',mc)
    for me_ in(me,mc):
        for m_ in materials(): me_.materials.append(m_)
    for o in(a,b): bpy.context.scene.collection.objects.link(o)
    m=a.modifiers.new('x','BOOLEAN'); m.object=b; m.operation='DIFFERENCE'; m.solver='EXACT'
    dg=bpy.context.evaluated_depsgraph_get(); dg.update()
    out=bmesh.new(); out.from_mesh(a.evaluated_get(dg).to_mesh())
    for o in(a,b): bpy.data.objects.remove(o)
    bmesh.ops.remove_doubles(out,verts=out.verts,dist=.05)
    bmesh.ops.dissolve_limit(out,angle_limit=math.radians(1),verts=out.verts,edges=out.edges)
    return out
def torn(p0,p1,inn,n,w,seed,mat='tan',amp=.38,step=5.0,th=1.6,lift=0):
    """raised tan strip with a ragged, wavy inner edge"""
    r=random.Random(seed); L=(p1-p0).length; k=max(4,int(L/step)); t=(p1-p0)/k
    ph=r.uniform(0,6); outer=[];inner=[]
    for i in range(k+1):
        base=p0+t*i
        wob=math.sin(i*step*.20+ph)*.6+math.sin(i*step*.47+ph*2)*.35+r.uniform(-.45,.45)
        ww=w*(1+amp*wob)
        o=base+n*lift
        outer.append(o); inner.append(o+inn*ww+(t.normalized()*r.uniform(-1,1) if 0<i<k else Vector()))
    bm=bmesh.new(); m=MI[mat]
    lo=[bm.verts.new(p-n*.6) for p in outer]; li=[bm.verts.new(p-n*.6) for p in inner]
    ho=[bm.verts.new(p+n*th) for p in outer]; hi=[bm.verts.new(p+n*th) for p in inner]
    for i in range(k):
        for q in((ho[i],ho[i+1],hi[i+1],hi[i]),(lo[i],li[i],li[i+1],lo[i+1]),(li[i],hi[i],hi[i+1],li[i+1]),(lo[i],lo[i+1],ho[i+1],ho[i])): bm.faces.new(q)
    bm.faces.new((lo[0],ho[0],hi[0],li[0])); bm.faces.new((lo[k],li[k],hi[k],ho[k]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    for f in bm.faces: f.material_index=m
    return bm
def flute(p0,p1,n,th,depth_dir,length,mat='flute',pitch=15,wall=1.3):
    """corrugated core: a wavy sheet between p0-p1, thickness direction n, running along depth_dir"""
    L=(p1-p0).length; per=max(2,round(L/pitch)); k=per*8; t=(p1-p0)
    A=[];B=[]
    for i in range(k+1):
        c=p0+t*(i/k); z=math.sin(i/k*per*2*math.pi)*(th/2-wall*.5)
        A.append(c+n*(z+wall/2)); B.append(c+n*(z-wall/2))
    return prism(A+B[::-1],depth_dir*length,mat)
def mir(p): return Vector((p.x,-p.y,p.z))
# ---------- body ----------
def body():
    out=[]
    sy=lambda L:[P(*p) for p in L]+[mir(P(*p)) for p in L]
    ch=rawhull(sy([(520,568,466),(588,567,604),(434,624,452),(452,646,395),(462,684,331),(526,612,604),(526,768,604),
       (458,784,348),(462,774,331),(564,801,604),(442,750,452)]))
    cut=rawhull(sy([(485,440,250),(485,440,449),(490,606,449),(478,634,340),(478,634,250)]))
    cut2=rawhull(sy([(478,628,200),(478,628,340),(478,870,340),(478,870,200)]))
    c=Part('chest',(695,690,600)); c.add(finish(boolean(boolean(ch,cut),cut2),'olive')); c.add(hull([P(f,s_,y) for f in(464,482) for s_ in(690,750) for y in(343,460)],'olive_d',0)); c.add(hull([P(f,s_,y) for f in(908,926) for s_ in(690,750) for y in(343,460)],'olive_d',0)); out.append(c)
    w=Part('waist',(695,690,705)); w.add(hull(sy([(584,573,603.7),(520,611,603.7),(520,769,603.7),(562,803,603.7),
       (579,566,712),(521,604,700),(514,775,700),(556,804,700)]),'olive')); 
    w.add(hull(sy([(585,575,598),(530,625,598),(530,755,598),(570,795,598),(590,575,722),(535,625,722),(535,755,722),(565,795,722)]),'dark',0)); out.append(w)
    h=Part('hips',(695,690,745)); h.add(hull(sy([(580,562,718),(523,594,687),(513,778,688),(541,804,698),(484,597,768),(480,774,778),
       (527,562,799),(501,808,797),(620,575,812),(620,790,809),(492,604,797),(488,768,798)]),'olive',dis=7)); out.append(h)
    # head
    hd=Part('head',(695,725,318),'chest')
    sy=lambda L:[P(p[0]-2,*p[1:]) for p in L]+[mir(P(p[0]-2,*p[1:])) for p in L]
    skull=[(576,624,141),(576,797,141),(503,630,176),(500,811,178),(538,843,183),(481,632,250),(481,808,250),(481,630,337),(481,806,337),(514,845,318)]
    hd.add(hull(sy(skull+[]),'olive',dis=6,ang=21))
    hd.add(hull(sy([(483,660,325),(483,628,325),(485,617,380),(492,604,437),(560,607,437),(500,640,437),(490,640,390)]),'olive',dis=8))
    hd.add(hull(sy([(514,827,305),(514,845,312),(518,844,334),(522,828,350)]),'olive'))
    hd.add(hull(sy([(695,484,213),(695,489,252),(584,556,186),(588,556,218),(592,640,142.5),(576,640,152),(582,640,219)]),'olive',dis=3))
    hd.add(hull(sy([(672,513,222),(672,500,256),(672,498,290),(598,570,222),(598,561,256),(598,560,300),(598,640,222),(598,640,300)]),'olive_d'))
    hd.add(hull(sy([(568,475,294),(635,474,282),(695,473,279),(557,463,424),(503,600,442),(507,634,302),(560,482,444),(690,490,277),(590,545,287)]),'olive',dis=11))
    # eyes on the slanted face facets
    for sgn in(1,-1):
        T=(lambda p:p) if sgn==1 else mir
        a,b=P(672,500,250),P(598,560,250)
        def E(f,y,l=0):
            t=(672-f)/(672-598); q=a.lerp(b,t); n=Vector((0,0,1)).cross(b-a).normalized(); n=n if n.x>0 else -n
            return T(Vector((q.x,q.y,Y0-y))+n*l)
        def disc(cx,cy,r,l,mat,lid=None,k=20):
            k=k if HIGH else 10
            pts=[[cx+r*math.cos(i*2*math.pi/k),cy+r*math.sin(i*2*math.pi/k)] for i in range(k)]
            if lid:
                o=[]
                g=lambda p:p[1]-(lid[0]+(p[0]-650)*lid[1])
                for i,p in enumerate(pts):
                    q=pts[(i+1)%k]
                    if g(p)>=0:o.append(p)
                    if g(p)*g(q)<0:
                        t=g(p)/(g(p)-g(q)); o.append([p[0]+t*(q[0]-p[0]),p[1]+t*(q[1]-p[1])])
                pts=o
            return pts
        n0=E(650,250,1)-E(650,250,0)
        for (cx,cy,r,l,m,lid,th) in [(649,250,22,0,'eyedark',(240,.36),.8),(649,250,16.8,.8,'cream',(246,.36),.6),(652,249,8.6,1.4,'eyedark',(244,.36),.6)]:
            if not HIGH and m!='cream': continue
            pts=disc(cx,cy,r,l,m,lid)
            hd.add(prism([E(x,y,l-6) for x,y in pts],n0*(th+6),m))
    # tusks
    for T in(lambda p:p,mir):
        tk=[(516,549,298),(497,560,292),(497,620,292),(511,631,297),(588,631,294),(589,549,294),
            (516,561,196),(497,572,190),(497,619,190),(512,630,190),(574,630,192),(576,561,194),(553,609,28),(558,609,28),(557,615,28),(552,615,28)]
        hd.add(hull([T(P(p[0]-2,*p[1:])) for p in tk],'tusk',dis=3))
    hd.grp=[0,1,2,3,4,5]+[4]*(len(hd.shells)-8)+[6,7]
    out.append(hd)
    for sd,T in(('R',lambda p:p),('L',mir)):
        q=lambda L:[T(P(*p)) for p in L]
        pv=lambda f,s,y:(f if sd=='R' else 1390-f,s,y)
        th=Part('thigh_'+sd,pv(548,686,790),'hips')
        th.add(hull(q([(505,614,790),(600,614,790),(481,640,772),(626,640,800),(481,732,772),(626,732,800),(505,755,790),(600,755,790),
            (503,628,882),(588,628,882),(484,642,883),(612,642,883),(484,727,883),(612,727,883),(503,745,882),(588,745,882)]),'olive',dis=7)); out.append(th)
        sh=Part('shin_'+sd,pv(548,688,888),'thigh_'+sd)
        rg=lambda y,a0,a1,b0,b1,d0,d1,e0,e1:[(a0,d0,y),(a1,d0,y),(b0,e0,y),(b1,e0,y),(b0,e1,y),(b1,e1,y),(a0,d1,y),(a1,d1,y)]
        sh.add(hull(q(rg(893,501,589,484,612,627,746,642,728)+rg(930,496,592,476,618,624,752,642,730)+(rg(965,494,593,475,618,624,753,642,730) if HIGH else [])+rg(994,494,593,476,617,625,751,642,730)+(rg(997.5,498,589,480,613,630,746,646,727) if HIGH else [])),'olive',dis=5,ang=11))
        sh.add(hull(q(rg(870,505,585,488,608,632,741,645,725)+rg(896,505,585,488,608,632,741,645,725)),'dark',0)); sh.add(hull(q(rg(985,503,585,486,608,636,741,650,722)+rg(1008,503,585,486,608,636,741,650,722)),'dark',0)); out.append(sh)
        ft=Part('foot_'+sd,pv(548,690,1003),'shin_'+sd)
        fb=rawhull(q([(490,641,1000),(600,641,1000),(479,658,1006),(616,658,1006),(479,730,1003),(616,730,1003),(490,748,1002),(600,748,1002),
            (471,567,1042),(601,567,1042),(461,588,1040),(625,588,1040),(461,744,1041),(625,744,1041),(474,766,1042),(604,766,1042),
            (467,557,1085),(605,557,1085),(458,578,1085),(627,578,1085),(458,746,1085),(627,746,1085),(470,766,1085),(610,766,1085)]),6)
        nt=rawhull(q([(537,540,1044),(522,540,1092),(546,540,1092),(537,592,1044),(534,592,1092),(538,592,1092)]),1)
        ft.add(boolean(finish(fb,'olive'),nt)); out.append(ft)
        ua=Part('upper_arm_'+sd,pv(424,720,374),'chest')
        ua.add(hull(q([(314,655,365),(400,655,403),(213,656,521),(313,656,561),
            (318,671,350),(251,671,411),(178,674,523),(318,768,350),(251,768,411),(178,765,523),
            (433,675,328),(405,675,452),(340,676,577),(433,764,328),(405,764,452),(340,763,577),(368,676,320),(368,763,320),(431,676,320),(431,763,320),
            (314,784,365),(400,784,403),(213,783,521),(313,783,561)]),'olive',dis=9))
        ua.add(hull(q([(420,690,345),(412,690,420),(470,700,350),(460,700,410),(420,750,345),(412,750,420),(470,740,350),(460,740,410)]),'olive_d',0)); out.append(ua)
        fa=Part('forearm_'+sd,pv(259,720,550),'upper_arm_'+sd)
        fa.add(hull(q([(181,641,556),(338,641,580),(163,633,690),(340,633,701),(132,670,562),(109,668,690),(111,668,703),(132,775,562),(109,781,690),(111,781,703),
            (357,670,603),(361,668,712),(357,775,603),(361,781,712),(178,662,537),(205,662,537),(334,662,576),(178,780,537),(205,780,537),(334,780,576),
            (181,795,556),(338,795,580),(163,801,690),(340,801,701),(126,672,709),(346,672,721),(126,778,709),(346,778,721),(163,640,697),(340,640,708),(163,794,697),(340,794,708)]),'olive',dis=6))
        fa.add(hull(q([(194,668,515),(330,668,560),(330,668,590),(194,668,545),(194,770,515),(330,770,560),(330,770,590),(194,770,545)]),'dark',0)); out.append(fa)
        fi=Part('fist_'+sd,pv(238,715,703),'forearm_'+sd)
        fi.add(hull(q([(173,664,695),(263,664,695),(263,664,754),(248,664,768),(233,664,778),(202,664,782),(124,680,700),(163,680,794),(124,778,700),(160,776,784),
            (172,791,695),(263,791,695),(263,790,754),(202,790,778)]),'olive',dis=6))
        fi.add(hull(q([(255,665.5,695),(283,665.5,699),(282,665.5,730),(263,665.5,738),(255,665.5,738),(255,789,695),(286,789,699),(286,789,752),(255,789,752)]),'olive',dis=4))
        for a,b,k in((667,711,0),(713.5,752,3),(754.5,788,-3)):
            ff=[(202,783),(263,756),(290,764),(306,787),(285,808),(236,803)]
            pr=[(162,783),(200,770),(262,753),(293,760),(308,785),(306,802+k),(290,817+k),(228,823+k),(165,797)]
            pts=[]
            if a==667: pts+=[(f,667,y) for f,y in ff]
            else: pts+=[(235+(f-235)*.96,a,788+(y-788)*.93) for f,y in pr]
            if HIGH or a==667: pts+=[(f,a+(14 if a==667 else 4),y) for f,y in pr]
            if HIGH: pts+=[(f,b-4,y) for f,y in pr]
            pts+=[(235+(f-235)*.96,b,788+(y-788)*(.93 if HIGH else .97)) for f,y in pr]
            fi.add(hull(q(pts),'olive',1.4,dis=5 if HIGH else 12))
        fi.add(hull(q([(f,s_,y) for f,y in((235,722),(312,722),(304,792),(235,792)) for s_ in(684,782)]),'olive_d',0))
        fi.add(hull(q([(285,640,703),(333,640,710),(284,640,730),(311,640,771),(338,640,761),(346,650,722),(351,650,757),(318,650,794),(309,655,783),(281,668,732),(283,690,701),
            (346,692,708),(351,692,757),(318,692,794),(306,692,775),(283,692,732)]),'olive',dis=5))
        out.append(fi)
    return out
# ---------- armour ----------
def vest():
    v=Part('chest_armour',(695,690,600),'chest')
    H=[('a0',695,556,445),('a1',628,556,445),('a2',626,551,445),('a3',527,551,445),
       ('a4',480,592,445),('tmi',474,611,386),('tmo',437,642,392),('b4s',413,642,458),('tfi',472,664,317),('tfo',449,661,317),('tbo',449,782,316),('tbi',472,782,316),
       ('b3',525,552,478),('b4',413,602,460),('b5',413,772,452),
       ('k6',475,820,337),('k7',532,821,337),('k8',695,821,337),('b6',478,826,425),('b7',556,829,425),('b8',695,829,425),
       ('c0',695,559,540),('c1',636,559,540),('c2',634,553,540),('c3',553,555,540),('c4',472,612,538),('c5',472,768,536),('c6',520,814,536),('c7',583,816,540),('c8',695,816,540),
       ('d0',695,561,604),('d1',641,561,604),('d2',639,556,604),('d3',560,557,604),('d4',498,614,604),('d5',498,766,604),('d6',528,811,604),('d7',598,812,604),('d8',695,812,604)]
    F=['a0 a1 c1 c0','a1 a2 c2 c1','a2 a3 b3 c3 c2','a3 a4 b3','a4 b4 b3','a4 tmi tmo','a4 tmo b4','b4 tmo b4s','tmi tfi tfo tmo','b3 b4 c4 c3','c0 c1 d1 d0','c1 c2 d2 d1','c2 c3 d3 d2','c3 c4 d4 d3','c4 c5 d5 d4','b4 b4s b5 c5 c4',
       'tfi tbi tbo tfo','tbo k6 b6 b5','tbi k6 tbo','k6 k7 b7 b6','k7 k8 b8 b7','b5 b6 c6 c5','b6 b7 c7 c6','b7 b8 c8 c7','c5 c6 d6 d5','c6 c7 d7 d6','c7 c8 d8 d7']
    D={n:P(f,s,y) for n,f,s,y in H}
    bm=bmesh.new(); V={}
    def vt(n,m):
        k=(n,m and n[-1] not in '08' or (m and n[-1] in '08' and n[0] not in 'akbcd'))
        if n[-1] in '08' : k=(n,False)
        if k not in V: V[k]=bm.verts.new(mir(D[n]) if k[1] else D[n])
        return V[k]
    for f in F:
        L=f.split()
        bm.faces.new([vt(n,False) for n in L]); bm.faces.new([vt(n,True) for n in L][::-1])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    if sum(f.normal.dot(f.calc_center_median()-P(695,690,500)) for f in bm.faces)<0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
    bmesh.ops.triangulate(bm,faces=bm.faces[:]); bm.normal_update()
    if not HIGH:
        for f in bm.faces: f.material_index=MI['brown']
        v.add(bm)
        k=bmesh.new(); X=lambda y:S0-(830+4-abs(y-425)*.11); A=[k.verts.new(Vector((X(y),f-F0,Y0-y))) for f,y in((695,345),(754,415),(721,415),(721,503),(669,503),(669,415),(637,415))]
        for g in((0,1,2,5,6),(2,3,4,5)): k.faces.new([A[i] for i in g])
        k.normal_update()
        for f in k.faces:
            f.material_index=MI['tan']
            if f.normal.x>0: f.normal_flip()
        v.add(k,1); return v
    rims=[(e.verts[0].co.copy(),e.verts[1].co.copy(),e.link_faces[0].normal.copy(),e.link_faces[0].calc_center_median()) for e in bm.edges if len(e.link_faces)==1]
    r=bmesh.ops.solidify(bm,geom=bm.faces[:],thickness=4.0)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    # torn tan rims round the neck, the arm holes and the lower edge
    finish(bm,'brown',1.3,20)
    v.add(bm)
    for i,(a,b,n,c) in enumerate(rims):
        t=(b-a).normalized(); inn=n.cross(t); inn=inn if inn.dot(c-a)>0 else -inn
        
        m=(a+b)/2
        if m.z<Y0-600 or m.x>S0-598 or (m.z<Y0-300 and 180<abs(m.y)<232 and abs(a.x-b.x)>40): continue      # the lower edge hides under the belts
        v.add(torn(a,b,inn,n,4.5,100+i,amp=.35,step=4,th=1.0))
    # arrow on the back
    s=lambda f,y:P(1390-f,829+1.0-(max(0,y-425)*.113)-(max(0,425-y)*.107),y)
    ar=[s(*p) for p in((695,345),(754,415),(721,415),(721,503),(669,503),(669,415),(637,415))]
    v.add(arrow(ar),1); return v
def arrow(ar):
    top=[ar[0],ar[1],ar[2],ar[5],ar[6]]; bot=[ar[2],ar[3],ar[4],ar[5]]
    bm=bmesh.new()
    # one closed slab that bends with the fold at row 425
    y=Y0-425; t=(ar[2].z-y)/(ar[2].z-ar[3].z); m1=ar[2].lerp(ar[3],t); m2=ar[5].lerp(ar[4],t)
    m1.x=m2.x=S0-831
    pts=[ar[0],ar[1],ar[2],m1,ar[3],ar[4],m2,ar[5],ar[6]]
    o=Vector((-4,0,0)); A=[bm.verts.new(p+o) for p in pts]; B=[bm.verts.new(p-o*.2) for p in pts]
    for g in((0,1,2,7,8),(2,3,6,7),(3,4,5,6)): bm.faces.new([A[i] for i in g]); bm.faces.new([B[i] for i in g][::-1])
    for i in range(9): j=(i+1)%9; bm.faces.new((A[i],B[i],B[j],A[j]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); return finish(bm,'tan',.8,30)
STR=[[(645,555,606),(745,555,606),(762,527,811),(638,527,811)],
     [(540,561,606),(639,555,606),(628,529,808),(507,535,801)],
     [(496,609,606),(534,566,606),(498,543,802),(441,599,794)],
     [(491,684,606),(491,615,606),(440,608,797),(440,685,797)]]
def skirt():
    k=Part('skirt',(695,690,610),'hips')
    fb=lambda L:[(L[i][0],1376-L[i][1],L[i][2]) for i in(1,0,3,2)]
    lr=lambda L:[(1390-L[i][0],L[i][1],L[i][2]) for i in(1,0,3,2)]
    al=[STR[0],fb(STR[0])]
    for s in STR[1:]: al+=[s,fb(s),lr(s),lr(fb(s))]
    c=P(695,688,700)
    for i,s in enumerate(al):
        q=[P(*p) for p in s]
        n=(q[1]-q[0]).cross(q[-1]-q[0])
        if n.dot(sum(q,Vector())/4-c)<0: q=[q[1],q[0],q[3],q[2]]
        if HIGH:
            b,n=slab(q,8,'brown',1.6); k.add(b)
            dn=(q[3]-q[0]).normalized(); L=(q[3]-q[0]).length
            a,b2=q[3]-dn*3,q[2]-dn*3; t=(b2-a).normalized()
            k.add(torn(a+t*2.5,b2-t*2.5,-dn,n,16,200+i,amp=.30,step=4.5))
        else:
            b,n=slab(q,8,'brown'); b.normal_update()
            up=[f for f in b.faces if f.normal.z>.8]; bmesh.ops.delete(b,geom=up,context='FACES_ONLY'); k.add(b)
    # dark lining seen through the slits
    ring=lambda y,g:[P(*p) for p in g(y)]
    def g(y):
        t=(y-606)/204; H=[(645-t*7,566-t*28),(541-t*32,571-t*26),(504-t*52,616-t*8)]
        full=H+[(f,1376-s) for f,s in H[::-1]]; full=full+[(1390-f,s) for f,s in full[::-1]]
        return [(f,s,y) for f,s in full]
    A,B=ring(609,g),ring(780,g)
    if HIGH:
        c1=lambda L,y:[P(695,688,y)+(p-P(695,688,y))*.985 for p in L]
        bm=bmesh.new(); R=[[bm.verts.new(p) for p in l] for l in(A,B,c1(B,780),c1(A,609))]; n=len(A)
        for i in range(4):
            for j in range(n): bm.faces.new((R[i][j],R[i][(j+1)%n],R[(i+1)%4][(j+1)%n],R[(i+1)%4][j]))
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces); k.add(finish(bm,'bdark',0))
    else:
        k.add(bridge([A,B],'bdark',close=False))
    return k
def belts():
    b=Part('belts',(695,690,600),'chest')
    import bisect
    ys=[530,570,606,665]
    tab=[(553,551,465,610,815,770),(556,551,478,610,816,772),(541,549,488,611,814,768),(526,541,474,606,829,770)]
    def ring(y):
        y=min(max(y,530),665); i=min(2,bisect.bisect_right(ys,y)-1); t=(y-ys[i])/(ys[i+1]-ys[i])
        return [a+(c-a)*t for a,c in zip(tab[i],tab[i+1])]
    off=1.2
    def pt(corner,y,o):
        fu,fd,su,sd,bd,sb=ring(y); l=corner[0]=='l'
        c={'f':(fu,fd-o),'s':(su-o,sd),'t':(su-o,sb),'b':(fu-38,bd+o)}[corner[1]]
        return P(c[0] if l else 1390-c[0],c[1],y)
    cs=['lf','rf','rs','rt','rb','lb','lt','ls']
    for loop,o in((0,off),(1,off+2.9)):
        th=2.6; prof=[]
        for c in cs:
            f=0.0
            u={'f':554,'s':478,'t':478,'b':517}[c[1]]; u=u if c[0]=='l' else 1390-u
            t=(u-478)/(912-478); t=t if loop==0 else 1-t
            hi,lo=532+t*(607-532),570+t*(661-570)
            if c[1]in'tb': lo-=4*t*0
            prof.append((c,hi,lo))
        bm=bmesh.new(); R=[]
        for c,hi,lo in prof:
            ex=3 if not HIGH else 0
            R.append([bm.verts.new(p) for p in(pt(c,hi,o+th),pt(c,lo,o+th),pt(c,lo,o),pt(c,hi,o))])
        for i in range(8):
            A,B=R[i],R[(i+1)%8]
            for j in range(4):
                if not HIGH and j==2: continue
                a0,a1,b1,b0=A[j],A[(j+1)%4],B[(j+1)%4],B[j]
                if j==0: bm.faces.new((a0,a1,b1)); bm.faces.new((a0,b1,b0))     # same diagonal outside and inside,
                elif j==2: bm.faces.new((a1,b0,a0)); bm.faces.new((a1,b1,b0))   # or the thin band pokes through itself
                else: bm.faces.new((a0,a1,b1,b0))
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
        if not HIGH:
            bm.normal_update()
            f=max(bm.faces,key=lambda f:abs(f.normal.x)*f.calc_area()); 
            if f.normal.dot(f.calc_center_median()-P(695,690,600))<0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
        b.add(finish(bm,'tan',.9,25))
    for back in(0,1):
        d=(lambda s:s) if not back else (lambda s:1366-s)
        fr=(lambda f:f) if not back else (lambda f:1390-f)
        poly=[(588,529),(818,576),(812,618),(805,617),(803,629),(582,585)] if HIGH else [(588,529),(818,576),(805,628),(582,585)]
        s0=541.0
        o=Vector((3.4,0,0))*(1 if not back else -1)
        q=[P(fr(f),d(s0+ (0 if y<560 else -(y-560)*.05)),y) for f,y in poly]
        c=sum(q,Vector())/len(q); dp=Vector((-10 if not back else 5.5,0,0))
        bk=[p+dp*(1 if back else 1+(Y0-p.z-529)*.0045)+(p-c).normalized()*5 for p in q]
        fr_=[p+o for p in q]
        if HIGH: b.add(bridge([fr_,bk],'tan',.9))
        else:
            t=bridge([fr_,bk],'tan'); t.normal_update()
            bmesh.ops.delete(t,geom=[f for f in t.faces if f.normal.x*(1 if not back else -1)<-.9],context='FACES_ONLY'); b.add(t)
        if HIGH:
            e=[P(fr(f),d(s0-.2),y)+o for f,y in((587,533),(617,539),(615,551),(619,560),(612,572),(613,590),(584,583))]
            b.add(prism(e,o*.35,'tan',0))
    b.grp=[0,1,2,2,3,3] if HIGH else [0,1,2,3]
    return b
STAIN=[(327,302),(331,297),(338,297),(343,298),(342,289),(344,283),(350,282),(354,287),(362,285),(367,281),(366,276),(371,272),(376,280),(379,285),(384,279),(388,282),(394,278),(400,277),(398,286),(399,291),(408,290),(415,294),(413,299),(407,301),(413,305),(411,310),(406,313),(408,316),(417,315),(419,320),(414,323),(406,322),(405,327),(399,330),(398,336),(404,343),(402,346),(391,341),(384,343),(379,349),(379,353),(375,354),(370,347),(367,347),(357,353),(353,362),(347,365),(345,362),(350,350),(346,346),(338,348),(332,349),(327,341),(330,335),(335,330),(326,326),(318,327),(314,324),(318,321),(326,322),(334,316),(328,308)]
DROP=[(314,352),(318,344),(325,341),(323,347),(317,353)]
def plate(sd):
    T=(lambda p:p) if sd=='R' else mir
    pl=Part('shoulder_plate_'+sd,(424 if sd=='R' else 966,720,374),'upper_arm_'+sd)
    A,B,C,D=(347,233),(234,388),(474,292),(379,451)      # outer upper, outer lower, inner upper, inner lower
    lerp=lambda p,q,t:(p[0]+(q[0]-p[0])*t,p[1]+(q[1]-p[1])*t)
    A2,B2,C2,D2=A,B,C,D
    B,D=lerp(A,B,.955),lerp(C,D,.955); C,D=lerp(A,C,.965),lerp(B,D,.965)
    ch=.05
    mid=721.5
    def prof(o,i,g):   # across the cap, front rim -> outer face -> back rim; g = inset to the inside
        o2=lerp(o,i,ch)
        L=[(i,632+g),(o2,637+g),(lerp(o,i,g/150.),648+g*.4)]
        return [P(f,s,y) for (f,y),s in L]+[P(f,2*mid-s,y) for (f,y),s in L[::-1]]
    TH=11.0
    e=lambda g,t0:(lerp(A,B,t0),lerp(C,D,t0),lerp(A,B,1-t0),lerp(C,D,1-t0))
    oA=prof(A,C,0); oB=prof(B,D,0); iA=prof(A2,C2,TH); iB=prof(B2,D2,TH)
    if HIGH:
        def cap(gi,go,mat,bev,t0=0.0):
            a0,c0,b0,d0=(A,C,B,D) if gi==0 else (A2,C2,B2,D2)
            r=[prof(a0,c0,gi),prof(a0,c0,go),prof(b0,d0,go),prof(b0,d0,gi)]
            bm=bmesh.new(); R=[[bm.verts.new(T(p)) for p in l] for l in r]; n=6
            for i in range(4):
                for j in range(n-1): bm.faces.new((R[i][j],R[i][j+1],R[(i+1)%4][j+1],R[(i+1)%4][j]))
            bm.faces.new([R[i][0] for i in range(4)]); bm.faces.new([R[i][-1] for i in range(4)][::-1])
            bmesh.ops.recalc_face_normals(bm,faces=bm.faces); return finish(bm,mat,bev,14)
        pl.add(cap(0,2.6,'brown',1.2)); pl.add(cap(TH-2.6,TH,'lining',1.0))
        # corrugated core, flutes run along the arm and open at both ends
        mA,mB=prof(A,C,TH/2),prof(lerp(B,B2,.45),lerp(D,D2,.45),TH/2)
        for i in range(5):
            p0,p1,q0=mA[i],mA[i+1],mB[i]
            if (p1-p0).length<14: continue
            ax=(q0-p0); L=ax.length; ax.normalize(); t=(p1-p0).normalized(); n=ax.cross(t).normalized()
            s0,s1=p0+t*3+ax*2,p1-t*3+ax*2
            pl.add(flute(T(s0),T(s1),(T(p0+n)-T(p0)),TH-5.0,(T(p0+ax)-T(p0)),L-4))
    else:
        bm=bmesh.new(); O=[[bm.verts.new(T(p)) for p in l] for l in(oA,oB,iB,iA)]
        for i in range(3):
            for j in range(5): bm.faces.new((O[i][j],O[i][j+1],O[(i+1)%4][j+1],O[(i+1)%4][j]))
        for j in(0,-1): bm.faces.new([O[i][j] for i in range(4)][::(1 if j==0 else -1)])
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces); pl.add(finish(bm,'brown',0))
    dn=(P(B2[0],0,B2[1])-P(A2[0],0,A2[1])).normalized()
    if HIGH: pl.add(prism([T(p-dn*2.6) for p in oA],T(dn*2.6),'brown',.9))
    else:
        bm=bmesh.new(); f=bm.faces.new([bm.verts.new(T(p)) for p in oA]); bm.normal_update()
        if f.normal.dot(T(dn))>0: bmesh.ops.reverse_faces(bm,faces=[f])
        f.material_index=MI['brown']; pl.add(bm)
    if HIGH:   # the paper border wraps over the two folds
        for i in(1,3):
            q=[oA[i],oB[i],oB[i+1],oA[i+1]]; n=(q[1]-q[0]).cross(q[3]-q[0]).normalized()
            if n.dot(q[0]-P(424,mid,374))<0: n=-n
            ax=(q[1]-q[0]).normalized()*1.4; q=[q[0]+ax,q[1]-ax,q[2]-ax,q[3]+ax]
            pl.add(prism([T(p-n*.5) for p in q],T(q[0]+n*2.0)-T(q[0]),'tan',.7))
    # torn border on the three big faces
    faces=[[oA[0],oB[0],oB[1],oA[1]],[oA[2],oB[2],oB[3],oA[3]],[oA[4],oB[4],oB[5],oA[5]]]
    QF[sd]=[[T(p) for p in q] for q in faces+[[p-dn*2.6 for p in(oA[0],oA[1],oA[4],oA[5])]]]
    if HIGH: faces.append([p-dn*2.6 for p in(oA[0],oA[1],oA[4],oA[5])])
    ctr=P(*lerp(lerp(A,D,.5),lerp(B,C,.5),.5)[:1],mid,lerp(A,D,.5)[1])
    for fi,q in enumerate(faces):
        n=(q[1]-q[0]).cross(q[3]-q[0]).normalized(); c=sum(q,Vector())/4
        if n.dot(c-ctr)<0: n=-n
        if fi==3: n=-dn
        if HIGH:
            for j in range(4):
                a,b=q[j],q[(j+1)%4]; t=(b-a).normalized(); inn=n.cross(t); inn=inn if inn.dot(c-a)>0 else -inn
                a=a+inn*1.2+t*1.2; b=b+inn*1.2-t*1.2
                nn=T(c+n)-T(c)
                pl.add(torn(T(a),T(b),T(c+inn)-T(c),nn,14.5 if j!=1 else 14.5,300+fi*10+j+(50 if sd=='L' else 0),amp=.30))
        if sd=="R" and fi<3:
            for poly in((STAIN,DROP) if HIGH else ()):
                pts=[]
                for f,y in poly:
                    if fi==0 or fi==2:   # drawn straight in the front picture
                        a,b,d=q[0],q[1],q[3]; w=P(f,0,y); w.x=0
                        den=n.x; x=((n.dot(a))-(n.y*w.y+n.z*w.z))/den; pts.append(Vector((x,w.y,w.z)))
                    else:
                        u=((f-366)/170.0); v=(y-318)/200.0
                        ux=(q[3]-q[0]); vx=(q[1]-q[0]); pts.append(c+ux*u+vx*v)
                pl.add(prism([p-n*.4 for p in pts],n*1.0,'violet'))
    return pl
# ---------- shield and club, each in its own frame (px of the orc) ----------
SHO=[(272,212),(315,170),(556,152),(790,112),(798,222),(832,220),(850,300),(905,297),(945,238),(984,302),(984,1062),(958,1095),(300,1095),(272,1062)]
def shield():
    s=Part('shield',(695,0,0)); s.pivot=Vector()
    k=390/985.; cx,cy=628,604; TH=20.
    def V(x,y,d): return Vector((d-abs(x-566)*k*.10+8,(x-cx)*k,(cy-y)*k))
    def lay(poly,d0,d1,mat,bev=0,ang=20):
        # split at the centre fold so that both halves stay flat
        bm=prism([Vector((d0,x,y)) for x,y in poly],Vector((d1-d0,0,0)),mat)
        bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=(0,566,0),plane_no=(0,1,0),dist=.01)
        for v in bm.verts: v.co=V(v.co.y,v.co.z,v.co.x)
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
        if HIGH and bev: finish(bm,mat,bev,ang)
        return bm
    ins=[(338,240),(556,216),(768,186),(762,268),(822,262),(836,338),(915,318),(915,1022),(338,1022)]
    if HIGH:
        s.add(lay(SHO,TH-3,TH,'brown',1.0)); s.add(lay(SHO,0,3,'brown',1.0))
        c=[((x-cx)*.965+cx,(y-cy)*.975+cy) for x,y in SHO]
        # flutes: a column of folded triangles down each long side, and along the bottom
        def fl(a,b,n):
            for i in range(n):
                p,q,m=[(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t) for t in(i/n,(i+1)/n,(i+.5)/n)]
                for (u,du),(w,dw) in(((p,3),(m,TH-3)),((m,TH-3),(q,3))):
                    ix=(cx-u[0])*.10; iy=(cy-u[1])*.10
                    if abs(a[0]-b[0])<30: iy=0
                    else: ix=0
                    A,B=V(u[0],u[1],du),V(w[0],w[1],dw); A2,B2=V(u[0]+ix,u[1]+iy,du),V(w[0]+ix,w[1]+iy,dw)
                    n3=(B-A).cross(A2-A).normalized()*1.5
                    s.add(prism([A-n3*.5,B-n3*.5,B2-n3*.5,A2-n3*.5],n3,'flute'))
        fl((278,216),(278,1058),13); fl((978,306),(978,1058),12); fl((305,1089),(952,1089),10); fl((320,178),(784,122),8)
        r=random.Random(5)
        rim=SHO
        # folded tan border: one piece per side, ragged inside
        N=len(SHO)
        inn=[(338,240),(338,240),(556,216),(768,186),(762,268),(822,262),(836,338),(890,322),(915,300),(915,318),(915,1022),(915,1022),(338,1022),(338,1022)]
        for i in range(N):
            a,b=SHO[i],SHO[(i+1)%N]; c0,d0=inn[i],inn[(i+1)%N]
            n=max(1,int(math.dist(a,b)/45)); o=[];q=[]
            for j in range(n+1):
                t=j/n; jx=r.uniform(-3,3) if 0<j<n else 0; jo=r.uniform(-4,3) if 0<j<n else 0
                o.append((a[0]+(b[0]-a[0])*t+(jo if abs(b[0]-a[0])<60 else 0),a[1]+(b[1]-a[1])*t+(jo if abs(b[1]-a[1])<60 else 0)))
                q.append((c0[0]+(d0[0]-c0[0])*t+jx,c0[1]+(d0[1]-c0[1])*t+jx))
            pl=o+q[::-1]; cl=[]
            for p in pl:
                if not cl or math.dist(p,cl[-1])>1: cl.append(p)
            if math.dist(cl[0],cl[-1])<1: cl.pop()
            if len(cl)>=3: s.add(lay(cl,TH-.5,TH+3+.05*i,'tan',.8,30))
        def rag(x0,y0,x1,y1,w,ends):
            top=[(x0+(x1-x0)*t,y0+(y1-y0)*t) for t in(0,1)]; R=random.Random(int(x0))
            e1=[(top[1][0]+R.uniform(-5,5)*(1 in ends),top[1][1]+w*t) for t in(0,.12,.25,.37,.5,.62,.75,.87,1)]
            e0=[(top[0][0]+R.uniform(-5,5)*(0 in ends),top[0][1]+w*t) for t in(1,.87,.75,.62,.5,.37,.25,.12,0)]
            return e1+e0
        s.add(lay(rag(286,504,622,466,107,(1,)),TH+2.6,TH+5.2,'tan',.7,30)); s.add(lay(rag(566,755,968,710,110,(0,)),TH+2.6,TH+5.2,'tan',.7,30))
    else:
        bm=bmesh.new()
        s.add(lay([p for p in SHO if p!=(556,152)],0,TH+2,'tan'))
        for q in([(286,504),(622,466),(626,570),(290,612)],[(566,755),(968,710),(968,820),(570,862)]):
            b=lay(q,TH+1.5,TH+5,'tan'); b.normal_update(); bmesh.ops.delete(b,geom=[f for f in b.faces if f.normal.x<-.8],context='FACES_ONLY'); s.add(b)
    # two arm loops on the back
    for z in(70,-70):
        a=[Vector((x,y,z+18)) for x,y in((6,-70),(-24,-50),(-24,50),(6,70))]
        if HIGH:
            inn=[Vector((x,y,z+18)) for x,y in((6,-64),(-20.5,-47),(-20.5,47),(6,64))]
            s.add(prism(a+inn[::-1],Vector((0,0,-36)),'tan',.7))
    return s
def club():
    c=Part('club',(0,0,0)); c.pivot=Vector()
    k=470/1350.; ax=512; Y=[(135,206,1),(520,166,1),(690,133,1),(1000,116,1),(1410,112,1)]
    G=1235   # the row held by the fist
    def ring(y,g=0,asp=.72):
        for (y0,r0,_),(y1,r1,_) in zip(Y,Y[1:]):
            if y0<=y<=y1: r=r0+(r1-r0)*(y-y0)/(y1-y0); break
        else: r=Y[0][1] if y<Y[0][0] else Y[-1][1]
        r=r*k+g; q=r*asp
        z=(G-y)*k; a=.66;b=.5
        return [Vector((x,yy,z)) for x,yy in((q,-r*b),(q,r*b),(q*b,r),(-q*b,r),(-q,r*b),(-q,-r*b),(-q*b,-r),(q*b,-r))]
    ys=[135,520,690,1000,1410]
    if HIGH:
        # outer wrap is a card tube, inside it rolled layers show at both ends
        def tube(g0,g1,ys,mat,bev=1.2):
            O=[ring(y,g0) for y in ys]; I=[ring(y,g1) for y in ys[::-1]]; L=O+I
            bm=bmesh.new(); R=[[bm.verts.new(p) for p in l] for l in L]; m=len(L)
            for i in range(m):
                for j in range(8): bm.faces.new((R[i][j],R[i][(j+1)%8],R[(i+1)%m][(j+1)%8],R[(i+1)%m][j]))
            bmesh.ops.recalc_face_normals(bm,faces=bm.faces); return finish(bm,mat,bev,16)
        c.add(tube(0,-3.4,ys,'brown'))
        for i,(g,d) in enumerate(((-10,8),(-19,4),(-28,9))): c.add(tube(g,g-3,[135+d,520,690,1000,1410-d],'flute',.8))
        for y,g in((150,-3.6),(1396,-3.6)):  # wavy core between the layers
            pass
        for e,yy in((0,140),(1,1404)):
            for gi in(-3.4,-13,-22):
                R=ring(yy,gi-3.2); n=8
                pts=[]
                for j in range(8):
                    a,b=R[j],R[(j+1)%8]; m=max(2,int((b-a).length/5))
                    for t in range(m): pts.append(a.lerp(b,t/m))
                cen=Vector((0,0,pts[0].z)); O=[];I=[]
                for i,p in enumerate(pts):
                    d=(p-cen).normalized(); w=2.4*math.sin(i*2*math.pi/ (len(pts)/round(len(pts)/4)))
                    O.append(p+d*(w+.6)); I.append(p+d*(w-.6))
                bm=bmesh.new(); dz=Vector((0,0,-30 if e==0 else 30)); R4=[[bm.verts.new(p) for p in l] for l in(O,[p+dz for p in O],[p+dz for p in I],I)]; N=len(pts)
                for i in range(4):
                    for j in range(N): bm.faces.new((R4[i][j],R4[i][(j+1)%N],R4[(i+1)%4][(j+1)%N],R4[(i+1)%4][j]))
                bmesh.ops.recalc_face_normals(bm,faces=bm.faces); c.add(finish(bm,'flute',0))
        core=[ring(200,-34),ring(1340,-34)]; c.add(bridge(core,'bdark'))
    else:
        c.add(bridge([ring(y) for y in(135,600,1000,1410)],'brown'))
    # bands
    def band(y0,y1,tilt,under=True):
        g=4.0
        def rr(y,off):
            L=ring(y,off); 
            for p in L: p.z+=tilt*p.y
            return L
        if HIGH:
            bm=bmesh.new(); R=[[bm.verts.new(p) for p in l] for l in(rr(y0,g),rr(y1,g),rr(y1,.6),rr(y0,.6))]
            for i in range(4):
                for j in range(8): bm.faces.new((R[i][j],R[i][(j+1)%8],R[(i+1)%4][(j+1)%8],R[(i+1)%4][j]))
            bmesh.ops.recalc_face_normals(bm,faces=bm.faces); c.add(finish(bm,'tan',.9,20))
        else:
            b=bridge([rr(y0,-.3),rr(y0,g),rr(y1,g)]+([rr(y1,-.3)] if under else []),'tan',close=False); c.add(b)
    band(492,668,.13); band(1003,1156,0,False)
    if HIGH:
        L=lambda y,o:[p for p in ring(y,o)]
        a,b=ring(480,4.2),ring(640,4.2)
        q=[a[0].lerp(a[1],.72),a[0],b[0],b[0].lerp(b[1],.72)]
        for p in q:p.z+=.16*p.y
        c.add(prism(q,Vector((2.2,0,0)),'tan',.7))
    return c
# ---------- assembly ----------
COL=dict(olive=(.575,.475,.150),olive_e=(.68,.57,.215),olive_d=(.36,.29,.085),brown=(.53,.325,.205),brown_e=(.64,.41,.26),tan=(.84,.56,.315),tan_e=(.93,.67,.41),
 tusk=(.95,.725,.485),tusk_e=(1,.86,.66),dark=(.10,.075,.02),violet=(.42,.215,.40),cream=(.96,.80,.56),eyedark=(.12,.075,.03),bdark=(.20,.11,.06),lining=(.44,.25,.14),flute=(.84,.56,.315))
TEX=dict(olive='olive',olive_e='olive',olive_d='olive',brown='brown',brown_e='brown',tan='tan',tan_e='tan',violet='brown',lining='brown',tusk='olive',tusk_e='olive',cream='tan',flute='tan')
import os
# the work folder: pictures and swatches in, blends, bakes and maps out
HERE=os.environ.get('ORC_WORK') or os.path.join(os.environ['KINGDOM_ART'],'foes/corrugated-orc/work')
for _d in('out','tripo','tex_v3','v3'): os.makedirs(os.path.join(HERE,_d),exist_ok=True)
def lin(c): return tuple((x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4) for x in c)
def materials():
    out=[]
    for n in MATS:
        m=bpy.data.materials.get('card_'+n)
        if not m:
            m=bpy.data.materials.new('card_'+n); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']
            b.inputs['Roughness'].default_value=.95; b.inputs['Specular IOR Level'].default_value=.08
            c=(*lin(COL[n]),1); m.diffuse_color=c
            if n in TEX:
                t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f'{HERE}/{TEXDIR}/{TEX[n]}.png',check_existing=True); t.extension='MIRROR'; t.image.colorspace_settings.name='sRGB'; t.projection='BOX'; t.projection_blend=.05
                g=nt.nodes.new('ShaderNodeNewGeometry'); mp=nt.nodes.new('ShaderNodeMapping'); s=SC/TSIZE.get(TEX[n],150. if TEX[n]!='olive' else 220.); mp.inputs['Scale'].default_value=(s,s,s)
                tc=nt.nodes.new('ShaderNodeTexCoord'); nt.links.new(tc.outputs['Object'],mp.inputs['Vector']); nt.links.new(mp.outputs[0],t.inputs[0])
                gm=nt.nodes.new('ShaderNodeGamma'); gm.inputs[1].default_value=1.0
                mx=nt.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; mx.inputs[7].default_value=(*[x/.3185 for x in c[:3]],1); mx.clamp_result=False
                nt.links.new(t.outputs[0],gm.inputs[0]); nt.links.new(gm.outputs[0],mx.inputs[6]); nt.links.new(mx.outputs[2],b.inputs['Base Color'])
                if AO=='flute' and n!='flute': out.append(m); continue
                ao=nt.nodes.new('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value=.055 if AO=='all' else .02; ao.samples=8
                mr=nt.nodes.new('ShaderNodeMapRange'); mr.inputs['From Min'].default_value=.15; mr.inputs['From Max'].default_value=.95; mr.inputs['To Min'].default_value=.42; nt.links.new(ao.outputs['AO'],mr.inputs[0])
                m2=nt.nodes.new('ShaderNodeMix'); m2.data_type='RGBA'; m2.blend_type='MULTIPLY'; m2.inputs[0].default_value=1; nt.links.new(mx.outputs[2],m2.inputs[6]); nt.links.new(mr.outputs[0],m2.inputs[7]); nt.links.new(m2.outputs[2],b.inputs['Base Color'])
            else: b.inputs['Base Color'].default_value=c
        out.append(m)
    return out
def closed(bm): return all(len(e.link_faces)==2 for e in bm.edges)
def build(high,coll,props=True):
    global HIGH; HIGH=high
    parts=body()+[vest(),belts(),skirt(),plate('R'),plate('L')]+([shield(),club()] if props else [])
    ms=materials(); obs={}; rep=[]
    for p in parts:
        bm=bmesh.new(); ok=True
        gl=bm.faces.layers.int.new('grp')
        for s,gi in zip(p.shells,p.grp):
            cl=closed(s); ok&=cl
            if cl and s.calc_volume(signed=True)<0: bmesh.ops.reverse_faces(s,faces=s.faces[:])
            t=bpy.data.meshes.new('t'); s.to_mesh(t); s.free(); n0=len(bm.faces); bm.from_mesh(t); bm.faces.ensure_lookup_table()
            for f in bm.faces[n0:]: f[gl]=gi
            bpy.data.meshes.remove(t)
        for v in bm.verts: v.co=(v.co-p.pivot)/SC
        me=bpy.data.meshes.new(p.name); bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4]); bm.to_mesh(me)
        for m in ms: me.materials.append(m)
        o=bpy.data.objects.new(p.name,me); coll.objects.link(o); o['wp']=p.pivot/SC; o['par']=p.parent or ''
        obs[p.name]=o; rep.append((p.name,sum(len(f.vertices)-2 for f in me.polygons),ok))
    for n,o in obs.items():
        q=o['par']
        if q: o.parent=obs[q]; o.location=Vector(o['wp'])-Vector(obs[q]['wp'])
        else: o.location=Vector(o['wp'])
    if props:
        c,s=obs['club'],obs['shield']
        c.parent=obs['fist_R']; c.location=(P(272,712,752)-P(238,715,703))/SC; c.rotation_euler=(0,math.radians(90),0)
        s.parent=obs['forearm_L']; s.location=(P(1390-88,717,640)-P(1390-259,720,550))/SC; s.rotation_euler=(0,0,math.radians(90))
    return obs,rep
def held(obs):
    """bent-arm pose: club up in the right fist, shield in front of the left forearm"""
    r=math.radians
    obs['upper_arm_R'].rotation_euler=(0,r(-40),0); obs['forearm_R'].rotation_euler=(0,r(-68),r(12))
    obs['upper_arm_L'].rotation_euler=(0,r(-28),0); obs['forearm_L'].rotation_euler=(0,r(-66),r(-50))
    obs['shield'].rotation_euler=(Matrix.Rotation(r(78),3,'Y')@Matrix.Rotation(r(90),3,'Z')).to_euler()
