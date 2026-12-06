from PIL import Image,ImageDraw,ImageFont,ImageFilter
import numpy as np, math, subprocess, argparse, json, os
from pathlib import Path
os.chdir(Path(__file__).resolve().parents[1])
parser=argparse.ArgumentParser(description="Render the bundled welcome animation")
parser.add_argument('--name',default='Mason',help='Name shown after Hello')
args=parser.parse_args()
if not args.name.strip() or len(args.name)>28: parser.error('Use a name between 1 and 28 characters')
label=f'Hello, {args.name}.'

W,H=1280,720; S=2
radii=np.array(json.loads(Path("Resources/shape.json").read_text()))
def shape(u):return float(np.interp(u,np.linspace(0,1,len(radii)),radii))
rainbow=np.array([(97,187,70),(253,218,55),(250,157,45),(244,76,108),(184,74,207),(74,152,245)])
def textcolor(u):return tuple(int(np.interp(u,np.linspace(0,1,len(rainbow)),rainbow[:,j])) for j in range(3))
stops=np.array([(115,172,255),(99,132,244),(126,112,238),(173,127,243),(192,160,250),(119,166,255)])
def ease(v):
 v=np.clip(v,0,1);return float(v*v*v*(v*(v*6-15)+10))
def color(u):return tuple(int(np.interp(u,np.linspace(0,1,len(stops)),stops[:,j])) for j in range(3))
f=ImageFont.truetype('/System/Library/Fonts/SFNS.ttf',192);f.set_variation_by_axes([100,72,400,560])
b=f.getbbox(label); tw=b[2]-b[0];th=b[3]-b[1]
mask=Image.new('L',(tw+16,th+24));ImageDraw.Draw(mask).text((8-b[0],12-b[1]),label,font=f,fill=255)
arr=np.zeros((mask.height,mask.width,3),dtype=np.uint8)
for j in range(mask.width):arr[:,j]=textcolor(j/(mask.width-1))
text=Image.fromarray(arr).convert('RGBA');text.putalpha(mask)
def line(draw,pts,width=6,opacity=1):
 for k in range(len(pts)-1):
  c=color(k/max(1,len(pts)-2));draw.line([pts[k],pts[k+1]],fill=tuple(int(v*opacity) for v in c),width=width)
 # Soft round caps.
 if len(pts)>1:
  for p,u in [(pts[0],0),(pts[-1],1)]:
   r=width/2;draw.ellipse((p[0]-r,p[1]-r,p[0]+r,p[1]+r),fill=tuple(int(v*opacity) for v in color(u)))
