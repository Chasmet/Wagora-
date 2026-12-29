from pathlib import Path
import numpy as np, wave
from scipy.signal import butter,sosfilt
fs=22050; secs=12; n=fs*secs; t=np.arange(n)/fs
out=Path(__file__).resolve().parents[1]/'game/audio';out.mkdir(exist_ok=True)
def bp(x,l,h): return sosfilt(butter(2,[l,h],fs=fs,btype='bandpass',output='sos'),x)
def soft(x): return x/(np.max(np.abs(x))+1e-8)
for ch in range(10):
 r=np.random.default_rng(1082+ch*39)
 wind=soft(bp(r.normal(size=n),55+ch*4,450+ch*45))*(.51+.16*np.sin(2*np.pi*t/6))
 high=soft(bp(r.normal(size=n),800,3600))*.045
 a=.34*wind+high
 # Distinct environmental activity; periodic cross-boundary fades avoid clicks.
 if ch in [0,1,4,5]:
  for j in range(10 if ch<2 else 5):
   st=r.uniform(.3,11.3);dur=r.uniform(.12,.42);mask=(t>=st)&(t<st+dur)
   z=t[mask]-st; f0=r.uniform(1250,2200); f1=r.uniform(-600,500)
   a[mask]+=.07*np.sin(2*np.pi*(f0*z+f1*z*z))*np.sin(np.pi*z/dur)**2
 if ch in [2,4,5,6]:
  water=soft(bp(r.normal(size=n),200,1400))*(.13+.055*np.sin(2*np.pi*t/4))
  a+=water
 if ch in [3,7,9]:
  for j in range(22 if ch==3 else 12):
   st=r.uniform(.2,11.5);dur=r.uniform(.05,.25);mask=(t>=st)&(t<st+dur); z=t[mask]-st
   a[mask]+=.095*soft(bp(r.normal(size=len(z)),350,3500))*np.exp(-z/dur*5)*np.minimum(1,z/.005)
 if ch in [2,7,8,9]:
  low=soft(bp(r.normal(size=n),45,160));a+=.12*low*(.45+.2*np.sin(t*np.pi/3))
 fade=int(fs*.14);a[:fade]*=np.linspace(0,1,fade);a[-fade:]*=np.linspace(1,0,fade)
 a=np.clip(a,-.88,.88); data=(a*32767).astype('<i2').tobytes()
 with wave.open(str(out/f'biome_{ch+1:02}.wav'),'wb') as w:w.setparams((1,2,fs,n,'NONE',''));w.writeframes(data)
print('10 ambiances originales générées')
