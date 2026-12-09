# audit_collisions.py : AUDIT DES TABLES DE COLLISION (passe validée par le créateur, 2026-12-09). Rien n'est modifié.
# Propriétaire : art-blender-artist. Blender 5.3 headless ; ne touche ni à Studio ni aux scripts de finition.
# Usage : blender --background --factory-startup --python tools/blender/audit_collisions.py -- <racine> [--only MOTIF]
# Lit : les tables SPECS / COLLIDERS de tools/blender/finish_*_studio.luau, les lignes « Collisions : » des fiches
#   docs/reports/import-*.md, les FBX (via assets/models/**/*_parts.json) ; relit chaque FBX, échantillonne ses
#   surfaces (1 point par stud² environ) et teste chaque point contre les Parts de collision (repère du pivot, studs).
# Écrit : docs/reports/audit-collisions-art-2026-12-09.json (détail complet) et imprime un résumé.
# Classes de surface (repère Roblox, y vers le haut, joueur de 5 studs) :
#   mur (vertical, 1,2 à 7 studs), rampe (pente 10 à 60°, ≤ 7), plateau (plat, 1,2 à 7) -> importants ;
#   mur haut (> 7), toit (vers le haut, > 7) -> mineurs (seulement si le joueur peut y monter) ; dessous et sol ignorés.
import bpy, sys, os, re, json, glob, math
import numpy as np

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
ONLY = argv[argv.index("--only") + 1] if "--only" in argv else None
U = 0.28
C_RB = np.array([[1.0, 0, 0], [0, 0, 1.0], [0, -1.0, 0]])  # Blender -> Roblox
TOL = 0.75          # un point est couvert s'il est dans une Part agrandie de TOL studs
CELL = 3.0          # regroupement des trous (studs)
RNG = np.random.default_rng(7)

# clés décoratives ou non solides : jamais de collision attendue
SOFT = {"Anchor", "Light", "GoldLight", "Glow", "LedWhite", "Fire", "Fog", "Aurora", "Rope", "Cord", "FlagCloth", "Paper",
        "PaperOld", "Screen", "Display", "Scan", "Lens", "Fir", "Shrub", "Leaf", "Crystal", "Rarity", "Spray", "Water",
        "Fabric", "FabricCream", "FabricBlue", "FabricGreen", "FabricFir", "BannerNavy", "Curtain", "Glass_hidden",
        "PhotoPrint", "MapPaper", "LetterPaper", "CardSky", "IceLight", "LampGlass"}
# modèles sans collision attendue (accessoires d'avatar, personnages, animaux, cinématiques, horizon, effets)
EXEMPT = re.compile(r"_Acc_|^MET_Skis|Skater|Character|_Char_|SledDog|_Dog|Cinematic|Horizon|Massif|_FX_|Garland|Cine_"
                    r"|_Flag_Cloth|FlagCloth|_Prop_Book|_Icon|GroomerKit|KitChair_Seat|_Bush_|Heritage_OldStation")  # vestiges : « aucune collision », contrat du Lead
# pièces de kit montées en hauteur ou dans un mur : leur collision est portée par l'assemblage (maison, mur, bâtiment)
MOUNTED = re.compile(r"_Roof_|_Gable_|_Chimney_|_Window_|_Shutters_|_Awning_|_Sign_(Lit|Hanging|Board)|SignOrnate|_FlowerBox"
                     r"|_Chandelier_|_Frame_[LS]$|_Flag_Wall|_Veranda_Roof|_Door_|_Belfry|_Clock_Face|_Lamp_Wall|_Garland_"
                     r"|_Band_\d|CowBells")

BOX_RE = re.compile(r'\{ name = "([^"]+)", cf = CFrame\.new\(([^)]*)\), size = Vector3\.new\(([^)]*)\)([^}]*)\}')
MODEL_RE = re.compile(r"^\t(MET_\w+) = \{\s*$")
FI_RE = re.compile(r'FinishImport \{ name = "(MET_\w+)"')
OVER_RE = re.compile(r'OverlayOf = "(MET_\w+)"')
HID_RE = re.compile(r"hidden = \{([^}]*)\}")


