"""How the unit scripts key motion that does not look like a robot (#630).

Feet are planted, not swung: a clip says where each sole is, frame by frame, and `leg` solves
the thigh and the knee from there, so a foot on the ground stays where it was put. `gait` is
such a path for a walk or a run, with the heel landing first and the toe leaving last. All
other joints are keyed as poses (`keys`) or waves, and the loose parts read them some frames
late. Angles are degrees about +Y (positive swings a hanging limb back and drops a toe),
lengths are model metres, the model faces +X.
"""
from math import sin,cos,acos,atan2,radians,degrees,hypot,pi

def clamp(x,a,b): return max(a,min(b,x))
def smooth(t): t=clamp(t,0,1); return t*t*(3-2*t)
def lerp(a,b,t): return a+(b-a)*t
# 's' slow in and out, 'in' gathers speed (a fall, a blow), 'out' arrives softly (a recoil)
EASE={'s':smooth,'in':lambda t:t*t,'out':lambda t:1-(1-t)**2,'lin':lambda t:t,'hit':lambda t:t*t*t}

def keys(K,f,defaults):
    """The pose at frame `f` of [(frame, {channel: value}, ease into this key)]."""
    f=clamp(f,K[0][0],K[-1][0])
    for a,b in zip(K,K[1:]):
        if f<=b[0]:
            t=EASE[b[2]]((f-a[0])/(b[0]-a[0])); A,B=dict(defaults,**a[1]),dict(defaults,**b[1])
            return {k:lerp(A[k],B[k],t) for k in A}

def late(at,f,lags,loop=None):
    """`at(f)`, but each channel of `lags` as it was that many frames ago: loose parts follow."""
    pose=at(f)
    for k,n in lags.items(): pose[k]=at((f-n)%loop if loop else max(0,f-n))[k]
    return pose

def leg(hip,ankle,pitch,rest):
    """Two-bone reach in the walking plane: the turns of thigh, calf and foot that put the
    ankle at `ankle` (x, z) with the foot pitched, from `hip`, the knee forward. `rest` is the
    (hip, knee, ankle) of the unposed leg; the turns are from there, and the thigh's is in the
    world, so take the pelvis's own pitch off it."""
    R,K,A=rest; t,s=hypot(K[0]-R[0],K[1]-R[1]),hypot(A[0]-K[0],A[1]-K[1])
    down=lambda p,q:degrees(atan2(p[0]-q[0],p[1]-q[1]))
    dx,dz=ankle[0]-hip[0],ankle[1]-hip[1]; d=clamp(hypot(dx,dz),abs(t-s)+1e-4,t+s-1e-5)
    a=acos(clamp((t*t+d*d-s*s)/(2*t*d),-1,1)); b=acos(clamp((t*t+s*s-d*d)/(2*t*s),-1,1))
    thigh=degrees(atan2(-dx,-dz)-a)-down(R,K); calf=degrees(pi-b)-(down(K,A)-down(R,K))
    return thigh,calf,pitch-thigh-calf

def foot(x,pitch,ankle,heel,toe,z=0.0):
    """Where the ankle (x, z) is when a flat sole would be at `x` and the foot is pitched: it
    rolls about the heel (toe up, pitch < 0) or the toe (heel up, pitch > 0)."""
    p=heel if pitch<0 else toe; s,c=sin(radians(pitch)),cos(radians(pitch))
    return (x+p-p*c+ankle*s, z+p*s+ankle*c)

def gait(u,stride,duty,lift,ankle,heel,toe,strike=-14.0,off=30.0):
    """A foot `u` of the way (0 to 1) round a walk or run cycle, touching down at 0: the ankle
    (x, z, pitch). On the ground (u < duty) the sole goes back at `stride` a cycle, which is the
    speed the body goes forward, so it does not slide."""
    u%=1.0; reach=stride*duty/2
    def down(v):
        p=strike*(1-smooth(v/(.25*duty)))+off*smooth((v-.6*duty)/(.4*duty))
        x,z=foot(reach-stride*v,p,ankle,heel,toe); return x,z,p
    if u<duty: return down(u)
    s=(u-duty)/(1-duty); x0,z0,_=down(duty-1e-6); x1,z1,_=down(0)
    # a Hermite curve: it leaves and lands at the ground's own speed
    m=-stride*(1-duty); h=s*s*(3-2*s)
    x=lerp(x0,x1,h)+m*(s*(1-s)*(1-s))-m*(s*s*(1-s))
    return x, lerp(z0,z1,s)+lift*sin(pi*s)**.8, lerp(off,strike,smooth((s-.1)/.8))
