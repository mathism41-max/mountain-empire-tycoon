# export_cinematic_camera.py : exporteur maison Blender -> Roblox des cinematiques animees (essai du 2026-12-09).
# Proprietaire : art-blender-artist. Aucun module externe (Blender 5.3 + bibliotheque standard de Python).
#
# Usage : blender --background --factory-startup <scene.blend> --python tools/blender/export_cinematic_camera.py -- <racine> [--out <module.luau>]
# La scene porte un manifeste JSON dans scene["met_cine"] (ecrit par le script de la scene, ex. cine_heritage_shot2.py) :
#   name, title, module (chemin du module Luau), camera, anchor (objet repere), anchor_doc, aspect, letterbox, focus (objet,
#   facultatif), objects { Nom: { object, model, folder, doc } }, values { Nom: { object, path, scale, digits, doc } }.
# Pour chaque image de frame_start a frame_end (fps de la scene, 30 par defaut), l'exporteur releve, APRES contraintes,
# parents et drivers (depsgraph evalue) :
#   - camera : position, orientation, champ de vision VERTICAL d'un ecran plein au format `aspect`, distance de mise au point ;
#   - objets nommes : position et orientation de leur pivot, echelle (constante, verifiee) ;
#   - valeurs : une propriete RNA quelconque (ex. '["glow"]', 'rotation_euler[2]') multipliee par `scale` ;
#   - reperes de la timeline -> Events (synchronisation des sons).
# Conversion de repere : tout est exprime dans le repere de l'objet `anchor` ; Blender (x, y, z) metres -> Roblox
#   (X, Y, Z) = (x, z, -y) / 0,28 (Y haut, facade +Y Blender = -Z Roblox, 1 stud = 0,28 m).
#   Orientation : camera Rr = C * Rb (les deux cameras regardent leur -Z local, haut = +Y local) ; modele Rr = C * Rb * C^T
#   (le pivot d'un modele importe a sa facade en -Z Roblox comme en +Y Blender). Quaternions (qx, qy, qz, qw), signe
#   continu d'une image a l'autre (interpolation sans retournement) ; CFrame.new(x, y, z, qx, qy, qz, qw) cote Roblox.
import bpy, sys, os, json, math
from mathutils import Matrix, Vector

STUD = 0.28
C = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))       # Blender -> Roblox
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
sc = bpy.context.scene
man = json.loads(sc["met_cine"])
out_rel = argv[argv.index("--out") + 1] if "--out" in argv else man["module"]
out_path = os.path.join(root, out_rel)
fps = sc.render.fps / sc.render.fps_base
f0, f1 = sc.frame_start, sc.frame_end
aspect = float(man.get("aspect", 16 / 9))


def num(v, d):
    s = f"{v:.{d}f}"
    if "." in s:
        s = s.rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def to_studs(p):
    return Vector((p.x, p.z, -p.y)) / STUD


def quat(R3, prev):
    q = R3.to_quaternion()
    q.normalize()
    if prev is not None and (q.x * prev.x + q.y * prev.y + q.z * prev.z + q.w * prev.w) < 0:
        q.negate()
    return q


def split_rot_scale(M):
    loc, rot, sca = M.decompose()
    return loc, rot.to_matrix(), sca


cam = bpy.data.objects[man["camera"]]
anchor = bpy.data.objects[man["anchor"]]
focus = bpy.data.objects.get(man.get("focus") or "")
objs = {k: bpy.data.objects[v["object"]] for k, v in man.get("objects", {}).items()}
vals = man.get("values", {})

T = {"cam_pos": [], "cam_rot": [], "fov": [], "focus": []}
O = {k: {"pos": [], "rot": [], "scale": []} for k in objs}
V = {k: [] for k in vals}
prevq = {"cam": None, **{k: None for k in objs}}
for f in range(f0, f1 + 1):
    sc.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get()
    Ainv = anchor.evaluated_get(dg).matrix_world.inverted()
    ce = cam.evaluated_get(dg)
    loc, Rb, _ = split_rot_scale(Ainv @ ce.matrix_world)
    p = to_studs(loc)
    q = quat(C @ Rb, prevq["cam"])
    prevq["cam"] = q
    T["cam_pos"].append(p)
    T["cam_rot"].append(q)
    cd = ce.data
    if cd.sensor_fit == "VERTICAL":
        vfov = 2 * math.atan(cd.sensor_height / 2 / cd.lens)
    else:   # HORIZONTAL ou AUTO en paysage : l'angle de la largeur
        hfov = 2 * math.atan(cd.sensor_width / 2 / cd.lens)
        vfov = 2 * math.atan(math.tan(hfov / 2) / aspect)
    T["fov"].append(math.degrees(vfov))
    if focus is not None:
        fp = (Ainv @ focus.evaluated_get(dg).matrix_world).translation
        look = (C @ Rb) @ Vector((0, 0, -1))
        T["focus"].append(max(0.0, (to_studs(fp) - p).dot(look)))
    for k, ob in objs.items():
        loc, Rb, sca = split_rot_scale(Ainv @ ob.evaluated_get(dg).matrix_world)
        q = quat(C @ Rb @ C.transposed(), prevq[k])
        prevq[k] = q
        O[k]["pos"].append(to_studs(loc))
        O[k]["rot"].append(q)
        O[k]["scale"].append(sca.x)
    for k, v in vals.items():
        ob = bpy.data.objects[v["object"]].evaluated_get(dg)
        V[k].append(float(ob.path_resolve(v["path"])) * float(v.get("scale", 1.0)))

