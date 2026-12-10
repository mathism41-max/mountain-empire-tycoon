# anim_chest_arena.py : MOUVEMENTS DES 7 COFFRES DE RARETE (arene d'ouverture, DEC-133 ; ajout valide le 2026-12-10).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/anim_chest_arena.py -- <racine> [--no-video]
#         [--only=Legendary] [--res=480x360]
# Produit : assets/animations/coffres/<Rarete>.json (clips idle / land / open, cles + echantillons a 30 Hz),
#           assets/animations/coffres/index.json (contrat, durees), assets/animations/coffres/apercu_<rarete>.mp4
#
# Choix : PAS de squelette (Motor6D) ni d'add-on RBXMonkey : un coffre n'a que 2 corps rigides (caisse, couvercle sur
# sa charniere) ; des cles CFrame rejouees par le code (TweenService ou Heartbeat) suffisent, ne demandent aucun envoi
# d'animation (pas d'OAuth, pas d'Open Cloud) et gardent les MeshParts ancrees (aucune physique, aucune soudure).
# Repere : celui du PIVOT du coffre dans Roblox (au sol, au centre, face avant vers -Z), studs et degres.
#   caisse  : coffre:PivotTo(pivotRepos * CFrame.new(px, py, pz) * CFrame.Angles(rad(rx), rad(ry), rad(rz)))
#   couvercle : Lid:PivotTo(caisse * charniere * CFrame.Angles(rad(lid), 0, 0)), charniere = pivotRepos:ToObjectSpace(
#               Hinge.WorldCFrame) lu au repos ; lid > 0 = ouverture (bord avant qui monte), 0 = ferme, 105 = ouvert.
# Les apercus MP4 rejouent EXACTEMENT les echantillons du JSON (meme fonction d'evaluation).
import bpy, sys, os, math, json, subprocess, shutil, colorsys
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import model_chest_arena as M

FPS = 30
# intensite (amplitude) et rang (duree) par rarete : plus rare = plus fort et plus long (DEC-133 point 5)
INTENSITY = {"Common": 0.45, "Rare": 0.6, "Epic": 0.75, "Legendary": 0.9, "Mythic": 1.05, "Divine": 1.2, "Limited": 1.2}
RANK = {r: i for i, r in enumerate(M.RARITY_ORDER)}
RANK["Limited"] = RANK["Divine"]
CHANNELS = ["px", "py", "pz", "rx", "ry", "rz", "lid"]


# ---------------------------------------------------------------------------------------------------------
# Fonctions d'adoucissement : memes definitions que Enum.EasingStyle de Roblox (Linear, Sine, Quad, Cubic, Back, Bounce)
def _in(style, t):
    if style == "Linear":
        return t
    if style == "Sine":
        return 1 - math.cos(t * math.pi / 2)
    if style == "Quad":
        return t * t
    if style == "Cubic":
        return t * t * t
    if style == "Back":
        s = 1.70158
        return t * t * ((s + 1) * t - s)
    if style == "Bounce":
        return 1 - _bounce_out(1 - t)
    raise ValueError(style)


def _bounce_out(t):
    n, d = 7.5625, 2.75
    if t < 1 / d:
        return n * t * t
    if t < 2 / d:
        t -= 1.5 / d
        return n * t * t + 0.75
    if t < 2.5 / d:
        t -= 2.25 / d
        return n * t * t + 0.9375
    t -= 2.625 / d
    return n * t * t + 0.984375


def ease(style, direction, t):
    t = min(1.0, max(0.0, t))
    if style == "Linear":
        return t
    if style == "Bounce" and direction == "Out":
        return _bounce_out(t)
    if direction == "In":
        return _in(style, t)
    if direction == "Out":
        return 1 - _in(style, 1 - t)
    return _in(style, 2 * t) / 2 if t < 0.5 else 1 - _in(style, 2 - 2 * t) / 2


def evaluate(keys, t):
    """keys : liste triee de dict(t, v, style, dir) ; le style d'une cle regit le segment qui ARRIVE sur elle."""
    if not keys:
        return 0.0
    if t <= keys[0]["t"]:
        return keys[0]["v"]
    for k0, k1 in zip(keys, keys[1:]):
        if t <= k1["t"]:
            u = (t - k0["t"]) / max(1e-6, k1["t"] - k0["t"])
            return k0["v"] + (k1["v"] - k0["v"]) * ease(k1["style"], k1["dir"], u)
    return keys[-1]["v"]


def key(t, v, style="Sine", direction="InOut"):
    return dict(t=round(t, 4), v=round(v, 4), style=style, dir=direction)


