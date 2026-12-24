"""Tripo's own torn rims and tape on plates and shield, then colours matched per part to numbers measured on the approved pictures."""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from shot import *
import numpy as np
N=2048; M=orc.MATS; T_={'olive_e':'olive','brown_e':'brown','tan_e':'tan','tusk_e':'tusk','flute':'tan'}
col=np.load(f'{HERE}/out/v3_col.npy').astype(np.float32); idm=np.clip(np.rint(np.load(f'{HERE}/out/v3_id.npy')*20).astype(int)-1,-1,len(M)-1)
bpy.ops.wm.open_mainfile(filepath=f'{HERE}/out/v3_uv.blend'); s=bpy.context.scene; bpy.context.view_layer.update()
tmp=bpy.data.collections.new('t'); s.collection.children.link(tmp)
obs={o.name:o for o in s.objects if o.type=='MESH'}
orc.plate('R');orc.plate('L')
def load(p):
    im=bpy.data.images.load(p); return np.array(im.pixels[:],np.float32).reshape(im.size[1],im.size[0],4)[::-1]
def blur(a,r):
    for ax in(0,1):
        n=a.shape[ax]; p=np.pad(a,[(r,r) if i==ax else (0,0) for i in range(a.ndim)],mode='edge'); c=np.cumsum(p.astype(np.float64),ax); c=np.concatenate([np.zeros_like(np.take(c,[0],ax)),c],ax)
        a=(np.take(c,range(2*r+1,2*r+1+n),ax)-np.take(c,range(n),ax))/(2*r+1)
    return a
def split(img,alpha,r=55,amp=1.5):
    """class map (0 brown,1 tan,2 violet) and light-free detail ratio inside each class"""
    R,G,B=img[...,0],img[...,1],img[...,2]; L=G/np.maximum(R,.01)
    vio=(B>G*1.12)&(alpha>.5); tan=(R>.60)&(L>.60)&~vio&(alpha>.5)
    cls=np.where(vio,2,np.where(tan,1,0)); cls[alpha<.5]=-1; rat=np.ones(img.shape,np.float32); lum=img.mean(2)
    for k in(0,1):
        m=(cls==k).astype(np.float32)
        b=blur(lum*m,r)/np.maximum(blur(m,r),1e-3); q=np.where(m>0,lum/np.maximum(b,.03),1); q=np.clip(1+(q-1)*amp,.6,1.4); rat[m>0]=q[m>0][:,None]
    return cls,rat
sh=load(f'{HERE}/tripo/w_shield_px.png'); sc,sr=split(sh[...,:3],sh[...,3],r=40,amp=1.1)
for k in(0,1): sc[(sc==k)&(blur((sc==k).astype(np.float32),7)<.97)]=-1      # stay clear of Tripo's own edges
ys,xs=np.nonzero(sh[...,3]>.5); sb=(xs.min(),xs.max(),ys.min(),ys.max())
pl=load(f'{HERE}/tripo/w_shoulder_plate_pz.png')[222:2172,106:2286]; pc,pr=split(pl[...,:3],pl[...,3],r=60)
v=blur((pc==2).astype(np.float32),14)>.02; pr2=np.roll(pr,(520,-430),(0,1)); pc[v]=0; pr[v]=pr2[v]      # Tripo's small stain out; ours is drawn at the master's size
print('OK shield classes',[(sc==k).mean().round(3) for k in(-1,0,1,2)],'plate',[(pc==k).mean().round(3) for k in(-1,0,1,2)])
def tile(rat,cls,k,y0,x0): pass
TAN=np.array([.84,.56,.315],np.float32); BR=np.array([.53,.325,.205],np.float32)
part=np.full((N,N),-1,np.int16); names=list(obs); wt=np.zeros((N,N),np.float32); swapd=0
cls=np.full((N,N),-1,np.int16)
for i,n in enumerate(M):
    j=M.index(T_.get(n,n)); cls[idm==i]=j
