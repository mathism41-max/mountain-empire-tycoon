"""Courbe des euros par seconde (€/s) de 0 à 60 min : actuelle, proposition A, proposition B (DEC-165, « à discuter :
€/s qui grimpe beaucoup plus fort, simulation d'abord » ; temps mort vers 11 min) et proposition A' (2026-12-12 après
DEC-166 : « après 30 min, A devient trop stable ; monter plus fort vers 45 min, sauts nets à chaque palier »).

Propriétaire : game-economy-designer. Référence : docs/design/COURBE_EUROS_PAR_SECONDE.md (page pour le créateur).
Usage (depuis la racine du dépôt) : py -3 -I -X utf8 tools/validation/economy_curve_eps_sim.py [-v] [--png]
  -v     : tableau minute par minute (0 à 60 min) des 4 courbes
  --png  : (ré)écrit docs/design/COURBE_EUROS_PAR_SECONDE.png (Pillow nécessaire pour CE SEUL dessin ; la simulation
           et les contrôles restent en Python standard). Pillow est installé pour l'utilisateur : lancer alors SANS -I,
           py -3 -X utf8 tools/validation/economy_curve_eps_sim.py --png
Déterministe, environ 1 min (calage de la courbe B). LECTURE SEULE de la Config : ne change aucune valeur.

DEC-166 (2026-12-12) : le carnet du nouveau début tombe vers 9:38 (2e guichet après le carnet, téléski par la fiche).
Tout ce qui suit le carnet (couche de base, A, B, A') démarre AU CARNET du nouveau début : les simulateurs de la courbe B
partent de CB.CARNET_MIN (12:41) ; leurs heures sont décalées de SHIFT = carnet NS - 12:41 (le palier 1 s'ouvre à
l'achat du carnet, jamais à une heure). E1 (repères du test de midi) garde le jeu tel qu'il était au test
(economy_onboarding_sim.NS_BEFORE_166, sans décalage).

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
  A'       : A jusqu'à 30 min ; puis la fin du palier 2 coûte APRIME_SPEED2 fois moins de minutes de recette (palier 3
             vers APRIME_P3_AT min au lieu de ~58) ; saut du palier 3 porté à APRIME_JUMP (x2 au lieu de x1,6 :
             renommée x APRIME_J en plus, gardée ensuite, avec les prix des paliers 3 et suivants x APRIME_J : même rythme
             en minutes de recette) ; palier 3 APRIME_SPEED3 fois plus court ; ensuite A avec une avance fixe.
             Même modèle de déformation du temps que B.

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
 E7. A' (demande du créateur) : identique à A jusqu'à 30 min ; un saut d'au moins x1,9 au palier 3 entre 40 et 46 min ;
     A' >= A de 30 à 60 min et monte plus que A de 30 à 60 min ; après 15 min, jamais plus de 70 s sans achat ;
     2^53 au-dessus de 58 h, contenu fini entre 27 et 31 h, solde max <= 50 % de MaxCents ; au plus 1 achat / 5 s.
Information : temps mort de 11 min (achats entre Léa et le carnet, €/s ajoutés et €/s affiché) ; rythme de B avant et
après la fin des paliers express. (Pas de contrôle E2 : le temps mort est MESURÉ, aucun seuil choisi après coup.)
"""
from __future__ import annotations

import bisect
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
# A' : à partir de APRIME_FROM (min de jeu), fin du palier 2 accélérée pour ouvrir le palier 3 vers APRIME_P3_AT ; saut du
# palier 3 porté à APRIME_JUMP ; palier 3 APRIME_SPEED3 fois plus court ; ensuite A (avance fixe, recette x APRIME_J).
APRIME_FROM, APRIME_P3_AT, APRIME_JUMP, APRIME_SPEED3 = 30.0, 43.0, 2.0, 2.0
SAMPLE_STEP = 0.1              # relevé de A toutes les 6 s jusqu'à 3 h (sauts de palier nets sur le graphique), puis 1 min
SAMPLE_FINE_UNTIL = 180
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
    # Accélération du 2026-12-12 soir (SpendFactor x2, coup de pouce recalé) : PAS dans ces courbes. A, B et A' se
    # branchent avec SpendFactor = 1 (sinon le contenu du lancement passe sous 27 h) : le nouveau début simulé ici reste
    # celui d'avant ce soir (economy_onboarding_sim.NS_BEFORE_SOIR, carnet 9:38). Le jeu de ce soir : economy_onboarding_sim.
    return OB.ns_simulate(OB.ns_scenario(pads, serve=serve, **OB.NS_BEFORE_SOIR))


