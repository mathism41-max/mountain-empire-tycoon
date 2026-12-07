# model_massif_silhouette.py : maillage "silhouette" (imposteur) du relief de la carte phase 3, pose JUSTE SOUS le terrain.
# Proprietaire : art-blender-artist. Reproductible, Blender 5.3 headless :
#   blender --background --factory-startup --python tools/blender/model_massif_silhouette.py -- <racine_projet> [--no-render]
#
# Pourquoi (constat du Studio Director, 2026-12-07, DEC-044) : en qualite graphique moyenne et basse, le moteur ne dessine
# plus le terrain au-dela d'environ 700 a 1 500 studs ; depuis le bas d'une vallee on voit alors une crete coupee nette
# a la place du massif (sommet a ~2 000 studs du spawn). Ce maillage reprend EXACTEMENT le relief de la carte
# (tools/blender/massif_relief.py, miroir de BuildMountain) et reste partout SOUS la surface du terrain : invisible tant
# que le terrain est dessine (qualite maximale), il prend le relais la ou le terrain ne l'est plus.
#
# Methode :
#  1. hauteurs aux centres des colonnes de voxels (pas de 4 studs) = les valeurs exactes ecrites par BuildMountain ;
#  2. grille de 20 studs -> decimation par fusion d'aretes (Decimate "Collapse", erreur quadrique) ;
#  3. garantie "toujours sous le terrain" : chaque triangle est compare a la surface (points de la grille de 4 studs
#     contenus + points sur ses aretes tous les 2 studs, surface interpolee bilineairement) ; son deficit abaisse ses
#     3 sommets (un sommet prend le plus grand deficit de ses triangles : chaque plan descend d'au moins son deficit) ;
#  4. decoupe en 3 rangees de 3, 4 et 3 modules (< 2 048 studs par axe, <= 4 000 triangles chacun) ; les sommets de coupe sont communs
#     aux deux modules voisins (pas de fente) ;
#  5. neige (SnowFar) = surface complete ; roche (RockFar) = surcouche relevee de LIFT sur les triangles dont la
#     matiere de terrain (regle materialAt de BuildMountain) est majoritairement Rock / Slate / Basalt ;
#  6. jupe verticale sur le bord exterieur de la carte (vers l'exterieur, jusqu'au bas du terrain).
# Sorties : assets/blender/horizon/massif_silhouette.blend, assets/models/horizon/massif_silhouette.fbx,
#   massif_silhouette_FICHE.md, massif_silhouette_valley1.png, massif_silhouette_top.png,
#   tools/blender/finish_massif_silhouette_studio.luau (placement exact et proprietes dans Studio).
# Option --finish-only : reecrit SEULEMENT le script de finition et la fiche a partir de massif_silhouette_parts.json
#   (aucun .blend, FBX ni apercu touche) ; utilise apres un changement de palette ou de reglage Studio (STUDIO_SINK).
# Relief : la version du relief (massif_relief.T["ReliefVersion"], ex. "relief-3") est ecrite dans le JSON des pieces et
#   posee par le script de finition en attribut ReliefVersion du Model (le jeu cesse alors de masquer la silhouette pres
#   des zones modelees : SilhouetteRules.MaskZones). 2026-12-08 : regeneration sur relief-3 (replat, rampe, village,
#   tranchee et portails), sonde des zones par check_massif_silhouette_zones.py.
import bpy, bmesh, sys, os, json, math, time, datetime
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
import massif_relief as M

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ROOT = os.path.abspath(argv[0] if argv else os.getcwd())
DO_RENDER = "--no-render" not in argv

NAME = "MET_Horizon_Massif"
STUD = K.STUD                 # 0,28 m Blender par stud
MARGIN = 4.0                  # studs : la roche (surcouche) reste au moins a MARGIN sous la surface echantillonnee
LIFT = 2.0                    # studs : hauteur de la surcouche de roche au-dessus de la neige
SINK = MARGIN + LIFT          # studs : la neige (surface complete) reste au moins a SINK sous la surface
COARSE = 5                    # grille de depart = 5 colonnes de voxels (20 studs)
COLS_BY_ROW = (3, 4, 3)       # modules : 3 rangees (sud -> nord) ; la rangee du milieu (massif, plus dense) en 4 colonnes
BUDGET = 4000                 # triangles par module (Art Bible §23)
RATIO = float(next((a.split("=")[1] for a in argv if a.startswith("--ratio=")), "0.13"))
ROCK_SHARE = 0.5              # part de colonnes rocheuses au-dessus de laquelle un triangle recoit la surcouche
FINISH_ONLY = "--finish-only" in argv   # reecrire seulement le script de finition et la fiche (depuis le JSON des pieces)
# Constats de l'import du 2026-12-07 dans MET_Sandbox (Studio Director, captures a l'appui) :
#  - l'importeur 3D a retourne chaque piece : demi-tour autour de Y (CFrame.Angles(0, math.pi, 0)) pose par le script ;
#  - une fois RockFar fonce (#4E596B, DEC-046), des bords (surtout la jupe sud du bord de carte) percaient la neige :
#    silhouette abaissee de STUDIO_SINK studs dans la place, sans perte visible en qualite moyenne.
STUDIO_SINK = 12              # studs : abaissement applique dans Studio (Y de chaque piece - STUDIO_SINK), en plus de SINK
# Dernier import connu dans Studio (version du relief de CE FBX-la) ; le JSON des pieces relief-1 est garde dans
# massif_silhouette_relief1_parts.json (Y d'origine : le script de finition y mesure l'abaissement reellement applique).
IMPORT = dict(date="2026-12-07", place="MET_Sandbox", asset_id="125932037538758",
              path="Workspace.MET_Map.Horizon.MassifSilhouetteMesh", relief="relief-1")
RELIEF = M.T["ReliefVersion"]
# --old-fbx=<chemin> (facultatif) : ancien FBX a sonder avec la meme methode, pour le tableau avant / apres de la fiche
OLD_FBX = next((a.split("=", 1)[1] for a in argv if a.startswith("--old-fbx=")), "")
OLD_PARTS_JSON = os.path.join(ROOT, "assets", "models", "horizon", "massif_silhouette_relief1_parts.json")
t0 = time.time()

