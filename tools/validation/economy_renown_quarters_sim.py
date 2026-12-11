"""Quartiers de renommée (DEC-098, précision du créateur du 2026-12-09 12:59 UTC) : variante de la courbe B.
Option A retenue par le créateur (2026-12-09 13:34 UTC) : INTEGRE. Depuis, QUARTER_PCT vit dans economy_curve_b_sim
(qui écrit la Config EconomyRenown : renommée divisée et quarterVisitorsPct) ; ce script le relit et compare AVANT
(courbe B sans quartier) à la Config.
DEC-143 puis DEC-144 (réponse A) : les quartiers sortent par les niveaux de l'arche (48 à 60) et la Config est
ARCHE-R (renommée du palier 6 divisée par 1,12, des paliers 7 à 10 par 1,25 ; quarterVisitorsPct = Q de partage).
INTEGRE (quartier au palier) reste simulé comme référence historique ; R10 et K2 contrôlent ARCHE-R.

Propriétaire : game-economy-designer. Référence : docs/design/MODELES_STATION.md §9 bis.
Usage : py -3 -I -X utf8 tools/validation/economy_renown_quarters_sim.py [-v]
Python 3 standard, déterministe. Réutilise economy_curve_b_sim (lecture seule de la Config ; n'écrit RIEN).

Demande du créateur : « Il faut juste que les maison et les cartier rapporte évidement à chaque palier plus de
visiteur ». Aux paliers 6 à 10, un quartier de 8 maisons sort de la neige ; chaque quartier amène des VISITEURS en
plus, de plus en plus à chaque palier. D11 : l'argent vient toujours des clients servis ; les quartiers agissent sur
le nombre de clients (comme les lotissements, `EconomyVillage.Lots.arrivalsPct`), jamais par un multiplicateur
d'argent.

Modèle : AVANT = courbe B sans quartier (renommée totale, aucun facteur de quartier). Les autres variantes partent
d'AVANT. Les % s'ADDITIONNENT entre quartiers (règle des lotissements), sans produit qui s'emballe.

Variantes simulées (joueurs prudent, central, rapide, et rapide + boosts de la courbe B) :
  AVANT       : courbe B sans quartier (renommée totale de B, comme la Config d'avant DEC-098).
  EN-PLUS-x   : le quartier du palier p sort de la neige à l'achat de l'ouvreur du palier p, gratuit, et ajoute
                q_p % de visiteurs EN PLUS de la courbe B (renommée, prix, niveaux sans fin de la Config actuelle).
  INTEGRE     : (RETENUE, option A) même quartier gratuit, mêmes q_p % de visiteurs, mais ces visiteurs sont PRIS dans
                le saut de renommée du palier : Tiers[p].affluence est divisée par (1 + Q_p / 100), Q_p = somme des q des
                quartiers ouverts. Le joueur voit le quartier et ses visiteurs ; la recette totale reste celle de B.
                C'est le modèle de economy_curve_b_sim, donc la Config EconomyRenown (contrôle K2).
  MAISONS     : (information) au palier p, le quartier sort de la neige ; la 1re maison est offerte, les 7 autres
                s'ouvrent par un achat chacune (q_p / 8 % par maison ; prix = rentabilité d'un niveau sans fin du
                palier) ; points des niveaux sans fin RECALÉS (comme economy_curve_b_sim) pour garder les paliers.

Contrôles (sur la variante recommandée, RECOMMANDEE ci-dessous ; les autres sont mesurées et affichées) :
 R1. Forme : q_p strictement croissant du palier 6 au 10, chaque quartier entre +2 et +10 %, total <= +30 %.
 R2. Garde-fou du Studio Director : paliers 7 à 10 au plus 10 % plus tôt qu'avant (heure de jeu), pour les 3 profils.
 R3. Le contenu porte encore B' : recette du central <= 1,25 × B' hors ±15 min d'un changement de palier (contrôle 2 de
     economy_curve_b_sim) ; cumul gagné <= 1,15 × B' après le palier 5.
 R4. Fin du contenu : central entre 27 et 31 h ; rapide pas avant 20 h ; rapide + boosts pas avant 15 h (contrôles 3
     et 9 de economy_curve_b_sim).
 R5. 2^53 (MA1) : rapide + boosts, 6 h après la fin de son contenu, solde <= 50 % de MaxCents et cumul (centimes)
     <= 50 % de 2^53 ; jamais écrêté à MaxCents avant 35 h ; au moins 12 h de jeu après la fin pour le remplir.
 R6. Rythme : central au plus 2,5 min sans achat ; prudent au plus 6 min (15 min à 29 h).
 R7. Aucun achat ajouté, aucun champ de sauvegarde (le quartier se déduit du palier, recalculé au chargement).
 R8. Sauts de palier 6 à 10 : renommée × quartier entre ×1,4 et ×2 (contrôle 7 de economy_curve_b_sim) ; la renommée
     seule reste >= ×1,4 (le quartier n'est jamais l'essentiel du saut).
 R9. INTEGRE = AVANT en argent : recette identique à chaque échantillon (écart relatif < 1e-9) pour les 4 profils.
 K2. INTEGRE = Config : Tiers[p].affluence et quarterVisitorsPct de Config/EconomyRenown.luau (lecture seule) égaux à
     la renommée divisée et au cumul des quartiers de ce script (6 décimales).
"""
from __future__ import annotations