# ---------------------------------------------------------------------------------------------------------
# Clips
def clip_idle(rar):
    """Tremblement d'attente, EN BOUCLE : respiration lente puis salve de secousses, le couvercle claque un peu."""
    I = INTENSITY[rar]
    n_shakes = 5 + 2 * RANK[rar]           # 5 (Commun) a 17 (Divin, Limited) battements par salve
    P = 1.4 + 0.08 * RANK[rar]             # periode 1,4 s a 1,88 s
    t0 = 0.75
    dt = 0.055
    py = [key(0, 0), key(0.35, 0.05 * I), key(0.7, 0), key(P, 0)]
    rz, ry, lid = [key(0, 0), key(t0, 0)], [key(0, 0), key(t0, 0)], [key(0, 0), key(t0, 0)]
    A = 1.2 + 2.6 * I
    for i in range(n_shakes):
        t = t0 + (i + 1) * dt
        decay = 1 - 0.55 * i / max(1, n_shakes - 1)
        s = 1 if i % 2 == 0 else -1
        rz.append(key(t, s * A * decay, "Sine", "Out"))
        ry.append(key(t, -s * A * 0.35 * decay, "Sine", "Out"))
    te = t0 + (n_shakes + 1) * dt
    rz.append(key(te, 0, "Sine", "Out"))
    ry.append(key(te, 0, "Sine", "Out"))
    for j, tt in enumerate((t0 + 2 * dt, t0 + 5 * dt, t0 + 9 * dt)):
        if tt + 0.09 >= te + 0.12:
            break
        lid.append(key(tt, (5.0 - 1.4 * j) * I, "Quad", "Out"))
        lid.append(key(tt + 0.09, 0, "Quad", "In"))
    te = max(te, lid[-1]["t"])
    py.insert(-1, key(t0 + dt, -0.03 * I, "Quad", "Out"))
    py.insert(-1, key(min(P - 0.05, te + 0.05), 0, "Quad", "Out"))
    rz.append(key(P, 0))
    ry.append(key(P, 0))
    lid.append(key(P, 0))
    py = sorted(py, key=lambda k: k["t"])
    return dict(loop=True, duration=round(P, 4), channels=dict(py=py, rz=rz, ry=ry, lid=lid),
                events=[dict(t=round(t0 + dt, 3), name="ShakeStart"), dict(t=round(te, 3), name="ShakeEnd")])


def clip_land(rar):
    """Arrivee du coffre sur le socle : chute, impact, rebond, petit roulis ; le couvercle saute a l'impact."""
    I = INTENSITY[rar]
    h = 6.0 + 2.0 * I
    tI = 0.34
    py = [key(0, h), key(tI, 0, "Quad", "In"), key(tI + 0.16, 0.5 * I, "Quad", "Out"), key(tI + 0.3, 0, "Quad", "In"),
          key(tI + 0.38, 0.12 * I, "Quad", "Out"), key(tI + 0.46, 0, "Quad", "In")]
    rx = [key(0, -6 * I), key(tI, 0, "Quad", "In"), key(tI + 0.08, -4 * I, "Sine", "Out"), key(tI + 0.22, 2.5 * I),
          key(tI + 0.4, -1.0 * I), key(tI + 0.56, 0)]
    rz = [key(0, 4 * I), key(tI, 0, "Quad", "In"), key(tI + 0.1, 2.5 * I, "Sine", "Out"), key(tI + 0.26, -1.5 * I),
          key(tI + 0.44, 0)]
    lid = [key(0, 0), key(tI, 0), key(tI + 0.07, 9 * I, "Quad", "Out"), key(tI + 0.2, 0, "Bounce", "Out")]
    dur = tI + 0.6
    return dict(loop=False, duration=round(dur, 4), channels=dict(py=py, rx=rx, rz=rz, lid=lid),
                events=[dict(t=tI, name="Impact"), dict(t=round(tI + 0.3, 3), name="Settle")])


