"""Courbe des euros par seconde (€/s) de 0 à 60 min : actuelle, proposition A et proposition B (DEC-165, « à discuter :
€/s qui grimpe beaucoup plus fort, simulation d'abord » ; temps mort vers 11 min).

Propriétaire : game-economy-designer. Référence : docs/design/COURBE_EUROS_PAR_SECONDE.md (page pour le créateur).
Usage (depuis la racine du dépôt) : py -3 -I -X utf8 tools/validation/economy_curve_eps_sim.py [-v] [--png]
  -v     : tableau minute par minute (0 à 60 min) des 3 courbes
  --png  : (ré)écrit docs/design/COURBE_EUROS_PAR_SECONDE.png (Pillow nécessaire pour CE SEUL dessin ; la simulation
           et les contrôles restent en Python standard). Pillow est installé pour l'utilisateur : lancer alors SANS -I,
           py -3 -X utf8 tools/validation/economy_curve_eps_sim.py --png
Déterministe, environ 1 min (calage de la courbe B). LECTURE SEULE de la Config : ne change aucune valeur.

Les 3 courbes (joueur moyen = « central » des simulateurs, qui sert au guichet ; le joueur du test du créateur du
2026-12-12 est environ 1,5 min derrière lui : Léa vers 8 min au lieu de 6) :
  ACTUELLE : ce que le jeu fait aujourd'hui (Features.NewStart allumé, EconomyRenown.Enabled = false).
             0 au carnet : economy_onboarding_sim (nouveau début, NS_PROPOSAL = Config/EconomyNewStart).
             Après le carnet : couche de base validée (table v4 puis 393 € × (t/25)^0,9 par minute, en euros d'avant
             DEC-126 : × 100 pour les euros du jeu) ; heures d'achat : economy_curve_b_sim.base_schedule().
  A        : la courbe B de DEC-093 ALLUMÉE (EconomyRenown.Enabled = true), telle que economy_curve_b_sim la calcule
             objet par objet (paliers de renommée ×1,5 à ×1,67, affluence des niveaux sans fin, prix recalés).
  B        : « départ express » : A, mais les prix des paliers 1 à 3 coûtent EXPRESS fois moins de minutes de recette
             (EXPRESS_SPEED) ; mêmes objets, mêmes effets, même ordre. Le joueur traverse les paliers 1 à 3 EXPRESS fois
             plus vite, puis la suite est celle de A avec une avance fixe (A décalée dans le temps).
             Modèle : déformation du temps de la simulation de A (recette de B à l'heure t = recette de A à l'heure
             tau(t) ; achats de A aux heures tau), exacte pour un joueur glouton à un seul porte-monnaie : diviser
             tous les prix d'un palier par s revient à y faire passer le temps s fois plus vite.

Unités : euros du jeu (DEC-126 : l'entier stocké se lit en euros). Les simulateurs de la courbe B comptent en
« centimes d'avant DEC-126 », c'est-à-dire déjà en euros du jeu ; leur recette par minute « en euros » × 100 / 60 = €/s.

Contrôles (sortie « TOUS LES CONTRÔLES PASSENT » attendue) :
 E1. Repères du test du créateur (2026-12-12 midi) retrouvés par la courbe actuelle décalée de 1,5 min : ~278 €/s vers
     15 min (± 25 %), 420 à 600 €/s vers 18 min.
 E3. A et B : 0 à 15 min, jamais plus de 60 s sans achat (moyen ; 0 au carnet : economy_onboarding_sim) ; 15 à
     60 min : au plus 2,5 min (règle du central, economy_curve_b_sim contrôle 3).
 E4. A et B montent vraiment plus fort que l'actuelle : à 30 min au moins ×3, à 60 min au moins ×10 ; €/s jamais en
     baisse d'une minute à l'autre après le carnet (Fête et boosts exclus).
 E5. 2^53 (unité stockée) : B ne fait pas passer sous 58 h le seuil de economy_accel_sim (contrôle 5 : un prix de 10 min
     de recette atteint 2^53) ; le contenu du lancement du central reste fini entre 27 et 31 h (contrôle 3 de
     economy_curve_b_sim) ; solde maximal du central à 35 h <= 50 % de MaxCents proposé (9e15).
 E6. B reste jouable : au plus 1 achat toutes les 5 s en moyenne sur 15-60 min (sinon c'est un clic sans fin).
Information : temps mort de 11 min (achats entre Léa et le carnet, €/s ajoutés et €/s affiché) ; rythme de B avant et
après la fin des paliers express. (Pas de contrôle E2 : le temps mort est MESURÉ, aucun seuil choisi après coup.)
"""
from __future__ import annotations