import copy
import io
import math
import os
import re
import sys
from contextlib import redirect_stdout

VERBOSE = "-v" in sys.argv
HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
_saved_argv = sys.argv
sys.argv = [sys.argv[0]]
with redirect_stdout(io.StringIO()):
    import economy_curve_b_sim as CB  # noqa: E402
sys.argv = _saved_argv

fmt_t, eur = CB.fmt_t, CB.eur
BASE_QUEUES = list(CB.Player.QUEUES)  # gardé avant le remplacement temporaire de CB.Player (recalage MAISONS)
DT_S, T_END, T_HORIZON = CB.DT_S, CB.T_END, CB.T_HORIZON
INT_EXACT, MAX_CENTS = CB.INT_EXACT, CB.MAX_CENTS_NEW

# ---------------------------------------------------------------------------
# 0. Valeurs proposées.
# ---------------------------------------------------------------------------
QUARTER_TIERS = (6, 7, 8, 9, 10)
HOUSES_PER_QUARTER = 8
# Formes essayées (% de visiteurs en plus par quartier, paliers 6 à 10).
QUARTER_PCT = dict(CB.QUARTER_PCT)  # RETENU (option A) : +3/+4/+5/+6/+7 %, +25 % en tout ; source : economy_curve_b_sim
SHAPES = {
    "EN-PLUS-A": {6: 4, 7: 5, 8: 6, 9: 7, 10: 8},   # +30 % en tout
    "EN-PLUS-B": dict(QUARTER_PCT),                 # +25 %
    "EN-PLUS-C": {6: 2, 7: 3, 8: 4, 9: 5, 10: 6},   # +20 %
}
RECOMMANDEE = "ARCHE-R"  # DEC-144 (2026-12-11) : quartiers par l'arche, renommée recalée (avant : INTEGRE)
EARLY_MAX = 0.10            # R2 : au plus 10 % plus tôt (borne basse du garde-fou 10 à 15 %)
FID_HIGH, CUM_HIGH = CB.FID_TOL_TIER3, 1.15
HOUSE_PAYBACK_FACTOR = 1.0  # MAISONS : prix d'une maison = ce facteur × rentabilité d'un niveau sans fin du palier
NAMES = {6: "Les Sorbiers", 7: "Les Balcons", 8: "Les Myrtilles",
         9: "Le Quartier du train", 10: "Le Pré d'Émile"}  # noms de la narration (CARNET_PLANS_EMILE §3.2, acceptés)
CONFIG = os.path.join(CB.ROOT, "src", "shared", "Config", "EconomyRenown.luau")


