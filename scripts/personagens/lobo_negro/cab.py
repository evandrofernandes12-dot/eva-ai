# fotos de perto da cabeça: python3 cab.py 0123
from mat import *
import sys
try:
    for o in(ASA,tub,FXO,*CJ): o.hide_render=True
except NameError: pass
try:
    for o in(ASA,tub,FXO,*CJ): o.hide_render=True
except NameError: pass
try:
    for o in(ASA,tub,FXO,*CJ): o.hide_render=True
except NameError: pass
try:
    for o in(ASA,tub,FXO,*CJ): o.hide_render=True
except NameError: pass
for l,s in(('_l',1),('_r',-1)):
    pb=ARMO.pose.bones['upperarm'+l]; m=ARMO.matrix_world@pb.matrix; p=m.translation.copy(); R=mathutils.Matrix.Rotation(math.radians(62*s),4,'Y'); pb.matrix=ARMO.matrix_world.inverted()@(mathutils.Matrix.Translation(p)@R@mathutils.Matrix.Translation(-p)@m); bpy.context.view_layer.update()
cena(560,640,16); luz((-2.5,-3.5,3.2),260,1.6,(1,.96,.9)); luz((3,-2,1.6),110,2.5,(.7,.8,1)); luz((2.5,3.5,2.8),350,1.5,(.55,.7,1)); luz((-2.8,3,2.4),260,1.5,(.6,.75,1))
al=(0,-.03,1.70)
for i,p in enumerate(((0,-3,1.78),(-1.9,-2.3,1.9),(-3,-.1,1.8),(-1.2,2.8,2.0))):
    if len(sys.argv)>1 and str(i) not in sys.argv[1]: continue
    camera(p,al,140); foto('c%d.png'%i)
