"""Jalons « x2 tous les 10 niveaux » des lignes sans fin, sur la courbe A' (demande du créateur, 2026-12-12 : « nettement
baisser le temps de remboursement des achats », cible ~2 min). SIMULATION SEULE : ni la Config ni le code ne changent.

Propriétaire : game-economy-designer. Référence : docs/design/COURBE_EUROS_PAR_SECONDE.md §6 (piste 1) et §7.
Usage (depuis la racine du dépôt) : py -3 -I -X utf8 tools/validation/economy_curve_milestones_sim.py [-v]
Python 3 standard, déterministe, environ 75 s (la référence A prend 50 s ; 6 variantes de 35 h + calage des paliers).

Règle simulée (CB = economy_curve_b_sim, central glouton, même modèle que A et A') :
- une ligne sans fin (6 lignes : arche, téléski, télésiège, guichet, location, café) a une contribution à l'affluence
  C_i = f_i x somme des points de ses niveaux ; tous les JALON_EVERY niveaux de cette ligne (niveau 10, 20, 30...),
  f_i est multiplié par JALON_FACTOR : « la recette de cette ligne double » (les niveaux déjà achetés et les suivants) ;
- NEUTRALITÉ : pour garder les repères de la courbe B (heures des paliers, 27 h, 2^53), les points d'un niveau
  ordinaire sont multipliés par un facteur s_p calé, palier par palier, pour que le palier p+1 s'ouvre à la même heure que
  dans A (bissection). Sans ce calage, les jalons avancent tout (variante « brute ») ;
- A' est reconstruit à partir de cette courbe A modifiée, exactement comme economy_curve_eps_sim (déformation du temps du
  palier 2 au palier 4 et renommée x J au palier 3).

Variantes (voir la sortie) :
  A'            : référence (sans jalons) ;
  x2/10 brut    : règle littérale (la contribution de la ligne double tous les 10 niveaux), non recalée ;
  x2/10 recalé  : règle littérale, points ordinaires recalés (impossible : voir le contrôle) ;
  bloc x2/n     : jalon « par bloc » : tous les n niveaux d'une ligne, les n derniers niveaux de la ligne valent x2 (gain
                  linéaire, pas d'exponentielle) ; points ordinaires recalés par palier jusqu'au palier 5 ; n = 10, 5, 3, 2.

BORNE (ordre de grandeur, pas un contrôle) : si une part q de la recette (~45 %) est dépensée chaque minute en achats qui
augmentent la recette, le remboursement typique est P ~ 60 q / ln(G), G = croissance de la recette par heure. P = 2 min
demande G ~ x700 000 par heure ; A' fait x400 par heure de 15 à 60 min. Aucun partage des gains entre les achats (jalons)
ne change P en moyenne : il déplace seulement qui se rembourse vite.

Mesures (A', joueur moyen) : remboursement = prix / recette ajoutée par l'achat (jalon compris), médian et pire, de 0 à 15
puis de 15 à 60 min ; part des achats remboursés en 2,5 min au plus ; jalons seuls ; garde-fous : contenu du lancement
fini en 27 h au moins, seuil 2^53 au-dessus de 58 h, au plus 70 s sans achat de 15 à 60 min.
Exception du créateur : les gros achats de fin de partie (grand chalet, chalets et hôtels 2 et 3) restent hors cible (ils
tombent tous après 60 min : aucun effet sur ces mesures).
"""
from __future__ import annotations

import io
import math
import os
import sys
import time
from contextlib import redirect_stdout

VERBOSE = "-v" in sys.argv
HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
_saved_argv = sys.argv
sys.argv = [sys.argv[0]]
with redirect_stdout(io.StringIO()):
    import economy_curve_eps_sim as CE  # noqa: E402
    import economy_curve_b_sim as CB  # noqa: E402
    import economy_onboarding_sim as OB  # noqa: E402
sys.argv = _saved_argv

JALON_EVERY, JALON_FACTOR = 10, 2.0
JALON_UNTIL_TIER = 5          # jalons tant que le niveau est dans la tranche d'un palier <= 5 (~3,5 h de jeu)
TARGET_S = 120                # cible du créateur : ~2 min
SHARE_S = 150                 # « remboursé en 2,5 min au plus »
MIN_CONTENT_H, MIN_OVERFLOW_H, MAX_GAP_S = 27.0, 58.0, 70.0
CALIB_ITERS, CALIB_TOL = 10, 0.006


