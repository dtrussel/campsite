"""Prototype for ticket 09, not game code: rough tool tiers. Usage: tiers.py leo|nela <out dir>. Writes <hero>_<take><tier>.glb (add-ons in model rest space)."""
import math, os, sys
R=os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../art"); sys.path.insert(0,R)
import bpy
from mathutils import Vector, noise
from lib import common
from characters import chibi, planar, leo, nela
from characters.planar import Kit, lock, slab, roll
hero=sys.argv[1]; OUT=sys.argv[2]; os.makedirs(OUT,exist_ok=True)
V=Vector
IRON,BRASS,ROPE,LEATH=(0.56,0.58,0.66),(0.95,0.7,0.22),(0.86,0.7,0.44),(0.5,0.27,0.15)
WOOD,WOODL=(0.5,0.3,0.17),(0.7,0.46,0.25)
EMBER,FLAME,FTIP=(1.0,0.36,0.06),(1.0,0.55,0.08),(1.0,0.85,0.3)
GLOWC,GLOWL=(0.45,1.0,0.75),(0.8,1.0,0.9)
BLUE,LEAF,LEAFL=(0.2,0.45,0.85),(0.4,0.7,0.18),(0.75,0.92,0.35)
class Look:
    def __init__(s): s.solid,s.glow=[],[]
    def add(s,o,c,glow=False):
        common.color_by(o,c) if callable(c) else common.set_color(o,c)
        (s.glow if glow else s.solid).append((o,c))
def band(x,r,w,c=V((0,0,0)),sides=10):
    return planar.planar([((x-w/2,c.y,c.z),r,r,2.2),((x+w/2,c.y,c.z),r,r,2.2)],(0,1,0),(0,0,1),"band",sides=sides,bevel=0.008)
def ball(at,r,seg=(9,6)): return planar.finish(chibi.ellipsoid(at,(r,r,r),name="ball",segs=seg),r*0.1,angle=10)
def spike(a,b,r,face=(0,0,1),thick=1.0,blunt=0.3):
    a,b=V(a),V(b); return lock(a,[a.lerp(b,0.4),b],r,face,thick=thick,blunt=blunt,name="spike")[0]
def crystal(a,d,l,r):
    a=V(a); d=V(d).normalized(); u=d.orthogonal().normalized(); w=d.cross(u)
    return planar.planar([(a,r*0.7,r*0.7,2),(a+d*l*0.62,r,r,2),(a+d*l,r*0.08,r*0.08,2)],u,w,"crystal",sides=6,bevel=0.004)
def staff_c(t):
    away=1.0
    return V((0,noise.noise(V((t*5,1,0))),noise.noise(V((t*5,5,0)))))*0.08*away