# ---------------------------------------------------------------------------
# 1. Joueur avec quartiers.
# ---------------------------------------------------------------------------
class QPlayer(CB.Player):
    """Joueur de la courbe B + quartiers. mode : "none" | "free" | "houses"."""

    def __init__(self, model, eff, check_s, strategy="glouton", boost_avg=1.0, mode="none", shape=None,
                 houses=None):
        super().__init__(model, eff, check_s, strategy, boost_avg)
        self.mode = mode
        self.shape = shape or {}
        self.qsum = 0.0
        self.house_buys = []
        if mode == "houses":
            self.QUEUES = BASE_QUEUES + ["QR"]
            self.q["QR"] = list(houses)
            self.i["QR"] = 0

    def quarter_pct(self):
        if self.mode == "free":
            return sum(v for p, v in self.shape.items() if self.tier >= p)
        if self.mode == "houses":
            return self.qsum
        return 0.0

    def income(self):
        return super().income() * (1 + self.quarter_pct() / 100.0)

    def offers(self):
        out = super().offers()
        if self.strategy == "sans_quartiers":
            out = [o for o in out if o[0] != "QR"]
        return out

    def buy(self, o, t):
        fam, price, d = o
        if fam != "QR":
            return super().buy(o, t)
        self.wallet -= price
        self.max_price = max(self.max_price, price)
        self.i["QR"] += 1
        self.n_unique += 1
        self.qsum += d["pct"]
        self.house_buys.append((t, d, price, super().income()))
        self.buys.append((t, fam, price))
        self._inc_cache = None
        return None

    def done(self):
        if self.strategy == "sans_quartiers":
            saved = self.QUEUES
            self.QUEUES = [k for k in saved if k != "QR"]
            r = super().done()
            self.QUEUES = saved
            return r
        return super().done()


def make_player(model, eff, check_s, mode, shape, houses, strategy="glouton", boost_avg=1.0):
    return QPlayer(model, eff, check_s, strategy=strategy, boost_avg=boost_avg, mode=mode, shape=shape, houses=houses)


# ---------------------------------------------------------------------------
# 2. Mesures d'une variante.
# ---------------------------------------------------------------------------
BOOST_AVG = (180 + 30 * 2 + 30 * 5) / 240  # comme economy_curve_b_sim (4 h par jour : Fête ×2 et ×5, 30 min chacun)


def run_variant(model, mode="none", shape=None, houses=None):
    runs = {}
    for name, (eff, chk) in CB.PROFILES.items():
        runs[name] = make_player(model, eff, chk, mode, shape, houses).run()
    runs["boosts"] = make_player(model, 1.15, DT_S, mode, shape, houses, boost_avg=BOOST_AVG).run()
    return runs


def ma1(boosted):
    b_end = boosted.finished or T_HORIZON
    b_mark = min((m for m in boosted.samples if m >= b_end + CB.POST_CONTENT_MIN), default=max(boosted.samples))
    return b_end, b_mark, boosted.samples[b_mark][3], boosted.samples[b_mark][1]


def fidelity(central, cv):
    fid, cum = [], []
    for m in sorted(central.samples):
        if m < 300:
            continue
        inc, earned, tier, _w = central.samples[m]
        near = any(abs(m - cv.starts[p]) < 15 or abs(m - central.tier_at.get(p, -999)) < 15 for p in range(1, 11))
        if not near:
            fid.append((m, inc / cv.r(m), tier))
        cum.append((m, earned / 100 / (cv.c(m) - cv.c(CB.CARNET_MIN)), tier))
    return fid, cum


def earned_between(pl, a, b):
    """Recette (€) gagnée entre a et b (minutes), sans boost (efficacité du profil comprise)."""
    return (pl.samples[b][1] - pl.samples[a][1]) / 100