import io
import math
import os
import sys
from contextlib import redirect_stdout

VERBOSE = "-v" in sys.argv
PNG = "--png" in sys.argv
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
_saved_argv = sys.argv
sys.argv = [sys.argv[0]]
with redirect_stdout(io.StringIO()):
    import economy_onboarding_sim as OB  # noqa: E402
    import economy_curve_b_sim as CB  # noqa: E402
sys.argv = _saved_argv

PNG_OUT = os.path.join(ROOT, "docs", "design", "COURBE_EUROS_PAR_SECONDE.png")
T_END_MIN = 60
CREATOR_LAG_MIN = 1.5          # le joueur du test de midi : Léa 7:56 (« sert la moitié ») contre 5:55 (moyen)
# B : vitesse du temps dans les paliers 1, 2 et 3 de la courbe B (= prix divisés par ce facteur), 1 ensuite.
EXPRESS_SPEED = {1: 2.5, 2: 2.5, 3: 2.0}
OVERFLOW_MIN_H = 58            # skill d'équilibrage : seuil 2^53 jamais sous 58 h
MAX_CENTS_NEW = CB.MAX_CENTS_NEW


def eps_of_old_per_min(v):
    """Recette des simulateurs de la courbe B (« euros d'avant DEC-126 » par minute) -> euros du jeu par seconde."""
    return v * 100.0 / 60.0


def mmss(m):
    s = int(round(m * 60))
    return f"{s // 60}:{s % 60:02d}"


def fmt_eur(v):
    """Format court français, arrondi vers le bas (ARGENT_QUI_ACCELERE §6), pour les tableaux."""
    for k, suf in ((1e12, " Bn"), (1e9, " Md"), (1e6, " M"), (1e3, " k")):
        if v >= k:
            x = math.floor(v / k * 10) / 10
            return f"{x:.1f}".replace(".", ",") + suf
    return f"{int(v)}"


# ---------------------------------------------------------------------------
# 1. Courbe actuelle : nouveau début (0 au carnet) puis couche de base.
# ---------------------------------------------------------------------------
def act_eps(t_min):
    return eps_of_old_per_min(CB.act(t_min))


def run_newstart(serve="tout"):
    cfg, pads = OB.load()
    return OB.ns_simulate(OB.ns_scenario(pads, serve=serve))


def current_curve(ns):
    """€/s minute par minute (0..60) : moyenne de la minute (recette des clients) jusqu'au carnet, puis la base."""
    carnet = ns["carnet"] / 60.0
    per_min = {m: eu / 60.0 for m, _ar, _li, _gu, _sv, eu in ns["minutes"]}
    out = {}
    for m in range(0, T_END_MIN + 1):
        if m <= int(carnet):
            out[m] = per_min.get(m, 0.0)
        else:
            out[m] = act_eps(m)
    return out


def current_buys_after_carnet():
    """Heures d'achat (min) du central APRÈS le carnet, courbe B éteinte (le jeu d'aujourd'hui)."""
    base, _sc = CB.base_schedule()
    return sorted(d["t"] for d in base if d["t"] >= CB.CARNET_MIN)


