# Generates silk.jpg (3840x2160). Run: nix-shell -p "python3.withPackages(p:[p.numpy p.pillow])" --run "python3 silk-generator.py"
import numpy as np
from PIL import Image, ImageFilter
W,H=3840,2160; s=4; w,h=W//s,H//s
y,x=np.mgrid[0:h,0:w].astype(np.float32); x/=w; y/=h
def C(c): return np.array([int(c[i:i+2],16)/255 for i in (1,3,5)],np.float32)
img=C('#06081a')*(1-y[...,None])+C('#0d0a24')*y[...,None]
sheets=[ # base, amp, freq, phase, tilt, colA(top edge), colB(deep), soft
 (0.30,0.07,0.55,0.2,-0.30,'#3a7bff','#0b1450',0.010),
 (0.42,0.08,0.60,1.6,-0.25,'#7a5cff','#1a0f55',0.010),
 (0.54,0.07,0.70,2.9,-0.20,'#d257ff','#2a0c4f',0.009),
 (0.66,0.06,0.80,4.1,-0.15,'#ff6fa8','#3a0c3a',0.008),
 (0.78,0.05,0.90,5.0,-0.10,'#ffad6b','#3a1426',0.008),
]
for b,a,f,p,t,ca,cb,soft in sheets:
    e=b+t*(x-0.5)+a*np.sin(2*np.pi*f*x+p)+a*0.4*np.sin(2*np.pi*f*2.1*x+p*1.9)
    d=y-e
    mask=1/(1+np.exp(np.clip(-d/soft,-50,50)))                      # sheet body below the edge
    depth=np.clip(d/0.35,0,1)[...,None]
    col=C(ca)*(1-depth)**1.6+C(cb)*(1-(1-depth)**1.6)  # bright near edge, deep below
    rim=np.exp(-(d/0.012)**2)[...,None]*C(ca)*0.30       # lit edge
    halo=np.exp(-(np.clip(-d,0,None)/0.06))[...,None]*(d<0)[...,None]*C(ca)*0.18  # glow above edge
    img=img*(1-mask[...,None]*0.92)+col*mask[...,None]*0.92
    img=img+rim+halo
v=1-0.45*(((x-0.5)**2)*1.1+((y-0.5)**2)*1.3)
img=np.clip(img*v[...,None],0,1)
im=Image.fromarray((img*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.0)).resize((W,H),Image.LANCZOS)
a=np.asarray(im).astype(np.float32)+np.random.default_rng(3).normal(0,2.0,(H,W,1))
out=Image.fromarray(np.clip(a,0,255).astype(np.uint8))
out.convert('RGB').save('silk.jpg',quality=93,subsampling=0)
