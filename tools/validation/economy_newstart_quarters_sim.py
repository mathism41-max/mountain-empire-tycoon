"""Quartiers de renommée 6 à 10 ouverts par les niveaux de l'arche, courbe B allumée (DEC-143, DEC-144), et carte des
6 heures avec la courbe B (NOUVEAU_DEBUT_ECONOMIE §11.3).

Propriétaire : game-economy-designer. Références : docs/design/NOUVEAU_DEBUT_ECONOMIE.md §11, docs/design/COURBE_B_TERMES.md,
docs/design/MODELES_STATION.md §9 bis (DEC-098 option A), docs/design/ARGENT_QUI_ACCELERE.md §17 à §26,
docs/design/CARTE_6_HEURES.md §2 (règle des couleurs).
Usage (depuis la racine du dépôt) : py -3 -I -X utf8 tools/validation/economy_newstart_quarters_sim.py [-v] [--carte]
  --carte : la carte des 6 heures courbe B allumée, tranche par tranche (tableaux Markdown, 3 profils).
Python 3 standard, déterministe, environ 1 min. LECTURE SEULE : réutilise economy_curve_b_sim (même calage, mêmes
joueurs) ; n'écrit aucun fichier. Montants affichés en EUROS DU JEU (DEC-126 : l'entier de la Config se lit en euros ;
le simulateur de la courbe B compte en « centimes » d'avant DEC-126, d'où le facteur 100 de eur_jeu()).

Décisions du créateur : DEC-143 (quartiers 6 à 10 aux niveaux 48, 51, 54, 57 et 60 de l'arche, +3 à +7 % de
visiteurs, courbe B allumée à la sortie) ; DEC-144 point 1, réponse A (ARCHE-R : renommée du palier 6 divisée par
1,12, des paliers 7 à 10 par 1,25 ; règle « renommée seule >= ×1,4 » levée au palier 7). Depuis DEC-144, ARCHE-R est
la Config (economy_curve_b_sim --write) ; ce script compare encore aux deux modèles d'avant.

Variantes (4 joueurs : prudent, central, rapide, rapide + boosts de la courbe B) :
  AVANT   : modèle d'avant DEC-143 (quartier p au palier p, renommée divisée par le cumul des quartiers du palier).
  ARCHE   : quartiers par l'arche, renommée d'avant (rejeté par DEC-144 : il accélère l'argent).
  ARCHE-R : quartiers par l'arche, renommée recalée = Config/EconomyRenown (RETENU, DEC-144).

Contrôles :
 N1. Config ↔ simulation : EconomyNewStart.Quarters = ARCH_QUARTERS (DEC-143), mêmes % et même ordre que
     EconomyRenown.Quarters, mêmes niveaux d'arche (archLevel) ; niveaux strictement croissants entre 11 et 60 ;
     l'arche a bien 60 pastilles (10 plaques du Réveil + 50 dans le calendrier de la courbe B).
 N2. EconomyNewStart.Provisional = false (DEC-143).
 N3. Garde-fou levé (DEC-144) : EconomyRenown recalée (Tiers[p].quarterVisitorsPct = RENOWN_SPLIT_PCT) et
     EconomyNewStart.QuartersNeedRenownResplit = false ; ARCHE (renommée d'avant) fait toujours échouer au moins un
     contrôle de la courbe B : le recalage reste nécessaire.
 N4. ARCHE-R tient la courbe B (mêmes seuils que economy_curve_b_sim, aucun desserré) : paliers 7 à 10 à ±3 % d'AVANT
     (4 joueurs) ; fins du contenu central 27-31 h, rapide >= 20 h, rapide + boosts >= 15 h ; recette du central entre
     0,85 et 1,25 × B' (hors ±15 min d'un changement de palier) ; cumul <= 1,15 × B' après le palier 5 ; central au
     plus 2,5 min sans achat, prudent au plus 6 min ; solde jamais écrêté à MaxCents avant 35 h.
 N5. Chaque quartier se voit : à son ouverture, les clients par skieur (renommée × quartiers) montent exactement des
     points annoncés (rien n'est repris au même moment).
 N6. Carte des 6 heures (courbe B allumée), ce que le simulateur mesure vraiment : de 15 min à 6 h, aucune tranche
     ROUGE par la mesure « sans aucun achat » (3 profils), et au moins 24 achats par heure dans chaque tranche après
     3 h (12 pour le prudent). La mesure « sans vraie nouveauté » est une INFORMATION : le modèle ne voit ni les
     chapitres, ni les coffres mis en vente, ni les branches de l'arbre (la carte v2 les avait estimés, marqués (e)) ;
     ses trous sont listés pour la narration et la carte des 6 heures.
 Information : sauts vus au changement de palier ; heures des quartiers comparées à la carte v2 (courbe B éteinte).
"""
from __future__ import annotations

