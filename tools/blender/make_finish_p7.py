# make_finish_p7.py : genere tools/blender/finish_cinematic_p7_studio.luau depuis la geometrie du lot P7.
# Proprietaire : art-blender-artist.
# Usage : blender --background --factory-startup --python tools/blender/make_finish_p7.py -- <racine>
# Reconstruit chaque asset P7 en memoire (rien n'est exporte) pour lire les decalages de pivot et les hauteurs.
import bpy, sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import met_kit as K
import assets_p7  # noqa: F401
from assets_p7 import bbox_studs

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv else os.getcwd())
out = os.path.join(HERE, "finish_cinematic_p7_studio.luau")

# suffixe Blender (<groupe>_<cle> ou <cle>) -> (nouveau nom, HeldBy)
RENAMES = {
    "npc_emile": {
        "LeftArm_WoolCharcoal": ("LeftArm", None), "LeftArm_Leather": ("LeftHand", "LeftArm"),
        "RightArm_WoolCharcoal": ("RightArm", None), "RightArm_Leather": ("RightHand", "RightArm"),
    },
    "npc_marcel": {
        "LeftArm_WoolBrown": ("LeftArm", None), "LeftArm_Leather": ("LeftHand", "LeftArm"),
        "RightArm_WoolBrown": ("RightArm", None), "RightArm_Leather": ("RightHand", "RightArm"),
        "Lantern_Light": ("Lantern", "LeftArm"), "Lantern_Cage": ("LanternFrame", "LeftArm"),
        "Notebook_Leather": ("Notebook", "LeftArm"), "Notebook_Paper": ("NotebookPages", "LeftArm"),
        "Cord_Fabric": ("Cord", "LeftArm"),
    },
    "chair_seat_emile": {"PaintFir": ("Seat", None), "Rust": ("Hanger", None), "Iron": ("Frame", None),
                         "Snow": ("SeatSnow", None)},
}
LIGHT = {"npc_marcel": "Lantern"}

specs = []
for aid in ("npc_emile", "npc_marcel", "chair_seat_emile"):
    info = K.REGISTRY[aid]
    K.reset_scene()
    a = K.Asset(info["name"])
    info["fn"](a)
    mn, mx = bbox_studs(a)
    off = a.p7["pivot_offset"]
    specs.append((aid, info["name"], mx.z - mn.z, off, len(a.bms)))

n = lambda x: f"{x:.3f}"
L = ["--!strict",
     "-- finish_cinematic_p7_studio.luau : GÉNÉRÉ par tools/blender/make_finish_p7.py (ne pas éditer à la main).",
     "-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.",
     "-- Usage (Studio Director, MET_Sandbox, APRÈS tools/studio/FinishImport.luau qui a rangé le modèle, posé la palette et",
     "-- le pivot au sol au centre de l'emprise) : sélectionner un ou plusieurs des Models MET_Char_Emile_A, MET_Char_Marcel_A,",
     "-- MET_Lift_ChairSeat_A, coller ce fichier dans la barre de commande. Pour chacun :",
     "--  1. renomme les MeshParts comme Props.luau les attend (LeftArm, RightArm, LeftHand, Lantern, Notebook, Cord, Seat…)",
     "--     et pose l'attribut HeldBy (les pièces tenues suivent le bras dans Props.PoseArm) ;",
     "--  2. coupe collisions, rayons et contacts (accessoires de cinématique) ;",
     "--  3. déplace le pivot : entre les pieds (personnages, LookVector = face) ou sur le câble dans la pince (siège) ;",
     "--  4. ajoute la PointLight de la lanterne de Marcel (comme le mannequin : Range 10, Brightness 1,5).",
     "-- Idempotent (attribut MET_FinishP7). Annulable par Ctrl+Z. Statut : généré, NON exécuté dans Studio à ce jour.",
     "local Selection = game:GetService(\"Selection\")",
     "local ChangeHistoryService = game:GetService(\"ChangeHistoryService\")",
     "",
     "type Rename = { name: string, heldBy: string? }",
     "type Spec = { height: number, offset: Vector3, parts: number, light: string?, renames: { [string]: Rename } }",
     "local SPECS: { [string]: Spec } = {"]
for aid, name, h, off, parts in specs:
    L.append(f"\t{name} = {{")
    L.append(f"\t\theight = {n(h)}, -- hauteur Blender (studs) : sert à corriger le décalage si le modèle a été mis à l'échelle")
    L.append(f"\t\toffset = Vector3.new({n(off[0])}, {n(off[1])}, {n(off[2])}), -- depuis le sol au centre de l'emprise")
    L.append(f"\t\tparts = {parts},")
    if aid in LIGHT:
        L.append(f"\t\tlight = \"{LIGHT[aid]}\",")
    L.append("\t\trenames = {")
    for suf, (new, held) in RENAMES[aid].items():
        hb = f", heldBy = \"{held}\"" if held else ""
        L.append(f"\t\t\t{suf} = {{ name = \"{new}\"{hb} }},")
    L.append("\t\t},")
    L.append("\t},")
L += ["}",
      "",
      "local recording = ChangeHistoryService:TryBeginRecording(\"MET : finition P7 (cinématiques)\")",
      "for _, model in Selection:Get() do",
      "\tlocal spec = SPECS[model.Name]",
      "\tif not model:IsA(\"Model\") or spec == nil then",
      "\t\twarn(`[MET] Ignoré (pas un modèle P7) : {model:GetFullName()}`)",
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
      "\tif spec.light then",
      "\t\tlocal glass = model:FindFirstChild(spec.light, true)",
      "\t\tif glass and glass:IsA(\"BasePart\") and glass:FindFirstChildOfClass(\"PointLight\") == nil then",
      "\t\t\tlocal light = Instance.new(\"PointLight\")",
      "\t\t\tlight.Color = Color3.fromHex(\"FFB65C\")",
      "\t\t\tlight.Range = 10",
      "\t\t\tlight.Brightness = 1.5",
      "\t\t\tlight.Parent = glass",
      "\t\tend",
      "\tend",
      "\tif not model:GetAttribute(\"MET_FinishP7\") then",
      "\t\tlocal box, size = model:GetBoundingBox()",
      "\t\tlocal scale = size.Y / spec.height",
      "\t\tlocal ground = box * CFrame.new(0, -size.Y / 2, 0)",
      "\t\tmodel.WorldPivot = ground * CFrame.new(spec.offset * scale)",
      "\t\tmodel:SetAttribute(\"MET_FinishP7\", true)",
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
    print("FINISH_SPEC", s[1], "height", round(s[2], 3), "offset", tuple(round(x, 3) for x in s[3]), "parts", s[4], flush=True)
print("FINISH_WRITTEN", out, flush=True)
