# Elmo fino (tiara): arco de metal na testa com a cabecinha do bicho no meio; rosto e cabelo do herói aparecem.
import bpy,bmesh,math,numpy as np
OR=np.array((0,-.05,1.735)); C0=np.array((0,.015,1.6))
def rt(a,t):   # contorno da cabeça com cabelo (medido nos heróis)
    c,s=math.cos(math.radians(a)),math.sin(math.radians(a)); return 1/math.sqrt((c/(.100 if c>0 else .099))**2+(s/.0905)**2)
def emblema(PECAS,novas,fica,alvo,esc):
    """encolhe as peças de `novas` cujo nome começa com algum de `fica` e leva para a testa; apaga as outras"""
    alvo=np.array(alvo); esc=np.array(esc); ok=[]
    for p in novas:
        n,o,l=p
        if any(n.startswith(f) for f in fica):
            for x in o.data.vertices: x.co=alvo+(np.array(x.co)-OR)*esc
            o.data.update(); ok.append(n)
        else: PECAS.remove(p); bpy.data.objects.remove(o)
    return ok
def compensa(objs,k=.94):   # fino.py encolhe a cabeça; a tiara tem de ficar do tamanho da cabeça do herói
    for o in objs:
        for x in o.data.vertices: x.co=C0+(np.array(x.co)-C0)/k
        o.data.update()
def rosto(imp,ARMO,casa='herois/'):   # herói só para as fotos
    R=[]
    for arq,quer in(('A2.gltf',('SuperHero_Male','Eyes','Eyebrows','Hair_SimpleParted')),):
        r=imp(casa+arq)
        for o in r:
            if o.type=='MESH' and o.name.split('.')[0] in quer:
                o.parent=ARMO; o.matrix_parent_inverse.identity()
                for md in o.modifiers:
                    if md.type=='ARMATURE': md.object=ARMO
                if o.name.startswith('SuperHero'):   # só cabeça e pescoço
                    q=[g.index for g in o.vertex_groups if g.name in('Head','neck_01')]; b=bmesh.new(); b.from_mesh(o.data); d=b.verts.layers.deform.active; bmesh.ops.delete(b,geom=[v for v in b.verts if sum(v[d].get(i,0) for i in q)<.6],context='VERTS'); b.to_mesh(o.data); b.free()
                R.append(o); o.name='Rosto_'+o.name
        for o in r:
            if o not in R: bpy.data.objects.remove(o)
    return R
