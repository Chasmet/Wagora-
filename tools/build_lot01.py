import bpy, math, os, json
from mathutils import Vector
from math import sin,cos,pi
from pathlib import Path
ROOT=Path(os.environ.get("WAGORA_LOT_ROOT",Path(__file__).resolve().parents[1]))
MATS={}; PARTS=[]; BONES={}; arm=None
def clear():
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    for ac in list(bpy.data.actions): bpy.data.actions.remove(ac)
    for d in list(bpy.data.meshes):
        if not d.users:bpy.data.meshes.remove(d)
    PARTS.clear();BONES.clear()
def mat(name,c,metal=0,rough=.45,glow=0):
    if name in MATS:return MATS[name]
    m=bpy.data.materials.new(name);m.diffuse_color=(*c,1);m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*c,1);p.inputs['Metallic'].default_value=metal;p.inputs['Roughness'].default_value=rough
    if glow:p.inputs['Emission Color'].default_value=(*c,1);p.inputs['Emission Strength'].default_value=glow
    MATS[name]=m;return m
gold=mat('laiton dore',(.87,.48,.075),.85,.26); gold2=mat('or clair',(1,.72,.24),.78,.23); dark=mat('acier sombre',(.045,.065,.09),.72,.35); bronze=mat('cuivre',(.44,.19,.09),.7,.35)
ivory=mat('ivoire',(.84,.83,.68),.15,.42); red=mat('rouge vermillon',(.7,.045,.055),.15,.34); ruby=mat('rubis',(.88,.08,.23),.35,.24,.25); cyan=mat('cyan luminescent',(.045,.68,1),.18,.24,2.2); purple=mat('amethyste',(.43,.11,.73),.35,.26,.4); green=mat('jade',(.08,.47,.29),.3,.4); teal=mat('petrole',(.035,.22,.28),.5,.38); white=mat('neige',(.8,.96,1),.06,.52); sky=mat('azur',(.09,.46,.91),.22,.31); orange=mat('braise',(1,.22,.025),.2,.3,1.8); moss=mat('mousse',(.18,.39,.09),.05,.78); bark=mat('ecorce',(.24,.12,.06),.04,.8); black=mat('obsidienne',(.06,.046,.09),.3,.28); sand=mat('ocre',(.64,.36,.15),.17,.54); pearl=mat('nacre',(.64,.79,.87),.4,.28); violet=mat('lueur violette',(.58,.13,1),.12,.28,2.0); amber=mat('ambre lumineux',(1,.55,.08),.2,.25,1.6); lime=mat('lueur jade',(.19,1,.42),.2,.28,1.65); blue=mat('givre bleu',(.16,.53,.73),.36,.35); leather=mat('cuir',(.24,.105,.05),0,.7)
def bone(n,pos,parent="Root"):
    BONES[n]=(Vector(pos),parent);return n
def init():
    bone('Root',(0,0,0),None)
def bind(obj,m,bn='Body',smooth=False,bevel=0):
    obj.data.materials.append(m)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if bevel:
        mod=obj.modifiers.new('Bords arrondis','BEVEL');mod.width=bevel;mod.segments=2
        bpy.ops.object.modifier_apply(modifier=mod.name)
    if smooth:
        for p in obj.data.polygons:p.use_smooth=True
    vg=obj.vertex_groups.new(name=bn);vg.add(list(range(len(obj.data.vertices))),1,'REPLACE')
    PARTS.append(obj);return obj
def sphere(loc,scale,m,bn='Body',seg=16,rings=10):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=rings,location=loc)
    o=bpy.context.object;o.scale=scale;return bind(o,m,bn,True)
def cube(loc,scale,m,bn='Body',bevel=.015,rot=None):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc)
    o=bpy.context.object;o.scale=scale
    if rot:o.rotation_euler=rot
    return bind(o,m,bn,False,bevel)
def cyl(a,b,r,m,bn='Body',r2=None,verts=16,smooth=True):
    a=Vector(a);b=Vector(b);d=b-a
    bpy.ops.mesh.primitive_cone_add(vertices=verts,radius1=r,radius2=r if r2 is None else r2,depth=d.length,location=(a+b)/2)
    o=bpy.context.object;o.rotation_euler=d.to_track_quat('Z','Y').to_euler()
    return bind(o,m,bn,smooth)
def ring(loc,major,minor,m,bn='Body',rot=(0,0,0),majorseg=24,minorseg=6):
    bpy.ops.mesh.primitive_torus_add(major_segments=majorseg,minor_segments=minorseg,location=loc,rotation=rot,major_radius=major,minor_radius=minor)
    return bind(bpy.context.object,m,bn,True)
