"""Armadura prototipo WayneTech NS-9 (diseño propio de BATMAN: GOTHAM 2012)
modelada y renderizada en Blender (Cycles) para la vitrina de la Batcueva.

    blender -b --factory-startup -P herramientas/blender_ns9.py -- salida.png

Genera un PNG RGBA de 1024 x 2048 (cámara ortográfica de frente, fondo
transparente); herramientas/traje_vitrina.py lo reduce a 512 x 1024 y
encaja la figura para la escala 1:1 del juego.

Todo es procedural: perfiles elípticos (cuerpo, piernas, brazos) con
subdivisión, placas de blindaje recortadas de esos perfiles con grosor y
biseles, casco con cresta y visor, insignia NS-9 en relieve, cinturón de oro
envejecido con bolsillos, guanteletes con tres cuchillas y capa con pliegues.
Luz: foco cenital, clave cálida arriba a la izquierda, contraluz gris acero
#8FB3C4 a la derecha y dorado #C9A24B a la izquierda.
"""
import math
import sys

import bmesh
import bpy
from mathutils import Vector

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "//ns9.png"

GOLD = (0.79, 0.635, 0.294)
STEEL = (0.56, 0.70, 0.77)


def srgb(c):
    return tuple((x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


def hexc(h):
    h = h.lstrip("#")
    return srgb(tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)))


# ================================================================== escena

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
col = scene.collection


def link(obj):
    col.objects.link(obj)
    return obj


# ================================================================== materiales

