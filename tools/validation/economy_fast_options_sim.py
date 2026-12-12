"""Options pour une économie plus rapide dans les 15 premières minutes (demande du créateur, 2026-12-12 soir :
« 560 €/s à 10 min, c'est pas ouf »). SIMULATION SEULEMENT : aucune valeur de Config, aucun code du jeu.

Propriétaire : game-economy-designer. Page pour le créateur : docs/design/OPTIONS_ECONOMIE_RAPIDE.md.
Usage (depuis la racine du dépôt) : py -3 -I -X utf8 tools/validation/economy_fast_options_sim.py [-v]
Déterministe, environ 1 min (calage de la courbe B, 48 s). LECTURE SEULE de la Config.

Point de départ : le jeu de CE SOIR (commit 44079195 : SpendFactor = 2, coup de pouce à plat) ; la suite du jeu est la
courbe A' (DEC-168), branchée demain avec ses prix x2 (« A' avec prix x2 », option R0 ci-dessous). Les options :
  R0    : référence. SpendFactor 2, A' avec prix x2 après le carnet.
  A10   : tous les prix et tous les gains x10 (A100 : x100), avant et après le carnet.
  B3    : recette par client x3 par rapport à R0 (SpendFactor 6), PERMANENTE ; prix d'après le carnet recalés x3
          (sinon le contenu fond : voir « sans recalage »). B3f : ce x3 s'éteint au fil de l'arche (comme le coup de pouce de
          DEC-162, table de WelcomeBoost) et vaut 1 au carnet : l'après-carnet est celui de R0. B4f : idem avec x4.
  C     : chaque plaque qui rapporte MULTIPLIE la recette (x1,12 pour 10 plaques : x3,1 au carnet, comme B3), en plus
          de l'additif actuel (simplification : la vraie option C remplacerait l'additif).

Modèle (le même que economy_curve_eps_sim pour A') :
  * avant le carnet : economy_onboarding_sim.ns_simulate (achat par achat, 3 profils : moyen, « améliore peu » = une plaque
    sur deux achetée + sert une demi-minute sur deux + n'ouvre pas la fiche du téléski, rapide) ;
  * après le carnet : la courbe A' du joueur central (economy_curve_eps_sim), dont les heures sont mises à l'échelle du
    profil (diviser tous les prix par e revient à passer le temps e fois plus vite, modèle de B et A'), e = r x efficacité
    du profil, r = recette du profil au carnet / prix d'après le carnet ; recette affichée = recette de la station x
    (recette au carnet du profil / recette au carnet du jeu à SpendFactor 1).
  * « €/s » = compteur affiché (recette théorique : arrivées x dépense d'un client x facteurs ; DEC-163), primes, Fête x2,
    pourboires et car doré non comptés.
Contrôles : le modèle reproduit le jeu de ce soir (7:53, 283 et 561 €/s) et les chiffres publiés de A' (1,5 k à 15 min,
5,9 k à 30 min, 85,4 k à 45 min, contenu 28,1 h, 2^53 à 64,1 h) ; A10 a exactement le même rythme que R0 ; les tables
d'extinction respectent le gain net de 5 % par plaque de l'arche ; B3f ne change pas l'après-carnet.
"""
from __future__ import annotations

import io
import math
import os
import sys
from contextlib import redirect_stdout

VERBOSE = "-v" in sys.argv
HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
_saved_argv = sys.argv
sys.argv = [sys.argv[0]]
with redirect_stdout(io.StringIO()):
    import economy_onboarding_sim as OB  # noqa: E402
    import economy_curve_b_sim as CB  # noqa: E402
    import economy_curve_eps_sim as EPS  # noqa: E402
sys.argv = _saved_argv

