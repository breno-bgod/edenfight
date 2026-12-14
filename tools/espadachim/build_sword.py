# Build da espada colossal do Espadachim (Blender headless).
# Uso: blender -b --python tools/espadachim/build_sword.py
# Saida: Coliseu3D/assets/espada_colossal.glb (+ tools/espadachim/espada.blend)
# Eixos: Y = comprimento (pomo em -Y, ponta em +Y), origem no centro do cabo.
import bpy
import bmesh
import math
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TEX = os.path.join(ROOT, "Coliseu3D", "assets", "tex")
OUT = os.path.join(ROOT, "Coliseu3D", "assets", "espada_colossal.glb")
BLEND = os.path.join(ROOT, "tools", "espadachim", "espada.blend")

# Limpa a cena
bpy.ops.wm.read_factory_settings(use_empty=True)

def mat_pbr(name, albedo=None, rough=None, normal=None, metallic=0.0, rough_val=0.5,
            base_color=(0.8, 0.8, 0.8, 1.0), emission=None, emission_strength=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = rough_val
    bsdf.inputs["Base Color"].default_value = base_color
    nt = m.node_tree
    def tex_node(path, srgb=True):
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = bpy.data.images.load(path)
        if not srgb:
            n.image.colorspace_settings.name = "Non-Color"
        return n
    if albedo:
        n = tex_node(albedo)
        nt.links.new(n.outputs["Color"], bsdf.inputs["Base Color"])
    if rough:
        n = tex_node(rough, srgb=False)
        nt.links.new(n.outputs["Color"], bsdf.inputs["Roughness"])
    if normal:
        n = tex_node(normal, srgb=False)
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = 0.9
        nt.links.new(n.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    if emission:
        bsdf.inputs["Emission Color"].default_value = emission
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return m

steel = mat_pbr("AcoColossal",
                os.path.join(TEX, "espada_aco_albedo.png"),
                os.path.join(TEX, "espada_aco_rough.png"),
                os.path.join(TEX, "espada_aco_normal.png"),
                metallic=0.92, rough_val=0.38)
dark_steel = mat_pbr("AcoEscuro", metallic=0.85, rough_val=0.42,
                     base_color=(0.16, 0.17, 0.2, 1.0))
brass = mat_pbr("Latao", metallic=0.9, rough_val=0.35,
                base_color=(0.45, 0.32, 0.14, 1.0))
leather = mat_pbr("Couro",
                  os.path.join(TEX, "espada_couro_albedo.png"),
                  os.path.join(TEX, "espada_couro_rough.png"),
                  metallic=0.0, rough_val=0.85)
crystal = mat_pbr("CristalRessonancia", metallic=0.1, rough_val=0.25,
                  base_color=(0.42, 0.18, 0.72, 1.0),
                  emission=(0.62, 0.25, 1.0, 1.0), emission_strength=2.2)

def new_obj(name, mat):
    me = bpy.data.meshes.new(name)
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    if mat:
        me.materials.append(mat)
    return ob

def finish(ob, bevel=0.0):
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    if bevel > 0:
        mod = ob.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    ob.select_set(False)

# ---------------- Lamina (perfil com crista central) ----------------
# Comprimento total 2.2: cabo -0.19..0.19, guarda em 0.19, lamina 0.24..2.01
blade = new_obj("Lamina", steel)
bm = bmesh.new()
# Secoes ao longo de Y: (y, meia_largura, meia_espessura)
sections = [
    (0.24, 0.088, 0.020),
    (0.70, 0.084, 0.019),
    (1.20, 0.076, 0.017),
    (1.65, 0.066, 0.015),
    (1.90, 0.052, 0.012),
    (2.01, 0.004, 0.004),
]
rings = []
for (y, hw, ht) in sections:
    # Losango: fio esq, crista frente, fio dir, crista tras
    pts = [(-hw, y, 0.0), (0.0, y, ht), (hw, y, 0.0), (0.0, y, -ht)]
    ring = [bm.verts.new(p) for p in pts]
    rings.append(ring)
for i in range(len(rings) - 1):
    a, b = rings[i], rings[i + 1]
    for j in range(4):
        bm.faces.new([a[j], a[(j + 1) % 4], b[(j + 1) % 4], b[j]])
bm.faces.new(list(reversed(rings[0])))
bm.normal_update()
bm.to_mesh(blade.data)
bm.free()
finish(blade)

# ---------------- Guarda (cruz larga, pontas caidas) ----------------
guard = new_obj("Guarda", dark_steel)
bm = bmesh.new()
ret = bmesh.ops.create_cube(bm, size=1.0)
for v in ret["verts"]:
    v.co = (v.co.x * 0.46, v.co.y * 0.055 + 0.215, v.co.z * 0.075)
    # pontas levemente caidas
    if abs(v.co.x) > 0.18:
        v.co.y -= (abs(v.co.x) - 0.18) * 0.22
bm.to_mesh(guard.data)
bm.free()
finish(guard, bevel=0.008)
# Pontas da guarda (esferas achatadas de latao)
for sx in (-1, 1):
    tip = new_obj("GuardaPonta", brass)
    bm = bmesh.new()
    ret = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.035)
    for v in ret["verts"]:
        v.co = (v.co.x + sx * 0.235, v.co.y * 0.8 + 0.2, v.co.z * 0.8)
    bm.to_mesh(tip.data)
    bm.free()
    finish(tip)

# ---------------- Cabo (duas maos) + pomo ----------------
grip = new_obj("Cabo", leather)
bm = bmesh.new()
ret = bmesh.ops.create_cone(bm, segments=14, radius1=0.03, radius2=0.027, depth=0.38)
for v in ret["verts"]:
    v.co = (v.co.x, v.co.z, v.co.y)  # cone Z -> Y
bm.to_mesh(grip.data)
bm.free()
finish(grip, bevel=0.004)

pommel = new_obj("Pomo", brass)
bm = bmesh.new()
ret = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.045)
for v in ret["verts"]:
    v.co = (v.co.x, v.co.y * 0.85 - 0.235, v.co.z)
