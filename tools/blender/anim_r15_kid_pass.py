# anim_r15_kid_pass.py : ENFANT VISITEUR « monde vivant » (lot Art 2, DEC-103, DEC-115, 2026-12-10) : forfait tenu a la main
# (petite carte plastifiee avec cordon, surface vierge : le texte est pose par le jeu, DEC-050) et 2 animations R15.
# Proprietaire : art-blender-artist. Meme chaine que anim_r15_basics.py (rig r15_rig.py, outils r15_anim.py, export
# export_r15_animation.py -> .model.json puis rojo build .rbxm), dans un script a part. Rien a la main, rien de copie.
#
# Usage : blender --background --factory-startup --python tools/blender/anim_r15_kid_pass.py -- <racine> <Mode> [--preview]
#   <Mode> : Pass (forfait : FBX, relecture, gros plan, finition Studio) | Run | ShowPass
# Sorties : Pass -> assets/models/characters/kid_skipass.fbx, kid_skipass_preview.png,
#             tools/blender/finish_monde_vivant_kid_studio.luau, assets/models/characters/kid_skipass_summary.json ;
#           Run / ShowPass -> assets/blender/characters/anim_kid_<mode>.blend (armature « R15 » avec met_anim_*) ;
#             avec --preview : assets/animations/monde_vivant/preview/<Nom>.mp4 et <Nom>_planche.png ; ShowPass ajoute la
#             planche de controle assets/models/characters/kid_skipass_sheet.png (enfant + avatar de 5 studs).
# Export : blender --background --factory-startup <blend> --python tools/blender/export_r15_animation.py -- <racine>
#            --out-dir assets/animations/monde_vivant
#
# L'enfant du jeu est un gabarit R15 (CharacterRigs, Players:CreateHumanoidModelFromDescriptionAsync) reduit par
# Model:ScaleTo : les animations sont faites sur le rig R15 a l'echelle 1 (seules les rotations et une petite translation
# du bassin comptent), l'apercu montre l'enfant a l'echelle du gabarit Child (scale 0,75, hauteur 0,9, largeur 0,8).
import bpy, bmesh, sys, os, math, json
from mathutils import Vector, Matrix, Euler, Quaternion

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import r15_rig as RIG
import r15_anim as A

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
pos = [a for a in argv if not a.startswith("--")]
root = os.path.abspath(pos[0] if pos else os.getcwd())
MODE = pos[1] if len(pos) > 1 else "Pass"
U = A.U
TAU = 2 * math.pi
PASS = "MET_Prop_SkiPass_A"
KID_SCALE = (0.75 * 0.8, 0.75 * 0.8, 0.75 * 0.9)      # apercu : gabarit Child (scale 0,75 ; largeur 0,8 ; hauteur 0,9)
KID_LOOK = {"Jacket": "F2701D", "JacketLight": "F6F2EA", "Pants": "1B2A4E", "Boot": "2B2D33", "Hair": "6B4226"}
CDIR = os.path.join(root, "assets", "models", "characters")
ADIR = os.path.join(root, "assets", "animations", "monde_vivant")
SIDES = ((-1, "Left"), (1, "Right"))

# ------------------------------------------------------------------------------------------------- forfait
# Repere du modele (studs, Blender) : x droite, y AVANT (face imprimable de la carte), z haut ; origine au milieu du bas de
# la carte (point de prise). Carte 0,70 x 0,46 ; pochette coloree 0,80 x 0,56 avec languette ; cordon en boucle au-dessus.
# Plus grand qu'un vrai forfait (8,6 x 5,4 cm) : lisible a 20 studs dans la main d'un enfant reduit a 0,6 (planche).
CARD_W, CARD_H, CARD_T = 0.98, 0.64, 0.035
FRAME_W, FRAME_H, FRAME_T = 1.10, 0.78, 0.07
TAB_W, TAB_H = 0.26, 0.13
GRIP_Z = 0.1                        # les doigts tiennent le bas de la carte (0,1 stud au-dessus du bas de la pochette)
# Place dans la main droite R15 (repere de la piece RightHand, studs, axes Roblox, rig a l'echelle 1) :
# pivot du forfait = main * CFrame.new(0, HAND_Y, 0) * CFrame.Angles(pi, 0, 0) : la carte part vers le bout des doigts (-Y de
# la main), sa face imprimable du cote +Z de la main (vers l'avant quand le bras est leve pour montrer le forfait).
HAND_Y = -0.02


