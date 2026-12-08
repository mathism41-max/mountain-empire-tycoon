# make_finish_p9.py : genere tools/blender/finish_p9_studio.luau depuis la geometrie du lot P9 (visiteurs, Lea).
# Proprietaire : art-blender-artist.
# Usage : blender --background --factory-startup --python tools/blender/make_finish_p9.py -- <racine>
# Reconstruit chaque asset P9 en memoire (rien n'est exporte) pour lire les decalages de pivot, hauteurs et semelles.
import bpy, sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import met_kit as K
import assets_p9  # noqa: F401
import assets_v1npc  # noqa: F401  (lot V10 : moniteur, inspecteur)
from assets_p7 import bbox_studs

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv else os.getcwd())
out = os.path.join(HERE, "finish_p9_studio.luau")

VISITOR = {
    "Body_Jacket": ("Jacket", None), "Body_Helmet": ("Helmet", None), "Body_Beanie": ("Beanie", None),
    "Body_Skin": ("Skin", None), "Body_Gear": ("Gear", None), "Body_Lens": ("Lens", None),
    "LeftLeg_Gear": ("LeftLeg", None), "RightLeg_Gear": ("RightLeg", None),
    "Skis_SkiBase": ("Skis", "LeftLeg"), "Poles_Iron": ("Poles", None),
}
RENAMES = {
    "npc_skier": VISITOR, "npc_child": VISITOR, "npc_tourist": VISITOR, "npc_expert": VISITOR,
    "npc_instructor": dict(VISITOR, Body_White=("Emblem", None)),
    "npc_inspector": dict(VISITOR, Body_Hair=("Hair", None), Body_Red=("Notebook", None)),
    "npc_lea": {
        "LeftArm_DownNight": ("LeftArm", None), "LeftArm_Skin": ("LeftHand", "LeftArm"),
        "RightArm_DownNight": ("RightArm", None), "RightArm_Skin": ("RightHand", "RightArm"),
        "Clipboard_WoodLight": ("Clipboard", "LeftArm"), "Clipboard_Paper": ("ClipboardSheet", "LeftArm"),
    },
}
ARCHETYPE = {"npc_skier": "Skier", "npc_child": "Child", "npc_tourist": "Tourist", "npc_expert": "Expert",
             "npc_instructor": "Instructor", "npc_inspector": "Inspector"}

specs = []
for aid in ("npc_skier", "npc_child", "npc_tourist", "npc_expert", "npc_lea", "npc_instructor", "npc_inspector"):
    info = K.REGISTRY[aid]
    K.reset_scene()
    a = K.Asset(info["name"])
    info["fn"](a)
    mn, mx = bbox_studs(a)
    p = a.p9
    renames = {k: v for k, v in RENAMES[aid].items() if k in a.bms}
    specs.append((aid, info["name"], mx.z - mn.z, p["pivot_offset"], len(a.bms), p.get("sole"), renames))

n = lambda x: f"{x:.3f}"
L = ["--!strict",
     "-- finish_p9_studio.luau : GÉNÉRÉ par tools/blender/make_finish_p9.py (ne pas éditer à la main).",
     "-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.",
     "-- Usage (Studio Director, MET_Sandbox, APRÈS tools/studio/FinishImport.luau qui a rangé le modèle, posé la palette et",
     "-- le pivot au sol au centre de l'emprise) : sélectionner un ou plusieurs des Models MET_NPC_Skier_A, MET_NPC_Child_A,",
     "-- MET_NPC_Tourist_A, MET_NPC_Expert_A, MET_Char_Lea_A (lot P9), MET_NPC_Instructor_A, MET_NPC_Inspector_A (lot V10), coller ce fichier dans la barre de commande. Pour chacun :",
     "--  1. renomme les MeshParts (visiteurs : Jacket, Helmet|Beanie, Skin, Gear, Lens, LeftLeg, RightLeg, Skis, Poles ;",
     "--     Léa : LeftArm, RightArm, LeftHand, RightHand, Clipboard, ClipboardSheet) et pose l'attribut HeldBy ;",
     "--  2. coupe collisions, rayons et contacts ; visiteurs : CastShadow = false (comme les figurants actuels) ;",
     "--  3. déplace le pivot entre les pieds (au sol, sous les skis pour les visiteurs ; LookVector = face) ;",
     "--  4. visiteurs : PrimaryPart = Jacket, attributs Archetype et SoleHeight (studs à retirer à pied, skis masqués).",
     "-- Idempotent (attribut MET_FinishP9). Annulable par Ctrl+Z. Statut : généré, NON exécuté dans Studio à ce jour.",
     "local Selection = game:GetService(\"Selection\")",
     "local ChangeHistoryService = game:GetService(\"ChangeHistoryService\")",
     "",
     "type Rename = { name: string, heldBy: string? }",
     "type Spec = { height: number, offset: Vector3, parts: number, archetype: string?, sole: number?, renames: { [string]: Rename } }",
     "local SPECS: { [string]: Spec } = {"]
