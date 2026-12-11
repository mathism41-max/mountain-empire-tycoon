# heritage_steve_docs.py : fiche d'import, script de finition Studio et donnees (JSON) de l'Heritage de Steve (DEC-147).
# Proprietaire : art-blender-artist. Appele par tools/blender/model_heritage_steve.py (ne se lance pas seul).
# Tout est ecrit a partir de la RELECTURE des FBX (tailles, triangles, pieces) faite par le script appelant.
import os, json

import village_kit as V
import met_kit as K
import rig_finish as RF
import glisse_dog as GD
import heritage_steve_tex as HT

fr = V.fr
U = V.U
OLD_ANIMS = {"Idle": "76309488601937", "Walk": "110233750580544", "Run": "122673191710625"}  # fiche import-glisse (Approved)
SKI_ORDER = ["Rare", "Epic", "Legendary", "Mythic", "Divine"]
RARITY_FR = {"Rare": "Rare", "Epic": "Épique", "Legendary": "Légendaire", "Mythic": "Mythique", "Divine": "Divin"}

# ---------------------------------------------------------------------------------------------------------
# Traînée de poudreuse de Steve : proposition de reglages (valeurs visuelles de l'Art ; Config et code = Lead)
TRAIL = {
    "Epic": dict(
        trail_colors=["F4F7FB", "CDB8EE"], trail_light=0.0, trail_transp=(0.35, 1.0), lifetime=1.6, width=0.75,
        spray="E8DEFA", accent=None,
        note="poudreuse recolorée : ruban et gerbe blancs teintés de violet pâle (« effet de base recoloré », aucune "
             "particule ajoutée : le mouvement commence à Légendaire, DEC-097)"),
    "Legendary": dict(
        trail_colors=["FFF6DE", "F0C85A"], trail_light=0.15, trail_transp=(0.30, 1.0), lifetime=1.8, width=0.8,
        spray="FFF1CF",
        accent=dict(tex="MET_FX_FrostSparkle.png", color=["FFD27A"], rate=6, life=(0.6, 1.0), size=(0.15, 0.35), speed=(0.5, 2),
                    max_alive=8, light=0.6, kind="scintillement Glint doré (même image et teinte que §55.3)"),
        note="ruban crème qui finit en or, scintillement doré dans la gerbe"),
    "Mythic": dict(
        trail_colors=["FFE4DC", "E8343F", "FF7A5C"], trail_light=0.25, trail_transp=(0.30, 1.0), lifetime=1.8, width=0.8,
        spray="FFE9E3",
        accent=dict(tex="MET_FX_FireworkSpark.png", color=["FF7A5C", "E8343F"], rate=10, life=(0.8, 1.3), size=(0.12, 0.25),
                    speed=(1, 3), max_alive=18, light=0.8, kind="braises montantes (20 au plus, §55.3), accélération +2 en Y"),
        note="ruban qui rougit comme une braise, braises qui montent derrière le skieur"),
    "Divine": dict(
        trail_colors=HT.AURORA_KEYS, trail_light=0.45, trail_transp=(0.25, 1.0), lifetime=2.0, width=0.85,
        spray="FFFFFF",
        accent=dict(tex="MET_FX_CrystalShard.png", color=HT.AURORA_KEYS, rate=8, life=(0.8, 1.4), size=(0.15, 0.3),
                    speed=(0.3, 1.5), max_alive=16, light=0.7, kind="poussière de cristal aux 7 couleurs de l'aurore, "
                    "rotation lente (RotSpeed ±40)"),
        note="ruban arc-en-ciel doré (7 clés), éclats de cristal ; la couleur du ruban glisse lentement (Offset de la "
             "ColorSequence, même script que la pièce `_Aurora`)"),
}
TRAIL_ORDER = ["Epic", "Legendary", "Mythic", "Divine"]

# Effets des skis eux-memes (portes, a l'arret comme en descente), reperes existants de MET_Skis_Emile
SKI_FX = {
    "Rare": "aucun (Commun à Épique : aucune particule, Art Bible §47.3)",
    "Epic": "aucun",
    "Legendary": "scintillement `Glint` : 1 `ParticleEmitter` par ski aux repères `Tip_L`, `Tip_R` (image "
                 "`MET_FX_FrostSparkle`, teinte #FFD27A, `Rate` 1,5, durée 0,6 à 1 s), à moins de 80 studs, qualité ≥ 4",
    "Mythic": "braises : 1 émetteur par ski, Attachment créé par le code à `Boot_L` / `Boot_R` + (0 ; 0,15 ; +2,30) (talon), "
              "`MET_FX_FireworkSpark` teinte #E8343F → #FF7A5C, `Rate` 3, 10 vivantes au plus par ski (20 par objet, §55.3)",
    "Divine": "carres d'aurore (`MET_Skis_Steve_Aurora`, pièce `_Aurora` animée) + poussière de cristal aux repères "
              "`Dust_L`, `Dust_R` (talons) et éclats aux repères `Glint_L`, `Glint_R` (spatules), image "
              "`MET_FX_CrystalShard`, 7 couleurs, `Rate` 2 par repère, 16 vivantes au plus par objet",
}


def seq_luau(cols):
    n = len(cols)
    if n == 1:
        return f"ColorSequence.new(Color3.fromHex(\"{cols[0]}\"))"
    keys = ", ".join(f"ColorSequenceKeypoint.new({i / (n - 1):.3f}, Color3.fromHex(\"{c}\"))" for i, c in enumerate(cols))
    return f"ColorSequence.new({{ {keys} }})"