def rrect(w, h, r, n=3):
    """Rectangle arrondi (x, z) centre, sens trigonometrique."""
    pts = []
    for cx, cz, a0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for k in range(n + 1):
            a = math.radians(a0 + 90 * k / n)
            pts.append((cx + r * math.cos(a), cz + r * math.sin(a)))
    return pts


def slab(bm, outline, y0, y1, zoff, hole=None):
    """Plaque extrudee le long de Y (epaisseur y0..y1) d'un contour (x, z), percee d'un contour `hole` (meme nombre de points)."""
    def ring(o, y):
        return [bm.verts.new((x * U, y * U, (z + zoff) * U)) for x, z in o]
    a, b = ring(outline, y0), ring(outline, y1)
    n = len(outline)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    if hole is None:
        bm.faces.new(list(reversed(a)))
        bm.faces.new(b)
    else:
        ha, hb = ring(hole, y0), ring(hole, y1)
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((ha[j], ha[i], hb[i], hb[j]))
            bm.faces.new((a[j], a[i], ha[i], ha[j]))
            bm.faces.new((b[i], b[j], hb[j], hb[i]))


def obj_from_bm(name, bm, key, coll):
    import met_kit as K
    me = bpy.data.meshes.new(name)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(K.material(key))
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    return ob


def build_pass(coll):
    """3 MeshParts : carte vierge (White), pochette coloree recolorable (Accent), cordon (Red)."""
    zc = FRAME_H / 2
    bm = bmesh.new()
    slab(bm, rrect(CARD_W, CARD_H, 0.07), -CARD_T / 2, CARD_T / 2, zc)
    card = obj_from_bm(f"{PASS}_White", bm, "White", coll)
    bm = bmesh.new()
    outer = rrect(FRAME_W, FRAME_H, 0.11)
    inner = rrect(CARD_W - 0.06, CARD_H - 0.06, 0.05)
    slab(bm, outer, -FRAME_T / 2, -CARD_T / 2 - 0.002, zc)                       # dos de la pochette (plein)
    slab(bm, outer, CARD_T / 2 + 0.002, FRAME_T / 2, zc, hole=inner)              # cadre avant (fenetre sur la carte)
    tab = [(TAB_W / 2, 0), (TAB_W / 2 - 0.04, TAB_H), (-TAB_W / 2 + 0.04, TAB_H), (-TAB_W / 2, 0)]
    slab(bm, tab, -FRAME_T / 2, FRAME_T / 2, FRAME_H - 0.03)                     # languette percee par le cordon
    frame = obj_from_bm(f"{PASS}_Accent", bm, "Accent", coll)
    # cordon : boucle ovale dans le plan de la carte, qui passe dans la languette ; petit fermoir
    bm = bmesh.new()
    cz, rx, rz, rt, nseg, nside = FRAME_H + TAB_H + 0.22, 0.15, 0.32, 0.03, 14, 6
    rings = []
    for i in range(nseg):
        a = TAU * i / nseg
        c = Vector((rx * math.sin(a), 0, cz - rz * math.cos(a)))
        tng = Vector((rx * math.cos(a), 0, rz * math.sin(a))).normalized()
        nrm = Vector((0, 1, 0)).cross(tng).normalized()
        ring = []
        for k in range(nside):
            b = TAU * k / nside
            p = c + nrm * (rt * math.cos(b)) + Vector((0, 1, 0)) * (rt * math.sin(b))
            ring.append(bm.verts.new(p * U))
        rings.append(ring)
    for i in range(nseg):
        r0, r1 = rings[i], rings[(i + 1) % nseg]
        for k in range(nside):
            bm.faces.new((r0[k], r0[(k + 1) % nside], r1[(k + 1) % nside], r1[k]))
    clasp = [(0.06, 0), (0.06, 0.12), (-0.06, 0.12), (-0.06, 0)]
    slab(bm, clasp, -0.045, 0.045, cz + rz - 0.07)
    cord = obj_from_bm(f"{PASS}_Red", bm, "Red", coll)
    for o in (card, frame, cord):
        for p in o.data.polygons:
            p.use_smooth = o is cord
    return [card, frame, cord]


def pass_bounds(objs):
    import met_kit as K
    mn, mx = K.world_bbox(objs)
    return mn, mx