iT,iB,iV=M.index('tan'),M.index('brown'),M.index('violet')
for pi,(n,o) in enumerate(obs.items()):
    u=o.data.uv_layers[0].uv; MW=o.matrix_world
    for f in o.data.polygons:
        t=np.array([u[i].vector[:] for i in f.loop_indices])*N; loc=[o.data.vertices[i].co for i in f.vertices]; W=[(MW@p)*1057 for p in loc]
        nn=(W[1]-W[0]).cross(W[2]-W[0]).normalized()
        a,b=np.floor(t.min(0)).astype(int)-3,np.ceil(t.max(0)).astype(int)+3; gx,gy=np.meshgrid(np.arange(a[0],b[0]+1),np.arange(a[1],b[1]+1)); xs,ys=gx+.5,gy+.5
        d=(t[1]-t[0])[0]*(t[2]-t[0])[1]-(t[1]-t[0])[1]*(t[2]-t[0])[0]
        if abs(d)<1e-6: continue
        w1=((xs-t[0][0])*(t[2]-t[0])[1]-(ys-t[0][1])*(t[2]-t[0])[0])/d; w2=((t[1]-t[0])[0]*(ys-t[0][1])-(t[1]-t[0])[1]*(xs-t[0][0]))/d; w0=1-w1-w2
        ins=(np.minimum(np.minimum(w0,w1),w2)>=0)&(gx>=0)&(gy>=0)&(gx<N)&(gy<N)
        X,Y=gx[ins],gy[ins]; part[Y,X]=pi; wt[Y,X]=((W[1]-W[0]).cross(W[2]-W[0]).length/abs(d))
        q=None
        if n.startswith('shoulder'):
            for qi,Q in enumerate(orc.QF[n[-1]]):
                qn=(Q[1]-Q[0]).cross(Q[3]-Q[0]).normalized()
                if abs(qn.dot(nn))>.98 and all(abs(qn.dot(p-Q[0]))<4.5 for p in W) and nn.dot(sum(Q,Vector())/4-orc.P(424 if n[-1]=='R' else 966,721.5,360))>0: q=(qi,Q)
        if q or (n=='shield' and nn.length and f.normal.x>.6):
            e=ins|((np.minimum(np.minimum(w0,w1),w2)>=-3/abs(d)**.5)&(gx>=0)&(gy>=0)&(gx<N)&(gy<N)); X,Y=gx[e],gy[e]
            P=[W[k] if q else loc[k]*1057 for k in range(3)]
            pos=sum(np.array(p[:])[None]*w[e][:,None] for p,w in zip(P,(w0,w1,w2)))
            own=cls[Y,X]
            if q:
                Q=q[1]; o0=np.array(Q[0][:]); e1=np.array((Q[1]-Q[0])[:]); e2=np.array((Q[3]-Q[0])[:]); G=np.linalg.inv(np.array([[e1@e1,e1@e2],[e1@e2,e2@e2]])); r_=np.stack([(pos-o0)@e1,(pos-o0)@e2],1)@G
                H,Wd=pc.shape; iy=np.clip((r_[:,0]*H).astype(int),0,H-1); ix=np.clip((r_[:,1]*Wd).astype(int),0,Wd-1)
                if q[0]%2: ix=Wd-1-ix
                if n[-1]=='L': iy=H-1-iy
                c2=np.where(pc[iy,ix]==1,1,0); rr=pr[iy,ix]; keep=own==iV
                new=np.where((c2==1)[:,None],TAN,BR)*rr; C=col[Y,X]; col[Y,X]=np.where(keep[:,None],C,new); cls[Y,X]=np.where(keep,iV,np.where(c2==1,iT,iB)); swapd+=len(X)
            else:
                k=390/985.; xx=(pos[:,1]/k+628-272)/(984-272); yy=(604-pos[:,2]/k-152)/(1095-152)
                ix=np.clip((sb[0]+xx*(sb[1]-sb[0])).astype(int),0,2399); iy=np.clip((sb[2]+yy*(sb[3]-sb[2])).astype(int),0,2399)
                c2=sc[iy,ix]; ok=((own==iT)&(c2==1))|((own==iB)&(c2==0)); new=np.where((own==iT)[:,None],TAN,BR)*sr[iy,ix]; C=col[Y,X]; col[Y,X]=np.where(ok[:,None],new,C); swapd+=ok.sum()
print('OK texels taken straight from Tripo rims/tape',int(swapd))
# measured on the approved pictures: mean of flat areas (numbers only)
REF={k:load(f'{HERE}/ref/{k}.png')[...,:3] for k in('master_front','master_back','master_left','shield','club')}
def meas(L): 
    A=[REF[r][y:y+h,x:x+w].reshape(-1,3) for r,x,y,w,h in L]; return np.concatenate(A).mean(0)*255
F,K,L_='master_front','master_back','master_left'
TG={'olive':meas([(F,570,300,240,120),(F,600,155,180,45),(K,545,150,300,140),(L_,740,150,90,70),(F,150,570,170,110),(K,150,570,170,110)]),
 'vest':meas([(F,640,470,110,60),(F,470,440,80,60),(F,840,440,80,60),(K,570,350,80,150),(K,745,350,80,150)]),
 'tape':meas([(F,610,556,190,22),(K,610,556,190,22),(F,500,615,60,12)]),'skirt':meas([(F,645,650,100,110),(F,550,660,60,100),(F,780,660,60,100),(K,645,650,100,110)]),
 'tusk':meas([(F,522,200,50,90),(F,828,200,50,90),(F,545,110,14,80)]),'plate':meas([(F,1000,300,60,70),(L_,655,285,100,100),(K,300,290,60,80)]),'rim':meas([(F,270,380,60,8),(L_,650,255,110,8)]),
 'arrow':meas([(K,675,390,38,100)]),'stain':meas([(F,352,300,34,34)]),'shield':meas([('shield',400,280,130,180),('shield',650,300,150,180),('shield',400,660,150,250)]),'srim':meas([('shield',285,650,40,340),('shield',930,450,40,200)]),
 'club':meas([('club',420,300,180,180),('club',440,720,140,220)]),'cband':meas([('club',420,560,170,70)])}
