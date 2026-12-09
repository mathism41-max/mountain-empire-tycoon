"""« Argent qui accélère » : simulateur de la courbe de revenu recommandée (étape 1, 2026-12-09).

Propriétaire : game-economy-designer. Référence : docs/design/ARGENT_QUI_ACCELERE.md.
Usage : py -3 -I -X utf8 tools/validation/economy_accel_sim.py [-v] [--svg]
  -v     : détails (repères des 4 courbes, achats par profil, table de migration complète)
  --svg  : réécrit docs/design/ARGENT_QUI_ACCELERE_courbe.svg (graphique, sans matplotlib)
Python 3 standard, déterministe, LECTURE SEULE (aucune Config lue ni modifiée : étape 1, proposition).

Courbes comparées (revenu des clients du joueur central, € par minute, sans primes ni boosts) :
  ACTUELLE : table v4 de 0 à 25 min, puis 393 € × (t / 25)^0,9 (courbe validée, economy_upgrades_sim.income).
  A  exponentielle pure : départ de B jusqu'à 10 min, puis 300 € × 2^((t − 10) / 28,5).
  B  paliers de renommée (RECOMMANDÉE) : 11 paliers d'ici 29 h (fin du contenu du lancement : liste v3 des achats
     d'après-chalet, chalets 2 et 3 jusqu'à ≈ 21 h puis 9 exceptions jusqu'à ≈ 29 h) ; dans un palier, croissance
     exponentielle ; au passage d'un palier, un saut ×1,5 à ×1,67 (nouvelle clientèle). Après 29 h : une saison de mise
     à jour = 6 h, ×1,5 puis ×1,6.
  C  accélération continue (log-quadratique) : log10 R = a + b·x + c·x², x = log10(t en min), calée sur
     (1 min ; 8 €), (1 h ; 25 000 €), (20 h ; 12 Md€).

Modèle de rythme (le même pour les 3 formes) : 3 familles d'achats rédigées sur la courbe du joueur central ;
le prix d'un achat = part de la famille × recettes gagnées depuis l'achat précédent de la famille (le joueur central
achète donc à l'heure prévue). Petits achats (améliorations sans fin) 45 %, étapes (bâtiments, étapes de chantier)
35 %, grands moments (passage de palier, exceptions) 15 % ; 5 % libres (décor, primes). Profils : prudent = joueur
central ralenti (temps × 0,75), rapide = accéléré (temps × 1,25) : dans une économie qui se compose, l'efficacité
change la vitesse de progression.

Contrôles (sortie « TOUS LES CONTRÔLES PASSENT » attendue) : voir la fonction checks().
"""
from __future__ import annotations

import math
import os
import sys

VERBOSE = "-v" in sys.argv
WRITE_SVG = "--svg" in sys.argv
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))

# ---------------------------------------------------------------------------
# 0. Constantes techniques (Luau : nombres en double précision ; entiers exacts jusqu'à 2^53).
# ---------------------------------------------------------------------------
INT_EXACT = 2 ** 53                      # 9 007 199 254 740 992 centimes ≈ 90 000 Md€
MAX_CENTS_NOW = 1e14                     # Limits.MaxCents actuel (1 000 Md€)
MAX_CENTS_NEW = 9e15                     # proposé : juste sous 2^53
MAX_OFFLINE_REF_NOW = 1_500_000          # Limits.MaxOfflineRefCents actuel (15 000 €/min)
SCHEMA_MAX_QUEST_COUNT_NOW = 9_999_999_999
LARGE_CREDIT_NOW = 30_000                # Economy.Guards.LargeCreditCents (300 €)
EARN_FLOOR = 700.0                       # € par fenêtre de 60 s (seuil fixe de la phase 3)

DT = 0.05                                # pas d'intégration (minutes)
T_END = 29 * 60                          # fin du contenu du lancement (liste v3 des 61 achats d'après-chalet : 29 h 08)
T_MAX = 40 * 60                          # horizon de calcul

# Table v4 de l'étude (0-25 min), copiée de skilltree_xp_sim.V4_EUR (exécutée le 2026-12-07).
V4_EUR = [6.50, 26.00, 26.00, 33.25, 40.50, 41.10, 50.85, 75.50, 76.82, 87.64, 113.68, 113.68, 129.92,
          163.44, 214.80, 225.20, 253.13, 266.69, 327.02, 339.26, 362.77, 374.64, 380.20, 376.04, 393.08]
V4_SERVED = [1, 4, 4, 5, 6, 6, 7, 10, 10, 11, 14, 14, 16, 20, 24, 24, 24, 25, 30, 30, 31, 31, 31, 30, 31]