def write_pass_finish(info):
    lines = r'''--!strict
-- finish_monde_vivant_kid_studio.luau : finition du forfait de l'enfant visiteur (lot Art 2, DEC-103, DEC-050).
-- Genere par tools/blender/anim_r15_kid_pass.py (ne pas modifier a la main). Proprietaire : art-blender-artist.
-- A lancer par le Studio Director APRES l'envoi Open Cloud et FinishImport (accord du createur, DEC-025), sur la SELECTION
-- (le modele MET_Prop_SkiPass_A range par FinishImport). Pose : couleurs (carte blanche vierge, pochette recolorable,
-- cordon rouge), aucune collision, Part `Markers` avec l'Attachment `Grip` (point tenu par les doigts), attribut
-- `HandOffset` (CFrame, rig R15 a l'echelle 1) et SurfaceGui VIERGE `PassGui` sur la face imprimable de la carte :
-- le jeu y ecrit le texte (TextLabel `Title` et `Sub`, vides ; DEC-050 : aucun nom ni logo modelise).
-- Utilisation par le code (enfant R15 reduit par Model:ScaleTo(s)) :
--   local pass = template:Clone() ; pass:ScaleTo(s)
--   pass:PivotTo(hand.CFrame * scaleCF(pass:GetAttribute("HandOffset"), s)) ; souder chaque piece a la main (WeldConstraint),
--   Anchored = false, Massless = true. scaleCF : meme rotation, position multipliee par s.
local NAME = "MET_Prop_SkiPass_A"
local GRIP = Vector3.new(0, __GRIP__, 0) -- studs, repere du pivot (bas de la pochette, au centre)
local HAND_OFFSET = CFrame.new(0, __HANDY__, 0) * CFrame.Angles(math.pi, 0, 0) -- pivot du forfait dans le repere de RightHand
local COLORS: { [string]: { Color3 | Enum.Material } } = {
	White = { Color3.fromHex("F7F7F2"), Enum.Material.SmoothPlastic },
	Accent = { Color3.fromHex("2F6FD6"), Enum.Material.SmoothPlastic }, -- recolorable par le code (couleur du palier, du visiteur)
	Red = { Color3.fromHex("C8282E"), Enum.Material.Fabric },
}

local function finish(model: Model): string
	local pivot = model:GetPivot()
	local card: MeshPart? = nil
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			local key = string.match(d.Name, "_(%a+)$")
			local c = key and COLORS[key]
			if c then
				d.Color = c[1] :: Color3
				d.Material = c[2] :: Enum.Material
			end
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.CastShadow = false
			if key == "White" then
				card = d
			end
		end
	end
	if model:FindFirstChild("Markers") then
		return NAME .. " : deja fini, rien change"
	end
	if not card then
		return NAME .. " : carte (_White) introuvable"
	end
	local markers = Instance.new("Part")
	markers.Name = "Markers"
	markers.Size = Vector3.new(0.1, 0.1, 0.1)
	markers.Transparency = 1
	markers.Anchored = true
	markers.CanCollide, markers.CanTouch, markers.CanQuery = false, false, false
	markers.CFrame = pivot
	markers.Parent = model
	local grip = Instance.new("Attachment")
	grip.Name = "Grip"
	grip.Position = GRIP
	grip.Parent = markers
	model:SetAttribute("HandOffset", HAND_OFFSET)
	-- face imprimable : la face de la carte qui regarde l'avant du modele (-Z du pivot)
	local best, bestDot = Enum.NormalId.Front, -2
	for _, n in Enum.NormalId:GetEnumItems() do
		local w = (card :: MeshPart).CFrame:VectorToWorldSpace(Vector3.FromNormalId(n))
		local dot = w:Dot(pivot.LookVector)
		if dot > bestDot then
			best, bestDot = n, dot
		end
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "PassGui"
	gui.Face = best
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 200
	gui.LightInfluence = 1
	gui.Parent = card
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Size = UDim2.fromScale(0.9, 0.42)
	title.Position = UDim2.fromScale(0.05, 0.12)
	title.TextScaled = true
	title.Text = ""
	title.Parent = gui
	local sub = Instance.new("TextLabel")
	sub.Name = "Sub"
	sub.BackgroundTransparency = 1
	sub.Size = UDim2.fromScale(0.9, 0.28)
	sub.Position = UDim2.fromScale(0.05, 0.6)
	sub.TextScaled = true
	sub.Text = ""
	sub.Parent = gui
	return string.format("%s : face imprimable %s (produit %.2f), Grip, HandOffset, PassGui vierge", NAME, best.Name, bestDot)
end

local n = 0
for _, m in game:GetService("Selection"):Get() do
	if m:IsA("Model") and m.Name == NAME then
		print("[MET] " .. finish(m))
		n += 1
	end
end
print("[MET] forfait de l'enfant : modeles finis :", n)
'''
    lines = lines.replace("__GRIP__", f"{info['grip_studs']:.3f}").replace("__HANDY__", f"{HAND_Y:.3f}")
    out = os.path.join(root, "tools", "blender", "finish_monde_vivant_kid_studio.luau")
    with open(out, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(lines)
    print("FINISH", os.path.relpath(out, root), flush=True)


def mode_pass():
    import met_kit as K
    sc = K.reset_scene()
    coll = sc.collection
    objs = build_pass(coll)
    mn, mx = pass_bounds(objs)
    print(f"PASS_BUILT tris={sum(K.tri_count(o) for o in objs)} {[(o.name, K.tri_count(o)) for o in objs]} "
          f"bbox_m=({mn.x:.4f},{mn.y:.4f},{mn.z:.4f})..({mx.x:.4f},{mx.y:.4f},{mx.z:.4f})", flush=True)
    fbx = os.path.join(CDIR, "kid_skipass.fbx")
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="-Z", axis_up="Y", object_types={"MESH"}, mesh_smooth_type="FACE",
                             use_mesh_modifiers=False, bake_anim=False, path_mode="AUTO")
    keep = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=fbx, axis_forward="-Z", axis_up="Y")
    new = [o for o in bpy.data.objects if o not in keep and o.type == "MESH"]
    rmn, rmx = K.world_bbox(new)
    d = (rmx - rmn) / U
    info = dict(model=PASS, parts={o.name.split(".")[0]: K.tri_count(o) for o in new}, triangles=sum(K.tri_count(o) for o in new),
                size_studio=[round(d.x, 3), round(d.z, 3), round(d.y, 3)], min_z=round(rmn.z, 5),
                bbox_center_xy=[round((rmn.x + rmx.x) / 2, 5), round((rmn.y + rmx.y) / 2, 5)], grip_studs=GRIP_Z,
                hand_offset=f"CFrame.new(0, {HAND_Y}, 0) * CFrame.Angles(math.pi, 0, 0)",
                card_studs=[CARD_W, CARD_H, CARD_T], fbx=os.path.relpath(fbx, root).replace(os.sep, "/"))
    print(f"FBX_REREAD kid_skipass {info}", flush=True)
    for o in new:
        bpy.data.objects.remove(o, do_unlink=True)
    json.dump(info, open(os.path.join(CDIR, "kid_skipass_summary.json"), "w", encoding="utf-8"), indent=1)
    write_pass_finish(info)
    # gros plan (rendu court)
    K.setup_render(sc, res=(520, 520), samples=24)
    K.add_ground(sc, 20, z=-0.3 * U)
    for o in objs:
        o.rotation_euler = (0, 0, math.radians(-20))
    cam = K.frame_camera(sc, mn, mx, direction=(0.35, 1.3, 0.35), lens=60, margin=1.25, aspect=1.0)
    K.render_to(sc, os.path.join(CDIR, "kid_skipass_preview.png"))
    print("RENDER", os.path.relpath(os.path.join(CDIR, "kid_skipass_preview.png"), root), flush=True)