for n in names:      # calmer card where shape or drawing must read
    for c,k in(('violet',.45),('cream',.3),('eyedark',.3),('tusk',.55),('olive_d',.6)):
        m=(part==names.index(n))&(cls==M.index(c))
        if m.any(): mu=col[m].mean(0); mm=(cls==M.index(c)); mm&=blur((part==names.index(n)).astype(np.float32),6)>0; col[mm]=mu+(col[mm]-mu)*k
J=[('head','olive','olive'),('head','tusk','tusk'),('chest_armour','brown','vest'),('chest_armour','tan','arrow'),('belts','tan','tape'),('skirt','brown','skirt'),('skirt','tan','rim'),('shield','brown','shield'),('shield','tan','srim'),('club','brown','club'),('club','tan','cband')]
J+=[(n,'olive','olive') for n in obs if n not in('head',) and n[:4] in('ches','wais','hips','uppe','fore','fist','thig','shin','foot') and n!='chest_armour']+[(f'shoulder_plate_{x}',a,b) for x in'RL' for a,b in(('brown','plate'),('tan','rim'))]+[('shoulder_plate_R','violet','stain')]
for n,c,t in J:
    m=(part==names.index(n))&(cls==M.index(c))
    if not m.any(): print('OK none',n,c); continue
    # grow the correction into the padding of the same part
    tg=TG[t]/255; mm=(cls==M.index(c))&(blur((part==names.index(n)).astype(np.float32),6)>0)
    for _ in range(4):
        w=wt[m][:,None]; mean=(col[m]*w).sum(0)/w.sum(); col[mm]=np.clip(col[mm]*(tg/mean),0,1)
        m=(part==names.index(n))&(cls==M.index(c)); mm&=~m; mm|=m
        break
    w=wt[m][:,None]; g=(col[m]*w).sum(0)/w.sum()*255
    if n in('head','chest_armour','belts','skirt','shield','club','shoulder_plate_R'): print('OK colour %-16s %-6s master %s  atlas %s  diff %s'%(n,c,TG[t].round().astype(int),g.round().astype(int),(g-TG[t]).round(1)))
print('OK coverage %.3f'%(part>=0).mean())
for _ in range(10):  # pad the islands
    e=part<0; 
    break
def save(a,p):
    h=a.shape[0]; o=np.ones((h,h,4),np.float32); o[...,:3]=np.clip(a,0,1); im=bpy.data.images.new(os.path.basename(p),h,h); im.pixels=o.ravel().tolist(); im.filepath_raw=p; im.file_format='PNG'; im.save()
# downsample with island weights so that the empty background never bleeds in
def fill(a,m,n):
    a=a.copy(); m=m.copy()
    for _ in range(n):
        k=np.zeros(a.shape[:2],np.float32); z=np.zeros_like(a)
        for dy,dx in((0,1),(1,0),(0,-1),(-1,0)):
            q=np.roll(m,(dy,dx),(0,1)); z+=np.roll(a,(dy,dx),(0,1))*q[...,None]; k+=q
        g=(~m)&(k>0); a[g]=z[g]/k[g][:,None]; m=m|g
    return a
full=part>=0; col=fill(col,full,12)
for size in(1024,512):
    r=N//size; a=col.reshape(size,r,size,r,3).mean((1,3))
    if size==512:   # keep fibre and edges crisp
        b=blur(a,1); a=a+(a-b)*.45
    save(a,f'{HERE}/v3/orc_v3_{size}.png')
print('OK saved')
im=bpy.data.images.load(f'{HERE}/v3/orc_v3_512.png',check_existing=False); a=np.array(im.pixels[:],np.float32).reshape(512,512,4)[...,:3].repeat(4,0).repeat(4,1); worst=0
for n,c,t in J:
    m=(part==names.index(n))&(cls==M.index(c))
    if m.any():
        w=wt[m][:,None]; g=(a[m]*w).sum(0)/w.sum()*255; d=np.abs(g-TG[t]).max(); worst=max(worst,d)
        if (n,c) in(('head','olive'),('head','tusk'),('chest_armour','brown'),('belts','tan'),('skirt','brown')) or d>5: print('OK 512 file',n,c,'master',TG[t].round().astype(int),'atlas',g.round().astype(int),'worst channel %.1f'%d)
