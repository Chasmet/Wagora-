import bpy, math, os, sys
from mathutils import Vector, Quaternion
from math import sin, cos, pi
sys.path.insert(0, os.path.dirname(__file__))
import build_characters as C
C.S=.166;C.reset();S=C.S; V=Vector
OUT=os.environ.get('WAGORA_OUTPUT_DIR',os.path.join(os.getcwd(),'exports'));os.makedirs(OUT,exist_ok=True)
# Coordinates are authored in game-scale units; volume dimensions ~0.88 x 0.63 x 0.55 m.
bones=[('Root',(0,0,0),(0,0,.4),None),('Chassis',(0,0,1.18),(0,0,1.75),'Root'),('Axle_Front',(0,-1.62,.76),(0,-1.62,1.05),'Root'),('Axle_Rear',(0,1.45,.76),(0,1.45,1.05),'Root')]
for side,x in [('L',-1.54),('R',1.54)]:
    for ax,y in [('Front',-1.62),('Rear',1.45)]:
        bones.append((f'Wheel_{ax}_{side}',(x,y,.78),(x+.35,y,.78),f'Axle_{ax}'))
        bones.append((f'Spring_{ax}_{side}',(x*.79,y,.93),(x*.79,y,1.43),f'Axle_{ax}'))
    bones.append((f'Control_{side}',(x*.42,-.75,1.64),(x*.42,-.75,2.38),'Chassis'))
bones += [('BrakeLever',(.98,.11,1.57),(.98,.11,2.12),'Chassis'),('Lamp',(0,-2.36,1.95),(0,-2.62,1.95),'Chassis'),('Cargo',(0,1.65,1.75),(0,1.65,2.0),'Chassis'),('Socket_Kovi',(0,.52,1.64),(0,.52,1.85),'Chassis'),('Socket_Nim',(.64,1.67,2.02),(.64,1.67,2.24),'Chassis'),('Socket_Camera',(0,3.8,3.2),(0,3.8,3.45),'Chassis'),('Socket_Front_Attach',(0,-2.55,1.18),(0,-2.75,1.18),'Chassis'),('Socket_Rear_Attach',(0,2.45,1.18),(0,2.65,1.18),'Chassis'),('Socket_Headlight',(0,-2.65,1.95),(0,-2.95,1.95),'Lamp')]
r=C.rig_make('Sillage',bones)
M=C.mat;box=C.box;orb=C.orb;ring=C.ring;strand=C.strand;bind=C.bindmesh
# A coherent industrial-fantasy palette: petrol enamel, aged gold brass, steel, leather.
enamel=M('Sillage enamel — deep petrol',(.035,.18,.19),.38,.22);enamel2=M('Enamel highlight',(.055,.25,.25),.42,.20);inner=M('Enamel dark interior',(.024,.087,.10),.54,.18);brass=M('Aged golden brass',(.54,.30,.095),.29,.78);bronze=M('Oxidized bronze',(.23,.095,.044),.43,.67);steel=M('Forged wheel steel',(.16,.18,.20),.31,.86);rim=M('Polished rim steel',(.31,.36,.38),.25,.88);dark=M('Oiled black iron',(.035,.046,.057),.45,.71);spring=M('Burnished spring steel',(.29,.26,.21),.34,.73);rug=M('Leather seat cognac',(.22,.067,.028),.59);rug2=M('Leather seat seam',(.43,.17,.061),.62);thread=M('Thread ochre',(.72,.49,.28),.75);canvas=M('Canvas cargo',(.38,.27,.11),.82);rope=M('Natural rope',(.58,.42,.22),.88);mark=M('Cream painted insignia',(.72,.55,.25),.61,.05);glass=M('Warm radiant lamp lens',(.98,.65,.13),.24,.08,emit=(1,.50,.08),strength=3.0);lampwhite=M('Headlamp luminous core',(.98,.87,.51),.21,emit=(1,.72,.26),strength=2.2);rubber=M('Grip rubber',(.026,.019,.016),.63);dial=M('Gauge ivory',(.81,.71,.46),.45);dialdark=M('Gauge black',(.04,.023,.014),.6);cyan=M('Signal resonator',(.015,.39,.42),.34,.12,emit=(.02,.68,.8),strength=.78)
# subtle mobile-safe PBR normal maps from the shared procedural texturing system
for m,kind in [(enamel,'scales'),(enamel2,'scales'),(brass,'leather'),(bronze,'leather'),(rug,'leather'),(rug2,'leather'),(canvas,'fabric'),(rope,'fabric')]:C.texture_detail(m,kind)
def cylinder(name,p,axis,radius,length,mat,bone,verts=40):
    q=Vector((0,0,1)).rotation_difference(V(axis).normalized());bpy.ops.mesh.primitive_cylinder_add(vertices=verts,radius=radius*S,depth=length*S,location=C.scl(p));o=bpy.context.object;o.name=name;o.rotation_mode='QUATERNION';o.rotation_quaternion=q;C.setmat(o,mat);C.smooth(o);C.apply_transform(o);return C.weight(o,bone)