# ------------------------------------------------------------------------------------------------- outils d'animation
def smooth(u):
    u = min(max(u, 0.0), 1.0)
    return u * u * (3 - 2 * u)


def bump(t, t0, t1):
    if t <= t0 or t >= t1:
        return 0.0
    return math.sin(math.pi * (t - t0) / (t1 - t0)) ** 2


def hermite(keys, t):
    """Courbe lisse passant par les cles (t, v), tangente nulle aux extremites et sur les tenues."""
    ks = sorted(keys)
    if t <= ks[0][0]:
        return ks[0][1]
    if t >= ks[-1][0]:
        return ks[-1][1]
    i = max(j for j in range(len(ks) - 1) if ks[j][0] <= t)
    (t1, v1), (t2, v2) = ks[i], ks[i + 1]
    h = t2 - t1
    u = (t - t1) / h
    m1 = (v2 - ks[i - 1][1]) / (t2 - ks[i - 1][0]) * h if i > 0 and abs(v1 - ks[i - 1][1]) > 1e-9 else 0.0
    m2 = (ks[i + 2][1] - v1) / (ks[i + 2][0] - t1) * h if i + 2 < len(ks) and abs(ks[i + 2][1] - v2) > 1e-9 else 0.0
    return (2 * u ** 3 - 3 * u ** 2 + 1) * v1 + (u ** 3 - 2 * u ** 2 + u) * m1 + (-2 * u ** 3 + 3 * u ** 2) * v2 + (u ** 3 - u ** 2) * m2