# ---------------------------------------------------------------------------
# 2. Proposition A : courbe B de DEC-093 allumée (economy_curve_b_sim, central glouton), relevé par minute.
# ---------------------------------------------------------------------------
class MinutePlayer(CB.Player):
    """CB.Player avec un relevé par minute (copie de Player.run, marques toutes les minutes au lieu de 5)."""

    def run(self, horizon=CB.T_HORIZON, boost_windows=()):
        t_s = t_start = int(CB.CARNET_MIN * 60)
        self.per_min = {}
        self.finished = None
        self.clipped = 0.0
        self.first_clip = None
        next_mark = math.ceil(CB.CARNET_MIN)
        self.per_min[CB.CARNET_MIN] = (self.income() / self.eff, 0.0, self.tier, 0.0)
        while t_s < horizon * 60:
            t = t_s / 60.0
            inc = self.income() * CB.DT_S / 60.0 * 100
            self.wallet += inc * (1 - CB.LIBRE)
            if self.wallet > MAX_CENTS_NEW:
                self.clipped += self.wallet - MAX_CENTS_NEW
                self.wallet = float(MAX_CENTS_NEW)
                if self.first_clip is None:
                    self.first_clip = t
            self.earned += inc
            if (t_s - t_start) % self.check_s == 0:
                while True:
                    o = self.choose(self.offers())
                    if o is None or self.wallet + 1e-6 < o[1]:
                        break
                    self.buy(o, t)
                if self.finished is None and self.done():
                    self.finished = t
            self.max_wallet = max(self.max_wallet, self.wallet)
            while t >= next_mark:
                self.per_min[next_mark] = (self.income() / self.eff, self.earned, self.tier, self.wallet)
                next_mark += 1
            t_s += CB.DT_S
        return self


def run_curve_a():
    with redirect_stdout(io.StringIO()):
        cat = CB.build_catalogue()
        model = CB.Model(cat)
        hist = CB.calibrate_lambda(model)
        pl = MinutePlayer(model, 1.0, CB.DT_S).run(horizon=CB.T_HORIZON)
    return pl, model, hist


# ---------------------------------------------------------------------------
# 3. Proposition B : départ express (déformation du temps de A).
# ---------------------------------------------------------------------------
class Warp:
    """tau(t) : heure « courbe A » vécue à l'heure réelle t. Vitesse s = EXPRESS_SPEED[palier de A] dans les paliers
    1 à 3, 1 ensuite ; avant le carnet, tau = t (le nouveau début ne change pas)."""

    def __init__(self, tier_at):
        self.segs = []   # (tau0, tau1, s)
        bounds = sorted((p, t) for p, t in tier_at.items())
        for i, (p, t0) in enumerate(bounds):
            t1 = bounds[i + 1][1] if i + 1 < len(bounds) else math.inf
            self.segs.append((t0, t1, EXPRESS_SPEED.get(p, 1.0)))
        self.t0 = bounds[0][1]

    def t_of_tau(self, tau):
        if tau <= self.t0:
            return tau
        t = self.t0
        for a, b, s in self.segs:
            if tau <= a:
                break
            t += (min(tau, b) - a) / s
        return t

    def tau_of_t(self, t):
        if t <= self.t0:
            return t
        tau, real = self.t0, self.t0
        for a, b, s in self.segs:
            span = (b - a) / s
            if t <= real + span:
                return a + (t - real) * s
            real += span
            tau = b
        return tau

    def advance(self):
        """Avance finale de B sur A (min) : temps gagné dans les paliers express."""
        return sum((b - a) * (1 - 1 / s) for a, b, s in self.segs if b < math.inf)


def interp_a(pl, tau):
    """Recette de A (euros d'avant DEC-126 par minute) à l'heure tau : relevés par minute, interpolation géométrique."""
    keys = sorted(pl.per_min)
    if tau <= keys[0]:
        return pl.per_min[keys[0]][0]
    for a, b in zip(keys, keys[1:]):
        if a <= tau <= b:
            va, vb = pl.per_min[a][0], pl.per_min[b][0]
            return va * (vb / va) ** ((tau - a) / (b - a)) if va > 0 and vb > 0 else vb
    return pl.per_min[keys[-1]][0]


# ---------------------------------------------------------------------------
# 4. Mesures.
# ---------------------------------------------------------------------------
def gaps(times, a, b):
    ts = [a] + sorted(x for x in times if a <= x <= b) + [b]
    return max(y - x for x, y in zip(ts, ts[1:]))


