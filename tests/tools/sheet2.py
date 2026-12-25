import glob,os,sys,math
from PIL import Image
d,out,cols,sc=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4]); fs=sorted(glob.glob(os.path.join(d,"*.png")))
if len(sys.argv)>5: a,b=map(int,sys.argv[5].split('-')); fs=fs[a:b]
o=Image.new("RGB",((480*sc+6)*cols,(270*sc+6)*math.ceil(len(fs)/cols)),(255,0,255))
for i,f in enumerate(fs): o.paste(Image.open(f).convert("RGB").resize((480*sc,270*sc),0),((i%cols)*(480*sc+6),(i//cols)*(270*sc+6)))
o.save(out); print([os.path.basename(f) for f in fs])