# =========================================================================================================
def write_json(root, mdir, img, skin_info):
    ski = []
    for rk in SKI_ORDER:
        f = img[rk]
        hx, mat = skin_info[rk][1]
        ski.append(dict(id=f"SteveSkis{rk}", rarity=rk, mode=skin_info[rk][2],
                        images={k: os.path.relpath(p, root).replace(os.sep, "/") for k, p in f.items()},
                        stripe=dict(color=hx, material=mat), fx=SKI_FX[rk],
                        overlay="MET_Skis_Steve_Aurora" if rk == "Divine" else None, signature=skin_info[rk][3]))
    with open(os.path.join(mdir, "ski_skins.json"), "w", encoding="utf-8") as fh:
        json.dump(dict(model="MET_Skis_Emile", piece="MET_Skis_Emile_SkiTop", stripe_group="Stripe", skins=ski), fh, indent=1,
                  ensure_ascii=False)
    tr = []
    for rk in TRAIL_ORDER:
        t = dict(TRAIL[rk])
        tr.append(dict(id=f"SteveTrail{rk}", rarity=rk, trail_texture="assets/textures/fx/MET_FX_PowderTrail.png", **t))
    with open(os.path.join(mdir, "trail_skins.json"), "w", encoding="utf-8") as fh:
        json.dump(dict(trails=tr, budget=dict(range_studs=160, max_skiers=8, particles_studs=80, min_quality=4,
                                              reduce_motion="ruban gardé, particules d'accent coupées, couleur figée")),
                  fh, indent=1, ensure_ascii=False)