def parse_finish():
    specs = {}   # nom -> liste d'occurrences {file, regime, boxes, hidden, overlay}
    for path in sorted(glob.glob(os.path.join(root, "tools", "blender", "finish_*_studio.luau"))):
        txt = open(path, encoding="utf-8").read()
        fname = os.path.basename(path)
        fi = FI_RE.findall(txt)
        if not fi:   # anciens scripts sans ligne FinishImport : bâtiments, véhicules et vestiges nommés dans le script
            fi = sorted(set(re.findall(r"MET_(?:Building|Vehicle|Heritage)_[A-Za-z0-9]+(?:_[A-Z][0-9A-Za-z]*)*", txt)))
            fi = [n for n in fi if not re.search(r"_(Assets|Sandbox)$", n)]
            fi = [n for n in fi if not any(n != o and n.startswith(o + "_") for o in fi)]
        has_boxes = bool(BOX_RE.search(txt))
        mesh_coll = ("CanCollide = true" in txt or "collide = true" in txt) and not has_boxes
        cur = None
        occ = {}

        def get(n):
            return occ.setdefault(n, dict(file=fname, boxes=[], hidden=[], overlay=None,
                                          regime="Colliders" if has_boxes else ("maillage" if mesh_coll else "aucune")))
        for n in fi:
            get(n)
        for line in txt.splitlines():
            m = MODEL_RE.match(line)
            if m and (has_boxes or "colliders" in txt):
                cur = m.group(1)
                if cur in fi or "colliders = {" in txt or "COLLIDERS" in txt:
                    get(cur)
                continue
            b = BOX_RE.search(line)
            if b:
                tgt = cur if cur in occ else (fi[0] if len(fi) == 1 else cur)
                if tgt is None:
                    continue
                cf = [float(x) for x in b.group(2).split(",")]
                if len(cf) == 3:
                    cf += [1, 0, 0, 0, 1, 0, 0, 0, 1]
                size = [float(x) for x in b.group(3).split(",")]
                get(tgt)["boxes"].append(dict(name=b.group(1), cf=cf, size=size, truss="truss = true" in b.group(4)))
                continue
            if cur and cur in occ:
                h = HID_RE.search(line)
                if h:
                    occ[cur]["hidden"] = re.findall(r'"(\w+)"', h.group(1))
                o = OVER_RE.search(line)
                if o:
                    occ[cur]["overlay"] = o.group(1)
        for n, o in occ.items():
            specs.setdefault(n, []).append(o)
    return specs


def parse_fiches():
    out = {}
    paths = sorted(glob.glob(os.path.join(root, "docs", "reports", "import-*.md")))
    for path in paths:   # ordre des noms : la date en suffixe fait que la plus récente gagne
        cur = None
        for line in open(path, encoding="utf-8"):
            m = re.match(r"^##+ `(MET_\w+)`", line)
            if m:
                cur = m.group(1)
            c = re.search(r"Collisions : dossier `Colliders`, (\d+) Parts? invisibles? \(([^)]*)\)", line)
            if c and cur:
                out[cur] = dict(file=os.path.basename(path), n=int(c.group(1)),
                                names=[s.strip() for s in c.group(2).split(",") if s.strip()])
            elif cur and re.search(r"Collisions : aucune", line):
                out[cur] = dict(file=os.path.basename(path), n=0, names=[])
    return out


def fbx_map():
    out = {}
    for p in glob.glob(os.path.join(root, "assets", "models", "**", "*_parts.json"), recursive=True):
        try:
            d = json.load(open(p, encoding="utf-8"))
        except Exception:
            continue
        fbx = p[:-len("_parts.json")] + ".fbx"
        if isinstance(d, dict) and d.get("name") and os.path.exists(fbx):
            out.setdefault(d["name"], os.path.relpath(fbx, root).replace("\\", "/"))
    return out