def lathe(name,p,axis,profile,mats,bone,ma=None,N=64):
    p=V(p);u,v,n=C.basis(axis);vs=[];fs=[];ids=[]
    for x,rad in profile:
        for j in range(N):a=2*pi*j/N;vs.append(p+n*x+rad*(u*cos(a)+v*sin(a)))
    for i in range(len(profile)-1):
        for j in range(N):fs.append((i*N+j,i*N+(j+1)%N,(i+1)*N+(j+1)%N,(i+1)*N+j));ids.append(ma[i] if ma else 0)
    fs.extend([tuple(reversed(range(N))),tuple((len(profile)-1)*N+j for j in range(N))]);ids+= [0,0]
    return bind(name,vs,fs,mats,bone,ids)
def panel(name,points,origin,axis1,axis2,depth,mat,bone,bevel=.055):
    # Closed panel extruded in local normal, rounded edges.
    a,b=V(axis1),V(axis2);n=a.cross(b).normalized();p=V(origin);vs=[]
    for sign in (-1,1):vs += [p+a*u+b*v+n*depth*.5*sign for u,v in points]
    N=len(points);fs=[tuple(reversed(range(N))),tuple(N+i for i in range(N))]
    for i in range(N):fs.append((i,(i+1)%N,(i+1)%N+N,i+N))
    o=bind(name,vs,fs,[mat],bone,shade=False);be=o.modifiers.new('Rounded forged edges','BEVEL');be.width=bevel*S;be.segments=4;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=be.name);mod=o.modifiers.new('Weighted corner normals','WEIGHTED_NORMAL');mod.keep_sharp=True;bpy.ops.object.modifier_apply(modifier=mod.name);return o
def rounded_rect(w,h,rad,segments=5):
    pts=[]
    for cx,cy,start in [(w/2-rad,h/2-rad,0),(-w/2+rad,h/2-rad,pi*.5),(-w/2+rad,-h/2+rad,pi),(w/2-rad,-h/2+rad,pi*1.5)]:
        for i in range(segments+1):
            a=start+pi/2*i/segments;pts.append((cx+rad*cos(a),cy+rad*sin(a)))
    return pts
def plate_box(name,p,sz,mat,bone,bevel=.06):return box(name,p,sz,mat,bone,bevel)
def line(name,points,rad,mat,bone,sides=12):return strand(name,points,rad,mat,bone,rad,sides)
# Chassis: reinforced frame, platform and longitudinal sleepers.
plate_box('Underframe steel', (0,-.04,1.03),(2.65,4.55,.26),dark,'Chassis',.13)
plate_box('Deck brass rim',(0,-.015,1.22),(2.79,4.53,.125),bronze,'Chassis',.09)
plate_box('Open cockpit floor',(0,-.10,1.32),(2.51,4.20,.12),inner,'Chassis',.10)
for i in range(12):plate_box('Floor antislip rib '+str(i),(0,-1.65+i*.19,1.397),(2.14,.043,.033),dark,'Chassis',.015)
for s in (-1,1):
    plate_box('Outer chassis rail',(s*1.20,-.06,.99),(.20,4.43,.21),bronze,'Chassis',.045)
    for yy in (-1.99,-1.06,0,1.08,1.99):plate_box('Rivet support',(s*1.26,yy,1.035),(.20,.17,.12),steel,'Chassis',.025);orb('Frame rivet',(s*1.374,yy,1.033),(.029,.047,.045),brass,'Chassis',segments=14,rings=10)