# ---------------------------------------------------------------------------------------------------------------
# Script de finition Studio (placement exact, proprietes) et fiche. Appele en fin de generation, ou seul avec
# --finish-only (relit massif_silhouette_parts.json ; ne touche ni au .blend, ni au FBX, ni aux apercus).
def write_studio_outputs(parts, report, chk_snow, chk_rock, zones, relief, imported):
    """Ecrit tools/blender/finish_massif_silhouette_studio.luau et massif_silhouette_FICHE.md.
    imported=True : ce FBX est celui du dernier import (IMPORT ci-dessus) ; False : FBX tout neuf, a importer."""
    def fr(v, n=1):
        return f"{v:,.{n}f}".replace(",", " ").replace(".", ",")

    today = datetime.date.today().isoformat()
    rock_hex = K.PALETTE["RockFar"][0]
    snow_hex = K.PALETTE["SnowFar"][0]
    with open(OLD_PARTS_JSON, encoding="utf-8") as f:
        old_parts = json.load(f)["parts"]
    if imported:
        status = [f"-- Statut : FBX importé le {IMPORT['date']} dans {IMPORT['place']} (asset {IMPORT['asset_id']}, Studio Director)."]
    else:
        status = [f"-- Statut : généré le {today}, NON exécuté dans Studio (FBX {relief} tout neuf : à importer). Remplace la",
                  f"--   silhouette {IMPORT['relief']} (asset {IMPORT['asset_id']}), qui dépasse du terrain au replat, à la rampe, au village et aux",
                  "--   portails depuis le relief modelé."]
    L = ["--!strict",
         "-- finish_massif_silhouette_studio.luau : GÉNÉRÉ par tools/blender/model_massif_silhouette.py (ne pas éditer à la main ;",
         "-- régénérer seul avec : blender --background --factory-startup --python tools/blender/model_massif_silhouette.py -- . --finish-only).",
         "-- Propriétaire : art-blender-artist. Outil d'import (contexte plugin / barre de commande), jamais chargé par le jeu.",
         "-- Usage (Studio Director, MET_Sandbox, mode Édition, ACCORD DU CRÉATEUR requis : modifie la place) :",
         "--   1. importer assets/models/horizon/massif_silhouette.fbx (un seul envoi, DEC-025) ; le Model importé contient",
         f"--      {len(parts)} MeshParts MET_Horizon_Massif_R?C?_SnowFar / _RockFar ;",
         "--   2. le sélectionner, coller ce fichier dans la barre de commande. Le script :",
         f"--      - refuse de tourner si MET_Map.ReliefVersion n'est pas « {relief} » (rien n'est modifié) ;",
         "--      - mesure l'abaissement réellement appliqué à l'ancienne silhouette (Workspace.MET_Map.Horizon.MassifSilhouetteMesh)",
         "--        et garde le plus grand de STUDIO_SINK et de cette mesure (si toutes les pièces sont d'accord à 0,5 stud près) ;",
         "--      - pose Size et Position exactes (repère monde de BuildMountain, Y abaissé), le demi-tour autour de Y, puis les",
         "--        réglages par défaut (couleurs, SmoothPlastic, aucune collision ni ombre, RenderFidelity Precise) ;",
         "--      - RECOPIE ensuite depuis l'ancienne silhouette, pièce par pièce (même nom) : Color, Material, MaterialVariant,",
         "--        Transparency, Reflectance, CastShadow, CanCollide, CanQuery, CanTouch, Anchored, Locked, RenderFidelity,",
         "--        CollisionFidelity, attributs et tags ; et pour le Model : ModelStreamingMode, LevelOfDetail, attributs, tags ;",
         f"--      - pose l'attribut ReliefVersion = « {relief} » sur le Model (le jeu cesse de masquer la silhouette, SilhouetteRules) ;",
         "--      - range l'ancienne silhouette dans ServerStorage.MET_Backup (retour arrière), nomme la nouvelle",
         "--        MassifSilhouetteMesh et la range dans Workspace.MET_Map.Horizon. Annulable en une fois par Ctrl+Z.",
         "-- La silhouette en WedgePart de BuildMountain (MET_Map.Horizon.MassifSilhouette) fait double emploi : ce script la",
         "-- SIGNALE seulement (la retirer = décision du Studio Director, MASSIF_SILHOUETTE = false côté Lead).",
         *status,
         "local Selection = game:GetService(\"Selection\")",
         "local ChangeHistoryService = game:GetService(\"ChangeHistoryService\")",
         "local ServerStorage = game:GetService(\"ServerStorage\")",
         "",
         f"-- Constats de l'import du {IMPORT['date']} ({IMPORT['place']}, vérifiés par capture) :",
         "-- l'importeur 3D retourne chaque pièce -> demi-tour autour de Y ;",
         f"-- avec RockFar foncé (#{rock_hex}, DEC-046), des bords (jupe sud du bord de carte) perçaient la neige -> abaissement.",
         f"local RELIEF_VERSION = \"{relief}\"",
         "local RELIEF_ATTRIBUTE = \"ReliefVersion\" -- = Config/World.ReliefVersionAttribute",
         "local TURN = CFrame.Angles(0, math.pi, 0)",
         f"local STUDIO_SINK = {STUDIO_SINK} -- studs, retirés au Y de chaque pièce (en plus de la marge du maillage)",
         f"local EXPECTED = {len(parts)}",
         "",
         "type Placement = { position: Vector3, size: Vector3 }",
         f"-- Pièces du FBX {relief} : centre de la boîte englobante (avant abaissement) et taille, mesurés sur le FBX relu.",
         "local PARTS: { [string]: Placement } = {"]
    for p in parts:
        L.append(f"\t{p['name']} = {{ position = Vector3.new({p['pos'][0]}, {p['pos'][1]}, {p['pos'][2]}), "
                 f"size = Vector3.new({p['size'][0]}, {p['size'][1]}, {p['size'][2]}) }},")
    L += ["}",
          f"-- Y d'origine (avant abaissement) des pièces de l'ancienne silhouette {IMPORT['relief']} (asset {IMPORT['asset_id']},",
          "-- massif_silhouette_relief1_parts.json) : sert seulement à mesurer l'abaissement appliqué dans la place.",
          "local OLD_Y: { [string]: number } = {"]
    for p in old_parts:
        L.append(f"\t{p['name']} = {p['pos'][1]},")
    L += ["}",
          "local COLORS: { [string]: Color3 } = {",
          f"\tSnowFar = Color3.fromHex(\"{snow_hex}\"),",
          f"\tRockFar = Color3.fromHex(\"{rock_hex}\"),",
          "}",
          "local PART_PROPERTIES = {",
          "\t\"Color\", \"Material\", \"MaterialVariant\", \"Transparency\", \"Reflectance\", \"CastShadow\", \"CanCollide\",",
          "\t\"CanQuery\", \"CanTouch\", \"Anchored\", \"Locked\", \"RenderFidelity\", \"CollisionFidelity\",",
          "}",
          "local MODEL_PROPERTIES = { \"ModelStreamingMode\", \"LevelOfDetail\" }",
          "",
          "local failures: { string } = {}",
          "local function copyProperty(source: Instance, target: Instance, property: string)",
          "\tlocal ok, err = pcall(function()",
          "\t\t(target :: any)[property] = (source :: any)[property]",
          "\tend)",
          "\tif not ok then",
          "\t\ttable.insert(failures, `{target.Name}.{property} : {err}`)",
          "\tend",
          "end",
          "local function copyAttributesAndTags(source: Instance, target: Instance)",
          "\tfor key, value in source:GetAttributes() do",
          "\t\tif key ~= RELIEF_ATTRIBUTE then",
          "\t\t\ttarget:SetAttribute(key, value)",
          "\t\tend",
          "\tend",
          "\tfor _, tag in source:GetTags() do",
          "\t\ttarget:AddTag(tag)",
          "\tend",
          "end",
          "",
          "local selected = Selection:Get()[1]",
          "assert(selected and selected:IsA(\"Model\"), \"Sélectionner le Model importé (massif_silhouette)\")",
          "local map = workspace:FindFirstChild(\"MET_Map\")",
          "local horizon = if map then map:FindFirstChild(\"Horizon\") else nil",
          "local mapRelief = if map then map:GetAttribute(RELIEF_ATTRIBUTE) else nil",
          "if mapRelief ~= RELIEF_VERSION then",
          "\terror(`[MET] MET_Map.ReliefVersion = {tostring(mapRelief)}, attendu {RELIEF_VERSION} : silhouette non posée, rien n'a été modifié`)",
          "end",
          "local old: Model? = nil",
          "if horizon then",
          "\tlocal found = horizon:FindFirstChild(\"MassifSilhouetteMesh\")",
          "\tif found and found ~= selected and found:IsA(\"Model\") then",
          "\t\told = found",
          "\tend",
          "end",
          "",
          "-- 1. Abaissement réellement appliqué à l'ancienne silhouette (Y d'origine - Y dans la place)",
          "local sink = STUDIO_SINK",
          "local oldParts: { [string]: MeshPart } = {}",
          "if old then",
          "\tlocal sinks: { number } = {}",
          "\tfor _, inst in old:GetDescendants() do",
          "\t\tif inst:IsA(\"MeshPart\") then",
          "\t\t\toldParts[inst.Name] = inst",
          "\t\t\tlocal y = OLD_Y[inst.Name]",
          "\t\t\tif y then",
          "\t\t\t\ttable.insert(sinks, y - inst.Position.Y)",
          "\t\t\tend",
          "\t\tend",
          "\tend",
          "\ttable.sort(sinks)",
          "\tif #sinks > 0 then",
          "\t\tlocal lo, hi = sinks[1], sinks[#sinks]",
          "\t\tprint(`[MET] Ancienne silhouette : abaissement mesuré {string.format(\"%.2f\", lo)} à {string.format(\"%.2f\", hi)} studs sur {#sinks} pièce(s) (script : {STUDIO_SINK})`)",
          "\t\tif hi - lo <= 0.5 and lo > STUDIO_SINK + 0.25 then",
          "\t\t\tsink = lo",
          "\t\t\twarn(`[MET] Abaissement plus fort dans la place : {string.format(\"%.2f\", sink)} studs repris pour la nouvelle silhouette`)",
          "\t\telseif hi - lo > 0.5 then",
          "\t\t\twarn(\"[MET] Abaissements différents d'une pièce à l'autre : STUDIO_SINK gardé ; vérifier l'ancienne silhouette\")",
          "\t\tend",
          "\telse",
          "\t\twarn(\"[MET] Ancienne silhouette sans pièce reconnue : STUDIO_SINK gardé\")",
          "\tend",
          "else",
          "\twarn(\"[MET] Pas d'ancienne MET_Map.Horizon.MassifSilhouetteMesh : réglages par défaut seulement\")",
          "end",
          "",
          "local recording = ChangeHistoryService:TryBeginRecording(`MET : silhouette du massif {RELIEF_VERSION}`)",
          "local done, copied, missing, extra = 0, 0, {} :: { string }, {} :: { string }",
          "local seen: { [string]: boolean } = {}",
          "for _, inst in selected:GetDescendants() do",
          "\tif inst:IsA(\"MeshPart\") then",
          "\t\tlocal placement = PARTS[inst.Name]",
          "\t\tif placement then",
          "\t\t\tseen[inst.Name] = true",
          "\t\t\tlocal key = string.match(inst.Name, \"_(%a+)$\") :: string",
          "\t\t\t-- 2. réglages par défaut (ceux de l'import du " + IMPORT['date'] + ")",
          "\t\t\tinst.Anchored = true",
          "\t\t\tinst.CanCollide = false",
          "\t\t\tinst.CanQuery = false",
          "\t\t\tinst.CanTouch = false",
          "\t\t\tinst.CastShadow = false",
          "\t\t\tinst.Material = Enum.Material.SmoothPlastic",
          "\t\t\tinst.Color = COLORS[key]",
          "\t\t\tpcall(function()",
          "\t\t\t\tinst.RenderFidelity = Enum.RenderFidelity.Precise",
          "\t\t\tend)",
          "\t\t\t-- 3. recopie depuis la pièce de même nom de l'ancienne silhouette (réglages faits à la main compris)",
          "\t\t\tlocal source = oldParts[inst.Name]",
          "\t\t\tif source then",
          "\t\t\t\tfor _, property in PART_PROPERTIES do",
          "\t\t\t\t\tcopyProperty(source, inst, property)",
          "\t\t\t\tend",
          "\t\t\t\tcopyAttributesAndTags(source, inst)",
          "\t\t\t\tif source.DoubleSided ~= inst.DoubleSided then",
          "\t\t\t\t\twarn(`[MET] {inst.Name} : DoubleSided {inst.DoubleSided} (ancienne : {source.DoubleSided}) ; se règle à l'import seulement`)",
          "\t\t\t\tend",
          "\t\t\t\tcopied += 1",
          "\t\t\tend",
          "\t\t\tinst.Size = placement.size",
          "\t\t\tinst.CFrame = CFrame.new(placement.position - Vector3.new(0, sink, 0)) * TURN",
          "\t\t\tdone += 1",
          "\t\telse",
          "\t\t\ttable.insert(extra, inst.Name)",
          "\t\tend",
          "\tend",
          "end",
          "for name in PARTS do",
          "\tif not seen[name] then",
          "\t\ttable.insert(missing, name)",
          "\tend",
          "end",
          "selected.ModelStreamingMode = Enum.ModelStreamingMode.Persistent",
          "pcall(function()",
          "\t(selected :: any).LevelOfDetail = Enum.ModelLevelOfDetail.Disabled",
          "end)",
          "local backupPath = \"(aucune)\"",
          "if old then",
          "\tfor _, property in MODEL_PROPERTIES do",
          "\t\tcopyProperty(old, selected, property)",
          "\tend",
          "\tcopyAttributesAndTags(old, selected)",
          "\t-- 4. ancienne silhouette gardée pour le retour arrière",
          "\tlocal backup = ServerStorage:FindFirstChild(\"MET_Backup\")",
          "\tif not backup then",
          "\t\tlocal folder = Instance.new(\"Folder\")",
          "\t\tfolder.Name = \"MET_Backup\"",
          "\t\tfolder.Parent = ServerStorage",
          "\t\tbackup = folder",
          "\tend",
          "\tlocal oldRelief = old:GetAttribute(RELIEF_ATTRIBUTE)",
          f"\told.Name = `MassifSilhouetteMesh_{{if typeof(oldRelief) == \"string\" then oldRelief else \"{IMPORT['relief']}\"}}`",
          "\told.Parent = backup",
          "\tbackupPath = `ServerStorage.MET_Backup.{old.Name}`",
          "end",
          "selected:SetAttribute(RELIEF_ATTRIBUTE, RELIEF_VERSION)",
          "selected.Name = \"MassifSilhouetteMesh\"",
          "if horizon then",
          "\tselected.Parent = horizon",
          "\tif horizon:FindFirstChild(\"MassifSilhouette\") then",
          "\t\twarn(\"[MET] MET_Map.Horizon.MassifSilhouette (WedgePart de BuildMountain) existe aussi : double emploi, à retirer sur décision du Studio Director\")",
          "\tend",
          "else",
          "\twarn(\"[MET] Workspace.MET_Map.Horizon introuvable : Model laissé où il est (positions monde quand même posées)\")",
          "end",
          "if recording then",
          "\tChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)",
          "end",
          "print(`[MET] Silhouette du massif {RELIEF_VERSION} : {done} MeshPart(s) placées (attendu {EXPECTED}), réglages recopiés sur {copied}, manquantes {#missing}, inconnues {#extra}, abaissement {string.format(\"%.2f\", sink)} studs`)",
          "print(`[MET] Attribut {RELIEF_ATTRIBUTE} = {tostring(selected:GetAttribute(RELIEF_ATTRIBUTE))} ; ancienne silhouette : {backupPath}`)",
          "for _, name in missing do",
          "\twarn(`[MET] MeshPart manquante : {name}`)",
          "end",
          "for _, name in extra do",
          "\twarn(`[MET] MeshPart inattendue : {name}`)",
          "end",
          "for _, line in failures do",
          "\twarn(`[MET] Propriété non recopiée : {line}`)",
          "end",
          ""]
    with open(os.path.join(HERE, "finish_massif_silhouette_studio.luau"), "w", encoding="utf-8") as f:
        f.write("\n".join(L))

    total_sink_snow, total_sink_rock = SINK + STUDIO_SINK, MARGIN + STUDIO_SINK
    F = []
    F.append(f"# Fiche d'import — Silhouette du massif {relief} (`MET_Horizon_Massif_*`)\n")
    if imported:
        F.append(f"Fiche régénérée le {today} (`--finish-only`). Statut : **importé dans Studio** — {IMPORT['place']}, "
                 f"{IMPORT['date']}, asset id **{IMPORT['asset_id']}**, `{IMPORT['path']}`. Pas vérifié en jeu.\n")
    else:
        F.append(f"Généré le {today} par `tools/blender/model_massif_silhouette.py` (Blender 5.3 headless) sur le relief "
                 f"**{relief}** (`tools/blender/massif_relief.py`, contrôlé par `py -I tools/studio/check_relief_sync.py`). "
                 "Statut : **généré et exporté** ; FBX **relu** dans une scène vide (triangles, positions, tailles et sondes "
                 f"ci-dessous mesurés sur le FBX relu). **Pas importé** : la silhouette en place dans `{IMPORT['path']}` est "
                 f"l'ancienne ({IMPORT['relief']}, asset {IMPORT['asset_id']}, importée le {IMPORT['date']}).\n")
    F.append("## But\n")
    F.append("En qualité graphique moyenne et basse, le moteur ne dessine plus le terrain au-delà d'environ 700 à 1 500 studs : "
             "le massif disparaît et l'on voit une crête coupée nette. Ce maillage reproduit le relief de **toute la carte** "
             f"et reste **partout sous la surface du terrain** (dans le maillage : neige ≥ {SINK:g} studs, roche ≥ {MARGIN:g} studs "
             f"dessous ; dans Studio, abaissé en plus de {STUDIO_SINK} studs : neige ≥ {total_sink_snow:g}, roche ≥ {total_sink_rock:g}). "
             f"Depuis le relief modelé (replat du grand chalet, rampe, village, tranchée et portails), l'ancienne silhouette "
             f"{IMPORT['relief']} dépasse du terrain (mesuré ci-dessous) et le jeu la masque près de ces zones ; celle-ci suit "
             f"le relief {relief} : avec l'attribut `ReliefVersion = \"{relief}\"` sur le Model, le jeu ne la masque plus "
             "(`SilhouetteRules.MaskZones`).\n")
    F.append("| Élément | Valeur |\n|---|---|")
    F.append("| Source | `assets/blender/horizon/massif_silhouette.blend` (régénérable, aucun réglage à la main) |")
    F.append(f"| Export | `assets/models/horizon/massif_silhouette.fbx` ({report['fbx_kb']} Ko) — aperçus `massif_silhouette_valley1.png` (vue du spawn de la vallée 1 vers le sommet), `massif_silhouette_top.png` (vue de dessus) |")
    F.append("| Reproduire | `blender --background --factory-startup --python tools/blender/model_massif_silhouette.py -- .` (tout) ; `--finish-only` : seulement cette fiche et le script de finition ; sonde seule : `tools/blender/check_massif_silhouette_zones.py -- . <fbx>` |")
    F.append(f"| Relief | `tools/blender/massif_relief.py` ({relief}) : miroir de BuildMountain (RELIEF + Sculpt des 6 vallées + massif + bord), bruit `math.noise` porté. Sommet de la carte calculé : **{fr(report['summit'][1], 1)} studs** en ({fr(report['summit'][0], 0)} ; {fr(report['summit'][2], 0)}) |")
    F.append(f"| Triangles (FBX relu) | **{report['total']}** au total, {len(parts)} MeshParts ; **max {report['max_module']} par module** (budget {BUDGET}, Art Bible §23) — {'OK' if report['budget_ok'] else 'DÉPASSÉ'} |")
    F.append(f"| Taille | {sum(COLS_BY_ROW)} modules (3 rangées de 3, 4 et 3) ; plus grande pièce {fr(max(max(p['size']) for p in parts))} studs (limite 2 048) — {'OK' if report['size_ok'] else 'DÉPASSÉ'} |")
    F.append(f"| Sous le terrain, toute la carte (60 000 rayons verticaux au hasard, avant l'abaissement Studio) | neige : écart max {fr(chk_snow['worst'], 2)} studs (exigé ≤ −{SINK:g}) ; roche : {fr(chk_rock['worst'], 2)} studs (exigé ≤ −{MARGIN:g}) ; points sans maillage : {chk_snow['miss']} — {'OK' if report['under_ok'] else 'ÉCHEC'} |")
    F.append(f"| Roche | surcouche `RockFar` relevée de {LIFT:g} studs sur les triangles dont plus de {int(ROCK_SHARE * 100)} % des colonnes sont en Rock, Slate ou Basalt (règle `materialAt`) ; {fr(report['rocky_columns_pct'])} % des colonnes de la carte sont rocheuses |")
    F.append("| Orientation | toutes les faces vers le haut (vers l'extérieur pour la jupe du bord de carte) ; un seul côté visible, comme le terrain |")
    F.append("")
    F.append("## Sonde des zones modelées (hors Studio, `check_massif_silhouette_zones.py`)\n")
    F.append("Grille fine dans les 6 vallées (pas 0,8 m ; 1,6 m au village), rayons verticaux sur le FBX relu ; dessus du "
             f"maillage **abaissé de {STUDIO_SINK} studs comme dans la place**. Valeurs en studs, négatif = sous le terrain. "
             "« Colonnes » = comparé à la surface interpolée entre les centres de colonnes de voxels (valeurs écrites par "
             f"BuildMountain ; exigé ≤ −{total_sink_snow:g} neige, ≤ −{total_sink_rock:g} roche) ; « formule » = comparé à la formule "
             "continue du relief (information : entre deux colonnes elle peut passer un peu sous l'interpolation) ; "
             "« prudent » = comparé à la surface la plus basse à 4 studs autour (lissage des voxels, pied des façades) : "
             "doit rester **négatif**.\n")
    F.append("| Zone (6 vallées) | Points | Neige colonnes / formule | Roche colonnes / formule | Prudent | Pire vallée (prudent) | Résultat |\n|---|---|---|---|---|---|---|")
    for name, z in zones.items():
        worst_v = max(z["by_valley"], key=lambda k: z["by_valley"][k])
        rock = f"{fr(z['rock_cols'], 2)} / {fr(z['rock_exact'], 2)}" if z["rock_cols"] > -1e8 else "—"
        F.append(f"| {name} | {z['points']} | {fr(z['snow_cols'], 2)} / {fr(z['snow_exact'], 2)} | {rock} | {fr(z['prudent'], 2)} | {worst_v} ({fr(z['by_valley'][worst_v], 2)}) | {'OK' if z['ok'] else 'DÉPASSE'} |")
    if report.get("zones_before"):
        F.append("")
        F.append(f"Pour comparaison, l'ancienne silhouette {IMPORT['relief']} (asset {IMPORT['asset_id']}) sur le même relief {relief}, "
                 "même sonde (prudent, studs ; positif = au-dessus du terrain) : "
                 + " ; ".join(f"{k} **+{fr(v, 0)}**" if v > 0 else f"{k} {fr(v, 0)}" for k, v in report["zones_before"].items()) + ".")
    F.append("")
    F.append("## Pièces et placement exact (studs, repère monde de BuildMountain)\n")
    F.append("**Position** = centre de la boîte englobante mesuré sur le FBX relu. Le script de finition pose "
             f"`CFrame.new(Position − (0, sink, 0)) * CFrame.Angles(0, math.pi, 0)` avec sink = {STUDIO_SINK} studs (colonne "
             "« Y dans Studio »), ou l'abaissement plus fort mesuré sur l'ancienne silhouette s'il a été augmenté à la main. "
             "Le demi-tour se fait autour du centre : X, Z et Size sont inchangés.\n")
    F.append("| MeshPart | Triangles | Position (X, Y, Z) | Y dans Studio | Size (X, Y, Z) |\n|---|---|---|---|---|")
    for p in parts:
        F.append(f"| `{p['name']}` | {p['tris']} | {fr(p['pos'][0])} ; {fr(p['pos'][1])} ; {fr(p['pos'][2])} | {fr(p['pos'][1] - STUDIO_SINK)} | {fr(p['size'][0])} × {fr(p['size'][1])} × {fr(p['size'][2])} |")
    F.append("")
    F.append("## Réglages dans Studio (posés par `tools/blender/finish_massif_silhouette_studio.luau`)\n")
    F.append(f"- Model `MassifSilhouetteMesh` dans `Workspace.MET_Map.Horizon`, **attribut `ReliefVersion = \"{relief}\"`** (le script refuse de tourner si `MET_Map.ReliefVersion` est différent).")
    F.append("- **Recopié depuis l'actuel `Horizon.MassifSilhouetteMesh`** (pièce par pièce, même nom) : `Color`, `Material`, `MaterialVariant`, `Transparency`, `Reflectance`, `CastShadow`, `CanCollide`, `CanQuery`, `CanTouch`, `Anchored`, `Locked`, `RenderFidelity`, `CollisionFidelity`, attributs, tags ; sur le Model : `ModelStreamingMode`, `LevelOfDetail`, attributs (sauf `ReliefVersion`), tags. `DoubleSided` ne se règle qu'à l'import : un écart est seulement signalé.")
    F.append(f"- Valeurs attendues (celles de l'import du {IMPORT['date']}, posées par défaut avant la recopie) : Model **ModelStreamingMode = Persistent**, **LevelOfDetail = Disabled** ; chaque MeshPart Anchored, **CanCollide / CanQuery / CanTouch = false**, **CastShadow = false**, **RenderFidelity = Precise**, SmoothPlastic, `SnowFar` #{snow_hex} / `RockFar` #{rock_hex} (DEC-046, Art Bible §27.5).")
    F.append(f"- **Abaissement** : {STUDIO_SINK} studs, ou celui mesuré sur l'ancienne silhouette s'il est plus fort et identique sur toutes ses pièces (Y d'origine dans `massif_silhouette_relief1_parts.json`).")
    F.append("- L'ancienne silhouette part dans **`ServerStorage.MET_Backup.MassifSilhouetteMesh_" + IMPORT['relief'] + "`** (retour arrière) ; à supprimer après l'accord du créateur.")
    F.append("")
    F.append("## Import pas à pas (Studio Director, DEC-025, accord du créateur requis)\n")
    F.append(f"1. **MET_Sandbox**, mode Édition, carte régénérée en {relief} : enregistrer une copie de la place (ou noter la version).")
    F.append(f"2. **Sonde (lecture seule)** : coller `tools/blender/probe_massif_relief_studio.luau` dans la barre de commande. Attendu : `ReliefVersion {relief}`, bruit < 1e-6, aucun point hors tolérance (3 studs sur terrain doux, un peu plus sur pente, fixé point par point ; 138 points dont replat, rampe, village, tranchée, parvis et crête des portails des 6 vallées), puis « Relief conforme ». Le point historique du sommet (−425 ; 75) est attendu à **701,9** studs (et non plus 895 : voir Limites). Sinon **ne pas importer**, renvoyer la sortie à l'Art.")
    F.append(f"3. **Import** Open Cloud de `assets/models/horizon/massif_silhouette.fbx` (un seul envoi), puis insertion dans la place ; le Model doit contenir **{len(parts)} MeshParts** `MET_Horizon_Massif_R?C?_SnowFar / _RockFar` (unité Mètre, pièces non fusionnées).")
    F.append("4. **Finition** : sélectionner le Model importé, coller `tools/blender/finish_massif_silhouette_studio.luau`. Attendu dans la sortie : "
             f"« {len(parts)} MeshPart(s) placées (attendu {len(parts)}), réglages recopiés sur {len(parts)}, manquantes 0, inconnues 0, abaissement 12,00 studs » "
             f"(ou plus si l'ancienne était plus basse), « Attribut ReliefVersion = {relief} ; ancienne silhouette : ServerStorage.MET_Backup.MassifSilhouetteMesh_{IMPORT['relief']} », aucune ligne « Propriété non recopiée » (si `RenderFidelity` ou `CollisionFidelity` y figure, la régler à la main comme sur l'ancienne).")
    F.append(f"5. **Contrôle** : `workspace.MET_Map.Horizon.MassifSilhouetteMesh:GetAttribute(\"ReliefVersion\")` = `\"{relief}\"` ; une seule `MassifSilhouetteMesh` dans `Horizon`. Ctrl + S.")
    F.append("6. **Captures** (éclairage Realistic), qualité **maximale** (le maillage ne doit jamais se voir), **moyenne** et **basse** : spawn de la vallée 1 vers le sommet ; replat du grand chalet ; haut de la rampe ; village vers la tranchée et un portail ; vérifier qu'aucune pièce ne perce la neige et que le relief est à l'endroit. En Play, le masque local ne doit plus rien cacher (attributs égaux).")
    F.append("7. **Retour arrière** : Ctrl + Z juste après le script ; sinon remettre `ServerStorage.MET_Backup.MassifSilhouetteMesh_" + IMPORT['relief'] + "` dans `Horizon` sous le nom `MassifSilhouetteMesh` et retirer la nouvelle.")
    F.append("")
    F.append("## Limites\n")
    F.append("- Le relief est recopié de `BuildMountain.luau` : **toute modification du relief impose de relancer ce script** (et de ré-importer) ; `check_relief_sync.py` doit être vert avant.")
    F.append("- La surface rendue par le moteur (lissage des voxels) peut s'écarter de quelques studs des hauteurs de colonnes sur les arêtes vives et au pied des façades des portails : la sonde « prudent » en tient compte (4 studs autour), la marge totale est de "
             f"{total_sink_snow:g} studs pour la neige. Non mesuré dans Studio en qualité basse.")
    if relief != "relief-1":
        F.append(f"- Constat sur le miroir du relief ({relief}) : le sommet naturel du massif, {fr(M.surface_studs(-425, 75, natural=True), 1)} studs en "
                 f"(−425 ; 75), est ramené à **{fr(M.surface_studs(-425, 75), 1)} studs** par le relief modelé (talus de déblai autour du replat de la vallée 5, au nord ; plafond calculé 279,2 m au-dessus des fronts de neige) ; "
                 f"le point le plus haut de la carte devient {fr(report['summit'][1], 1)} studs en ({fr(report['summit'][0], 0)} ; {fr(report['summit'][2], 0)}). "
                 "La silhouette suit ce relief ; la sonde Studio le confirme ou l'infirme (point « carte (-425, 75) »).")
    F.append("- Le demi-tour Y compense l'importeur 3D (constaté le " + IMPORT['date'] + ") : mêmes axes FBX que l'export précédent, à revérifier par capture.")
    F.append("- Couleurs plates (pas de texture) : la transition terrain → silhouette se fait là où le moteur arrête le terrain ; l'`Atmosphere` adoucit l'écart.")
    with open(os.path.join(ROOT, "assets", "models", "horizon", "massif_silhouette_FICHE.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(F) + "\n")


if FINISH_ONLY:
    # Relecture des mesures du dernier export (aucune ecriture de .blend, FBX ni apercu)
    with open(os.path.join(ROOT, "assets", "models", "horizon", "massif_silhouette_parts.json"), encoding="utf-8") as f:
        _js = json.load(f)
    _pm = _js["params"]
    assert (_pm["MARGIN"], _pm["LIFT"], _pm["SINK"]) == (MARGIN, LIFT, SINK), "constantes differentes du dernier export"
    _relief = _pm.get("RELIEF", "relief-1")
    write_studio_outputs(_js["parts"], _js["report"], _js["check_snow"], _js["check_rock"], _js.get("zones", {}), _relief,
                         imported=(_relief == IMPORT["relief"]))
    print(f"MASSIF_FINISH_ONLY ok parts={len(_js['parts'])} RockFar={K.PALETTE['RockFar'][0]} STUDIO_SINK={STUDIO_SINK}", flush=True)
    sys.exit(0)


# ---------------------------------------------------------------------------------------------------------------
# 1. Surface aux centres des colonnes de voxels (studs monde), identique a BuildMountain.writeChunk
R = M.RES
xs = np.arange(-M.TERRAIN_HALF_X + R / 2, M.TERRAIN_HALF_X, R)
zs = np.arange(-M.TERRAIN_HALF_Z + R / 2, M.TERRAIN_HALF_Z, R)
XX, ZZ = np.meshgrid(xs, zs)                       # [iz, ix]
HH = M.surface_studs_np(XX, ZZ)                    # Y monde de la surface (studs)
NZ, NX = HH.shape
_k = int(np.argmax(HH))
SUMMIT = (float(XX.flat[_k]), float(HH.flat[_k]), float(ZZ.flat[_k]))   # studs monde (X, Y, Z)
print(f"[massif] relief {RELIEF} ; sommet calcule {SUMMIT[1]:.1f} studs en ({SUMMIT[0]:.0f}, {SUMMIT[2]:.0f})", flush=True)
print(f"[massif] surface : {NX} x {NZ} colonnes, Y {HH.min():.1f} .. {HH.max():.1f} studs ({time.time() - t0:.1f} s)", flush=True)

# matiere de chaque colonne (regle materialAt de BuildMountain, zones protegees ignorees : elles sont planes et en neige)
gx = np.zeros_like(HH); gz = np.zeros_like(HH)
gx[:, 1:-1] = (HH[:, 2:] - HH[:, :-2]) / (2 * R)
gz[1:-1, :] = (HH[2:, :] - HH[:-2, :]) / (2 * R)
gx[:, 0], gx[:, -1] = gx[:, 1], gx[:, -2]
gz[0, :], gz[-1, :] = gz[1, :], gz[-2, :]
slope = np.degrees(np.arctan(np.sqrt(gx * gx + gz * gz)))
wx, wz = XX / M.SCALE, ZZ / M.SCALE
s_j = slope + 4 * M.noise_np(wx / 18 + 0.7, wz / 18 - 0.9, 13.1)
alt = (HH - M.GROUND_Y) / M.SCALE
slate = M.noise_np(wx / 22 - 1.3, wz / 22 + 2.9, 23.3) > 0.12
MASSIF_REF = 330.0
ROCKY = (s_j > 42) | ((s_j > 30) & slate) | ((s_j <= 30) & (alt > 0.9 * MASSIF_REF) & (s_j > 18))
print(f"[massif] colonnes rocheuses (Rock, Slate, Basalt) : {100 * ROCKY.mean():.1f} %", flush=True)


def surf(x, z):
    """Surface interpolee bilineairement entre centres de colonnes (studs)."""
    fx = np.clip((np.asarray(x) - xs[0]) / R, 0, NX - 1.000001)
    fz = np.clip((np.asarray(z) - zs[0]) / R, 0, NZ - 1.000001)
    ix, iz = np.floor(fx).astype(int), np.floor(fz).astype(int)
    tx, tz = fx - ix, fz - iz
    return ((HH[iz, ix] * (1 - tx) + HH[iz, ix + 1] * tx) * (1 - tz)
            + (HH[iz + 1, ix] * (1 - tx) + HH[iz + 1, ix + 1] * tx) * tz)


# ---------------------------------------------------------------------------------------------------------------
# 2. Grille grossiere + decimation (coordonnees en studs : X, Z monde -> Blender (x, -z), hauteur -> z Blender)
K.reset_scene()
ix_c = list(range(0, NX, COARSE)) + ([NX - 1] if (NX - 1) % COARSE else [])
iz_c = list(range(0, NZ, COARSE)) + ([NZ - 1] if (NZ - 1) % COARSE else [])
verts = [(xs[i], -zs[j], HH[j, i] - SINK) for j in iz_c for i in ix_c]
nx = len(ix_c)
faces = []
for j in range(len(iz_c) - 1):
    for i in range(nx - 1):
        a = j * nx + i
        b, c, d = a + 1, a + nx + 1, a + nx
        # z monde croissant = y Blender decroissant : ordre (a, d, c) / (a, c, b) pour une normale vers +Z
        if (i + j) % 2:
            faces += [(a, d, c), (a, c, b)]
        else:
            faces += [(a, d, b), (b, d, c)]
me = bpy.data.meshes.new("grid")
me.from_pydata(verts, [], faces)
ob = bpy.data.objects.new("grid", me)
bpy.context.scene.collection.objects.link(ob)
me.update()
assert all(p.normal.z > 0 for p in me.polygons), "grille mal orientee"
mod = ob.modifiers.new("dec", "DECIMATE")
mod.decimate_type = "COLLAPSE"
mod.ratio = RATIO
mod.use_collapse_triangulate = True
dg = bpy.context.evaluated_depsgraph_get()
bm = bmesh.new()
bm.from_object(ob, dg)
bmesh.ops.triangulate(bm, faces=bm.faces[:])
bm.normal_update()
flipped = sum(1 for f in bm.faces if f.normal.z <= 0)
# replis de la decimation (triangle retourne) : on fusionne son arete la plus courte, jusqu'a ce qu'il n'y en ait plus
for _ in range(20):
    bad = [f for f in bm.faces if f.normal.z <= 1e-4]
    if not bad:
        break
    edges = {min(f.edges, key=lambda e: e.calc_length()) for f in bad}
    bmesh.ops.collapse(bm, edges=list(edges), uvs=False)
    bm.normal_update()
print(f"[massif] grille {len(faces)} triangles -> decimee {len(bm.faces)} (ratio {RATIO}) ; faces retournees : {flipped}, "
      f"corrigees par fusion d'arete", flush=True)

# ---------------------------------------------------------------------------------------------------------------
# 3. Garantie "sous le terrain" (deficit par triangle, abaissement des sommets)
def tri_deficit(p):
    """p : 3 x (x, yb, h) en studs (yb = -z monde). Renvoie max(plan - (surface - SINK)) sur le triangle."""
    P = np.array(p)
    X, Z, Y = P[:, 0], -P[:, 1], P[:, 2]
    best = -np.inf
    # points des aretes tous les R/2
    for k in range(3):
        a, b = k, (k + 1) % 3
        L = math.hypot(X[b] - X[a], Z[b] - Z[a])
        n = max(2, int(L / (R / 2)) + 1)
        t = np.linspace(0, 1, n)
        ex, ez, ey = X[a] + (X[b] - X[a]) * t, Z[a] + (Z[b] - Z[a]) * t, Y[a] + (Y[b] - Y[a]) * t
        best = max(best, float(np.max(ey - (surf(ex, ez) - SINK))))
    # centres de colonnes contenus (exacts)
    i0 = max(0, int(math.floor((X.min() - xs[0]) / R))); i1 = min(NX - 1, int(math.ceil((X.max() - xs[0]) / R)))
    j0 = max(0, int(math.floor((Z.min() - zs[0]) / R))); j1 = min(NZ - 1, int(math.ceil((Z.max() - zs[0]) / R)))
    if i1 >= i0 and j1 >= j0:
        gx_, gz_ = np.meshgrid(xs[i0:i1 + 1], zs[j0:j1 + 1])
        d = (Z[1] - Z[2]) * (X[0] - X[2]) + (X[2] - X[1]) * (Z[0] - Z[2])
        if abs(d) > 1e-9:
            l0 = ((Z[1] - Z[2]) * (gx_ - X[2]) + (X[2] - X[1]) * (gz_ - Z[2])) / d
            l1 = ((Z[2] - Z[0]) * (gx_ - X[2]) + (X[0] - X[2]) * (gz_ - Z[2])) / d
            l2 = 1 - l0 - l1
            inside = (l0 >= -1e-9) & (l1 >= -1e-9) & (l2 >= -1e-9)
            if inside.any():
                py = l0 * Y[0] + l1 * Y[1] + l2 * Y[2]
                best = max(best, float(np.max((py - (HH[j0:j1 + 1, i0:i1 + 1] - SINK))[inside])))
    return best


def make_safe(bm):
    lower = {}
    worst = 0.0
    for f in bm.faces:
        d = tri_deficit([tuple(v.co) for v in f.verts])
        if d > 0:
            worst = max(worst, d)
            for v in f.verts:
                lower[v.index] = max(lower.get(v.index, 0.0), d + 0.01)
    bm.verts.ensure_lookup_table()
    for i, d in lower.items():
        bm.verts[i].co.z -= d
    return worst, len(lower)


bm.verts.index_update()
worst, moved = make_safe(bm)
worst2, moved2 = make_safe(bm)   # controle : apres correction, plus aucun deficit
print(f"[massif] sous le terrain : deficit max {worst:.2f} studs corrige ({moved} sommets abaisses) ; "
      f"2e passe : {worst2:.3f} studs, {moved2} sommets ({time.time() - t0:.1f} s)", flush=True)
assert moved2 == 0, "la correction n'a pas suffi"
bm.normal_update()
FLIPPED = sum(1 for f in bm.faces if f.normal.z <= 1e-4)
print(f"[massif] faces retournees apres correction : {FLIPPED}", flush=True)
for f in bm.faces:
    if f.normal.z <= 1e-4:
        print(f"[massif]   face retournee : aire {f.calc_area():.4f}, normale {tuple(round(c, 3) for c in f.normal)}, "
              f"sommets {[tuple(round(c, 1) for c in v.co) for v in f.verts]}", flush=True)

# ---------------------------------------------------------------------------------------------------------------
# 4-6. Modules, surcouche de roche, jupe exterieure
ROWS = len(COLS_BY_ROW)
Z_EDGES = np.linspace(zs[0], zs[-1], ROWS + 1)
SKIRT_Y = M.TERRAIN_MIN_Y + 2.0        # studs : bas de la jupe (au-dessus du bas du terrain, toujours enterre)
EPS = 1e-3


def rocky_share(p):
    P = np.array(p)
    X, Z = P[:, 0], -P[:, 1]
    i0 = max(0, int(math.ceil((X.min() - xs[0]) / R))); i1 = min(NX - 1, int(math.floor((X.max() - xs[0]) / R)))
    j0 = max(0, int(math.ceil((Z.min() - zs[0]) / R))); j1 = min(NZ - 1, int(math.floor((Z.max() - zs[0]) / R)))
    cx, cz = X.mean(), Z.mean()
    if i1 >= i0 and j1 >= j0:
        gx_, gz_ = np.meshgrid(xs[i0:i1 + 1], zs[j0:j1 + 1])
        d = (Z[1] - Z[2]) * (X[0] - X[2]) + (X[2] - X[1]) * (Z[0] - Z[2])
        if abs(d) > 1e-9:
            l0 = ((Z[1] - Z[2]) * (gx_ - X[2]) + (X[2] - X[1]) * (gz_ - Z[2])) / d
            l1 = ((Z[2] - Z[0]) * (gx_ - X[2]) + (X[0] - X[2]) * (gz_ - Z[2])) / d
            inside = (l0 >= 0) & (l1 >= 0) & (1 - l0 - l1 >= 0)
            if inside.sum() >= 3:
                return float(ROCKY[j0:j1 + 1, i0:i1 + 1][inside].mean())
    i = int(np.clip(round((cx - xs[0]) / R), 0, NX - 1)); j = int(np.clip(round((cz - zs[0]) / R), 0, NZ - 1))
    return float(ROCKY[j, i])


def to_blender(co):
    """studs (x, -z, y) -> Blender metres (x, y, z) avec +Y Blender = -Z Roblox."""
    return Vector((co[0] * STUD, co[1] * STUD, co[2] * STUD))


objs = []
modules = []
for r in range(ROWS):
    X_EDGES = np.linspace(xs[0], xs[-1], COLS_BY_ROW[r] + 1)
    for c in range(COLS_BY_ROW[r]):
        mb = bm.copy()
        x0, x1 = X_EDGES[c], X_EDGES[c + 1]
        z0, z1 = Z_EDGES[r], Z_EDGES[r + 1]
        # coupe : garder x0 <= x <= x1 et z0 <= z <= z1 (y Blender = -z)
        for co, no in (((x0, 0, 0), (-1, 0, 0)), ((x1, 0, 0), (1, 0, 0)), ((0, -z0, 0), (0, 1, 0)), ((0, -z1, 0), (0, -1, 0))):
            geom = mb.verts[:] + mb.edges[:] + mb.faces[:]
            bmesh.ops.bisect_plane(mb, geom=geom, dist=1e-6, plane_co=co, plane_no=no, clear_outer=True)
        bmesh.ops.triangulate(mb, faces=mb.faces[:])
        degenerate = [f for f in mb.faces if f.calc_area() < 1e-6]
        if degenerate:
            bmesh.ops.delete(mb, geom=degenerate, context="FACES")
        mb.normal_update()
        tag = f"R{r + 1}C{c + 1}"
        # surcouche de roche
        rock_tris = [tuple(tuple(v.co) for v in f.verts) for f in mb.faces if rocky_share([tuple(v.co) for v in f.verts]) > ROCK_SHARE]
        # jupe : aretes de bord situees sur le bord exterieur de la carte
        skirt = 0
        for e in [e for e in mb.edges if len(e.link_faces) == 1]:
            a, b = e.verts
            on_edge = False
            for axis, lim in ((0, xs[0]), (0, xs[-1]), (1, -zs[0]), (1, -zs[-1])):
                if abs(a.co[axis] - lim) < EPS and abs(b.co[axis] - lim) < EPS:
                    on_edge = True
            if not on_edge:
                continue
            f = e.link_faces[0]
            # sens de l'arete dans la face (interieur a gauche) -> mur (a, a_bas, b_bas, b) vers l'exterieur
            loop = next(l for l in f.loops if l.edge == e)
            va, vb = loop.vert, loop.link_loop_next.vert
            ba = mb.verts.new((va.co.x, va.co.y, SKIRT_Y))
            bb = mb.verts.new((vb.co.x, vb.co.y, SKIRT_Y))
            mb.faces.new((va, ba, bb, vb))
            skirt += 1
        bmesh.ops.remove_doubles(mb, verts=mb.verts[:], dist=1e-4)
        bmesh.ops.triangulate(mb, faces=mb.faces[:])
        for v in mb.verts:
            v.co = to_blender(v.co)
        for f in mb.faces:
            f.smooth = True
        snow_me = bpy.data.meshes.new(f"{NAME}_{tag}_SnowFar")
        mb.to_mesh(snow_me)
        mb.free()
        snow_me.materials.append(K.material("SnowFar"))
        o1 = bpy.data.objects.new(snow_me.name, snow_me)
        rb = bmesh.new()
        for tri in rock_tris:
            rb.faces.new([rb.verts.new(to_blender((p[0], p[1], p[2] + LIFT))) for p in tri])
        bmesh.ops.remove_doubles(rb, verts=rb.verts[:], dist=1e-4)
        for f in rb.faces:
            f.smooth = True
        rock_me = bpy.data.meshes.new(f"{NAME}_{tag}_RockFar")
        rb.to_mesh(rock_me)
        rb.free()
        rock_me.materials.append(K.material("RockFar"))
        o2 = bpy.data.objects.new(rock_me.name, rock_me)
        for o in (o1, o2):
            # aretes vives au-dela de 40 deg (comme le reste du kit)
            o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons))
            bpy.context.scene.collection.objects.link(o)
            objs.append(o)
        modules.append(dict(tag=tag, snow=o1.name, rock=o2.name, skirt=skirt,
                            tris=len(snow_me.polygons) + len(rock_me.polygons)))
        print(f"[massif] module {tag} : neige {len(snow_me.polygons)} + roche {len(rock_me.polygons)} triangles "
              f"(jupe {skirt} aretes)", flush=True)
