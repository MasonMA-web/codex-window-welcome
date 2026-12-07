"""Developer utility: remove baked-in text from the two bundled video openings."""
from pathlib import Path
import subprocess
import numpy as np
from PIL import Image
root=Path(__file__).resolve().parents[1]
res=root/'Resources'
subprocess.run(['ffmpeg','-v','error','-y','-i',str(res/'intro.mp4'),'-f','lavfi','-i','color=c=0x05080d:s=1280x720:r=30:d=4.666667','-filter_complex',"[0:v][1:v]overlay=eof_action=pass:enable='lt(t,4.65)'",'-map','0:a:0','-c:v','libx264','-preset','fast','-crf','18','-c:a','copy','-pix_fmt','yuv420p','-movflags','+faststart',str(res/'intro-template.mp4')],check=True)
W,H=1280,720
yy,xx=np.mgrid[0:H,0:W];xn=xx/W;yn=yy/H
p=subprocess.Popen(['ffmpeg','-v','error','-y','-i',str(res/'glass.mp4'),'-f','rawvideo','-pix_fmt','rgb24','-s','1280x720','-r','30','-i','-','-filter_complex',"[0:v][1:v]overlay=eof_action=pass:enable='lt(t,4.75)'",'-map','0:a:0','-c:v','libx264','-preset','fast','-crf','18','-c:a','copy','-pix_fmt','yuv420p','-movflags','+faststart',str(res/'glass-template.mp4')],stdin=subprocess.PIPE)
for n in range(143):
 t=n/30;a=np.zeros((H,W,3),np.float32);a[:]=[247,248,251]
 for cy,width,c,alpha,phase in [(.43,.065,[156,206,251],.47,.055),(.56,.063,[201,181,248],.42,-.04),(.66,.075,[253,206,216],.40,.04)]:
  centre=cy+.11*np.sin(xn*3.2+phase+t*.09);g=np.exp(-((yn-centre)/width)**2)*alpha
  a=a*(1-g[:,:,None])+np.array(c,dtype=np.float32)*g[:,:,None]
 frame=np.clip(a,0,255).astype('uint8');p.stdin.write(frame.tobytes())
 if n==75:Image.fromarray(frame).save(res/'glass-clean-poster.jpg',quality=95)
p.stdin.close()
if p.wait()!=0:raise SystemExit('Template encoding failed')
Image.new('RGB',(W,H),(5,8,13)).save(res/'classic-clean-poster.jpg',quality=95)
print('Built text-free templates and poster backgrounds')