def principled(name, base, metallic=0.0, rough=0.5, coat=0.0, coat_rough=0.1, emission=None, strength=0.0,
               bump=None, bump_scale=300.0, bump_strength=0.15, rough_var=0.0, sheen=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = (*base, 1.0)
    p.inputs["Metallic"].default_value = metallic
    p.inputs["Roughness"].default_value = rough
    if "Coat Weight" in p.inputs:
        p.inputs["Coat Weight"].default_value = coat
        p.inputs["Coat Roughness"].default_value = coat_rough
    if sheen and "Sheen Weight" in p.inputs:
        p.inputs["Sheen Weight"].default_value = sheen
    if emission is not None:
        p.inputs["Emission Color"].default_value = (*emission, 1.0)
        p.inputs["Emission Strength"].default_value = strength
    tc = nt.nodes.new("ShaderNodeTexCoord")
    if rough_var > 0:
        nz = nt.nodes.new("ShaderNodeTexNoise")
        nz.inputs["Scale"].default_value = 40.0
        nt.links.new(tc.outputs["Object"], nz.inputs["Vector"])
        mr = nt.nodes.new("ShaderNodeMapRange")
        mr.inputs["To Min"].default_value = max(0.0, rough - rough_var)
        mr.inputs["To Max"].default_value = min(1.0, rough + rough_var)
        nt.links.new(nz.outputs["Fac"], mr.inputs["Value"])
        nt.links.new(mr.outputs["Result"], p.inputs["Roughness"])
    if bump:
        if bump == "weave":
            t1 = nt.nodes.new("ShaderNodeTexWave")
            t1.wave_type = "BANDS"
            t1.bands_direction = "DIAGONAL"
            t1.inputs["Scale"].default_value = bump_scale
            t2 = nt.nodes.new("ShaderNodeTexWave")
            t2.wave_type = "BANDS"
            t2.bands_direction = "DIAGONAL"
            t2.inputs["Scale"].default_value = bump_scale
            mp = nt.nodes.new("ShaderNodeMapping")
            mp.inputs["Rotation"].default_value[2] = math.radians(90)
            nt.links.new(tc.outputs["Object"], t1.inputs["Vector"])
            nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
            nt.links.new(mp.outputs["Vector"], t2.inputs["Vector"])
            mul = nt.nodes.new("ShaderNodeMath")
            mul.operation = "MULTIPLY"
            nt.links.new(t1.outputs["Fac"], mul.inputs[0])
            nt.links.new(t2.outputs["Fac"], mul.inputs[1])
            height = mul.outputs[0]
        else:
            nz2 = nt.nodes.new("ShaderNodeTexNoise")
            nz2.inputs["Scale"].default_value = bump_scale
            nz2.inputs["Detail"].default_value = 8.0
            nt.links.new(tc.outputs["Object"], nz2.inputs["Vector"])
            height = nz2.outputs["Fac"]
        bp = nt.nodes.new("ShaderNodeBump")
        bp.inputs["Strength"].default_value = bump_strength
        nt.links.new(height, bp.inputs["Height"])
        nt.links.new(bp.outputs["Normal"], p.inputs["Normal"])
    return m


M_KEVLAR = principled("kevlar", hexc("#0c0e11"), rough=0.58, bump="weave", bump_scale=260.0, bump_strength=0.3, sheen=0.04)
M_ARMOR = principled("grafito", hexc("#1d222a"), metallic=0.65, rough=0.34, coat=0.35, coat_rough=0.18,
                     bump="noise", bump_scale=60.0, bump_strength=0.04, rough_var=0.08)
M_ARMOR2 = principled("grafito_claro", hexc("#2a303a"), metallic=0.7, rough=0.3, coat=0.4, coat_rough=0.15,
                      bump="noise", bump_scale=60.0, bump_strength=0.04, rough_var=0.08)
M_GOLD = principled("oro_envejecido", srgb(GOLD), metallic=1.0, rough=0.3, bump="noise", bump_scale=120.0,
                    bump_strength=0.05, rough_var=0.1)
M_CAPE = principled("capa", hexc("#060709"), rough=0.82, sheen=0.15, bump="noise", bump_scale=180.0, bump_strength=0.05)
M_VISOR = principled("visor", hexc("#050608"), metallic=0.2, rough=0.06, coat=1.0, coat_rough=0.03)
M_LENS = principled("lentes", (1.0, 1.0, 1.0), rough=0.2, emission=(0.9, 0.96, 1.0), strength=14.0)
M_JAW = principled("maniqui", hexc("#2b2d31"), rough=0.78, bump="noise", bump_scale=90.0, bump_strength=0.03)
M_SOLE = principled("suela", hexc("#060708"), rough=0.8)


# ================================================================== geometría

def mesh_obj(name, bm, mat, smooth=True):
    me = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    for poly in me.polygons:
        poly.use_smooth = smooth
    ob = bpy.data.objects.new(name, me)
    me.materials.append(mat)
    return link(ob)


def add_mods(ob, subsurf=0, solid=0.0, bevel=0.0, bevel_seg=3, solid_offset=0.0):
    if subsurf:
        m = ob.modifiers.new("sub", "SUBSURF")
        m.levels = subsurf
        m.render_levels = subsurf
    if solid:
        m = ob.modifiers.new("solid", "SOLIDIFY")
        m.thickness = solid
        m.offset = solid_offset
        m.use_even_offset = True
    if bevel:
        m = ob.modifiers.new("bevel", "BEVEL")
        m.width = bevel
        m.segments = bevel_seg
        m.limit_method = "ANGLE"
        m.angle_limit = math.radians(35)
        m.harden_normals = False
    return ob


def interp(rings, z):
    """Anillo (cx, cy, rx, ry) del perfil a la altura z (perfil ordenado por z)."""
    rs = sorted(rings, key=lambda r: r[0])
    if z <= rs[0][0]:
        return rs[0][1:]
    for a, b in zip(rs, rs[1:]):
        if a[0] <= z <= b[0]:
            t = (z - a[0]) / (b[0] - a[0] + 1e-9)
            return tuple(a[i] + (b[i] - a[i]) * t for i in range(1, 5))
    return rs[-1][1:]


def loft(name, rings, mat, seg=48, a0=None, a1=None, cap=True, bulge=None):
    """Superficie de anillos elípticos (z, cx, cy, rx, ry). Cerrada si a0 es None;
    si no, parche entre los ángulos a0 y a1 (grados; -90 = de frente)."""
    bm = bmesh.new()
    closed = a0 is None
    if closed:
        angs = [2 * math.pi * i / seg for i in range(seg)]
    else:
        angs = [math.radians(a0 + (a1 - a0) * i / (seg - 1)) for i in range(seg)]
    rows = []
    for (z, cx, cy, rx, ry) in rings:
        row = []
        for a in angs:
            k = 1.0 + (bulge(z, a) if bulge else 0.0)
            row.append(bm.verts.new((cx + rx * k * math.cos(a), cy + ry * k * math.sin(a), z)))
        rows.append(row)
    n = len(angs)
    for r in range(len(rows) - 1):
        for i in range(n if closed else n - 1):
            j = (i + 1) % n
            bm.faces.new((rows[r][i], rows[r][j], rows[r + 1][j], rows[r + 1][i]))
    if closed and cap:
        bm.faces.new(rows[0][::-1])
        bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return mesh_obj(name, bm, mat)


def plate(name, profile, z0, z1, a0, a1, mat, scale=1.06, thick=0.012, bevel=0.004, rows=8, seg=24, bulge=None):
    rings = []
    for i in range(rows):
        z = z0 + (z1 - z0) * i / (rows - 1)
        cx, cy, rx, ry = interp(profile, z)
        rings.append((z, cx, cy, rx * scale, ry * scale))
    ob = loft(name, rings, mat, seg=seg, a0=a0, a1=a1, cap=False, bulge=bulge)
    return add_mods(ob, subsurf=1, solid=thick, bevel=bevel)


def ellipsoid(name, c, r, mat, subsurf=2, bevel=0.0):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=20, radius=1.0)
    for v in bm.verts:
        v.co = Vector((c[0] + v.co.x * r[0], c[1] + v.co.y * r[1], c[2] + v.co.z * r[2]))
    ob = mesh_obj(name, bm, mat)
    return add_mods(ob, subsurf=subsurf, bevel=bevel)