def fmap_fallback(name, fmap):
    """Modèles anciens sans *_parts.json : FBX dont le nom de fichier normalisé égale le nom du modèle."""
    want = re.sub(r"[^a-z0-9]", "", name.lower().replace("met_", "", 1))
    for p in glob.glob(os.path.join(root, "assets", "models", "**", "*.fbx"), recursive=True):
        stem = os.path.splitext(os.path.basename(p))[0]
        if re.sub(r"[^a-z0-9]", "", stem.lower()) == want:
            return os.path.relpath(p, root).replace("\\", "/")
    best = None   # sinon : le plus long nom de fichier (>= 6 lettres) contenu dans le nom du modèle
    for p in glob.glob(os.path.join(root, "assets", "models", "**", "*.fbx"), recursive=True):
        stem = re.sub(r"[^a-z0-9]", "", os.path.splitext(os.path.basename(p))[0].lower())
        if len(stem) >= 6 and stem in want and (best is None or len(stem) > len(best[0])):
            best = (stem, os.path.relpath(p, root).replace("\\", "/"))
    return best[1] if best else None


def family(name, occ, specs):
    """Parts des modèles posés en même temps (étapes cumulatives `_1`, `_2`, habillages, blocs du grand chalet)."""
    sib = []
    m = re.match(r"^(.*)_(\d+)$", name)
    if m and int(m.group(2)) >= 2:
        sib += [f"{m.group(1)}_{k}" for k in range(1, int(m.group(2)))]
    if occ["overlay"]:
        sib.append(occ["overlay"])
        mo = re.match(r"^(.*)_(\d+)$", occ["overlay"])
        if mo:
            sib += [f"{mo.group(1)}_{k}" for k in range(1, int(mo.group(2)))]
    if name.endswith("_Trim"):
        sib += [n for n in specs if re.match(re.escape(name[:-5]) + r"_\d+$", n)]
    if name.startswith("MET_SummitChalet_0"):
        sib += [n for n in specs if n.startswith("MET_SummitChalet_0") and n != name]
    sib = [n for n in dict.fromkeys(sib) if n in specs and n != name]
    boxes = [b for n in sib for b in specs[n][-1]["boxes"]]
    return boxes, sib


def code_refs():
    names = set()
    for p in glob.glob(os.path.join(root, "src", "**", "*.luau"), recursive=True):
        names.update(re.findall(r"MET_\w+", open(p, encoding="utf-8").read()))
    return names


# --- géométrie -------------------------------------------------------------------------------------------------------
def clear():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.images):
        for d in list(coll):
            if d.users == 0:
                coll.remove(d)


