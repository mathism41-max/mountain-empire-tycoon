# report_audit_collisions.py : rapport Markdown de l'audit des collisions (lit le JSON de audit_collisions.py).
# Propriétaire : art-blender-artist. Python 3 seul (pas de Blender). Usage : py -3 -I tools/blender/report_audit_collisions.py <racine>
import json, os, sys

root = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.getcwd())
src = os.path.join(root, "docs", "reports", "audit-collisions-art-2026-12-09.json")
dst = os.path.join(root, "docs", "reports", "audit-collisions-art-2026-12-09.md")
D = json.load(open(src, encoding="utf-8"))
M = D["models"]
IMP = ("mur", "rampe", "plateau")


def n(v, d=1):
    return f"{v:.{d}f}".replace(".", ",")


def lua(v):
    return f"{v:.2f}".rstrip("0").rstrip(".")


def imp_holes(r):
    return [h for h in r.get("holes", []) if h["cls"] in IMP]


def sev(r):
    lv = [i[0] for i in r.get("issues", [])]
    if "erreur" in lv:
        return 0
    if imp_holes(r) or "important" in lv:
        return 1
    if r.get("holes") or "mineur" in lv:
        return 2
    return 3


SEV = {0: "erreur", 1: "à corriger", 2: "mineur", 3: "ok"}
kinds = {}
for r in M:
    kinds[r.get("kind") or "?"] = kinds.get(r.get("kind") or "?", 0) + 1
by_sev = {s: [r for r in M if sev(r) == s] for s in range(4)}
solid = [r for r in M if r.get("kind") in ("solide", "habillage")]

L = []
L += ["# Audit des collisions des modèles Art — 2026-12-09", "",
      "Statut : **exécuté localement** (Blender 5.3 headless). **Rien n'a été modifié** : ni Studio, ni les scripts de finition, "
      "ni les fiches. Ce rapport propose des corrections ; elles seront faites dans les scripts `model_*.py` (Parts `V.Cols`) puis "
      "régénérées, et appliquées dans Studio seulement après le « oui » du créateur pour le lot (DEC-025).", "",
      "## Méthode", "",
      "- Outil : `tools/blender/audit_collisions.py` (mesure) puis `tools/blender/report_audit_collisions.py` (ce rapport). Détail "
      "complet : `docs/reports/audit-collisions-art-2026-12-09.json`.",
      "- Sources : les tables `SPECS` / `COLLIDERS` des 62 scripts `tools/blender/finish_*_studio.luau` (Parts du dossier "
      "`Colliders`), les lignes « Collisions : » des fiches `docs/reports/import-*.md`, et chaque FBX relu dans Blender.",
      f"- Chaque surface du FBX est échantillonnée (environ 1 point par stud²) ; un point est **couvert** s'il est dans une Part de "
      f"collision agrandie de {n(D['tol'], 2)} stud. Les Parts des modèles posés en même temps comptent aussi : étapes cumulatives "
      "(`_2` sur `_1`), habillages (`OverlayOf`, `_Trim`) et blocs du grand chalet.",
      "- Classes de surface (joueur de 5 studs) : **mur** (vertical, 1,2 à 7 studs du sol), **rampe** (pente de 10 à 60°, sous 7 studs), "
      "**plateau** (plat, 1,2 à 7 studs) = importants ; **mur haut** et **toit** (au-dessus de 7 studs) = mineurs, à traiter "
      "seulement si le joueur peut y monter. Ignorés : dessous, sol et congères sous 1,2 stud, clés décoratives (lumières, tissus, "
      "papier, feuillage, cristal), groupes cachés par défaut.",
      f"- Un trou = des points non couverts voisins (cases de {n(D['cell'], 0)} studs), d'au moins 2 studs² (importants) ou 8 studs² "
      "(mineurs). La boîte proposée est la boîte alignée du trou (épaisseur minimale 1 stud) : **à affiner** à la main pour les "
      "toits en pente (coin ou Part tournée).",
      "- Contrôles des Parts : taille nulle ou négative, mince (< 0,2 stud), sous le sol, vide (mur invisible), ne couvrant qu'un "
      "groupe caché, dépassant l'objet de plus de 2 studs, nom en double ; fiche différente du script.",
      "- Types : **solide** (bâtiment ou objet ≥ 2,5 studs de haut) ; **habillage** (posé sur une base) ; **petit objet** "
      "(collision facultative) ; **pièce montée** (toit, pignon, fenêtre, porte, enseigne murale, lustre : la collision est "
      "portée par la maison ou le mur assemblé) ; **exempté** (accessoires d'avatar, personnages, chiens, cinématiques, "
      "horizon, pièces de la dameuse, sièges de télésiège qui bougent, buissons traversables).",
      "- Limite : le statut « importé dans Studio » ne peut pas être prouvé d'ici. La colonne **code** indique si le nom est cité dans "
      "`src/` (donc probablement en jeu) : c'est l'ordre de priorité proposé.", "",
      "## 1. Bilan", "",
      f"- **{len(M)} modèles** lus dans {len({r['file'] for r in M})} scripts de finition : "
      + ", ".join(f"{v} {k}" for k, v in sorted(kinds.items(), key=lambda t: -t[1])) + ".",
      f"- **{len(by_sev[0])} en erreur**, **{len(by_sev[1])} à corriger** (trou important ou Part fautive), "
      f"{len(by_sev[2])} avec remarques mineures, {len(by_sev[3])} sans remarque.",
      f"- Parts de collision contrôlées : {sum(r.get('n_boxes', 0) for r in M)}. Aucune taille nulle ou négative"
      + ("." if not any("taille nulle" in i[1] for r in M for i in r.get("issues", [])) else " : voir les erreurs."),
      ]
