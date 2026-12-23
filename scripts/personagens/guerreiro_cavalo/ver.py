from mat import *
import sys
def gira(b,ax,g):
    pb=ARMO.pose.bones[b]; m=ARMO.matrix_world@pb.matrix; p=m.translation.copy(); R=mathutils.Matrix.Rotation(math.radians(g),4,ax); pb.matrix=ARMO.matrix_world.inverted()@(mathutils.Matrix.Translation(p)@R@mathutils.Matrix.Translation(-p)@m); bpy.context.view_layer.update()
for l,s in(('_l',1),('_r',-1)): gira('upperarm'+l,'Y',62*s); gira('lowerarm'+l,'X',-22); gira('thigh'+l,'Y',-4*s)
for o in(ASA,tub):
    q=o.copy(); q.data=o.data.copy(); bpy.context.scene.collection.objects.link(q); q.scale.x=-1; q.location.x*=-1
h=ARMO.matrix_world@ARMO.pose.bones['middle_01_r'].head
for o in CJ: o.location=V(h)+V((0,-.02,-.02)); o.rotation_euler=(math.radians(28),0,0)
for o in ES: o.location=(.78,-.32,1.0)
import base_l
base_l.palco(700,800,16)
for i,(p,al,le) in enumerate((((0,-6.4,1.25),(0,0,.99),92),((-3.6,-4.9,1.5),(0,0,.99),92),((2.4,5.8,1.5),(0,0,1.02),88),((-1.0,-2.6,1.8),(0,-.05,1.55),100))):
    if len(sys.argv)>1 and str(i) not in sys.argv[1]: continue
    camera(p,al,le); foto('p%d.png'%i)