bm.to_mesh(pommel.data)
bm.free()
finish(pommel)

# Anel entre cabo e pomo
ring_o = new_obj("Anel", dark_steel)
bm = bmesh.new()
ret = bmesh.ops.create_cone(bm, segments=14, radius1=0.037, radius2=0.037, depth=0.03)
for v in ret["verts"]:
    v.co = (v.co.x, v.co.z - 0.2, v.co.y)
bm.to_mesh(ring_o.data)
bm.free()
finish(ring_o, bevel=0.003)

# ---------------- Cristais do Despertado (ocultos por padrao) ----------------
crys = new_obj("Cristais", crystal)
bm = bmesh.new()
import random
random.seed(7)
for i in range(7):
    y = 0.45 + i * 0.2
    side = 1 if i % 2 == 0 else -1
    h = 0.16 - i * 0.012
    ret = bmesh.ops.create_cone(bm, segments=5, radius1=0.028, radius2=0.0, depth=h)
    tilt = 0.5 * side
    for v in ret["verts"]:
        x, yy, z = v.co.x, v.co.y, v.co.z
        # cone aponta +Z; inclina para fora da lamina e posiciona
        v.co = (x + side * 0.02, yy + y, z + 0.0)
        v.co = (v.co.x, v.co.y, v.co.z + 0.0)
    # rotaciona o cristal recem-criado em torno de Y (inclina no plano YZ)
    vs = ret["verts"]
    for v in vs:
        dy = v.co.y - y
        dz = v.co.z
        v.co.y = y + dy * math.cos(tilt) - dz * math.sin(tilt)
        v.co.z = dy * math.sin(tilt) + dz * math.cos(tilt)
bm.to_mesh(crys.data)
bm.free()
finish(crys)

# Origem no centro do cabo (0,0,0 ja e o centro): nada a mover.
bpy.ops.wm.save_as_mainfile(filepath=BLEND)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True)
print("SWORD_OK", OUT)