mur = [r["coverage"]["mur"] for r in solid if "mur" in r.get("coverage", {})]
if mur:
    tot = sum(c[0] for c in mur)
    cov = sum(c[0] * c[1] / 100 for c in mur)
    L.append(f"- Murs des modèles solides : {n(100 * cov / tot)} % de la surface couverte ({n(tot, 0)} studs² mesurés).")
L.append("")

L += ["## 2. Priorités (erreurs puis trous importants ; modèles cités dans le code d'abord)", "",
      "| # | Modèle | Script | Type | Parts | Murs couverts | Trous importants | Code | Défaut principal |",
      "|---|---|---|---|---|---|---|---|---|"]
prio = sorted(by_sev[0] + by_sev[1], key=lambda r: (sev(r), not r.get("in_code"),
                                                   -sum(h["area"] for h in imp_holes(r))))
for i, r in enumerate(prio, 1):
    c = r.get("coverage", {}).get("mur")
    main = ""
    errs = [x[1] for x in r.get("issues", []) if x[0] in ("erreur", "important")]
    if errs:
        main = errs[0]
    elif imp_holes(r):
        h = imp_holes(r)[0]
        main = f"{h['cls']} `{h['key']}` ({h['group'] or 'racine'}) {n(h['area'])} studs² non couverts"
    L.append(f"| {i} | `{r['model']}` | {r['file'].replace('finish_', '').replace('_studio.luau', '')} | {r.get('kind')} | "
             f"{r.get('n_boxes', 0)} | {n(c[1]) + ' %' if c else '—'} | {len(imp_holes(r))} | {'oui' if r.get('in_code') else ''} | {main} |")
L.append("")

L += ["## 3. Corrections proposées par modèle", "",
      "Boîtes dans le repère du pivot du Model (studs, comme les tables `SPECS`). À recopier dans le script `model_*.py` du lot "
      "sous forme de `V.Cols.add` (repère Blender) ou directement dans `SPECS` pour essai ; noms `Fix…` provisoires.", ""]