# Wheel assembly: separate wheel and axle bones; flange is physically visible on inner side.
for A,y in [('Front',-1.62),('Rear',1.45)]:
    ax='Axle_'+A;cylinder('Axle '+A,(0,y,.78),(1,0,0),.115,3.27,steel,ax)
    for side,x,sign in [('L',-1.54,-1),('R',1.54,1)]:
        w=f'Wheel_{A}_{side}';sp=f'Spring_{A}_{side}';axis=(sign,0,0)
        # Profile travels from inside towards outer hub. Inner flange rides the rail.
        prof=[(-.25,.68),(-.21,.802),(-.115,.802),(-.095,.69),(.11,.69),(.145,.65),(.16,.56),(.11,.51),(.11,.27),(.16,.22),(.26,.205)]
        lathe('Flanged forged wheel '+w,(x,y,.78),axis,prof,[steel,rim,dark,bronze],w,[2,1,1,1,1,0,0,2,2,0],64)
        # recessed disk and spokes on outside
        cylinder('Recessed wheel plate '+w,(x+sign*.136,y,.78),axis,.49,.064,dark,w,64)
        for j in range(8):
            a=2*pi*j/8;d=V((0,cos(a),sin(a)));pp=V((x+sign*.176,y,.78))+d*.35
            o=plate_box('Sculpted wheel spoke '+w+str(j),tuple(pp),(.080,.31,.095),bronze,w,.035)
            # vertices are already in world space; rotate about spoke center in YZ plane
            pivot=C.scl(pp);q=Quaternion((1,0,0),a)
            for vv in o.data.vertices:vv.co=pivot+q@(vv.co-pivot)
        ring('Rim golden inset '+w,(x+sign*.156,y,.78),axis,.523,.027,bronze,w)
        cylinder('Bearing housing '+w,(x+sign*.207,y,.78),axis,.214,.16,brass,w,48);cylinder('Axle cap '+w,(x+sign*.302,y,.78),axis,.116,.064,bronze,w,32)
        for j in range(6):
            a=2*pi*j/6;orb('Hub bolt '+w+str(j),(x+sign*.30,y+.143*cos(a),.78+.143*sin(a)),(.021,.026,.026),dark,w,segments=12,rings=8)
        # suspension piston/strut/spring, independently articulable
        sx=x*.79;plate_box('Axle bracket '+w,(sx,y,.91),(.30,.34,.18),dark,ax,.04);cylinder('Damper shaft '+w,(sx,y,1.12),(0,0,1),.072,.53,rim,sp,28);cylinder('Damper housing '+w,(sx,y,1.04),(0,0,1),.124,.32,steel,sp,32)
        helix=[];rad=.17;turns=5.5
        for k in range(100):t=k/99;a=turns*2*pi*t;helix.append((sx+rad*cos(a),y+rad*sin(a),.98+.46*t))
        C.tube('Helical suspension '+w,helix,[.037]*len(helix),spring,sp,10)
        cylinder('Upper suspension seat '+w,(sx,y,1.45),(0,0,1),.22,.075,bronze,'Chassis')
# Sidewalls: bespoke curved open wagon tub, blue enamel, gold edge and accent stripes.
shape=[(-2.31,1.26),(-2.39,1.63),(-2.28,1.97),(-2.08,2.16),(-1.68,2.16),(-1.40,2.00),(-1.10,1.67),(-.75,1.58),(.70,1.58),(.93,1.67),(1.17,2.03),(1.52,2.10),(2.20,2.10),(2.28,1.88),(2.24,1.30),(1.96,1.21),(-2.02,1.21)]
for s in (-1,1):
    x=s*1.37
    panel('Contoured enamel side '+str(s),shape,(x,0,0),(0,1,0),(0,0,1),.13,enamel,'Chassis',.073)
    # highlight narrower inner panel makes edges feel layered rather than solid toy box
    line('Upper rolled brass edge '+str(s),[(x+s*.015,y,z+.01) for y,z in shape[:14]],.057,brass,'Chassis',12)
    line('Lower side belt '+str(s),[(x+s*.055,-2.15,1.285),(x+s*.063,-1.93,1.20),(x+s*.06,.33,1.20),(x+s*.062,2.04,1.22),(x+s*.055,2.23,1.35)],.043,bronze,'Chassis')
    # cream swoosh marks, asymmetrical double graphic original to WAGORA.
    for yy in [-1.72,1.58]:
        for j in range(2):
            pts=[(x+s*.078,yy-.30+j*.03,1.69-j*.11),(x+s*.079,yy-.13,1.78-j*.10),(x+s*.080,yy+.10,1.76-j*.10),(x+s*.078,yy+.29,1.62-j*.09)]
            C.ribbon('Enamel cream line',pts,[.035,.10,.07,.012],mark,'Chassis',(s,0,0),.006)
    for yy,z in [(-2.07,1.45),(-1.65,1.99),(-1.23,1.48),(-.42,1.42),(.63,1.42),(1.34,1.91),(1.77,1.97),(2.10,1.47)]:
        cylinder('Side brass rivet',(x+s*.079,yy,z),(s,0,0),.049,.030,brass,'Chassis',20)
    # entry step and safety rail
    plate_box('Footstep '+str(s),(s*1.53,.03,1.12),(.25,.68,.09),bronze,'Chassis',.038)
    for k in range(4):plate_box('Step groove '+str(s)+str(k),(s*1.53,-.23+k*.15,1.175),(.19,.035,.025),dark,'Chassis',.008)