n = f1 - f0 + 1
for k in O:
    s = O[k]["scale"]
    if max(s) - min(s) > 1e-4:
        raise SystemExit(f"echelle variable pour {k} : {min(s)} .. {max(s)} (non gere)")
events = [{"name": m.name, "at": (m.frame - f0) / fps} for m in sorted(sc.timeline_markers, key=lambda m: m.frame)]


def rows(values, per_frame, d, frames_per_line, indent):
    lines = []
    for i in range(0, len(values), per_frame * frames_per_line):
        lines.append(indent + ", ".join(num(v, d) for v in values[i:i + per_frame * frames_per_line]) + ",")
    return lines


def flat3(vs):
    return [c for v in vs for c in (v.x, v.y, v.z)]


def flat4(qs):
    return [c for q in qs for c in (q.x, q.y, q.z, q.w)]


from textwrap import wrap
name = man["name"]
blend_rel = os.path.relpath(bpy.data.filepath, root).replace("\\", "/")
L = ["--!strict",
     f"-- {name} (Config, DONNÉES GÉNÉRÉES) : {man['title']}.",
     "-- Piste de caméra et d'objets animés dans Blender, rejouée par le jeu. Propriétaire : art-blender-artist",
     f"-- (généré par tools/blender/export_cinematic_camera.py depuis {blend_rel} ;",
     "-- ne pas éditer à la main : relancer l'export). Lecteur : lead-luau-developer.",
     "--",
     f"-- {n} images à {num(fps, 3)} images/s ({num((n - 1) / fps, 3)} s) : image i (1..Frames) au temps (i - 1) / Fps.",
     f"-- Repère : tout est relatif à l'ancre « {man['anchor']} » :",
     *[f"--   {line}" for line in wrap(man['anchor_doc'] + ".", 110)],
     "-- Roblox : Y en haut, -Z vers l'avant de l'ancre, distances en studs (1 stud = 0,28 m dans Blender).",
     "-- Camera.Pos : x, y, z par image. Camera.Rot : qx, qy, qz, qw par image, soit",
     "--   camera.CFrame = ancre * CFrame.new(x, y, z, qx, qy, qz, qw)",
     "-- Camera.Fov : champ de vision VERTICAL (degrés) d'un écran plein au format Aspect ; les bandes noires (Letterbox,",
     "-- part de la hauteur de chaque bande) cachent le haut et le bas comme dans l'aperçu. Camera.Focus : distance de mise",
     "-- au point (studs, le long du regard) pour DepthOfFieldEffect.FocusDistance.",
     "-- Objects.<Nom> : pivot du modèle Model (MET_Assets.<Folder>) réduit à Scale (Model:ScaleTo), même format que la caméra :",
     "--   modele:PivotTo(ancre * CFrame.new(x, y, z, qx, qy, qz, qw)).",
     "-- Values.<Nom> : une valeur par image (voir ValueDocs). Events : instants (s) pour caler les sons.",
     "-- Interpolation conseillée entre deux images : Lerp de la position, CFrame:Lerp (sphérique) de l'orientation, Lerp du",
     "-- champ et des valeurs ; quaternions de signe continu (aucun retournement entre deux images).",
     "",
     "export type ObjectTrack = {",
     "	Model: string,",
     "	Folder: string,",
     "	Scale: number,",
     "	Doc: string,",
     "	Pos: { number },",
     "	Rot: { number },",
     "}",
     "export type Track = {",
     "\tName: string,",
     "\tFps: number,",
     "\tFrames: number,",
     "\tDuration: number,",
     "\tAnchor: string,",
     "\tAspect: number,",
     "\tLetterbox: number,",
     "\tCamera: { Pos: { number }, Rot: { number }, Fov: { number }, Focus: { number } },",
     "\tObjects: { [string]: ObjectTrack },",
     "\tValues: { [string]: { number } },",
     "\tValueDocs: { [string]: string },",
     "\tEvents: { { name: string, at: number } },",
     "}",
     "",
     "local function deepFreeze<T>(value: T): T",
     "\tif typeof(value) == \"table\" and not table.isfrozen(value :: any) then",
     "\t\tfor _, item in value :: any do",
     "\t\t\tdeepFreeze(item)",
     "\t\tend",
     "\t\ttable.freeze(value :: any)",
     "\tend",
     "\treturn value",
     "end",
     "",
     "-- stylua: ignore start",
     "local TRACK: Track = {",
     f"\tName = \"{name}\",",
     f"\tFps = {num(fps, 3)},",
     f"\tFrames = {n},",
     f"\tDuration = {num((n - 1) / fps, 4)},",
     f"\tAnchor = \"{man['anchor']}\",",
     f"\tAspect = {num(aspect, 6)},",
     f"\tLetterbox = {num(float(man.get('letterbox', 0)), 3)},",
     "\tCamera = {",
     "\t\tPos = {"] + rows(flat3(T["cam_pos"]), 3, 3, 4, "\t\t\t") + ["\t\t},", "\t\tRot = {"] \
    + rows(flat4(T["cam_rot"]), 4, 4, 3, "\t\t\t") + ["\t\t},", "\t\tFov = {"] + rows(T["fov"], 1, 2, 14, "\t\t\t") \
    + ["\t\t},", "\t\tFocus = {"] + rows(T["focus"], 1, 2, 14, "\t\t\t") + ["\t\t},", "\t},", "\tObjects = {"]