# ---- Leo
def leo_look(take,n):
    L=Look(); down=None
    rig=RIG; down=chibi.idle_hand_height(rig); top=leo.STAFF_TOP
    def c(x): return staff_c((down-x)/(down+top))
    e=V((-top,0,0))+c(-top)
    def at(u,y=0,z=0): return e+V((-u,y,z))
    ring=lambda k,a0=0.0:[a0+i*math.tau/k for i in range(k)]
    if take=="a":
        if n>=1:
            L.add(band(-0.62,0.108,0.075,c(-0.62)),IRON); L.add(band(-0.42,0.078,0.06,c(-0.42)),IRON)
            for i in range(4): L.add(band(-0.475-i*0.026,0.082+0.004*i,0.032,c(-0.5)),ROPE)
            for a in ring(4,0.5):                        # tent pegs through the knot
                d=V((-0.25,math.cos(a),math.sin(a))); p=e+V((0.0,0,0))
                L.add(spike(p+d*0.08,p+d*0.36,0.05,blunt=0.5),(0.72,0.75,0.82))
                L.add(ball(p+d*0.14,0.062),IRON)
        if n>=2:
            r=0.12 if n==2 else 0.145; h=0.3 if n==2 else 0.36
            L.add(band(e.x-0.1,0.1,0.05,V((0,e.y,e.z))),IRON)
            L.add(ball(at(0.12+h*0.42),r*0.86),EMBER,True)
            for a in ring(5):
                y,z=math.cos(a),math.sin(a)
                L.add(roll([at(0.1,y*0.08,z*0.08),at(0.1+h*0.3,y*r*1.15,z*r*1.15),at(0.1+h*0.7,y*r*1.15,z*r*1.15),at(0.1+h*(1.0 if n==2 else 1.15),y*r*(0.35 if n==2 else 1.5),z*r*(0.35 if n==2 else 1.5))],[0.024,0.026,0.024,0.018],(1,0,0) if False else (0,-z,y),name="rib",sides=6,flat=1.0),IRON if n==2 else BRASS)
            if n==2: L.add(ball(at(0.1+h),0.05),BRASS)
        if n>=3: flames(L,at,0.26,1.0); L.add(band(-0.51,0.078,0.03,c(-0.5)),EMBER,True); L.add(band(-0.2+0.0-0.13,0.062,0.035,c(-0.33)),EMBER,True)
    else:
        if n>=1:
            for a,s in ((0.2,1.0),(2.3,0.9),(4.2,1.05)):      # roots grow into horns
                y,z=math.cos(a),math.sin(a)
                h,_=lock(at(0.0,y*0.07,z*0.07),[at(-0.02,y*0.31*s,z*0.31*s),at(0.2,y*0.38*s,z*0.38*s),at(0.4*s,y*0.22*s,z*0.22*s)],0.085,(1,0,0),thick=1.0,name="horn")
                L.add(h,lambda p,nn:common.lerp(WOOD,WOODL,max(0,min(1,(e.x+0.05-p.x)/0.3))))
            for i in range(5): L.add(band(-0.44-i*0.03,0.07+0.004*i,0.034,c(-0.5)),ROPE)
            for a in (1.2,3.4):
                y,z=math.cos(a),math.sin(a); L.add(spike(at(-0.3,y*0.06,z*0.06),at(-0.22,y*0.26,z*0.26),0.06,(1,0,0),thick=0.3,blunt=0.15),LEAFL)
        if n>=2:
            L.add(ball(at(0.2),0.115 if n==2 else 0.13),EMBER,True)
            for i,a in enumerate(ring(5,0.3)):                # cracks that glow in the wood
                x=-0.36-0.1*i; q=c(x); rr=0.045+0.05*max(0,(-x-0.4))/0.4
                L.add(slab((0.1,0.024,0.024),V((x,math.cos(a*2)*rr*1.02,math.sin(a*2)*rr*1.02))+q,bevel=0.004),FLAME,True)
        if n>=3:
            flames(L,at,0.2,1.05)
            for a in ring(5,0.8):
                y,z=math.cos(a),math.sin(a); L.add(spike(at(-0.02,y*0.1,z*0.1),at(0.12,y*0.42,z*0.42),0.075,(1,0,0),thick=0.35,blunt=0.15),lambda p,nn:common.lerp((0.8,0.16,0.08),FTIP,max(0,min(1,(V((0,p.y-e.y,p.z-e.z)).length-0.12)/0.28))))
    return L
def flames(L,at,u,k):
    for a,h,o in ((0,0.52,0.0),(1.0,0.36,0.09),(3.1,0.4,0.1),(5.0,0.33,0.09)):
        y,z=math.cos(a)*o,math.sin(a)*o
        f,_=lock(at(u,y*0.6,z*0.6),[at(u+h*0.35*k,y*1.7+0.03,z*1.7),at(u+h*0.7*k,y*1.3-0.03,z*1.4),at(u+h*k,y*1.5+0.05,z*1.6)],0.13*k if o==0 else 0.085*k,(0,1,0.3),thick=0.8,blunt=0.1,name="flame")
        L.add(f,FTIP if o==0 else FLAME,True)