# Rounded front apron, dashboard, interior footwell.
frontpts=rounded_rect(2.77,.94,.24);panel('Convex front blue nose',frontpts,(0,-2.33,1.75),(1,0,0),(0,0,1),.18,enamel2,'Chassis',.12)
line('Nose brass perimeter',[(x,-2.435,1.75+z) for x,z in frontpts]+[(frontpts[0][0],-2.435,1.75+frontpts[0][1])],.065,brass,'Chassis',12)
# dashboard and functional instrument panels
plate_box('Dashboard inner top',(0,-1.82,2.06),(2.38,.37,.18),inner,'Chassis',.08)
plate_box('Dashboard brass lip',(0,-1.69,2.16),(2.32,.08,.065),brass,'Chassis',.03)
for xx in (-.43,.43):
    cylinder('Dashboard dial housing',(xx,-1.61,2.06),(0,1,0),.145,.09,bronze,'Chassis');cylinder('Dashboard dial face',(xx,-1.552,2.06),(0,1,0),.116,.02,dial,'Chassis');line('Gauge pointer',[(xx,-1.539,2.06),(xx+.058,-1.539,2.135)],.010,dialdark,'Chassis',7)
for x in [-.15,0,.15]:orb('Dashboard status lamp',(x,-1.555,2.04),(.042,.024,.044),cyan,'Chassis',segments=20,rings=12)
# Headlamp with physically modeled glass, cage, reflectors and luminous center.
lathe('Lamp cast brass housing',(0,-2.45,1.82),(0,-1,0),[(-.21,.25),(-.17,.43),(-.08,.54),(.06,.57),(.14,.55),(.19,.49),(.18,.44)],[bronze,brass,dark], 'Lamp',[0,0,1,1,1,2],64)
cylinder('Lamp rim gasket',(0,-2.635,1.82),(0,-1,0),.455,.058,dark,'Lamp',64)
C.eyeorb('Convex amber glass',(0,-2.67,1.82),(.428,.428,.12),glass,'Lamp',(0,-1,0))
C.eyeorb('Warm center reflector',(0,-2.72,1.82),(.29,.29,.07),lampwhite,'Lamp',(0,-1,0))
ring('Lamp brass bezel',(0,-2.699,1.82),(0,-1,0),.446,.042,brass,'Lamp')
line('Lamp guard vertical',[(0,-2.72,1.42),(0,-2.803,1.82),(0,-2.72,2.23)],.029,bronze,'Lamp');line('Lamp guard horizontal',[(-.41,-2.72,1.82),(0,-2.803,1.82),(.41,-2.72,1.82)],.029,bronze,'Lamp')
for a in [pi/4,3*pi/4,5*pi/4,7*pi/4]:orb('Lamp fastener',(.52*cos(a),-2.612,1.82+.52*sin(a)),(.041,.032,.041),brass,'Lamp',segments=16,rings=10)
# Under-headlight grilles, guards and buffers.
panel('Vent plate',rounded_rect(1.72,.34,.11),(0,-2.455,1.23),(1,0,0),(0,0,1),.11,bronze,'Chassis',.045)
for k in range(7):
    x=(k-3)*.204;panel('Vent aperture '+str(k),rounded_rect(.093,.235,.039),(x,-2.525,1.23),(1,0,0),(0,0,1),.018,dark,'Chassis',.015)