def rot_deg(rx=0.0, ry=0.0, rz=0.0):
    return Euler((math.radians(rx), math.radians(ry), math.radians(rz)), "XYZ").to_matrix()


def key_world(ob, f, loc_studs, rot_matrix=None):
    ob.location = Vector(loc_studs) * U
    ob.keyframe_insert("location", frame=f)
    if rot_matrix is not None:
        ob.rotation_mode = "XYZ"
        ob.rotation_euler = rot_matrix.to_euler("XYZ", ob.rotation_euler)
        ob.keyframe_insert("rotation_euler", frame=f)


def deform(arm, bone):
    pb = arm.pose.bones[bone]
    return pb.matrix @ pb.bone.matrix_local.inverted()


def follow(arm, bone, pt):
    return (deform(arm, bone) @ (Vector(pt) * U)) / U


# ------------------------------------------------------------------------------------------------- scene commune
def setup_rig():
    global sc, arm, J, ANKLE_Z, FOOT_REST
    sc = A.new_scene(root)
    keep = dict(RIG.PALETTE)
    RIG.PALETTE.update(KID_LOOK)
    arm, parts = RIG.build("R15")
    RIG.PALETTE.clear()
    RIG.PALETTE.update(keep)
    RIG._mat.__defaults__[0].clear()                 # le cache des matieres ne doit pas resservir l'orange a l'avatar adulte
    J = {k: Vector((v.x, -v.z, v.y)) for k, v in RIG.joints().items()}
    ANKLE_Z = J["RightFoot"].z
    FOOT_REST = {s: arm.data.bones[f"{side}Foot"].matrix_local.to_3x3() for s, side in SIDES}


def foot_rot(s, pitch=0.0, roll=0.0, yaw=0.0):
    return rot_deg(pitch, roll, yaw) @ FOOT_REST[s]


def make_leg_ik(pole_y=4.0, pole_z=1.6):
    ft, kp = {}, {}
    for s, side in SIDES:
        ft[s] = A.empty(f"IK_Foot{side}", (s * 0.5, 0, ANKLE_Z))
        kp[s] = A.empty(f"Pole_Knee{side}", (s * 0.55, pole_y, pole_z))
        A.ik(arm, f"{side}LowerLeg", ft[s], kp[s])
        A.copy_rot(arm, f"{side}Foot", ft[s])
    return ft, kp


def bake_legs(ft, kp, frames):
    for s, side in SIDES:
        miss = A.bake_two_bone(arm, f"{side}UpperLeg", f"{side}LowerLeg", ft[s], kp[s], frames)
        print(f"LEG_IK {side} ecart_max_cheville_cible={miss:.3f} studs", flush=True)


def finish(name, n_end, loop, priority):
    arm["met_anim_name"] = name
    arm["met_anim_start"], arm["met_anim_end"] = 1, n_end
    arm["met_anim_loop"] = loop
    arm["met_anim_priority"] = priority
    sc.frame_start, sc.frame_end = 1, n_end


def attach_pass(objs):
    """Forfait dans la main droite : pivot = main * (0, HAND_Y, 0) * Angles(pi, 0, 0) (repere Roblox de la piece) ;
    au repos la piece RightHand n'a pas de rotation : en Blender, retournement de 180 degres autour de X."""
    C = RIG.centers()
    hc = RIG.rb(C["RightHand"] + Vector((0, HAND_Y, 0)))
    M = Matrix.Translation(hc) @ Matrix.Rotation(math.pi, 4, "X")
    for o in objs:
        o.matrix_world = M
        bpy.context.view_layer.update()
        mw = o.matrix_world.copy()
        o.parent = arm
        o.parent_type = "BONE"
        o.parent_bone = "RightHand"
        bpy.context.view_layer.update()
        o.matrix_world = mw


