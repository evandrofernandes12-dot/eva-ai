import bpy,math,mathutils,time
from mathutils import Vector as V
R='/home/user/eva-ai/godot-proto/models/'
bpy.ops.wm.read_factory_settings(use_empty=True)
def imp(f):
    a=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=R+f); n=[o for o in bpy.data.objects if o not in a]
    for o in list(n):
        if o.name.startswith('Icosphere'): n.remove(o); bpy.data.objects.remove(o)
    return n
def cena(w,h,s=16):
    sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=s; sc.cycles.use_denoising=True
    sc.render.resolution_x=w; sc.render.resolution_y=h; sc.render.threads_mode='AUTO'
    wd=bpy.data.worlds.new('w'); sc.world=wd; wd.use_nodes=True; wd.node_tree.nodes['Background'].inputs[0].default_value=(.05,.055,.07,1); wd.node_tree.nodes['Background'].inputs[1].default_value=1
    return sc
def luz(p,e,t,c=(1,1,1),alvo=(0,0,1)):
    l=bpy.data.lights.new('l','AREA'); l.energy=e; l.size=t; l.color=c; o=bpy.data.objects.new('l',l); o.location=p; o.rotation_euler=(V(alvo)-V(p)).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.collection.objects.link(o); return o
def camera(p,alvo,lente=70):
    c=bpy.data.cameras.new('c'); c.lens=lente; o=bpy.data.objects.new('c',c); o.location=p; o.rotation_euler=(V(alvo)-V(p)).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.collection.objects.link(o); bpy.context.scene.camera=o; return o
def foto(f):
    t=time.time(); bpy.context.scene.render.filepath=f; bpy.ops.render.render(write_still=True); print('render',f,round(time.time()-t,1))