for aid, name, h, off, parts, sole, renames in specs:
    L.append(f"\t{name} = {{")
    L.append(f"\t\theight = {n(h)}, -- hauteur Blender (studs) : corrige le décalage si le modèle a été mis à l'échelle")
    L.append(f"\t\toffset = Vector3.new({n(off[0])}, {n(off[1])}, {n(off[2])}), -- depuis le sol au centre de l'emprise")
    L.append(f"\t\tparts = {parts},")
    if aid in ARCHETYPE:
        L.append(f"\t\tarchetype = \"{ARCHETYPE[aid]}\",")
        L.append(f"\t\tsole = {n(sole)},")
    L.append("\t\trenames = {")
    for suf, (new, held) in renames.items():
        hb = f", heldBy = \"{held}\"" if held else ""
        L.append(f"\t\t\t{suf} = {{ name = \"{new}\"{hb} }},")
    L.append("\t\t},")
    L.append("\t},")
L += ["}",
      "",
      "local recording = ChangeHistoryService:TryBeginRecording(\"MET : finition P9 (PNJ)\")",
      "for _, model in Selection:Get() do",
      "\tlocal spec = SPECS[model.Name]",
      "\tif not model:IsA(\"Model\") or spec == nil then",
      "\t\twarn(`[MET] Ignoré (pas un modèle P9) : {model:GetFullName()}`)",
      "\t\tcontinue",
      "\tend",
      "\tlocal renamed, count = 0, 0",
      "\tfor _, part in model:GetDescendants() do",
      "\t\tif part:IsA(\"BasePart\") then",
      "\t\t\tcount += 1",
      "\t\t\tpart.Anchored = true",
      "\t\t\tpart.CanCollide = false",
      "\t\t\tpart.CanQuery = false",
      "\t\t\tpart.CanTouch = false",
      "\t\t\tif spec.archetype then",
      "\t\t\t\tpart.CastShadow = false",
      "\t\t\tend",
      "\t\t\tlocal prefix = model.Name .. \"_\"",
      "\t\t\tif string.sub(part.Name, 1, #prefix) == prefix then",
      "\t\t\t\tlocal r = spec.renames[string.sub(part.Name, #prefix + 1)]",
      "\t\t\t\tif r then",
      "\t\t\t\t\tpart.Name = r.name",
      "\t\t\t\t\tif r.heldBy then",
      "\t\t\t\t\t\tpart:SetAttribute(\"HeldBy\", r.heldBy)",
      "\t\t\t\t\tend",
      "\t\t\t\t\trenamed += 1",
      "\t\t\t\tend",
      "\t\t\tend",
      "\t\tend",
      "\tend",
      "\tif not model:GetAttribute(\"MET_FinishP9\") then",
      "\t\tlocal box, size = model:GetBoundingBox()",
      "\t\tlocal scale = size.Y / spec.height",
      "\t\tlocal ground = box * CFrame.new(0, -size.Y / 2, 0)",
      "\t\tlocal jacket = model:FindFirstChild(\"Jacket\")",
      "\t\tif spec.archetype and jacket and jacket:IsA(\"BasePart\") then",
      "\t\t\tmodel.PrimaryPart = jacket",
      "\t\t\tmodel:SetAttribute(\"Archetype\", spec.archetype)",
      "\t\t\tmodel:SetAttribute(\"SoleHeight\", (spec.sole or 0) * scale)",
      "\t\tend",
      "\t\tmodel.WorldPivot = ground * CFrame.new(spec.offset * scale)",
      "\t\tmodel:SetAttribute(\"MET_FinishP9\", true)",
      "\tend",
      "\tprint(`[MET] {model.Name} : {renamed} pièce(s) renommée(s), {count} pièce(s) (attendu {spec.parts}), pivot posé`)",
      "end",
      "if recording then",
      "\tChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)",
      "end",
      ""]
with open(out, "w", encoding="utf-8") as f:
    f.write("\n".join(L))
for s in specs:
    print("FINISH_SPEC", s[1], "height", round(s[2], 3), "offset", tuple(round(x, 3) for x in s[3]), "parts", s[4],
          "renames", len(s[6]), flush=True)
print("FINISH_WRITTEN", out, flush=True)