bpy.data.objects.remove(ob)
bm.free()

# ---------------------------------------------------------------------------------------------------------------
# Verification independante : lancer de rayons verticaux sur des points tires au hasard (hors grille)
def check(objs_key, need):
    rng = np.random.default_rng(7)
    tree_objs = [o for o in objs if o.name.endswith(objs_key)]
    bvh = []
    for o in tree_objs:
        b = bmesh.new(); b.from_mesh(o.data)
        bvh.append(BVHTree.FromBMesh(b)); b.free()
    n, worst, miss = 60000, -1e9, 0
    px = rng.uniform(xs[0] + 1, xs[-1] - 1, n)
    pz = rng.uniform(zs[0] + 1, zs[-1] - 1, n)
    ref = surf(px, pz)
    hits = 0
    for k in range(n):
        orig = Vector((px[k] * STUD, -pz[k] * STUD, 2000 * STUD))
        top = None
        for t in bvh:
            loc, nrm, idx, dist = t.ray_cast(orig, Vector((0, 0, -1)))
            if loc is not None and nrm.z > 0.05 and (top is None or loc.z > top):
                top = loc.z
        if top is None:
            miss += 1
            continue
        hits += 1
        worst = max(worst, top / STUD - ref[k])
    return dict(points=n, hits=hits, miss=miss, worst=round(worst, 3), need=-need)