# ================================================================================================= COURSE DE L'ENFANT
def clip_run():
    """L'enfant court vers le joueur, tout content : petits pas rapides (cadence d'enfant, 16 images), gros rebond, buste
    droit, tete relevee (il regarde le joueur, plus grand), bras qui moulinent un peu sur les cotes (coudes ouverts), le
    bras droit (forfait) monte un peu plus haut devant. Pieds a plat compenses (repos du pied R15). Boucle 0,533 s."""
    N = 16
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    shift = lambda f: (f - 1 + N // 2) % N + 1
    ft, kp = make_leg_ik(pole_y=4.0, pole_z=1.6)
    # pied droit : image -> (avant, levee de la cheville, bascule du pied en degres, > 0 pointe en l'air)
    FOOT = {1: (0.55, 0.0, 8), 3: (0.183, 0.0, 0), 5: (-0.183, 0.0, 0), 7: (-0.55, 0.22, -30), 9: (-0.8, 0.66, -55),
            11: (-0.08, 0.95, -32), 13: (0.58, 0.72, -6), 15: (0.7, 0.22, 6)}
    for s, _ in SIDES:
        keys = {(f if s > 0 else shift(f)): v for f, v in FOOT.items()}
        keys[N + 1] = keys[1]
        for f in sorted(keys):
            y, dz, pitch = keys[f]
            key_world(ft[s], f, (s * 0.5, y, ANKLE_Z + dz), foot_rot(s, pitch, 0, 0))
    BOUNCE = {1: -0.12, 3: -0.32, 5: -0.14, 7: -0.01, 8: 0.02}
    TWIST = {1: 9, 5: 0, 9: -9, 13: 0, 17: 9}
    for f in frames:
        t = t_of(f)
        ph = (f - 1) % 8 + 1
        b = BOUNCE.get(ph)
        if b is None:
            ks = sorted(BOUNCE.items()) + [(9, BOUNCE[1])]
            b = hermite([(k, v) for k, v in ks], ph)
        tw = hermite(sorted(TWIST.items()), f)
        A.key_loc(arm, "LowerTorso", t, 0, 0.1, b)
        A.key_rot(arm, "LowerTorso", t, -9, 0, tw)
        A.key_rot(arm, "UpperTorso", t, -6 + 2 * (b + 0.1), 2.5 * math.sin(TAU * (f - 1) / N), -1.3 * tw)
        A.key_rot(arm, "Head", t, 17 - 3 * (b + 0.1), 0, 0.5 * tw)
    UPPER = {1: -48, 3: -54, 5: -34, 7: 8, 9: 36, 11: 44, 13: 30, 15: -8, 17: -48}
    ELBOW = {1: 38, 3: 32, 5: 44, 7: 60, 9: 68, 11: 72, 13: 64, 15: 48, 17: 38}
    for s, side in SIDES:
        for f in frames:
            src = f if s > 0 else shift(f)
            src = src if src <= N else 1
            u = hermite(sorted(UPPER.items()), src)
            e = hermite(sorted(ELBOW.items()), src)
            extra = 8 if (s > 0 and u > 0) else 0                 # le bras du forfait monte un peu plus haut devant
            A.key_rot(arm, f"{side}UpperArm", t_of(f), u + extra, -s * 22, s * 6)
            A.key_rot(arm, f"{side}LowerArm", t_of(f), e, 0, 0)
            A.key_rot(arm, f"{side}Hand", t_of(f), 8, 0, 0)
    A.make_cyclic([arm] + list(ft.values()))
    bake_legs(ft, kp, frames)
    A.make_cyclic([arm])
    finish("Kid_RunEager", N + 1, True, "Movement")
    stance = (FOOT[1][0] - FOOT[7][0]) / (6 / A.FPS)
    print(f"RUN ground_speed={stance:.3f} studs/s a vitesse 1 (rig echelle 1)", flush=True)
    return N, t_of


# ================================================================================================= MONTRE SON FORFAIT
SHOW_HOLD = 2.45


def clip_show():
    """Il tend et montre fierement son forfait : petite anticipation (il se ramasse, forfait serre contre la poitrine,
    0,28 s), il le brandit devant lui a hauteur du visage (0,72 s, leger depassement), face imprimable tournee vers le
    joueur et un peu vers le haut ; main gauche sur la hanche, torse bombe, menton leve ; deux petits rebonds de fierte
    et le forfait qui frétille, coup d'oeil au forfait puis retour vers le joueur ; pose tenue des 2,0 s. 2,5 s (75 images),
    sans boucle, Action. Garder la pose : TimePosition 2,45 puis AdjustSpeed(0)."""
    N = 75
    frames = range(1, N + 2)
    t_of = lambda f: (f - 1) / A.FPS
    ft, kp = make_leg_ik()
    ht, ep = {}, {}
    for s, side in SIDES:
        ht[s] = A.empty(f"IK_Hand{side}", tuple(J[f"{side}Hand"]))
        ep[s] = A.empty(f"Pole_Elbow{side}", (s * 2.6, -1.0, 2.6))
    ANT = [(0.0, 0.0), (0.12, 0.25), (0.28, 1.0), (0.45, 0.35), (0.6, 0.0), (2.5, 0.0)]
    SHOW = [(0.0, 0.0), (0.28, 0.0), (0.72, 1.06), (0.86, 1.0), (2.5, 1.0)]
    AKIMBO = [(0.0, 0.0), (0.3, 0.0), (0.85, 1.0), (2.5, 1.0)]
    REST_R, REST_L = tuple(J["RightHand"]), tuple(J["LeftHand"])
    CHEST_R = (0.5, 0.75, 3.0)
    SHOW_R = (1.0, 1.35, 3.85)
    HIP_L = (-1.28, -0.1, 2.35)

    def lerp3(a, b, k):
        return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))

    def proud(t):
        return 0.04 * (bump(t, 0.95, 1.4) + bump(t, 1.4, 1.85))

    for f in frames:
        t = t_of(f)
        an, sh, ak = hermite(ANT, t), hermite(SHOW, t), hermite(AKIMBO, t)
        glance = bump(t, 0.62, 1.35)
        A.key_loc(arm, "LowerTorso", t, 0.02 * sh, -0.04 * an + 0.03 * sh, -0.14 * an + 0.03 * bump(t, 0.45, 0.85) + proud(t))
        A.key_rot(arm, "LowerTorso", t, -6 * an + 2 * sh, 0, 4 * sh)
        A.key_rot(arm, "UpperTorso", t, -9 * an + 6 * sh, -2 * sh, 6 * sh)
        A.key_rot(arm, "Head", t, -8 * an + 9 * sh + 120 * proud(t), -6 * sh, -22 * glance)
        for s, side in SIDES:
            key_world(ft[s], f, (s * 0.5, 0.0, ANKLE_Z), foot_rot(s, 0, 0, -s * 6))
        A.key_rot(arm, "LeftHand", t, 0, 0, -20 * ak)
        # main droite : repos -> poitrine (anticipation) -> brandi
        if t < 0.28:
            w = lerp3(REST_R, CHEST_R, hermite(ANT[:3], t))
        else:
            w = lerp3(CHEST_R, SHOW_R, max(0.0, min(sh, 1.06)))
            w = (w[0], w[1], w[2] + proud(t) * 1.5)
        key_world(ht[1], f, w)
        key_world(ep[1], f, lerp3((2.6, -1.0, 2.6), (2.2, -0.2, 2.9), sh))
        wl = lerp3(REST_L, HIP_L, ak)
        key_world(ht[-1], f, wl)
        key_world(ep[-1], f, lerp3((-2.6, -1.0, 2.6), (-2.7, -1.6, 3.1), ak))
    for s, side in SIDES:
        miss = A.bake_two_bone(arm, f"{side}UpperArm", f"{side}LowerArm", ht[s], ep[s], frames)
        print(f"ARM_IK {side} ecart_max_poignet_cible={miss:.3f} studs", flush=True)
    bake_legs(ft, kp, frames)
    # orientation de la main droite : la carte regarde l'avant et un peu le haut, cordon en l'air, petit fretillement
    front_t = Vector((0, 0.95, 0.3)).normalized()
    x_t = Vector((1, 0, 0))
    up_t = x_t.cross(front_t)
    rest = Matrix((Vector((1, 0, 0)), Vector((0, -1, 0)), Vector((0, 0, -1)))).transposed()   # carte au repos : x, avant, haut
    pb = arm.pose.bones["RightHand"]
    ML = pb.bone.matrix_local
    prev = None
    for f in frames:
        t = t_of(f)
        sh = max(0.0, min(hermite(SHOW, t), 1.0))
        wig = 9 * math.sin(TAU * (t - 0.9) / 0.5) * bump(t, 0.9, 1.9)
        tgt = Matrix((x_t, front_t, up_t)).transposed()
        tgt = Matrix.Rotation(math.radians(wig), 3, front_t) @ tgt
        q_t = (tgt @ rest.inverted()).to_quaternion()
        sc.frame_set(f)
        pb.rotation_quaternion = (1, 0, 0, 0)           # pose naturelle : main dans l'axe de l'avant-bras
        pb.location = (0, 0, 0)
        bpy.context.view_layer.update()
        D = pb.matrix @ ML.inverted()
        q_n = D.to_quaternion()
        if q_n.dot(q_t) < 0:
            q_t.negate()
        q = q_n.slerp(q_t, smooth(sh))
        wrist = D @ ML.translation
        Dn = Matrix.Translation(wrist) @ q.to_matrix().to_4x4() @ Matrix.Translation(-ML.translation)
        pb.matrix = Dn @ ML
        pb.location = (0, 0, 0)
        cur = pb.rotation_quaternion.copy()
        if prev is not None and cur.dot(prev) < 0:
            cur.negate()
            pb.rotation_quaternion = cur
        prev = cur.copy()
        pb.keyframe_insert("rotation_quaternion", frame=f)
    finish("Kid_ShowPass", N + 1, False, "Action")
    return N, t_of