p=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1280x720','-r','30','-i','-','-i','Resources/soundtrack.m4a','-map','0:v:0','-map','1:a:0','-c:a','copy','-c:v','libx264','-preset','fast','-crf','17','-pix_fmt','yuv420p','-movflags','+faststart','Resources/intro.mp4'],stdin=subprocess.PIPE)
for n in range(315):
 t=n/30; layer=Image.new('RGB',(W*S,H*S));d=ImageDraw.Draw(layer)
 if t<4.65:
  enter=ease((t-.25)/.55); collapse=ease((t-4.0)/.65)
  # Character-by-character entry, with a short opacity ramp per character.
  typed=Image.new('L',mask.size)
  td=ImageDraw.Draw(typed)
  for ci,ch in enumerate(label):
   a=ease((t-.5-ci*.16)/.22)
   xpos=8-b[0]+f.getlength(label[:ci])
   td.text((xpos,12-b[1]),ch,font=f,fill=int(255*a))
  tx=text.copy();tx.putalpha(typed)
  sx=1-.66*collapse;sy=max(.008,1-collapse)
  tx=tx.resize((max(1,int(text.width*sx)),max(1,int(text.height*sy))),Image.Resampling.LANCZOS)
  tx.putalpha(tx.getchannel('A').point(lambda v:int(v*(1-ease((collapse-.8)/.2)))))
  layer.paste(tx,((W*S-tx.width)//2,(H*S-tx.height)//2),tx)
  if .45<t<2.65:
   ci=min(len(label),max(0,int((t-.5)/.16)+1));cx=(W*S-text.width)/2+8+f.getlength(label[:ci])+5
   d.rounded_rectangle((cx,H*S/2-th/2,cx+3,H*S/2+th/2),radius=1,fill=(166,164,250))
 if 4.05<t<6.35:
  appear=ease((t-4.05)/.5); morph=ease((t-4.65)/1.5);pts=[]
  # A ribbon closes into the Codex silhouette, retaining its colour order.
  for j in range(421):
   u=j/420;a=u*math.tau-math.pi/2
   r=94*shape(u)
   x0=(u-.5)*390;y0=12*math.sin(u*math.tau)
   x1=r*math.cos(a);y1=r*math.sin(a)
   pts.append(((W/2+x0*(1-morph)+x1*morph)*S,(H/2+y0*(1-morph)+y1*morph)*S))
  line(d,pts,10,appear)
 if t>=6.35:
  # The complete mark opens slowly, with no surrounding decorative rings.
  opening=ease((t-6.35)/2.1);scale=1+.24*opening;pts=[]
  for j in range(421):
   a=j/420*math.tau-math.pi/2;r=94*shape(j/420)*scale
   pts.append(((W/2+r*math.cos(a))*S,(H/2+r*math.sin(a))*S))
  line(d,pts,10)
 if t>5.9:
  prog=ease((t-5.9)/1.2);scale=1+.24*ease((t-6.35)/2.1)
  paths=[[(-37,-28),(-21,0),(-37,28)],[(7,28),(43,28)]]
  for k,path in enumerate(paths):
   q=np.array(path,float);lengths=np.linalg.norm(np.diff(q,axis=0),axis=1);dist=lengths.sum();fraction=np.clip(prog*1.5-k*.5,0,1);remain=dist*fraction;pts=[q[0]]
   for i,l in enumerate(lengths):
    if remain<=0:break
    pts.append(q[i]+(q[i+1]-q[i])*min(1,remain/l));remain-=l
   if len(pts)>1:
    pxy=[((W/2+v[0]*scale)*S,(H/2+v[1]*scale)*S) for v in pts]
    # Same spatial gradient as the enclosing Codex mark.
    for i in range(len(pxy)-1):
     c=color(.38 if k==0 else .7);d.line([pxy[i],pxy[i+1]],fill=c,width=11)
    for v in pxy:
     rr=5.5;d.ellipse((v[0]-rr,v[1]-rr,v[0]+rr,v[1]+rr),fill=color(.38 if k==0 else .7))
 if t>7.65:
  # Several delayed silhouettes travel outward before the final camera push.
  def outline(radius):
   return [((W/2+radius*shape(j/720)*math.cos(j/720*math.tau-math.pi/2))*S,(H/2+radius*shape(j/720)*math.sin(j/720*math.tau-math.pi/2))*S) for j in range(721)]
  if t<8.15:
   for k in range(4,0,-1):
    age=max(0,t-7.65-k*.07)
    if age>0:line(d,outline(113+age*(150+k*85)),2,.08*(1-age/.8))
  else:
   travel=np.clip((t-8.15)/1.2,0,1);zoom=float(travel**2.2)
   layer=Image.new('RGB',(W*S,H*S));d=ImageDraw.Draw(layer)
   rr=114+1100*zoom
   # Concentric echoes lead the main silhouette, creating layered depth.
   for k in range(5,0,-1):
    wr=rr*(1+k*.23)+k*22
    opacity=(.10+.025*(5-k))*(1-.25*travel)
    line(d,outline(wr),max(2,int(2+zoom*6)),opacity)
   inner=rr*.94*ease((t-8.15)/.5)
   if inner>1:d.polygon(outline(inner),fill=(250,251,253))
   line(d,outline(rr),max(10,int(10+zoom*28)))
 small=layer.resize((W,H),Image.Resampling.LANCZOS)
 glow=small.filter(ImageFilter.GaussianBlur(7));out=Image.fromarray(np.clip(np.asarray(small).astype(float)+np.asarray(glow)*.16+np.array([5,8,13]),0,255).astype('uint8'))
 p.stdin.write(out.tobytes())
p.stdin.close()
if p.wait() != 0:
 raise SystemExit('FFmpeg failed to render the welcome video')
print('Rendered video with synchronized soundtrack')