def shown_eps(prop, bought):
    """€/s THÉORIQUE de la station (ce qu'affiche le compteur, DEC-163) avec les plaques `bought` : arrivées × dépense
    d'un client × coup de pouce de l'ouverture (WelcomeBoost, lu au niveau de l'arche) / 60. Même calcul que
    economy_onboarding_sim (rate_at et ns_pad_income)."""
    if "Welcome1" not in bought:
        return 0.0
    arr = OB.BASE_ARRIVALS * math.prod(1 + OB.PROPOSAL["arrivals"][p] for p in bought if p.startswith("Welcome"))
    rp = 400 if "RentalLevel2" in bought else (350 if "NewSkis" in bought else 300)
    pts = sum(OB.CAFE[p][0] for p in bought if p in OB.CAFE)
    cp = max([OB.CAFE[p][1] for p in bought if p in OB.CAFE] or [200])
    spend = (OB.PASS_CENTS + (0.5 * rp if "RentalCabin" in bought else 0) + pts / 100 * cp
             + (OB.NS_BUVETTE_SHARE / 100 * OB.NS_BUVETTE_PRICE if "Buvette" in bought else 0))
    return arr * spend * OB.ns_welcome(prop, set(bought)) / 60


def dead_time(ns, prop):
    """Temps mort de 11 min : entre l'embauche de Léa et le carnet, chaque achat, les €/s qu'il ajoute sans coup de
    pouce (ns_pad_income sans filtre de remboursement) et le €/s AFFICHÉ après lui (coup de pouce compris)."""
    gain = OB.ns_pad_income(prop)
    lea = ns["ev"]["HireTickets"]
    owned = [pid for t, pid, *_ in ns["log"] if t <= lea]
    shown_lea = shown_eps(prop, owned)
    rows = []
    for t, pid, price, *_ in ns["log"]:
        if lea < t <= ns["carnet"] and pid != "Notebook":
            owned.append(pid)
            rows.append((t, pid, price, gain.get(pid, 0.0), shown_eps(prop, owned)))
    spent = sum(r[2] for r in rows)
    flat = sum(r[2] for r in rows if r[3] <= 0)
    per_min = {m: eu for m, *_x, eu in ns["minutes"]}
    m0 = lea // 60 + 1
    grow = per_min.get(m0 + 5, 0) / max(1, per_min.get(m0, 1))
    waits = [(b[0] - a[0], a[0], b[1]) for a, b in zip(ns["log"], ns["log"][1:]) if a[0] >= lea and b[0] <= ns["carnet"]]
    return rows, spent, flat, grow, m0, max(waits), shown_lea


