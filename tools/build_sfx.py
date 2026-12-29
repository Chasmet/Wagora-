"""Original non-musical mechanical/ambient sound effects."""
import math,random,wave,struct,pathlib
out=pathlib.Path(__file__).resolve().parents[1]/'game/audio';out.mkdir(exist_ok=True)
sr=22050
def make(name,duration,fn):
 r=random.Random(3017);last=0.0;data=[]
 for i in range(round(duration*sr)):
  t=i/sr; white=r.uniform(-1,1);last=last*.97+white*.03
  y=max(-.95,min(.95,fn(t,white,last,duration)));data.append(round(y*32767))
 with wave.open(str(out/(name+'.wav')),'wb') as f:f.setparams((1,2,sr,len(data),'NONE','not compressed'));f.writeframes(struct.pack('<'+'h'*len(data),*data))
def edge(t,d):return min(1,t*8,(d-t)*8)
make('wind',5.0,lambda t,w,n,d:edge(t,d)*(.20*n+.015*w)*(.7+.3*math.sin(2*math.pi*t*.4)))
make('wheels',1.0,lambda t,w,n,d:edge(t,d)*(.10*w+.12*n+math.exp(-((t%.25)*45))*math.sin(2*math.pi*123*t)*.20))
make('collect',.32,lambda t,w,n,d:math.exp(-t*14)*(.31*math.sin(2*math.pi*(690*t+210*t*t))+.1*math.sin(2*math.pi*1420*t)))
make('impact',.45,lambda t,w,n,d:math.exp(-t*10)*(.34*w+.36*math.sin(2*math.pi*55*t)*math.exp(-t*9)))
make('pulse',.65,lambda t,w,n,d:math.sin(math.pi*t/d)*(.21*math.sin(2*math.pi*(175*t+180*t*t))+.12*math.sin(2*math.pi*(288*t+140*t*t))+.023*w))