for k, o in O.items():
    d = man["objects"][k]
    L += [f"\t\t{k} = {{", f"\t\t\tModel = \"{d['model']}\",", f"\t\t\tFolder = \"{d['folder']}\",",
          f"\t\t\tScale = {num(o['scale'][0], 4)},", f"\t\t\tDoc = \"{d.get('doc', '')}\",", "\t\t\tPos = {"] \
        + rows(flat3(o["pos"]), 3, 3, 4, "\t\t\t\t") + ["\t\t\t},", "\t\t\tRot = {"] + rows(flat4(o["rot"]), 4, 4, 3, "\t\t\t\t") \
        + ["\t\t\t},", "\t\t},"]
L += ["\t},", "\tValues = {"]
for k, v in V.items():
    L += [f"\t\t{k} = {{"] + rows(v, 1, int(vals[k].get("digits", 3)), 14, "\t\t\t") + ["\t\t},"]
L += ["\t},", "\tValueDocs = {"]
for k in V:
    L.append(f"\t\t{k} = \"{vals[k].get('doc', '')}\",")
L += ["\t},", "\tEvents = {"]
for e in events:
    L.append(f"\t\t{{ name = \"{e['name']}\", at = {num(e['at'], 3)} }},")
L += ["\t},", "}", "-- stylua: ignore end", "", "return deepFreeze(TRACK)", ""]

os.makedirs(os.path.dirname(out_path), exist_ok=True)
with open(out_path, "w", encoding="utf-8", newline="\n") as fh:
    fh.write("\n".join(L))
size = os.path.getsize(out_path)

# Relecture : on relit les nombres ecrits (arrondis) et on compare aux valeurs exactes (position, angle, champ).
import re
txt = open(out_path, encoding="utf-8").read()


def block(label, start=0):
    i = txt.index(label + " = {", start)
    j = txt.index("}", i)
    return [float(x) for x in re.findall(r"-?\d+(?:\.\d+)?", txt[i + len(label) + 4:j])], j


cpos, j = block("Pos", txt.index("Camera = {"))
crot, _ = block("Rot", j)
err_p = max((Vector(cpos[3 * i:3 * i + 3]) - T["cam_pos"][i]).length for i in range(n))
err_a = 0.0
for i in range(n):
    qx, qy, qz, qw = crot[4 * i:4 * i + 4]
    a = T["cam_rot"][i]
    dot = abs(qx * a.x + qy * a.y + qz * a.z + qw * a.w) / math.sqrt(qx * qx + qy * qy + qz * qz + qw * qw)
    err_a = max(err_a, math.degrees(2 * math.acos(min(1.0, dot))))
look0 = (T["cam_rot"][0].to_matrix() @ Vector((0, 0, -1)))
lookN = (T["cam_rot"][-1].to_matrix() @ Vector((0, 0, -1)))
step = max((T["cam_pos"][i + 1] - T["cam_pos"][i]).length for i in range(n - 1))
print(f"EXPORT_DONE {out_rel} frames={n} fps={num(fps, 3)} bytes={size} objects={list(O)} values={list(V)} events={len(events)}", flush=True)
print(f"CAM first pos={tuple(round(c, 2) for c in T['cam_pos'][0])} look={tuple(round(c, 3) for c in look0)} fov={T['fov'][0]:.2f} | "
      f"last pos={tuple(round(c, 2) for c in T['cam_pos'][-1])} look={tuple(round(c, 3) for c in lookN)} fov={T['fov'][-1]:.2f}", flush=True)
print(f"CHECK reread max_pos_err={err_p:.4f} studs max_rot_err={err_a:.3f} deg max_step={step:.3f} studs/image "
      f"values_last={ {k: round(v[-1], 3) for k, v in V.items()} }", flush=True)