def ico(loc,scale,m,bn='Body',sub=1,rot=None):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=1,location=loc);o=bpy.context.object;o.scale=scale
    if rot:o.rotation_euler=rot
    return bind(o,m,bn)
def crystal(loc,r,h,m,bn='Body',sides=6,rot=0):
    x,y,z=loc;vs=[]
    for zz,rr in [(z-h*.5,0),(z-h*.27,r),(z+h*.27,r),(z+h*.5,0)]:
        if rr==0:vs.append((x,y,zz))
        else:
            for i in range(sides):
                a=2*pi*i/sides+rot;vs.append((x+rr*cos(a),y+rr*sin(a),zz))
    faces=[]
    for j in range(sides):
        k=(j+1)%sides;faces.extend([(0,1+k,1+j),(1+j,1+k,1+sides+k,1+sides+j),(1+sides+j,1+sides+k,1+2*sides)])
    mesh=bpy.data.meshes.new('cristal');mesh.from_pydata(vs,[],faces);mesh.update();o=bpy.data.objects.new('cristal',mesh);bpy.context.collection.objects.link(o);bpy.context.view_layer.objects.active=o;o.select_set(True);return bind(o,m,bn)
def eyes(x,z,y=-.45,r=.085,glow=cyan,bn='Head'):
    for s in [-1,1]:
        sphere((s*x,y,z),(r*1.35,r*.55,r*1.1),dark,bn)
        sphere((s*x,y-.036,z),(r*.72,r*.33,r*.75),glow,bn)
def joints(a,b,r,primary,second,bn):
    cyl(a,b,r,primary,bn,r2=r*.8,verts=10);sphere(a,(r*1.28,)*3,second,bn,12,8)
def limb(name,a,b,c,r,primary,footmat,parent='Body'):
    bone(name,a,parent);joints(a,b,r,primary,footmat,name)
    sub=name+'_tip';bone(sub,b,name);joints(b,c,r*.8,primary,footmat,sub)
    sphere(c,(r*1.25,r*1.5,r*.63),footmat,sub,12,8)
    return name,sub
def wing(name,p,s,length,mat1,mat2,parent='Body',zdrop=0):
    bone(name,p,parent);x,y,z=p
    t=(x+s*length,y+.16,z+zdrop)
    cyl(p,t,.055,mat2,name,r2=.025,verts=8)
    # faceted membrane with thickness
    v=[(x,y-.13,z),(x+s*length*.4,y-.06,z+.05),t,(x+s*length*.75,y+.49,z+zdrop-.08),(x+s*length*.2,y+.37,z-.07)]
    verts=[(a,b,d+e) for e in [-.025,.025] for a,b,d in v]
    fs=[(0,1,2,3,4),(9,8,7,6,5)]+[(i,(i+1)%5,(i+1)%5+5,i+5) for i in range(5)]
    me=bpy.data.meshes.new('membrane');me.from_pydata(verts,[],fs);me.update();o=bpy.data.objects.new('membrane',me);bpy.context.collection.objects.link(o);bpy.context.view_layer.objects.active=o;o.select_set(True);bind(o,mat1,name)
    cyl((x,y+.16,z),(x+s*length*.74,y+.49,z+zdrop-.08),.027,mat2,name,verts=8)
def quad(primary,secondary,glow,style):
    # distinct body and articulated paws with hinged tail and jaw
    bone('Body',(0,0,.65));bone('Head',(0,-.43,.78),'Body')
    sphere((0,.02,.68),(.34,.55,.25),primary)
    sphere((0,.23,.69),(.28,.29,.26),secondary)
    sphere((0,-.48,.78),(.26,.26,.23),primary,'Head')
    sphere((0,-.67,.70),(.20,.20,.14),secondary,'Head')
    eyes(.15,.83,-.68,.062,glow)
    bone('Jaw',(0,-.55,.65),'Head');sphere((0,-.68,.634),(.16,.19,.065),secondary,'Jaw')
    for s in [-1,1]:
        for f,y in [('F',-.30),('B',.32)]:
            limb(f'Leg_{f}_{s}',(s*.25,y,.66),(s*.31,y+.05,.34),(s*.32,y-.055,.075),.085,primary,secondary)
        if style=='forest':
            cyl((s*.19,-.44,.95),(s*.34,-.32,1.22),.09,moss,'Head',r2=.008,verts=6)
            cyl((s*.24,-.33,1.04),(s*.4,-.17,1.14),.055,green,'Head',r2=.006,verts=6)
        elif style=='ice':
            cyl((s*.17,-.41,.94),(s*.22,-.32,1.17),.10,blue,'Head',r2=.005,verts=5)
        else:
            cyl((s*.17,-.44,.94),(s*.2,-.25,1.07),.08,orange,'Head',r2=.009,verts=5)
    bone('Tail',(0,.43,.70),'Body');cyl((0,.43,.70),(0,.93,.60),.145,primary,'Tail',r2=.07,verts=10)
    bone('TailTip',(0,.93,.60),'Tail');cyl((0,.93,.60),(0,1.27,.52),.073,secondary,'TailTip',r2=.008,verts=9)
    for i in range(5):
        z=.88;yy=-.24+i*.16
        if style=='forest':ico((0,yy,z),(.15,.11,.09),moss,sub=1)
        elif style=='ice':crystal((0,yy,z+.08),.09,.30,blue)
        else:cyl((0,yy,z-.02),(0,yy+.075,z+.20),.1,orange,r2=0,verts=5)