class MilestonePlayer(CE.MinutePlayer):
    """CE.MinutePlayer avec des jalons sur les lignes sans fin. scales[b] = facteur sur les points d'un niveau ordinaire de
    la tranche b ; every : jalon tous les `every` niveaux d'une ligne (0 = aucun) ; until : dernière tranche qui a des
    jalons (les niveaux au-delà n'en ont plus : f_i ne bouge plus, scale 1)."""

    def __init__(self, model, eff, check_s, every=JALON_EVERY, factor=JALON_FACTOR, scales=None, until=JALON_UNTIL_TIER,
                 mode="bloc"):
        super().__init__(model, eff, check_s)
        self.every, self.factor, self.scales, self.until, self.mode = every, factor, dict(scales or {}), until, mode
        self.line_pts = [0.0] * CB.L
        self.line_f = [1.0] * CB.L
        self.line_bonus = [0.0] * CB.L
        self.recent = [[] for _ in range(CB.L)]
        self.line_contrib = 0.0
        self.jalon_flags = []

    def buy(self, o, t):
        before = self.income()
        jalon = False
        if o[0] == "sansfin":
            jalon = self._buy_endless(o, t)
        else:
            super(CE.MinutePlayer, self).buy(o, t)      # CB.Player.buy
        self.gains.append((t, o[1], self.income() - before, o[0]))
        self.jalon_flags.append(jalon)

    def _buy_endless(self, o, t):
        _fam, price, i = o
        en = self.m.cat["endless"]
        self.wallet -= price
        self.max_price = max(self.max_price, price)
        j = self.levels[i]
        b = CB.band_of(self.starts, j)
        pts = CB.endless_points(en, b, i, j - self.starts[b]) * self.scales.get(b, 1.0)
        others = self.aff - self.line_contrib
        self.line_pts[i] += pts
        self.recent[i].append(pts)
        self.levels[i] += 1
        jalon = False
        if self.every and b <= self.until and self.levels[i] % self.every == 0:
            jalon = True
            if self.mode == "compose":     # toute la contribution de la ligne (déjà achetée et à venir) double
                self.line_f[i] *= self.factor
            else:                          # « bloc » : les `every` derniers niveaux de la ligne valent `factor` fois plus
                self.line_bonus[i] += (self.factor - 1.0) * sum(self.recent[i][-self.every:])
        if self.mode == "compose":
            self.line_contrib = sum(f * p for f, p in zip(self.line_f, self.line_pts))
        else:
            self.line_contrib = sum(self.line_pts) + sum(self.line_bonus)
        self.aff = others + self.line_contrib
        self.buys.append((t, "sansfin", price))
        self._inc_cache = None
        return jalon


def finish(pl):
    pl.keys = sorted(pl.per_min)
    return pl


def calibrate(model, ref, bands, **kw):
    """Calage des scales[b] (b = 1..bands) : le palier b+1 s'ouvre à l'heure de A (ref.tier_at[b+1]) ; bissection."""
    scales = {}
    for b in range(1, bands + 1):
        target = ref.tier_at[b + 1]
        lo, hi = 0.01, 3.0
        for _ in range(CALIB_ITERS):
            mid = math.sqrt(lo * hi)
            pl = MilestonePlayer(model, 1.0, CB.DT_S, scales={**scales, b: mid}, **kw).run(horizon=target * 1.35)
            t = pl.tier_at.get(b + 1)
            if t is None or t > target:
                lo = mid        # trop lent : plus de points
            else:
                hi = mid
            if t is not None and abs(t / target - 1) < CALIB_TOL:
                break
        scales[b] = mid
    return scales


def speed_fn(w2):
    def speed(tau):
        for a, b, sp in w2.segs:
            if a <= tau < b:
                return sp
        return 1.0
    return speed


def paybacks_aprime(pl, w2, shift, ns_rows):
    """Remboursements de A' (s) : (heure réelle min, prix, secondes, jalon ?) de 0 à 60 min. Avant le carnet : le nouveau
    début (plaques, €/s affichés, coup de pouce compris) ; après : prix / recette ajoutée / vitesse du tronçon."""
    sp = speed_fn(w2)
    rows = [(t, price, price / g, False) for t, _pid, price, g in ns_rows if g > 0]
    flags = getattr(pl, "jalon_flags", [False] * len(pl.gains))
    for (t, price, gain, _fam), jal in zip(pl.gains, flags):
        tr = w2.t_of_tau(t) + shift
        g = CE.eps_of_old_per_min(gain)
        if tr <= 60 and g > 0:
            rows.append((tr, price, price / g / sp(t), jal))
    return rows