chk_snow = check("_SnowFar", SINK)
chk_rock = check("_RockFar", MARGIN)
print(f"[massif] CONTROLE neige : {chk_snow} ; roche : {chk_rock}", flush=True)

# ---------------------------------------------------------------------------------------------------------------
# Export FBX + relecture
blend = os.path.join(ROOT, "assets", "blender", "horizon", "massif_silhouette.blend")
fbx = os.path.join(ROOT, "assets", "models", "horizon", "massif_silhouette.fbx")
os.makedirs(os.path.dirname(blend), exist_ok=True)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=blend)
bpy.ops.object.select_all(action="DESELECT")
for o in objs:
    o.select_set(True)
bpy.context.view_layer.objects.active = objs[0]
bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS",
                         axis_forward="-Z", axis_up="Y", object_types={"MESH"}, mesh_smooth_type="FACE",
                         use_mesh_modifiers=True, add_leaf_bones=False, bake_anim=False, path_mode="AUTO")


def render_views():
    sc = bpy.context.scene
    K.setup_render(sc, res=(1280, 560), samples=16)
    sc.world.node_tree.nodes["Background"].inputs["Color"].default_value = (*K.hex_rgb("8FB3E3"), 1)
    cd = bpy.data.cameras.new("Cam"); cd.lens = 24; cd.clip_start = 1; cd.clip_end = 5000
    cam = bpy.data.objects.new("Cam", cd); sc.collection.objects.link(cam); sc.camera = cam
    spawn = Vector((-1000, 1802, 10 + 6))          # studs (x, -z, y) : spawn de la vallee 1 + hauteur d'yeux
    summit = Vector((SUMMIT[0], -SUMMIT[2], SUMMIT[1]))   # sommet calcule (studs : x, -z, y)
    cam.location = spawn * STUD
    cam.rotation_euler = ((summit - spawn) * STUD).to_track_quat("-Z", "Y").to_euler()
    K.render_to(sc, os.path.join(ROOT, "assets", "models", "horizon", "massif_silhouette_valley1.png"))
    cd.type = "ORTHO"; cd.ortho_scale = 2 * M.TERRAIN_HALF_Z * STUD * 1.05
    sc.render.resolution_x, sc.render.resolution_y = 760, 1000
    cam.location = Vector((0, 0, 3000 * STUD)); cam.rotation_euler = (0, 0, 0)
    K.render_to(sc, os.path.join(ROOT, "assets", "models", "horizon", "massif_silhouette_top.png"))