# ---- Nela
def nela_look(take,n):
    L=Look(); F,S=nela.FORK,nela.SPREAD
    tips=[V((-F,0,s*S)) for s in (-1,1)]
    def fork(fy,spread,top,r,wood,bandc,y0=0.0):
        ends=[]
        for s in (-1,1):
            t=V((-top,fy,s*spread)); path=chibi.sweep(V((-0.2,y0,s*0.02)),[V((-0.3,fy*0.8,s*spread*0.8)),V((-top*0.75,fy,s*spread*1.1)),t],steps=6)
            L.add(roll(path,[r,r,r*0.95,r*0.9,r*0.9,r*0.9],(0,1,0),name="prong",sides=8,flat=1.0),wood); ends.append(t)
            L.add(band(t.x+0.05,r*1.25,0.045,V((0,t.y,t.z)),8),bandc)
        a,b=ends[0]+V((0.05,-0.04,0)),ends[1]+V((0.05,-0.04,0))
        path=chibi.sweep(a,[a+V((0.06,-0.1,0.08)),b+V((0.06,-0.1,-0.08)),b],steps=7)
        return ends,path
    glowing=n>=3
    if take=="a":
        if n>=1:
            for t in tips: L.add(band(t.x-0.012,0.078,0.07,V((0,t.y,t.z)),8),BRASS); L.add(ball(t+V((-0.05,0,0)),0.058),BRASS)
            L.add(slab((0.13,0.15,0.18),V((-0.235,0,0)),bevel=0.02),IRON)
            for z in (-0.045,0.045): L.add(ball(V((-0.235,0.07,z)),0.02),BRASS)
            L.add(slab((0.12,0.045,0.17),V((-F+0.1,-0.105,0)),bevel=0.02),LEATH)
        if n>=2:
            ends,path=fork(0.17,S*1.75,F+0.02,0.036,IRON,BLUE,0.03)
            if not glowing: L.add(roll(path,[0.022]*7,(1,0,0),name="r",sides=6,flat=0.8),BLUE)
            for t in ends: L.add(ball(t+V((-0.02,0,0)),0.045),BRASS)
        if glowing:
            L.add(roll(path,[0.03]*7,(1,0,0),name="r",sides=6,flat=0.8),GLOWC,True)
            for t in tips: # small lantern bulbs
                L.add(ball(t+V((-0.13,0,0)),0.068),GLOWC,True); L.add(band(t.x-0.075,0.06,0.03,V((0,t.y,t.z)),8),BRASS); L.add(band(t.x-0.195,0.045,0.03,V((0,t.y,t.z)),8),BRASS)
            L.add(crystal((-0.235,0.09,0),(0,1,0),0.09,0.04),GLOWL,True)
    else:
        wood=lambda p,nn:common.lerp(WOOD,WOODL,max(0,min(1,(-p.x-0.2)/0.4)))
        if n>=1:
            for s,t in zip((-1,1),tips):
                h,_=lock(t+V((0.05,0,0)),[t+V((-0.1,0,s*0.03)),t+V((-0.26,0,s*0.13)),t+V((-0.2,0,s*0.28))],0.07,(0,1,0),thick=1.0,name="curl"); L.add(h,wood)
                L.add(spike(t+V((0.16,0,s*0.03)),t+V((0.04,0,s*0.27)),0.075,(0,1,0),thick=0.3,blunt=0.15),LEAFL)
            for i in range(3): L.add(band(-0.235-i*0.03,0.075+0.012*i,0.034),ROPE)
        if n>=2:
            ends,path=fork(0.05,S*2.1,F-0.1,0.04,wood,(0.66,0.34,0.74))
            if not glowing: L.add(roll(path,[0.022]*7,(1,0,0),name="r",sides=6,flat=0.8),(0.66,0.34,0.74))
        if glowing:
            L.add(roll(path,[0.03]*7,(1,0,0),name="r",sides=6,flat=0.8),GLOWC,True)
            for s,t in zip((-1,1),tips):
                L.add(crystal(t+V((-0.05,0.02,0)),(-1,0.1,-s*0.12),0.24,0.055),GLOWC,True)
                L.add(crystal(t+V((-0.03,0.02,-s*0.02)),(-0.7,0.2,-s*0.7),0.14,0.036),GLOWL,True)
            for s,t in zip((-1,1),ends): L.add(crystal(t+V((-0.0,0,0)),(-1,0,s*0.35),0.17,0.042),GLOWC,True)
            L.add(crystal((-0.26,0.06,0),(-0.6,1,0),0.13,0.045),GLOWL,True)
    return L
mod=leo if hero=="leo" else nela
for take in "ab":
    for n in (1,2,3):
        RIG=chibi.load_rig(); mod.PROP.stretch_rig(RIG)
        look=(leo_look if hero=="leo" else nela_look)(take,n)
        M=chibi.bone_frame(RIG,"handslot.r"); out=[]
        for nm,parts in (("solid",look.solid),("glow",look.glow)):
            groups={}
            for o,c in parts: groups.setdefault(c if nm=="glow" else 0,[]).append(o)
            for k,(c,objs) in enumerate(groups.items()):
                for o in objs: o.data.materials.clear()
                m=common.join(objs,"%s%d"%(nm,k)); m.data.transform(M); common.shade_smooth(m)
                if nm=="glow":
                    mat=bpy.data.materials.new("glow"); mat.use_nodes=True; b=mat.node_tree.nodes["Principled BSDF"]
                    lin=list(c)+[1]; b.inputs["Emission Color"].default_value=lin; b.inputs["Emission Strength"].default_value=1; b.inputs["Base Color"].default_value=lin
                    m.data.materials.append(mat)
                else: chibi.quick_material(m)
                out.append(m)
        print(hero,take,n,"tris",common.triangle_count(out))
        common.select_only(out); bpy.ops.export_scene.gltf(filepath="%s/%s_%s%d.glb"%(OUT,hero,take,n),export_format="GLB",use_selection=True,export_yup=True,export_vertex_color="ACTIVE")