import copy
import io
import os
import re
import sys
from contextlib import redirect_stdout

VERBOSE = "-v" in sys.argv
CARTE = "--carte" in sys.argv
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
_saved_argv = sys.argv
sys.argv = [sys.argv[0]]
with redirect_stdout(io.StringIO()):
    import economy_curve_b_sim as CB  # noqa: E402
sys.argv = _saved_argv

NEWSTART_CFG = os.path.join(ROOT, "src", "shared", "Config", "EconomyNewStart.luau")
RENOWN_CFG = os.path.join(ROOT, "src", "shared", "Config", "EconomyRenown.luau")

# ---------------------------------------------------------------------------
# 0. Valeurs (DEC-143, DEC-144 ; source unique : economy_curve_b_sim).
# ---------------------------------------------------------------------------
ARCH_QUARTERS = {CB.ARCH_QUARTER_LEVEL[p]: CB.QUARTER_PCT[p] for p in sorted(CB.QUARTER_PCT)}  # niveau -> %
ARCH_MAX = 60                                        # 3 lignes de 20 pastilles (Upgrades.WelcomeSign)
# Heures des niveaux de l'arche dans la carte v2 (courbe B ÉTEINTE ; NOUVEAU_DEBUT_ECONOMIE §7). Information.
CARTE_B_OFF = {"rapide": (227, 254, 272, 289, 304), "central": (270, 307, 331, 355, 376),
               "prudent": (315, 369, 403, 435, 470)}
TIER_TOL = 0.03                                      # N4 : paliers 7 à 10 à ±3 % d'AVANT
BOOST = (180 + 30 * 2 + 30 * 5) / 240                # rapide + boosts (contrôle 9 de economy_curve_b_sim)
PROFILES = {"prudent": (0.85, 30, 1.0), "central": (1.0, CB.DT_S, 1.0), "rapide": (1.15, CB.DT_S, 1.0),
            "rapide+boosts": (1.15, CB.DT_S, BOOST)}
MARKS = (90, 120, 180, 240, 300, 360, 420, 480, 540, 600, 720, 840, 960, 1080, 1200, 1320, 1440, 1560, 1680, 1735)
# Carte des 6 heures : règle des couleurs de CARTE_6_HEURES §2 (cibles T sans vraie nouveauté : 6 min jusqu'à 1 h,
# 8 min jusqu'à 3 h, 10 min ensuite ; achats par heure après 3 h : 24, 12 pour le flâneur ; plus longue durée sans
# achat : ORANGE au-delà de 3 min (6), ROUGE au-delà de 5 min (10)). Tranches de 15 min, de 15 min à 6 h.
COLORS = ["VERT", "JAUNE", "ORANGE", "ROUGE"]
SLOT = 15
# « Vraie nouveauté » dans le modèle de la courbe B : un objet de contenu (V1 : école, hôtel, boutiques ; GC : bloc du
# grand chalet ; VIL : bâtiment du village ; AC : après-chalet), une ligne d'amélioration qui s'ouvre, un changement
# de palier, un quartier. Ne comptent pas : les niveaux suivants d'une ligne, apparences, niveaux du village, lotissements, niveaux sans fin. Les nouveautés hors simulateur
# (chapitres, coffres mis en vente, branches de l'arbre) ne sont PAS comptées : la carte est donc pessimiste.
NEWS_FAMS = ("V1", "GC", "VIL", "AC_CH", "AC_OT", "AC_EX")
fmt = CB.fmt_t


def eur_jeu(c):
    """Montant du simulateur de la courbe B (centimes d'avant DEC-126) -> affichage du jeu (euros entiers ×100)."""
    return CB.eur(c * 100)