def summary(label, runs, base_runs, cv):
    c = runs["central"]
    rows = []
    for p in QUARTER_TIERS:
        cells = []
        for prof in ("prudent", "central", "rapide"):
            t1 = runs[prof].tier_at.get(p)
            t0 = base_runs[prof].tier_at.get(p) if base_runs else t1
            early = (t0 - t1) / t0 if (t0 and t1) else 0.0
            cells.append((t1, early))
        rows.append((p, cells))
    return dict(label=label, rows=rows, finished={k: runs[k].finished for k in runs}, ma1=ma1(runs["boosts"]),
                fid=fidelity(c, cv), gap_c=CB.max_gap(c.buys, 15, min(T_END, c.finished or T_END)),
                gap_p=CB.max_gap(runs["prudent"].buys, 15, T_END), boosts_max_wallet=runs["boosts"].max_wallet,
                first_clip=runs["boosts"].first_clip,
                hours_to_cap=(MAX_CENTS / 100) / (runs["boosts"].samples[max(runs["boosts"].samples)][0]
                                                  * runs["boosts"].eff) / 60)


def print_variant(s, shape=None):
    print(f"--- {s['label']}" + (f" : +{' / +'.join(str(shape[p]) for p in QUARTER_TIERS)} % (total +{sum(shape.values())} %)"
                                if shape else ""))
    print("  palier   prudent (plus tôt)     central (plus tôt)      rapide (plus tôt)")
    for p, cells in s["rows"]:
        print(f"  {p:>4}  " + "".join(f"  {fmt_t(t) if t else 'jamais':>9} ({e * 100:5.1f} %)  " for t, e in cells))
    f = s["finished"]
    b_end, b_mark, w6, e6 = s["ma1"]
    print(f"  fin du contenu : prudent {fmt_t(f['prudent']) if f['prudent'] else 'non'} ; central "
          f"{fmt_t(f['central']) if f['central'] else 'non'} ; rapide {fmt_t(f['rapide']) if f['rapide'] else 'non'} ; "
          f"rapide + boosts {fmt_t(f['boosts']) if f['boosts'] else 'non'}")
    print(f"  2^53 (MA1) : rapide + boosts à {fmt_t(b_mark)} : solde {eur(w6)} ({w6 / MAX_CENTS * 100:.0f} % de MaxCents), "
          f"gagné {eur(e6)} ({e6 / INT_EXACT * 100:.0f} % de 2^53) ; solde max {eur(s['boosts_max_wallet'])}"
          f"{' (écrêté dès ' + fmt_t(s['first_clip']) + ')' if s['first_clip'] else ''} ; "
          f"{s['hours_to_cap']:.1f} h après la fin pour remplir MaxCents")
    fid, cum = s["fid"]
    hi = max(fid, key=lambda x: x[1])
    chi = max((x for x in cum if x[2] > 5), key=lambda x: x[1])
    print(f"  recette / B' (central, 5 h-29 h, hors ±15 min d'un palier) : max {hi[1]:.2f} à {fmt_t(hi[0])} ; "
          f"cumul / B' après le palier 5 : max {chi[1]:.2f} à {fmt_t(chi[0])}")
    print(f"  rythme : central {s['gap_c']:.1f} min sans achat au plus ; prudent {s['gap_p']:.1f} min\n")


def revenue_table(variants, base_key="AVANT"):
    """Recette par heure du joueur central (sans boost), moyenne de chaque tranche, et écart à AVANT."""
    windows = [(300, 420), (420, 600), (600, 960), (960, 1260), (1260, 1735)]
    print("=== Recette par heure du joueur central (moyenne de la tranche, sans boost ni prime) ===")
    print("  tranche          " + "".join(f"{k:>24}" for k in variants))
    base = variants[base_key]["central"]
    for a, b in windows:
        cells = []
        for k, runs in variants.items():
            v = earned_between(runs["central"], a, b) / ((b - a) / 60)
            ref = earned_between(base, a, b) / ((b - a) / 60)
            cells.append(f"{eur(v * 100):>13}/h ({(v / ref - 1) * 100:+4.0f} %)")
        print(f"  {fmt_t(a):>6}-{fmt_t(b):<8}" + "".join(f"{c:>24}" for c in cells))
    print()


# ---------------------------------------------------------------------------
# 3. Variante INTEGRE : la renommée des paliers 6 à 10 cède la place aux visiteurs des quartiers.
# ---------------------------------------------------------------------------
def cum_pct(shape, p):
    return CB.quarter_cum(shape, p)