line('Protective front brass handrail',[(-1.14,-2.31,1.29),(-1.21,-2.535,1.57),(-1.14,-2.63,2.02),(-.96,-2.65,2.23),(-.73,-2.58,2.26),(.73,-2.58,2.26),(.96,-2.65,2.23),(1.14,-2.63,2.02),(1.21,-2.535,1.57),(1.14,-2.31,1.29)],.063,brass,'Chassis',14)
for x in [-.95,.95]:plate_box('Bumper mounting block',(x,-2.43,1.18),(.22,.20,.21),bronze,'Chassis',.05)
# Front and rear coupler, functional attachment points.
for y,s in [(-2.52,-1),(2.35,1)]:
    plate_box('Coupler mounting block',(0,y,1.02),(.40,.27,.24),dark,'Chassis',.07)
    line('Tow coupling loop',[(-.14,y+s*.09,1.08),(-.17,y+s*.23,.99),(0,y+s*.30,.92),(.17,y+s*.23,.99),(.14,y+s*.09,1.08)],.072,brass,'Chassis',14)
# Seat and back, cushioning sized for Kovi. Seat height approx 0.27 m and rider socket 0.272 m.
plate_box('Seat support',(0,.63,1.44),(1.88,1.22,.16),dark,'Chassis',.10)
plate_box('Leather seat cushion',(0,.55,1.608),(1.88,1.24,.255),rug,'Chassis',.16)
plate_box('Leather cushioned back',(0,1.16,2.14),(1.86,.31,1.08),rug,'Chassis',.20)
# raised rib padding and upholstery seams
for x in [-.64,0,.64]:plate_box('Backrest stitched rib',(x,.975,2.14),(.48,.12,.87),rug2,'Chassis',.10)
line('Back seat piping',[(-.79,.925,1.72),(-.84,.93,2.17),(-.79,.94,2.52),(-.61,.91,2.63),(.61,.91,2.63),(.79,.94,2.52),(.84,.93,2.17),(.79,.925,1.72)],.025,rug2,'Chassis')
line('Cushion piping',[(-.89,-.06,1.65),(-.70,-.09,1.70),(.70,-.09,1.70),(.89,-.04,1.65)],.026,rug2,'Chassis')
for j in range(15):orb('Seat stitches '+str(j),(-.75+j*.107,-.098,1.686),(.015,.009,.009),thread,'Chassis',segments=12,rings=8)
# Independent physical control levers, R and L; joints pivot at base and separate moves.
for side,sign in [('L',-1),('R',1)]:
    x=sign*1.54*.42;control='Control_'+side
    cylinder('Lever base '+side,(x,-.75,1.56),(0,0,1),.17,.13,bronze,'Chassis');ring('Lever base ring '+side,(x,-.75,1.637),(0,0,1),.133,.028,brass,'Chassis')
    line('Curved brass throttle '+side,[(x,-.75,1.64),(x,-.80,1.83),(x,-.73,2.11),(x,-.61,2.37)],.064,brass,control,14)
    cylinder('Grip sleeve '+side,(x,-.61,2.36),(1,0,0),.106,.36,rubber,control,40)
    for k in [-1,1]:orb('Handle end cap '+side,(x+k*.184,-.61,2.36),(.055,.105,.105),bronze,control,segments=24,rings=16)
    for j in range(5):ring('Grip ridges '+side,(x-.13+j*.065,-.61,2.36),(1,0,0),.111,.012,dark,control)