# ---------------------------------------------------------------------------
# 1. Les courbes.
# ---------------------------------------------------------------------------
# Paliers de renommée de B : (début min, nom, revenu au début €/min (après le saut), revenu à la fin avant le saut).
PALIERS = [
    (0, "Vestiges d'Émile", 6.5, 200.0),
    (10, "Station réparée", 300.0, 2_000.0),
    (30, "Station du village", 3_000.0, 15_000.0),
    (60, "Station locale", 25_000.0, 120_000.0),
    (120, "Station régionale", 200_000.0, 1_000_000.0),
    (210, "Station réputée", 1_500_000.0, 6_000_000.0),
    (300, "Station nationale", 10_000_000.0, 40_000_000.0),
    (420, "Grande station", 60_000_000.0, 300_000_000.0),
    (600, "Station internationale", 500_000_000.0, 3_000_000_000.0),       # refuge de la forêt, lac gelé en chantier
    (960, "Station de légende", 4_500_000_000.0, 12_000_000_000.0),        # salon des 3 chalets, styles
    (1260, "Maître de la vallée", 18_000_000_000.0, 36_000_000_000.0),     # 9 exceptions, cinématique de fin
]
SEASON_MIN, SEASON_JUMP, SEASON_GROWTH = 360, 1.5, 1.6   # après 29 h (mises à jour) : une saison = 6 h, ×2,4 en tout


def paliers_ext():
    """Paliers de B prolongés par les saisons jusqu'à T_MAX."""
    out = list(PALIERS)
    start, end_val, n = T_END, PALIERS[-1][3], 1
    while start < 200 * 60 + SEASON_MIN:
        s = end_val * SEASON_JUMP
        out.append((start, f"Saison {n}", s, s * SEASON_GROWTH))
        start, end_val, n = start + SEASON_MIN, s * SEASON_GROWTH, n + 1
    return out


PAL_EXT = paliers_ext()


def palier_index(t):
    i = 0
    for k, p in enumerate(PAL_EXT):
        if t >= p[0]:
            i = k
    return i


def r_current(t):
    if t < 25:
        return V4_EUR[int(t)]
    return 393.0 * (t / 25.0) ** 0.9


def r_b(t):
    i = palier_index(t)
    t0, _, s, e = PAL_EXT[i]
    t1 = PAL_EXT[i + 1][0]
    return s * (e / s) ** ((t - t0) / (t1 - t0))


A_T = 28.5


def r_a(t):
    if t < 10:
        return r_b(t)
    return 300.0 * 2.0 ** ((t - 10.0) / A_T)


def _fit_c():
    pts = [(1.0, 8.0), (60.0, 25_000.0), (1200.0, 12e9)]
    a = math.log10(pts[0][1])
    x1, y1 = math.log10(pts[1][0]), math.log10(pts[1][1]) - a
    x2, y2 = math.log10(pts[2][0]), math.log10(pts[2][1]) - a
    c = (y2 / x2 - y1 / x1) / (x2 - x1)
    b = y1 / x1 - c * x1
    return a, b, c


C_A, C_B, C_C = _fit_c()


def r_c(t):
    if t < 1:
        return 6.5 + 1.5 * t
    x = math.log10(t)
    return 10 ** (C_A + C_B * x + C_C * x * x)


CURVES = {"ACTUELLE": r_current, "A": r_a, "B": r_b, "C": r_c}
NAMES = {"ACTUELLE": "actuelle 393 × (t/25)^0,9", "A": "A exponentielle pure", "B": "B paliers de renommée",
         "C": "C accélération continue"}


def cumul_table(r, t_max=T_MAX):
    """Recettes cumulées C[i] = ∫0^(i·DT) r (méthode des rectangles au milieu)."""
    n = int(t_max / DT) + 1
    out = [0.0] * n
    acc = 0.0
    for i in range(1, n):
        acc += r((i - 0.5) * DT) * DT
        out[i] = acc
    return out


CUM = {k: cumul_table(f) for k, f in CURVES.items()}


def cum_at(key, t):
    tab = CUM[key]
    i = min(len(tab) - 1, max(0, int(round(t / DT))))
    return tab[i]


# ---------------------------------------------------------------------------
# 2. Affichage des grands nombres (spécification pour ui-ux et le Lead : Format.Money court).
# ---------------------------------------------------------------------------
SUFFIX_FR = [(1e12, "Bn"), (1e9, "Md"), (1e6, "M")]
SUFFIX_EN = [(1e12, "T"), (1e9, "B"), (1e6, "M")]


def group(n):
    s = f"{n:,}".replace(",", " ")
    return s


