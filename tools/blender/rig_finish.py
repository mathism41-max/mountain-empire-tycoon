# rig_finish.py : morceaux Luau communs aux scripts de finition des MODELES ANIMES (squelette), 2026-12-09.
# Proprietaire : art-blender-artist. Utilise par model_companions.py et glisse_dog.py (prochains lots de modeles animes).
#
# Pourquoi (constats de l'import du 2026-12-09, skill import-blender-roblox §2 bis) :
#  1. Orientation. Les 6 animaux de decor sont arrives tete vers -Z, les 7 compagnons et le chien de traineau tete vers +Z,
#     avec les MEMES reglages d'export (verifie sur les FBX : GlobalSettings Y haut, noeuds racines a -90 deg en X, poses de
#     liaison identiques). Ce qui differe dans le fichier : (a) le premier noeud racine du FBX (ordre alphabetique des
#     objets) : `_Rig` chez les animaux a socle (Rig < Skin < Socle), une piece FIXE `_Anchor` chez les compagnons et le
#     chien (Anchor < ...), comme chez les batiments qui arrivent tous avec un demi-tour ; (b) l'os `Root` decale en hauteur
#     chez les animaux a socle, a l'origine ailleurs. La regle exacte du 3D Importer n'est pas prouvee (aucun banc fait).
#     Donc le script de finition MESURE au lieu de supposer : il compare la position d'un os de repere (le plus en avant ou
#     le plus en arriere du corps) a celle attendue, et fait le demi-tour seulement si elle est inversee.
#  2. Animator. Le 3D Importer cree un `AnimationController` SANS `Animator` : il faut l'ajouter s'il manque, meme quand
#     l'AnimationController existe deja.
from mathutils import Vector

U = 0.28  # metres par stud


def front_bone(bones):
    """bones : [(nom, tete (m), queue (m), parent)] en Blender (avant = +Y). Os dont la TETE est la plus loin de l'origine en Y
    (Roblox ne garde que la tete de l'os). Retourne (nom, Z Roblox attendu en studs, pivot au sol au centre, tete vers -Z)."""
    best = max(bones, key=lambda b: abs(b[1][1]))
    return best[0], round(-best[1][1] / U, 3)


def luau_orient_fn():
    """Fonction Luau `orientHead(model, boneName, expectedZ, origin)` : demi-tour seulement si l'os de repere est du mauvais
    cote (meme correction que celle faite a la main le 2026-12-09). Idempotente (attribut MET_FacadeFix)."""
    return [
        "-- Orientation (skill import-blender-roblox §2 bis) : la tête doit regarder −Z du pivot. Le 3D Importer ne donne pas",
        "-- toujours le même sens aux modèles animés (animaux de décor : −Z ; compagnons et chien du 2026-12-09 : +Z) : on MESURE",
        "-- la position d'un os de repère par rapport à l'origine au sol, et on fait le demi-tour seulement si elle est inversée.",
        "-- Puis pivot au sol, au milieu du corps, avec son sens d'origine : GetPivot().LookVector = avant de l'animal.",
        "local function orientHead(model: Model, boneName: string, expectedZ: number, origin: Vector3): string",
        "\tlocal pivot = model:GetPivot()",
        "\tlocal msg = \"\"",
        "\tlocal bone: Bone? = nil",
        "\tfor _, d in model:GetDescendants() do",
        "\t\tif d:IsA(\"Bone\") and d.Name == boneName then",
        "\t\t\tbone = d :: Bone",
        "\t\t\tbreak",
        "\t\tend",
        "\tend",
        "\tif model:GetAttribute(\"MET_FacadeFix\") == \"180\" then",
        "\t\tmsg = \"demi-tour déjà fait\"",
        "\telseif not bone then",
        "\t\tmsg = `os {boneName} introuvable : CONTRÔLE VISUEL`",
        "\telse",
        "\t\tlocal z = pivot.Rotation:PointToObjectSpace((bone :: Bone).WorldPosition - origin).Z",
        "\t\tlocal zr = math.floor(z * 100 + 0.5) / 100",
        "\t\tif math.abs(z) < 0.02 then",
        "\t\t\tmsg = `os {boneName} au centre (z = {zr}) : CONTRÔLE VISUEL`",
        "\t\telseif z * expectedZ > 0 then",
        "\t\t\tmsg = `sens juste ({boneName} z = {zr}, attendu {expectedZ})`",
        "\t\telse",
        "\t\t\tlocal around = CFrame.new(origin) * pivot.Rotation",
        "\t\t\tmodel:PivotTo(around * CFrame.Angles(0, math.pi, 0) * around:Inverse() * pivot)",
        "\t\t\tmodel:SetAttribute(\"MET_FacadeFix\", \"180\")",
        "\t\t\tmsg = `demi-tour fait ({boneName} était à z = {zr}, attendu {expectedZ})`",
        "\t\tend",
        "\tend",
        "\tlocal target = CFrame.new(origin) * pivot.Rotation",
        "\tlocal pp = model.PrimaryPart",
        "\tif pp then",
        "\t\tpp.PivotOffset = pp.CFrame:Inverse() * target",
        "\telse",
        "\t\tmodel.WorldPivot = target",
        "\tend",
        "\treturn msg",
        "end",
    ]


def luau_anchor_origin(indent="\t"):
    """Lignes Luau : `origin` = centre au sol de la boite `_Anchor` (pivot du script Blender), sinon position du pivot."""
    i = indent
    return [
        f"{i}local origin = model:GetPivot().Position",
        f"{i}for _, p in model:GetDescendants() do",
        f"{i}\tif p:IsA(\"BasePart\") and string.sub(p.Name, -7) == \"_Anchor\" then",
        f"{i}\t\torigin = (p.CFrame * CFrame.new(0, -p.Size.Y / 2, 0)).Position -- origine au sol, au milieu du corps",
        f"{i}\tend",
        f"{i}end",
    ]


def luau_animator(indent="\t"):
    """Lignes Luau : AnimationController + Animator, l'Animator ajoute aussi sous un AnimationController deja present."""
    i = indent
    return [
        f"{i}local ac = model:FindFirstChildOfClass(\"AnimationController\")",
        f"{i}if not ac then",
        f"{i}\tac = Instance.new(\"AnimationController\")",
        f"{i}\tac.Parent = model",
        f"{i}end",
        f"{i}if not (ac :: AnimationController):FindFirstChildOfClass(\"Animator\") then",
        f"{i}\tInstance.new(\"Animator\").Parent = ac -- le 3D Importer crée l'AnimationController sans Animator",
        f"{i}end",
    ]