# =========================================================================================================
def finish_text(root, models, dog):
    tmp = os.path.join(root, "tools", "blender", "_tmp_finish_hs.luau")
    V.write_finish(tmp, "Héritage de Steve : cabine-œuf et carres d'aurore des skis Divins", models, "model_heritage_steve.py")
    txt = open(tmp, encoding="utf-8").read()
    os.remove(tmp)
    txt = txt.replace("finish_heritage_steve_studio.luau" if False else "_tmp_finish_hs.luau", "finish_heritage_steve_studio.luau")
    old = "\t\twarn(`[MET] Ignoré (modèle non concerné) : {root:GetFullName()}`)"
    assert old in txt
    txt = txt.replace(old, "\t\tif root.Name ~= \"" + dog["name"] + "\" then\n\t" + old + "\n\t\tend")
    rb = lambda p: (p[0], p[2], -p[1])
    num = GD.num
    L = ["", "-- =====================================================================================================",
         f"-- Chien de Steve ({dog['name']}, compagnon Mythique, squelette de 17 os = celui de MET_Animal_SledDog_Run).",
         "-- Skill import-blender-roblox §2 bis : PAS de FinishImport. Avant : Model:ScaleTo(1 / 0.28) si le modèle arrive à",
         "-- 1 m = 1 stud ; le sélectionner avec les autres modèles. Demi-tour AUTOMATIQUE si la tête arrive vers +Z (os de",
         "-- repère mesuré), pivot au sol au milieu du corps, couleurs, tout ancré et sans collision, `_Anchor` invisible,",
         "-- AnimationController + Animator, dossier `Animations` : Idle, Walk, Run = animations DÉJÀ envoyées du chien de",
         "-- traîneau (mêmes os) ; Sit et Joy : IDs à remplir après l'envoi (type Animation) des 2 FBX neufs.",
         "do",
         f"\tlocal NAME = \"{dog['name']}\"",
         "\tlocal COLORS: { [string]: { color: string, material: Enum.Material } } = {"]
    for k, v in dog["keys"].items():
        L.append(f"\t\t{k} = {{ color = \"{v[0]}\", material = Enum.Material.{v[1]} }},")
    L += ["\t\tEmber = { color = \"E8343F\", material = Enum.Material.Neon },", "\t}",
          "\tlocal ANIMS: { [string]: string } = {"]
    for n, i in OLD_ANIMS.items():
        L.append(f"\t\t{n} = \"rbxassetid://{i}\", -- déjà envoyée (MET_Anim_SledDog_{n}, Approved)")
    for a in dog["anims"]:
        L.append(f"\t\t{a['name'].rsplit('_', 1)[-1]} = \"\", -- rbxassetid:// de {a['file']} (à envoyer)")
    L += ["\t}", "\tlocal MARKERS: { [string]: CFrame } = {"]
    for n, (p, look) in dog["marks"].items():
        q, d = rb(p), rb(look)
        L.append(f"\t\t{n} = CFrame.lookAt(Vector3.new({num(q[0])}, {num(q[1])}, {num(q[2])}), "
                 f"Vector3.new({num(q[0] + d[0])}, {num(q[1] + d[1])}, {num(q[2] + d[2])})),")
    fb, fz = RF.front_bone(GD.BONES_M)
    L += ["\t}", f"\tlocal FRONT = {{ bone = \"{fb}\", z = {num(fz)} }}"]
    L += ["\t" + x for x in RF.luau_orient_fn()]
    L += ["\tfor _, model in Selection:Get() do",
          "\t\tif not (model:IsA(\"Model\") and model.Name == NAME) then",
          "\t\t\tcontinue",
          "\t\tend"]
    L += ["\t" + x for x in RF.luau_anchor_origin()]
    L += ["\t\tlocal orient = orientHead(model, FRONT.bone, FRONT.z, origin)",
          "\t\tlocal pivot = model:GetPivot()",
          "\t\tfor _, p in model:GetDescendants() do",
          "\t\t\tif p:IsA(\"BasePart\") then",
          "\t\t\t\tp.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false",
          "\t\t\t\tlocal key = string.match(p.Name, \"_(%a+)$\") or \"\"",
          "\t\t\t\tlocal c = COLORS[key]",
          "\t\t\t\tif c then",
          "\t\t\t\t\tp.Color = Color3.fromHex(c.color)",
          "\t\t\t\t\tp.Material = c.material",
          "\t\t\t\tend",
          "\t\t\t\tif key == \"Anchor\" then",
          "\t\t\t\t\tp.Transparency = 1",
          "\t\t\t\t\tp.CastShadow = false",
          "\t\t\t\telseif key == \"Ember\" then",
          "\t\t\t\t\tp.CastShadow = false",
          "\t\t\t\tend",
          "\t\t\tend",
          "\t\tend"]
    L += ["\t" + x for x in RF.luau_animator()]
    L += ["\t\tlocal folder = model:FindFirstChild(\"Animations\") or Instance.new(\"Folder\")",
          "\t\tfolder.Name = \"Animations\"",
          "\t\tfolder.Parent = model",
          "\t\tfor n, id in ANIMS do",
          "\t\t\tif id ~= \"\" and not folder:FindFirstChild(n) then",
          "\t\t\t\tlocal an = Instance.new(\"Animation\")",
          "\t\t\t\tan.Name = n",
          "\t\t\t\tan.AnimationId = id",
          "\t\t\t\tan.Parent = folder",
          "\t\t\telseif id == \"\" then",
          "\t\t\t\twarn(`[MET] {NAME} : animation {n} sans ID (envoyer le FBX puis remplir ANIMS)`)",
          "\t\t\tend",
          "\t\tend",
          "\t\tif not model:FindFirstChild(\"Markers\") then",
          "\t\t\tlocal host = Instance.new(\"Part\")",
          "\t\t\thost.Name = \"Markers\"",
          "\t\t\thost.Size = Vector3.new(0.2, 0.2, 0.2)",
          "\t\t\thost.Transparency = 1",
          "\t\t\thost.Anchored, host.CanCollide, host.CanTouch, host.CanQuery, host.CastShadow = true, false, false, false, false",
          "\t\t\thost.CFrame = pivot",
          "\t\t\tfor n, cf in MARKERS do",
          "\t\t\t\tlocal att = Instance.new(\"Attachment\")",
          "\t\t\t\tatt.Name = n",
          "\t\t\t\tatt.CFrame = cf",
          "\t\t\t\tatt.Parent = host",
          "\t\t\tend",
          "\t\t\thost.Parent = model",
          "\t\tend",
          "\t\tmodel:SetAttribute(\"Rarity\", \"Mythic\")",
          "\t\tmodel:SetAttribute(\"Family\", \"SteveHeritage\")",
          "\t\tmodel:SetAttribute(\"EmberBone\", \"Neck\") -- os qui porte l'émetteur de braises (médaillon), voir la fiche",
          "\t\tlocal bones = 0",
          "\t\tfor _, d in model:GetDescendants() do",
          "\t\t\tif d:IsA(\"Bone\") then",
          "\t\t\t\tbones += 1",
          "\t\t\tend",
          "\t\tend",
          "\t\tprint(`[MET] {model.Name} : {bones} os, {#folder:GetChildren()} animations, sens : {orient}`)",
          "\tend",
          "end"]
    # --- skins des skis : configurations rangees a cote du modele (MET_Skis_Emile n'est pas modifie)
    L += ["", "-- =====================================================================================================",
          "-- Skins de rareté des skis de Steve : dossier ReplicatedStorage.MET_Assets.Skis.MET_SkiSkins_Steve (5 Configuration).",
          "-- MET_Skis_Emile n'est PAS modifié : le code (Lead) lit ces configurations et pose, sur la pièce",
          "-- MET_Skis_Emile_SkiTop, l'image (TextureID pour Rare et Épique) ou un CLONE de la SurfaceAppearance rangée ici",
          "-- (Légendaire, Mythique, Divin : couleur + métal + rugosité), puis la couleur et la matière de la bande `Stripe`.",
          "-- À lancer APRÈS l'envoi des images (type Image) et le report de leurs IDs ci-dessous. Ne refait rien si le dossier",
          "-- existe déjà (le supprimer à la main pour le régénérer).",
          "do",
          "\tlocal ReplicatedStorage = game:GetService(\"ReplicatedStorage\")",
          "\ttype Skin = { id: string, rarity: string, stripe: string, stripeMaterial: Enum.Material, texture: string,",
          "\t\tcolorMap: string, metalMap: string, roughMap: string, fx: string, overlay: string }",
          "\tlocal SKINS: { Skin } = {"]
    for rk in SKI_ORDER:
        hx, mat = SKIN_STRIPE[rk]
        sa = rk in ("Legendary", "Mythic", "Divine")
        fx = {"Rare": "", "Epic": "", "Legendary": "Glint", "Mythic": "Embers", "Divine": "CrystalDust"}[rk]
        ov = "MET_Skis_Steve_Aurora" if rk == "Divine" else ""
        L.append(f"\t\t{{ id = \"SteveSkis{rk}\", rarity = \"{rk}\", stripe = \"{hx}\", stripeMaterial = Enum.Material.{mat}, "
                 f"texture = \"\"{' --[[ rbxassetid:// de MET_SkiTop_Steve' + rk + '.png ]]' if not sa else ''},")
        L.append(f"\t\t\tcolorMap = \"\", metalMap = \"\", roughMap = \"\"" +
                 (f", --[[ MET_SkiTop_Steve{rk}.png, _Metal.png, _Rough.png ]]" if sa else ",") )
        L.append(f"\t\t\tfx = \"{fx}\", overlay = \"{ov}\" }},")
    L += ["\t}",
          "\tlocal assets = ReplicatedStorage:FindFirstChild(\"MET_Assets\")",
          "\tif not assets then",
          "\t\twarn(\"[MET] ReplicatedStorage.MET_Assets introuvable : skins des skis non créés\")",
          "\telse",
          "\t\tlocal skisFolder = assets:FindFirstChild(\"Skis\")",
          "\t\tif not skisFolder then",
          "\t\t\tskisFolder = Instance.new(\"Folder\")",
          "\t\t\tskisFolder.Name = \"Skis\"",
          "\t\t\tskisFolder.Parent = assets",
          "\t\tend",
          "\t\tlocal skisF = skisFolder :: Instance",
          "\t\tif skisF:FindFirstChild(\"MET_SkiSkins_Steve\") then",
          "\t\t\tprint(\"[MET] MET_SkiSkins_Steve existe déjà : rien refait\")",
          "\t\telse",
          "\t\t\tlocal holder = Instance.new(\"Folder\")",
          "\t\t\tholder.Name = \"MET_SkiSkins_Steve\"",
          "\t\t\tlocal missing = 0",
          "\t\t\tfor i, s in SKINS do",
          "\t\t\t\tlocal cfg = Instance.new(\"Configuration\")",
          "\t\t\t\tcfg.Name = s.id",
          "\t\t\t\tcfg:SetAttribute(\"Rarity\", s.rarity)",
          "\t\t\t\tcfg:SetAttribute(\"Order\", i)",
          "\t\t\t\tcfg:SetAttribute(\"StripeColor\", Color3.fromHex(s.stripe))",
          "\t\t\t\tcfg:SetAttribute(\"StripeMaterial\", s.stripeMaterial.Name)",
          "\t\t\t\tcfg:SetAttribute(\"Fx\", s.fx)",
          "\t\t\t\tcfg:SetAttribute(\"Overlay\", s.overlay)",
          "\t\t\t\tcfg:SetAttribute(\"TextureID\", s.texture)",
          "\t\t\t\tif s.colorMap ~= \"\" and s.metalMap ~= \"\" and s.roughMap ~= \"\" then",
          "\t\t\t\t\tlocal ok, err = pcall(function()",
          "\t\t\t\t\t\tlocal sa = Instance.new(\"SurfaceAppearance\")",
          "\t\t\t\t\t\tsa.Name = \"SkiTop\"",
          "\t\t\t\t\t\tsa.ColorMap = s.colorMap",
          "\t\t\t\t\t\tsa.MetalnessMap = s.metalMap",
          "\t\t\t\t\t\tsa.RoughnessMap = s.roughMap",
          "\t\t\t\t\t\tsa.Parent = cfg",
          "\t\t\t\t\tend)",
          "\t\t\t\t\tif not ok then",
          "\t\t\t\t\t\twarn(`[MET] SurfaceAppearance refusée pour {s.id} : {err}`)",
          "\t\t\t\t\tend",
          "\t\t\t\telseif s.texture == \"\" then",
          "\t\t\t\t\tmissing += 1",
          "\t\t\t\tend",
          "\t\t\t\tcfg.Parent = holder",
          "\t\t\tend",
          "\t\t\tholder.Parent = skisF",
          "\t\t\tprint(`[MET] MET_SkiSkins_Steve : {#SKINS} skins, {missing} sans image (IDs à remplir)`)",
          "\t\tend",
          "\tend",
          "end"]
    return txt.rstrip("\n") + "\n" + "\n".join(L) + "\n"


