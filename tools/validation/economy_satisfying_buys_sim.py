"""Achats satisfaisants (DEC-095) : ce que le joueur voit à chaque achat, sur la courbe B (DEC-093, étape 2).

Propriétaire : game-economy-designer. Référence : docs/design/ACHATS_SATISFAISANTS.md.
Usage : py -3 -I -X utf8 tools/validation/economy_satisfying_buys_sim.py [-v] [--every=N] [--weight=W] [--grand=N]
  -v       : liste des gros moments du joueur central (après les propositions)
  --every / --weight / --grand : exploration d'autres réglages (défaut : 5, 2, 50 ; ACHATS_SATISFAISANTS §3)
Python 3 standard, déterministe (~20 s).

N'ÉCRIT RIEN. Réutilise en LECTURE SEULE le simulateur de l'étape 2 (economy_curve_b_sim.py, importé comme module,
jamais modifié par ce script) : même catalogue, mêmes prix, même joueur glouton (prend toujours le moins
cher). On ajoute un journal par achat (recette avant / après, famille, palier) et on compare deux réglages :

  AVANT  = étape 2 telle quelle (aucun palier visuel, aucun changement de points).
  APRÈS  = propositions de ACHATS_SATISFAISANTS.md :
    P1. « Étoile de ligne » tous les 5 niveaux d'une ligne sans fin, DÉCALÉE d'une ligne à l'autre (sinon les 6
        lignes tombent sur leur palier dans la même minute, puis plus rien pendant longtemps). Le niveau-étoile
        rapporte ×2 points d'affluence ; les autres niveaux de la MÊME tranche de la MÊME ligne sont réduits pour que
        le total de la tranche reste celui de l'étape 2 (rien n'est donné en plus). Paliers 1 et 2 (tranches de 2 et
        8 niveaux par ligne < 2 étoiles) : étoile visuelle seulement si la tranche compte moins de N niveaux.
    P2. Grand palier de ligne tous les 50 niveaux (décalé lui aussi) : nouvel élément de décor, pas de points en plus.
    P3. Au palier 10, les niveaux sans fin s'ouvrent en 10 parts : l'exception n ouvre la part n + 1 (les 9
        exceptions ne s'achètent plus toutes dans les 11 dernières minutes).
  Les deux réglages sont comparés sur la courbe (recette, fin du contenu, plus long écart sans achat).

Contrôles : voir la fin de main() ; sortie « TOUS LES CONTRÔLES PASSENT » attendue.
"""
from __future__ import annotations

import io
import math
import os
import sys
from contextlib import redirect_stdout

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
VERBOSE = "-v" in sys.argv
_saved = sys.argv
sys.argv = [sys.argv[0]]
with redirect_stdout(io.StringIO()):
    import economy_curve_b_sim as B  # noqa: E402  (lecture seule : catalogue, prix, joueur)
sys.argv = _saved

L = B.L
LINE_EVERY = 5           # P1 : palier de ligne (« étoile ») tous les N niveaux
for _a in sys.argv[1:]:  # exploration : --every=N (palier de ligne), --grand=N (grand palier)
    if _a.startswith("--every="):
        LINE_EVERY = int(_a.split("=")[1])
LINE_WEIGHT = 2.0        # P1 : le niveau-palier vaut W niveaux ordinaires de sa tranche (total de tranche inchangé)
GRAND_EVERY = 50         # P2 : grand palier de ligne tous les N niveaux (décor, pas de points en plus)
for _a in sys.argv[1:]:
    if _a.startswith("--grand="):
        GRAND_EVERY = int(_a.split("=")[1])
    if _a.startswith("--weight="):
        LINE_WEIGHT = float(_a.split("=")[1])
P10_PARTS = 10           # P3 : parts du palier 10 ouvertes par les exceptions
GATE_FROM = 11           # P3 bis (exploration) : parts ouvertes par les achats uniques dès ce palier (11 = jamais)
for _a in sys.argv[1:]:
    if _a.startswith("--gate="):
        GATE_FROM = int(_a.split("=")[1])
COUNT_JALONS = [50, 100, 250, 500, 1000, 1500, 2000, 2500]