WINDOW_S = 15 * 60
MARKS = (5, 10, 15)
OVERFLOW_MIN_H = 58
SOLDE_MAX_SHARE = 0.5    # solde maximal à 35 h <= 50 % de MaxCents (contrôle E7c)
LAUNCH_H = (27, 31)
C_PLATES = ("RentalCabin", "CafeCrepes", "CafeCounter", "CafeStove", "Buvette", "NewSkis", "RentalLevel2", "CashRegister",
            "PayTerminal", "HireTickets")
C_M = 1.12
PROFILES = {  # profil de la page : (profil de OB, sert, plaques achetées, fiche du téléski, efficacité après le carnet)
    "moyen": dict(ob="moyen", serve="tout", half=False, menu=OB.NS_MENU_REF, eff=CB.PROFILES["central"][0]),
    "peu": dict(ob="moyen", serve="moitié", half=True, menu=None, eff=CB.PROFILES["prudent"][0]),
    "rapide": dict(ob="rapide", serve="tout", half=False, menu=OB.NS_MENU_REF, eff=CB.PROFILES["rapide"][0]),
}
PROFILE_LABEL = {"moyen": "moyen", "peu": "améliore peu", "rapide": "rapide"}


def mmss(s):
    s = int(round(s))
    return f"{s // 60}:{s % 60:02d}"


def fmt_eur(v):
    return EPS.fmt_eur(v)


def fade_table(start, net=1.05):
    """Variante « Config seule » : table de WelcomeBoost (indice = nombre de plaques Welcome achetées, 0 à 10), `start` jusqu'à
    Welcome1, puis la baisse la plus lente qui garde +5 % de recette net par plaque Welcome ACHETÉE DANS L'ORDRE
    (un joueur qui saute des plaques peut voir le compteur reculer : voir la page, c'est pourquoi la vraie option indexe
    par les arrivées)."""
    gains = [0.0] + [OB.PROPOSAL["arrivals"][f"Welcome{i}"] for i in range(1, 11)]
    t = [float(start)] * 11
    for n in range(2, 11):
        t[n] = max(1.0, t[n - 1] * net / (1 + gains[n]))
    return [round(x, 4) for x in t]


def fade_pow(b0):
    """Extinction par les ARRIVÉES (indépendante de l'ordre d'achat) : facteur = (A / arrivées)^bêta, borné à [1, b0] ; vaut b0
    dès Welcome1 et 1 quand l'arche est finie. bêta = ln b0 / ln(A / (1 + gain de Welcome1))."""
    a_tot = math.prod(1 + OB.PROPOSAL["arrivals"][f"Welcome{i}"] for i in range(1, 11))
    beta = math.log(b0) / math.log(a_tot / (1 + OB.PROPOSAL["arrivals"]["Welcome1"]))
    return (b0, a_tot, beta)


OPTIONS = {
    "R0": dict(name="R0 : ce soir + A' (prix x2)", F=2.0, k=1),
    "A10": dict(name="A x10", F=2.0, k=10),
    "A100": dict(name="A x100", F=2.0, k=100),
    "B3": dict(name="B x3 permanent", F=6.0, k=1),
    "B3f": dict(name="B x3 qui s'éteint", F=2.0, k=1, welcome_pow=fade_pow(3.0)),
    "B4f": dict(name="B x4 qui s'éteint", F=2.0, k=1, welcome_pow=fade_pow(4.0)),
    "B4t": dict(name="B x4 table (Config seule)", F=2.0, k=1, welcome=fade_table(4.0)),
    "B6f": dict(name="B x6 qui s'éteint", F=2.0, k=1, welcome_pow=fade_pow(6.0)),
    "C": dict(name=f"C plaques x{C_M}", F=2.0, k=1, pad_mult={p: C_M for p in C_PLATES}),
    "Cn": dict(name=f"C, départ abaissé", F=2.0 / C_M ** len(C_PLATES), k=1, pad_mult={p: C_M for p in C_PLATES}),
}
for _o in OPTIONS.values():
    _o["prop_check"] = {"welcome_pow": _o.get("welcome_pow")}
    _o["F"] = _o["F"] * (_o["k"] if _o["k"] != 1 else 1)   # A : la recette des clients aussi x k