def enemy(idx):
    if idx==1: # beetle-like rail scavenger, wooden and copper plates
        bone('Body',(0,0,.48));sphere((0,0,.56),(.38,.47,.28),teal);sphere((0,.08,.68),(.37,.40,.22),bronze)
        for i in range(5):cube((0,.28-i*.12,.84),(.42,.075,.05),bark,bevel=.018)
        bone('Head',(0,-.35,.52),'Body');sphere((0,-.39,.57),(.27,.20,.19),dark,'Head');eyes(.11,.60,-.55,.07,lime)
        for s in [-1,1]:
            for j,y in enumerate([-.29,0,.27]):limb(f'Leg_{j}_{s}',(s*.30,y,.55),(s*.52,y+.04,.29),(s*.59,y-.06,.07),.07,bronze,dark)
            bone(f'Claw_{s}',(s*.19,-.49,.48),'Head');cyl((s*.19,-.49,.48),(s*.38,-.74,.44),.08,gold,f'Claw_{s}',r2=.014,verts=8)
            cyl((s*.19,-.49,.65),(s*.3,-.67,.85),.028,bronze,'Head',r2=.005)
        ring((0,.03,.77),.13,.027,gold);sphere((0,.03,.79),(.095,.095,.04),lime)
    elif idx==2:quad(moss,bark,lime,'forest')
    elif idx==3: # squat six-legged crystal crab
        bone('Body',(0,0,.48));ico((0,0,.61),(.43,.5,.28),dark,sub=2)
        for x,y,z,r,h in [(0,.12,.93,.19,.53),(-.24,.15,.82,.11,.35),(.24,.12,.85,.13,.4),(0,-.17,.83,.11,.29)]:crystal((x,y,z),r,h,purple)
        bone('Head',(0,-.34,.51),'Body');sphere((0,-.39,.52),(.26,.17,.15),black,'Head');eyes(.13,.56,-.52,.07,violet)
        for s in [-1,1]:
            for j,y in enumerate([-.19,.06,.30]):limb(f'Leg_{j}_{s}',(s*.29,y,.50),(s*.57,y+.03,.30),(s*.66,y+.02,.07),.075,purple,dark)
            bone(f'Claw_{s}',(s*.22,-.39,.52),'Head');sphere((s*.43,-.57,.51),(.17,.18,.13),dark,f'Claw_{s}')
            for a in [-1,1]:cyl((s*.43+a*.07,-.63,.52),(s*.43+a*.15,-.88,.5),.075,purple,f'Claw_{s}',r2=0,verts=5)
    elif idx==4:quad(black,sand,orange,'fire')
    elif idx==5: # fish-like autonomous swimmer
        bone('Body',(0,0,.78));sphere((0,0,.78),(.34,.55,.26),teal);sphere((0,-.02,.68),(.27,.43,.14),pearl)
        bone('Head',(0,-.25,.78),'Body');sphere((0,-.35,.78),(.31,.28,.24),blue,'Head');eyes(.21,.85,-.54,.085,amber)
        bone('Jaw',(0,-.44,.66),'Head');sphere((0,-.52,.65),(.25,.17,.07),dark,'Jaw')
        for s in [-1,1]:
            for j in range(3):cyl((s*(.035+j*.06),-.65,.71),(s*(.035+j*.06),-.68,.64),.034,ivory,'Head',r2=.002,verts=5)
            wing(f'Wing_{s}',(s*.24,.01,.77),s,.42,sky,pearl,zdrop=-.13)
        bone('Tail',(0,.39,.77),'Body');sphere((0,.51,.75),(.16,.21,.115),blue,'Tail')
        bone('TailTip',(0,.65,.76),'Tail');ico((0,.80,.77),(.065,.19,.29),sky,'TailTip')
        cyl((0,0,.98),(0,.22,1.25),.11,blue,r2=0,verts=5)
        for j in range(5):sphere((0,.31-j*.13,.98),(.043,.043,.035),cyan)
    elif idx==6:quad(white,blue,cyan,'ice')
    elif idx==7: # aerial mechanical ray
        bone('Body',(0,0,.85));ico((0,0,.89),(.30,.46,.18),ivory,sub=2)
        bone('Head',(0,-.22,.85),'Body');ico((0,-.28,.85),(.22,.23,.16),gold,'Head',sub=2);eyes(.11,.88,-.43,.052,cyan)
        for s in [-1,1]:
            wing(f'Wing_{s}',(s*.23,-.025,.88),s,.64,teal,gold,zdrop=.05)
            bone(f'Rotor_{s}',(s*.52,.14,.93),f'Wing_{s}');ring((s*.52,.14,.93),.13,.025,dark,f'Wing_{s}')
            for k in range(3):
                a=k*2*pi/3;cube((s*.52+.06*cos(a),.14+.06*sin(a),.93),(.12,.035,.02),gold,f'Rotor_{s}',bevel=.007,rot=(0,0,a))
        ring((0,.16,.99),.11,.025,gold);sphere((0,.16,1.01),(.075,.075,.04),cyan)
        bone('Tail',(0,.3,.85),'Body');cyl((0,.25,.85),(0,.65,.78),.09,ivory,'Tail',r2=.02,verts=6)
    elif idx==8: # forge biped with asymmetry
        bone('Body',(0,0,.65));cube((0,0,.80),(.56,.39,.53),dark,bevel=.065);cube((0,-.21,.82),(.45,.09,.38),bronze,bevel=.04)
        ring((0,-.275,.84),.115,.027,gold,rot=(pi/2,0,0));sphere((0,-.28,.84),(.085,.035,.085),orange)
        bone('Head',(0,0,1.02),'Body');cube((0,-.01,1.12),(.37,.31,.23),black,'Head',.045);eyes(.095,1.13,-.165,.052,orange)
        for s in [-1,1]:
            limb(f'Leg_{s}',(s*.18,0,.57),(s*.18,.015,.32),(s*.18,-.045,.08),.095,dark,bronze)
            bone(f'Arm_{s}',(s*.33,0,.96),'Body');sphere((s*.37,0,.91),(.145,.145,.145),bronze,f'Arm_{s}')
            cyl((s*.37,0,.90),(s*.44,-.06,.63),.092,dark,f'Arm_{s}')
            bone(f'Arm_{s}_tip',(s*.44,-.06,.63),f'Arm_{s}');cyl((s*.44,-.06,.63),(s*.44,-.16,.45),.10,bronze,f'Arm_{s}_tip',r2=.12)
            for k in [-1,1]:cyl((s*.44+k*.065,-.16,.45),(s*.44+k*.115,-.26,.34),.043,gold,f'Arm_{s}_tip',r2=.007)
        for s in [-1,1]:
            cyl((s*.19,.18,.82),(s*.19,.20,1.09),.065,bronze)
            ring((s*.19,.20,1.08),.062,.018,orange)
    elif idx==9: # spectral moth apparition
        bone('Body',(0,0,.83));sphere((0,0,.83),(.25,.37,.22),purple)
        bone('Head',(0,-.23,.86),'Body');sphere((0,-.27,.88),(.23,.18,.19),black,'Head')
        eyes(.10,.91,-.41,.065,violet)
        for s in [-1,1]:
            wing(f'Wing_{s}',(s*.20,-.08,.88),s,.69,black,violet,zdrop=.18)
            wing(f'WingSmall_{s}',(s*.16,.19,.79),s,.44,purple,pearl,zdrop=-.18)
            bone(f'Antenna_{s}',(s*.10,-.27,1.01),'Head')
            cyl((s*.1,-.27,1.01),(s*.24,-.22,1.27),.027,purple,f'Antenna_{s}',r2=.012)
            sphere((s*.24,-.22,1.27),(.045,)*3,violet,f'Antenna_{s}')
            bone(f'Tail_{s}',(s*.12,.24,.75),'Body');cyl((s*.12,.24,.75),(s*.24,.58,.41),.067,pearl,f'Tail_{s}',r2=.006,verts=8)
        for j in range(4):crystal((0,.22-.13*j,1.02),.055,.16,violet)
    elif idx==10: # floating Renaissance drone, spinning armoured cage
        bone('Body',(0,0,.82));sphere((0,0,.82),(.30,.30,.30),black);sphere((0,-.22,.82),(.19,.16,.19),dark)
        ring((0,-.35,.82),.14,.033,gold,rot=(pi/2,0,0));sphere((0,-.359,.82),(.111,.045,.111),cyan)
        bone('Ring',(0,0,.82),'Body');ring((0,0,.82),.42,.045,gold,'Ring',rot=(pi/2,0,0),majorseg=32)
        bone('Ring2',(0,0,.82),'Body');ring((0,0,.82),.38,.03,teal,'Ring2',rot=(0,pi/2,0))
        for j in range(3):
            a=2*pi*j/3; p=(.24*cos(a),.24*sin(a),.82);q=(.49*cos(a),.49*sin(a),.60);n=f'Arm_{j}';bone(n,p,'Body');cyl(p,q,.075,ivory,n,r2=.11,verts=10);ico(q,(.12,.12,.14),gold,n)
            cyl(q,(.63*cos(a),.63*sin(a),.48),.06,dark,n,r2=.009,verts=8);sphere(q,(.07,.07,.07),cyan,n)