def summarize(rows):
    def stats(sel):
        xs = [p for _t, _pr, p, _j in sel]
        if not xs:
            return dict(n=0, med=float("nan"), worst=float("nan"), share=float("nan"))
        return dict(n=len(xs), med=CE.median(xs), worst=max(xs), share=sum(1 for x in xs if x <= SHARE_S) / len(xs))
    early = [r for r in rows if r[0] <= 15]
    late = [r for r in rows if 15 < r[0] <= 60]
    return {"0-15": stats(early), "15-60": stats(late),
            "15-60 jalons": stats([r for r in late if r[3]]), "15-60 ordinaires": stats([r for r in late if not r[3]]),
            "0-15 jalons": stats([r for r in early if r[3]]), "0-15 ordinaires": stats([r for r in early if not r[3]])}


def guards(pl, w2, jfac, shift, base_inc):
    """Garde-fous (A' reconstruit) : contenu fini (h), seuil 2^53 (rapport de recette à 35 h contre la référence), attente
    maximale de 15 à 60 min (s), achats par heure de 15 à 60 min."""
    adv = w2.advance()
    fin = (pl.finished - adv + shift) / 60 if pl.finished is not None else float("inf")
    buys = sorted(w2.t_of_tau(t) + shift for t, *_ in pl.buys)
    wait = CE.gaps(buys, 15, 60) * 60
    n = sum(1 for t in buys if 15 <= t < 60)
    key = max(k for k in pl.per_min if k <= 35 * 60)
    inc35 = pl.per_min[key][0]
    ratio35 = inc35 / base_inc["35h"]
    # Marge de 2^53 : la référence tient 64,1 h (A', COURBE §5) ; le seuil bouge comme le temps que met la recette de la
    # référence à gagner le facteur ratio35 (croissance mesurée entre 29 h et 35 h de la référence).
    g = math.log(base_inc["35h"] / base_inc["29h"]) / 6.0          # par heure, 29 h -> 35 h
    ov_h = 64.1 - (math.log(ratio35) / g if ratio35 > 1 and g > 0 else 0.0)
    return dict(fin=fin, wait=wait, per_h=n / 45 * 60, ratio35=ratio35, overflow=ov_h, tiers={p: t for p, t in pl.tier_at.items()})


def line(name, s, g):
    return (f" {name:<12} | 0-15 min méd. {s['0-15']['med']:>5.0f} s, pire {s['0-15']['worst'] / 60:>5.1f} min, "
            f"<=2,5 min {s['0-15']['share'] * 100:>3.0f} % | 15-60 min méd. {s['15-60']['med']:>5.0f} s, pire "
            f"{s['15-60']['worst'] / 60:>5.1f} min, <=2,5 min {s['15-60']['share'] * 100:>3.0f} % | achats/h "
            f"{g['per_h']:>3.0f}, attente {g['wait']:>3.0f} s")


def run_variant(model, pl_ref, label, bands, shift, ns_rows, base_inc, **kw):
    """Calage des points ordinaires des tranches 1 à `bands` (neutralité), puis simulation complète 35 h et mesures."""
    t0 = time.time()
    scales = calibrate(model, pl_ref, bands, **kw) if bands else {}
    pl = finish(MilestonePlayer(model, 1.0, CB.DT_S, scales=scales, **kw).run(horizon=CB.T_HORIZON))
    w2, jfac, _j, _s = CE.aprime_warp(pl, shift)
    return dict(label=label, pl=pl, w2=w2, scales=scales, sum=summarize(paybacks_aprime(pl, w2, shift, ns_rows)),
                g=guards(pl, w2, jfac, shift, base_inc), secs=time.time() - t0)