def build_prop(opt, prof, pads):
    """Scénario OB de (option, profil) : facteurs de l'option, prix et primes x k (option A), ordre élagué (« peu »)."""
    over = dict(profile=prof["ob"], serve=prof["serve"], menu=prof["menu"], spend=opt["F"])
    if opt.get("welcome"):
        over["welcome"] = opt["welcome"]
    if opt.get("welcome_pow"):
        over["welcome_pow"] = opt["welcome_pow"]
    if opt.get("pad_mult"):
        over["pad_mult"] = opt["pad_mult"]
    if prof["half"]:
        rest = [p for p in OB.NS_PROPOSAL["order"] if p not in OB.NS_PROPOSAL["before_lift"]]
        keep = [p for i, p in enumerate(rest) if i % 2 == 0 or p == "Notebook"]
        over["order"] = list(OB.NS_PROPOSAL["before_lift"]) + keep
    k = opt["k"]
    if k != 1:
        over["primes"] = {a: b * k for a, b in OB.NS_PROPOSAL["primes"].items()}
        over["start"] = OB.NS_PROPOSAL["start"] * k
    sc = OB.ns_scenario(pads, **over)
    if k != 1:
        for p in sc["by_id"].values():
            p["price"] = p["price"] * k
    return sc


def run_pre(opt, prof, pads):
    sc = build_prop(opt, prof, pads)
    old = OB.STAR1_PRIME
    OB.STAR1_PRIME = old * opt["k"]
    try:
        ns = OB.ns_simulate(sc)
    finally:
        OB.STAR1_PRIME = old
    return ns, sc["prop"]


def shown(prop, bought):
    """Compteur €/s (recette théorique) avec les plaques `bought` : EPS.shown_eps (arrivées x dépense x coup de pouce /60)
    x facteur permanent x facteur composé de l'option C."""
    return EPS.shown_eps(prop, set(bought)) * prop["spend"] * OB.ns_padmult(prop, bought)


def pre_curve(ns, prop):
    """Achats avant le carnet : [(t s, id, prix, €/s avant, €/s après)], compteur à chaque instant."""
    owned, rows = [], []
    for t, pid, price, *_ in ns["log"]:
        before = shown(prop, owned)
        owned.append(pid)
        rows.append((t, pid, price, before, shown(prop, owned)))
        if pid == "Notebook":
            break
    return rows


def eps_pre(rows, prop, t):
    owned = [pid for tt, pid, *_ in rows if tt <= t]
    return shown(prop, owned)


