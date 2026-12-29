"""Lay out full-resolution Blender views in a lossless inspection sheet."""
from pathlib import Path
import re
import sys
import bpy
import numpy as np

args=sys.argv[sys.argv.index('--')+1:]
directory=Path(__file__).resolve().parents[2]/'build/donut'
tag,names=args[:2]
columns=int(args[-1])
names=names.split(',')
if not names or columns<1 or len(names)%columns:
    raise ValueError('Expected complete rows of filenames')
if any(not re.fullmatch(r'[A-Za-z0-9_+-]+',n) for n in names):
    raise ValueError('Use the individual view names without extension')
rows=len(names)//columns

def read(path):
    src=bpy.data.images.load(str(path),check_existing=False)
    src.colorspace_settings.name='Non-Color'
    w,h=src.size
    pixels=np.empty((h,w,4),dtype=np.float32)
    src.pixels.foreach_get(pixels.reshape(-1))
    bpy.data.images.remove(src)
    return pixels

tiles=[read(directory/(n+'.png')) for n in names]
widths=[tiles[i].shape[1] for i in range(columns)]
heights=[tiles[r*columns].shape[0] for r in range(rows)]
seam=4
width=sum(widths)+(columns-1)*seam
height=sum(heights)+(rows-1)*seam
canvas=np.empty((height,width,4),dtype=np.float32)
canvas[:]=(.051,.043,.086,1.)
top=height
for r,h in enumerate(heights):
    left=0
    for c,w in enumerate(widths):
        canvas[top-h:top,left:left+w]=tiles[r*columns+c]
        left+=w+seam
    top-=h+seam

out=bpy.data.images.new(tag,width=width,height=height,alpha=False,float_buffer=False)
out.colorspace_settings.name='Non-Color'
out.pixels.foreach_set(canvas.reshape(-1))
out.file_format='PNG'
path=directory/(tag+'.png')
out.save(filepath=str(path))
delta=np.abs(read(path)-canvas)
if np.max(delta[:,:,:3])>1.01/255: raise ValueError('Unexpected colour change')
print('Sheet',path,width,height,'pixels, maximum difference',np.max(delta[:,:,:3]))