def phases(n):
    """Décalage du palier de chaque ligne : la ligne i (achetée en i-ième position d'un tour de 6) a son palier au
    niveau j tel que j ≡ round(i × (n − 1) / L) (mod n). Avec le glouton, les paliers tombent alors à intervalles
    réguliers (un tous les n × 0,75 min / 6 en moyenne) au lieu d'être groupés."""
    return [round(i * (n - 1) / L) % n for i in range(L)]


LINE_PHASE = phases(LINE_EVERY)
GRAND_PHASE = phases(GRAND_EVERY)

FAMILY_NAMES = {
    "sansfin": "Niveau sans fin",
    "UP": "Amélioration à niveaux finis",
    "BUILD": "Petit endroit (répétable)",
    "V1": "Objet de station (V1)",
    "GC": "Morceau du grand chalet",
    "VIL": "Plaque du village",
    "VLV": "Niveau du village",
    "LOT": "Lotissement",
    "LOOK": "Apparence (v2 / v3)",
    "AC_R": "Après-chalet · revenu",
    "AC_C": "Après-chalet · décor",
    "AC_S": "Style de chalet",
    "AC_2": "Morceau du refuge (chalet 2)",
    "AC_3": "Morceau du lac gelé (chalet 3)",
    "AC_E": "Exception (moment animé)",
}
# Familles modélisées achat par achat dans l'étape 2 (les autres passent par la couche de base agrégée : leur gain
# individuel n'y a pas de sens, le serveur devra le calculer avec la vraie formule).
PER_ITEM = ("sansfin", "AC_R", "AC_2", "AC_3")


def family(fam, d):
    if fam == "sansfin":
        return "sansfin"
    if fam == "UP" and d.get("line", "").startswith("Build/"):
        return "BUILD"
    if fam.startswith("AC_"):
        return "AC_" + d["kind"]
    return fam


def is_line_mark(line, lvl):
    return lvl % LINE_EVERY == LINE_PHASE[line]


def is_grand_mark(line, lvl):
    return lvl % GRAND_EVERY == GRAND_PHASE[line]