class PostModel:
    """Courbe A' du joueur central (une seule simulation, partagée) ; heures en minutes après le carnet (u)."""

    def __init__(self):
        with redirect_stdout(io.StringIO()):
            cat = CB.build_catalogue()
            model = CB.Model(cat)
            CB.calibrate_lambda(model)
            self.pl = EPS.MinutePlayer(model, 1.0, CB.DT_S).run(horizon=CB.T_HORIZON)
        pl = self.pl
        pl.keys = sorted(pl.per_min)
        self.ns1 = EPS.run_newstart("tout")                                  # SpendFactor 1 : le jeu que A' suppose
        self.carnet1 = self.ns1["carnet"] / 60.0
        self.shift0 = self.carnet1 - CB.CARNET_MIN
        self.w2, self.jfac, self.jump_a3, self.s2 = EPS.aprime_warp(pl, self.shift0)
        self.t3 = pl.tier_at[3]
        self.curve_b = CB.A.CURVES["B"]
        self.adv2 = self.w2.advance()
        self.wallet35 = max(v[3] for k, v in pl.per_min.items() if k <= 35 * 60)
        self.fin_u = self.w2.t_of_tau(pl.finished) - CB.CARNET_MIN            # contenu du lancement fini, min après le carnet
        # Recette de la station au carnet à SpendFactor 1 : référence des rapports X.
        owned = [pid for _t, pid, *_ in self.ns1["log"] if _t <= self.ns1["carnet"]]
        self.prop1 = OB.NS_PROPOSAL
        self.e1 = EPS.shown_eps({**OB.NS_PROPOSAL, "welcome": None}, owned)
        self.items = []
        for t, price, gain, _fam in pl.gains:
            tau = t
            self.items.append((self.w2.t_of_tau(tau) - CB.CARNET_MIN, price, EPS.eps_of_old_per_min(gain), self.speed(tau)))

    def jump(self, p):
        """Saut de recette au grand achat du palier p (A', renommée en plus comprise) : après / avant."""
        tp = self.pl.tier_at[p]
        lo, hi = tp - EPS.SAMPLE_STEP, tp + EPS.SAMPLE_STEP
        f = lambda tau: EPS.interp_a(self.pl, tau) * (self.jfac if tau >= self.t3 else 1.0)  # noqa: E731
        return f(hi) / f(lo)

    def tier_u(self, p):
        """Minutes après le carnet à l'ouverture du palier p (A')."""
        return self.w2.t_of_tau(self.pl.tier_at[p]) - CB.CARNET_MIN

    def speed(self, tau):
        for a, b, sp in self.w2.segs:
            if a <= tau < b:
                return sp
        return 1.0

    def eps_u(self, u):
        """Recette de la station (€/s, SpendFactor 1) u minutes après le carnet."""
        tau = self.w2.tau_of_t(u + CB.CARNET_MIN)
        return EPS.eps_of_old_per_min(EPS.interp_a(self.pl, tau)) * (self.jfac if tau >= self.t3 else 1.0)

    def overflow_h(self, S, carnet_min):
        tt = 0.0
        while tt < 200 * 60 and S * self.jfac * self.curve_b(tt + self.adv2) * 10 * 100 < CB.A.INT_EXACT:
            tt += 1.0
        return (tt + carnet_min - CB.CARNET_MIN) / 60

    def solde35_share(self, S):
        w = self.wallet35 * S * self.jfac * self.curve_b(35 * 60 + self.adv2) / self.curve_b(35 * 60)
        return w / CB.MAX_CENTS_NEW


def tier_fade(post, x0, floor=2.0, net=1.05, first=2, last=10):
    """Extinction par les paliers : le facteur X (recette et prix d'après le carnet) vaut x0 au palier 1 (carnet) ; à
    l'ouverture de chaque palier p >= 2 il baisse de X_p = max(floor, X_(p-1) x net / saut(p)) : la recette gagne au moins
    +5 % au grand achat, jamais de recul. Retourne [(palier, X, saut brut, saut net, minutes après le carnet)]."""
    out, x = [(1, x0, None, None, 0.0)], x0
    for p in range(2, last + 1):
        j = post.jump(p)
        nx = max(floor, x * net / j) if p >= first else x
        out.append((p, nx, j, j * nx / x, post.tier_u(p)))
        x = nx
        if x <= floor:
            break
    return out


def median(xs):
    return EPS.median(xs)