def current_curve(ns, shift=0.0):
    """€/s minute par minute (0..60) : moyenne de la minute (recette des clients) jusqu'au carnet, puis la base
    (heures de la couche de base décalées de `shift` : elle démarre au carnet du nouveau début, DEC-166)."""
    carnet = ns["carnet"] / 60.0
    per_min = {m: eu / 60.0 for m, _ar, _li, _gu, _sv, eu in ns["minutes"]}
    out = {}
    for m in range(0, T_END_MIN + 1):
        if m <= int(carnet):
            out[m] = per_min.get(m, 0.0)
        else:
            out[m] = act_eps(m - shift)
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
        self.gains = []   # (heure, prix, recette ajoutée, famille) de chaque achat : temps de remboursement
        self.finished = None
        self.clipped = 0.0
        self.first_clip = None
        k_mark = math.ceil(CB.CARNET_MIN / SAMPLE_STEP)   # relevés à k × SAMPLE_STEP (k entier : minutes exactes)
        next_mark = k_mark * SAMPLE_STEP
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
                key = k_mark // 10 if k_mark % 10 == 0 else next_mark
                self.per_min[key] = (self.income() / self.eff, self.earned, self.tier, self.wallet)
                k_mark += 1 if next_mark < SAMPLE_FINE_UNTIL else 10
                next_mark = k_mark * SAMPLE_STEP
            t_s += CB.DT_S
        return self


    def buy(self, o, t):
        before = self.income()
        super().buy(o, t)
        self.gains.append((t, o[1], self.income() - before, o[0]))


def run_curve_a():
    with redirect_stdout(io.StringIO()):
        cat = CB.build_catalogue()
        model = CB.Model(cat)
        hist = CB.calibrate_lambda(model)
        pl = MinutePlayer(model, 1.0, CB.DT_S).run(horizon=CB.T_HORIZON)
    pl.keys = sorted(pl.per_min)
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


class SegWarp(Warp):
    """Déformation donnée par segments (tau0, tau1, vitesse), identité avant t0 (heures de la courbe B)."""

    def __init__(self, segs, t0):  # pylint: disable=super-init-not-called (segments donnés)
        self.segs = list(segs)
        self.t0 = t0


def aprime_warp(pl, shift):
    """A' : (déformation, facteur J de renommée en plus dès le palier 3, saut de A au palier 3, vitesse de la fin du
    palier 2)."""
    t3, t4 = pl.tier_at[3], pl.tier_at[4]
    x0 = APRIME_FROM - shift                      # 30 min de jeu, en heures de la courbe B
    s2 = (t3 - x0) / (APRIME_P3_AT - APRIME_FROM)
    jump_a = interp_a(pl, t3 + SAMPLE_STEP) / interp_a(pl, t3 - SAMPLE_STEP)
    j = max(1.0, APRIME_JUMP / jump_a)
    return SegWarp([(x0, t3, s2), (t3, t4, APRIME_SPEED3), (t4, math.inf, 1.0)], x0), j, jump_a, s2


def interp_a(pl, tau):
    """Recette de A (euros d'avant DEC-126 par minute) à l'heure tau (heures de la courbe B) : relevés toutes les 6 s
    jusqu'à 3 h puis par minute, interpolation géométrique."""
    keys = getattr(pl, "keys", None) or sorted(pl.per_min)
    if tau <= keys[0]:
        return pl.per_min[keys[0]][0]
    if tau >= keys[-1]:
        return pl.per_min[keys[-1]][0]
    i = bisect.bisect_right(keys, tau)
    a, b = keys[i - 1], keys[i]
    va, vb = pl.per_min[a][0], pl.per_min[b][0]
    return va * (vb / va) ** ((tau - a) / (b - a)) if va > 0 and vb > 0 else vb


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
    grow = per_min.get(m0 + 5, 0) / max(1, per_min.get(m0, 1)) if (m0 + 5) in per_min else float("nan")
    waits = [(b[0] - a[0], a[0], b[1]) for a, b in zip(ns["log"], ns["log"][1:]) if a[0] >= lea and b[0] <= ns["carnet"]]
    return rows, spent, flat, grow, m0, max(waits), shown_lea


# Repères de l'audit des débuts de 20 jeux (DEC-163), demandés par le créateur le 2026-12-12 : chaque achat se rembourse
# en ~2 min (25 s pour le tout premier) ; un achat possible toutes les 20 à 40 s pendant les 15 premières minutes.
TARGET_PAYBACK_S, TARGET_FIRST_S, TARGET_GAP_S = 120, 25, (20, 40)