def with_quarters(model, shape):
    """Copie du modèle calé avec d'autres quartiers : même renommée totale (mult), renommée seule et facteur des
    quartiers recalculés (Model.split_quarters). shape = {} : courbe B sans quartier (AVANT)."""
    m2 = copy.copy(model)
    m2.arch = False  # quartier p sorti au palier p (modèle d'avant DEC-144)
    m2.quarter_pct = dict(shape)
    m2.split_quarters()
    return m2


# ---------------------------------------------------------------------------
# 3 bis. Variante MAISONS : 8 maisons par quartier, la 1re offerte, recalage des niveaux sans fin.
# ---------------------------------------------------------------------------
def build_houses(cat, model_ref, shape):
    cv = cat["curve"]
    houses = []
    for p in QUARTER_TIERS:
        t0 = cv.starts[p]
        t1 = cv.starts[p + 1] if p < 10 else T_END
        pct = shape[p] / HOUSES_PER_QUARTER
        payback = 1.0 / model_ref.y[p]
        for h in range(HOUSES_PER_QUARTER):
            th = t0 + (h + 0.5) * (t1 - t0) / HOUSES_PER_QUARTER
            minutes = 0.0 if h == 0 else HOUSE_PAYBACK_FACTOR * payback * pct / 100.0
            price = 0 if h == 0 else CB.nice(minutes * cv.r(th) * 100)
            houses.append(dict(src="QR", key=f"Q{p}H{h + 1}", tier=p, t=th, price=price, pct=pct, minutes=minutes))
    return houses


def reprice_endless(cat, houses):
    """Les maisons prennent une part des recettes du palier : la tranche sans fin du palier rétrécit d'autant."""
    cv, en = cat["curve"], cat["endless"]
    for p in QUARTER_TIERS:
        e = en[p]
        earned = (cv.c(e["t1"]) - cv.c(e["t0"])) * 100
        hs = sum(d["price"] for d in houses if d["tier"] == p) / earned
        e["first"] *= (e["share"] - hs) / e["share"]
        e["share"] -= hs
        e["house_share"] = hs


def calibrate_with_houses(model, houses):
    original = CB.Player
    CB.Player = lambda m, eff, chk, **kw: QPlayer(m, eff, chk, mode="houses", houses=houses, **kw)
    try:
        return CB.calibrate_lambda(model)
    finally:
        CB.Player = original