def clip_open(rar):
    """Ouverture : montee en tension (secousses qui s'accelerent), petit tassement, le couvercle s'ouvre d'un coup et
    rebondit, la caisse saute et retombe. LightOn = moment ou la lueur prend la couleur (jamais avant, Art Bible §47.1)."""
    I = INTENSITY[rar]
    rk = RANK[rar]
    A = 0.3 + 0.16 * rk                    # tension : 0,30 s (Commun) a 1,26 s (Divin, Limited)
    n = 4 + 3 * rk
    rz, rx, ry = [key(0, 0)], [key(0, 0)], [key(0, 0)]
    for i in range(n):
        f = (i + 1) / n
        t = A * (1 - (1 - f) ** 1.6)       # battements de plus en plus serres
        s = 1 if i % 2 == 0 else -1
        rz.append(key(t, s * (0.8 + 2.8 * I) * (0.4 + 0.6 * f), "Sine", "Out"))
        ry.append(key(t, -s * (0.4 + 1.2 * I) * f, "Sine", "Out"))
    rz.append(key(A + 0.04, 0, "Quad", "Out"))
    ry.append(key(A + 0.04, 0, "Quad", "Out"))
    py = [key(0, 0), key(A, -0.12 * I, "Quad", "In"), key(A + 0.16, 0.55 * I + 0.15, "Quad", "Out"),
          key(A + 0.34, 0, "Quad", "In"), key(A + 0.44, 0.1 * I, "Quad", "Out"), key(A + 0.52, 0, "Quad", "In")]
    rx = [key(0, 0), key(A, 0), key(A + 0.1, -3 * I, "Quad", "Out"), key(A + 0.34, 1.5 * I, "Sine"), key(A + 0.6, 0)]
    over = M.LID_OPEN_DEG + 8 + 14 * I
    lid = [key(0, 0), key(A - 0.02, 0), key(A + 0.13, over, "Quad", "Out"), key(A + 0.55, M.LID_OPEN_DEG, "Bounce", "Out")]
    pre = [key(A * f, (2.0 + 3.0 * I) * (1 if j % 2 == 0 else 0)) for j, f in enumerate((0.55, 0.62, 0.72, 0.8, 0.88, 0.95))]
    lid = sorted([lid[0]] + [dict(k, style="Quad", dir="Out") for k in pre] + lid[1:], key=lambda k: k["t"])
    dur = A + 0.75
    return dict(loop=False, duration=round(dur, 4), channels=dict(py=py, rx=rx, ry=ry, rz=rz, lid=lid),
                events=[dict(t=round(A * 0.55, 3), name="Rattle"), dict(t=round(A + 0.02, 3), name="LidBurst"),
                        dict(t=round(A + 0.06, 3), name="LightOn"), dict(t=round(A + 0.34, 3), name="Land"),
                        dict(t=round(dur, 3), name="Done")])


def sample(clip):
    out = []
    n = int(round(clip["duration"] * FPS))
    for i in range(n + 1):
        t = i / FPS
        row = [round(t, 4)]
        for ch in CHANNELS:
            row.append(round(evaluate(clip["channels"].get(ch, []), t), 4))
        out.append(row)
    return out


def build_json(rar):
    clips = dict(idle=clip_idle(rar), land=clip_land(rar), open=clip_open(rar))
    for c in clips.values():
        c["samples"] = sample(c)
        c["sampleColumns"] = ["t"] + CHANNELS
    return dict(rarity=rar, rarityName=M.RARITY_FR[rar], intensity=INTENSITY[rar], fps=FPS,
                lidOpenDeg=M.LID_OPEN_DEG,
                units=dict(position="studs, repère du pivot du coffre (Roblox : X droite, Y haut, -Z face avant)",
                           rotation="degrés, CFrame.Angles(rad(rx), rad(ry), rad(rz)) appliqué après la translation",
                           lid="degrés autour de l'Attachment Hinge (axe X), positif = ouverture"),
                order=["land", "idle (boucle, tant que le joueur n'a pas cliqué)", "open"],
                clips=clips)


# ---------------------------------------------------------------------------------------------------------
# Apercu MP4 : la meme evaluation, appliquee aux pieces du kit dans Blender
C = V.C_RB


def body_matrix(v):
    px, py, pz, rx, ry, rz = v[0:6]
    Mr = (Matrix.Translation(Vector((px, py, pz))) @ Matrix.Rotation(R(rx), 4, "X") @ Matrix.Rotation(R(ry), 4, "Y")
          @ Matrix.Rotation(R(rz), 4, "Z"))
    C4 = C.to_4x4()
    Mb = C4.transposed() @ Mr @ C4
    Mb.translation = Mb.translation * M.U   # studs -> metres (scene en metres)
    return Mb


RAINBOW = ["F0C85A", "F6C3A0", "EFB3C8", "CDB8EE", "A9D3F2", "B5E8CF", "F0C85A"]
CHAMELEON = ["4B2A7A", "0F6B6B", "1F6B3A", "7A4A22", "4B2A7A"]


def cycle_hex(seq, t, period):
    u = (t % period) / period * (len(seq) - 1)
    i = int(u)
    f = u - i
    a, b = K.hex_rgb(seq[i]), K.hex_rgb(seq[min(i + 1, len(seq) - 1)])
    return tuple(a[j] + (b[j] - a[j]) * f for j in range(3))