SKIN_STRIPE = {}


# =========================================================================================================
def model_section(m, budget_note=""):
    rr = m["rr"]
    x, y, z = rr["size_studio"]
    L = [f"### `{m['name']}`", "",
         "| Mesure (FBX relu) | Valeur |", "|---|---|",
         f"| Triangles | **{rr['triangles']}** (budget {m['budget']}{budget_note}) |",
         f"| MeshParts | {len(rr['parts'])} |",
         f"| Size dans Studio (X × Y × Z) | **{fr(x)} × {fr(y)} × {fr(z)} studs** ({fr(x * U)} × {fr(y * U)} × {fr(z * U)} m) |",
         f"| Sous le sol | {'OUI (à corriger)' if rr['below_ground'] else 'non'} |",
         f"| Fichier | `{m['fbx']}` ({m['fbx_kb']} Ko) |",
         "", "| MeshPart | Triangles | Matière Roblox | Couleur |", "|---|---|---|---|"]
    for pn in sorted(rr["parts"]):
        key = pn.rsplit("_", 1)[-1]
        hx, mat, *_ = K.PALETTE.get(key, ("?", "?"))
        tex = f" (SurfaceAppearance `{V.TEX[key][0]}` déjà envoyée)" if key in V.TEX else ""
        L.append(f"| `{pn}` | {rr['parts'][pn]} | {mat}{tex} | #{hx} |")
    if m.get("groups_doc"):
        L += [""] + [f"- {g}" for g in m["groups_doc"]]
    if m["markers"]:
        L += ["", "Repères (Attachments, repère Roblox du pivot, studs) :", "", "| Repère | Position (x ; y ; z) | Regard |",
              "|---|---|---|"]
        for nm, (p, look) in m["markers"].items():
            o = "—" if look is None else "LookVector " + V.frv(V.rb(look), 0)
            L.append(f"| `{nm}` | {V.frv(V.rb(p))} | {o} |")
    L += ["", f"Collisions : dossier `Colliders`, **{len(m['cols'])} Parts invisibles** ("
          + (", ".join(f"`{c['name']}`" for c in m["cols"]) or "aucune") + ") ; aucune MeshPart ne collisionne."]
    if m.get("attrs"):
        L.append("Attributs posés par la finition : " + ", ".join(f"`{k}` = {v}" for k, v in m["attrs"].items()) + ".")
    go = f", groundOffset = {V.num(m['ground_offset'], 2)}" if m.get("ground_offset") is not None else ""
    L += ["", f"Ligne d'import : `FinishImport {{ name = \"{m['name']}\", folder = \"{m['folder']}\", x = {V.num(x, 2)}, "
          f"y = {V.num(y, 2)}, z = {V.num(z, 2)}, parts = {len(rr['parts'])}{go} }}`"]
    return L