# ---------------------------------------------------------------------------
# 4. Programme principal.
# ---------------------------------------------------------------------------
def main():
    results = []

    def check(name, ok, detail=""):
        results.append((bool(ok), name, detail))

    print("Quartiers de renommée (paliers 6 à 10) : option A (DEC-098), comparée à la courbe B sans quartier\n")
    cat = CB.build_catalogue()
    model_r = CB.Model(cat)  # = economy_curve_b_sim = Config EconomyRenown (DEC-144 : ARCHE-R)
    cal = CB.calibrate_lambda(model_r)
    model = with_quarters(model_r, {})  # AVANT : même calage, sans quartier
    model_i = with_quarters(model_r, QUARTER_PCT)  # INTEGRE (DEC-098, avant DEC-144) : quartier p au palier p
    cv = cat["curve"]
    print(f"Courbe B recalée comme la Config : écart log {cal[-1][0]} en {len(cal)} itérations\n")

    variants = {"AVANT": run_variant(model)}
    sums = {"AVANT": summary("AVANT (courbe B actuelle, sans quartier)", variants["AVANT"], None, cv)}
    print("=== Heures des paliers 6 à 10 et garde-fous ===")
    print_variant(sums["AVANT"])
    for key, shape in SHAPES.items():
        variants[key] = run_variant(model, mode="free", shape=shape)
        sums[key] = summary(f"{key} (gratuit, au palier, en plus de la courbe B)", variants[key], variants["AVANT"], cv)
        print_variant(sums[key], shape)

    variants["INTEGRE"] = run_variant(model_i)  # le facteur des quartiers est dans le modèle (Player.income de B)
    sums["INTEGRE"] = summary("INTEGRE (gratuit, visiteurs pris dans le saut de renommée) — RETENUE (option A)",
                              variants["INTEGRE"], variants["AVANT"], cv)
    print_variant(sums["INTEGRE"], QUARTER_PCT)
    variants["ARCHE-R"] = run_variant(model_r)  # quartiers par l'arche (Player de B), renommée recalée
    sums["ARCHE-R"] = summary("ARCHE-R (quartiers par l'arche, niveaux 48 à 60 ; renommée recalée) — RETENUE (DEC-144)",
                              variants["ARCHE-R"], variants["AVANT"], cv)
    print_variant(sums["ARCHE-R"], QUARTER_PCT)
    print("  INTEGRE (avant DEC-144) : quartiers au palier, renommée divisée par leur cumul")
    print("    palier  quartier                       visiteurs  cumul   renommée sans quartier -> Config   saut renommée"
          " · saut total   part du quartier dans la recette au début du palier")
    for p in QUARTER_TIERS:
        jr = model_i.renown[p] / model_i.renown[p - 1]
        jt = model.mult[p] / model.mult[p - 1]
        r0 = CB.TIER_DEFS[p][2]
        share = QUARTER_PCT[p] / (100 + cum_pct(QUARTER_PCT, p))
        print(f"    {p:>5}   {NAMES[p]:<28} {QUARTER_PCT[p]:>+6} %  {cum_pct(QUARTER_PCT, p):>+4} %   "
              f"×{model.renown[p]:9.6f} -> ×{model_i.renown[p]:9.6f}     ×{jr:.3f} · ×{jt:.3f}     "
              f"{share * 100:.1f} % ≈ {eur(share * r0 * 100)}/min sur {eur(r0 * 100)}/min")
    print()

    # Variante MAISONS (information ; même forme, la 1re maison offerte, les 7 autres achetées ; recalage).
    shape_h = QUARTER_PCT
    cat_h = CB.build_catalogue()
    model_h = CB.Model(cat_h, quarter_pct={})  # information : maisons EN PLUS de la courbe B sans quartier
    houses = build_houses(cat_h, model, shape_h)
    reprice_endless(cat_h, houses)
    cal_h = calibrate_with_houses(model_h, houses)
    variants["MAISONS"] = run_variant(model_h, mode="houses", houses=houses)
    sums["MAISONS"] = summary("MAISONS (1re offerte, 7 achetées, niveaux sans fin recalés)", variants["MAISONS"],
                              variants["AVANT"], cv)
    print(f"(MAISONS : recalage des points d'affluence, écart log {cal_h[-1][0]} en {len(cal_h)} itérations)")
    print_variant(sums["MAISONS"], shape_h)
    hc = variants["MAISONS"]["central"]
    print("  MAISONS, joueur central : prix d'une maison (min de recette prévue) et rentabilité réelle à l'achat")
    pbs = []
    for t, d, price, inc in hc.house_buys:
        gain = inc / 100 * 100 * d["pct"] / 100.0  # €/min en plus (inc est en €/min × efficacité 1)
        pb = (price / 100) / gain if price else 0.0
        epb = 1.0 / model_h.y[d["tier"]]
        pbs.append((d, pb, epb))
        if VERBOSE or d["key"].endswith(("H1", "H2", "H8")):
            print(f"    {d['key']:<6} p{d['tier']} {fmt_t(t):>8} : {eur(price):>10} ({d['minutes']:.2f} min prévues) ; "
                  f"+{d['pct']:.3f} % ; rentable en {pb:5.0f} min (sans-fin du palier : {epb:.0f} min)")
    sq = make_player(model_h, 1.0, DT_S, "houses", None, houses, strategy="sans_quartiers").run(horizon=T_END)
    marks = [360, 720, 1200, 1735]
    print("  MAISONS, stratégie « sans quartiers » (recette en % du central) : "
          + ", ".join(f"{fmt_t(m)} {sq.samples[m][0] / hc.samples[m][0] * 100:.0f} %" for m in marks))
    print("  MAISONS, part des recettes des maisons / niveaux sans fin par palier : "
          + ", ".join(f"p{p} {cat_h['endless'][p]['house_share'] * 100:.1f} % / {cat_h['endless'][p]['share'] * 100:.0f} %"
                      for p in QUARTER_TIERS) + "\n")

    revenue_table(variants)

    # ------------------------------- contrôles (variante recommandée) -------------------------------
    shape = QUARTER_PCT
    s = sums[RECOMMANDEE]
    vals = [shape[p] for p in QUARTER_TIERS]
    check(f"R1. forme ({RECOMMANDEE}) : % de visiteurs strictement croissant du palier 6 au 10, chacun entre +2 et +10 %, "
          "total <= +30 %",
          all(b > a for a, b in zip(vals, vals[1:])) and all(2 <= v <= 10 for v in vals) and sum(vals) <= 30,
          " / ".join(f"+{v} %" for v in vals) + f" ; total +{sum(vals)} %")
    worst = max((e, p, prof) for p, cells in s["rows"] if p >= 7
                for (t, e), prof in zip(cells, ("prudent", "central", "rapide")))
    check(f"R2. garde-fou : paliers 7 à 10 au plus {EARLY_MAX * 100:.0f} % plus tôt qu'avant (3 profils)",
          worst[0] <= EARLY_MAX, f"pire : palier {worst[1]}, {worst[2]}, {worst[0] * 100:.1f} % plus tôt")
    fid, cum = s["fid"]
    hi = max(r for _, r, _t in fid)
    chi = max(r for _, r, tr in cum if tr > 5)
    check("R3. le contenu porte encore B' : recette du central <= 1,25 × B' et cumul <= 1,15 × B' après le palier 5",
          hi <= FID_HIGH and chi <= CUM_HIGH, f"recette max {hi:.2f} ; cumul max {chi:.2f}")
    f = s["finished"]
    check("R4. fin du contenu : central entre 27 et 31 h, rapide pas avant 20 h, rapide + boosts pas avant 15 h",
          f["central"] and 27 * 60 <= f["central"] <= 31 * 60 and f["rapide"] and f["rapide"] >= 20 * 60
          and (f["boosts"] is None or f["boosts"] >= 15 * 60),
          f"central {fmt_t(f['central'])} ; rapide {fmt_t(f['rapide'])} ; rapide + boosts "
          f"{fmt_t(f['boosts']) if f['boosts'] else 'non fini'}")
    b_end, b_mark, w6, e6 = s["ma1"]
    check("R5. 2^53 (MA1) : rapide + boosts 6 h après la fin du contenu, solde <= 50 % de MaxCents et cumul <= 50 % de "
          "2^53 ; solde jamais au-dessus de MaxCents",
          w6 <= 0.5 * MAX_CENTS and e6 <= 0.5 * INT_EXACT and s["boosts_max_wallet"] <= MAX_CENTS,
          f"solde {w6 / MAX_CENTS * 100:.0f} %, cumul {e6 / INT_EXACT * 100:.0f} % de 2^53, solde max "
          f"{eur(s['boosts_max_wallet'])}")
    check("R6. rythme : central au plus 2,5 min sans achat, prudent au plus 6 min",
          s["gap_c"] <= 2.5 and s["gap_p"] <= 6.0, f"central {s['gap_c']:.1f} min ; prudent {s['gap_p']:.1f} min")
    check("R5b. MaxCents : jamais écrêté avant 35 h ; au moins 12 h de jeu après la fin du contenu pour le remplir",
          s["first_clip"] is None and s["hours_to_cap"] >= 12,
          f"écrêtage {fmt_t(s['first_clip']) if s['first_clip'] else 'jamais'} ; {s['hours_to_cap']:.1f} h")
    check("R7. aucun achat ajouté, aucun champ de sauvegarde (le quartier se déduit du palier)",
          RECOMMANDEE in ("INTEGRE", "ARCHE-R") or RECOMMANDEE.startswith("EN-PLUS"),
          "le palier est recalculé au chargement (EconomyRenown.Tiers, relecture QA m4)")
    # R8 sur la Config (ARCHE-R) : renommée × partage = renommée totale de B (sauts ×1,4 à ×2) ; renommée seule
    # >= ×1,4, sauf au palier 7 où DEC-144 accepte ×1,34 (CB.SPLIT_JUMP_MIN, >= ×1,3).
    jr = [model_r.renown[p] / model_r.renown[p - 1] for p in QUARTER_TIERS]
    jt = [model_r.renown[p] * model_r.quarter[p] / (model_r.renown[p - 1] * model_r.quarter[p - 1])
          for p in QUARTER_TIERS]
    check("R8. sauts des paliers 6 à 10 : renommée × partage entre ×1,4 et ×2 ; renommée seule >= ×1,4 (>= ×1,3 au "
          "palier 7, DEC-144)",
          all(1.4 <= j <= 2.0 for j in jt) and all(j >= CB.SPLIT_JUMP_MIN.get(p, 1.4) for p, j in zip(QUARTER_TIERS, jr)),
          "renommée seule " + ", ".join(f"p{p} ×{j:.3f}" for p, j in zip(QUARTER_TIERS, jr)))
    adv = max(abs(variants["ARCHE-R"][prof].tier_at[p] - variants["AVANT"][prof].tier_at[p])
              / variants["AVANT"][prof].tier_at[p] for prof in ("prudent", "central", "rapide", "boosts")
              for p in range(7, 11))
    check("R10. ARCHE-R (DEC-144) : paliers 7 à 10 à ±3 % d'AVANT (4 profils) : les visiteurs des quartiers restent "
          "dans les sauts de renommée", adv <= 0.03, f"écart max {adv * 100:.1f} %")
    worst_dev = 0.0
    for prof in ("prudent", "central", "rapide", "boosts"):
        a, b = variants["AVANT"][prof].samples, variants["INTEGRE"][prof].samples
        for m in a:
            worst_dev = max(worst_dev, abs(b[m][0] / a[m][0] - 1), abs(b[m][1] / max(1.0, a[m][1]) - 1) if a[m][1] else 0)
    check("R9. INTEGRE = AVANT en argent : recette et cumul identiques à chaque échantillon (4 profils)",
          worst_dev < 1e-9, f"écart relatif max {worst_dev:.1e}")
    src = open(CONFIG, encoding="utf-8").read()
    tiers = {int(a): (float(b), int(c)) for a, b, c in re.findall(
        r"id = (\d+),\s*name = \"[^\"]*\",\s*opener = [^,]+,\s*affluence = ([\d.]+),\s*quarterVisitorsPct = (\d+),", src)}
    k2 = len(tiers) == 11 and all(abs(tiers[p][0] - round(model_r.renown[p], 6)) < 5e-7
                                  and tiers[p][1] == model_r.split_pct(p) for p in range(11))
    check("K2. ARCHE-R = Config EconomyRenown (affluence = renommée divisée, quarterVisitorsPct = Q de partage "
          "RENOWN_SPLIT_PCT, DEC-144)",
          k2, ", ".join(f"p{p} ×{tiers[p][0]:.2f} +{tiers[p][1]} %" for p in QUARTER_TIERS if p in tiers)
          if tiers else "champs absents de la Config : lancer economy_curve_b_sim.py --write")
    base_c = variants["AVANT"]["central"].tier_at
    check("K. AVANT = courbe B de economy_curve_b_sim (mêmes heures de palier que le §18 d'ARGENT, ±5 min)",
          all(abs(base_c[p] - ref) <= 5 for p, ref in ((6, 299), (7, 418), (8, 597), (9, 957), (10, 1255))),
          ", ".join(f"p{p} {fmt_t(base_c[p])}" for p in QUARTER_TIERS))

    print("Contrôles (variante retenue, option A : " + RECOMMANDEE + ") :")
    for ok, name, detail in results:
        print(f"  {'OK' if ok else 'ÉCHEC'} {name}" + (f" ({detail})" if detail else ""))
    if all(ok for ok, *_ in results):
        print("\nTOUS LES CONTRÔLES PASSENT")
        return 0
    print("\nAU MOINS UN CONTRÔLE ÉCHOUE")
    return 1


if __name__ == "__main__":
    sys.exit(main())