# ================================================================================================= lancement
def preview(name, N, t_of, loop, speed, cam, look, sheet_times):
    mapping = A.preview_stage(sc, floor_checker=speed > 0)
    sc.render.resolution_x, sc.render.resolution_y = 480, 270
    arm.scale = KID_SCALE
    n = (3 * N + 1) if loop else N + 1
    if mapping is not None:
        for f, off in ((1, 0.0), (n, speed * (n - 1) / A.FPS)):
            mapping.inputs["Location"].default_value[1] = off / 2.0
            mapping.inputs["Location"].keyframe_insert("default_value", frame=f)
        for fc in A.fcurves(mapping.id_data):
            for kp_ in fc.keyframe_points:
                kp_.interpolation = "LINEAR"
    A.camera(sc, cam, look, lens=40)
    pdir = os.path.join(ADIR, "preview")
    tmp = os.path.join(os.environ.get("TEMP", root), f"met_kid_{name.lower()}_frames")
    A.render_preview(sc, os.path.join(pdir, f"{name}.mp4"), 1, n, sheet_times, os.path.join(pdir, f"{name}_planche.png"), tmp)


def control_sheet():
    """Planche de controle : enfant (gabarit Child) qui montre son forfait, avatar adulte de 5 studs a cote, gros plan."""
    import met_kit as K
    sc.frame_set(int(round(1 + SHOW_HOLD * A.FPS)))
    adult, _ = RIG.build("Adult")
    adult.location = (-2.6 * U, 0, 0)
    sc.render.resolution_x, sc.render.resolution_y = 900, 600
    for o in [o for o in sc.objects if o.type == "CAMERA"]:
        bpy.data.objects.remove(o, do_unlink=True)
    A.camera(sc, (-1.6, 11.5, 3.0), (-1.2, 0, 2.6), lens=38)
    out = os.path.join(CDIR, "kid_skipass_sheet.png")
    K.render_to(sc, out)
    print("RENDER", os.path.relpath(out, root), flush=True)
    for o in [adult] + list(adult.children):
        o.hide_render = True
    for o in [o for o in sc.objects if o.type == "CAMERA"]:
        bpy.data.objects.remove(o, do_unlink=True)
    sc.render.resolution_x, sc.render.resolution_y = 600, 600
    A.camera(sc, (0.6, 6.0, 3.6), (0.4, 0.5, 3.1), lens=50)
    out = os.path.join(CDIR, "kid_skipass_closeup.png")
    K.render_to(sc, out)
    print("RENDER", os.path.relpath(out, root), flush=True)