class LogPlayer(B.Player):
    """Joueur de l'étape 2 avec un journal par achat. after=False : AVANT (étape 2 telle quelle) ; True : APRÈS."""

    def __init__(self, model, eff, check_s, after=False):
        super().__init__(model, eff, check_s)
        self.after_mode = after
        self.log = []
        self.norm = {}
        # P3 bis : achats uniques de chaque palier (hors ouvreur du palier suivant, hors répétables).
        openers = {B.TIER_DEFS[p][1] for p in range(2, 11)}
        self.gate_items, self.gate_owned = {}, {}
        for k in self.QUEUES:
            for d in self.q[k]:
                if not d.get("repeat") and f"{d['src']}:{d['key']}" not in openers:
                    self.gate_items.setdefault(d["tier"], set()).add(id(d))
        if after:
            # Facteur des niveaux ordinaires, par (ligne, tranche), pour que le total de points de la tranche soit
            # exactement celui de l'étape 2 (somme géométrique pondérée, même raison que endless_points).
            en = model.cat["endless"]
            for i in range(L):
                for b in range(1, 11):
                    s0, s1 = self.starts[b], self.starts[b + 1]
                    tot = marks = 0.0
                    for j in range(s0, s1):
                        p = B.endless_points(en, b, i, j - s0)
                        tot += p
                        if is_line_mark(i, j + 1):
                            marks += p
                    rest = tot - marks
                    # Tranche plus courte qu'un palier (paliers 1 et 2 : 2 et 8 niveaux par ligne) : palier visuel
                    # seulement, pas de points en plus (sinon les autres niveaux tomberaient à presque rien).
                    if s1 - s0 < LINE_EVERY or rest <= 0:
                        self.norm[(i, b)] = None
                    else:
                        self.norm[(i, b)] = (tot - LINE_WEIGHT * marks) / rest
            if min(v for v in self.norm.values() if v is not None) <= 0:
                raise ValueError("LINE_WEIGHT trop fort pour une tranche")

    def level_cap(self):
        cap = super().level_cap()
        if not self.after_mode:
            return cap
        p = self.tier
        if p >= GATE_FROM and p < 10:
            # P3 bis (exploration, --gate=N) : dans les paliers N à 9, chaque achat unique du palier ouvre une part
            # de la tranche sans fin. Si aucun achat unique du palier n'est proposé, la tranche s'ouvre en entier
            # (jamais de blocage).
            ids = self.gate_items.get(p, set())
            heads = any(self.i[k] < len(self.q[k]) and id(self.q[k][self.i[k]]) in ids for k in self.QUEUES)
            if ids and heads:
                per = self.m.cat["endless"][p]["per_line"]
                cap = min(cap, self.starts[p] + math.ceil(per * (self.gate_owned.get(p, 0) + 1) / (len(ids) + 1)))
        if p == 10:
            # P3 : la part k + 1 du palier 10 s'ouvre avec la k-ième exception (k = exceptions possédées).
            k = self.i["AC_EX"]
            per = self.m.cat["endless"][10]["per_line"]
            cap = min(cap, self.starts[10] + math.ceil(per * (k + 1) / P10_PARTS))
        return cap

    def buy(self, o, t):
        fam, price, d = o
        before = self.income()
        tier0 = self.tier
        lvl = None
        if fam == "sansfin":
            lvl = self.levels[d] + 1
            if self.after_mode:
                en = self.m.cat["endless"]
                j = self.levels[d]
                b = B.band_of(self.starts, j)
                pts = B.endless_points(en, b, d, j - self.starts[b])
                nm = self.norm[(d, b)]
                if nm is not None:
                    w = LINE_WEIGHT if is_line_mark(d, lvl) else nm
                    self.aff += pts * (w - 1.0)  # super().buy() ajoute pts : total = pts × w
        if fam != "sansfin" and id(d) in self.gate_items.get(d["tier"], ()):
            self.gate_owned[d["tier"]] = self.gate_owned.get(d["tier"], 0) + 1
        super().buy(o, t)
        after = self.income()
        fk = family(fam, d if fam != "sansfin" else {})
        self.log.append(dict(
            t=t, fam=fk, line=d if fam == "sansfin" else None,
            key=f"line{d}" if fam == "sansfin" else f"{d['src']}:{d['key']}",
            name=B.ENDLESS_LINES[d] if fam == "sansfin" else d.get("name", d["key"]),
            price=price / 100.0, before=before, after=after, tier_up=self.tier > tier0, tier=self.tier, lvl=lvl))


def moment(e, after):
    """3 = gros moment, 2 = changement visible dans le monde, 1 = petit (niveau sans fin ordinaire).
    Gros moment (demande du créateur relayée : palier de renommée, morceau de chalet, style) : nouveau palier,
    morceau d'un des 3 chalets, style, exception, bâtiment V1, niveau du village ; APRÈS : + grand palier de ligne."""
    if e["tier_up"] or e["fam"] in ("GC", "AC_2", "AC_3", "AC_S", "AC_E", "V1", "VLV"):
        return 3
    if e["fam"] == "sansfin":
        if not after:
            return 1
        if is_grand_mark(e["line"], e["lvl"]):
            return 3
        return 2 if is_line_mark(e["line"], e["lvl"]) else 1
    return 2


def gap_count(times, a, b):
    pts = [a] + sorted(x for x in times if a <= x < b) + [b]
    return max(y - x for x, y in zip(pts, pts[1:])), len(pts) - 2


def worst_gap(times, a, b):
    pts = [a] + sorted(x for x in times if a <= x < b) + [b]
    return max(zip(pts, pts[1:]), key=lambda x: x[1] - x[0])


def q(v, f):
    v = sorted(v)
    return v[min(len(v) - 1, int(f * (len(v) - 1) + 0.5))] if v else float("nan")


def eur(x):
    return B.eur(x * 100)


def end_of(pl):
    return min(B.T_END, pl.finished or B.T_HORIZON)