# ---------------------------------------------------------------------------
# 1. Lecture de la Config (lecture seule).
# ---------------------------------------------------------------------------
def read_newstart():
    src = open(NEWSTART_CFG, encoding="utf-8").read()
    m = re.search(r"\bQuarters\s*=\s*\{((?:[^{}]|\{[^{}]*\})*)\}", src)
    quarters = ([(int(a), int(b)) for a, b in re.findall(r"archLevel\s*=\s*(\d+)\s*,\s*visitorsPct\s*=\s*(\d+)",
                                                          m.group(1))] if m else None)
    prov = re.search(r"^\s*Provisional\s*=\s*(true|false)", src, re.M)
    guard = re.search(r"^\s*QuartersNeedRenownResplit\s*=\s*(true|false)", src, re.M)
    return dict(quarters=quarters, provisional=(prov.group(1) == "true") if prov else None,
                guard=(guard.group(1) == "true") if guard else None)


def read_renown():
    src = open(RENOWN_CFG, encoding="utf-8").read()
    m = re.search(r"\bQuarters\s*=\s*\{((?:[^{}]|\{[^{}]*\})*)\}", src)
    quarters = [(int(a), int(b), int(c)) for a, b, c in re.findall(
        r"tier\s*=\s*(\d+)\s*,\s*archLevel\s*=\s*(\d+)\s*,\s*visitorsPct\s*=\s*(\d+)", m.group(1))]
    qv = {int(a): int(b) for a, b in re.findall(r"\bid\s*=\s*(\d+),(?:[^{}])*?quarterVisitorsPct\s*=\s*(\d+)", src)}
    return dict(quarters=quarters, tier_q=qv)


# ---------------------------------------------------------------------------
# 2. Modèles et joueur (le joueur de la courbe B compte déjà le niveau de l'arche).
# ---------------------------------------------------------------------------
def variant(model, mode):
    """Copie du modèle calé : AVANT (palier), ARCHE (arche, renommée d'avant), ARCHE-R (= le modèle, la Config)."""
    if mode == "ARCHE-R":
        return model
    m2 = copy.copy(model)
    m2.arch = False
    m2.quarter_pct = dict(CB.QUARTER_PCT)
    m2.split_quarters()  # renommée d'avant : divisée par le cumul des quartiers du palier
    if mode == "ARCHE":
        m2.arch = True
        m2.arch_q = dict(ARCH_QUARTERS)
    return m2


class LogPlayer(CB.Player):
    """Joueur de la courbe B ; note chaque achat (heure, famille, clé) et les ouvertures de quartier."""

    def __init__(self, *a, **k):
        super().__init__(*a, **k)
        self.log = []
        self.q_steps = []  # (t, niveau, clients par skieur avant, après)
        self.lines_open = {}

    def visitors_factor(self):
        return self.m.renown[self.tier] * self.m.visitors_q(self.tier, self.arch_level)

    def buy(self, o, t):
        fam, _price, d = o
        before, lvl = self.visitors_factor(), self.arch_level
        super().buy(o, t)
        self.log.append((t, fam, "" if fam == "sansfin" else d.get("key", "")))
        line = d.get("line") if fam == "UP" else None
        if line and line not in self.lines_open:
            self.lines_open[line] = t  # une ligne qui s'ouvre = vraie nouveauté (CARTE_6_HEURES §2)
        if self.arch_level != lvl and self.arch_level in ARCH_QUARTERS:
            self.q_steps.append((t, self.arch_level, before, self.visitors_factor()))


def seen_jumps(m):
    return {p: m.renown[p] / m.renown[p - 1] * (m.quarter[p] / m.quarter[p - 1] if not m.arch else 1.0)
            for p in range(5, 11)}


