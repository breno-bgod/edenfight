# Velora v2 — passe de acabamento visual do Coliseu (Blender 5.2.5 headless)
# Uso: blender -b --factory-startup -P build_velora.py
# Saida: Coliseu3D/assets/*.glb (+ .blend fonte em tools/velora/)
# Texturas: tools/velora/make_textures.py (conjuntos PBR por height-field).
import bpy, bmesh, math, random, os
import numpy as np

random.seed(1403)
ROOT = "/home/hatch/workspace/edenfight"
TEX = ROOT + "/Coliseu3D/assets/tex/"
OUT = ROOT + "/Coliseu3D/assets/"
SCULTA = OUT + "sculta/"

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
scene.unit_settings.scale_length = 1.0
scene.render.engine = 'CYCLES'
scene.cycles.samples = 24
scene.cycles.device = 'CPU'
scene.cycles.use_denoising = False

# ---------------------------------------------------------------- materiais PBR
def img_node(nodes, path, colorspace='sRGB'):
    n = nodes.new('ShaderNodeTexImage')
    im = bpy.data.images.get(os.path.basename(path))
    if im is None:
        im = bpy.data.images.load(path)
    im.colorspace_settings.name = colorspace
    n.image = im
    n.extension = 'REPEAT'
    return n

def gltf_output_group():
    """Grupo 'glTF Material Output' (exporta Occlusion para o glTF)."""
    g = bpy.data.node_groups.get("glTF Material Output")
    if g:
        return g
    g = bpy.data.node_groups.new("glTF Material Output", 'ShaderNodeTree')
    g.interface.new_socket("Occlusion", in_out='INPUT', socket_type='NodeSocketFloat')
    g.interface.new_socket("Occlusion", in_out='OUTPUT', socket_type='NodeSocketFloat')
    gi = g.nodes.new('NodeGroupInput')
    go = g.nodes.new('NodeGroupOutput')
    g.links.new(gi.outputs['Occlusion'], go.inputs['Occlusion'])
    return g