def measure(opt, pname, pads, post, S_post):
    """Mesures de (option, profil). S_post : échelle des prix d'après le carnet (A' à SpendFactor 1 = 1)."""
    prof = PROFILES[pname]
    ns, prop = run_pre(opt, prof, pads)
    rows = pre_curve(ns, prop)
    carnet = ns["carnet"]
    owned_c = [pid for t, pid, *_ in rows]
    X = shown(prop, owned_c) / post.e1                    # recette de la station au carnet / jeu à SpendFactor 1
    r = X / S_post
    e = r * prof["eff"]
    carnet_min = carnet / 60.0

    def eps_at(t_min):
        if t_min * 60 < carnet:
            return eps_pre(rows, prop, t_min * 60)
        return X * post.eps_u(e * (t_min - carnet_min))

    # Achats de 0 à 15 min. Avant le carnet : remboursement = prix / €/s ajoutés au compteur. Après : celui de A' du central
    # (prix / gain / vitesse du tronçon), divisé par r (prix d'après le carnet / recette du profil, voir l'en-tête).
    times, pays, none = [], [], 0
    for t, _pid, price, b4, af in rows:
        if price > 0:
            times.append(t)
            if af - b4 > 0:
                pays.append(price / (af - b4))
            else:
                none += 1
    for u, price, g, sp in post.items:
        tt = carnet + (u / e) * 60
        if carnet < tt <= WINDOW_S:
            times.append(tt)
            if g > 0:
                pays.append(price / g / sp / r)
            else:
                none += 1
    times.sort()
    cs, iu = ns["ev"].get("CinematicStart"), ns["idle_until"]
    gaps = []
    for a, b in zip(times, times[1:]):
        gaps.append(max(0.0, b - iu) if (cs is not None and a <= cs < b) else b - a)
    gaps.append(max(0.0, WINDOW_S - times[-1]))
    # Borne basse pour une extinction par les arrivées : le reste du facteur est coupé à l'achat du carnet.
    eps_cut = None
    if opt.get("welcome_pow"):
        prop_cut = {**prop, "welcome_pow": None, "welcome": None}
        Xk = shown(prop_cut, owned_c) / post.e1
        ek = Xk / S_post * prof["eff"]
        eps_cut = {m: (eps_pre(rows, prop, m * 60) if m * 60 < carnet else Xk * post.eps_u(ek * (m - carnet_min))) for m in MARKS}
    return dict(opt=opt, prof=pname, ns=ns, eps_cut=eps_cut, prop=prop, rows=rows, X=X, r=r, e=e, carnet=carnet, lea=ns["ev"]["HireTickets"],
                eps={m: eps_at(m) for m in MARKS}, pay_med=median(pays), pay_max=max(pays), n_buys=len(times), none=none,
                gap_mean=sum(gaps) / len(gaps), gap_max=max(gaps), gap_med=median(gaps), eps_at=eps_at,
                gaps40=sum(1 for x in gaps if x <= 40) / len(gaps))