def b_controls(cv, runs):
    """Contrôles 2, 3, 6 et 9 de economy_curve_b_sim, mêmes seuils, sur les joueurs d'une variante."""
    c, cb = runs["central"], runs["rapide+boosts"]
    fid = []
    for m in MARKS:
        near = any(abs(m - cv.starts[p]) < 15 or abs(m - c.tier_at.get(p, -999)) < 15 for p in range(1, 11))
        if not near:
            fid.append((c.samples[m][0] / cv.r(m), m))
    cum = [(c.samples[m][1] / 100 / (cv.c(m) - cv.c(CB.CARNET_MIN)), m) for m in MARKS if m > c.tier_at[6]]

    def gap(pl):
        ts = [t for t, _, _ in pl.buys if 15 <= t <= CB.T_END]
        return max(b - a for a, b in zip(ts, ts[1:]))

    out = dict(fid_min=min(fid), fid_max=max(fid), cum_max=max(cum), gap_c=gap(c), gap_p=gap(runs["prudent"]),
               fin_c=c.finished, fin_r=runs["rapide"].finished, fin_rb=cb.finished, clip=cb.first_clip)
    out["ok"] = {
        "2. recette central / B' entre 0,85 et 1,25": 0.85 <= out["fid_min"][0] and out["fid_max"][0] <= 1.25,
        "2. cumul <= 1,15 × B' après le palier 5": out["cum_max"][0] <= 1.15,
        "3. central <= 2,5 min sans achat, prudent <= 6 min": out["gap_c"] <= 2.5 and out["gap_p"] <= 6.0,
        "3. fin du central entre 27 et 31 h, rapide >= 20 h": bool(c.finished and 27 * 60 <= c.finished <= 31 * 60
                                                                   and runs["rapide"].finished
                                                                   and runs["rapide"].finished >= 20 * 60),
        "9. rapide + boosts : contenu >= 15 h": bool(cb.finished) and cb.finished >= 15 * 60,
        "6. MA1 : jamais écrêté à MaxCents avant 35 h": cb.first_clip is None,
    }
    return out


# ---------------------------------------------------------------------------
# 3. Carte des 6 heures, courbe B allumée.
# ---------------------------------------------------------------------------
def carte(pl, prof):
    """Tranches de 15 min (15 min -> 6 h) : achats, nouveautés, couleur (règle de CARTE_6_HEURES §2)."""
    slow = prof == "prudent"
    news = sorted([t for t, fam, _k in pl.log if fam in NEWS_FAMS]
                  + [t for p, t in pl.tier_at.items() if p >= 2] + list(pl.lines_open.values())
                  + [pl.arch_at[lv] for lv in ARCH_QUARTERS if lv in pl.arch_at])
    buys = sorted(t for t, _f, _k in pl.log)
    rows = []
    for a in range(SLOT, 360, SLOT):
        b = a + SLOT
        target = 6 if b <= 60 else (8 if b <= 180 else 10)
        pts = [a] + [t for t in news if a <= t < b] + [b]
        prev = max((t for t in news if t < a), default=CB.CARNET_MIN)
        pts[0] = prev
        no_news = max(y - x for x, y in zip(pts, pts[1:]))
        bt = [max((t for t in buys if t < a), default=CB.CARNET_MIN)] + [t for t in buys if a <= t < b] + [b]
        no_buy = max(y - x for x, y in zip(bt, bt[1:]))
        n_buys = sum(1 for t in buys if a <= t < b)
        per_h = n_buys * 60 / SLOT
        c1 = 0 if no_news <= target else (1 if no_news <= 2 * target else (2 if no_news <= 3 * target else 3))
        c2 = 0
        if a >= 180:
            goal = 12 if slow else 24
            c2 = 0 if per_h >= goal else (1 if per_h >= goal / 2 else 2)
        lim_o, lim_r = (6, 10) if slow else (3, 5)
        c3 = 3 if no_buy > lim_r else (2 if no_buy > lim_o else 0)
        col = max(c1, c2, c3)
        what = [k for t, fam, k in pl.log if a <= t < b and fam in NEWS_FAMS]
        events = [f"palier {p}" for p, t in pl.tier_at.items() if a <= t < b and p >= 2]
        events += [f"quartier {lv}" for lv in ARCH_QUARTERS if a <= pl.arch_at.get(lv, -1) < b]
        events += [f"ligne {ln}" for ln, t in pl.lines_open.items() if a <= t < b]
        rows.append(dict(a=a, b=b, n=n_buys, per_h=per_h, no_news=no_news, no_buy=no_buy, col=col, c_news=c1,
                         c_buy=max(c2, c3),
                         what=what, events=events, inc=pl.samples[b if b in pl.samples else b - 5][0],
                         earned=pl.samples[b if b in pl.samples else b - 5][1],
                         tier=pl.samples[b if b in pl.samples else b - 5][2]))
    return rows