def emissive(name, hexc, strength):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    col = (*K.hex_rgb(hexc), 1.0)
    b.inputs["Base Color"].default_value = col
    b.inputs["Emission Color"].default_value = col
    b.inputs["Emission Strength"].default_value = strength
    return m, b


def render_preview(sc, built, rar, data, out_mp4, res, ffmpeg, tmpdir):
    kit = built[M.KIT]
    for b in built.values():
        for o in b["objs"]:
            o.hide_render = True
    coll = bpy.data.collections.new("Anim")
    sc.collection.children.link(coll)
    objs = M.copies(M.chest_objs(kit["objs"], rar), coll)
    M.chest_look(objs, rar)
    rest = {o.name: o.matrix_world.copy() for o in objs}
    hinge = Vector(kit["info"]["markers"]["LidHinge"][0]) * M.U
    glow_m, glow_b = emissive(f"AnimGlow_{rar}", M.GLOW_REST, 0.0)
    cyc = []
    for o in objs:
        g, k = M.group_of(o.name)
        if g == "Glow":
            M.set_mat(o, glow_m)
        if (rar, g) in M.COLOR_CYCLE:
            m, b = emissive(f"AnimCyc_{rar}_{g}", "FFFFFF", 2.4)
            M.set_mat(o, m)
            cyc.append((b, M.COLOR_CYCLE[(rar, g)]))
    # decor : dalle de socle, lumieres, monde
    me = bpy.data.meshes.new("AnimFloor")
    s_ = 30 * M.U
    me.from_pydata([(-s_, -s_, 0), (s_, -s_, 0), (s_, s_, 0), (-s_, s_, 0)], [], [(0, 1, 2, 3)])
    fl = bpy.data.objects.new("AnimFloor", me)
    coll.objects.link(fl)
    M.set_mat(fl, M.pmat(M.look("2C3A55", "Slate")))
    lights = [M.add_light(coll, "KeyLight", "SPOT", (2.0, 16.0, 14.0), (0, 0, 2), "E4F6FF", 3600, spot_deg=60),
              M.add_light(coll, "Rim", "SPOT", (-6.0, -12.0, 10.0), (0, 0, 2), "6FD3FF", 3000, spot_deg=60)]
    gl = M.add_light(coll, "GlowLight", "POINT", (0.0, 0.0, 3.0), None, M.RARITY_HEX[rar], 0.0)
    M.set_world(sc, "0B1220", 0.5)
    M.setup_eevee(sc, res, 12)
    M.camera_at(sc, (0.0, 11.5, 5.2), (0.0, 0.0, 2.3), 40)
    # sequence : arrivee, 2 boucles d'attente, ouverture, 0,6 s tenue
    clips = data["clips"]
    seq = [("land", clips["land"], 1), ("idle", clips["idle"], 2), ("open", clips["open"], 1)]
    frames = []
    T = 0.0
    light_on = next(e["t"] for e in clips["open"]["events"] if e["name"] == "LightOn")
    for name, c, reps in seq:
        for _ in range(reps):
            for row in c["samples"][:-1] if name == "idle" else c["samples"]:
                frames.append((name, row, T + row[0]))
            T += c["duration"]
    last = clips["open"]["samples"][-1]
    for i in range(int(0.6 * FPS)):
        frames.append(("hold", last, T + i / FPS))
    open_t0 = T - clips["open"]["duration"]
    if os.path.isdir(tmpdir):
        shutil.rmtree(tmpdir)
    os.makedirs(tmpdir)
    for fi, (name, row, tt) in enumerate(frames):
        v = row[1:]
        Mb = body_matrix(v)
        Ml = Matrix.Translation(hinge) @ Matrix.Rotation(R(v[6]), 4, "X") @ Matrix.Translation(-hinge)
        for o in objs:
            g = M.group_of(o.name)[0]
            o.matrix_world = Mb @ (Ml if g in M.LID_GROUPS else Matrix.Identity(4)) @ rest[o.name]
        # lueur : seulement une fois le couvercle ouvert (LightOn), montee en 0,2 s
        lit = 0.0
        if name in ("open", "hold"):
            lt = (tt - open_t0) - light_on
            lit = min(1.0, max(0.0, lt / 0.2))
        base = K.hex_rgb(M.GLOW_REST)
        rc = K.hex_rgb(M.RARITY_HEX[rar])
        if rar == "Divine":
            rc = cycle_hex(RAINBOW, tt, 4.0)
        elif rar == "Limited":
            rc = cycle_hex(CHAMELEON, tt, 6.0)
        col = tuple(base[j] + (rc[j] - base[j]) * lit for j in range(3))
        glow_b.inputs["Base Color"].default_value = (*col, 1)
        glow_b.inputs["Emission Color"].default_value = (*col, 1)
        glow_b.inputs["Emission Strength"].default_value = 3.0 * lit
        gl.data.energy = 320.0 * lit * (1.5 if rar in ("Divine", "Limited") else 1.0)
        gl.data.color = col
        for b, kind in cyc:
            c3 = cycle_hex(RAINBOW, tt, 4.0) if kind == "Rainbow" else cycle_hex(CHAMELEON, tt, 6.0)
            b.inputs["Base Color"].default_value = (*c3, 1)
            b.inputs["Emission Color"].default_value = (*c3, 1)
        sc.render.filepath = os.path.join(tmpdir, f"f_{fi:04d}.png")
        bpy.ops.render.render(write_still=True)
    cmd = [ffmpeg, "-y", "-loglevel", "error", "-framerate", str(FPS), "-i", os.path.join(tmpdir, "f_%04d.png"),
           "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "24", "-movflags", "+faststart", out_mp4]
    r = subprocess.run(cmd, capture_output=True, text=True)
    shutil.rmtree(tmpdir, ignore_errors=True)
    for o in objs + lights + [gl, fl]:
        bpy.data.objects.remove(o)
    bpy.data.collections.remove(coll)
    return r.returncode, r.stderr.strip()[-400:], len(frames)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
    video = "--no-video" not in argv
    only = [a.split("=", 1)[1] for a in argv if a.startswith("--only=")]
    res = next((tuple(int(x) for x in a.split("=", 1)[1].split("x")) for a in argv if a.startswith("--res=")), (480, 360))
    tmp_root = next((a.split("=", 1)[1] for a in argv if a.startswith("--tmp=")), None)
    out_dir = os.path.join(root, "assets", "animations", "coffres")
    os.makedirs(out_dir, exist_ok=True)
    ffmpeg = os.path.join(os.environ.get("LOCALAPPDATA", ""), "Microsoft", "WinGet", "Links", "ffmpeg.exe")
    if video and not os.path.isfile(ffmpeg):
        print(f"FFMPEG_MISSING {ffmpeg}", flush=True)
        video = False
    sc, built = M.build_all(root, coll_name="MET_chest_anim")
    index = dict(date=V.TODAY, fps=FPS, lidOpenDeg=M.LID_OPEN_DEG, rarities={})
    for rar in M.RARITY_ORDER:
        if only and rar not in only:
            continue
        data = build_json(rar)
        p = os.path.join(out_dir, f"{rar}.json")
        with open(p, "w", encoding="utf-8", newline="\n") as f:
            json.dump(data, f, ensure_ascii=False, indent=None, separators=(",", ":"))
        d = {k: data["clips"][k]["duration"] for k in ("land", "idle", "open")}
        entry = dict(file=f"assets/animations/coffres/{rar}.json", intensity=INTENSITY[rar], durations=d,
                     openEvents={e["name"]: e["t"] for e in data["clips"]["open"]["events"]})
        print(f"ANIM_JSON {rar} land={d['land']} idle={d['idle']} open={d['open']} kb={os.path.getsize(p) // 1024}",
              flush=True)
        if video:
            mp4 = os.path.join(out_dir, f"apercu_{rar.lower()}.mp4")
            tmp = os.path.join(tmp_root or out_dir, f"_frames_{rar}")
            code, err, nf = render_preview(sc, built, rar, data, mp4, res, ffmpeg, tmp)
            ok = code == 0 and os.path.isfile(mp4)
            print(f"ANIM_MP4 {rar} frames={nf} ok={ok} kb={os.path.getsize(mp4) // 1024 if ok else 0} {err}", flush=True)
            entry["preview"] = f"assets/animations/coffres/apercu_{rar.lower()}.mp4" if ok else None
        index["rarities"][rar] = entry
    ip = os.path.join(out_dir, "index.json")
    if only and os.path.isfile(ip):
        old = json.load(open(ip, encoding="utf-8"))
        old["rarities"].update(index["rarities"])
        index["rarities"] = old["rarities"]
    with open(ip, "w", encoding="utf-8", newline="\n") as f:
        json.dump(index, f, ensure_ascii=False, indent=1)
    print(f"ANIM_DONE n={len(index['rarities'])}", flush=True)


if __name__ == "__main__":
    main()