def money_short(cents, lang="fr"):
    """< 1 000 € : euros et centimes ; < 1 M€ : euros entiers groupés ; au-delà : 3 chiffres significatifs + suffixe.
    Jamais de notation « e+12 ». Arrondi vers le bas (on n'affiche jamais plus que ce que le joueur a)."""
    if cents != cents or cents in (math.inf, -math.inf):
        return "? €"
    c = int(cents)
    neg = c < 0
    c = abs(c)
    eur = c / 100
    sign = "-" if neg else ""
    if eur < 1000:
        whole, rest = divmod(c, 100)
        sep = "," if lang == "fr" else "."
        return f"{sign}{whole}{sep}{rest:02d} €" if lang == "fr" else f"{sign}€{whole}{sep}{rest:02d}"
    if eur < 1e6:
        g = group(c // 100) if lang == "fr" else f"{c // 100:,}"
        return f"{sign}{g} €" if lang == "fr" else f"{sign}€{g}"
    for base, suf in (SUFFIX_FR if lang == "fr" else SUFFIX_EN):
        if eur >= base:
            v = eur / base
            dec = 2 if v < 10 else (1 if v < 100 else 0)
            v = math.floor(v * 10 ** dec) / 10 ** dec
            txt = f"{v:.{dec}f}" if v < 1000 else group(int(v))
            if lang == "fr":
                return f"{sign}{txt.replace('.', ',')} {suf} €"
            return f"{sign}€{txt}{suf}"
    return f"{sign}{eur} €"


# ---------------------------------------------------------------------------
# 3. Rythme des achats (modèle commun aux 3 formes).
# ---------------------------------------------------------------------------
FAMILIES = {
    # nom : (part des recettes, intervalle visé en minutes selon le temps de jeu central)
    "petit": (0.45, [(30, 1.0), (120, 1.5), (420, 2.0), (10 ** 9, 2.5)]),
    "etape": (0.35, [(60, 6.0), (300, 10.0), (10 ** 9, 12.0)]),
}
GRAND_SHARE = 0.15                          # grands moments : à chaque passage de palier de B + toutes les 45 min


def interval(spec, t):
    for limit, d in spec:
        if t < limit:
            return d
    return spec[-1][1]


def grand_times():
    ts = set(p[0] for p in PALIERS if p[0] > 0)
    t = 45
    while t <= T_END:
        if all(abs(t - x) > 15 for x in ts):
            ts.add(t)
        t += 45
    ts.add(T_END)
    return sorted(x for x in ts if x <= T_END)


def catalogue(key):
    """Liste (heure visée, famille, prix en centimes) rédigée sur la courbe centrale `key` jusqu'à T_END."""
    items = []
    for fam, (share, spec) in FAMILIES.items():
        prev, t = 0.0, interval(spec, 0.0)
        while t <= T_END + 1e-9:
            price = share * (cum_at(key, t) - cum_at(key, prev))
            items.append((t, fam, max(1, int(price * 100))))
            prev, t = t, t + interval(spec, t)
    prev = 0.0
    for t in grand_times():
        price = GRAND_SHARE * (cum_at(key, t) - cum_at(key, prev))
        items.append((t, "grand", max(1, int(price * 100))))
        prev = t
    items.sort()
    return items


SHARES = {"petit": 0.45, "etape": 0.35, "grand": GRAND_SHARE}


def simulate(key, speed, t_stop=T_END):
    """Joueur au profil `speed` (temps × speed) sur la courbe `key`, catalogue rédigé pour le central.
    Porte-monnaie séparés par famille ; chaque famille achète dans l'ordre dès qu'elle peut.
    Retour : liste des heures d'achat, soldes échantillonnés {t: solde €}."""
    r = CURVES[key]
    cat = catalogue(key)
    queues = {f: [p for (_, fam, p) in cat if fam == f] for f in SHARES}
    wallet = {f: 0.0 for f in SHARES}
    buys = []
    balance = []
    n = int(t_stop / DT)
    for i in range(1, n + 1):
        t = i * DT
        # Progression plafonnée à la fin du contenu : sans achat nouveau, la recette ne monte plus.
        inc = r(min(speed * (t - DT / 2), T_END - DT)) * DT * 100        # centimes gagnés pendant ce pas
        for f, s in SHARES.items():
            wallet[f] += s * inc
            q = queues[f]
            while q and wallet[f] + 1e-6 >= q[0]:
                wallet[f] -= q.pop(0)
                buys.append((t, f))
        balance.append(sum(wallet.values()) / 100)
    samples = {}
    for m in (1, 10, 30, 60, 120, 240, 420, 600, 1200, 1740):
        a, b = max(0, int((m - max(1.0, 0.1 * m)) / DT)), min(len(balance), int(m / DT))
        samples[m] = sum(balance[a:b]) / max(1, b - a)       # solde moyen sur les 10 % de temps avant m
    left = sum(len(q) for q in queues.values())
    return buys, samples, left


WINDOWS = [(0, 10), (10, 60), (60, 120), (120, 240), (240, 420), (420, 600), (600, 1200), (1200, 1740)]


def rhythm(buys, t_stop=T_END):
    times = sorted(t for t, _ in buys)
    res = []
    for a, b in WINDOWS:
        inside = [t for t in times if a <= t < b]
        per_h = len(inside) / ((b - a) / 60)
        pts = [a] + inside + [b] if b <= t_stop else [a] + inside
        gap = max((y - x for x, y in zip(pts, pts[1:])), default=b - a)
        res.append((a, b, len(inside), per_h, gap))
    return res


# ---------------------------------------------------------------------------
# 4. Mesures annexes.
# ---------------------------------------------------------------------------
def fmt_t(m):
    if m < 60:
        return f"{int(m)} min" if abs(m - round(m)) < 1e-9 else f"{m:.1f} min"
    h, mm = divmod(int(round(m)), 60)
    return f"{h} h {mm:02d}" if mm else f"{h} h"


def time_to_x(r, t, factor, step=0.25, limit=T_MAX * 3):
    base = r(t)
    u = t
    while u < limit:
        u += step
        if r(u) >= factor * base:
            return u - t
    return math.inf


def boost_gain(key, t, mult, minutes):
    """Argent en plus (en minutes de recettes à t) et temps de jeu gagné (minutes) pour un boost ×mult."""
    r = CURVES[key]
    extra = (mult - 1) * sum(r(t + (j + 0.5) * 0.1) * 0.1 for j in range(int(minutes / 0.1)))
    target = cum_at(key, t + minutes) + extra
    u = t + minutes
    while cum_at(key, u) < target and u < T_MAX:
        u += DT
    return extra / r(t), u - (t + minutes)


def first_time(key, threshold, cumul=False):
    tab = CUM[key]
    for i in range(len(tab)):
        t = i * DT
        v = tab[i] if cumul else CURVES[key](t)
        if v >= threshold:
            return t
    return math.inf


def overflow_time(key, minutes_of_income=10):
    """Premier instant où un prix de `minutes_of_income` min de recettes dépasse 2^53 centimes."""
    t = 0.0
    while t < 200 * 60:
        if CURVES[key](t) * minutes_of_income * 100 >= INT_EXACT:
            return t
        t += 1.0
    return math.inf


# Gardes proposées. R_ref = recette théorique de la station, calculée par le serveur à partir de ce que le joueur
# possède (capacité des remontées × dépense maximale × renommée) ; modélisée ici par CAP_MARGIN × R(τ), τ = progression
# du joueur (le serveur ne lit jamais l'horloge de jeu). Variante de secours : R_ref = fin du palier atteint × CAP_MARGIN.
TREE_A, NIGHT, RUSH, BOOST_MAX = 1.45, 1.20, 1.20, 5.0
PRIMES_MIN = 4.0           # toutes les primes de la même minute : 4 min de R_ref (au lieu de 580 € fixes)
CAP_MARGIN = 1.5           # la recette théorique dépasse la recette réelle d'un joueur légitime


def r_ref(tau):
    return CAP_MARGIN * CURVES["B"](tau)


def r_ref_palier(tau):
    return CAP_MARGIN * PAL_EXT[palier_index(tau)][3]


def earn_seuil(ref, boost=1.0):
    """Seuil earnRate proposé (€ par 60 s) : max(700 €, 1,25 × R_ref × A × boost × Nu × H + 4 × R_ref)."""
    return max(EARN_FLOOR, 1.25 * ref * TREE_A * boost * NIGHT * RUSH + PRIMES_MIN * ref)


def large_credit(ref):
    """Un crédit unique au-delà est journalisé : max(300 €, 40 × R_ref) (hors ligne 2 h = 30 à 37,5 min de recettes)."""
    return max(LARGE_CREDIT_NOW / 100, 40.0 * ref)


def offline_ref_cap(i):
    return CAP_MARGIN * PAL_EXT[i][3]


# Décomposition illustrative du revenu de B (réponse à « d'où viennent les milliards » sous D11).
def visible(t):
    if t < 25:
        return V4_SERVED[int(t)]
    return min(230.0, 31.0 * (t / 25.0) ** 0.6)


def spend(t):
    return 6.5 if t < 1 else min(250.0, max(6.5, 10.0 * (max(t, 1) / 25.0) ** 0.83))


# Migration des sauvegardes : équivalent-temps (totalEarned actuel -> instant t de la courbe actuelle).
def t_equiv(total_earned_eur):
    tab = CUM["ACTUELLE"]
    for i in range(len(tab)):
        if tab[i] >= total_earned_eur:
            return i * DT
    return T_MAX


# ---------------------------------------------------------------------------
# 5. Graphique SVG.
# ---------------------------------------------------------------------------
def write_svg(path):
    W, H = 1100, 520
    pan = [(70, 40, 430, 400, 120, "0 à 2 h"), (580, 40, 470, 400, 1740, "0 à 29 h")]
    y_lo, y_hi = 0, 11  # log10 €/min
    colors = {"ACTUELLE": "#7a5a3a", "A": "#9aa7b0", "B": "#2f6b3a", "C": "#c08a2a"}
    widths = {"ACTUELLE": 3, "A": 1.6, "B": 3.6, "C": 1.6}
    dash = {"ACTUELLE": "", "A": "6 4", "B": "", "C": "2 3"}
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H + 60}" viewBox="0 0 {W} {H + 60}" '
           'font-family="Segoe UI, Arial, sans-serif" font-size="12">',
           f'<rect width="{W}" height="{H + 60}" fill="#f6f0e2"/>',
           '<text x="20" y="24" font-size="16" font-weight="bold" fill="#3a2a1a">Revenu des clients par minute '
           '(joueur central, échelle logarithmique) : B recommandée vs actuelle</text>']
    labels = {0: "1 €", 3: "1 k€", 6: "1 M€", 9: "1 Md€", 11: "100 Md€"}
    for (x0, y0, w, h, tmax, title) in pan:
        out.append(f'<rect x="{x0}" y="{y0}" width="{w}" height="{h}" fill="#fffaf0" stroke="#8a6a4a"/>')
        out.append(f'<text x="{x0 + w / 2}" y="{y0 + h + 34}" text-anchor="middle" fill="#3a2a1a">{title} '
                   '(temps de jeu)</text>')
        for d in range(y_lo, y_hi + 1):
            yy = y0 + h - (d - y_lo) / (y_hi - y_lo) * h
            out.append(f'<line x1="{x0}" y1="{yy:.1f}" x2="{x0 + w}" y2="{yy:.1f}" stroke="#e4d8c0"/>')
            if d in labels:
                out.append(f'<text x="{x0 - 6}" y="{yy + 4:.1f}" text-anchor="end" fill="#5a4a3a">{labels[d]}</text>')
        step = 30 if tmax == 120 else 180
        for m in range(0, tmax + 1, step):
            xx = x0 + m / tmax * w
            out.append(f'<line x1="{xx:.1f}" y1="{y0}" x2="{xx:.1f}" y2="{y0 + h}" stroke="#eee3cc"/>')
            out.append(f'<text x="{xx:.1f}" y="{y0 + h + 16}" text-anchor="middle" fill="#5a4a3a">'
                       f'{fmt_t(m) if m else "0"}</text>')
        for key in ["A", "C", "ACTUELLE", "B"]:
            pts = []
            n = 600
            for j in range(n + 1):
                t = tmax * j / n
                v = max(1.0, CURVES[key](t))
                lv = min(y_hi, math.log10(v))
                pts.append(f"{x0 + t / tmax * w:.1f},{y0 + h - (lv - y_lo) / (y_hi - y_lo) * h:.1f}")
            da = f' stroke-dasharray="{dash[key]}"' if dash[key] else ""
            out.append(f'<polyline fill="none" stroke="{colors[key]}" stroke-width="{widths[key]}"{da} '
                       f'points="{" ".join(pts)}"/>')
    lx = 80
    for key in ["B", "ACTUELLE", "C", "A"]:
        da = f' stroke-dasharray="{dash[key]}"' if dash[key] else ""
        out.append(f'<line x1="{lx}" y1="{H + 40}" x2="{lx + 30}" y2="{H + 40}" stroke="{colors[key]}" '
                   f'stroke-width="{widths[key]}"{da}/>')
        out.append(f'<text x="{lx + 36}" y="{H + 44}" fill="#3a2a1a">{NAMES[key]}</text>')
        lx += 250
    out.append("</svg>")
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("\n".join(out))