def heartmesh():
    # heart sculpted via an extruded parametric outline, centered on front plane
    N=40;v=[]
    for y in [-.075,.075]:
        for i in range(N):
            t=2*pi*i/N;x=16*sin(t)**3/36;z=(13*cos(t)-5*cos(2*t)-2*cos(3*t)-cos(4*t))/36+.54;v.append((x,y,z))
    f=[tuple(range(N-1,-1,-1)),tuple(range(N,2*N))]+[(i,(i+1)%N,(i+1)%N+N,i+N) for i in range(N)]
    me=bpy.data.meshes.new('coeur');me.from_pydata(v,[],f);me.update();o=bpy.data.objects.new('coeur',me);bpy.context.collection.objects.link(o);bpy.context.view_layer.objects.active=o;o.select_set(True);bind(o,ruby,bevel=.025)
def collectible(idx):
    bone('Body',(0,0,.5))
    if idx==1:
        cyl((0,-.055,.50),(0,.055,.50),.31,gold,verts=40);ring((0,-.061,.5),.265,.028,gold2,rot=(pi/2,0,0),majorseg=32)
        ring((0,.061,.5),.265,.028,gold2,rot=(pi/2,0,0),majorseg=32)
        for s in [-1,1]:
            # raised rail insignia on front/back
            for x in [-.07,.07]:cube((x,s*.068,.5),(.035,.023,.31),gold2,bevel=.007)
            for z in [.41,.50,.59]:cube((0,s*.081,z),(.22,.025,.025),gold2,bevel=.004)
        for j in range(24):
            a=j*2*pi/24;cube((.303*cos(a),0,.5+.303*sin(a)),(.032,.1,.025),bronze,bevel=.004,rot=(0,-a,0))
    elif idx==2:
        cube((0,0,.32),(.53,.53,.50),teal,bevel=.05);cube((0,0,.59),(.58,.58,.13),teal,bevel=.028)
        for z,dim in [(.32,.505),(.59,.135)]:
            cube((0,0,z),(.09,.54 if z<.5 else .59,dim),gold,bevel=.007)
            cube((0,0,z),(.54 if z<.5 else .59,.09,dim),gold,bevel=.007)
        bone('Bow',(0,0,.66),'Body')
        for s in [-1,1]:
            ring((s*.12,0,.72),.13,.038,gold2,'Bow',rot=(pi/2,0,0),majorseg=20)
            cube((s*.08,-.06,.64),(.18,.065,.045),gold2,'Bow',.008,rot=(0,s*.35,0))
        sphere((0,0,.69),(.068,.06,.055),gold2,'Bow')
    elif idx==3:
        heartmesh()
        # star highlight, bevel metallic border omitted to retain shape
        sphere((-.16,-.095,.69),(.075,.02,.037),pearl)
    elif idx==4:
        crystal((0,0,.52),.24,.76,cyan)
        bone('Orbit',(0,0,.52),'Body');ring((0,0,.52),.31,.026,gold,'Orbit',rot=(.35,.45,0))
        for j in range(3):
            a=j*2*pi/3;ico((.31*cos(a),.31*sin(a),.52),(.045,)*3,gold2,'Orbit')
    elif idx==5:
        ring((0,0,.79),.15,.053,gold,rot=(pi/2,0,0))
        cyl((0,0,.66),(0,0,.18),.045,gold2,verts=12)
        cube((.095,0,.22),(.19,.075,.07),gold,bevel=.012);cube((.15,0,.175),(.08,.075,.13),gold,bevel=.012)
        ico((0,-.01,.79),(.07,.045,.07),cyan)
    elif idx==6:
        ring((0,0,.5),.18,.064,bronze,rot=(pi/2,0,0))
        cyl((0,-.06,.5),(0,.06,.5),.225,dark,verts=24);ring((0,-.068,.5),.17,.03,gold,rot=(pi/2,0,0))
        for j in range(10):
            a=j*2*pi/10;cube((.24*cos(a),0,.5+.24*sin(a)),(.13,.14,.11),bronze,bevel=.012,rot=(0,-a,0))
        sphere((0,-.08,.5),(.082,.036,.082),cyan)
    elif idx==7:
        for x,y,z,r,h in [(0,0,.48,.18,.83),(-.20,.04,.32,.12,.50),(.17,.06,.39,.125,.64),(.03,-.12,.29,.10,.41)]:
            crystal((x,y,z),r,h,purple if x>=0 else violet)
        ico((0,0,.12),(.35,.25,.09),black,sub=2)
    elif idx==8:
        cube((0,0,.28),(.65,.46,.32),bark,bevel=.055)
        for s in [-1,1]:
            cube((s*.22,0,.28),(.065,.48,.36),gold,bevel=.012)
        bone('Lid',(0,.20,.45),'Body')
        cube((0,0,.47),(.67,.48,.16),teal,'Lid',.045)
        for s in [-1,1]:cube((s*.22,0,.47),(.065,.49,.18),gold,'Lid',.012)
        cube((0,-.255,.40),(.15,.055,.15),gold,bevel=.015)
        ring((0,-.289,.407),.043,.012,dark,rot=(pi/2,0,0))
        sphere((0,0,.38),(.15,.13,.07),gold2)
        for s in [-1,1]:
            for z in [.18,.37]:sphere((s*.29,-.23,z),(.025,)*3,bronze,seg=10,rings=6)
    elif idx==9:
        cube((0,0,.50),(.55,.055,.64),ivory,bevel=.023,rot=(0,.08,0))
        for s in [-1,1]:
            cyl((-.31,0,.5+s*.31),(.31,0,.5+s*.31),.047,leather,verts=14)
            sphere((-.33,0,.5+s*.31),(.06,)*3,gold,seg=12,rings=8)
            sphere((.33,0,.5+s*.31),(.06,)*3,gold,seg=12,rings=8)
        for x1,z1,x2,z2 in [(-.20,.28,-.06,.48),(-.06,.48,.13,.58),(.13,.58,.20,.74),(-.06,.48,-.16,.68)]:
            cyl((x1,-.036,z1),(x2,-.036,z2),.012,teal,verts=8)
        for x,z in [(-.20,.28),(-.06,.48),(.13,.58),(.20,.74),(-.16,.68)]:sphere((x,-.043,z),(.027,.013,.027),red)
    elif idx==10:
        crystal((0,0,.55),.18,.58,amber)
        bone('Orbit',(0,0,.55),'Body');ring((0,0,.55),.29,.032,gold,'Orbit',rot=(pi/2,0,0))
        bone('Orbit2',(0,0,.55),'Body');ring((0,0,.55),.34,.021,teal,'Orbit2',rot=(0,pi/2,0))
        for j in range(4):
            a=j*pi/2;ico((.28*cos(a),0,.55+.28*sin(a)),(.065,)*3,cyan,'Orbit')