def write_all(root, date, models, dog, img, skin_info, renders, blend_rel, keys):
    for rk in SKI_ORDER:
        SKIN_STRIPE[rk] = skin_info[rk][1]
    mdir = os.path.join(root, "assets", "models", "heritage_steve")
    write_json(root, mdir, img, skin_info)
    finish = os.path.join(root, "tools", "blender", "finish_heritage_steve_studio.luau")
    with open(finish, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(finish_text(root, models, dog))
    print("FINISH tools/blender/finish_heritage_steve_studio.luau", flush=True)
    egg = next(m for m in models if m["name"] == "MET_Heritage_EggCabin")
    aur = next(m for m in models if m["name"] == "MET_Skis_Steve_Aurora")
    rel = lambda p: os.path.relpath(p, root).replace(os.sep, "/")
    rr = dog["rr"]
    dx, dy, dz = dog["size"]
    n_img_ski = sum(len(img[rk]) for rk in SKI_ORDER)
    L = [f"# Import — Héritage de Steve (calendrier v3, DEC-147) — {date}", "",
         "Statut : **généré, exporté, FBX relus dans Blender** (exécuté localement). **Rien n'est envoyé ni importé dans "
         "Studio**, rien n'est vérifié en jeu. Le « oui » du créateur est obligatoire **avant chaque lot** (DEC-025).", "",
         "Commande : Studio Director, DEC-147 (`docs/design/CALENDRIER_SEMAINES.md` v3.0) : skis de Steve en 5 skins (J4 Rare → "
         "J5 Épique → J6 Légendaire → J7 Mythique → J14 Divin), cabine-œuf (J8), traînée de poudreuse (J9 Épique → J11 "
         "Légendaire → J13 Mythique → J14 Divin), chien de Steve **Mythique** (J14). Famille « Héritage de Steve » : calendrier "
         "seulement.", "",
         "Couleurs de rareté : `src/shared/Config/Rarities.luau` (Rare #4682DC, Épique #9650C8, Légendaire #E2B03C, Mythique "
         "#DC323C, proposé #E8343F par l'Art Bible §47.2, Divin = arc-en-ciel doré à 7 clés) ; signatures dans le monde : "
         "Art Bible §47.3 et §55 (budget PS5 §55.3). Aucun vêtement (DEC-100), aucun nom, aucun logo, aucun texte modélisé "
         "(DEC-050) ; tout est modélisé ou dessiné par le script, rien n'est copié ni téléchargé.", "",
         "## Résumé par lot", "",
         "| Lot | Contenu | Envois Open Cloud | Triangles | MeshParts |", "|---|---|---|---|---|",
         f"| HS-1 Skis de Steve | 5 skins (images) + `MET_Skis_Steve_Aurora` (carres Divines) | 1 Model + {n_img_ski} Images | "
         f"{aur['rr']['triangles']} (en plus des 940 des skis) | {len(aur['rr']['parts'])} |",
         "| HS-2 Traînée de poudreuse | 4 skins = réglages de particules (code) | 2 Images (`PowderTrail`, `CrystalShard`) + "
         "`FrostSparkle` et `FireworkSpark` s'ils ne sont pas encore envoyés | 0 | 0 |",
         f"| HS-3 Cabine-œuf | `MET_Heritage_EggCabin` (monument) | 1 Model | {egg['rr']['triangles']} | {len(egg['rr']['parts'])} |",
         f"| HS-4 Chien de Steve | `MET_Companion_SteveDog` + 2 animations neuves (3 réutilisées) | 1 Model + 2 Animations | "
         f"{rr['triangles']} | {len(rr['parts'])} |", "",
         "## Fichiers", "",
         "- Script : `tools/blender/model_heritage_steve.py` (+ `heritage_steve_tex.py` images, `heritage_steve_docs.py` fiche et "
         "finition), régénérable : `blender --background --factory-startup --python tools/blender/model_heritage_steve.py -- . "
         "[--no-render]`",
         f"- Source : `{blend_rel}`",
         f"- Export : `{aur['fbx']}` ({aur['fbx_kb']} Ko), `{egg['fbx']}` ({egg['fbx_kb']} Ko), `{dog['fbx']}` ({dog['fbx_kb']} Ko)"]
    for a in dog["anims"]:
        L.append(f"- Animation : `{a['file']}`")
    L += ["- Images : " + ", ".join(f"`{rel(p)}`" for rk in SKI_ORDER for p in img[rk].values()),
          f"- Images de particules : `{rel(img['MET_FX_PowderTrail.png'])}` (256 × 64), `{rel(img['MET_FX_CrystalShard.png'])}` "
          "(128 × 128)",
          "- Données pour le code : `assets/models/heritage_steve/ski_skins.json`, `trail_skins.json`, `*_parts.json`",
          "- Finition Studio : `tools/blender/finish_heritage_steve_studio.luau` (généré, **non exécuté**)"]
    for r in renders:
        L.append(f"- Planche (avatar de 5 studs) : `{r}`")
    # ---------------------------------------------------------------- HS-1
    L += ["", "## Lot HS-1 — Skis en bois de Steve, 5 skins de rareté", "",
          "Base : `MET_Skis_Emile` (déjà livré, 940 triangles, 10 MeshParts, 1,30 × 0,64 × 5,22 studs) : **aucun nouveau modèle de "
          "skis**. Un skin = une image du dessus (512 × 128, UV dédiées de `MET_Skis_Emile_SkiTop`) + la couleur et la matière "
          "de la bande `Stripe`. Plus la rareté monte, plus il y a de détails et de matières (§47.3) ; le mouvement commence à "
          "Légendaire.", "",
          "| Skin (jour) | Dessus | Bande `Stripe` | Pose de l'image | Effet porté |", "|---|---|---|---|---|"]
    day = {"Rare": "J4", "Epic": "J5", "Legendary": "J6", "Mythic": "J7", "Divine": "J14"}
    for rk in SKI_ORDER:
        nm, (hx, mat), mode, sig = skin_info[rk]
        files = ", ".join(f"`{os.path.basename(p)}`" for p in img[rk].values())
        pose = ("`MeshPart.TextureID` (couleur blanche)" if mode == "TextureID" else
                "`SurfaceAppearance` (ColorMap + MetalnessMap + RoughnessMap) clonée")
        L.append(f"| **{nm}** ({day[rk]}) | {sig} ; {files} | #{hx} {mat} | {pose} | {SKI_FX[rk]} |")
    L += ["", "- Rare et Épique : laque mate-satinée, aucune particule. Légendaire, Mythique, Divin : **brillance réelle** "
          "(cartes de métal et de rugosité : or métallique, laque très brillante), ce qui est le « brillant » demandé.",
          "- Bande Mythique en **Neon rouge** #E8343F : c'est le liseré de braise de la signature Mythique (§55.2), sans "
          "animation. Divin : bande d'or pâle ; **la** pièce animée est `_Aurora` (une seule par objet, §47.3).",
          "- Le code (Lead) : `MET_Assets.Skis.MET_SkiSkins_Steve.<id>` (créé par la finition) donne `TextureID` ou la "
          "`SurfaceAppearance` « SkiTop » à cloner sur `MET_Skis_Emile_SkiTop`, puis `StripeColor`, `StripeMaterial`, `Fx`, "
          "`Overlay`. Sans image envoyée, la pièce garde le miel #D29A55 : la paire reste juste.",
          "- 5 identifiants de skin à sauvegarder hors de l'ordre des coffres (CALENDRIER_SEMAINES « Sauvegarde » : environ 11 identifiants ; budget DEC-065 à vérifier "
          "par le Lead).", ""]
    L += model_section(aur)
    L += ["", "Pose : `aurora:PivotTo(skis:GetPivot())` (même boîte `_Anchor`, même `groundOffset`), soudure à la pièce "
          "racine des skis, pièces silencieuses comme les skis (`SkiModels.Create`). Visible seulement avec le skin Divin."]
    # ---------------------------------------------------------------- HS-2
    L += ["", "## Lot HS-2 — Traînée de poudreuse de Steve, 4 skins", "",
          "Aucun modèle : la traînée est faite par le code (Lead) avec le système de neige des skis déjà en place "
          "(`Config/SkiFeel` : `SprayTexture`, `SprayColor`, `TrailLifetime`, `TrailHalfWidth`, `TrailTransparency`, "
          "`FxRange` 160, `FxMaxSkiers` 8). Un skin remplace la couleur de la gerbe, ajoute un **ruban** (`Trail` entre deux "
          "Attachments par ski, image `MET_FX_PowderTrail`) et, dès Légendaire, **un** émetteur d'accent. Valeurs proposées "
          "(Art) ; la Config et le code sont au Lead. Données : `assets/models/heritage_steve/trail_skins.json`.", "",
          "| Skin (jour) | Ruban `Trail.Color` | `LightEmission` | Transparence (début → fin) | `Lifetime` | Largeur (studs) | "
          "Gerbe `SprayColor` | Accent |", "|---|---|---|---|---|---|---|---|"]
    tday = {"Epic": "J9", "Legendary": "J11", "Mythic": "J13", "Divine": "J14"}
    for rk in TRAIL_ORDER:
        t = TRAIL[rk]
        acc = t["accent"]
        acc_s = "aucun" if not acc else (f"{acc['kind']} : `{acc['tex']}`, teinte {' → '.join('#' + c for c in acc['color'][:3])}"
                                         f"{' …' if len(acc['color']) > 3 else ''}, `Rate` {acc['rate']}, durée {fr(acc['life'][0], 1)} à "
                                         f"{fr(acc['life'][1], 1)} s, taille {fr(acc['size'][0])} à {fr(acc['size'][1])}, "
                                         f"{acc['max_alive']} vivantes au plus, `LightEmission` {fr(acc['light'], 1)}")
        L.append(f"| **{RARITY_FR[rk]}** ({tday[rk]}) | `{seq_luau(t['trail_colors'][:3]) if len(t['trail_colors']) <= 3 else '7 clés de l’aurore (§47.2)'}` | "
                 f"{fr(t['trail_light'], 2)} | {fr(t['trail_transp'][0], 2)} → {fr(t['trail_transp'][1], 2)} | {fr(t['lifetime'], 1)} s | "
                 f"{fr(t['width'], 2)} | #{t['spray']} | {acc_s} |")
    L += ["", "Notes :"] + [f"- {RARITY_FR[rk]} : {TRAIL[rk]['note']}." for rk in TRAIL_ORDER]
    L += ["- **Budget PS5 et mobile** : un ruban et un émetteur d'accent par ski au plus ; accents à moins de 80 studs et en "
          "qualité ≥ 4 ; au plus 8 skieurs avec effets (`FxMaxSkiers`) ; émission proportionnelle à la vitesse comme la "
          "gerbe actuelle (rien à l'arrêt). **« Réduire les mouvements »** : ruban gardé (couleur figée), accents coupés.",
          "- Images : `MET_FX_PowderTrail.png` (256 × 64, blanc, alpha granuleux : `Trail.Texture`, `TextureMode` Stretch, "
          "`TextureLength` 4) et `MET_FX_CrystalShard.png` (128 × 128) sont neuves ; `MET_FX_FrostSparkle` et "
          "`MET_FX_FireworkSpark` (lot Commun) sont réutilisées : **aucun ID trouvé dans le dépôt**, à envoyer avec ce lot si "
          "elles ne l'ont pas été.",
          "- La planche montre une **maquette Blender** (boules de neige et éclats) : le rendu réel sera celui des particules "
          "Roblox, à capturer dans Studio."]
    # ---------------------------------------------------------------- HS-3
    L += ["", "## Lot HS-3 — Cabine-œuf de Steve (monument)", ""]
    L += model_section(egg, " ; monument : entre accessoire (2 000) et bâtiment du village (2 500 à 5 500)")
    L += ["", "- **Monument sans skin de rareté** (CALENDRIER_SEMAINES), aucune particule, aucune PointLight posée par l'Art "
          "(DEC-082) ; le soir, le code allume `_Glass` (attribut `GlowColor` #FFB65C, comme les chalets) et passe `_Light` "
          "en Neon (lanternes et plafonnier). Une PointLight douce au repère `LampIn` reste un choix du Lead.",
          "- **Monde vivant (DEC-103)** : proposé au Lead : petit balancement de la cabine sur sa pince quand un joueur "
          "s'assoit (2°, 1,5 s, coupé si « réduire les mouvements »), flash et réplique des clients au repère `PhotoSpot`, "
          "neige qui glisse du toit (une fois par jour). Rien de cela n'est dans le modèle.",
          "- Emplacement fixe sur la place : contrôle `economy_construction_spots_check.py` à faire par le Lead (emprise du "
          f"socle {fr(2 * 4.6)} × {fr(2 * 4.2 + 1.2)} studs avec la marche ; poteaux à ±4,1 studs ; hauteur "
          f"{fr(egg['rr']['size_studio'][1])} studs).",
          "- Initiales et photo : **SurfaceGui / Decal de l'ui-ux** aux repères `Initials` et `Photo` (aucun texte ni "
          "visage modélisé) ; la plaque du socle aussi (`Plaque`)."]
    # ---------------------------------------------------------------- HS-4
    sit = dog["sit"]
    L += ["", "## Lot HS-4 — Chien de Steve, compagnon Mythique", "",
          "| Mesure (FBX relu) | Valeur |", "|---|---|",
          f"| Triangles | **{rr['triangles']}** (budget compagnon 2 500) |",
          f"| MeshParts | {len(rr['parts'])} (budget 6) : " + ", ".join(f"`{k}`" for k in rr["parts"]) + " |",
          f"| Os | {rr['bones']} (mêmes noms et même pose de repos que `MET_Animal_SledDog_Run`) |",
          f"| Influences par sommet | {rr['max_influences']} au plus (limite Roblox 4) |",
          f"| Size (MeshParts seules, sans `_Anchor`) | **{fr(dx)} × {fr(dy)} × {fr(dz)} studs** |",
          f"| Size avec `_Anchor` | {fr(rr['size_studio'][0])} × {fr(rr['size_studio'][1])} × {fr(rr['size_studio'][2])} studs |",
          f"| Sous le sol | {'OUI (à corriger)' if rr['below_ground'] else 'non'} |",
          f"| Fichier | `{dog['fbx']}` ({dog['fbx_kb']} Ko) |", "",
          "| MeshPart | Triangles | Couleur, matière |", "|---|---|---|"]
    for pn, t in rr["parts"].items():
        key = pn.split(".")[0].rsplit("_", 1)[-1]
        hx, mat = (dog["keys"][key][0], dog["keys"][key][1]) if key in dog["keys"] else (
            ("E8343F", "Neon") if key == "Ember" else ("F4F7FB", "invisible"))
        L.append(f"| `{pn}` | {t} | #{hx} {mat} |")
    L += ["", "- **Un vrai chien** : même chien nordique que le chenil et l'attelage (géométrie du chien debout), **sans "
          "harnais**. Rareté Mythique par la **teinte** et un **accent** : robe roux cuivre profond #7E3B27 (un husky rouge "
          "existe vraiment), masque crème chaud, collier de cuir rouge sombre à **liseré de braise** (Neon #E8343F) et "
          "**médaillon de braise** sur la gorge. Aucun habit, aucun texte, aucun nom modélisé (nom : narration).",
          "- **Braises** (signature Mythique, §55.3) : 1 `ParticleEmitter` parenté **à l'os `Neck`** (un Bone est un "
          "Attachment), position du repère `Medallion`, image `MET_FX_FireworkSpark` #E8343F → #FF7A5C, `Rate` 2, 8 vivantes "
          "au plus, durée 0,8 à 1,2 s, taille 0,08 à 0,15, accélération +1,5 en Y ; à moins de 40 studs ; coupé si « réduire "
          "les mouvements ». Rien sur le corps : le chien reste crédible.",
          "", "| Animation | Fichier ou ID | Durée | Boucle | Os animés | État |", "|---|---|---|---|---|---|"]
    for n, i in OLD_ANIMS.items():
        L.append(f"| `{n}` | `rbxassetid://{i}` (`MET_Anim_SledDog_{n}`) | {'2' if n == 'Idle' else '1' if n == 'Walk' else '0,53'} s | "
                 "oui | 17 | **déjà envoyée** (Approved, fiche import-glisse), réutilisée telle quelle |")
    for a in dog["anims"]:
        short = a["name"].rsplit("_", 1)[-1]
        L.append(f"| `{short}` | `{a['file']}` | {fr(a['seconds'])} s ({a['length']} images à 30 i/s) | "
                 f"{'oui' if short == 'Sit' else 'non (une fois, priorité Action)'} | {a['bones']} | **neuve, à envoyer** |")
    L += ["", f"- `Sit` : assis, arrière-train posé, pattes avant droites, queue couchée sur le côté qui balaie doucement, "
          f"respiration et regard qui tourne. Mesure Blender de la pose : pattes avant à {fr(sit['pawF'])} stud, jarrets à "
          f"{fr(sit['hock'])}, pieds arrière à {fr(sit['pawB'])}, point le plus bas du maillage à {fr(sit['zmin'])} stud "
          "(0 = sol).",
          "- `Joy` : deux bonds sur place (0,84 stud), queue qui fouette, tête levée, deux petits aboiements (hochements). "
          "Proposé au Lead : à l'arrivée du joueur, à l'ouverture d'un cadeau.",
          "- `CompanionController` joue déjà `Idle`, `Walk`, `Run` (dossier `Animations`) ; `Sit` (après 6 s d'attente, "
          "proposition) et `Joy` demandent du code (Lead).",
          "- **Action manuelle (créateur ou Studio Director avec son accord)** : publier les 2 animations neuves "
          "(`anim_steve_dog_sit.fbx`, `anim_steve_dog_joy.fbx`, type **Animation**, par Open Cloud), puis reporter leurs IDs "
          "dans la table `ANIMS` de la finition.", "",
          "Import (Studio Director, après le « oui »), skill `import-blender-roblox` §2 bis :",
          f"1. Envoyer `{dog['fbx']}` (type Model) et les 2 FBX d'animation (type Animation).",
          "2. **Pas de `FinishImport`** : `ScaleTo(1 / 0,28)` si le modèle arrive à 1 m = 1 stud ; mesure sur les MeshParts "
          f"seules : **{fr(dx)} × {fr(dy)} × {fr(dz)} studs** attendus (± 2 %).",
          "3. Sélectionner le modèle et coller `finish_heritage_steve_studio.luau` : demi-tour automatique si la tête arrive "
          "vers +Z (os `Tail2` mesuré), sortie `[MET] MET_Companion_SteveDog : 17 os, 5 animations, sens : …` (3 tant que Sit "
          "et Joy n'ont pas d'ID). Contrôle visuel obligatoire.",
          "4. Contrôle : `KeyframeSequenceProvider:GetKeyframeSequenceAsync` (noms des Poses = noms des os), "
          "`Animator:LoadAnimation` + `StepAnimations` en Édition (`Length > 0`) pour Sit et Joy.",
          "5. Rangement proposé : `ReplicatedStorage.MET_Assets.Companions.MET_Companion_SteveDog` ; entrée `Config/Companions` "
          "(Lead) : `walkStuds` 4, `runStuds` 16 comme le chien de traîneau."]
    # ---------------------------------------------------------------- checklist
    L += ["", "## Checklist d'import (Studio Director, DEC-025, un « oui » par lot)", "",
          "1. Instance Studio = **MET_Sandbox** ; Open Cloud `POST /assets/v1/assets`, un seul envoi par fichier ; images en "
          "`assetType \"Image\"`, animations en `\"Animation\"` ; noter chaque Asset ID ici.",
          "2. `insert_asset` dans `Workspace.MET_ImportStaging`, retirer tout `PackageLink`.",
          f"3. `FinishImport {{ name = \"{aur['name']}\", folder = \"Skis\", x = {V.num(aur['rr']['size_studio'][0], 2)}, "
          f"y = {V.num(aur['rr']['size_studio'][1], 2)}, z = {V.num(aur['rr']['size_studio'][2], 2)}, parts = "
          f"{len(aur['rr']['parts'])}, groundOffset = -0.05 }}` (HS-1)",
          f"4. `FinishImport {{ name = \"{egg['name']}\", folder = \"Heritage\", x = {V.num(egg['rr']['size_studio'][0], 2)}, "
          f"y = {V.num(egg['rr']['size_studio'][1], 2)}, z = {V.num(egg['rr']['size_studio'][2], 2)}, parts = "
          f"{len(egg['rr']['parts'])} }}` (HS-3)",
          "5. Chien (HS-4) : procédure §2 bis ci-dessus (pas de `FinishImport`).",
          "6. Reporter les IDs d'images dans la table `SKINS` de la finition (HS-1) et les IDs `Sit`, `Joy` dans `ANIMS` "
          "(HS-4) ; sélectionner les modèles rangés et coller `tools/blender/finish_heritage_steve_studio.luau`. Sorties "
          "attendues : `[MET] MET_Heritage_EggCabin : 2 SurfaceAppearance, 12 Parts de collision, 11 repères, 0 pièces cachées, 1 vitres éteintes` (une MeshPart `_Glass` pour les 12 carreaux), "
          "`[MET] MET_Skis_Steve_Aurora : 0 SurfaceAppearance, 0 Parts de collision, …`, la ligne du chien, "
          "`[MET] MET_SkiSkins_Steve : 5 skins, …`.",
          "7. Captures sur une copie (supprimée après) : façade (porte) vers −Z, rien à l'envers, vitres et images visibles, "
          "skis Divins avec la carre posée au même pivot ; **qualité haute et basse**, éclairage Realistic ; jour et nuit "
          "pour la cabine.",
          "8. `save_place`, version notée ici ; `MET_ImportStaging` vide ; commit des fiches avec des chemins précis.", "",
          "Clés hors palette posées par la finition (table `EXTRA`) : " + ", ".join(f"`{k}`" for k in keys) + ", et les clés déjà "
          "connues des lots précédents (`Cream`, `SkiWood`, `SkiTop`, `SkiSole`, `SkiEngrave`, `Brass`…).",
          "", "## Limites", "",
          "- Rien n'est envoyé ni importé ; aucune capture Studio. Les planches sont des rendus Blender (EEVEE) : le rendu "
          "Roblox (Neon, brillance des SurfaceAppearance, qualité basse) reste à vérifier à l'import.",
          "- Traînée : réglages proposés seulement ; l'aspect final dépend du code de la gerbe (Lead). La maquette de la "
          "planche n'est pas une capture de particules.",
          "- Chien : animations vérifiées seulement dans Blender (planche, mesure de la pose assise) ; la pose assise est "
          "obtenue par rotation des os d'un chien modélisé debout : la croupe et les cuisses se déforment un peu (visible de "
          "très près). Normales personnalisées : prise en compte par l'importeur non vérifiée (déjà signalé au chenil).",
          "- Skins des skis : l'existence de `MetalnessMap` / `RoughnessMap` sur une SurfaceAppearance créée par la barre de "
          "commande est protégée par un `pcall` ; Rare et Épique passent par `TextureID` (aucune SurfaceAppearance).",
          "- Cabine : collisions en boîtes (porte libre de 2,5 studs) ; l'avatar de 5 studs passe la porte de face, à "
          "vérifier en Play. La porte est figée ouverte (aucune charnière animée).",
          "- `MET_FX_FrostSparkle` et `MET_FX_FireworkSpark` : aucun Asset ID trouvé dans le dépôt (lot Commun non envoyé ?)."]
    path = os.path.join(root, "docs", "reports", f"import-heritage-steve-{date}.md")
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(L) + "\n")
    print("FICHE", os.path.relpath(path, root), flush=True)