# Smaller right brake handle 
plate_box('Brake lever base',(.98,.10,1.56),(.25,.26,.12),bronze,'Chassis',.03);line('Mechanical brake lever',[(.98,.11,1.57),(.98,.11,1.85),(1.01,-.02,2.12)],.046,steel,'BrakeLever');orb('Brake grip',(1.01,-.02,2.13),(.092,.092,.105),rug,'BrakeLever',segments=28,rings=20)
# Rear cargo rack; room for Nim to settle, not an installed robot.
panel('Rear enamel tailboard',rounded_rect(2.70,.69,.14),(0,2.20,1.69),(1,0,0),(0,0,1),.13,enamel,'Chassis',.07)
line('Rear upper brass rail',[(-1.30,2.05,1.99),(-1.19,2.28,2.11),(1.19,2.28,2.11),(1.30,2.05,1.99)],.062,brass,'Chassis')
for yy in [1.73,1.95,2.13]:plate_box('Rear rack slat',(0,yy,1.48),(2.55,.12,.10),bronze,'Chassis',.033)
for x in [-1.29,1.29]:line('Cargo rack side guard',[(x,1.28,1.62),(x,1.39,2.15),(x,1.57,2.23),(x,2.05,2.23),(x,2.18,2.02)],.052,brass,'Chassis')
# compact luggage and rolled canvas, placed left to leave an empty independent Nim perching space
plate_box('Leather tool case',(-.69,1.78,1.76),(.85,.55,.45),rug,'Cargo',.09)
for x in [-.96,-.41]:line('Tool case leather strap',[(x,1.48,1.62),(x,1.51,1.97),(x,1.77,2.02),(x,2.05,1.98),(x,2.07,1.66)],.035,rug2,'Cargo')
plate_box('Tool case brass latch',(-.69,1.48,1.78),(.16,.045,.11),brass,'Cargo',.025)
cylinder('Rolled travel blanket',(-.63,1.69,2.10),(1,0,0),.23,.84,canvas,'Cargo',48)
for x in [-1.00,-.29]:ring('Blanket binding strap',(x,1.69,2.10),(1,0,0),.236,.031,rug2,'Cargo')
ring('Blanket spiral outer',(-1.059,1.69,2.10),(-1,0,0),.185,.020,rope,'Cargo');ring('Blanket spiral inner',(-1.061,1.69,2.10),(-1,0,0),.105,.016,rope,'Cargo')
plate_box('Nim soft perch area',(.64,1.69,1.58),(.76,.67,.085),rug2,'Chassis',.055)
# Two light bands and tiny utility hooks on the rear corners.
for s in (-1,1):
    panel('Rear signal housing',rounded_rect(.23,.17,.07),(s*.95,2.295,1.66),(1,0,0),(0,0,1),.065,bronze,'Chassis',.025);C.eyeorb('Rear signal lens',(s*.95,2.344,1.66),(.080,.053,.025),cyan,'Chassis',(0,1,0))
    ring('Utility tie-down',(s*1.15,1.72,1.72),(s,0,0),.10,.025,brass,'Chassis')
mesh=C.join_skin('Sillage_Model')
# ---------- Animation clips, every wheel and lever independent ----------
T=C.T
wheelNames=[n for n,_,_,_ in bones if n.startswith('Wheel_')];springNames=[n for n,_,_,_ in bones if n.startswith('Spring_')]
def pose(rot=0,bob=0,pitch=0,roll=0,front=0,rear=0,left=0,right=0,brake=0):
    d={'Chassis':T((pitch,roll,0),loc=(0,0,bob)),'Axle_Front':T(loc=(0,0,front)),'Axle_Rear':T(loc=(0,0,rear)),'Control_L':T((left,0,0)),'Control_R':T((right,0,0)),'BrakeLever':T((brake,0,0)),'Cargo':T((pitch*.20,roll*.25,0))}
    for n in wheelNames:d[n]=T((rot,0,0))
    for n in springNames:d[n]=T(scale=(1,1-max(-.25,min(.28,front-bob if 'Front'in n else rear-bob)),1))
    return d
clips=[]
def add(name,keys):clips.append(C.clip(r,'Sillage_'+name,keys))
add('Idle',[(0,pose()),(24,pose(bob=.012,left=1,right=-1)),(48,pose())])
for n,period,cycles in [('Roll_Slow',60,1),('Roll_Cruise',36,2),('Roll_Fast',24,3)]:
    # authored full rotations, all four wheels share forward axle direction.
    keys=[];count=4*cycles
    for i in range(count+1):
        t=i/count;keys.append((round(period*t),pose(rot=-90*i,bob=.016*sin(2*pi*t*cycles),pitch=.35*sin(2*pi*t),roll=.28*sin(2*pi*t))))
    add(n,keys)