# ---------------------------------------------------------------------------
# 6. Rapport et contrôles.
# ---------------------------------------------------------------------------
MARKS = [1, 10, 30, 60, 120, 240, 420, 600, 1200, 1740]


def eur(v):
    return money_short(v * 100)


def main():
    results = []

    def check(name, ok, detail=""):
        results.append((ok, name, detail))

    print("Argent qui accélère : courbes comparées (joueur central, recettes des clients, sans primes ni boosts)\n")
    sims = {}
    for key in ["ACTUELLE", "A", "B", "C"]:
        if key != "ACTUELLE":
            sims[key] = {name: simulate(key, s) for name, s in (("prudent", 0.75), ("central", 1.0),
                                                                  ("rapide", 1.25))}
    for key in ["ACTUELLE", "A", "B", "C"]:
        print(f"=== {NAMES[key]} ===")
        print("     t      revenu/min     cumul gagné    solde moyen (sim. central, 10 % du temps avant t)")
        for m in MARKS:
            sol = "" if key == "ACTUELLE" else eur(sims[key]["central"][1].get(m, 0.0))
            tm = min(m, T_END - DT)
            print(f"  {fmt_t(m):>8}  {eur(CURVES[key](tm)):>13}  {eur(cum_at(key, m)):>13}   {sol}")
        print()

    print("=== Repères (joueur central) ===")
    print(f"  {'':10}" + "".join(f"{k:>12}" for k in ["ACTUELLE", "A", "B", "C"]))
    for label, thr, cum in [("1 k€/min", 1e3, False), ("1 M€/min", 1e6, False), ("1 Md€/min", 1e9, False),
                            ("1 M€ gagné", 1e6, True), ("1 Md€ gagné", 1e9, True)]:
        print(f"  {label:10}" + "".join(f"{fmt_t(first_time(k, thr, cum)) if first_time(k, thr, cum) < math.inf else '—':>12}"
                                        for k in ["ACTUELLE", "A", "B", "C"]))
    print("  2^53 centimes dépassé par un prix de 10 min de recettes à : " +
          " ; ".join(f"{k} {fmt_t(overflow_time(k)) if overflow_time(k) < math.inf else 'jamais (200 h)'}"
                     for k in ["A", "B", "C"]))
    print("  Revenu ×10 (rattrapage : un prix de 10 min de recettes n'en coûte plus qu'une) en partant de :")
    for t in (60, 240, 600):
        print(f"    {fmt_t(t):>6} : " + " ; ".join(f"{k} {fmt_t(time_to_x(CURVES[k], t, 10)) if time_to_x(CURVES[k], t, 10) < math.inf else '> 90 h'}"
                                                for k in ["ACTUELLE", "A", "B", "C"]))
    print()

    print("=== Rythme des achats (même règle de prix pour A, B, C ; achats par heure / plus long écart sans achat) ===")
    for key in ["A", "B", "C"]:
        for prof in ("prudent", "central", "rapide"):
            buys, _, left = sims[key][prof]
            rh = rhythm(buys)
            cells = " ".join(f"{fmt_t(a)}-{fmt_t(b)}: {ph:4.0f}/h max {g:4.1f}" for a, b, _, ph, g in rh)
            end_t = max(t for t, _ in buys) if buys else 0
            print(f"  {key} {prof:8} {len(buys):4d} achats, fini à {fmt_t(end_t) if left == 0 else 'non fini'}"
                  f" (reste {left}) | {cells if VERBOSE else ''}")
    rh_b = {p: rhythm(sims["B"][p][0]) for p in ("prudent", "central", "rapide")}
    print("\n  B, détail par tranche (achats/h · écart max en min) :")
    print("    tranche          prudent        central         rapide")
    for j, (a, b) in enumerate(WINDOWS):
        cells = "".join(f"   {rh_b[p][j][3]:4.0f}/h · {rh_b[p][j][4]:4.1f}" for p in ("prudent", "central", "rapide"))
        print(f"    {fmt_t(a):>6}-{fmt_t(b):<7}{cells}")
    print("  ACTUELLE (mesuré, economy_v1_content_sim 2026-12-09) : 316 achats de 25 min à 6 h 29 (≈ 52/h), écart max"
          " 3,9 min ; puis 2 plaques (écarts 30 et 31 min) ;\n  liste des 48 achats d'après-chalet : 5 à 30 min "
          "jusqu'à 16 h, puis 40 à 65 min.\n")

    # Prix : forme des nombres vus par le joueur (B, central).
    cat_b = catalogue("B")
    print("=== B : exemples de prix rédigés (central) ===")
    for target in (5, 30, 60, 120, 240, 420, 600, 900, 1200):
        row = [it for it in cat_b if abs(it[0] - target) < 1e-6 or (it[0] <= target and it[0] > target - 2.5)]
        best = {}
        for t, f, p in cat_b:
            if t <= target + 1e-6:
                best[f] = (t, p)
        txt = " ; ".join(f"{f} {money_short(p)} (= {p / 100 / CURVES['B'](t):.1f} min)" for f, (t, p) in best.items())
        print(f"  {fmt_t(target):>7} : {txt}")
    print()

    print("=== B : d'où vient l'argent (illustration D11 : clients visibles × dépense × affluence) ===")
    print("     t   palier                    visibles/min  dépense/client  affluence (clients par skieur visible)")
    for m in MARKS:
        tm = min(m, T_END - DT)
        i = palier_index(tm)
        v, s = visible(tm), spend(tm)
        aff = max(1.0, CURVES["B"](tm) / (v * s))
        print(f"  {fmt_t(m):>7}  {PAL_EXT[i][1]:<24} {v:10.0f}  {s:12.2f} €  {aff:14,.0f}".replace(",", " "))
    print()

    print("=== Boosts (D11 : multiplient ce que paient les clients ; argent en plus en minutes de recettes / temps gagné) ===")
    for key in ["ACTUELLE", "B"]:
        for t in (60, 240, 600):
            cells = []
            for mult, mins in ((2, 3), (2, 10), (3, 15), (4, 15), (5, 10)):
                x, saved = boost_gain(key, t, mult, mins)
                cells.append(f"×{mult} {mins} min : +{x:4.0f} min / {saved:4.0f} min")
            print(f"  {key:8} à {fmt_t(t):>6} : " + " | ".join(cells))
    print()

    print("=== Gardes proposées (R_ref = recette théorique de la station ; joueur central) ===")
    print("       t    recette/min   earnRate (×1)   earnRate (boost ×5)   largeCredit   secours palier (×1)   hors ligne réf. max")
    for m in MARKS:
        tm = min(m, T_END - DT)
        ref = r_ref(tm)
        print(f"  {fmt_t(m):>7}  {eur(CURVES['B'](tm)):>12}  {eur(earn_seuil(ref)):>14}  {eur(earn_seuil(ref, BOOST_MAX)):>18}"
              f"  {eur(large_credit(ref)):>12}  {eur(earn_seuil(r_ref_palier(tm))):>18}  {eur(offline_ref_cap(palier_index(tm))):>16}")
    print()

    print("=== Migration des sauvegardes (équivalent-temps : totalEarned actuel -> instant t -> valeurs B) ===")
    print("  totalEarned actuel    t équivalent   facteur solde (R_B/R_act)   nouveau totalEarned   palier")
    samples = [500, 5_000, 26_700, 219_000, 821_000, 1_420_000, 3_000_000]
    mig = []
    for te in samples:
        t = t_equiv(te)
        f = CURVES["B"](t) / CURVES["ACTUELLE"](t)
        mig.append((te, t, f, cum_at("B", t)))
        print(f"  {eur(te):>18}   {fmt_t(t):>12}   {f:22.1f}   {eur(cum_at('B', t)):>18}   {PAL_EXT[palier_index(t)][1]}")
    print()

    print("=== Affichage court (fr / en) ===")
    for v in (650, 245_050, 1_245_050, 99_999_999, 123_456_789, 1_250_000_000, 98_765_432_100, 4.2e14, 8.9e15):
        print(f"  {int(v):>20} centimes -> {money_short(v):>12} | {money_short(v, 'en')}")
    print()

    # ------------------------------- contrôles -------------------------------
    rb = CURVES["B"]
    check("1. repères de B : 1 min 5-20 € ; 10 min 150-500 € ; 30 min >= 1 k€ (milliers) ; 4 h >= 1 M€ (millions) ;"
          " 10 h >= 100 M€/min et 1 Md€ gagné avant 10 h (milliards) ; 20 h et fin (29 h) entre 1 et 100 Md€/min",
          5 <= rb(1) <= 20 and 150 <= rb(10) <= 500 and rb(30) >= 1e3 and rb(240) >= 1e6 and rb(600) >= 1e8
          and first_time("B", 1e9, True) <= 600 and 1e9 <= rb(1200) <= 1e11 and rb(T_END - DT) <= 1e11,
          f"{eur(rb(1))}, {eur(rb(10))}, {eur(rb(30))}, {eur(rb(240))}, {eur(rb(600))} ; 1 Md€ gagné à "
          f"{fmt_t(first_time('B', 1e9, True))} ; 20 h {eur(rb(1200))} ; 29 h {eur(rb(T_END - DT))}")
    jumps = [PAL_EXT[i + 1][2] / PAL_EXT[i][3] for i in range(len(PAL_EXT) - 1)]
    check("2. B ne baisse jamais ; sauts de palier entre ×1,4 et ×2", all(1.4 <= j <= 2.0 for j in jumps)
          and all(rb(t + 1) >= rb(t) for t in range(0, T_MAX - 1)), f"sauts {min(jumps):.2f} à {max(jumps):.2f}")
    dbl = [(p[0], (PAL_EXT[i + 1][0] - p[0]) / math.log2(p[3] / p[2])) for i, p in enumerate(PAL_EXT[:-1])]
    check("3. B ralentit en relatif (temps de doublement croissant palier après palier, >= 60 min après 5 h) :"
          " pas d'explosion tardive",
          all(b[1] >= a[1] - 1e-9 for a, b in zip(dbl, dbl[1:])) and all(d >= 60 for t, d in dbl if t >= 300),
          " ; ".join(f"{fmt_t(t)} {d:.0f} min" for t, d in dbl[:11]))
    c_rh = rh_b["central"]
    check("4. rythme central (B) : >= 40 achats/h avant 2 h, >= 24/h ensuite ; écart max <= 3 min jusqu'à 29 h",
          all(ph >= (40 if b <= 120 else 24) for a, b, _, ph, g in c_rh) and max(g for *_, g in c_rh) <= 3.0,
          ", ".join(f"{ph:.0f}/h" for *_, ph, g in c_rh) + f" ; max {max(g for *_, g in c_rh):.1f} min")
    p_rh = rh_b["prudent"]
    check("4. rythme prudent (B) : écart max <= 6 min jusqu'à 29 h", max(g for *_, g in p_rh) <= 6.0,
          f"max {max(g for *_, g in p_rh):.1f} min")
    t_fin_r = max(t for t, _ in sims["B"]["rapide"][0])
    check("4. rapide (B) : tout le contenu du lancement acheté, pas avant 20 h (place pour la 1re saison)",
          sims["B"]["rapide"][2] == 0 and t_fin_r >= 20 * 60, f"fini à {fmt_t(t_fin_r)}")
    # Technique
    # Joueur rapide à la fin du lancement : contenu fini à T_END / 1,25, puis recette plafonnée à R(T_END).
    r_fast_20 = rb(T_END - DT)
    cum_fast_20 = cum_at("B", T_END) / 1.25 + (T_END - T_END / 1.25) * r_fast_20
    max_price = max(p for _, _, p in cat_b)
    check("5. 2^53 : prix de 10 min de la recette maximale du lancement <= MaxCents proposé / 10 ; plus gros prix du "
          "catalogue < 2^53 ; totalEarned du rapide à la fin du lancement (29 h) <= 2^53 / 2",
          r_fast_20 * 10 * 100 <= MAX_CENTS_NEW / 10 and max_price < INT_EXACT and cum_fast_20 * 100 <= INT_EXACT / 2,
          f"prix {money_short(r_fast_20 * 1000)} ; max catalogue {money_short(max_price)} ; totalEarned "
          f"{money_short(cum_fast_20 * 100)} (2^53 = {money_short(INT_EXACT)})")
    check("5. le MaxCents actuel (1e14) ne suffit plus : un rapide le dépasserait (constat, d'où MaxCents -> 9e15)",
          cum_fast_20 * 100 > MAX_CENTS_NOW or r_fast_20 * 60 * 100 * 20 > MAX_CENTS_NOW,
          f"cumul rapide 29 h {money_short(cum_fast_20 * 100)} vs {money_short(MAX_CENTS_NOW)}")
    ovB, ovA, ovC = overflow_time("B"), overflow_time("A"), overflow_time("C")
    check("5. B tient 2^53 au moins 2 fois la durée du lancement (>= 58 h) ; A casse avant la fin du lancement",
          ovB >= 2 * T_END and ovA < T_END,
          f"B {fmt_t(ovB) if ovB < math.inf else 'jamais'} ; A {fmt_t(ovA)} ; C {fmt_t(ovC)}")
    # Hors ligne
    off20 = 0.25 * 120 * rb(T_END - DT) * 100
    check("6. hors ligne : 2 h à 25 % au pire (recette maximale du lancement) < 2^53 ; le plafond actuel (15 000 €/min) serait atteint "
          "dès la 1re heure (doit devenir relatif au palier)",
          off20 < INT_EXACT and first_time("B", MAX_OFFLINE_REF_NOW / 100) < 90,
          f"crédit {money_short(off20)} ; 15 000 €/min atteint à {fmt_t(first_time('B', MAX_OFFLINE_REF_NOW / 100))} ;"
          f" SchemaMaxQuestCount (10 chiffres) dépassé : {off20 > SCHEMA_MAX_QUEST_COUNT_NOW}")
    # Gardes
    worst, worst_pal, tight, loose_pal = 0.0, 0.0, 0.0, 0.0
    for prof_speed in (0.75, 1.0, 1.25):
        for k in range(1, int(T_END)):
            tau = min(prof_speed * k, T_END - DT)
            legit = rb(tau) * TREE_A * BOOST_MAX * NIGHT * RUSH + 3 * rb(tau)
            worst = max(worst, legit / earn_seuil(r_ref(tau), BOOST_MAX))
            worst_pal = max(worst_pal, legit / earn_seuil(r_ref_palier(tau), BOOST_MAX))
            if k >= 10:
                tight = max(tight, earn_seuil(r_ref(tau)) / rb(tau))
                loose_pal = max(loose_pal, earn_seuil(r_ref_palier(tau)) / rb(tau))
    check("7. earnRate proposé : jamais déclenché par un joueur légitime (arbre max, boost ×5, nocturne, Heure de "
          "pointe, 3 min de primes) ; 3 profils, 0-29 h (R_ref théorique et variante palier)",
          worst <= 1.0 and worst_pal <= 1.0, f"pire rapport recette/seuil {worst:.2f} ; palier {worst_pal:.2f}")
    check("7. earnRate proposé (R_ref théorique) reste serré : seuil sans boost <= 10 × la recette après 10 min",
          tight <= 10.0, f"seuil/recette max {tight:.1f} ; variante palier {loose_pal:.0f} (trop lâche, secours seulement)")
    check("7. largeCredit proposé >= 3 × la recette (plus grosse prime) et >= 37,5 min de recettes (hors ligne max)",
          all(large_credit(r_ref(t)) >= 37.5 * rb(t) for t in range(1, T_END)), "")
    # Boosts
    x5, s5 = boost_gain("B", 600, 5, 10)
    check("8. boost ×5 de 10 min (le plus fort) : <= 45 min de recettes et <= 45 min de jeu gagné, à 10 h (B)",
          x5 <= 45 and s5 <= 45, f"+{x5:.0f} min de recettes, {s5:.0f} min de jeu gagné")
    check("9. migration : t équivalent et nouveaux montants croissants avec la progression ; facteur >= 1",
          all(b[1] >= a[1] and b[3] >= a[3] for a, b in zip(mig, mig[1:])) and all(m[2] >= 1 for m in mig),
          ", ".join(f"×{m[2]:.0f}" for m in mig))
    fr = [money_short(v) for v in (650, 245_050, 123_456_789, 1_250_000_000, 98_765_432_100, 8.9e15)]
    check("10. affichage : jamais plus de 9 caractères avant « € », jamais « e+ », suffixes k/M/Md/Bn",
          all(len(s.replace(" €", "")) <= 9 and "e+" not in s for s in fr), " | ".join(fr))

    if WRITE_SVG:
        path = os.path.join(ROOT, "docs", "design", "ARGENT_QUI_ACCELERE_courbe.svg")
        write_svg(path)
        print(f"Graphique écrit : {os.path.relpath(path, ROOT)}\n")

    print("Contrôles :")
    for ok, name, detail in results:
        print(f"  {'OK' if ok else 'ÉCHEC'} {name}" + (f" ({detail})" if detail else ""))
    if all(ok for ok, *_ in results):
        print("\nTOUS LES CONTRÔLES PASSENT")
        return 0
    print("\nAU MOINS UN CONTRÔLE ÉCHOUE")
    return 1


if __name__ == "__main__":
    sys.exit(main())