def main():
    results = []

    def check(name, ok, detail=""):
        results.append((bool(ok), name, detail))

    with redirect_stdout(io.StringIO()):
        cat = B.build_catalogue()
        model = B.Model(cat)
        B.calibrate_lambda(model)
    before = {n: LogPlayer(model, eff, chk).run() for n, (eff, chk) in B.PROFILES.items()}
    after = {n: LogPlayer(model, eff, chk, after=True).run() for n, (eff, chk) in B.PROFILES.items()}
    cb, ca = before["central"], after["central"]
    end_c = end_of(cb)
    print("Achats satisfaisants (DEC-095) sur la courbe B de l'étape 2 (economy_curve_b_sim importé en lecture seule)")
    print(f"Décalage des paliers de ligne (niveau ≡ phase mod {LINE_EVERY}) : {LINE_PHASE} ; "
          f"grands paliers (mod {GRAND_EVERY}) : {GRAND_PHASE}\n")
    for n in before:
        print(f"  {n:8} : {len(before[n].log)} achats après le Réveil ; fin du contenu {B.fmt_t(before[n].finished)} "
              f"(avant) -> {B.fmt_t(after[n].finished)} (après)")
    print()

    # ---- 1. Gain affiché par famille (central, AVANT). ----
    print("=== 1. Gain de recette au moment de l'achat, par famille (central, étape 2 telle quelle) ===")
    print("  famille                         achats  gain médian (p10 · max)     + €/min médian vers 1 h · 4 h · 10 h · 20 h"
          "       rentable en")
    fams = {}
    for e in cb.log:
        if e["t"] <= end_c:
            fams.setdefault(e["fam"], []).append(e)
    zero = {}
    for fk, label in FAMILY_NAMES.items():
        v = fams.get(fk, [])
        if not v:
            continue
        g = [(e["after"] / e["before"] - 1) * 100 for e in v]
        pos = [e for e in v if e["after"] > e["before"] * (1 + 1e-9)]
        zero[fk] = len(v) - len(pos)
        if not pos:
            print(f"  {label:<31} {len(v):5d}  aucun gain de recette (effet : objet, beauté ou moment)")
            continue
        cells = []
        for m in (60, 240, 600, 1200):
            near = [e["after"] - e["before"] for e in pos if abs(e["t"] - m) <= 30]
            cells.append(eur(q(near, 0.5)) if near else "—")
        pb = [e["price"] / (e["after"] - e["before"]) for e in pos]
        tag = "" if fk in PER_ITEM else "  (*)"
        print(f"  {label:<31} {len(v):5d}  {q(g, 0.5):5.2f} % ({q(g, 0.1):4.2f} · {max(g):5.1f} %)   "
              f"{' · '.join(cells):<46} {q(pb, 0.5):5.0f} min{tag}")
    print("  (*) couche de base agrégée : le gain d'un achat isolé n'y est pas modélisé (le serveur le calculera)\n")

    print("=== 1 bis. Un niveau sans fin, par palier (central) : AVANT -> APRÈS (niveau ordinaire · niveau-palier) ===")
    tier_rows = {}
    for p in range(1, 11):
        vb = [e for e in cb.log if e["fam"] == "sansfin" and e["tier"] == p]
        va = [e for e in ca.log if e["fam"] == "sansfin" and e["tier"] == p]
        gb = q([(e["after"] / e["before"] - 1) * 100 for e in vb], 0.5)
        go = q([(e["after"] / e["before"] - 1) * 100 for e in va if not is_line_mark(e["line"], e["lvl"])], 0.5)
        gm = q([(e["after"] / e["before"] - 1) * 100 for e in va if is_line_mark(e["line"], e["lvl"])], 0.5)
        ge = q([e["after"] - e["before"] for e in vb], 0.5)
        pr = q([e["price"] for e in vb], 0.5)
        inc = q([e["before"] for e in vb], 0.5)
        tier_rows[p] = (gb, go, gm)
        print(f"    palier {p:2d} : {len(vb):4d} niv. · recette ~{eur(inc):>10}/min · prix ~{eur(pr):>10} · "
              f"+{eur(ge):>10}/min (+{gb:4.2f} %) -> +{go:4.2f} % · palier +{gm:4.2f} %")
    print()

    # ---- 2. Achats sans gain de recette. ----
    print("=== 2. Achats sans gain de recette dans le modèle (ils doivent montrer autre chose) ===")
    for fk, n in zero.items():
        if n:
            names = sorted({e["name"] for e in fams[fk] if e["after"] <= e["before"] * (1 + 1e-9)})
            ex = ", ".join(names[:5]) + (" …" if len(names) > 5 else "")
            print(f"  {FAMILY_NAMES[fk]:<31} {n:4d} : {ex}")
    print()

    # ---- 3. Rythme des moments. ----
    def rhythm_table(runs, mode):
        out2, out3 = {}, {}
        print("    tranche        visible (niv. >= 2) : prudent · central · rapide      gros moment (niv. 3) : prudent · "
              "central · rapide   (plus long écart min · nombre)")
        for a, b in B.WINDOWS:
            c2, c3 = [], []
            for n in ("prudent", "central", "rapide"):
                pl = runs[n]
                bb = min(b, end_of(pl))
                if bb <= a:
                    c2.append("     —    ")
                    c3.append("     —    ")
                    continue
                g2, n2 = gap_count([e["t"] for e in pl.log if moment(e, mode) >= 2], a, bb)
                g3, n3 = gap_count([e["t"] for e in pl.log if moment(e, mode) >= 3], a, bb)
                out2[n] = max(out2.get(n, 0), g2)
                out3[n] = max(out3.get(n, 0), g3)
                c2.append(f"{g2:5.1f}·{n2:4d}")
                c3.append(f"{g3:5.1f}·{n3:4d}")
            print(f"    {B.fmt_t(a):>6}-{B.fmt_t(b):<7}   {'  '.join(c2)}          {'  '.join(c3)}")
        return out2, out3

    print("=== 3. Rythme des moments, AVANT (étape 2 telle quelle) ===")
    b2, b3 = rhythm_table(before, False)
    print("=== 3 bis. Rythme des moments, APRÈS (P1 paliers de ligne décalés, P2 grands paliers, P3 parts du palier 10) ===")
    a2, a3 = rhythm_table(after, True)
    for lab, runs, mode in (("avant", before, False), ("après", after, True)):
        pl = runs["central"]
        t3 = [e["t"] for e in pl.log if moment(e, mode) >= 3 and e["t"] <= end_c]
        w = worst_gap(t3, B.CARNET_MIN, end_of(pl))
        print(f"  central {lab} : {len(t3)} gros moments, 1 toutes les {(end_of(pl) - B.CARNET_MIN) / max(1, len(t3)):.0f}"
              f" min en moyenne ; plus long écart {w[1] - w[0]:.0f} min ({B.fmt_t(w[0])} -> {B.fmt_t(w[1])})")
    exc_b = [e["t"] for e in cb.log if e["fam"] == "AC_E"]
    exc_a = [e["t"] for e in ca.log if e["fam"] == "AC_E"]
    print(f"  exceptions (central) : avant {B.fmt_t(min(exc_b))} -> {B.fmt_t(max(exc_b))} ; "
          f"après {B.fmt_t(min(exc_a))} -> {B.fmt_t(max(exc_a))} (écarts "
          + ", ".join(f"{y - x:.0f}" for x, y in zip(sorted(exc_a), sorted(exc_a)[1:])) + " min)")
    if VERBOSE:
        for e in ca.log:
            if moment(e, True) >= 3 and e["fam"] != "sansfin":
                print(f"     {B.fmt_t(e['t']):>8}  {FAMILY_NAMES[e['fam']]:<30} {e['name']}"
                      + ("  (nouveau palier)" if e["tier_up"] else ""))
    print()

    # ---- 4. Paliers de ligne. ----
    print(f"=== 4. Paliers de ligne (APRÈS) : tous les {LINE_EVERY} niveaux, grands paliers tous les {GRAND_EVERY} ===")
    line_gap = {}
    for n in ("prudent", "central", "rapide"):
        pl = after[n]
        end = end_of(pl)
        ms = [e["t"] for e in pl.log if e["fam"] == "sansfin" and is_line_mark(e["line"], e["lvl"]) and e["t"] <= end]
        gs = [e["t"] for e in pl.log if e["fam"] == "sansfin" and is_grand_mark(e["line"], e["lvl"]) and e["t"] <= end]
        line_gap[n] = gap_count(ms, 60, end)[0]
        print(f"  {n:8} : {len(ms)} paliers de ligne (1 toutes les {(end - B.CARNET_MIN) / max(1, len(ms)):.1f} min, plus "
              f"long écart après 1 h {line_gap[n]:.0f} min) ; {len(gs)} grands paliers ; {max(pl.levels)} niveaux par ligne")
    # Même mesure SANS décalage (tous les paliers au même niveau), pour montrer pourquoi on décale.
    ms0 = [e["t"] for e in cb.log if e["fam"] == "sansfin" and e["lvl"] % LINE_EVERY == 0 and e["t"] <= end_c]
    print(f"  sans décalage (central) : plus long écart après 1 h {gap_count(ms0, 60, end_c)[0]:.0f} min\n")

    # ---- 5. Jalons de nombre d'achats. ----
    print("=== 5. Jalons de nombre d'achats (heure atteinte ; achats du Réveil non comptés) ===")
    jal = {}
    for n in ("prudent", "central", "rapide"):
        pl = after[n]
        row = []
        for k in COUNT_JALONS:
            t = pl.log[k - 1]["t"] if len(pl.log) >= k else None
            jal.setdefault(k, {})[n] = t
            row.append(B.fmt_t(t) if t is not None else "—")
        print(f"  {n:8} : " + " · ".join(f"{k}: {r}" for k, r in zip(COUNT_JALONS, row)))
    print()

    # ---- 6. Effet des propositions sur la courbe. ----
    print("=== 6. APRÈS / AVANT : recette du central, fin du contenu, plus long écart sans achat ===")
    marks = list(range(30, 1735, 30)) + [1735]  # toutes les 30 min jusqu'à la fin du contenu du central
    def near_tier_change(n, m):
        # Comme le contrôle de fidélité de l'étape 2 : à moins de 15 min d'un changement de palier, les deux joueurs
        # ne sont pas au même palier (quelques minutes d'avance ou de retard) ; le rapport n'a pas de sens.
        return any(abs(m - pl.tier_at[p]) < 15 for pl in (before[n], after[n]) for p in pl.tier_at if p > 1)

    ratios = {n: [after[n].samples[m][0] / before[n].samples[m][0] for m in marks
                  if m in after[n].samples and not near_tier_change(n, m)] for n in before}
    print("  central : " + " · ".join(f"{B.fmt_t(m)} {after['central'].samples[m][0] / cb.samples[m][0]:.3f}"
                                     for m in marks[1::4] if not near_tier_change("central", m)))
    gaps_ba = {}
    for n in before:
        gb = max(B.max_gap(before[n].buys, a, min(b, end_of(before[n]))) for a, b in B.WINDOWS if a < end_of(before[n]))
        ga = max(B.max_gap(after[n].buys, a, min(b, end_of(after[n]))) for a, b in B.WINDOWS if a < end_of(after[n]))
        gaps_ba[n] = (gb, ga)
        print(f"  {n:8} : recette {min(ratios[n]):.3f} à {max(ratios[n]):.3f} ; fin {B.fmt_t(before[n].finished)} -> "
              f"{B.fmt_t(after[n].finished)} ; plus long écart sans achat {gb:.1f} -> {ga:.1f} min")
    print()

    # ---- 7. Coffres et vitrine (5 % « libre », hors simulation d'achats). ----
    print("=== 7. Coffres et vitrine (part « libre » de 5 % ; minutes de recette d'ARGENT §20) ===")
    # Coffres : minutes définitives du 2026-12-10 (même ancrage que la vitrine, economy_chest_launch_sim.py C1).
    for k, mins in (("coffre Pin", 0.83), ("coffre Alpin", 2.5), ("coffre Sommet", 7.4), ("coffre de l'aurore", 20),
                    ("vitrine Commun", 0.83), ("vitrine Rare", 4.13), ("vitrine Épique", 12.4),
                    ("vitrine Légendaire (-25 %)", 33 * 0.75)):
        print(f"  {k:<27} {mins:5.2f} min de recette ; tout le « libre » dessus : 1 toutes les {mins / B.LIBRE:4.0f} min")
    print()

    # ---- Contrôles. ----
    check("S1. niveau-palier lisible : au moins 2,5 × le gain d'un niveau ordinaire, à chaque palier 3 à 10 (APRÈS)",
          all(tier_rows[p][2] >= 2.5 * tier_rows[p][1] for p in range(3, 11)),
          " ; ".join(f"p{p} {tier_rows[p][2]:.2f}/{tier_rows[p][1]:.2f} %" for p in range(3, 11)))
    check("S2. moments visibles (niv. >= 2, APRÈS) : au plus 10 min d'écart (central), 15 min (prudent)",
          a2["central"] <= 10.0 and a2["prudent"] <= 15.0,
          f"avant : central {b2['central']:.1f}, prudent {b2['prudent']:.1f} ; après : central {a2['central']:.1f}, "
          f"prudent {a2['prudent']:.1f}, rapide {a2['rapide']:.1f} min")
    check("S3. gros moments (niv. 3, APRÈS) : au plus 45 min d'écart (central, règle ARGENT §4), 60 min (prudent)",
          a3["central"] <= 45.0 and a3["prudent"] <= 60.0,
          f"avant : central {b3['central']:.0f}, prudent {b3['prudent']:.0f} ; après : central {a3['central']:.0f}, "
          f"prudent {a3['prudent']:.0f}, rapide {a3['rapide']:.0f} min")
    no_gain = [fk for fk in PER_ITEM if zero.get(fk)]
    check("S4. aucun achat productif modélisé achat par achat sans gain (sans-fin, revenus, chalets 2 et 3)",
          not no_gain, ", ".join(f"{FAMILY_NAMES[f]} {zero[f]}" for f in no_gain) or "aucun")
    check("S5. les 9 exceptions s'étalent (APRÈS) : au moins 15 min entre deux, en moyenne (central)",
          (max(exc_a) - min(exc_a)) / 8 >= 15.0, f"moyenne {(max(exc_a) - min(exc_a)) / 8:.0f} min "
                                                 f"(avant {(max(exc_b) - min(exc_b)) / 8:.1f} min)")
    check("S6. propositions neutres pour la courbe : recette APRÈS/AVANT dans [0,93 ; 1,07] et fin à ± 3 % (3 profils)",
          all(0.93 <= r <= 1.07 for v in ratios.values() for r in v)
          and all(abs(after[n].finished - before[n].finished) <= 0.03 * before[n].finished for n in before),
          "; ".join(f"{n} {min(v):.3f}-{max(v):.3f}" for n, v in ratios.items()))
    check("S7. rythme d'achat tenu (APRÈS) : plus long écart sans achat <= 2,5 min (central, DEC-095), <= 6 min "
          "(prudent, règle du skill d'économie §3)",
          gaps_ba["central"][1] <= 2.5 and gaps_ba["prudent"][1] <= 6.0,
          "; ".join(f"{n} {gb:.1f} -> {ga:.1f} min" for n, (gb, ga) in gaps_ba.items()))
    check("S8. jalons : 100e achat avant 45 min, 1 000e avant 10 h, 2 500e atteint avant la fin (central)",
          jal[100]["central"] is not None and jal[100]["central"] <= 45 and jal[1000]["central"] is not None
          and jal[1000]["central"] <= 600 and jal[2500]["central"] is not None,
          f"100e {B.fmt_t(jal[100]['central'])}, 1000e {B.fmt_t(jal[1000]['central'])}, "
          f"2500e {B.fmt_t(jal[2500]['central']) if jal[2500]['central'] else '—'}")

    print("=== Contrôles ===")
    for ok, name, det in results:
        print(f"  {'OK' if ok else 'ÉCHEC'} {name} ({det})")
    allok = all(r[0] for r in results)
    print("\n" + ("TOUS LES CONTRÔLES PASSENT" if allok else "AU MOINS UN CONTRÔLE ÉCHOUE"))
    return 0 if allok else 1


if __name__ == "__main__":
    sys.exit(main())