add('Accelerate',[(0,pose()),(10,pose(rot=-35,pitch=-4,left=-13,right=-13)),(21,pose(rot=-130,pitch=-2,left=-22,right=-22)),(32,pose(rot=-250,pitch=0,left=-16,right=-16)),(44,pose(rot=-395))])
add('Brake',[(0,pose()),(11,pose(rot=-100,pitch=4.5,bob=-.05,left=12,right=12,brake=-28)),(22,pose(rot=-140,pitch=2,bob=-.025,brake=-18)),(36,pose(rot=-140))])
add('Suspension_Bump',[(0,pose()),(7,pose(rot=-20,bob=-.095,pitch=3,front=.095)),(15,pose(rot=-50,bob=.10,pitch=-3,rear=.11)),(24,pose(rot=-85,bob=-.035,pitch=1)),(36,pose(rot=-125))])
add('Lean_Left',[(0,pose()),(12,pose(roll=-7,left=-23,right=8,bob=-.018)),(27,pose(roll=-5,left=-18,right=6)),(43,pose())])
add('Lean_Right',[(0,pose()),(12,pose(roll=7,left=8,right=-23,bob=-.018)),(27,pose(roll=5,left=6,right=-18)),(43,pose())])
add('Jump',[(0,pose()),(8,pose(bob=-.095,pitch=-8)),(19,pose(rot=-80,bob=.42,pitch=-12,front=.20,rear=.20)|{'Root':T(loc=(0,0,.20))}),(30,pose(rot=-155,bob=.25,pitch=5,front=.16,rear=.16)|{'Root':T(loc=(0,0,.13))}),(40,pose(rot=-180))])
add('Land',[(0,pose()),(6,pose(bob=-.10,pitch=6,front=.04,rear=.05)),(15,pose(bob=.04,pitch=-2)),(26,pose())])
add('Control_Left',[(0,pose()),(12,pose(left=-27)),(25,pose())]);add('Control_Right',[(0,pose()),(12,pose(right=-27)),(25,pose())]);add('Handbrake',[(0,pose()),(12,pose(brake=-36)),(30,pose(brake=-36)),(45,pose())]);add('Lamp_Adjust',[(0,pose()),(14,pose()|{'Lamp':T((0,8,-8))}),(28,pose()|{'Lamp':T((0,-8,8))}),(40,pose())])
# Save scene with rig and animation data, GLB and studio render.
scene=bpy.context.scene;scene.render.fps=30;scene.frame_start=0;scene.frame_end=100
for tr in r.animation_data.nla_tracks:tr.mute=False
r.animation_data.action=None;bpy.ops.object.select_all(action='DESELECT');r.select_set(True);mesh.select_set(True);bpy.context.view_layer.objects.active=r
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'WAGORA-Sillage-animated.glb'),export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_frame_step=1,export_skins=True,export_morph=False,export_all_vertex_colors=True,export_optimize_animation_size=True,export_optimize_animation_keep_anim_armature=False,export_yup=True)
for tr in r.animation_data.nla_tracks:tr.mute=True
scene.frame_set(0)
for pb in r.pose.bones:pb.location=(0,0,0);pb.rotation_quaternion=(1,0,0,0);pb.scale=(1,1,1)
bpy.context.view_layer.update();bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'WAGORA-Sillage-source.blend'))
print('SILLAGE_EXPORT',len(mesh.data.vertices),'vertices',len(mesh.data.polygons),'polygons',len(r.data.bones),'bones',len(clips),'clips',clips,flush=True)
scene.render.engine='CYCLES';scene.cycles.samples=48;scene.cycles.use_denoising=False;scene.render.resolution_x=960;scene.render.resolution_y=850;scene.render.resolution_percentage=100;scene.world.color=(.075,.075,.075);scene.view_settings.view_transform='AgX';scene.view_settings.look='AgX - Medium High Contrast';scene.view_settings.exposure=-.60
# Add studio background and rails purely for preview; not part of exported asset.
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.006));floor=bpy.context.object;floor.data.materials.append(M('Studio floor',(.038,.054,.062),.82))
# rail preview without using character model, actual mesh remains self-contained.
for x in [-1.31,1.31]:
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x*S,0,-.004));o=bpy.context.object;o.scale=(.105*S,6.6*S,.045*S);o.data.materials.append(rim)
for i in range(7):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(0,(-3+i)*.93*S,-.012));o=bpy.context.object;o.scale=(3.45*S,.25*S,.10*S);o.data.materials.append(dark)
target=V((0,0,.235));bpy.ops.object.camera_add(location=(1.75,-2.45,1.34));cam=bpy.context.object;cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=1.30;scene.camera=cam
for loc,power,color,size in [((-1.15,-1.6,2.0),220,(1,.85,.67),1.3),((1.5,-.4,1.1),100,(.55,.78,1),1.0),((.3,1.25,1.9),200,(.65,.85,1),1.25)]:
    bpy.ops.object.light_add(type='AREA',location=loc);l=bpy.context.object;l.data.energy=power;l.data.size=size;l.data.color=color;l.rotation_euler=(target-l.location).to_track_quat('-Z','Y').to_euler()
scene.render.filepath=os.path.join(OUT,'WAGORA-Sillage-preview.png');bpy.ops.render.render(write_still=True)
