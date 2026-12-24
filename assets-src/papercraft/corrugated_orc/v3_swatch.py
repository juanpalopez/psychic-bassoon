"""card surface swatches from the Tripo parts (flat texture views), light removed: each is ratio to its own local mean, x0.6"""
import bpy,os,sys,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from orc import HERE
def load(p):
    im=bpy.data.images.load(p); return np.array(im.pixels[:],np.float32).reshape(im.size[1],im.size[0],4)[::-1,:,:3]
def blur(a,r):
    for ax in(0,1):
        n=a.shape[ax]; p=np.pad(a,[(r,r) if i==ax else (0,0) for i in range(3)],mode='reflect'); c=np.cumsum(p,ax); c=np.concatenate([np.zeros_like(np.take(c,[0],ax)),c],ax)
        a=(np.take(c,range(2*r+1,2*r+1+n),ax)-np.take(c,range(n),ax))/(2*r+1)
    return a
def sw(name,src,x,y,w,h,amp,sat=.35,r=45,flip=False):
    a=load(f'{HERE}/tripo/w_{src}.png')[y:y+h,x:x+w]; b=a
    for _ in range(3): b=blur(b,min(r,min(w,h)//2-1))
    q=a/np.maximum(b,.02); l=q.mean(2,keepdims=True); q=l+(q-l)*sat
    q=np.clip(1+(q-1)*amp,.35,1.62); q/=q.mean((0,1),keepdims=True); print('OK',name,(w,h),'std %.3f'%q.mean(2).std())
    if flip: q=np.concatenate([q,q[::-1]]); h*=2
    o=np.ones((h,w,4),np.float32); o[...,:3]=np.clip(q*.6,0,1)
    im=bpy.data.images.new(name,w,h); im.pixels=o[::-1].ravel().tolist(); im.filepath_raw=f'{HERE}/tex_v3/{name}.png'; im.file_format='PNG'; im.save()
sw('shieldb','shield_px',570,1300,470,470,1.9)
sw('brown','chest_armour_px',900,1000,600,600,2.6)
sw('olive','chest_armour_px',900,1000,600,600,2.3,sat=.15)
sw('tan','belts_skirt_nx',700,712,256,128,2.0,r=30,flip=True)
sw('rim','shield_px',600,985,280,140,2.2,r=40,flip=True)