def shell(name, c, r, mat, plane_co, plane_no, thick=0.008, bevel=0.003):
    """Casquete de elipsoide cortado por un plano (se conserva el lado de la normal)."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=48, v_segments=32, radius=1.0)
    for v in bm.verts:
        v.co = Vector((c[0] + v.co.x * r[0], c[1] + v.co.y * r[1], c[2] + v.co.z * r[2]))
    no = Vector(plane_no).normalized()
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=Vector(plane_co), plane_no=no, clear_inner=True)
    ob = mesh_obj(name, bm, mat)
    return add_mods(ob, solid=thick, bevel=bevel)


def box(name, c, size, mat, rot_z=0.0, bevel=0.004):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    ob = mesh_obj(name, bm, mat, smooth=False)
    ob.location = c
    ob.rotation_euler[2] = rot_z
    return add_mods(ob, bevel=bevel, bevel_seg=3)


def prism(name, pts_xz, y, depth, mat, bevel=0.002):
    """Polígono en el plano XZ (de frente) extruido hacia la cámara (-Y)."""
    bm = bmesh.new()
    vs = [bm.verts.new((x, y, z)) for x, z in pts_xz]
    f = bm.faces.new(vs)
    ext = bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in [e for e in ext["geom"] if isinstance(e, bmesh.types.BMVert)]:
        v.co.y -= depth
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = mesh_obj(name, bm, mat, smooth=False)
    return add_mods(ob, bevel=bevel, bevel_seg=2)


# ------------------------------------------------------------------ perfiles
TORSO = [(0.86, 0, 0.0, 0.145, 0.095), (0.92, 0, 0.0, 0.158, 0.102), (1.00, 0, 0.0, 0.162, 0.104), (1.08, 0, 0.0, 0.148, 0.097),
         (1.18, 0, 0.0, 0.162, 0.106), (1.28, 0, 0.0, 0.19, 0.12), (1.38, 0, 0.0, 0.206, 0.126), (1.46, 0, 0.0, 0.206, 0.116),
         (1.52, 0, 0.0, 0.17, 0.1), (1.56, 0, 0.0, 0.085, 0.072), (1.66, 0, -0.005, 0.06, 0.06)]


def leg_profile(s):
    return [(0.98, s * 0.085, 0, 0.092, 0.092), (0.86, s * 0.09, 0, 0.09, 0.09), (0.70, s * 0.09, 0, 0.073, 0.077),
            (0.56, s * 0.088, 0, 0.058, 0.062), (0.48, s * 0.087, -0.004, 0.06, 0.064), (0.36, s * 0.086, 0, 0.055, 0.058),
            (0.14, s * 0.085, 0, 0.042, 0.045), (0.10, s * 0.085, 0, 0.042, 0.045)]


def arm_profile(s):
    return [(1.50, s * 0.2, 0, 0.066, 0.066), (1.42, s * 0.232, 0, 0.061, 0.061), (1.30, s * 0.248, 0, 0.053, 0.055),
            (1.18, s * 0.258, 0, 0.046, 0.048), (1.10, s * 0.264, -0.004, 0.046, 0.046), (0.98, s * 0.272, -0.006, 0.038, 0.036),
            (0.90, s * 0.276, -0.006, 0.033, 0.03)]


# ------------------------------------------------------------------ cuerpo (Kevlar)
add_mods(loft("torso", TORSO, M_KEVLAR, seg=48), subsurf=2)
for s in (-1, 1):
    add_mods(loft("pierna%d" % s, leg_profile(s), M_KEVLAR, seg=32), subsurf=2)
    add_mods(loft("brazo%d" % s, arm_profile(s), M_KEVLAR, seg=32), subsurf=2)

# ------------------------------------------------------------------ peto segmentado
for s in (-1, 1):
    a0, a1 = (-172, -96) if s < 0 else (-84, -8)
    plate("pectoral%d" % s, TORSO, 1.28, 1.49, a0, a1, M_ARMOR, scale=1.07, thick=0.014, bevel=0.005)
    for k in range(3):
        z0 = 1.05 + k * 0.072
        b0, b1 = (-128, -94) if s < 0 else (-86, -52)
        plate("abdomen%d_%d" % (s, k), TORSO, z0, z0 + 0.062, b0, b1, M_ARMOR, scale=1.06, thick=0.011, bevel=0.004, rows=4, seg=10)
    c0, c1 = (-158, -132) if s < 0 else (-48, -22)
    plate("costado%d" % s, TORSO, 1.06, 1.25, c0, c1, M_ARMOR2, scale=1.05, thick=0.01, bevel=0.004, rows=6, seg=8)
# gola
plate("gola", TORSO, 1.5, 1.6, -170, -10, M_ARMOR2, scale=1.12, thick=0.012, bevel=0.004, rows=5, seg=24)

# ------------------------------------------------------------------ insignia NS-9 (galones)
yc = -0.155
for k, (w, zt) in enumerate(((0.1, 1.445), (0.074, 1.414), (0.048, 1.383))):
    t = 0.016
    zb = zt - 0.05 + k * 0.006
    pts = [(-w, zt), (-w + t, zt), (0.0, zb + t * 1.35), (w - t, zt), (w, zt), (0.0, zb)]
    prism("galon%d" % k, pts, yc, 0.008, M_ARMOR2, bevel=0.0022)
    out = [(x * 1.12, zb + (z - zb) * 1.1 - 0.004) for x, z in pts]
    prism("galon_oro%d" % k, out, yc + 0.004, 0.005, M_GOLD, bevel=0.0012)
prism("rombo", [(0, 1.468), (0.013, 1.482), (0, 1.496), (-0.013, 1.482)], yc, 0.009, M_GOLD, bevel=0.0018)

# ------------------------------------------------------------------ cinturón
belt_rings = []
for i in range(4):
    z = 0.962 + 0.05 * i / 3
    cx, cy, rx, ry = interp(TORSO, z)
    belt_rings.append((z, cx, cy, rx * 1.1, ry * 1.12))
add_mods(loft("cinturon", belt_rings, M_GOLD, seg=64, cap=False), solid=0.008, bevel=0.002)
for i, ang in enumerate((-152, -134, -116, -64, -46, -28)):
    a = math.radians(ang)
    cx, cy, rx, ry = interp(TORSO, 0.985)
    p = Vector((rx * 1.2 * math.cos(a), ry * 1.25 * math.sin(a), 0.975))
    box("bolsillo%d" % i, p, (0.026, 0.02, 0.05), M_GOLD, rot_z=a + math.pi / 2, bevel=0.005)
    box("broche%d" % i, p + Vector((0, 0, 0.012)) + Vector((math.cos(a), math.sin(a), 0)) * 0.011, (0.012, 0.004, 0.008),
        M_ARMOR2, rot_z=a + math.pi / 2, bevel=0.0015)
cx, cy, rx, ry = interp(TORSO, 0.985)
box("hebilla", (0, -ry * 1.12 - 0.012, 0.988), (0.056, 0.014, 0.05), M_GOLD, bevel=0.005)
box("hebilla_centro", (0, -ry * 1.12 - 0.02, 0.988), (0.03, 0.006, 0.028), M_ARMOR, bevel=0.003)
plate("pelvis", TORSO, 0.86, 0.955, -150, -30, M_ARMOR, scale=1.07, thick=0.01, bevel=0.004, rows=5, seg=16)

# ------------------------------------------------------------------ piernas: muslos, rodillas, botas
for s in (-1, 1):
    lp = leg_profile(s)
    plate("muslo%d" % s, lp, 0.72, 0.9, -150, -30, M_ARMOR, scale=1.08, thick=0.012, bevel=0.004, rows=6, seg=16)
    ellipsoid("rodilla%d" % s, (s * 0.088, -0.066, 0.54), (0.05, 0.032, 0.062), M_ARMOR2, subsurf=1, bevel=0.0)
    ellipsoid("rotula%d" % s, (s * 0.088, -0.092, 0.545), (0.028, 0.014, 0.034), M_ARMOR, subsurf=1)
    boot = [(0.03, s * 0.085, -0.01, 0.055, 0.07), (0.12, s * 0.085, 0, 0.05, 0.056), (0.3, s * 0.086, 0, 0.058, 0.06),
            (0.42, s * 0.087, 0, 0.064, 0.066)]
    add_mods(loft("bota%d" % s, boot, M_ARMOR, seg=32), subsurf=2)
    plate("espinillera%d" % s, boot, 0.16, 0.41, -140, -40, M_ARMOR2, scale=1.08, thick=0.01, bevel=0.004, rows=6, seg=12)
    box("pie%d" % s, (s * 0.088, -0.06, 0.04), (0.05, 0.11, 0.04), M_ARMOR, bevel=0.018)
    box("suela%d" % s, (s * 0.088, -0.055, 0.008), (0.054, 0.12, 0.008), M_SOLE, bevel=0.003)
    for k, z in enumerate((0.09, 0.15)):
        strap = [(z, s * 0.086, -0.005, 0.058, 0.066), (z + 0.018, s * 0.086, -0.005, 0.058, 0.066)]
        add_mods(loft("correa%d_%d" % (s, k), strap, M_ARMOR2, seg=32, cap=False), solid=0.006, bevel=0.0015)
        ellipsoid("hebilla_bota%d_%d" % (s, k), (s * 0.13, -0.045, z + 0.009), (0.008, 0.005, 0.007), M_GOLD, subsurf=1)

# ------------------------------------------------------------------ brazos: hombreras, bíceps, guanteletes, puños
for s in (-1, 1):
    ap = arm_profile(s)
    shell("hombrera%d" % s, (s * 0.218, 0.0, 1.462), (0.1, 0.09, 0.085), M_ARMOR, (s * 0.218, 0, 1.44), (s * 0.45, 0, 1.0),
          thick=0.012, bevel=0.004)
    shell("hombrera_b%d" % s, (s * 0.238, 0.0, 1.43), (0.092, 0.084, 0.072), M_ARMOR2, (s * 0.238, 0, 1.40), (s * 0.7, 0, 1.0),
          thick=0.01, bevel=0.004)
    b0, b1 = (-200, -95) if s < 0 else (-85, 20)
    plate("biceps%d" % s, ap, 1.24, 1.38, b0, b1, M_ARMOR, scale=1.1, thick=0.01, bevel=0.004, rows=5, seg=14)
    g_rings = []
    for i in range(6):
        z = 0.925 + 0.17 * i / 5
        cx, cy, rx, ry = interp(ap, z)
        flare = 1.18 + 0.14 * (i / 5) ** 2
        g_rings.append((z, cx, cy, rx * flare, ry * flare))
    add_mods(loft("guantelete%d" % s, g_rings, M_ARMOR, seg=32, cap=False), subsurf=1, solid=0.01, bevel=0.003)
    for k in range(3):
        z = 0.955 + k * 0.042
        cx, cy, rx, ry = interp(ap, z)
        x0 = cx + s * rx * 1.2
        fin = [(x0, z), (x0 + s * 0.052, z + 0.012), (x0, z + 0.036)]
        if s < 0:
            fin = fin[::-1]
        prism("cuchilla%d_%d" % (s, k), fin, cy + 0.004, 0.008, M_ARMOR2, bevel=0.0015)
    ellipsoid("puno%d" % s, (s * 0.279, -0.008, 0.862), (0.04, 0.046, 0.054), M_ARMOR, subsurf=2)
    for k in range(4):
        ellipsoid("nudillo%d_%d" % (s, k), (s * (0.268 + 0.0), -0.052, 0.885 - k * 0.018), (0.016, 0.01, 0.008), M_ARMOR2, subsurf=1)

# ------------------------------------------------------------------ casco NS-9
HEAD_C = (0.0, -0.008, 1.77)
ellipsoid("cabeza", HEAD_C, (0.086, 0.098, 0.112), M_JAW, subsurf=2)
shell("casco", HEAD_C, (0.098, 0.112, 0.126), M_ARMOR, (0, 0, 1.67), (0, 0.5, 1.0), thick=0.01, bevel=0.003)
visor_r = []
for i in range(4):
    z = 1.756 + 0.03 * i / 3
    visor_r.append((z, HEAD_C[0], HEAD_C[1], 0.101, 0.116))
add_mods(loft("visor", visor_r, M_VISOR, seg=32, a0=-160, a1=-20, cap=False), solid=0.006, bevel=0.002)
for s in (-1, 1):
    l0, l1 = (-128, -102) if s < 0 else (-78, -52)
    lr = [(1.766, HEAD_C[0], HEAD_C[1], 0.1045, 0.1195), (1.7735, HEAD_C[0], HEAD_C[1], 0.1045, 0.1195)]
    add_mods(loft("lente%d" % s, lr, M_LENS, seg=10, a0=l0, a1=l1, cap=False), solid=0.003)
    ellipsoid("auricular%d" % s, (s * 0.1, -0.004, 1.752), (0.014, 0.03, 0.034), M_ARMOR2, subsurf=2)
# collarín blindado y carrilleras que esculpen la mandíbula
add_mods(loft("collarin", [(1.6, 0, -0.004, 0.072, 0.07), (1.635, 0, -0.004, 0.066, 0.064), (1.66, 0, -0.006, 0.062, 0.06)],
              M_ARMOR2, seg=32, cap=False), subsurf=1, solid=0.008, bevel=0.002)
for s in (-1, 1):
    c0, c1 = (-178, -128) if s < 0 else (-52, -2)
    cheek = [(1.69 + 0.07 * i / 4, HEAD_C[0], HEAD_C[1], 0.094 - 0.006 * (1 - i / 4), 0.106 - 0.008 * (1 - i / 4)) for i in range(5)]
    add_mods(loft("carrillera%d" % s, cheek, M_ARMOR, seg=10, a0=c0, a1=c1, cap=False), subsurf=1, solid=0.008, bevel=0.003)
# cresta: arco de la frente a la nuca
cu = bpy.data.curves.new("cresta", "CURVE")
cu.dimensions = "3D"
cu.bevel_depth = 0.0085
cu.bevel_resolution = 4
sp = cu.splines.new("POLY")
pts = []
for i in range(24):
    t = math.radians(150 - 120 * i / 23)       # 150° = frente alta, 30° = nuca
    pts.append((0.0, HEAD_C[1] + 0.128 * math.cos(t), HEAD_C[2] + 0.137 * math.sin(t)))
sp.points.add(len(pts) - 1)
for p, (x, y, z) in zip(sp.points, pts):
    p.co = (x, y, z, 1.0)
crest = bpy.data.objects.new("cresta", cu)
crest.scale = (0.65, 1.0, 1.0)
cu.materials.append(M_ARMOR2)
link(crest)

# ------------------------------------------------------------------ capa
bm = bmesh.new()
rows, cols = 46, 56
grid = []
for r in range(rows):
    z = 1.5 - (1.5 - 0.035) * r / (rows - 1)
    drop = (1.5 - z) / 1.465
    rx = 0.205 + drop * 0.2
    ry = 0.125 + drop * 0.12
    row = []
    for c_ in range(cols):
        a = math.radians(-16 + 212 * c_ / (cols - 1))
        fold = 0.012 * math.sin(a * 9 + 0.7) * (0.3 + drop) + 0.006 * math.sin(a * 21 + 2.0) * drop
        zz = z
        if r == rows - 1:
            zz = z + 0.01 * math.sin(a * 6)
        row.append(bm.verts.new(((rx + fold) * math.cos(a), 0.035 + (ry + fold) * math.sin(a), zz)))
    grid.append(row)
for r in range(rows - 1):
    for c_ in range(cols - 1):
        bm.faces.new((grid[r][c_], grid[r][c_ + 1], grid[r + 1][c_ + 1], grid[r + 1][c_]))
add_mods(mesh_obj("capa", bm, M_CAPE), subsurf=2, solid=0.008)

# ================================================================== luces y cámara

target = bpy.data.objects.new("objetivo", None)
target.location = (0, 0, 1.1)
link(target)


def light(name, kind, loc, energy, color=(1, 1, 1), size=1.0, spot_deg=40.0, aim=None):
    ld = bpy.data.lights.new(name, kind)
    ld.energy = energy
    ld.color = color
    if kind == "AREA":
        ld.size = size
    if kind == "SPOT":
        ld.spot_size = math.radians(spot_deg)
        ld.spot_blend = 0.6
        ld.shadow_soft_size = 0.15
    ob = bpy.data.objects.new(name, ld)
    ob.location = loc
    link(ob)
    tc = ob.constraints.new("TRACK_TO")
    tc.target = aim or target
    tc.track_axis = "TRACK_NEGATIVE_Z"
    tc.up_axis = "UP_Y"
    return ob


light("cenital", "SPOT", (0, -0.5, 3.4), 900, (1.0, 0.95, 0.88), spot_deg=34)
light("clave", "AREA", (-1.6, -2.3, 2.7), 260, (1.0, 0.93, 0.85), size=1.6)
light("contra_acero", "AREA", (1.7, 1.1, 1.9), 520, srgb(STEEL), size=1.2)
light("contra_oro", "AREA", (-1.7, 0.9, 1.6), 300, srgb(GOLD), size=1.0)
light("relleno", "AREA", (0.3, -3.2, 0.7), 35, (0.8, 0.86, 1.0), size=2.0)

world = bpy.data.worlds.new("mundo")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.004, 0.005, 0.008, 1.0)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.0
scene.world = world

cam_d = bpy.data.cameras.new("camara")
cam_d.type = "ORTHO"
cam_d.ortho_scale = 2.0
cam = bpy.data.objects.new("camara", cam_d)
cam.location = (0.0, -6.0, 0.98)
cam.rotation_euler = (math.radians(90), 0, 0)
link(cam)
scene.camera = cam

# ================================================================== render
r = scene.render
r.engine = "CYCLES"
r.resolution_x = 1024
r.resolution_y = 2048
r.resolution_percentage = 100
r.film_transparent = True
r.image_settings.file_format = "PNG"
r.image_settings.color_mode = "RGBA"
r.filepath = OUT
scene.cycles.samples = int(__import__("os").environ.get("NS9_SAMPLES", "192"))
scene.cycles.use_denoising = True
try:
    prefs = bpy.context.preferences.addons["cycles"].preferences
    for dev_type in ("OPTIX", "CUDA"):
        try:
            prefs.compute_device_type = dev_type
            prefs.get_devices()
            gpus = [d for d in prefs.devices if d.type == dev_type]
            if gpus:
                for d in prefs.devices:
                    d.use = d.type == dev_type
                scene.cycles.device = "GPU"
                print("NS9: render en GPU", dev_type, [d.name for d in gpus])
                break
        except Exception as e:  # noqa: BLE001
            print("NS9: sin", dev_type, e)
except Exception as e:  # noqa: BLE001
    print("NS9: GPU no disponible, CPU", e)
try:
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
except Exception:  # noqa: BLE001
    pass
bpy.ops.render.render(write_still=True)
print("NS9: render ->", OUT)