if MODE == "Pass":
    mode_pass()
else:
    setup_rig()
    import met_kit as K
    pass_objs = build_pass(sc.collection)
    attach_pass(pass_objs)
    if MODE == "Run":
        N, t_of = clip_run()
    else:
        N, t_of = clip_show()
    loop = bool(arm["met_anim_loop"])
    print(f"ANIM {arm['met_anim_name']} images=1..{N + 1} duree={N / A.FPS:.3f}s loop={loop} priority={arm['met_anim_priority']}",
          flush=True)
    # le .blend d'export garde le rig a l'echelle 1 ; le forfait n'est qu'un accessoire d'apercu (aucune Pose)
    out = os.path.join(root, "assets", "blender", "characters", f"anim_kid_{MODE.lower()}.blend")
    bpy.ops.wm.save_as_mainfile(filepath=out, compress=True)
    print("ANIM_SAVED", os.path.relpath(out, root), flush=True)
    if "--preview" in argv:
        if MODE == "Run":
            preview("Kid_RunEager", N, t_of, True, 5.5 * KID_SCALE[1], (-9.0, 5.0, 2.8), (0, 0.3, 1.6),
                    tuple(t_of(f) for f in (1, 3, 5, 7, 9, 13)))
        else:
            preview("Kid_ShowPass", N, t_of, False, 0.0, (-3.0, 7.5, 3.2), (0, 0.4, 2.3), (0.0, 0.25, 0.6, 1.0, 1.6, 2.45))
            control_sheet()
        print("PREVIEW_DONE", flush=True)