def main():
    results = []

    def chk(name, ok, detail=""):
        results.append(bool(ok))
        print(f" [{'OK' if ok else 'ÉCHEC'}] {name}" + (f" : {detail}" if detail else ""))

    ns = run_newstart("tout")
    ns_half = run_newstart("moitié")
    cur = current_curve(ns)
    pl, model, hist = run_curve_a()
    warp = Warp(pl.tier_at)
    carnet_ns = ns["carnet"] / 60.0

    def a_eps(t):
        return cur[int(t)] if t < CB.CARNET_MIN else eps_of_old_per_min(interp_a(pl, t))

    def b_eps(t):
        return cur[int(t)] if t < CB.CARNET_MIN else eps_of_old_per_min(interp_a(pl, warp.tau_of_t(t)))

    floor_carnet = cur[int(CB.CARNET_MIN)]

    def cur_eps(t):
        # Raccord des deux simulations au carnet : la base (table v4) donne 216 €/s à 12:41 contre 242 €/s pour la
        # dernière minute du nouveau début ; le compteur du jeu ne recule pas : on garde le plus grand des deux.
        return cur[int(t)] if t < CB.CARNET_MIN else max(floor_carnet, act_eps(t))

    # Argent gagné depuis le début (euros du jeu) : nouveau début jusqu'au carnet, puis intégrale.
    ns_cum = {}
    acc = 0
    for m, *_x, eu in ns["minutes"]:
        acc += eu
        ns_cum[m] = acc
    base_cum = ns_cum[max(k for k in ns_cum if k <= int(CB.CARNET_MIN))]

    def cum(fn, t):
        if t <= CB.CARNET_MIN:
            return ns_cum.get(int(t), 0)
        n = 400
        h = (t - CB.CARNET_MIN) / n
        return base_cum + sum(fn(CB.CARNET_MIN + (i + 0.5) * h) * 60 * h for i in range(n))

    marks = (2, 5, 10, 15, 20, 30, 45, 60)
    print("=== Courbe des euros par seconde, joueur moyen (sert au guichet) ===")
    print(f" nouveau début : Léa {OB.mmss(ns['ev']['HireTickets'])}, carnet {OB.mmss(ns['carnet'])} "
          f"(courbe B : palier 1 à {mmss(CB.CARNET_MIN)}) ; B : vitesses {EXPRESS_SPEED} (paliers de A)")
    print(f" {'temps':>6} | {'actuelle €/s':>12} | {'A €/s':>10} | {'B €/s':>10} | {'gagné actuelle':>14} | "
          f"{'gagné A':>10} | {'gagné B':>10} | palier A / B")
    for m in marks:
        ta = pl.per_min.get(m, (0, 0, 0, 0))[2] if m >= CB.CARNET_MIN else 0
        tb = pl.per_min.get(int(warp.tau_of_t(m)), (0, 0, 0, 0))[2] if m >= CB.CARNET_MIN else 0
        print(f" {m:>4} min | {fmt_eur(cur_eps(m)):>12} | {fmt_eur(a_eps(m)):>10} | {fmt_eur(b_eps(m)):>10} | "
              f"{fmt_eur(cum(cur_eps, m)):>14} | {fmt_eur(cum(a_eps, m)):>10} | {fmt_eur(cum(b_eps, m)):>10} | {ta} / {tb}")
    print(" (0 à 12 min : moyenne de la minute écoulée, recette des clients, primes et Fête non comptées ; ensuite : "
          "recette de la station)")
    for h in (2, 3, 6, 10, 29):
        print(f"   {h:>2} h : A {fmt_eur(a_eps(h * 60))} €/s ; B {fmt_eur(b_eps(h * 60))} €/s")

    # Achats et attentes.
    cur_buys = [t / 60.0 for t, *_ in ns["log"] if t <= ns["carnet"]]
    cur_after = current_buys_after_carnet()
    a_buys = [t for t, *_ in pl.buys]
    b_buys = [warp.t_of_tau(t) for t in a_buys]
    ns_waits = max(OB.ns_waits_open(ns, end=ns["carnet"], upto=ns["carnet"]))
    # Le nouveau début s'arrête au carnet de NS ; A et B démarrent au carnet de la courbe B (12:41).
    g = {
        "actuelle": (gaps(cur_buys + cur_after, carnet_ns, 15), gaps(cur_after, 15, 60)),
        "A": (gaps(cur_buys + a_buys, carnet_ns, 15), gaps(a_buys, 15, 60)),
        "B": (gaps(cur_buys + b_buys, carnet_ns, 15), gaps(b_buys, 15, 60)),
    }
    n_1560 = {"actuelle": sum(1 for t in cur_after if 15 <= t < 60), "A": sum(1 for t in a_buys if 15 <= t < 60),
              "B": sum(1 for t in b_buys if 15 <= t < 60)}
    print("\n=== Achats (joueur moyen) ===")
    print(f" 0 au carnet (nouveau début, les 3 courbes) : plus longue attente {ns_waits[0]} s (à {OB.mmss(ns_waits[1])})")
    for k, (g1, g2) in g.items():
        print(f" {k:<8} : carnet -> 15 min plus longue attente {g1 * 60:.0f} s ; 15-60 min : {n_1560[k]} achats "
              f"({n_1560[k] / 45 * 60:.0f}/h, un toutes les {45 * 60 / max(1, n_1560[k]):.0f} s), plus longue attente "
              f"{g2 * 60:.0f} s")
    # Rupture de rythme de B à la fin des paliers express (information).
    end_express = warp.t_of_tau(pl.tier_at[max(EXPRESS_SPEED) + 1])
    before = [t for t in b_buys if end_express - 15 <= t < end_express]
    after = [t for t in b_buys if end_express <= t < end_express + 15]
    print(f" B : fin des paliers express à {mmss(end_express)} (palier 4) ; achats/h 15 min avant {len(before) * 4}, "
          f"15 min après {len(after) * 4} (information)")
    print(f" B : avance finale sur A {warp.advance():.0f} min ; palier 4 à {mmss(end_express)} (A : "
          f"{mmss(pl.tier_at[4])}) ; contenu du lancement fini à {pl.finished / 60 - warp.advance() / 60:.1f} h "
          f"(A : {pl.finished / 60:.1f} h)")

    print("\n=== Contrôles ===")
    # E1. Repères du créateur.
    c15, c18 = cur_eps(15 - CREATOR_LAG_MIN), cur_eps(18 - CREATOR_LAG_MIN)
    chk("E1. courbe actuelle décalée de 1,5 min (joueur du test de midi) : ~278 €/s vers 15 min (±25 %), 420 à 600 €/s "
        "vers 18 min", 0.75 * 278 <= c15 <= 1.25 * 278 and 420 <= c18 <= 600,
        f"{c15:.0f} €/s à 15 min ; {c18:.0f} €/s à 18 min (moyen sans décalage : {cur_eps(15):.0f} et {cur_eps(18):.0f})")
    # Temps mort (information : mesuré, aucun seuil choisi après coup).
    print("\n Temps mort de 11 min (achats entre Léa et le carnet : prix, €/s ajoutés sans coup de pouce, €/s affiché "
          "après l'achat) :")
    for name, r in (("moyen", ns), ("moitié", ns_half)):
        rows, spent, flat, grow, m0, wmax, shown0 = dead_time(r, OB.NS_PROPOSAL)
        print(f"  {name} (Léa {OB.mmss(r['ev']['HireTickets'])}, affiché {shown0:.0f} €/s) : " + " ; ".join(
            f"{OB.mmss(t)} {pid} {price} € (+{gn:g}, affiché {sh:.0f})" for t, pid, price, gn, sh in rows))
        print(f"    {flat} € sur {spent} € ({flat / spent * 100:.0f} %) n'ajoutent aucun €/s ; €/s affiché "
              f"{shown0:.0f} -> {rows[-1][4]:.0f} (×{rows[-1][4] / shown0:.2f}) en "
              f"{(rows[-1][0] - r['ev']['HireTickets']) / 60:.1f} min ; recette réelle de la minute {m0} à {m0 + 5} : "
              f"×{grow:.2f} ; plus longue attente {wmax[0]} s (à {OB.mmss(wmax[1])}, avant {wmax[2]})")
    # E3. Attentes.
    for k in ("A", "B"):
        g1, g2 = g[k]
        chk(f"E3. {k} : 0 à 15 min jamais plus de 60 s sans achat ; 15 à 60 min au plus 2,5 min",
            ns_waits[0] <= 60 and g1 * 60 <= 60 and g2 <= 2.5,
            f"0-carnet {ns_waits[0]} s ; carnet-15 min {g1 * 60:.0f} s ; 15-60 min {g2 * 60:.0f} s")
    # E4. Croissance.
    for k, fn in (("A", a_eps), ("B", b_eps)):
        mono = all(fn(m + 1) >= fn(m) * 0.999 for m in range(int(CB.CARNET_MIN) + 1, T_END_MIN))
        chk(f"E4. {k} monte vraiment plus fort que l'actuelle : ×3 au moins à 30 min, ×10 au moins à 60 min ; jamais en "
            "baisse d'une minute à l'autre après le carnet", fn(30) >= 3 * cur_eps(30) and fn(60) >= 10 * cur_eps(60)
            and mono, f"30 min ×{fn(30) / cur_eps(30):.1f} ; 60 min ×{fn(60) / cur_eps(60):.1f} ; monotone {mono}")
    # E5. 2^53.
    ov_a = CB.A.overflow_time("B")
    ov_b = ov_a - warp.advance()
    fin_b = (pl.finished - warp.advance()) / 60
    wallet35_b = max(v[3] for k, v in pl.per_min.items() if k <= 35 * 60)  # A jusqu'à 35 h (B : même plafond)
    chk(f"E5. 2^53 : B garde le seuil de economy_accel_sim au-dessus de {OVERFLOW_MIN_H} h ; contenu du lancement du "
        "central fini entre 27 et 31 h ; solde max (A, 35 h) <= 50 % de MaxCents",
        ov_b >= OVERFLOW_MIN_H * 60 and 27 <= fin_b <= 31 and wallet35_b <= MAX_CENTS_NEW / 2,
        f"seuil A {ov_a / 60:.1f} h, B {ov_b / 60:.1f} h ; fin B {fin_b:.1f} h (A {pl.finished / 60:.1f} h) ; "
        f"solde max {fmt_eur(wallet35_b)} € ({wallet35_b / MAX_CENTS_NEW * 100:.0f} %)")
    # E6. B jouable.
    chk("E6. B jouable : au plus 1 achat toutes les 5 s en moyenne sur 15-60 min", n_1560["B"] <= 45 * 60 / 5,
        f"un toutes les {45 * 60 / max(1, n_1560['B']):.1f} s")

    if VERBOSE:
        print("\n min | actuelle €/s |     A €/s |     B €/s")
        for m in range(0, T_END_MIN + 1):
            print(f" {m:>3} | {fmt_eur(cur_eps(m)):>12} | {fmt_eur(a_eps(m)):>9} | {fmt_eur(b_eps(m)):>9}")
    if PNG:
        draw_png(cur_eps, a_eps, b_eps, ns, warp, pl)
        print(f"\n Graphique écrit : {os.path.relpath(PNG_OUT, ROOT)}")

    ok = all(results)
    print(f"\nRésultat : {'TOUS LES CONTRÔLES PASSENT' if ok else 'AU MOINS UN CONTRÔLE ÉCHOUE'} "
          f"({sum(results)} sur {len(results)})")
    return 0 if ok else 1