if DO_RENDER:
    render_views()

K.reset_scene()
bpy.ops.import_scene.fbx(filepath=fbx, axis_forward="-Z", axis_up="Y")
back = sorted([o for o in bpy.context.scene.objects if o.type == "MESH"], key=lambda o: o.name)
parts = []
for o in back:
    mn, mx = K.world_bbox([o])
    # Blender (m) -> Roblox (studs) : X = x, Y = z, Z = -y
    pos = ((mn.x + mx.x) / 2 / STUD, (mn.z + mx.z) / 2 / STUD, -(mn.y + mx.y) / 2 / STUD)
    size = ((mx.x - mn.x) / STUD, (mx.z - mn.z) / STUD, (mx.y - mn.y) / STUD)
    parts.append(dict(name=o.name, tris=K.tri_count(o), pos=[round(v, 3) for v in pos], size=[round(v, 3) for v in size]))
by_module = {}
for p in parts:
    by_module.setdefault(p["name"].rsplit("_", 1)[0], 0)
    by_module[p["name"].rsplit("_", 1)[0]] += p["tris"]
total = sum(p["tris"] for p in parts)
# Sonde des zones modelees (replat, rampe, village, portails des 6 vallees) sur les pieces relues, abaissees comme dans Studio
import check_massif_silhouette_zones as ZC
zones = ZC.zone_check(back, STUDIO_SINK, SINK, MARGIN, log=lambda m: print(m, flush=True))
zones_before = None
if OLD_FBX and os.path.exists(OLD_FBX):
    K.reset_scene()
    bpy.ops.import_scene.fbx(filepath=OLD_FBX, axis_forward="-Z", axis_up="Y")
    _old = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    print(f"[massif] meme sonde sur l'ancienne silhouette ({IMPORT['relief']}) :", flush=True)
    zones_before = {k: v["prudent"] for k, v in ZC.zone_check(_old, STUDIO_SINK, SINK, MARGIN,
                                                               log=lambda m: print(m, flush=True)).items()}