def print_carte(rows, prof):
    names = {"prudent": "Flâneur (prudent)", "central": "Moyen (central)", "rapide": "Rapide"}
    print(f"\n### {names[prof]}\n")
    print("| Tranche | Achats (par h) | Nouveautés | Recette à la fin | Gagné | Palier | Sans nouveauté / sans achat | Couleur |")
    print("|---|---|---|---|---|---|---|---|")
    for r in rows:
        new = ", ".join(r["events"] + r["what"][:4]) + (" …" if len(r["what"]) > 4 else "")
        print(f"| {fmt(r['a'])} – {fmt(r['b'])} | {r['n']} ({r['per_h']:.0f}) | {new or '—'} | "
              f"{eur_jeu(r['inc'] * 100)}/min | {eur_jeu(r['earned'])} | {r['tier']} | "
              f"{r['no_news']:.1f} / {r['no_buy']:.1f} min | {COLORS[r['col']]} |")


def main():
    results = []

    def check(name, ok, detail=""):
        results.append((bool(ok), name, detail))

    ns, rn = read_newstart(), read_renown()
    cat = CB.build_catalogue()
    model = CB.Model(cat)  # ARCHE-R = Config EconomyRenown (DEC-144)
    with redirect_stdout(io.StringIO()):
        cal = CB.calibrate_lambda(model)
    cv = cat["curve"]
    ws = [d for d in cat["base"] if d["src"] == "UP" and d["line"].startswith("WelcomeSign/")]

    print("Quartiers 6 à 10 par l'arche, courbe B allumée (DEC-143, DEC-144). Montants en euros du jeu (DEC-126).")
    print(f"Calage de la courbe B : écart log {cal[-1][0]} en {len(cal)} itérations (même calage que economy_curve_b_sim)\n")
    print("=== Pastilles de l'arche dans le calendrier de la courbe B (joueur central prévu) ===")
    for k, d in enumerate(ws, CB.ARCH_PADS_BEFORE_CARNET + 1):
        if k in ARCH_QUARTERS or VERBOSE:
            print(f"  niveau {k:2d} : {d['key']:<24} prévu à {fmt(d['t']):>8}, prix {eur_jeu(d['price']):>10}, palier {d['tier']}")

    modes = ("AVANT", "ARCHE", "ARCHE-R")
    models = {m: variant(model, m) for m in modes}
    runs = {m: {n: LogPlayer(models[m], e, c, boost_avg=b).run() for n, (e, c, b) in PROFILES.items()} for m in modes}
    ctl = {m: b_controls(cv, runs[m]) for m in modes}

    print("\n=== Heures : quartiers (niveaux de l'arche) et paliers ===")
    for m in modes:
        print(f" {m}")
        print("   sauts vus au changement de palier : "
              + ", ".join(f"p{p} ×{v:.2f}" for p, v in seen_jumps(models[m]).items()))
        for n in PROFILES:
            r, a = runs[m][n], runs["AVANT"][n]
            adv = max((a.tier_at[p] - r.tier_at[p]) / a.tier_at[p] for p in range(7, 11)) * 100
            arch = (" ".join(f"{fmt(r.arch_at[lv]):>8}" for lv in ARCH_QUARTERS) if m != "AVANT"
                    else "(quartiers aux paliers 6 à 10)")
            print(f"   {n:14} quartiers {arch} | paliers 6-10 "
                  + " ".join(f"{fmt(r.tier_at[p]):>8}" for p in range(6, 11))
                  + f" | fin {fmt(r.finished):>8} | palier 7-10 en avance de {adv:4.1f} % au plus")

    print("\n=== Recette et cumul gagné, rapport à AVANT ===")
    for m in ("ARCHE", "ARCHE-R"):
        for n in ("prudent", "central", "rapide+boosts"):
            r, a = runs[m][n], runs["AVANT"][n]
            print(f"   {m:8} {n:14} " + " | ".join(
                f"{fmt(t)} ×{r.samples[t][0] / a.samples[t][0]:.2f}/×{r.samples[t][1] / a.samples[t][1]:.2f}"
                for t in (300, 360, 420, 600, 960, 1260, 1735)))

    print("\n=== Contrôles de la courbe B rejoués (mêmes seuils que economy_curve_b_sim) ===")
    for m in modes:
        o = ctl[m]
        print(f"   {m:8} recette/B' {o['fid_min'][0]:.2f} ({fmt(o['fid_min'][1])}) à {o['fid_max'][0]:.2f} "
              f"({fmt(o['fid_max'][1])}) ; cumul/B' max {o['cum_max'][0]:.2f} ({fmt(o['cum_max'][1])}) ; sans achat "
              f"{o['gap_c']:.1f} / {o['gap_p']:.1f} min ; fins {fmt(o['fin_c'])} / {fmt(o['fin_r'])} / {fmt(o['fin_rb'])}"
              f" ; écrêtage {fmt(o['clip']) if o['clip'] else 'jamais'}")
        bad = [k for k, v in o["ok"].items() if not v]
        print(f"            {'tout passe' if not bad else 'ÉCHECS : ' + ' ; '.join(bad)}")

    # ------------------------------------------------------------------ carte des 6 heures (ARCHE-R = Config)
    print("\n=== Carte des 6 heures, courbe B allumée (ARCHE-R), de 15 min à 6 h ===")
    cartes = {n: carte(runs["ARCHE-R"][n], n) for n in ("rapide", "central", "prudent")}
    for n, rows in cartes.items():
        r = runs["ARCHE-R"][n]
        tot = [sum(SLOT for x in rows if x["col"] == i) for i in range(4)]
        late = [sum(SLOT for x in rows if x["col"] == i and x["a"] >= 180) for i in range(4)]
        s6 = r.samples[360]
        print(f"   {n:8} minutes par couleur (15 min-6 h) : " + " ; ".join(f"{COLORS[i]} {tot[i]}" for i in range(4))
              + " | 3 h-6 h : " + " ; ".join(f"{COLORS[i]} {late[i]}" for i in range(4))
              + f" | achats avant 6 h {sum(1 for t, *_ in r.log if t <= 360)} ; recette à 6 h {eur_jeu(s6[0] * 100)}/min ;"
              f" gagné {eur_jeu(s6[1])} ; palier {s6[2]}")
        bad = [f"{fmt(x['a'])} {COLORS[x['col']]}" for x in rows if x["col"] >= 2]
        print(f"            tranches orange ou rouge : {', '.join(bad) if bad else 'aucune'}")
    print("   Quartiers (heures) : courbe B éteinte (carte v2) -> allumée (ARCHE-R)")
    for n in ("rapide", "central", "prudent"):
        on = [runs["ARCHE-R"][n].arch_at[lv] for lv in ARCH_QUARTERS]
        print(f"   {n:8} " + " ".join(f"{fmt(t):>8}" for t in CARTE_B_OFF[n]) + "  ->  "
              + " ".join(f"{fmt(t):>8}" for t in on)
              + f" | dans les 6 h : {sum(1 for t in CARTE_B_OFF[n] if t <= 360)} -> {sum(1 for t in on if t <= 360)}")
    if CARTE:
        for n in ("rapide", "central", "prudent"):
            print_carte(cartes[n], n)

    # ------------------------------------------------------------------ contrôles
    cfg_q = ns["quarters"]
    renown_q = rn["quarters"]
    levels = list(ARCH_QUARTERS)
    check("N1. Config ↔ simulation : EconomyNewStart.Quarters = DEC-143 (niveaux 48/51/54/57/60, +3/+4/+5/+6/+7 %) = "
          "EconomyRenown.Quarters (mêmes niveaux, mêmes %, même ordre) ; niveaux croissants entre 11 et 60 ; arche de 60 "
          "pastilles",
          cfg_q == list(ARCH_QUARTERS.items()) and [(lv, v) for _t, lv, v in renown_q] == cfg_q
          and all(b > a for a, b in zip(levels, levels[1:])) and 11 <= levels[0] and levels[-1] <= ARCH_MAX
          and CB.ARCH_PADS_BEFORE_CARNET + len(ws) == ARCH_MAX,
          f"NewStart {cfg_q} ; Renown {[(lv, v) for _t, lv, v in renown_q]} ; arche {CB.ARCH_PADS_BEFORE_CARNET} + "
          f"{len(ws)} pastilles")
    check("N2. EconomyNewStart.Provisional = false (DEC-143)", ns["provisional"] is False, f"{ns['provisional']}")
    resplit_in_cfg = all(rn["tier_q"].get(p) == CB.RENOWN_SPLIT_PCT[p] for p in CB.RENOWN_SPLIT_PCT)
    arche_fails = [k for k, v in ctl["ARCHE"]["ok"].items() if not v]
    check("N3. garde-fou levé (DEC-144) : EconomyRenown recalée (quarterVisitorsPct = RENOWN_SPLIT_PCT) et "
          "QuartersNeedRenownResplit = false ; ARCHE avec la renommée d'avant échoue toujours (le recalage est nécessaire)",
          resplit_in_cfg and ns["guard"] is False and arche_fails,
          f"EconomyRenown Q de partage p6-p10 = {[rn['tier_q'].get(p) for p in range(6, 11)]} ; garde-fou {ns['guard']} ;"
          f" ARCHE (renommée d'avant) : {len(arche_fails)} échec(s)")
    adv = {n: max(abs(runs['ARCHE-R'][n].tier_at[p] - runs['AVANT'][n].tier_at[p]) / runs['AVANT'][n].tier_at[p]
                  for p in range(7, 11)) for n in PROFILES}
    rbad = [k for k, v in ctl["ARCHE-R"]["ok"].items() if not v]
    check(f"N4. ARCHE-R (Config) tient la courbe B : paliers 7 à 10 à ±{TIER_TOL * 100:.0f} % d'AVANT (4 joueurs) et "
          "contrôles 2, 3, 6 et 9 de economy_curve_b_sim aux mêmes seuils",
          max(adv.values()) <= TIER_TOL and not rbad,
          "écart max " + ", ".join(f"{n} {v * 100:.1f} %" for n, v in adv.items()) + (" ; " + " ; ".join(rbad) if rbad else ""))
    steps = [(n, lv, after / before - 1) for n in PROFILES for _t, lv, before, after in runs["ARCHE-R"][n].q_steps]
    check("N5. chaque quartier se voit : à son ouverture, les clients par skieur montent exactement des points annoncés "
          "(ARCHE-R, 4 joueurs, 5 quartiers)",
          len(steps) == 5 * len(PROFILES) and all(
              abs((1 + g) - (1 + sum(v for l2, v in ARCH_QUARTERS.items() if l2 <= lv) / 100)
                  / (1 + sum(v for l2, v in ARCH_QUARTERS.items() if l2 < lv) / 100)) < 1e-9 for _n, lv, g in steps),
          f"{len(steps)} ouvertures ; central : " + ", ".join(f"niv. {lv} +{g * 100:.2f} %" for n, lv, g in steps
                                                              if n == "central"))
    red = [(n, fmt(x["a"])) for n in ("rapide", "central", "prudent") for x in cartes[n] if x["c_buy"] == 3]
    hollow = {n: [fmt(x["a"]) for x in cartes[n] if x["c_news"] >= 2] for n in ("rapide", "central", "prudent")}
    print("\nInformation (N6) : tranches orange ou rouge par la seule mesure « sans vraie nouveauté » (à remplir par les "
          "chapitres, coffres et événements hors simulateur) :")
    for n, v in hollow.items():
        print(f"   {n:8} {', '.join(v) if v else 'aucune'}")
    slow_buy = [(n, fmt(x["a"]), round(x["per_h"])) for n in ("rapide", "central", "prudent") for x in cartes[n]
                if x["a"] >= 180 and x["per_h"] < (12 if n == "prudent" else 24)]
    check("N6. carte des 6 heures (courbe B allumée) : aucune tranche ROUGE par la mesure « sans aucun achat » de 15 min "
          "à 6 h (3 profils) ; au moins 24 achats par heure dans chaque tranche après 3 h (12 pour le prudent)",
          not red and not slow_buy, f"rouges {red or 'aucune'} ; tranches lentes {slow_buy or 'aucune'} ; plus longue "
          "durée sans achat " + ", ".join(f"{n} {max(x['no_buy'] for x in cartes[n]):.1f} min" for n in cartes))

    print("\nContrôles :")
    for ok, name, detail in results:
        print(f"  {'OK' if ok else 'ÉCHEC'} {name} ({detail})")
    if all(ok for ok, _, _ in results):
        print("\nTOUS LES CONTRÔLES PASSENT")
        return 0
    print("\nAU MOINS UN CONTRÔLE ÉCHOUE")
    return 1


if __name__ == "__main__":
    sys.exit(main())