def make_pbr(name, tex_prefix=None, albedo_color=(0.5, 0.5, 0.5, 1), roughness=0.9,
             metallic=0.0, emissive_tex=None, emission_color=(0, 0, 0, 1),
             emission_strength=0.0, normal_strength=1.0, double_sided=False,
             uv_repeat=None):
    """Material Principled com albedo/normal/ORM do conjunto tex_prefix."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    if double_sided:
        mat.use_backface_culling = False
    nt = mat.node_tree
    bsdf = nt.nodes['Principled BSDF']
    bsdf.inputs['Roughness'].default_value = roughness
    bsdf.inputs['Metallic'].default_value = metallic
    bsdf.inputs['Base Color'].default_value = albedo_color
    def wire_uv(tex_node):
        if uv_repeat:
            tc = nt.nodes.new('ShaderNodeTexCoord')
            mp = nt.nodes.new('ShaderNodeMapping')
            mp.inputs['Scale'].default_value = (uv_repeat, uv_repeat, uv_repeat)
            nt.links.new(tc.outputs['UV'], mp.inputs['Vector'])
            nt.links.new(mp.outputs['Vector'], tex_node.inputs['Vector'])
    if tex_prefix:
        alb = img_node(nt.nodes, TEX + tex_prefix + "_albedo.png")
        wire_uv(alb)
        nt.links.new(alb.outputs['Color'], bsdf.inputs['Base Color'])
        nrm = img_node(nt.nodes, TEX + tex_prefix + "_normal.png", 'Non-Color')
        wire_uv(nrm)
        nm = nt.nodes.new('ShaderNodeNormalMap')
        nm.inputs['Strength'].default_value = normal_strength
        nt.links.new(nrm.outputs['Color'], nm.inputs['Color'])
        nt.links.new(nm.outputs['Normal'], bsdf.inputs['Normal'])
        orm = img_node(nt.nodes, TEX + tex_prefix + "_orm.png", 'Non-Color')
        wire_uv(orm)
        sep = nt.nodes.new('ShaderNodeSeparateColor')
        sep.mode = 'RGB'
        nt.links.new(orm.outputs['Color'], sep.inputs['Color'])
        nt.links.new(sep.outputs['Green'], bsdf.inputs['Roughness'])
        nt.links.new(sep.outputs['Blue'], bsdf.inputs['Metallic'])
        grp = nt.nodes.new('ShaderNodeGroup')
        grp.node_tree = gltf_output_group()
        nt.links.new(sep.outputs['Red'], grp.inputs['Occlusion'])
    if emissive_tex:
        et = img_node(nt.nodes, TEX + emissive_tex)
        wire_uv(et)
        nt.links.new(et.outputs['Color'], bsdf.inputs['Emission Color'])
        bsdf.inputs['Emission Strength'].default_value = emission_strength
    elif emission_strength > 0:
        bsdf.inputs['Emission Color'].default_value = emission_color
        bsdf.inputs['Emission Strength'].default_value = emission_strength
    return mat

MAT_STONE   = make_pbr("M_Pedra", "stone")
MAT_STONE_D = make_pbr("M_PedraEscura", "stone_dark")
MAT_FLOOR   = make_pbr("M_PisoRuina", "floor_ruin")
MAT_TOP     = make_pbr("M_PlataformaTopo", "platform_top", emissive_tex="platform_top_emissive.png", emission_strength=2.4)
MAT_METAL   = make_pbr("M_Metal", "metal")
MAT_WOOD    = make_pbr("M_Madeira", "wood")
MAT_CRYSTAL = make_pbr("M_Cristal", albedo_color=(0.40, 0.16, 0.82, 1), roughness=0.18,
                       emission_color=(0.58, 0.26, 1.0, 1), emission_strength=1.7)
MAT_RIM     = make_pbr("M_BordaLuminosa", albedo_color=(0.35, 0.15, 0.7, 1), roughness=0.35,
                       emission_color=(0.62, 0.3, 1.0, 1), emission_strength=2.0)
MAT_COAL    = make_pbr("M_Brasas", "coals", emissive_tex="coals_emissive.png", emission_strength=2.2)
MAT_DARK    = make_pbr("M_FundoEscuro", albedo_color=(0.04, 0.04, 0.06, 1), roughness=1.0)
MAT_SHADOW  = make_pbr("M_SombraRosto", albedo_color=(0.03, 0.03, 0.04, 1), roughness=1.0)

# ---------------------------------------------------------------- helpers
def apply_mods(o):
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    for m in list(o.modifiers):
        try:
            bpy.ops.object.modifier_apply(modifier=m.name)
        except Exception as e:
            print("mod apply fail", o.name, m.name, e)
    o.select_set(False)

def shade(o, smooth=True):
    for p in o.data.polygons:
        p.use_smooth = smooth

def bevel(o, width=0.03, segments=2, angle_deg=35):
    m = o.modifiers.new("Bevel", 'BEVEL')
    m.width = width
    m.segments = segments
    m.limit_method = 'ANGLE'
    m.angle_limit = math.radians(angle_deg)
    m.harden_normals = True
    w = o.modifiers.new("WeightedNormal", 'WEIGHTED_NORMAL')
    w.keep_sharp = True
    return o

def box(name, size, loc, mat=None, rot=(0, 0, 0), bev=0.0):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bev > 0:
        bevel(o, bev)
        shade(o, True)
        apply_mods(o)
    if mat:
        o.data.materials.append(mat)
    return o

def cyl(name, radius, depth, loc, mat=None, verts=24, rot=(0, 0, 0), flutes=0):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    if flutes > 0:
        for v in o.data.vertices:
            if abs(v.co.z) < depth * 0.49:
                a = math.atan2(v.co.y, v.co.x)
                s = 1.0 + 0.045 * math.cos(a * flutes)
                v.co.x *= s
                v.co.y *= s
    shade(o, True)
    if mat:
        o.data.materials.append(mat)
    return o

def cone(name, r1, r2, depth, loc, mat=None, verts=16, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    if mat:
        o.data.materials.append(mat)
    return o

def torus(name, major, minor, loc, mat=None, rot=(0, 0, 0), major_seg=40, minor_seg=8):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=major_seg, minor_segments=minor_seg, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    shade(o, True)
    if mat:
        o.data.materials.append(mat)
    return o

def sphere(name, radius, loc, mat=None, segs=12, rings=8):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=radius, location=loc)
    o = bpy.context.active_object
    o.name = name
    shade(o, True)
    if mat:
        o.data.materials.append(mat)
    return o

def cube_project(o, size=4.0):
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.cube_project(cube_size=size)
    bpy.ops.object.mode_set(mode='OBJECT')
    o.select_set(False)

def join_objs(objs, name):
    # aplica transforms de cada peca (geometria em coords do mundo, origem 0)
    for o in objs:
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        o.select_set(False)
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    objs[0].name = name
    return objs[0]

SHARED_TEX = ["stone_albedo.png", "stone_normal.png", "stone_orm.png", "stone_emissive.png",
              "stone_dark_albedo.png", "stone_dark_normal.png", "stone_dark_orm.png", "stone_dark_emissive.png",
              "floor_ruin_albedo.png", "floor_ruin_normal.png", "floor_ruin_orm.png",
              "metal_albedo.png", "metal_normal.png", "metal_orm.png",
              "wood_albedo.png", "wood_normal.png", "wood_orm.png",
              "coals_albedo.png", "coals_normal.png", "coals_orm.png", "coals_emissive.png",
              "statue_stone_albedo.png", "statue_stone_normal.png", "statue_stone_orm.png"]
def reload_shared_textures():
    for im in bpy.data.images:
        if im.name in SHARED_TEX or im.name.rsplit(".", 1)[0] in [t[:-4] for t in SHARED_TEX]:
            try:
                im.reload()
            except Exception:
                pass

def export_glb(objs, filename):
    reload_shared_textures()
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    filename = filename.replace(".glb", ".gltf")
    path = OUT + filename
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLTF_SEPARATE', use_selection=True,
                              export_apply=True, export_yup=True, export_texture_dir='tex')
    print("EXPORT", filename, os.path.getsize(path))

def delete(objs):
    for o in objs:
        bpy.data.objects.remove(o, do_unlink=True)

def arch(name, width, height, depth, loc, mat, rot_z=0.0):
    """Arco de aduelas: 2 pilares + arco semicircular de blocos + chave."""
    parts = []
    pw = width * 0.22
    spring = height - width / 2
    for s in (-1, 1):
        parts.append(box(name + "Pilar", (pw, depth, spring), (s * (width / 2 - pw / 2), 0, spring / 2), mat, bev=0.02))
    n = 7
    r_out = width / 2
    r_in = width / 2 - pw * 0.9
    for i in range(n):
        a = math.pi * (i + 0.5) / n
        rm = (r_out + r_in) / 2
        x = math.cos(a) * rm
        z = spring + math.sin(a) * rm
        seg_len = math.pi * rm / n * 1.06
        parts.append(box(name + "Aduela", (seg_len, depth, r_out - r_in), (x, 0, z), mat,
                         rot=(0, math.pi / 2 - a, 0), bev=0.015))
    grp = join_objs(parts, name)
    grp.location = loc
    grp.rotation_euler.z = rot_z
    bpy.context.view_layer.objects.active = grp
    grp.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    grp.select_set(False)
    return grp

def crystal_cluster(name, scale=1.0):
    parts = []
    specs = [(0.30, 1.15, 0, 0, 0.0), (0.20, 0.80, 0.30, 0.10, 0.35), (0.16, 0.62, -0.28, -0.08, -0.4),
             (0.12, 0.45, 0.10, -0.26, 0.9)]
    for (r, h, x, y, tilt) in specs:
        c = cone(name + "Cristal", r, 0.0, h, (x, y, h / 2 - 0.08), MAT_CRYSTAL, verts=6,
                 rot=(tilt * 0.4, tilt * 0.3, 0))
        shade(c, False)
        parts.append(c)
    grp = join_objs(parts, name)
    grp.scale = (scale, scale, scale)
    bpy.context.view_layer.objects.active = grp
    grp.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    grp.select_set(False)
    return grp

# ---------------------------------------------------------------- bakes
def bake_image(name, size, colorspace='Non-Color'):
    im = bpy.data.images.new(name, size, size, alpha=False, float_buffer=False)
    im.colorspace_settings.name = colorspace
    return im

def save_baked(im, filename):
    path = TEX + filename
    im.filepath_raw = path
    im.file_format = 'PNG'
    im.save()
    print("BAKE SAVE", filename)

_BAKE_ORIG = {}
def setup_bake_target(obj, image):
    # Copia unica do material por slot + no alvo ativo em TODOS os slots:
    # sem isso, um bake pode escrever na textura compartilhada (ex.: pedra).
    if obj.name not in _BAKE_ORIG:
        _BAKE_ORIG[obj.name] = [slot.material for slot in obj.material_slots]
    for slot in obj.material_slots:
        if slot.material is None:
            continue
        m = slot.material.copy()
        slot.material = m
        nt = m.node_tree
        node = nt.nodes.new('ShaderNodeTexImage')
        node.image = image
        nt.nodes.active = node

def restore_bake_materials(obj):
    orig = _BAKE_ORIG.pop(obj.name, None)
    if orig is None:
        return
    for slot, m in zip(obj.material_slots, orig):
        slot.material = m

def do_bake(low, highs, bake_type, image, uv_layer=None, margin=8, extrusion=0.06):
    if uv_layer:
        low.data.uv_layers.active = low.data.uv_layers[uv_layer]
    setup_bake_target(low, image)
    bpy.ops.object.select_all(action='DESELECT')
    for h in highs:
        h.select_set(True)
        h.hide_render = False
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    scene.render.bake.use_selected_to_active = True
    scene.render.bake.cage_extrusion = extrusion
    scene.render.bake.margin = margin
    scene.render.bake.use_clear = True
    bpy.ops.object.bake(type=bake_type)
    print("BAKE", bake_type, "->", image.name)

def bake_ao_self(high, image, margin=8):
    # AO de auto-oclusao no high (mesmo layout UV do low): num bake
    # selected-to-active o high ocluiria o low e escureceria tudo.
    if len(high.data.materials) == 0:
        high.data.materials.append(bpy.data.materials.new("BakeAO"))
    setup_bake_target(high, image)
    # esconde o resto da cena: so a auto-oclusao do high deve contar
    hidden = []
    for o in bpy.data.objects:
        if o is not high and not o.hide_render:
            o.hide_render = True
            hidden.append(o)
    bpy.ops.object.select_all(action='DESELECT')
    high.hide_render = False
    high.select_set(True)
    bpy.context.view_layer.objects.active = high
    scene.render.bake.use_selected_to_active = False
    scene.render.bake.margin = margin
    scene.render.bake.use_clear = True
    bpy.ops.object.bake(type='AO')
    for o in hidden:
        o.hide_render = False
    print("BAKE AO(self) ->", image.name)


def recompose_orm(ao_img, rough_img, out_name, metal=0.0, rough_channel=0):
    def px(im):
        a = np.array(im.pixels[:], dtype=np.float64).reshape(im.size[1], im.size[0], 4)
        return a
    ao = px(ao_img)[:, :, 0]
    rg = px(rough_img)[:, :, rough_channel] if rough_img else np.full_like(ao, 0.9)
    h, w = ao.shape
    orm = np.zeros((h, w, 4))
    orm[:, :, 0] = ao
    orm[:, :, 1] = rg
    orm[:, :, 2] = metal
    orm[:, :, 3] = 1.0
    im = bpy.data.images.new(out_name, w, h, alpha=False)
    im.colorspace_settings.name = 'Non-Color'
    im.pixels = orm.flatten().tolist()
    save_baked(im, out_name + ".png")
    return im

# ---------------------------------------------------------------- plataforma
def build_platform():
    objs = []
    # corpo da plataforma (pedra) com cornijas em degraus
    slab = box("PlataformaCorpo", (32, 32, 1.15), (0, 0, -0.625), MAT_STONE, bev=0.05)
    objs.append(slab)
    objs.append(box("Cornija1", (33.6, 33.6, 0.34), (0, 0, -1.37), MAT_STONE_D, bev=0.03))
    objs.append(box("Cornija2", (36.4, 36.4, 0.42), (0, 0, -1.75), MAT_STONE, bev=0.03))
    objs.append(box("Cornija3", (39.6, 39.6, 0.54), (0, 0, -2.23), MAT_STONE_D, bev=0.03))
    # paineis recuados nas laterais (moldura + fundo)
    panels = []
    for side in range(4):
        a = side * math.pi / 2
        dx, dy = math.sin(a), math.cos(a)
        for k in (-9.5, 0.0, 9.5):
            cx = dx * 16.06 + math.cos(a) * k
            cy = dy * 16.06 - math.sin(a) * k
            frame = box("PainelMoldura", (5.6, 0.14, 0.78), (cx, cy, -0.62), MAT_STONE_D, rot=(0, 0, -a))
            inner = box("PainelFundo", (5.0, 0.06, 0.52), (cx + dx * 0.02, cy + dy * 0.02, -0.62), MAT_DARK, rot=(0, 0, -a))
            panels += [frame, inner]
    objs.append(join_objs(panels, "PaineisLaterais"))
    # canal luminoso da borda (leitura do limite) + moldura de pedra
    for i, (sx, sy, lx, ly) in enumerate([(32.5, 0.30, 0, 16.02), (32.5, 0.30, 0, -16.02),
                                          (0.30, 32.5, 16.02, 0), (0.30, 32.5, -16.02, 0)]):
        objs.append(box(f"CanalLuz{i}", (sx, sy, 0.07), (lx, ly, 0.015), MAT_RIM))
    for i, (sx, sy, lx, ly) in enumerate([(32.9, 0.22, 0, 16.28), (32.9, 0.22, 0, -16.28),
                                          (0.22, 32.9, 16.28, 0), (0.22, 32.9, -16.28, 0)]):
        objs.append(box(f"MolduraBorda{i}", (sx, sy, 0.16), (lx, ly, -0.05), MAT_STONE_D, bev=0.02))
    # clusters de cristal nos cantos (sobre a cornija, fora do espaco jogavel)
    for (sx, sy) in [(1, 1), (-1, 1), (-1, -1), (1, -1)]:
        cl = crystal_cluster("ClusterCanto", 0.85)
        cl.location = (sx * 17.6, sy * 17.6, -1.55)
        objs.append(cl)
        base = box("BaseCluster", (1.5, 1.5, 0.5), (sx * 17.6, sy * 17.6, -1.75), MAT_STONE_D, bev=0.03)
        objs.append(base)
    for o in objs:
        if o.name not in ("CanalLuz0", "CanalLuz1", "CanalLuz2", "CanalLuz3"):
            cube_project(o, 4.0)
    # ---- placa do topo com bake (normal + AO de high deslocado)
    top = box("PlataformaTopo", (32, 32, 0.10), (0, 0, -0.05), MAT_TOP)
    uv = top.data.uv_layers.active
    for loop in top.data.loops:
        v = top.data.vertices[loop.vertex_index].co
        uv.data[loop.index].uv = ((v.x + 16) / 32, (v.y + 16) / 32)
    skip_bakes = os.environ.get("VELORA_SKIP_BAKES") == "1"
    # high: plano subdividido deslocado pelo height-field da runa
    bpy.ops.mesh.primitive_plane_add(size=32, location=(0, 0, 0.0))
    high = bpy.context.active_object
    high.name = "TopoHigh"
    bpy.context.view_layer.objects.active = high
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.subdivide(number_cuts=127)
    bpy.ops.object.mode_set(mode='OBJECT')
    hdata = np.load(ROOT + "/tools/velora/platform_height.npy")
    him = bpy.data.images.new("platform_height", hdata.shape[1], hdata.shape[0], alpha=False)
    him.colorspace_settings.name = 'Non-Color' 
    px = np.zeros((hdata.shape[0], hdata.shape[1], 4), dtype=np.float32)
    px[:, :, 0] = px[:, :, 1] = px[:, :, 2] = hdata
    px[:, :, 3] = 1.0
    him.pixels = px.flatten().tolist()
    tex = bpy.data.textures.new("HeightTex", 'IMAGE')
    tex.image = him
    disp = high.modifiers.new("Displace", 'DISPLACE')
    disp.texture = tex
    disp.strength = 0.10
    disp.mid_level = 0.55
    disp.texture_coords = 'UV'
    uvh = high.data.uv_layers.active
    for loop in high.data.loops:
        v = high.data.vertices[loop.vertex_index].co
        uvh.data[loop.index].uv = ((v.x + 16) / 32, (v.y + 16) / 32)
    if skip_bakes:
        print("SKIP platform bake (mapas ja existem)")
    else:
        apply_mods(high)
        nrm_im = bake_image("platform_top_normal_baked", 2048)
        do_bake(top, [high], 'NORMAL', nrm_im, margin=10, extrusion=0.08)
        save_baked(nrm_im, "platform_top_normal.png")
        ao_im = bake_image("platform_top_ao_baked", 2048)
        bake_ao_self(high, ao_im, margin=10)
        rg_im = bpy.data.images.load(TEX + "platform_top_orm.png")
        rg_im.colorspace_settings.name = 'Non-Color'
        recompose_orm(ao_im, rg_im, "platform_top_orm", rough_channel=1)
    # recarrega material do topo com os mapas baked
    top.data.materials.clear()
    top.data.materials.append(make_pbr("M_PlataformaTopoBaked", "platform_top", normal_strength=1.25,
                                       emissive_tex="platform_top_emissive.png", emission_strength=2.4))
    delete([high])
    objs.append(top)
    export_glb(objs, "platform.glb")
    delete(objs)

# ---------------------------------------------------------------- piso inferior + escombros
def rubble_piece(kind, s):
    if kind == 0:  # bloco chanfrado com jitter
        o = box("Bloco", (s, s * random.uniform(0.6, 1.2), s * 0.55), (0, 0, 0), MAT_STONE, bev=0.04)
        for v in o.data.vertices:
            v.co.x += random.uniform(-0.05, 0.05)
            v.co.y += random.uniform(-0.05, 0.05)
        return [o]
    if kind == 1:  # laje quebrada inclinada
        o = box("Laje", (s * 1.5, s * 1.1, s * 0.16), (0, 0, 0), MAT_STONE_D, bev=0.02)
        return [o]
    if kind == 2:  # tambor de coluna
        o = cyl("Tambor", s * 0.42, s * 0.8, (0, 0, 0), MAT_STONE, verts=14, flutes=12)
        return [o]
    if kind == 3:  # bloco com cristal embutido
        o = box("BlocoCristal", (s, s * 0.9, s * 0.6), (0, 0, 0), MAT_STONE_D, bev=0.04)
        c = cone("CristalInc", s * 0.16, 0.0, s * 0.5, (s * 0.2, 0, s * 0.3), MAT_CRYSTAL, verts=6)
        shade(c, False)
        return [o, c]
    # canto quebrado em L
    a = box("CantoA", (s * 1.2, s * 0.5, s * 0.5), (0, 0, 0), MAT_STONE, bev=0.03)
    b = box("CantoB", (s * 0.5, s * 1.1, s * 0.5), (s * 0.35, s * 0.3, 0), MAT_STONE, bev=0.03)
    return [a, b]

def build_lower_floor():
    objs = []
    floor = cyl("PisoInferior", 38.0, 0.5, (0, 0, -2.75), MAT_FLOOR, verts=64)
    cube_project(floor, 7.0)
    objs.append(floor)
    avoid = [(19.5, 19.5), (-19.5, 19.5), (-19.5, -19.5), (19.5, -19.5),
             (20.5, 0), (-20.5, 0), (0, 20.5), (0, -20.5)]
    rubble = []
    placed = 0
    while placed < 110:
        a = random.uniform(0, math.tau)
        r = random.uniform(18.0, 36.5)
        x, y = math.cos(a) * r, math.sin(a) * r
        if abs(x) < 17.6 and abs(y) < 17.6:
            continue
        if any(math.hypot(x - ax, y - ay) < 3.4 for ax, ay in avoid):
            continue
        s = random.uniform(0.35, 1.5)
        pieces = rubble_piece(placed % 5, s)
        yaw = random.uniform(0, math.tau)
        tilt = random.uniform(-0.14, 0.14)
        for o in pieces:
            o.location = (x + o.location.x, y + o.location.y, -2.5 + s * 0.16 + o.location.z)
            o.rotation_euler = (tilt, random.uniform(-0.1, 0.1), yaw)
            bpy.context.view_layer.objects.active = o
            o.select_set(True)
            bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
            o.select_set(False)
            rubble.append(o)
        placed += 1
    joined = join_objs(rubble, "Escombros")
    cube_project(joined, 4.0)
    objs.append(joined)
    export_glb(objs, "lower_floor.glb")
    delete(objs)

# ---------------------------------------------------------------- arquibancadas
def build_stands():
    stone = []
    dark = []
    # parapeito frontal com balaustres
    stone.append(box("ParapeitoBase", (19.5, 0.5, 0.5), (0, 0.25, 0.25), MAT_STONE, bev=0.02))
    stone.append(box("ParapeitoTopo", (19.5, 0.42, 0.14), (0, 0.25, 1.08), MAT_STONE_D, bev=0.02))
    for i in range(21):
        x = -9.0 + i * 0.9
        stone.append(box("Balaustre", (0.16, 0.16, 0.6), (x, 0.25, 0.78), MAT_STONE))
    # tier inferior: 5 fileiras (assento + espelho), escadas nas laterais
    for i in range(5):
        z = 0.55 + i * 0.62
        y = 1.15 + i * 1.05
        stone.append(box(f"Assento{i}", (15.9, 1.05, 0.22), (0, y, z), MAT_STONE, bev=0.02))
        stone.append(box(f"Espelho{i}", (15.9, 0.18, 0.62), (0, y + 0.45, z - 0.2), MAT_STONE_D))
        for s in (-1, 1):
            stone.append(box(f"Escada{i}", (1.8, 1.05, 0.62), (s * 8.85, y, z - 0.2), MAT_STONE_D))
    # passeio
    stone.append(box("Passeio", (19.5, 1.6, 0.3), (0, 6.9, 3.55), MAT_STONE, bev=0.02))
    # tier superior: 4 fileiras
    for i in range(4):
        z = 4.05 + i * 0.62
        y = 8.2 + i * 1.05
        stone.append(box(f"AssentoSup{i}", (15.9, 1.05, 0.22), (0, y, z), MAT_STONE, bev=0.02))
        stone.append(box(f"EspelhoSup{i}", (15.9, 0.18, 0.62), (0, y + 0.45, z - 0.2), MAT_STONE_D))
        for s in (-1, 1):
            stone.append(box(f"EscadaSup{i}", (1.8, 1.05, 0.62), (s * 8.85, y, z - 0.2), MAT_STONE_D))
    # parede do fundo com 3 arcos
    wall_y = 12.6
    stone.append(box("ParedeBase", (19.5, 0.9, 2.2), (0, wall_y, 5.6), MAT_STONE, bev=0.02))
    for ax in (-6.4, 0.0, 6.4):
        a = arch("ArcoFundo", 3.4, 4.6, 0.9, (ax, wall_y, 6.6), MAT_STONE)
        stone.append(a)
        dark.append(box("NichoEscuro", (2.6, 0.25, 3.6), (ax, wall_y + 0.55, 8.3), MAT_DARK))
    stone.append(box("CornijaParede", (19.9, 1.1, 0.4), (0, wall_y, 11.4), MAT_STONE_D, bev=0.03))
    # arcada superior: 5 arcos pequenos
    for i in range(5):
        ax = -7.6 + i * 3.8
        a = arch("ArcoSup", 2.4, 2.6, 0.7, (ax, wall_y, 11.6), MAT_STONE)
        stone.append(a)
        dark.append(box("NichoSup", (1.7, 0.2, 1.9), (ax, wall_y + 0.45, 12.6), MAT_DARK))
    stone.append(box("CornijaTopo", (19.9, 1.0, 0.35), (0, wall_y, 14.4), MAT_STONE_D, bev=0.03))
    # torres laterais com capitel e cristal
    for px in (-10.1, 10.1):
        stone.append(box("Torre", (2.0, 2.4, 13.6), (px, wall_y, 6.8), MAT_STONE, bev=0.03))
        stone.append(box("TorreCornija", (2.4, 2.8, 0.4), (px, wall_y, 13.8), MAT_STONE_D, bev=0.02))
        stone.append(cone("TopoTorre", 1.7, 0.12, 2.0, (px, wall_y, 15.0), MAT_STONE_D, verts=4))
        cl = crystal_cluster("CristalTorre", 0.55)
        cl.location = (px, wall_y, 15.9)
        stone.append(cl)
    joined = join_objs(stone, "Arquibancada")
    cube_project(joined, 4.0)
    dark_joined = join_objs(dark, "NichosEscuros")
    export_glb([joined, dark_joined], "stands.glb")
    delete([joined, dark_joined])

# ---------------------------------------------------------------- estandarte
def build_banner():
    objs = []
    objs.append(cyl("Mastro", 0.06, 4.6, (0, 0, 2.3), MAT_WOOD, verts=10))
    objs.append(cyl("Travessa", 0.05, 1.9, (0, 0, 4.35), MAT_WOOD, verts=8, rot=(0, math.pi / 2, 0)))
    objs.append(sphere("Remate", 0.09, (0, 0, 4.68), MAT_METAL))
    for s in (-1, 1):
        objs.append(sphere("PontaTravessa", 0.06, (s * 0.95, 0, 4.35), MAT_METAL))
    bpy.ops.mesh.primitive_plane_add(size=1, location=(0, 0, 3.2), rotation=(math.pi / 2, 0, 0))
    cloth = bpy.context.active_object
    cloth.name = "Pano"
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    cloth.scale = (1.6, 1.0, 2.3)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    bpy.context.view_layer.objects.active = cloth
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.subdivide(number_cuts=10)
    bpy.ops.object.mode_set(mode='OBJECT')
    uv = cloth.data.uv_layers.active
    xs = [v.co.x for v in cloth.data.vertices]
    zs = [v.co.z for v in cloth.data.vertices]
    x0, x1, z0, z1 = min(xs), max(xs), min(zs), max(zs)
    for loop in cloth.data.loops:
        v = cloth.data.vertices[loop.vertex_index].co
        uv.data[loop.index].uv = ((v.x - x0) / (x1 - x0), (v.z - z0) / (z1 - z0))
    cloth.data.materials.append(make_pbr("M_Estandarte", albedo_color=(0.4, 0.08, 0.12, 1), roughness=0.95, double_sided=True))
    objs.append(cloth)
    for o in objs:
        o.location.z -= 4.35
    export_glb(objs, "banner.glb")
    delete(objs)

# ---------------------------------------------------------------- pilares quebrados
def build_pillar(variant):
    objs = []
    objs.append(box("BasePilar", (1.8, 1.8, 0.45), (0, 0, 0.22), MAT_STONE, bev=0.03))
    objs.append(box("BasePilar2", (1.5, 1.5, 0.3), (0, 0, 0.6), MAT_STONE_D, bev=0.02))
    h = 3.0 if variant == 0 else 1.7
    col = cyl("Coluna", 0.52, h, (0, 0, 0.75 + h / 2), MAT_STONE, verts=20, flutes=12)
    # topo quebrado: vertices do anel superior com z aleatorio
    top_z = 0.75 + h
    for v in col.data.vertices:
        if v.co.z > top_z - 0.01:
            v.co.z -= random.uniform(0.0, 0.45)
    objs.append(col)
    if variant == 0:
        objs.append(box("Capitel", (1.45, 1.45, 0.38), (0, 0, top_z + 0.1), MAT_STONE_D, bev=0.03))
        objs.append(cyl("SegmentoCaido", 0.52, 1.9, (1.8, 0.7, 0.52), MAT_STONE, verts=20, rot=(math.pi / 2 - 0.16, 0, 0.5), flutes=12))
    else:
        objs.append(box("CapitelCaido", (1.45, 1.45, 0.38), (1.6, -0.8, 0.2), MAT_STONE_D, rot=(0.3, 0.1, 0.7), bev=0.03))
        objs.append(cyl("Tambor1", 0.52, 0.7, (1.3, 0.9, 0.35), MAT_STONE, verts=20, flutes=12))
        objs.append(cyl("Tambor2", 0.52, 0.55, (-1.4, 0.6, 0.28), MAT_STONE, verts=20, rot=(0.2, 0, 0.4), flutes=12))
    for o in objs:
        cube_project(o, 4.0)
    export_glb(objs, "pillar_broken.glb" if variant == 0 else "pillar_broken2.glb")
    delete(objs)

# ---------------------------------------------------------------- ilha flutuante
def build_island():
    objs = []
    layers = [(2.5, 1.6, -0.8), (1.9, 1.8, -2.2), (1.1, 2.0, -3.8)]
    for i, (r, h, z) in enumerate(layers):
        rock = cone(f"Rocha{i}", r, r * 0.45, h, (0, 0, z), MAT_STONE_D, verts=9, rot=(math.pi, 0, i * 0.4))
        for v in rock.data.vertices:
            v.co.x += random.uniform(-0.18, 0.18)
            v.co.y += random.uniform(-0.18, 0.18)
            v.co.z += random.uniform(-0.12, 0.12)
        shade(rock, False)
        objs.append(rock)
    objs.append(cyl("TopoIlha", 2.55, 0.35, (0, 0, 0.17), MAT_STONE, verts=11))
    # ruina: arco pequeno no topo
    a = arch("ArcoIlha", 1.6, 2.2, 0.4, (-0.7, 0.3, 0.35), MAT_STONE, rot_z=0.5)
    objs.append(a)
    cl = crystal_cluster("CristalIlha", 0.7)
    cl.location = (0.9, -0.4, 0.3)
    objs.append(cl)
    # fragmentos pendentes
    for (x, y, z, s) in [(0.8, 0.6, -4.6, 0.5), (-0.7, -0.5, -5.2, 0.35), (0.1, 0.9, -5.8, 0.28)]:
        f = cone("Fragmento", s, 0.0, s * 2.2, (x, y, z), MAT_STONE_D, verts=6, rot=(math.pi, 0, 0))
        shade(f, False)
        objs.append(f)
    joined = join_objs(objs, "Ilha")
    cube_project(joined, 4.0)
    export_glb([joined], "island.glb")
    delete([joined])

# ---------------------------------------------------------------- anel quebrado
def build_ring():
    objs = []
    ring = torus("Anel", 9.0, 0.55, (0, 0, 0), MAT_STONE_D, major_seg=64, minor_seg=10)
    bm = bmesh.new()
    bm.from_mesh(ring.data)
    faces = []
    for f in bm.faces:
        c = f.calc_center_median()
        ang = math.degrees(math.atan2(c.y, c.x)) % 360
        if 205 < ang < 335:
            faces.append(f)
    bmesh.ops.delete(bm, geom=faces, context='FACES_ONLY')
    bm.to_mesh(ring.data)
    bm.free()
    objs.append(ring)
    light = torus("AnelLuz", 9.0, 0.15, (0, 0, 0), MAT_RIM, major_seg=64, minor_seg=6)
    bm = bmesh.new()
    bm.from_mesh(light.data)
    faces = []
    for f in bm.faces:
        c = f.calc_center_median()
        ang = math.degrees(math.atan2(c.y, c.x)) % 360
        if 205 < ang < 335:
            faces.append(f)
    bmesh.ops.delete(bm, geom=faces, context='FACES_ONLY')
    bm.to_mesh(light.data)
    bm.free()
    objs.append(light)
    # placas ao longo do arco + cristais pendentes nas pontas
    for i in range(11):
        a = math.radians(335 + i * 23)
        if a > math.radians(205 + 360):
            continue
        x, y = math.cos(a) * 9.0, math.sin(a) * 9.0
        p = box("PlacaAnel", (1.7, 0.9, 0.35), (x, y, 0.45), MAT_STONE, rot=(0, 0, a + math.pi / 2), bev=0.03)
        objs.append(p)
    for a_deg in (212, 328):
        a = math.radians(a_deg)
        x, y = math.cos(a) * 9.0, math.sin(a) * 9.0
        c = cone("CristalAnel", 0.4, 0.0, 1.6, (x, y, -1.0), MAT_CRYSTAL, verts=6, rot=(math.pi, 0, 0))
        shade(c, False)
        objs.append(c)
    for o in objs:
        if "Anel" in o.name and "Luz" not in o.name:
            cube_project(o, 4.0)
    export_glb(objs, "ring_broken.glb")
    delete(objs)

# ---------------------------------------------------------------- pedestal do refugio (bake)
def build_refuge_pedestal():
    objs = []
    objs.append(box("Base1", (4.4, 4.4, 0.4), (0, 0, 0.2), MAT_STONE_D, bev=0.03))
    objs.append(box("Base2", (3.8, 3.8, 0.35), (0, 0, 0.57), MAT_STONE, bev=0.03))
    objs.append(cyl("Fuste", 1.55, 2.2, (0, 0, 1.85), MAT_STONE, verts=24, flutes=16))
    objs.append(torus("ColarBaixo", 1.62, 0.10, (0, 0, 0.82), MAT_STONE_D, major_seg=32, minor_seg=8))
    objs.append(torus("ColarAlto", 1.62, 0.10, (0, 0, 2.88), MAT_STONE_D, major_seg=32, minor_seg=8))
    objs.append(box("Capitel", (3.5, 3.5, 0.5), (0, 0, 3.25), MAT_STONE, bev=0.04))
    objs.append(torus("AroTopo", 1.78, 0.07, (0, 0, 3.47), MAT_RIM, major_seg=36, minor_seg=6))
    # incrustacoes de cristal nas laterais
    for a_deg in (45, 135, 225, 315):
        a = math.radians(a_deg)
        c = cone("CristalLateral", 0.16, 0.0, 0.55, (math.cos(a) * 1.62, math.sin(a) * 1.62, 1.85),
                 MAT_CRYSTAL, verts=6, rot=(math.pi / 2 * math.sin(a), -math.pi / 2 * math.cos(a), 0))
        shade(c, False)
        objs.append(c)
    low = join_objs(objs, "Pedestal")
    # UV unico + bake de AO/normal/cor a partir de high com deslocamento
    bpy.context.view_layer.objects.active = low
    low.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.02)
    bpy.ops.object.mode_set(mode='OBJECT')
    low.select_set(False)
    high = low.copy()
    high.data = low.data.copy()
    high.name = "PedestalHigh"
    bpy.context.collection.objects.link(high)
    sub = high.modifiers.new("Sub", 'SUBSURF')
    sub.levels = 1
    tex = bpy.data.textures.new("PedestalNoise", 'CLOUDS')
    tex.noise_scale = 0.35
    disp = high.modifiers.new("Disp", 'DISPLACE')
    disp.texture = tex
    disp.strength = 0.03
    disp.texture_coords = 'OBJECT'
    if os.environ.get("VELORA_SKIP_BAKES") == "1":
        print("SKIP pedestal bake (mapas ja existem)")
        low.data.materials.clear()
        low.data.materials.append(make_pbr("M_Pedestal", "pedestal", normal_strength=1.05))
        delete([high])
        extra = []
        extra.append(torus("AroTopo2", 1.78, 0.07, (0, 0, 3.47), MAT_RIM, major_seg=36, minor_seg=6))
        for a_deg in (45, 135, 225, 315):
            a = math.radians(a_deg)
            c = cone("CristalLateral2", 0.16, 0.0, 0.55, (math.cos(a) * 1.62, math.sin(a) * 1.62, 1.85),
                     MAT_CRYSTAL, verts=6, rot=(math.pi / 2 * math.sin(a), -math.pi / 2 * math.cos(a), 0))
            shade(c, False)
            extra.append(c)
        export_glb([low] + extra, "refuge_pedestal.glb")
        delete([low] + extra)
        return
    apply_mods(high)
    high.data.materials.clear()
    high.data.materials.append(make_pbr("M_PedestalHigh", "statue_stone"))
    bc_im = bake_image("pedestal_albedo", 512, 'sRGB')
    scene.render.bake.use_pass_direct = False
    scene.render.bake.use_pass_indirect = False
    scene.render.bake.use_pass_color = True
    do_bake(low, [high], 'DIFFUSE', bc_im, margin=6, extrusion=0.04)
    save_baked(bc_im, "pedestal_albedo.png")
    nrm_im = bake_image("pedestal_normal", 512)
    do_bake(low, [high], 'NORMAL', nrm_im, margin=6, extrusion=0.04)
    save_baked(nrm_im, "pedestal_normal.png")
    ao_im = bake_image("pedestal_ao", 512)
    bake_ao_self(high, ao_im, margin=6)
    rg_im = bake_image("pedestal_rough", 512)
    do_bake(low, [high], 'ROUGHNESS', rg_im, margin=6, extrusion=0.04)
    recompose_orm(ao_im, rg_im, "pedestal_orm")
    low.data.materials.clear()
    low.data.materials.append(make_pbr("M_Pedestal", "pedestal", normal_strength=1.05))
    # reaplica materiais emissivos nas superficies de cristal/aro: o bake uniu tudo;
    # separa por nome de material original nao e possivel pos-join: mantem pedra baked
    # e adiciona aro/cristais como objetos separados por cima.
    delete([high])
    extra = []
    extra.append(torus("AroTopo2", 1.78, 0.07, (0, 0, 3.47), MAT_RIM, major_seg=36, minor_seg=6))
    for a_deg in (45, 135, 225, 315):
        a = math.radians(a_deg)
        c = cone("CristalLateral2", 0.16, 0.0, 0.55, (math.cos(a) * 1.62, math.sin(a) * 1.62, 1.85),
                 MAT_CRYSTAL, verts=6, rot=(math.pi / 2 * math.sin(a), -math.pi / 2 * math.cos(a), 0))
        shade(c, False)
        extra.append(c)
    export_glb([low] + extra, "refuge_pedestal.glb")
    delete([low] + extra)

# ---------------------------------------------------------------- espectador (crowd)
def build_spectator():
    body_parts = []
    body_parts.append(box("Torso", (0.36, 0.24, 0.52), (0, 0, 0.62), None, bev=0.05))
    body_parts.append(box("Ombros", (0.44, 0.26, 0.18), (0, 0, 0.90), None, bev=0.05))
    body_parts.append(box("Saia", (0.40, 0.28, 0.30), (0, 0, 0.22), None, bev=0.04))
    body = join_objs(body_parts, "SpectatorBody")
    body.data.materials.append(make_pbr("M_PublicoCorpo", albedo_color=(0.8, 0.8, 0.8, 1), roughness=0.95))
    export_glb([body], "spectator_body.glb")
    delete([body])
    head = sphere("SpectatorHead", 0.115, (0, 0, 1.12), None, segs=10, rings=7)
    head.data.materials.append(make_pbr("M_PublicoCabeca", albedo_color=(0.85, 0.72, 0.6, 1), roughness=0.9))
    export_glb([head], "spectator_head.glb")
    delete([head])

# ---------------------------------------------------------------- pecas Sculta
def import_sculta(filename, out_name, mat_map, bake_statue=False):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=SCULTA + filename)
    objs = [o for o in bpy.data.objects if o not in before and o.type == 'MESH']
    for o in objs:
        if o.data.users > 1:
            o.data = o.data.copy()
        bpy.ops.object.select_all(action='DESELECT')
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        o.select_set(False)
        key = o.name.lower()
        mat = MAT_STONE
        for k, m in mat_map.items():
            if k in key:
                mat = m
        o.data.materials.clear()
        o.data.materials.append(mat)
    if bake_statue:
        statue = None
        for o in objs:
            if "statue" in o.name.lower():
                statue = o
        if statue:
            bake_statue_maps(statue, out_name.replace(".glb", ""))
    for o in objs:
        if "crystal" not in o.name.lower():
            cube_project(o, 3.0) if not bake_statue or "statue" not in o.name.lower() else None
    export_glb(objs, out_name)
    delete(objs)

def bake_statue_maps(statue, prefix):
    # UV unico no low
    bpy.context.view_layer.objects.active = statue
    statue.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.015)
    bpy.ops.object.mode_set(mode='OBJECT')
    statue.select_set(False)
    # high: subsurf + deslocamento com o height-field da pedra fina
    high = statue.copy()
    high.data = statue.data.copy()
    high.name = "StatueHigh"
    bpy.context.collection.objects.link(high)
    sub = high.modifiers.new("Sub", 'SUBSURF')
    sub.levels = 1
    hdata = np.load(ROOT + "/tools/velora/statue_height.npy")
    him = bpy.data.images.new("statue_height", hdata.shape[1], hdata.shape[0], alpha=False)
    him.colorspace_settings.name = 'Non-Color' 
    px = np.zeros((hdata.shape[0], hdata.shape[1], 4), dtype=np.float32)
    px[:, :, 0] = px[:, :, 1] = px[:, :, 2] = hdata
    px[:, :, 3] = 1.0
    him.pixels = px.flatten().tolist()
    tex = bpy.data.textures.new("StatueHeight", 'IMAGE')
    tex.image = him
    disp = high.modifiers.new("Disp", 'DISPLACE')
    disp.texture = tex
    disp.strength = 0.025
    disp.mid_level = 0.55
    disp.texture_coords = 'UV'
    apply_mods(high)
    # material do high: pedra fina via UV (mesmo layout aproximado)
    high.data.materials.clear()
    high.data.materials.append(make_pbr("M_EstatuaHigh", "statue_stone"))
    bc_im = bake_image(prefix + "_albedo", 1024, 'sRGB')
    scene.render.bake.use_pass_direct = False
    scene.render.bake.use_pass_indirect = False
    scene.render.bake.use_pass_color = True
    do_bake(statue, [high], 'DIFFUSE', bc_im, margin=8, extrusion=0.05)
    save_baked(bc_im, prefix + "_albedo.png")
    nrm_im = bake_image(prefix + "_normal", 1024)
    do_bake(statue, [high], 'NORMAL', nrm_im, margin=8, extrusion=0.05)
    save_baked(nrm_im, prefix + "_normal.png")
    ao_im = bake_image(prefix + "_ao", 1024)
    bake_ao_self(high, ao_im, margin=8)
    rg_im = bake_image(prefix + "_rough", 1024)
    do_bake(statue, [high], 'ROUGHNESS', rg_im, margin=8, extrusion=0.05)
    recompose_orm(ao_im, rg_im, prefix + "_orm")
    statue.data.materials.clear()
    statue.data.materials.append(make_pbr("M_EstatuaBaked", prefix, normal_strength=1.1))
    delete([high])

build_platform()
build_lower_floor()
build_stands()
build_banner()
build_pillar(0)
build_pillar(1)
build_island()
build_ring()
build_refuge_pedestal()
build_spectator()
import_sculta("statue.glb", "statue.glb",
              {"gem": MAT_CRYSTAL, "staff": MAT_WOOD, "collar": MAT_METAL,
               "face_shadow": MAT_SHADOW, "statue": MAT_STONE}, bake_statue=True)
import_sculta("statue_sword.glb", "statue_sword.glb",
              {"blade": MAT_METAL, "guard": MAT_METAL, "tip": MAT_METAL, "grip": MAT_WOOD,
               "pommel": MAT_CRYSTAL, "face_shadow": MAT_SHADOW, "statue": MAT_STONE}, bake_statue=True)
import_sculta("crystal.glb", "crystal.glb", {"crystal": MAT_CRYSTAL})
import_sculta("brazier.glb", "brazier.glb",
              {"coal": MAT_COAL, "band": MAT_METAL, "rivet": MAT_METAL, "handle": MAT_METAL, "brazier": MAT_STONE})

bpy.ops.wm.save_as_mainfile(filepath=ROOT + "/tools/velora/velora.blend")
print("VELORA BUILD V2 DONE")