def rig(name):
    bpy.ops.object.select_all(action='DESELECT')
    # join rigid-weighted geometry with common origin at world origin
    for o in PARTS:o.select_set(True)
    bpy.context.view_layer.objects.active=PARTS[0];bpy.ops.object.join();mesh=bpy.context.object;mesh.name=name+'_Mesh'
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    data=bpy.data.armatures.new(name+'_Skeleton');rig=bpy.data.objects.new(name+'_Rig',data);bpy.context.collection.objects.link(rig)
    bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig
    bpy.ops.object.mode_set(mode='EDIT')
    for n,(p,parent) in BONES.items():
        b=data.edit_bones.new(n);b.head=p;b.tail=p+Vector((0,0,.18))
        if parent:b.parent=data.edit_bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    mesh.parent=rig;mod=mesh.modifiers.new('Rig','ARMATURE');mod.object=rig
    for pb in rig.pose.bones:pb.rotation_mode='XYZ'
    return rig,mesh

# All actions on one armature, built as Blender actions and exported as named glTF clips.
def animate(rig,name,kind,idx):
    scene=bpy.context.scene;scene.render.fps=24
    if kind=='enemy':
        clips=[('Idle',48),('Patrol',32),('Run',20),('Alert',24),('Attack',36),('Hit',20),('Defeat',40),('Recover',32)]
    else:
        clips=[('Idle',48),('Spawn',24),('Collect',24)]+([('Open',36)] if idx==8 else [])
    ad=rig.animation_data_create()
    flying=idx in [5,7,9,10] and kind=='enemy'
    for label,duration in clips:
        ac=bpy.data.actions.new(name+'_'+label);ac.use_fake_user=True;ad.action=ac
        for frac in [0,.125,.25,.375,.5,.625,.75,.875,1]:
            frame=1+round(frac*duration);t=frac*2*pi
            for pb in rig.pose.bones:
                n=pb.name;rx=ry=rz=0.;lx=ly=lz=0.;sx=sy=sz=1.
                if kind=='pickup':
                    if n=='Root':
                        if label=='Idle':ly=.07*sin(t);ry=t
                        if label=='Spawn':ly=-.2*(1-frac)+.06*sin(pi*frac);sx=sy=sz=max(.04,min(1,frac*1.7))
                        if label=='Collect':ly=.68*frac;ry=t; sx=sy=sz=max(.015,1-frac**1.7)
                    if n.startswith('Orbit'):ry=t*(2 if n=='Orbit2' else 1);rx=.19*sin(t)
                    if n=='Bow':rz=.13*sin(t)
                    if n=='Lid' and label=='Open':rx=math.radians(-110)*min(1,frac*1.55)
                else:
                    wave=sin(t)
                    if n=='Body':
                        if label=='Idle':ly=(.065 if flying else .018)*wave;rz=.035*sin(t)
                        if label in ['Patrol','Run']:ly=(.055 if flying else .042)*abs(sin(t*(2 if label=='Run' else 1)));rx=.055*sin(t)
                        if label=='Alert':ly=.10*sin(pi*frac);rx=-.17*sin(pi*frac)
                        if label=='Attack':rx=.34*sin(pi*frac)*(-1 if frac<.375 else 1);ly=.09*sin(pi*frac);lz=.11*sin(pi*frac)
                        if label=='Hit':rx=-.42*sin(pi*frac);rz=.22*sin(pi*frac)
                        if label=='Defeat':rz=1.35*frac;ly=-.28*frac
                        if label=='Recover':rz=1.35*(1-frac);ly=-.28*(1-frac)
                    if n.startswith('Leg_'):
                        side=-1 if '_-1' in n else 1
                        phase=(pi if side==-1 else 0)+(pi if '_B' in n or '_1_' in n else 0)
                        if label in ['Patrol','Run']:rx=(.45 if label=='Patrol' else .83)*sin(t+phase)*( -.65 if n.endswith('_tip') else 1)
                        if label=='Idle':rx=.035*sin(t+phase)
                        if label=='Attack':rx=.28*sin(pi*frac)*side
                        if label in ['Defeat','Recover']:rx=.45*(frac if label=='Defeat' else 1-frac)
                    if n=='Head':
                        if label=='Idle':ry=.12*sin(t)
                        if label=='Alert':rx=-.24*sin(pi*frac)
                        if label=='Attack':rx=.33*sin(pi*frac)
                        if label=='Hit':ry=.25*sin(pi*frac)
                    if n=='Jaw':rx=(-.55*sin(pi*frac) if label=='Attack' else -.045*(1+sin(t)) if label=='Idle' else 0)
                    if n.startswith('Tail'):ry=(.40 if label in ['Patrol','Run','Attack'] else .17)*sin(t-(.5 if n=='TailTip' else 0))
                    if n.startswith('Wing'):
                        side=1 if n.endswith('_1') else -1
                        rz=side*(.6 if label=='Run' else .35 if label=='Patrol' else .18)*sin(t*(2 if label=='Run' else 1))
                        if label=='Attack':rz=side*.9*sin(pi*frac)
                    if n.startswith('Claw') or n.startswith('Arm'):
                        side=-1 if '_-1' in n else 1
                        if label=='Attack':rx=-1.05*sin(pi*frac);ry=side*.4*sin(pi*frac)
                        elif label in ['Patrol','Run']:rx=.3*sin(t+side*pi/2)
                        elif label=='Idle':rx=.06*sin(t+side*pi/2)
                    if n.startswith('Ring') or n.startswith('Rotor'):ry=t*(2 if label=='Run' or n.startswith('Rotor') else 1);rx=.3*sin(t) if n=='Ring2' else 0
                    if n.startswith('Antenna'):rz=.1*sin(t)
                pb.rotation_euler=(rx,ry,rz);pb.location=(lx,ly,lz);pb.scale=(sx,sy,sz)
                for prop in ['rotation_euler','location','scale']:pb.keyframe_insert(data_path=prop,frame=frame,group=n)
        # action frame ranges and active rig association maintained by NLA tracks
        ad.action=None
        track=ad.nla_tracks.new();track.name=label
        strip=track.strips.new(label,1,ac);strip.name=label
        track.mute=True
    for p in rig.pose.bones:p.location=(0,0,0);p.rotation_euler=(0,0,0);p.scale=(1,1,1)
    scene.frame_set(1)
    for track in ad.nla_tracks:track.mute=False
    return [x[0] for x in clips]