ok_zones = all(z["ok"] for z in zones.values())
ok_budget = max(by_module.values()) <= BUDGET
ok_size = max(max(p["size"]) for p in parts) <= 2048
ok_tris = total == sum(m["tris"] for m in modules) and FLIPPED == 0
ok_under = chk_snow["worst"] <= -SINK + 0.05 and chk_rock["worst"] <= -MARGIN + 0.05 and chk_snow["miss"] == 0
report = dict(total=total, parts=len(parts), max_module=max(by_module.values()), budget_ok=ok_budget, size_ok=ok_size,
              tris_ok=ok_tris, flipped=FLIPPED, under_ok=ok_under, fbx_kb=os.path.getsize(fbx) // 1024, ratio=RATIO,
              rocky_columns_pct=round(100 * float(ROCKY.mean()), 1), seconds=round(time.time() - t0, 1),
              relief=RELIEF, summit=[round(v, 1) for v in SUMMIT], zones_ok=ok_zones, zones_before=zones_before)
print("MASSIF_REPORT " + json.dumps(report), flush=True)
with open(os.path.join(ROOT, "assets", "models", "horizon", "massif_silhouette_parts.json"), "w", encoding="utf-8") as f:
    json.dump(dict(report=report, check_snow=chk_snow, check_rock=chk_rock, zones=zones, parts=parts,
                   params=dict(MARGIN=MARGIN, LIFT=LIFT, SINK=SINK, COARSE_STUDS=COARSE * R, COLS_BY_ROW=list(COLS_BY_ROW),
                               RELIEF=RELIEF, STUDIO_SINK=STUDIO_SINK)),
              f, indent=1, ensure_ascii=False)

# ---------------------------------------------------------------------------------------------------------------
# Script de finition Studio et fiche (FBX tout neuf : pas encore importe)
write_studio_outputs(parts, report, chk_snow, chk_rock, zones, RELIEF, imported=(RELIEF == IMPORT["relief"]))
print(f"MASSIF_DONE ok={ok_budget and ok_size and ok_tris and ok_under and ok_zones} relief={RELIEF} ({time.time() - t0:.1f} s)",
      flush=True)