for r in prio + by_sev[2]:
    L.append(f"### `{r['model']}` ({SEV[sev(r)]})")
    meta = f"Script `{r['file']}`, {r.get('n_boxes', 0)} Parts, type {r.get('kind')}"
    if r.get("family"):
        meta += f", couvert aussi par : {', '.join('`' + f + '`' for f in r['family'])}"
    if r.get("fbx"):
        meta += f", FBX `{r['fbx']}`"
    if r.get("bbox"):
        lo, hi = r["bbox"]
        meta += f", emprise {n(hi[0] - lo[0])} × {n(hi[1] - lo[1])} × {n(hi[2] - lo[2])} studs"
    L += [meta + ".", ""]
    cov = r.get("coverage", {})
    if cov:
        L.append("Couverture : " + " ; ".join(f"{k} {n(v[1])} % de {n(v[0], 0)} studs²" for k, v in cov.items()) + ".")
        L.append("")
    for lv, msg in r.get("issues", []):
        L.append(f"- [{lv}] {msg}")
    hs = r.get("holes", [])
    if hs:
        L += ["", "| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |", "|---|---|---|---|---|"]
        for h in hs[:8]:
            c, s = h["center"], h["size"]
            L.append(f"| {h['cls']} | `{h['key']}` ({h['group'] or 'racine'}) | {n(h['area'])} | ({n(c[0], 2)} ; {n(c[1], 2)} ; "
                     f"{n(c[2], 2)}) | {n(s[0], 2)} × {n(s[1], 2)} × {n(s[2], 2)} |")
        if len(hs) > 8:
            L.append(f"| … | {len(hs) - 8} trous de plus dans le JSON | | | |")
        imp = imp_holes(r)[:6]
        if imp:
            L += ["", "```lua"]
            for j, h in enumerate(imp, 1):
                c, s = h["center"], h["size"]
                nm = {"mur": "Wall", "rampe": "Ramp", "plateau": "Deck"}[h["cls"]]
                L.append(f'{{ name = "Fix{nm}_{j}", cf = CFrame.new({lua(c[0])}, {lua(c[1])}, {lua(c[2])}, 1, 0, 0, 0, 1, 0, 0, 0, 1), '
                         f"size = Vector3.new({lua(s[0])}, {lua(s[1])}, {lua(s[2])}) }}, -- {h['key']}")
            L.append("```")
    L.append("")

L += ["## 4. Tableau complet", "",
      "| Modèle | Script | Type | Parts | Murs couverts | Rampes | Trous imp. / mineurs | Code | Verdict |",
      "|---|---|---|---|---|---|---|---|---|"]
for r in sorted(M, key=lambda r: (r["file"], r["model"])):
    cov = r.get("coverage", {})
    c, rp = cov.get("mur"), cov.get("rampe")
    L.append(f"| `{r['model']}` | {r['file'].replace('finish_', '').replace('_studio.luau', '')} | {r.get('kind')} | "
             f"{r.get('n_boxes', 0)} | {n(c[1]) + ' %' if c else '—'} | {n(rp[1]) + ' %' if rp else '—'} | "
             f"{len(imp_holes(r))} / {len(r.get('holes', [])) - len(imp_holes(r))} | {'oui' if r.get('in_code') else ''} | {SEV[sev(r)]} |")
L.append("")

L += ["## 5. Propositions pour le pipeline (à valider par le Studio Director)", "",
      "1. Lancer `audit_collisions.py --only <motif>` à la fin de chaque `run_pipeline` et écrire la couverture des murs dans la "
      "fiche : un lot ne passe plus « ok » si un mur ou une rampe de plus de 2 studs² n'est pas couvert.",
      "2. Les anciens scripts sans table `SPECS` (collisions par maillage : dameuse, garage, location v3 et v2) passent aux Parts "
      "`Colliders` quand ils sont refaits : une MeshPart qui collisionne coûte plus cher (PS5) et suit mal les formes concaves.",
      "3. Toits : collisions seulement là où le joueur peut monter (terrasses, toits plats accessibles) ; sinon rien, pour rester léger.",
      "4. Vérification finale en jeu (QA) : marcher le long de chaque façade, monter chaque escalier et rampe, sauter sur les "
      "rebords ; activer `Workspace.Colliders` visibles dans MET_Sandbox pour la capture.", "",
      "## Limites", "",
      "- Mesure géométrique, pas un test de jeu : une ouverture voulue (porte ouverte, passage sous un auvent) peut sortir comme "
      "« trou » ; une Part qui couvre l'objet peut quand même bloquer un passage voulu. Chaque correction est à relire.",
      "- Le statut « importé » n'est pas vérifiable sans Studio : rien ici ne dit qu'un modèle est en jeu.",
      "- Les modèles sans `*_parts.json` ni FBX au nom du modèle n'ont pas de mesure de couverture (marqués « FBX introuvable »)."]
open(dst, "w", encoding="utf-8", newline="\n").write("\n".join(L) + "\n")
print(f"REPORT_DONE lines={len(L)} prio={len(prio)} minor={len(by_sev[2])} ok={len(by_sev[3])}")