# ---------------------------------------------------------------------------
# 5. Graphique (Pillow, seulement avec --png).
# ---------------------------------------------------------------------------
def draw_png(cur_eps, a_eps, b_eps, ns, warp, pl):
    from PIL import Image, ImageDraw, ImageFont

    W, H = 1600, 1000
    L_, R_, T_, B_ = 185, 60, 110, 150
    img = Image.new("RGB", (W, H), (250, 248, 243))
    d = ImageDraw.Draw(img)

    def font(size, bold=False):
        for name in (("segoeuib.ttf" if bold else "segoeui.ttf"), ("arialbd.ttf" if bold else "arial.ttf")):
            try:
                return ImageFont.truetype(os.path.join(os.environ.get("WINDIR", "C:/Windows"), "Fonts", name), size)
            except OSError:
                continue
        return ImageFont.load_default()

    f_title, f_lab, f_tick, f_leg = font(40, True), font(28), font(24), font(26)
    y_min, y_max = 10.0, 1e6

    def X(t):
        return L_ + (W - L_ - R_) * t / T_END_MIN

    def Y(v):
        v = max(y_min, min(y_max, v))
        return T_ + (H - T_ - B_) * (1 - (math.log10(v) - math.log10(y_min)) / (math.log10(y_max) - math.log10(y_min)))

    d.text((L_, 30), "Euros par seconde d'un joueur moyen, de 0 à 60 minutes", font=f_title, fill=(40, 40, 50))
    for k in range(1, 7):
        v = 10 ** k
        y = Y(v)
        d.line([(L_, y), (W - R_, y)], fill=(215, 212, 205), width=1)
        lab = {10: "10", 100: "100", 1000: "1 000", 10 ** 4: "10 000", 10 ** 5: "100 000", 10 ** 6: "1 million"}[v]
        tw = d.textlength(lab, font=f_tick)
        d.text((L_ - 14 - tw, y - 14), lab, font=f_tick, fill=(80, 80, 90))
    for t in range(0, T_END_MIN + 1, 5):
        x = X(t)
        d.line([(x, T_), (x, H - B_)], fill=(230, 227, 220), width=1)
        lab = f"{t}"
        d.text((x - d.textlength(lab, font=f_tick) / 2, H - B_ + 10), lab, font=f_tick, fill=(80, 80, 90))
    d.rectangle([L_, T_, W - R_, H - B_], outline=(120, 120, 130), width=2)
    xl = "Temps de jeu (minutes)"
    d.text(((L_ + W - R_) / 2 - d.textlength(xl, font=f_lab) / 2, H - B_ + 50), xl, font=f_lab, fill=(40, 40, 50))
    yl = Image.new("RGBA", (560, 40), (0, 0, 0, 0))
    ImageDraw.Draw(yl).text((0, 0), "Euros par seconde (×10 à chaque ligne)", font=f_lab, fill=(40, 40, 50))
    yl = yl.rotate(90, expand=True)
    img.paste(yl, (12, int((T_ + H - B_) / 2 - 280)), yl)
    # Carnet.
    xc = X(ns["carnet"] / 60.0)
    for y0 in range(T_, H - B_, 18):
        d.line([(xc, y0), (xc, min(y0 + 9, H - B_))], fill=(150, 150, 160), width=2)
    d.text((xc + 8, H - B_ - 36), "carnet", font=f_tick, fill=(110, 110, 120))

    series = (("Aujourd'hui", cur_eps, (200, 70, 60)), ("Proposition A (recommandée)", a_eps, (40, 120, 70)),
              ("Proposition B (départ express)", b_eps, (50, 90, 190)))
    t_split = CB.CARNET_MIN
    for _name, fn, col in series:
        pts = [(X(t / 4), Y(fn(t / 4))) for t in range(4, T_END_MIN * 4 + 1) if t / 4 >= t_split - 0.25]
        d.line(pts, fill=col, width=6, joint="curve")
    common = [(X(t / 4), Y(cur_eps(t / 4))) for t in range(4, int(t_split * 4) + 1)]
    d.line(common, fill=(70, 70, 80), width=6, joint="curve")
    d.text((X(4.5), Y(45)), "les 12 premières minutes :", font=f_tick, fill=(70, 70, 80))
    d.text((X(4.5), Y(45) + 28), "identiques pour les 3", font=f_tick, fill=(70, 70, 80))
    # Repères chiffrés (15, 30, 60 min).
    for _name, fn, col in series:
        for t in (15, 30, 60):
            x, y = X(t), Y(fn(t))
            d.ellipse([x - 8, y - 8, x + 8, y + 8], fill=col)
            lab = fmt_eur(fn(t)) + " €/s"
            tw = d.textlength(lab, font=f_tick)
            tx = x - tw - 14 if t == 60 else x + 12
            ty = y - 44
            d.rounded_rectangle([tx - 6, ty - 2, tx + tw + 6, ty + 32], radius=6, fill=(255, 255, 255), outline=col,
                                width=2)
            d.text((tx, ty), lab, font=f_tick, fill=col)
    # Repères du test du créateur.
    for t, v in ((15, 278), (18, 510)):
        x, y = X(t), Y(v)
        d.rectangle([x - 7, y - 7, x + 7, y + 7], outline=(30, 30, 30), width=3)
    d.text((X(18.8), Y(330)), "ton test de midi (carrés)", font=f_tick, fill=(30, 30, 30))
    # Légende.
    lx, ly = L_ + 30, T_ + 20
    d.rectangle([lx - 15, ly - 10, lx + 560, ly + 150], fill=(255, 255, 255), outline=(190, 190, 195))
    for i, (name, _fn, col) in enumerate(series):
        y = ly + 10 + 44 * i
        d.line([(lx, y + 16), (lx + 60, y + 16)], fill=col, width=8)
        d.text((lx + 75, y), name, font=f_leg, fill=(40, 40, 50))
    note = ("Joueur moyen qui sert au guichet ; primes, Fête x2 et boosts non comptés. Les 12 premières minutes ne "
            "changent pas.")
    d.text((L_, H - 50), note, font=f_tick, fill=(110, 110, 120))
    img.save(PNG_OUT, optimize=True)


if __name__ == "__main__":
    sys.exit(main())