def main():
    t0 = time.time()
    results = []

    def chk(name, ok, detail=""):
        results.append(bool(ok))
        print(f" [{'OK' if ok else 'ÉCHEC'}] {name}" + (f" : {detail}" if detail else ""))

    _cfg, pads = OB.load()
    ns = CE.run_newstart("tout")
    shift = ns["carnet"] / 60.0 - CB.CARNET_MIN
    pl, model, _hist = CE.run_curve_a()                        # A de référence (central glouton)
    w2, jfac, _jump, _s2 = CE.aprime_warp(pl, shift)
    ns_rows = CE.ns_paybacks(ns, OB.NS_PROPOSAL)
    base_inc = {"29h": pl.per_min[max(k for k in pl.per_min if k <= 29 * 60)][0],
                "35h": pl.per_min[max(k for k in pl.per_min if k <= 35 * 60)][0]}
    print(f"=== Jalons sur les lignes sans fin, courbe A' (nouveau début : carnet {OB.mmss(ns['carnet'])}, décalage "
          f"{shift:+.2f} min) ; référence calculée en {time.time() - t0:.0f} s ===")
    ref = {"label": "A' (avant)", "pl": pl, "w2": w2, "sum": summarize(paybacks_aprime(pl, w2, shift, ns_rows)),
           "g": guards(pl, w2, jfac, shift, base_inc), "scales": {}}
    g_ref = ref["g"]
    print(f" A' : palier 3 à {CE.mmss(w2.t_of_tau(pl.tier_at[3]) + shift)} ; contenu fini à {g_ref['fin']:.1f} h ; seuil 2^53 "
          f"{g_ref['overflow']:.1f} h (COURBE §5 : 28,1 h et 64,1 h) ; attente max 15-60 min {g_ref['wait']:.0f} s")

    var = [ref]
    # 1. Règle littérale : la contribution de la ligne double (compose). Brute (non recalée) puis recalée.
    brut = run_variant(model, pl, "x2/10 brut", 0, shift, ns_rows, base_inc, mode="compose", until=10)
    comp = run_variant(model, pl, "x2/10 recalé", JALON_UNTIL_TIER, shift, ns_rows, base_inc, mode="compose")
    # 2. Jalon « par bloc » (les 10 derniers niveaux de la ligne valent x2) : seule version qui se laisse recaler.
    blocs = [run_variant(model, pl, f"bloc x2/{n}", JALON_UNTIL_TIER, shift, ns_rows, base_inc, mode="bloc", every=n)
             for n in (10, 5, 3, 2)]
    var += [brut, comp] + blocs

    print("\n=== Remboursement des achats d'A' (joueur moyen ; prix / recette ajoutée, jalon compris) ===")
    print(f" {'variante':<13} | {'0-15 min':^42} | {'15-60 min':^42} | {'achats/h':>8} | {'attente'}")
    for v in var:
        s, g = v["sum"], v["g"]
        print(f" {v['label']:<13} | méd. {s['0-15']['med']:>5.0f} s, pire {s['0-15']['worst'] / 60:>6.1f} min, "
              f"<=2,5 min {s['0-15']['share'] * 100:>3.0f} % | méd. {s['15-60']['med']:>5.0f} s, pire "
              f"{s['15-60']['worst'] / 60:>7.1f} min, <=2,5 min {s['15-60']['share'] * 100:>3.0f} % | {g['per_h']:>8.0f} | "
              f"{g['wait']:>3.0f} s")
    print("\n Jalons et achats ordinaires séparés (15-60 min) : médiane en s (nombre) ")
    for v in var[3:]:
        s = v["sum"]
        print(f"   {v['label']:<13} : jalons {s['15-60 jalons']['med']:>5.0f} s ({s['15-60 jalons']['n']}), ordinaires "
              f"{s['15-60 ordinaires']['med']:>5.0f} s ({s['15-60 ordinaires']['n']})")
    print("\n Points ordinaires recalés (facteur sur les points d'un niveau, tranches 1 à 5) :")
    for v in var[2:]:
        print(f"   {v['label']:<13} : " + ", ".join(f"p{b} x{x:.3f}" for b, x in v["scales"].items()))
    print("\n Heures d'ouverture des paliers (A' : heure réelle) :")
    for v in var:
        print(f"   {v['label']:<13} : " + " ; ".join(
            f"p{p} {CE.mmss(v['w2'].t_of_tau(t) + shift)}" for p, t in sorted(v["pl"].tier_at.items()) if p <= 6))
    print("\n Garde-fous (contenu fini >= 27 h ; seuil 2^53 >= 58 h ; attente 15-60 min <= 70 s) :")
    for v in var:
        g = v["g"]
        print(f"   {v['label']:<13} : contenu fini {g['fin']:>5.1f} h ; seuil 2^53 {g['overflow']:>5.1f} h (recette à 35 h "
              f"x{g['ratio35']:.2f}) ; attente {g['wait']:.0f} s")

    print("\n=== Contrôles ===")
    chk("référence A' retrouvée (palier 3 à 43:00 +-30 s, contenu fini 28,1 h +-0,3, attente 15-60 min <= 70 s)",
        abs((w2.t_of_tau(pl.tier_at[3]) + shift) * 60 - 43 * 60) <= 30 and abs(g_ref["fin"] - 28.1) <= 0.3
        and g_ref["wait"] <= MAX_GAP_S + 1e-6,
        f"palier 3 {CE.mmss(w2.t_of_tau(pl.tier_at[3]) + shift)}, fin {g_ref['fin']:.1f} h, attente {g_ref['wait']:.0f} s")
    chk("règle littérale (x2 sur toute la ligne, tous les 10 niveaux) NON recalée : casse le contenu du lancement (< 27 h)",
        brut["g"]["fin"] < MIN_CONTENT_H, f"contenu fini à {brut['g']['fin']:.1f} h")
    floor = min(comp["scales"].values())
    chk("règle littérale recalée : impossible (échelle des points au plancher 0,01, paliers qui s'ouvrent plus tôt que A de "
        ">= 5 %, contenu < 27 h)",
        floor <= 0.0101 and comp["g"]["fin"] < MIN_CONTENT_H
        and max(abs(comp["pl"].tier_at[p] / pl.tier_at[p] - 1) for p in range(2, JALON_UNTIL_TIER + 2)) >= 0.05,
        f"plus petit facteur {floor:.3f} ; contenu fini {comp['g']['fin']:.1f} h ; paliers "
        + ", ".join(f"p{p} {comp['pl'].tier_at[p] / pl.tier_at[p] - 1:+.0%}" for p in range(2, JALON_UNTIL_TIER + 2)))
    for v in blocs:
        n = v["label"].split("/")[1]
        ok_t = all(abs(v["pl"].tier_at[p] / pl.tier_at[p] - 1) <= 0.03 for p in range(2, JALON_UNTIL_TIER + 2))
        g = v["g"]
        holds = ok_t and g["fin"] >= MIN_CONTENT_H and g["overflow"] >= MIN_OVERFLOW_H and g["wait"] <= MAX_GAP_S + 1e-6
        detail = (", ".join(f"p{p} {v['pl'].tier_at[p] / pl.tier_at[p] - 1:+.1%}" for p in range(2, JALON_UNTIL_TIER + 2))
                  + f" ; fin {g['fin']:.1f} h ; seuil {g['overflow']:.1f} h ; attente {g['wait']:.0f} s")
        if n == "10":   # constat : un seul jalon par ligne et par palier au début, le calage de la tranche 3 ne converge pas
            print(f" [INFO] jalon par bloc x2 tous les 10 niveaux : calage {'tenu' if holds else 'IMPOSSIBLE'} : {detail}")
            continue
        chk(f"jalon par bloc x2 tous les {n} niveaux (tranches 1 à {JALON_UNTIL_TIER}) : paliers 2 à 6 à +-3 % de A, "
            "contenu >= 27 h, seuil 2^53 >= 58 h, attente <= 70 s", holds, detail)
    b5 = next(v for v in blocs if v["label"] == "bloc x2/5")
    j5 = b5["sum"]["15-60 jalons"]
    chk("bloc x2/5 (réglage proposé) : au moins 20 jalons de 15 à 60 min (un toutes les ~2 min), remboursés en 5 min au "
        "plus (médiane) ; médiane de tous les achats au plus 1,25 x celle d'A' (le recalage ne l'aggrave pas trop)",
        j5["n"] >= 20 and j5["med"] <= 300 and b5["sum"]["15-60"]["med"] <= 1.25 * ref["sum"]["15-60"]["med"],
        f"{j5['n']} jalons, médiane {j5['med']:.0f} s ; tous les achats {b5['sum']['15-60']['med']:.0f} s contre "
        f"{ref['sum']['15-60']['med']:.0f} s")
    best = min([v for v in blocs if v["label"] != "bloc x2/10"], key=lambda v: v["sum"]["15-60"]["med"])
    print(f" [INFO] cible ~{TARGET_S} s sur la médiane de tous les achats : meilleure variante recalée {best['label']} : "
          f"0-15 min {best['sum']['0-15']['med']:.0f} s (avant {ref['sum']['0-15']['med']:.0f} s), 15-60 min "
          f"{best['sum']['15-60']['med']:.0f} s (avant {ref['sum']['15-60']['med']:.0f} s) : "
          + ("ATTEINTE" if best["sum"]["15-60"]["med"] <= 1.25 * TARGET_S else "NON ATTEINTE"))
    print(f"\nRésultat : {'TOUS LES CONTRÔLES PASSENT' if all(results) else 'AU MOINS UN CONTRÔLE ÉCHOUE'} "
          f"({sum(results)} sur {len(results)}) en {time.time() - t0:.0f} s")
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