objects=[('Piece-des-Voies','Pièce des Voies','Monnaie courante'),('Cadeau-du-Sillage','Cadeau du Sillage','Récompense surprise'),('Coeur-Orvin','Cœur Orvin','Restauration de vie'),('Prisme-Nim','Prisme de Nim','Recharge énergie'),('Cle-de-Gare','Clé de gare','Ouverture de passage'),('Engrenage-Ancien','Engrenage ancien','Amélioration wagon'),('Cristal-Echo','Cristal d’Écho','Ressource rare'),('Coffre-des-Voies','Coffre des Voies','Butin / récompense'),('Carte-Fragmente','Carte fragmentée','Découverte de route'),('Relique-Horizon','Relique de l’Horizon','Objet de quête rare')]
enemies=[('Ronceur-Verrebois','Ronceur de Verrebois','Le Premier Sillage','Hexapode mécanique des rails'),('Griffe-Mousse','Griffe-Mousse','La Forêt des Géants','Créature territoriale'),('Scarabee-Quartz','Scarabée de Quartz','Les Mines aux Échos','Crabe minéral à pinces'),('Cendrik-Braise','Cendrik de Braise','La Mer de Cendres','Lézard volcanique'),('Poisson-Opale','Poisson d’Opale','Les Îles de Verre','Prédateur aquatique'),('Givreloup','Givreloup','Les Montagnes du Souffle','Prédateur de montagne'),('Aérionne-Sentinelle','Aérionne sentinelle','La Cité Suspendue','Drone volant à rotors'),('Veilleur-Forge','Veilleur de Forge','La Fabrique du Silence','Automate bipède'),('Ombre-Nacree','Ombre nacrée','La Route Perdue','Créature ailée spectrale'),('Eclat-Renaissance','Éclat de Renaissance','Au-delà de l’horizon','Drone orbital à anneaux')]
manifest=[]
for kind,data,folder in [('pickup',objects,'Objets'),('enemy',enemies,'Ennemis')]:
    for idx,entry in enumerate(data,1):
        clear();init()
        if kind=='pickup':collectible(idx)
        else:enemy(idx)
        slug=entry[0].replace('é','e').replace('É','E')
        name='WAGORA-'+('Objet' if kind=='pickup' else 'Ennemi')+f'-{idx:02d}-'+slug
        model,mesh=rig(name);clips=animate(model,name,kind,idx)
        out=ROOT/'glb'/folder/(name+'-animated.glb')
        bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_optimize_animation_size=True,export_yup=True,export_skins=True,export_all_influences=False,export_materials='EXPORT',export_cameras=False,export_lights=False)
        mesh.data.calc_loop_triangles()
        manifest.append({'file':str(out.relative_to(ROOT)),'nom':entry[1],'type':kind,'chapitre':idx if kind=='enemy' else None,'monde':entry[2] if kind=='enemy' else None,'usage':entry[3] if kind=='enemy' else entry[2],'os':len(model.data.bones),'triangles':len(mesh.data.loop_triangles),'animations':clips,'bytes':out.stat().st_size})
        print('MODEL',name,out.stat().st_size,'faces',len(mesh.data.loop_triangles),'bones',len(model.data.bones),flush=True)
(ROOT/'Registre-WAGORA-Lot01.json').write_text(json.dumps({'version':'1.0','date':'2026-12-29','note':'Maillages originaux articulés, clips sur squelette; IA, collision et attribution des récompenses à intégrer dans Godot.','resources':manifest},ensure_ascii=False,indent=2))