def median(xs):
    xs = sorted(xs)
    n = len(xs)
    return (xs[n // 2] if n % 2 else (xs[n // 2 - 1] + xs[n // 2]) / 2) if n else float("nan")


def ns_paybacks(ns, prop):
    """Achats payants du nouveau début jusqu'au carnet : (heure min, id, prix €, €/s ajoutés au compteur, coup de pouce
    compris). Léa, apparence, caisse, terminal, téléski : 0 (aucune recette en plus pour le joueur qui sert)."""
    owned, rows = [], []
    for t, pid, price, *_ in ns["log"]:
        if t > ns["carnet"]:
            break
        before = shown_eps(prop, owned)
        owned.append(pid)
        if price > 0:
            rows.append((t / 60.0, pid, price, shown_eps(prop, owned) - before))
    return rows


def targets_audit(ns, pl, w2, shift, cur_after_items):
    """Écart aux 2 repères pour aujourd'hui, A et A' : remboursement (médian, pire, 1er achat) et écart entre deux achats
    (médian, pire), de 0 à 15 min (cinématique et carrousel retirés) ; remboursement aussi de 15 à 60 min."""
    carnet = ns["carnet"] / 60.0
    ns_rows = ns_paybacks(ns, OB.NS_PROPOSAL)
    first = ns_rows[0]
    # Après le carnet. A : recette ajoutée mesurée achat par achat ; A' : même achat, prix divisé par la vitesse du
    # tronçon (remboursement divisé d'autant ; au palier 3, prix et recette x J). Aujourd'hui : objets de station de la
    # couche de base (marche de la courbe validée entre deux objets) ; village et apparences non chiffrés.
    def speed(tau):
        for a, b, sp in w2.segs:
            if a <= tau < b:
                return sp
        return 1.0
    post = {"A": [], "A'": [], "aujourd'hui": []}
    for t, price, gain, _fam in pl.gains:
        g = eps_of_old_per_min(gain)
        post["A"].append((t + shift, price, g, 1.0))
        post["A'"].append((w2.t_of_tau(t) + shift, price, g, speed(t)))
    prev = CB.CARNET_MIN
    for d in cur_after_items:
        if d["src"] in ("UP", "V1", "GC"):
            g = eps_of_old_per_min(CB.act(d["t"]) - CB.act(prev))
            post["aujourd'hui"].append((d["t"] + shift, d["old"], g, 1.0))
            prev = d["t"]
    out = {}
    cs, iu = ns["ev"].get("CinematicStart"), ns["idle_until"]
    for k in ("aujourd'hui", "A", "A'"):
        pays15, pays60, none15 = [], [], 0
        for t, _pid, price, g in ns_rows:
            if g > 0:
                pays15.append(price / g)
            else:
                none15 += 1
        times = [t for t, *_ in ns_rows]
        for t, price, g, sp in post[k]:
            if t > 60:
                continue
            if t <= 15:
                times.append(t)
            if g > 0:
                (pays15 if t <= 15 else pays60).append(price / g / sp)
            elif t <= 15:
                none15 += 1
        times = sorted(x for x in times if x <= 15)
        gaps_s = []
        for a, b in zip(times, times[1:]):
            a_s, b_s = a * 60, b * 60
            if cs is not None and a_s <= cs < b_s:      # cinématique et carrousel retirés
                gaps_s.append(max(0.0, b_s - iu))
            else:
                gaps_s.append(b_s - a_s)
        gaps_s.append(max(0.0, 15 * 60 - times[-1] * 60))
        n15 = len(times)
        out[k] = dict(first=first[2] / first[3], first_id=first[1], pay15_med=median(pays15), pay15_max=max(pays15),
                      pay60_med=median(pays60), pay60_max=max(pays60) if pays60 else float("nan"), none15=none15,
                      n15=n15, gap_med=median(gaps_s), gap_max=max(gaps_s),
                      share_in=sum(1 for x in gaps_s if x <= TARGET_GAP_S[1]) / len(gaps_s))
    return out, ns_rows


def tier_of(pl, tau):
    """Palier de A à l'heure tau (heures de la courbe B)."""
    return max([p for p, t in pl.tier_at.items() if t <= tau] or [0])


def main():
    results = []

    def chk(name, ok, detail=""):
        results.append(bool(ok))
        print(f" [{'OK' if ok else 'ÉCHEC'}] {name}" + (f" : {detail}" if detail else ""))

    _cfg, pads = OB.load()
    ns = run_newstart("tout")
    ns_half = run_newstart("moitié")
    ns_test = OB.ns_simulate(OB.ns_scenario(pads, **OB.NS_BEFORE_166))   # le jeu du test de midi (avant DEC-166)
    carnet_ns = ns["carnet"] / 60.0
    shift = carnet_ns - CB.CARNET_MIN          # DEC-166 : tout l'après-carnet démarre au carnet du nouveau début
    cur = current_curve(ns, shift)
    pl, model, hist = run_curve_a()
    warp = Warp(pl.tier_at)
    w2, jfac, jump_a3, s2 = aprime_warp(pl, shift)

    def post(t):
        return t - shift

    def a_eps(t):
        return cur[int(t)] if t < carnet_ns else eps_of_old_per_min(interp_a(pl, post(t)))

    def b_eps(t):
        return cur[int(t)] if t < carnet_ns else eps_of_old_per_min(interp_a(pl, warp.tau_of_t(post(t))))

    def a2_tau(t):
        return w2.tau_of_t(post(t))

    def a2_eps(t):
        if t < carnet_ns:
            return cur[int(t)]
        tau = a2_tau(t)
        return eps_of_old_per_min(interp_a(pl, tau)) * (jfac if tau >= pl.tier_at[3] else 1.0)

    floor_carnet = cur[int(carnet_ns)]

    def cur_eps(t):
        # Raccord des deux simulations au carnet : le compteur du jeu ne recule pas, on garde le plus grand des deux.
        return cur[int(t)] if t < carnet_ns else max(floor_carnet, act_eps(post(t)))

    # Argent gagné depuis le début (euros du jeu) : nouveau début jusqu'au carnet, puis intégrale.
    ns_cum = {}
    acc = 0
    for m, *_x, eu in ns["minutes"]:
        acc += eu
        ns_cum[m] = acc
    base_cum = ns_cum[max(k for k in ns_cum if k <= int(carnet_ns))]

    def cum(fn, t):
        if t <= carnet_ns:
            return ns_cum.get(int(t), 0)
        n = 400
        h = (t - carnet_ns) / n
        return base_cum + sum(fn(carnet_ns + (i + 0.5) * h) * 60 * h for i in range(n))

    marks = (2, 5, 10, 15, 20, 30, 45, 60)
    print("=== Courbe des euros par seconde, joueur moyen (sert au guichet) ===")
    print(f" nouveau début : Léa {OB.mmss(ns['ev']['HireTickets'])}, carnet {OB.mmss(ns['carnet'])} (DEC-166 ; "
          f"l'après-carnet démarre au carnet : heures de la courbe B décalées de {shift:+.2f} min) ; B : vitesses "
          f"{EXPRESS_SPEED} (paliers de A)")
    print(f" A' : A jusqu'à {APRIME_FROM:g} min ; fin du palier 2 x{s2:.2f} plus vite ; palier 3 à "
          f"{mmss(w2.t_of_tau(pl.tier_at[3]) + shift)} (A : {mmss(pl.tier_at[3] + shift)}) ; saut du palier 3 "
          f"x{jump_a3:.2f} -> x{jump_a3 * jfac:.2f} (renommée x{jfac:.3f} en plus, prix des paliers 3+ x{jfac:.3f}) ; "
          f"palier 3 x{APRIME_SPEED3:g} plus court ; palier 4 à {mmss(w2.t_of_tau(pl.tier_at[4]) + shift)} "
          f"(A : {mmss(pl.tier_at[4] + shift)})")
    print(f" {'temps':>6} | {'actuelle €/s':>12} | {'A €/s':>9} | {'A_ €/s':>9} | {'B €/s':>9} | {'gagné actuelle':>14} | "
          f"{'gagné A':>9} | {'gagné A_':>9} | {'gagné B':>9} | palier A / A_ / B")
    for m in marks:
        on = m >= carnet_ns
        ta = tier_of(pl, post(m)) if on else 0
        t2 = tier_of(pl, a2_tau(m)) if on else 0
        tb = tier_of(pl, warp.tau_of_t(post(m))) if on else 0
        print(f" {m:>4} min | {fmt_eur(cur_eps(m)):>12} | {fmt_eur(a_eps(m)):>9} | {fmt_eur(a2_eps(m)):>9} | "
              f"{fmt_eur(b_eps(m)):>9} | {fmt_eur(cum(cur_eps, m)):>14} | {fmt_eur(cum(a_eps, m)):>9} | "
              f"{fmt_eur(cum(a2_eps, m)):>9} | {fmt_eur(cum(b_eps, m)):>9} | {ta} / {t2} / {tb}")
    print(" (jusqu'au carnet : moyenne de la minute écoulée, recette des clients, primes et Fête non comptées ; ensuite : "
          "recette de la station ; A_ = A')")
    for h in (2, 3, 6, 10, 29):
        print(f"   {h:>2} h : A {fmt_eur(a_eps(h * 60))} €/s ; A' {fmt_eur(a2_eps(h * 60))} €/s ; "
              f"B {fmt_eur(b_eps(h * 60))} €/s")
    print(" Sauts de palier avant 60 min (x = recette juste après / juste avant le grand achat ; palier 1 = carnet, "
          "comparé à la dernière minute du nouveau début) :")
    jumps = {}
    for name, tmap, jf in (("A", lambda tau: tau + shift, lambda tau: 1.0),
                           ("A'", lambda tau: w2.t_of_tau(tau) + shift,
                            lambda tau: jfac if tau >= pl.tier_at[3] else 1.0)):
        jumps[name] = []
        for p in sorted(pl.tier_at):
            t_real = tmap(pl.tier_at[p])
            if p >= 1 and t_real <= T_END_MIN:
                lo, hi = pl.tier_at[p] - SAMPLE_STEP, pl.tier_at[p] + SAMPLE_STEP
                x = (interp_a(pl, hi) * jf(hi) / (interp_a(pl, lo) * jf(lo)) if p >= 2
                     else eps_of_old_per_min(interp_a(pl, hi)) / floor_carnet)
                jumps[name].append((t_real, p, x))
        print(f"   {name:<2} : " + " ; ".join(f"palier {p} à {mmss(t)} x{x:.2f}" for t, p, x in jumps[name]))

    # Achats et attentes.
    cur_buys = [t / 60.0 for t, *_ in ns["log"] if t <= ns["carnet"]]
    cur_after = [t + shift for t in current_buys_after_carnet()]
    a_raw = [t for t, *_ in pl.buys]
    a_buys = [t + shift for t in a_raw]
    b_buys = [warp.t_of_tau(t) + shift for t in a_raw]
    a2_buys = [w2.t_of_tau(t) + shift for t in a_raw]
    ns_waits = max(OB.ns_waits_open(ns, end=ns["carnet"], upto=ns["carnet"]))
    g = {
        "actuelle": (gaps(cur_buys + cur_after, carnet_ns, 15), gaps(cur_after, 15, 60)),
        "A": (gaps(cur_buys + a_buys, carnet_ns, 15), gaps(a_buys, 15, 60)),
        "A'": (gaps(cur_buys + a2_buys, carnet_ns, 15), gaps(a2_buys, 15, 60)),
        "B": (gaps(cur_buys + b_buys, carnet_ns, 15), gaps(b_buys, 15, 60)),
    }
    n_1560 = {k: sum(1 for t in v if 15 <= t < 60) for k, v in
              (("actuelle", cur_after), ("A", a_buys), ("A'", a2_buys), ("B", b_buys))}
    print("\n=== Achats (joueur moyen) ===")
    print(f" 0 au carnet (nouveau début, les 4 courbes) : plus longue attente {ns_waits[0]} s (à {OB.mmss(ns_waits[1])})")
    for k, (g1, g2) in g.items():
        print(f" {k:<8} : carnet -> 15 min plus longue attente {g1 * 60:.0f} s ; 15-60 min : {n_1560[k]} achats "
              f"({n_1560[k] / 45 * 60:.0f}/h, un toutes les {45 * 60 / max(1, n_1560[k]):.0f} s), plus longue attente "
              f"{g2 * 60:.0f} s")
    end_express = warp.t_of_tau(pl.tier_at[max(EXPRESS_SPEED) + 1]) + shift
    before = [t for t in b_buys if end_express - 15 <= t < end_express]
    after = [t for t in b_buys if end_express <= t < end_express + 15]
    print(f" B : fin des paliers express à {mmss(end_express)} (palier 4) ; achats/h 15 min avant {len(before) * 4}, "
          f"15 min après {len(after) * 4} (information)")
    print(f" B : avance finale sur A {warp.advance():.0f} min ; palier 4 à {mmss(end_express)} (A : "
          f"{mmss(pl.tier_at[4] + shift)}) ; contenu du lancement fini à "
          f"{(pl.finished - warp.advance() + shift) / 60:.1f} h (A : {(pl.finished + shift) / 60:.1f} h)")
    print(f" A' : avance finale sur A {w2.advance():.0f} min ; contenu du lancement fini à "
          f"{(pl.finished - w2.advance() + shift) / 60:.1f} h")

    # Repères de l'audit des débuts (DEC-163) : information, aucun seuil (cibles du créateur à trancher).
    base_items = [d for d in CB.base_schedule()[0] if d["t"] >= CB.CARNET_MIN]
    aud, ns_rows = targets_audit(ns, pl, w2, shift, base_items)
    print(f"\n=== Repères de l'audit des débuts (DEC-163) : remboursement ~{TARGET_PAYBACK_S} s (1er achat "
          f"{TARGET_FIRST_S} s) ; un achat toutes les {TARGET_GAP_S[0]} à {TARGET_GAP_S[1]} s de 0 à 15 min ===")
    print(f" {'courbe':<12} | {'1er achat':>14} | {'rembours. 0-15 min':>24} | {'15-60 min':>18} | "
          f"{'achats 0-15':>11} | {'écart 0-15 min médian / pire':>28} | {'écarts <= 40 s':>14}")
    for k, v in aud.items():
        print(f" {k:<12} | {v['first']:>5.0f} s ({v['first_id']}) | méd. {v['pay15_med']:>4.0f} s, pire "
              f"{v['pay15_max'] / 60:>5.1f} min | méd. {v['pay60_med']:>4.0f} s, pire {v['pay60_max'] / 60:>4.1f} min | "
              f"{v['n15']:>4} ({v['none15']} sans €/s) | {v['gap_med']:>10.0f} s / {v['gap_max']:>4.0f} s | "
              f"{v['share_in'] * 100:>12.0f} %")
    fam_pay = {}
    for t, price, gain, fam in pl.gains:
        if 15 <= t + shift <= 60 and gain > 0:
            fam_pay.setdefault("niveaux sans fin" if fam == "sansfin" else "objets uniques", []).append(
                price / eps_of_old_per_min(gain))
    jumps_pay = [price / eps_of_old_per_min(gain) for t, price, gain, _f in pl.gains
                 if any(abs(t - tt) < 1e-9 for p_, tt in pl.tier_at.items() if p_ >= 2) and gain > 0]
    print(" A, 15-60 min, remboursement médian par famille : " + " ; ".join(
        f"{k} {median(v):.0f} s ({len(v)} achats)" for k, v in fam_pay.items())
        + " ; grands achats des paliers : " + ", ".join(f"{x:.0f} s" for x in jumps_pay))
    slow = sorted(((price / g if g > 0 else math.inf), t, pid, price) for t, pid, price, g in ns_rows)[::-1][:5]
    print(" Achats du début les plus longs à rembourser (coup de pouce compris) : " + " ; ".join(
        f"{pid} {price} € à {mmss(t)} : " + (f"{p / 60:.1f} min" if p < math.inf else "sans €/s") for p, t, pid, price in slow))

    print("\n=== Contrôles ===")
    # E1. Repères du créateur : le jeu tel qu'il était au test de midi (avant DEC-166, sans décalage).
    cur_t = current_curve(ns_test, 0.0)
    floor_t = cur_t[int(CB.CARNET_MIN)]

    def cur_test(t):
        return cur_t[int(t)] if t < CB.CARNET_MIN else max(floor_t, act_eps(t))

    c15, c18 = cur_test(15 - CREATOR_LAG_MIN), cur_test(18 - CREATOR_LAG_MIN)
    chk("E1. courbe du test de midi (avant DEC-166) décalée de 1,5 min : ~278 €/s vers 15 min (±25 %), 420 à 600 €/s "
        "vers 18 min", 0.75 * 278 <= c15 <= 1.25 * 278 and 420 <= c18 <= 600,
        f"{c15:.0f} €/s à 15 min ; {c18:.0f} €/s à 18 min (moyen sans décalage : {cur_test(15):.0f} et "
        f"{cur_test(18):.0f})")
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
    for k, fn in (("A", a_eps), ("B", b_eps), ("A'", a2_eps)):
        mono = all(fn(m + 1) >= fn(m) * 0.999 for m in range(int(carnet_ns) + 1, T_END_MIN))
        chk(f"E4. {k} monte vraiment plus fort que l'actuelle : ×3 au moins à 30 min, ×10 au moins à 60 min ; jamais en "
            "baisse d'une minute à l'autre après le carnet", fn(30) >= 3 * cur_eps(30) and fn(60) >= 10 * cur_eps(60)
            and mono, f"30 min ×{fn(30) / cur_eps(30):.1f} ; 60 min ×{fn(60) / cur_eps(60):.1f} ; monotone {mono}")
    # E5. 2^53.
    ov_a = CB.A.overflow_time("B")
    ov_b = ov_a - warp.advance() + shift
    fin_b = (pl.finished - warp.advance() + shift) / 60
    wallet35_b = max(v[3] for k, v in pl.per_min.items() if k <= 35 * 60)  # A jusqu'à 35 h (B : même plafond)
    chk(f"E5. 2^53 : B garde le seuil de economy_accel_sim au-dessus de {OVERFLOW_MIN_H} h ; contenu du lancement du "
        "central fini entre 27 et 31 h ; solde max (A, 35 h) <= 50 % de MaxCents",
        ov_b >= OVERFLOW_MIN_H * 60 and 27 <= fin_b <= 31 and wallet35_b <= MAX_CENTS_NEW / 2,
        f"seuil A {(ov_a + shift) / 60:.1f} h, B {ov_b / 60:.1f} h ; fin B {fin_b:.1f} h (A "
        f"{(pl.finished + shift) / 60:.1f} h) ; solde max {fmt_eur(wallet35_b)} € ({wallet35_b / MAX_CENTS_NEW * 100:.0f} %)")
    # E6. B jouable.
    chk("E6. B jouable : au plus 1 achat toutes les 5 s en moyenne sur 15-60 min", n_1560["B"] <= 45 * 60 / 5,
        f"un toutes les {45 * 60 / max(1, n_1560['B']):.1f} s")
    # E7. A' (demande du créateur, 2026-12-12 après DEC-166).
    qs = [carnet_ns + 0.25 * i for i in range(int((APRIME_FROM - carnet_ns) / 0.25) + 1)]
    same = all(abs(a2_eps(t) / a_eps(t) - 1) < 1e-9 for t in qs if a_eps(t) > 0)
    t3 = w2.t_of_tau(pl.tier_at[3]) + shift
    jump2 = jump_a3 * jfac
    ge = all(a2_eps(30 + 0.25 * i) >= a_eps(30 + 0.25 * i) * 0.999 for i in range(121))
    slope2, slope_a = a2_eps(60) / a2_eps(30), a_eps(60) / a_eps(30)
    chk("E7a. A' = A jusqu'à 30 min ; saut d'au moins x1,9 au palier 3, entre 40 et 46 min ; A' >= A de 30 à 60 min et "
        "monte plus que A de 30 à 60 min",
        same and jump2 >= 1.9 and 40 <= t3 <= 46 and ge and slope2 > slope_a,
        f"identique {same} ; palier 3 à {mmss(t3)} x{jump2:.2f} ; 30 -> 60 min : A' x{slope2:.1f}, A x{slope_a:.1f}")
    g1, g2 = g["A'"]
    per_buy2 = 45 * 60 / max(1, n_1560["A'"])
    chk("E7b. A' : de 15 à 60 min, jamais plus de 70 s sans achat (carnet -> 15 min : 60 s) ; au plus 1 achat toutes les "
        "5 s en moyenne", g1 * 60 <= 60 + 1e-6 and g2 * 60 <= 70 + 1e-6 and n_1560["A'"] <= 45 * 60 / 5,
        f"carnet-15 min {g1 * 60:.0f} s ; 15-60 min {g2 * 60:.0f} s ; un achat toutes les {per_buy2:.1f} s")
    adv2 = w2.advance()
    curve_b = CB.A.CURVES["B"]
    tt = 0.0
    while tt < 200 * 60 and jfac * curve_b(tt + adv2) * 10 * 100 < CB.A.INT_EXACT:
        tt += 1.0
    ov2 = tt + shift
    fin2 = (pl.finished - adv2 + shift) / 60
    wallet35_2 = wallet35_b * jfac * curve_b(35 * 60 + adv2) / curve_b(35 * 60)
    chk(f"E7c. A' : seuil 2^53 au-dessus de {OVERFLOW_MIN_H} h ; contenu du lancement fini entre 27 et 31 h ; solde max "
        "(35 h) <= 50 % de MaxCents",
        ov2 >= OVERFLOW_MIN_H * 60 and 27 <= fin2 <= 31 and wallet35_2 <= MAX_CENTS_NEW / 2,
        f"seuil {ov2 / 60:.1f} h (A {(ov_a + shift) / 60:.1f} h) ; fin {fin2:.1f} h ; solde max {fmt_eur(wallet35_2)} € "
        f"({wallet35_2 / MAX_CENTS_NEW * 100:.0f} %, estimé : A x{jfac:.2f} x avance)")
    print(f"\n A' en chiffres (€/s) : 30 min {fmt_eur(a2_eps(30))} (A {fmt_eur(a_eps(30))}) ; 45 min {fmt_eur(a2_eps(45))} "
          f"(A {fmt_eur(a_eps(45))}) ; 60 min {fmt_eur(a2_eps(60))} (A {fmt_eur(a_eps(60))}) ; gagné à 60 min "
          f"{fmt_eur(cum(a2_eps, 60))} € (A {fmt_eur(cum(a_eps, 60))} €)")

    if VERBOSE:
        print("\n min | actuelle €/s |     A €/s |    A' €/s |     B €/s")
        for m in range(0, T_END_MIN + 1):
            print(f" {m:>3} | {fmt_eur(cur_eps(m)):>12} | {fmt_eur(a_eps(m)):>9} | {fmt_eur(a2_eps(m)):>9} | "
                  f"{fmt_eur(b_eps(m)):>9}")
    if PNG:
        draw_png(cur_eps, a_eps, a2_eps, ns, jumps)
        print(f"\n Graphique écrit : {os.path.relpath(PNG_OUT, ROOT)}")

    ok = all(results)
    print(f"\nRésultat : {'TOUS LES CONTRÔLES PASSENT' if ok else 'AU MOINS UN CONTRÔLE ÉCHOUE'} "
          f"({sum(results)} sur {len(results)})")
    return 0 if ok else 1


# ---------------------------------------------------------------------------
# 5. Graphique (Pillow, seulement avec --png) : aujourd'hui, A et A' (B : tableaux seulement).
# ---------------------------------------------------------------------------
def draw_png(cur_eps, a_eps, a2_eps, ns, jumps):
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

    f_title, f_lab, f_tick, f_leg, f_small = font(40, True), font(28), font(24), font(26), font(21, True)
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
    t_split = ns["carnet"] / 60.0
    xc = X(t_split)
    for y0 in range(T_, H - B_, 18):
        d.line([(xc, y0), (xc, min(y0 + 9, H - B_))], fill=(150, 150, 160), width=2)
    d.text((xc + 8, H - B_ - 36), "carnet", font=f_tick, fill=(110, 110, 120))

    series = (("Aujourd'hui", cur_eps, (200, 70, 60)), ("A (validée, branchée demain)", a_eps, (40, 120, 70)),
              ("A' (proposition : sauts plus nets)", a2_eps, (120, 60, 170)))
    step = 0.02   # pas fin : un saut de palier se dessine presque vertical
    n0, n1 = int(t_split / step), int(T_END_MIN / step)
    for i, (_name, fn, col) in enumerate((series[2], series[0], series[1])):
        pts = [(X(k * step), Y(fn(k * step))) for k in range(n0, n1 + 1)]
        d.line(pts, fill=col, width=7 if i == 0 else 4, joint="curve")   # A par-dessus A' : visibles jusqu'à 30 min
    common = [(X(k * step), Y(cur_eps(k * step))) for k in range(int(1 / step), n0 + 1)]
    d.line(common, fill=(70, 70, 80), width=6, joint="curve")
    d.text((X(0.8), Y(3000)), f"jusqu'au carnet ({OB.mmss(ns['carnet'])}) :", font=f_tick, fill=(70, 70, 80))
    d.text((X(0.8), Y(3000) + 28), "identiques pour les 3", font=f_tick, fill=(70, 70, 80))
    # Sauts de palier (grands achats) : étiquette « palier p ×saut » à gauche du saut (A en dessous, A' au-dessus).
    for key, fn, col, below in (("A", a_eps, (40, 120, 70), True), ("A'", a2_eps, (120, 60, 170), False)):
        for t, p, x_ in jumps[key]:
            if t > T_END_MIN or (p == 1 and key == "A"):
                continue
            lab = (f"carnet = palier 1 ×{x_:.1f}" if p == 1 else f"palier {p} ×{x_:.1f}").replace(".", ",")
            tw = d.textlength(lab, font=f_small)
            y0 = Y(fn(t - 0.1))
            tx = max(L_ + 8, X(t) - tw - 18)
            ty = y0 + 14 if below else Y(fn(t + 0.1)) - 40
            d.rounded_rectangle([tx - 6, ty - 2, tx + tw + 6, ty + 28], radius=6, fill=col)
            d.text((tx, ty), lab, font=f_small, fill=(255, 255, 255))
    # Repères chiffrés (30, 45, 60 min).
    for i, (_name, fn, col) in enumerate(series):
        for t in (30, 45, 60):
            x, y = X(t), Y(fn(t))
            d.ellipse([x - 8, y - 8, x + 8, y + 8], fill=col)
            lab = fmt_eur(fn(t)) + " €/s"
            tw = d.textlength(lab, font=f_tick)
            tx = x - tw - 14 if t == 60 else x + 12
            ty = y + 10 if i == 1 else y - 44
            d.rounded_rectangle([tx - 6, ty - 2, tx + tw + 6, ty + 32], radius=6, fill=(255, 255, 255), outline=col,
                                width=2)
            d.text((tx, ty), lab, font=f_tick, fill=col)
    # Légende.
    lx, ly = L_ + 30, T_ + 20
    d.rectangle([lx - 15, ly - 10, lx + 600, ly + 150], fill=(255, 255, 255), outline=(190, 190, 195))
    for i, (name, _fn, col) in enumerate(series):
        y = ly + 10 + 44 * i
        d.line([(lx, y + 16), (lx + 60, y + 16)], fill=col, width=8)
        d.text((lx + 75, y), name, font=f_leg, fill=(40, 40, 50))
    note = ("Joueur moyen qui sert au guichet ; primes, Fête x2 et boosts non comptés. Étiquettes : grands achats "
            "(paliers) et leur saut.")
    d.text((L_, H - 50), note, font=f_tick, fill=(110, 110, 120))
    img.save(PNG_OUT, optimize=True)


if __name__ == "__main__":
    sys.exit(main())