def main():
    results = []

    def chk(name, ok, detail=""):
        results.append(bool(ok))
        print(f" [{'OK' if ok else 'ÉCHEC'}] {name}" + (f" : {detail}" if detail else ""))

    _cfg, pads = OB.load()
    print("Calage de la courbe A' (une fois, ~1 min)...")
    post = PostModel()
    pl = post.pl
    res = {}
    for key, opt in OPTIONS.items():
        S = opt["F"]                      # prix d'après le carnet recalés : recette au carnet de l'option (recalage par défaut)
        for pname in PROFILES:
            res[(key, pname)] = None
        # Recalage : S = X du joueur central (recette au carnet / jeu à SpendFactor 1), mesuré d'abord sans recalage.
        ns, prop = run_pre(opt, PROFILES["moyen"], pads)
        rows = pre_curve(ns, prop)
        Xc = shown(prop, [p for _t, p, *_ in rows]) / post.e1
        opt["Xc"] = Xc
        opt["S"] = Xc
        for pname in PROFILES:
            res[(key, pname)] = measure(opt, pname, pads, post, Xc)

    # Jeu de ce soir (courbe actuelle d'après le carnet, x2) : référence « aujourd'hui ».
    r0 = res[("R0", "moyen")]
    sh_now = r0["carnet"] / 60.0 - CB.CARNET_MIN

    def tonight(t_min):
        if t_min * 60 < r0["carnet"]:
            return eps_pre(r0["rows"], r0["prop"], t_min * 60)
        floor = eps_pre(r0["rows"], r0["prop"], r0["carnet"])
        return max(floor, 2 * EPS.act_eps(t_min - sh_now))

    print("\n=== Jeu de CE SOIR (SpendFactor 2, courbe actuelle après le carnet, joueur moyen) ===")
    print("  €/s : " + " ; ".join(f"{m} min {fmt_eur(tonight(m))}" for m in MARKS) + f" ; Léa {mmss(r0['lea'])}, carnet {mmss(r0['carnet'])}")

    # Chiffres de la courbe A' publiés (SpendFactor 1) : le modèle les retrouve.
    a1 = lambda t: post.eps_u(t - post.carnet1)  # noqa: E731
    print(f"\n=== A' à SpendFactor 1 (publié : 1,5 k à 15 min, 5,9 k à 30, 85,4 k à 45, contenu 28,1 h, 2^53 à 64,1 h) ===")
    fin1 = (post.carnet1 + post.fin_u) / 60
    ov1 = post.overflow_h(1.0, post.carnet1)
    print(f"  mesuré : 15 min {fmt_eur(a1(15))} ; 30 min {fmt_eur(a1(30))} ; 45 min {fmt_eur(a1(45))} ; contenu {fin1:.1f} h ; "
          f"2^53 à {ov1:.1f} h ; solde max 35 h {post.solde35_share(1.0) * 100:.0f} % de MaxCents")

    print("\n=== Options (joueur moyen / améliore peu / rapide) ===")
    hdr = (f"{'option':<26}|{'profil':<13}|{'rembours. médian':>16}|{'écart moyen / pire':>20}|{'€/s 5 min':>10}|"
           f"{'10 min':>9}|{'15 min':>9}|{'Léa':>6}|{'carnet':>7}|{'achats':>6}")
    print(hdr)
    for key, opt in OPTIONS.items():
        for pname in PROFILES:
            m = res[(key, pname)]
            print(f"{opt['name']:<26}|{PROFILE_LABEL[pname]:<13}|{m['pay_med']:>13.0f} s |"
                  f"{m['gap_mean']:>8.0f} s / {m['gap_max']:>4.0f} s |{fmt_eur(m['eps'][5]):>10}|{fmt_eur(m['eps'][10]):>9}|"
                  f"{fmt_eur(m['eps'][15]):>9}|{mmss(m['lea']):>6}|{mmss(m['carnet']):>7}|{m['n_buys']:>6}"
                  + (f"  [reste du facteur coupé au carnet : {fmt_eur(m['eps_cut'][10])} à 10 min, {fmt_eur(m['eps_cut'][15])} à 15 min]"
                     if m["eps_cut"] and pname == "peu" else ""))
    print(" (remboursement = prix / €/s ajoutés au compteur, achats de 0 à 15 min, sans €/s écartés ; écarts : cinématique et "
          "carrousel retirés)")

    print("\n=== Contenu du lancement et garde-fous (joueur central) ===")
    print(f"{'option':<26}|{'X':>6}|{'prix après carnet':>18}|{'contenu recalé':>15}|{'contenu SANS recalage':>22}|"
          f"{'2^53 (>= 58 h)':>15}|{'solde 35 h (<= 50 %)':>21}")
    guards = {}
    for key, opt in OPTIONS.items():
        m = res[(key, "moyen")]
        Xc = opt["Xc"]
        S = Xc
        carnet_min = m["carnet"] / 60.0
        fin_rec = (carnet_min + post.fin_u) / 60                              # r = 1
        # Sans recalage : les prix d'après le carnet restent ceux de R0 (x2) : r = Xc / 2
        S0 = 2.0 * (opt["k"] if opt["k"] != 1 else 1)                         # A : ses prix sont déjà x k
        fin_sans = (carnet_min + post.fin_u / (Xc / S0)) / 60
        ov = post.overflow_h(S, carnet_min * 1.0)
        sd = post.solde35_share(S)
        guards[key] = (fin_rec, fin_sans, ov, sd)
        ok_g = ov >= OVERFLOW_MIN_H and sd <= SOLDE_MAX_SHARE
        print(f"{opt['name']:<26}|{Xc:>6.1f}|{'x' + format(S, '.3g'):>18}|{fin_rec:>13.1f} h|{fin_sans:>20.1f} h|"
              f"{ov:>13.1f} h|{sd * 100:>16.0f} % {'OK' if ok_g else 'CASSE'}")
    print(" (X = recette au carnet / jeu à SpendFactor 1 ; prix d'après le carnet recalés pour que la durée du contenu ne bouge "
          "pas ; « sans recalage » = prix de R0)")

    print("\n=== Extinction du facteur par les paliers (B x3 permanent et C : tenables ?) ===")
    fades = {}
    for key in ("B3", "C"):
        sched = tier_fade(post, OPTIONS[key]["Xc"])
        fades[key] = sched
        sched4 = tier_fade(post, OPTIONS[key]["Xc"], first=4)
        print(f"  {OPTIONS[key]['name']} avec les paliers 2 et 3 gardés intacts (extinction à partir du palier 4) : " + " ; ".join(
            f"palier {p} à {mmss(((res[(key, 'moyen')]['carnet'] / 60.0) + u) * 60)} X {x:.2f}" for p, x, j, jn, u in sched4))
        carnet_min = res[(key, "moyen")]["carnet"] / 60.0
        print(f"  {OPTIONS[key]['name']} (X = {OPTIONS[key]['Xc']:.1f} au carnet) : " + " ; ".join(
            f"palier {p} à {mmss((carnet_min + u) * 60)} X {x:.2f}" + (f" (saut x{j:.2f} -> x{jn:.2f})" if j else "")
            for p, x, j, jn, u in sched))
    print("  Prix d'après le carnet : x X du palier (recalage `economy_curve_b_sim --write`) ; X vaut 2,0 (R0) à la fin : mêmes "
          "garde-fous que R0 (2^53 à 58,1 h, solde 45 %, contenu 28,1 h).")

    print("\n=== Contrôles ===")
    m0 = res[("R0", "moyen")]
    rate600 = r0["ns"]["rate_at"][600] / 60
    chk("M1. R0 retrouve le jeu de ce soir : Léa 5:02, carnet 7:53, 283 €/s à 5 min, 561 €/s à 10 min (compteur des plaques, "
        "celui que le créateur a vu)",
        m0["lea"] == 302 and abs(m0["carnet"] - 473) <= 1 and abs(m0["eps"][5] - 283) <= 3 and abs(rate600 - 561) <= 6,
        f"Léa {mmss(m0['lea'])}, carnet {mmss(m0['carnet'])}, {m0['eps'][5]:.0f} €/s à 5 min, {rate600:.0f} €/s à 10 min")
    chk("M2. A' à SpendFactor 1 retrouvé : 15 min 1,5 k (+-10 %), 30 min 5,9 k (+-10 %), 45 min 85,4 k (+-10 %), contenu 28,1 h "
        "(+-0,3), 2^53 à 64,1 h (+-0,5)",
        abs(a1(15) / 1500 - 1) < 0.1 and abs(a1(30) / 5900 - 1) < 0.1 and abs(a1(45) / 85400 - 1) < 0.1
        and abs(fin1 - 28.1) <= 0.3 and abs(ov1 - 64.1) <= 0.5,
        f"{fmt_eur(a1(15))} ; {fmt_eur(a1(30))} ; {fmt_eur(a1(45))} ; {fin1:.1f} h ; {ov1:.1f} h")
    ma = res[("A10", "moyen")]
    same = all(abs(res[("A10", p)]["carnet"] - res[("R0", p)]["carnet"]) <= 1 and abs(res[("A10", p)]["lea"] - res[("R0", p)]["lea"]) <= 1
               and abs(res[("A10", p)]["eps"][10] / (10 * res[("R0", p)]["eps"][10]) - 1) < 0.02 for p in PROFILES)
    chk("M3. A x10 a le MÊME rythme que R0 (Léa et carnet à 1 s près, 3 profils) et des €/s x10 (+-2 %)", same,
        f"carnet {mmss(ma['carnet'])} contre {mmss(m0['carnet'])} ; 10 min {fmt_eur(ma['eps'][10])} contre {fmt_eur(m0['eps'][10])}")
    worst = {}
    for key in OPTIONS:
        for pname in PROFILES:
            rows = res[(key, pname)]["rows"]
            worst[(key, pname)] = min((a_ / b_ for _t, pid, _p, b_, a_ in rows if b_ > 0 and pid != "Notebook"), default=1.0)
    chk("M4. extinction par les arrivées (B3f, B4f) : le compteur ne recule jamais d'un achat, aux 3 profils, et le facteur "
        "vaut 1,0 quand l'arche est finie ; plus petit rapport après/avant : " + ", ".join(
            f"{k} x{min(worst[(k, p)] for p in PROFILES):.3f}" for k in ("B3f", "B4f", "B6f")),
        all(worst[(k, p)] >= 1.0 - 1e-9 for k in ("B3f", "B4f", "B6f") for p in PROFILES)
        and all(abs(OB.ns_welcome(OPTIONS[k]["prop_check"], {f"Welcome{i}" for i in range(1, 11)}) - 1.0) < 1e-9
                for k in ("B3f", "B4f", "B6f")),
        "plus petits rapports : " + ", ".join(f"{k}/{p} x{v:.3f}" for (k, p), v in worst.items() if k in ("B3f", "B4f", "B6f")))
    xb = res[("B3f", "moyen")]
    chk("M5. B x3 qui s'éteint : l'après-carnet est celui de R0 (X = 2, prix x2, mêmes garde-fous)",
        abs(xb["X"] - 2.0) < 0.01 and abs(guards["B3f"][2] - guards["R0"][2]) < 0.2,
        f"X {xb['X']:.2f} ; 2^53 {guards['B3f'][2]:.1f} h contre {guards['R0'][2]:.1f} h")
    chk("M6. R0 tient les garde-fous (2^53 >= 58 h, solde 35 h <= 50 %, contenu 27 à 31 h)",
        guards["R0"][2] >= OVERFLOW_MIN_H and guards["R0"][3] <= SOLDE_MAX_SHARE and LAUNCH_H[0] <= guards["R0"][0] <= LAUNCH_H[1],
        f"2^53 {guards['R0'][2]:.1f} h ; solde {guards['R0'][3] * 100:.0f} % ; contenu {guards['R0'][0]:.1f} h")
    ok_t = all(f[-1][1] <= 2.0 + 1e-9 and min(r_[3] for r_ in f[1:]) >= 1.05 - 1e-9 and f[-1][4] <= 3 * 60 for f in fades.values())
    chk("M8. extinction par les paliers : X revient à 2,0 (R0) avant 3 h de jeu, avec au moins +5 % de recette à chaque grand "
        "achat de palier (B x3 permanent et C)", ok_t,
        " ; ".join(f"{k} : palier {f[-1][0]} à {f[-1][4] / 60:.1f} h après le carnet, pire saut net x{min(r_[3] for r_ in f[1:]):.2f}"
                   for k, f in fades.items()))
    ok_c = all(res[(k, p)]["carnet"] is not None for k in OPTIONS for p in PROFILES)
    chk("M7. les 30 cas (10 options x 3 profils) atteignent le carnet", ok_c)

    if VERBOSE:
        print("\n  Achats avant le carnet, joueur moyen :")
        for key in ("R0", "B3", "B3f", "C"):
            m = res[(key, "moyen")]
            print(f"  {key}: " + " ; ".join(f"{mmss(t)} {pid}" for t, pid, *_ in m["rows"]))
    ok = all(results)
    print(f"\nRésultat : {'TOUS LES CONTRÔLES PASSENT' if ok else 'AU MOINS UN CONTRÔLE ÉCHOUE'} ({sum(results)} sur {len(results)})")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
