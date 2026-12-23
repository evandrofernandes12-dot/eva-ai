from mat import *
import sys
def gira(b,ax,g):
    pb=ARMO.pose.bones[b]; m=ARMO.matrix_world@pb.matrix; p=m.translation.copy(); R=mathutils.Matrix.Rotation(math.radians(g),4,ax); pb.matrix=ARMO.matrix_world.inverted()@(mathutils.Matrix.Translation(p)@R@mathutils.Matrix.Translation(-p)@m); bpy.context.view_layer.update()
for l,s in(('_l',1),('_r',-1)): gira('upperarm'+l,'Y',62*s); gira('lowerarm'+l,'X',-22); gira('thigh'+l,'Y',-4*s)
cena(700,1000,20); luz((-2.5,-3.5,3.2),260,1.6,(1,.96,.9)); luz((3,-2,1.6),90,2.5,(.7,.8,1)); luz((2.5,3.5,2.8),350,1.5,(.55,.7,1)); luz((-2.8,3,2.4),260,1.5,(.6,.75,1))
for o in LA+ES: o.hide_render=True
import os
if os.environ.get('DBG')=='1':
    m=bpy.data.materials.new('v'); m.use_nodes=True; m.node_tree.nodes['Principled BSDF'].inputs['Emission Color'].default_value=(1,0,0,1); m.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=1
    for n,o,l in PECAS:
        if n in('manto','pelame','juba'): o.data.materials[0]=m
if os.environ.get('DBG')=='2':
    tr.data.normals_split_custom_set_from_vertices([(0,0,0)]*len(PV))
for i,(p,al,le) in enumerate((((0,-6,1.25),(0,0,.95),100),((-3.6,-4.6,1.5),(0,0,.95),100),((0,6,1.35),(0,0,.95),100),((-1.0,-2.6,1.8),(0,-.05,1.52),110))):
    if len(sys.argv)>1 and str(i) not in sys.argv[1]: continue
    camera(p,al,le); foto(__import__('os').environ.get('PFX','p')+'%d.png'%i)