def sample(model, rel, hidden):
    """Points échantillonnés (repère Roblox du pivot, studs) : pos, normale, aire, clé, groupe, caché."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=os.path.join(root, rel), axis_forward="-Z", axis_up="Y")
    objs = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    P, N, A, KEY, GRP, HID = [], [], [], [], [], []
    for o in objs:
        nm = o.name.split(".")[0]
        if not nm.startswith(model + "_"):
            continue
        rest = nm[len(model) + 1:]
        key = rest.rsplit("_", 1)[-1]
        grp = rest.rsplit("_", 1)[0] if "_" in rest else ""
        me = o.data
        me.calc_loop_triangles()
        nv, nt = len(me.vertices), len(me.loop_triangles)
        if nt == 0:
            continue
        co = np.empty(nv * 3)
        me.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3)
        mw = np.array(o.matrix_world)
        co = (co @ mw[:3, :3].T + mw[:3, 3]) / U
        tri = np.empty(nt * 3, dtype=np.int64)
        me.loop_triangles.foreach_get("vertices", tri)
        tri = tri.reshape(-1, 3)
        a, b, c = co[tri[:, 0]], co[tri[:, 1]], co[tri[:, 2]]
        cr = np.cross(b - a, c - a)
        area = 0.5 * np.linalg.norm(cr, axis=1)
        ok = area > 1e-6
        a, b, c, cr, area = a[ok], b[ok], c[ok], cr[ok], area[ok]
        nrm = cr / (2 * area[:, None])
        k = np.clip(np.ceil(area / 1.0), 1, 400).astype(int)
        idx = np.repeat(np.arange(len(area)), k)
        r1, r2 = RNG.random(len(idx)), RNG.random(len(idx))
        s1 = np.sqrt(r1)
        pts = (1 - s1)[:, None] * a[idx] + (s1 * (1 - r2))[:, None] * b[idx] + (s1 * r2)[:, None] * c[idx]
        P.append(pts @ C_RB.T)
        N.append(nrm[idx] @ C_RB.T)
        A.append((area / k)[idx])
        KEY += [key] * len(idx)
        GRP += [grp] * len(idx)
        hid = any(g == grp or grp.startswith(g + "_") or ("_" + g + "_") in ("_" + grp + "_") for g in hidden) if hidden else False
        HID += [hid] * len(idx)
    if not P:
        return None
    return dict(p=np.vstack(P), n=np.vstack(N), a=np.concatenate(A), key=np.array(KEY), grp=np.array(GRP),
                hid=np.array(HID, dtype=bool))


def inside(p, box, tol):
    cf = box["cf"]
    pos = np.array(cf[:3])
    R = np.array(cf[3:]).reshape(3, 3)
    loc = (p - pos) @ R
    half = np.array(box["size"]) / 2 + tol
    return np.all(np.abs(loc) <= half, axis=1)


def box_aabb(box):
    cf = box["cf"]
    R = np.array(cf[3:]).reshape(3, 3)
    half = np.abs(R) @ (np.array(box["size"]) / 2)
    pos = np.array(cf[:3])
    return pos - half, pos + half


def classify(s):
    y, ny = s["p"][:, 1], s["n"][:, 1]
    cls = np.full(len(y), "", dtype=object)
    vert = np.abs(ny) < 0.5
    up = ny >= 0.5
    slope = np.degrees(np.arccos(np.clip(ny, -1, 1)))
    cls[vert & (y >= 1.2) & (y <= 7)] = "mur"
    cls[vert & (y > 7)] = "mur haut"
    cls[up & (slope >= 10) & (slope <= 60) & (y >= 0.6) & (y <= 7)] = "rampe"
    cls[up & (slope < 10) & (y >= 1.2) & (y <= 7)] = "plateau"
    cls[up & (y > 7)] = "toit"
    soft = np.isin(s["key"], list(SOFT))
    cls[soft | s["hid"]] = ""
    return cls


IMPORTANT = ("mur", "rampe", "plateau")


def holes(s, cls, covered):
    out = []
    for c in ("mur", "rampe", "plateau", "mur haut", "toit"):
        m = (cls == c) & ~covered
        if not m.any():
            continue
        cells = {}
        for i in np.nonzero(m)[0]:
            cells.setdefault(tuple(np.floor(s["p"][i] / CELL).astype(int)), []).append(i)
        seen = set()
        for start in cells:
            if start in seen:
                continue
            comp, stack = [], [start]
            seen.add(start)
            while stack:
                q = stack.pop()
                comp += cells[q]
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        for dz in (-1, 0, 1):
                            nb = (q[0] + dx, q[1] + dy, q[2] + dz)
                            if nb in cells and nb not in seen:
                                seen.add(nb)
                                stack.append(nb)
            comp = np.array(comp)
            area = float(s["a"][comp].sum())
            if area < (2.0 if c in IMPORTANT else 8.0):
                continue
            lo, hi = s["p"][comp].min(axis=0), s["p"][comp].max(axis=0)
            size = np.maximum(hi - lo, 1.0)
            ctr = (lo + hi) / 2
            keys, cnt = np.unique(s["key"][comp], return_counts=True)
            grps, gc = np.unique(s["grp"][comp], return_counts=True)
            out.append(dict(cls=c, area=round(area, 1), center=[round(float(v), 2) for v in ctr],
                            size=[round(float(v), 2) for v in size], key=str(keys[cnt.argmax()]),
                            group=str(grps[gc.argmax()])))
    out.sort(key=lambda h: (h["cls"] not in IMPORTANT, -h["area"]))
    return out


def audit_model(name, occ, rel, base_boxes):
    r = dict(model=name, file=occ["file"], regime=occ["regime"], fbx=rel, overlay=occ["overlay"],
             n_boxes=len(occ["boxes"]), issues=[], holes=[], coverage={})
    for b in occ["boxes"]:
        sz = b["size"]
        if min(sz) <= 0:
            r["issues"].append(("erreur", f"`{b['name']}` : taille nulle ou négative {sz}"))
        elif min(sz) < 0.05:
            r["issues"].append(("important", f"`{b['name']}` : très mince ({min(sz):.3f} stud)"))
        elif min(sz) < 0.2:
            r["issues"].append(("mineur", f"`{b['name']}` : mince ({min(sz):.2f} stud, < 0,2)"))
        lo, hi = box_aabb(b)
        if hi[1] < 0:
            r["issues"].append(("important", f"`{b['name']}` : entièrement sous le sol"))
    names = [b["name"] for b in occ["boxes"]]
    dup = {n for n in names if names.count(n) > 1}
    if dup:
        r["issues"].append(("mineur", "noms en double : " + ", ".join(sorted(dup))))
    if rel is None:
        r["issues"].append(("info", "FBX introuvable (pas de *_parts.json) : couverture non mesurée"))
        return r
    clear()
    s = sample(name, rel, occ["hidden"])
    if s is None:
        r["issues"].append(("info", "aucune pièce lue dans le FBX"))
        return r
    vis = ~s["hid"] & ~np.isin(s["key"], ["Anchor"])
    lo, hi = s["p"][vis].min(axis=0), s["p"][vis].max(axis=0)
    r["bbox"] = [[round(float(v), 2) for v in lo], [round(float(v), 2) for v in hi]]
    dims = hi - lo
    exempt = bool(EXEMPT.search(name))
    small = dims[1] < 2.5 or max(dims[0], dims[2]) < 1.5
    mounted = bool(MOUNTED.search(name))
    r["kind"] = "exempté" if exempt else ("habillage" if occ["overlay"] else ("pièce montée" if mounted else
                                                                             ("petit objet" if small else "solide")))
    if mounted and not exempt and not occ["overlay"]:
        r["issues"].append(("info", "pièce montée : collision portée par l'assemblage (vérifier sur la maison ou le mur)"))
        exempt = True
    boxes = occ["boxes"] + (base_boxes or [])
    covered = np.zeros(len(s["a"]), dtype=bool)
    for b in boxes:
        covered |= inside(s["p"], b, TOL)
    # chaque Part : vide, ou seulement sur un groupe caché, ou qui dépasse
    for b in occ["boxes"]:
        inn = inside(s["p"], b, 0.5)
        if not inn.any():
            r["issues"].append(("important", f"`{b['name']}` : ne contient aucune géométrie (mur invisible)"))
        elif not (inn & ~s["hid"]).any():
            r["issues"].append(("important", f"`{b['name']}` : ne couvre qu'un groupe caché par défaut (mur invisible)"))
        blo, bhi = box_aabb(b)
        over = max(float(np.max(lo - blo)), float(np.max(bhi - hi)), 0.0)
        if over > 2.0:
            r["issues"].append(("mineur", f"`{b['name']}` : dépasse l'objet de {over:.1f} studs"))
    if r["kind"] in ("exempté", "petit objet", "pièce montée"):
        if r["kind"] == "petit objet" and not occ["boxes"] and dims[1] >= 1.5 and max(dims[0], dims[2]) >= 1.0:
            r["issues"].append(("info", f"petit objet sans collision ({dims[0]:.1f} × {dims[1]:.1f} × {dims[2]:.1f})"))
        return r
    cls = classify(s)
    for c in ("mur", "rampe", "plateau", "mur haut", "toit"):
        m = cls == c
        if m.any():
            tot = float(s["a"][m].sum())
            r["coverage"][c] = [round(tot, 1), round(100 * float(s["a"][m & covered].sum()) / tot, 1)]
    if r["kind"] == "solide" and not occ["boxes"]:
        r["issues"].append(("erreur" if occ["regime"] != "maillage" else "important",
                            "aucune Part de collision" + (" (collisions par maillage, ancien régime)" if occ["regime"] == "maillage" else "")))
    r["holes"] = [] if occ["regime"] == "maillage" else holes(s, cls, covered)
    if occ["regime"] == "maillage":
        r["coverage"] = {}
    return r


def main():
    specs = parse_finish()
    fiches = parse_fiches()
    fmap = fbx_map()
    refs = code_refs()
    results = []
    names = sorted(specs)
    if ONLY:
        names = [n for n in names if re.search(ONLY, n)]
    for name in names:
        for occ in specs[name]:
            base, fam = family(name, occ, specs)
            if name.endswith("_Trim") and not occ["overlay"]:
                occ = dict(occ, overlay=name[:-5] + "_*")
            try:
                r = audit_model(name, occ, fmap.get(name) or fmap_fallback(name, fmap), base)
                r["family"] = fam
            except Exception as e:  # une erreur sur un modèle n'arrête pas l'audit
                r = dict(model=name, file=occ["file"], regime=occ["regime"], fbx=fmap.get(name), n_boxes=len(occ["boxes"]),
                         issues=[("info", f"erreur de lecture : {e}")], holes=[], coverage={}, kind="?")
            r["in_code"] = name in refs
            r["dup_files"] = [o["file"] for o in specs[name]] if len(specs[name]) > 1 else []
            f = fiches.get(name)
            if f is not None and r.get("regime") == "Colliders":
                spec_names = [b["name"] for b in occ["boxes"]]
                if sorted(f["names"]) != sorted(spec_names):
                    miss = sorted(set(spec_names) - set(f["names"]))
                    extra = sorted(set(f["names"]) - set(spec_names))
                    r["issues"].append(("mineur", f"fiche {f['file']} différente du script ({f['n']} Parts dans la fiche, "
                                                  f"{len(spec_names)} dans le script ; absentes de la fiche : {', '.join(miss) or '—'} ; "
                                                  f"en trop : {', '.join(extra) or '—'})"))
            r["fiche"] = f["file"] if f else None
            results.append(r)
            imp = sum(1 for h in r["holes"] if h["cls"] in IMPORTANT)
            print(f"AUDIT {name} [{r.get('kind')}] boxes={r['n_boxes']} holes={imp}/{len(r['holes'])} "
                  f"issues={len(r['issues'])} cov={r['coverage'].get('mur')}", flush=True)
    out = os.path.join(root, "docs", "reports", "audit-collisions-art-2026-12-09.json")
    if not ONLY:
        with open(out, "w", encoding="utf-8") as f:
            json.dump(dict(tol=TOL, cell=CELL, models=results), f, indent=1, ensure_ascii=False)
    print(f"AUDIT_DONE models={len(results)} files={len(glob.glob(os.path.join(root, 'tools/blender/finish_*_studio.luau')))} "
          f"unmapped={sum(1 for r in results if r.get('fbx') is None)}", flush=True)


main()
