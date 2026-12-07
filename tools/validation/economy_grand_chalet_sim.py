"""Grand chalet du sommet construit bloc par bloc (D9, DEC-056, DEC-057, DEC-059) : prix, moments, rythme, avantages,
sauvegarde.

Propriétaire : game-economy-designer. Référence : docs/design/GRAND_CHALET.md.
Usage : PYTHONPATH=tools/validation py -3 -X utf8 tools/validation/economy_grand_chalet_sim.py [-v]
Python 3 standard, sans dépendance, déterministe.

Modèle (hypothèses écrites, ce n'est PAS un miroir du serveur) :
- Recettes des skieurs : courbe v4 de l'étude de 0 à 25 min (skilltree_xp_sim.V4_EUR), puis 393 € × (t / 25) ^ i_exp
  par minute (scénarios prudent, central, rapide de skilltree_xp_sim.SCENARIOS). Primes, boosts et VIP non comptés.
- Le sentier du sommet s'ouvre quand le télésiège d'Émile est réparé (3 sections, ≈ 26 min au parcours conseillé,
  même hypothèse que PALIERS_VISUELS). Le joueur découvre le site un peu plus tard (délai d'exploration par profil).
- À partir de la découverte, le joueur met une part `share` de ses recettes dans le chalet (porte-monnaie séparé).
  Le « pressé » y met 100 % (pire cas : chalet le plus rapide, tout le reste de la station attend).
- Deux plaques au plus : le prochain bloc du tronc et la moins chère des annexes ouvertes. Le joueur prend la moins
  chère dès qu'il peut la payer.

Contrôles (v1.1, DEC-059 : chalet complet vers 6 h pour le joueur central, vers 3 h 20 pour le pressé) :
1. Aucune plaque avant l'ouverture du sentier (26 min) : le Réveil (0 à 12:41) et le chapitre 2 ne bougent pas.
2. Central (part 30 %) : 1er bloc entre 45 et 55 min (fin de la 1re grande session) ; chalet complet entre 5 h 30
   et 6 h 30.
3. Pressé (central, 100 %) : 1er bloc avant 40 min ; chalet complet entre 3 h et 3 h 40.
4. Prudent (25 %) : complet avant 10 h. Rapide (30 %) : pas avant 4 h. Rapide pressé : pas avant 2 h 30.
5. Rythme (central 30 %) : écart entre deux blocs entre 25 et 40 min (cible : environ 30 min), rapport max / min des
   écarts (hors 1er) <= 1,5 ; chaque bloc coûte au plus 20 min de recette pleine au moment où il devient visible.
6. Prix : centimes entiers, multiples de 1 000 €, croissants dans l'ordre conseillé ; une annexe ouverte
   est toujours moins chère que le bloc du tronc visible en même temps (l'ordre conseillé est celui que suit le joueur
   central) ; total <= 35 % des recettes centrales cumulées à 6 h.
7. Avantages modestes : suite VIP <= 3 % des recettes et rentabilité >= 6 h de jeu (au moins le temps de construire
   tout le chalet) ; soirée <= +5 de réputation par jour ; plafond hors ligne +25 % au plus ; XP des 11 blocs
   <= 2 niveaux.
8. Sauvegarde : codage en un entier (11 bits de blocs, 1 bit de site, 1 bit de découverte, jour de la dernière
   soirée) : aller-retour exact sur tous les cas ; JSON du pire cas <= 20 octets ; profil au pire cas <= 16 384 octets
   avec au moins 900 octets de marge.
"""

from __future__ import annotations

import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import skilltree_xp_sim as SIM  # noqa: E402

VERBOSE = "-v" in sys.argv

# ---------------------------------------------------------------------------
# Blocs (ordre conseillé). kind : "tronc" (gros œuvre, l'un après l'autre) ou "annexe" (aménagement).
# requires : blocs à posséder avant que la plaque apparaisse. Prix en centimes.
# ---------------------------------------------------------------------------
BLOCKS = [
    # n, id, nom, kind, requires, prix (centimes)
    (1, "Found", "Fondations en pierre", "tronc", [], 300_000),
    (2, "Frame", "Plancher et charpente", "tronc", ["Found"], 900_000),
    (3, "Ground", "Murs du rez-de-chaussée et entrée", "tronc", ["Frame"], 1_200_000),
    (4, "Terrace", "Terrasse et belvédère", "annexe", ["Ground"], 1_600_000),
    (5, "Floors", "Étages et balcons", "tronc", ["Ground"], 2_000_000),
    (6, "Roof", "Toit enneigé", "tronc", ["Floors"], 2_400_000),
    (7, "Spa", "Bain nordique", "annexe", ["Terrace", "Roof"], 2_700_000),
    (8, "Chimneys", "Deux cheminées de pierre", "tronc", ["Roof"], 3_000_000),
    (9, "Lounge", "Salon (intérieur du rez)", "annexe", ["Chimneys"], 3_400_000),
    (10, "Glass", "Grande baie vitrée et lumières", "tronc", ["Chimneys"], 3_800_000),
    (11, "Suite", "Mezzanine et suite VIP", "annexe", ["Lounge", "Glass"], 4_200_000),
]
# Prix de la v1.0 (chalet complet vers 8 h), gardés pour la comparaison avant / après (DEC-059).
PRICE_V10 = {"Found": 300_000, "Frame": 1_200_000, "Ground": 1_800_000, "Terrace": 2_400_000, "Floors": 3_000_000,
             "Roof": 3_500_000, "Spa": 4_500_000, "Chimneys": 5_200_000, "Lounge": 6_000_000, "Glass": 6_600_000,
             "Suite": 8_000_000}
IDS = [b[1] for b in BLOCKS]
PRICE = {b[1]: b[5] for b in BLOCKS}
KIND = {b[1]: b[3] for b in BLOCKS}
REQ = {b[1]: b[4] for b in BLOCKS}
NAME = {b[1]: b[2] for b in BLOCKS}

GATE_S = 26 * 60  # sentier ouvert : télésiège d'Émile réparé (3 sections), hypothèse PALIERS_VISUELS
HINT_AFTER_S = 20 * 60  # indice de Marcel 20 min après l'ouverture si le site n'est pas trouvé
MAX_PLATES = 2

# Avantages (valeurs proposées pour la Config)
VIP_EVERY_MIN = 40  # un hôte VIP par 40 min de station ouverte (jamais hors ligne)
VIP_REF_MINUTES = 1  # il paie 1 min du revenu de référence
PARTY_REPUTATION = 3  # soirée : +3 de réputation, une fois par jour UTC
OFFLINE_BASE_S = 2 * 3600  # Config/EconomyAlpha.Offline.MaxSeconds
OFFLINE_EXTRA_S = 30 * 60  # chalet achevé : +30 min
XP_PCT_PER_BLOCK = SIM.XP["pct_build"]  # 0,15 du niveau en cours, record par bloc

# Sauvegarde
PROFILE_BUDGET = 16_384
PROFILE_WORST_NOW = 15_425  # pire cas actuel donné par le Lead (2026-12-07)
MAX_DAY = 2**18 - 1  # jour UTC sur 18 bits (jusqu'en l'an 2687)


def mmss(t: float) -> str:
    t = int(round(t))
    h, rest = divmod(t, 3600)
    m, s = divmod(rest, 60)
    return f"{h} h {m:02d}" if h else f"{m}:{s:02d}"


def income_per_minute(t_min: float, scn: dict) -> float:
    m = int(t_min)
    if m < 25:
        return SIM.V4_EUR[m]
    return 393.0 * (t_min / 25.0) ** scn["i_exp"]


def cumulative(t_end_s: int, scn: dict) -> float:
    return sum(income_per_minute(t / 60.0, scn) / 60.0 for t in range(int(t_end_s)))


def offers(owned: set, price: dict = PRICE) -> list:
    """Plaques visibles : le prochain bloc du tronc + la moins chère des annexes ouvertes (2 au plus)."""
    open_ = [b for b in IDS if b not in owned and all(r in owned for r in REQ[b])]
    spine = [b for b in open_ if KIND[b] == "tronc"][:1]
    annex = sorted((b for b in open_ if KIND[b] == "annexe"), key=lambda b: price[b])[:1]
    return spine + annex


def run(scn_name: str, share: float, discover_delay_s: int, horizon_s: int = 16 * 3600, price: dict = PRICE):
    scn = SIM.SCENARIOS[scn_name]
    discover = GATE_S + min(discover_delay_s, HINT_AFTER_S + 5 * 60)
    wallet = 0.0  # centimes
    owned: set = set()
    buys = []  # (t, id, prix, offres visibles à ce moment)
    shown_at = {}
    for t in range(0, horizon_s):
        if t >= discover:
            wallet += income_per_minute(t / 60.0, scn) * 100 / 60.0 * share
            vis = offers(owned, price)
            for o in vis:
                shown_at.setdefault(o, t)
            while vis:
                o = min(vis, key=lambda b: price[b])
                if wallet + 1e-9 < price[o]:
                    break
                wallet -= price[o]
                owned.add(o)
                buys.append((t, o, price[o], list(vis)))
                vis = offers(owned, price)
                for v in vis:
                    shown_at.setdefault(v, t)
        if len(owned) == len(IDS):
            break
    return discover, buys, shown_at


# ---------------------------------------------------------------------------
# Sauvegarde : un entier. bits 0-10 = blocs, bit 11 = site B, bit 12 = site découvert, bits 13+ = jour de soirée.
# ---------------------------------------------------------------------------
def encode(mask: int, site_b: bool, discovered: bool, party_day: int) -> int:
    assert 0 <= mask < 2**11 and 0 <= party_day <= MAX_DAY
    return mask | (int(site_b) << 11) | (int(discovered) << 12) | (party_day << 13)


def decode(v: int):
    return v & 0x7FF, bool((v >> 11) & 1), bool((v >> 12) & 1), v >> 13


def main() -> int:
    ok = True
    checks = []

    def check(name, cond, detail=""):
        nonlocal ok
        ok = ok and bool(cond)
        checks.append(("OK " if cond else "ÉCHEC ") + name + (f" ({detail})" if detail else ""))

    central = SIM.SCENARIOS["central"]
    total = sum(PRICE.values())
    print("Grand chalet du sommet : simulation (courbe v4 + scénarios après 25 min)\n")
    print("Blocs (ordre conseillé) :")
    for n, bid, name, kind, req, p in BLOCKS:
        print(f"  {n:>2}. {name:<36} {kind:<7} après {','.join(req) or '—':<16} {p / 100:>10,.0f} €".replace(",", " "))
    print(f"  Total : {total / 100:,.0f} €\n".replace(",", " "))

    # --- Contrôle 6 : prix
    prices_ok = all(isinstance(p, int) and p > 0 for p in PRICE.values())
    round_ok = all(p % 100_000 == 0 for p in PRICE.values())
    increasing = all(BLOCKS[i][5] < BLOCKS[i + 1][5] for i in range(len(BLOCKS) - 1))
    cum6h = cumulative(6 * 3600, central) * 100
    check("6. prix entiers, ronds, croissants dans l'ordre conseillé",
          prices_ok and round_ok and increasing)
    check("6. total <= 35 % des recettes centrales cumulées à 6 h", total <= 0.35 * cum6h,
          f"{total / cum6h * 100:.1f} % de {cum6h / 100:,.0f} €".replace(",", " "))

    scenarios = [
        ("central, part 30 %", "central", 0.30, 8 * 60),
        ("central, part 50 %", "central", 0.50, 8 * 60),
        ("central, pressé (100 %)", "central", 1.00, 2 * 60),
        ("prudent, part 25 %", "prudent", 0.25, 25 * 60),
        ("rapide, part 30 %", "rapide", 0.30, 4 * 60),
        ("rapide, pressé (100 %)", "rapide", 1.00, 2 * 60),
    ]
    res = {}
    for label, scn_name, share, delay in scenarios:
        disc, buys, shown = run(scn_name, share, delay)
        scn = SIM.SCENARIOS[scn_name]
        done = buys[-1][0] if len(buys) == len(IDS) else None
        first = buys[0][0] if buys else None
        gaps = [b[0] - a[0] for a, b in zip(buys, buys[1:])]
        res[label] = dict(disc=disc, buys=buys, first=first, done=done, gaps=gaps, shown=shown, scn=scn)
        print(f"[{label}] site découvert {mmss(disc)} ; 1er bloc {mmss(first) if first else '—'} ; "
              f"chalet complet {mmss(done) if done else '> 16 h'} ; écart entre blocs moyen "
              f"{(sum(gaps) / len(gaps) / 60 if gaps else 0):.0f} min (min {(min(gaps) / 60 if gaps else 0):.0f}, "
              f"max {(max(gaps) / 60 if gaps else 0):.0f})")
        if VERBOSE or label.startswith("central, part 30") or "pressé" in label and scn_name == "central":
            for t, bid, p, vis in buys:
                inc = income_per_minute(t / 60.0, scn)
                print(f"    {mmss(t):>7}  {NAME[bid]:<36} {p / 100:>8,.0f} €  = {p / 100 / inc:4.1f} min de recette "
                      f"({inc:,.0f} €/min) ; plaques : {' + '.join(vis)}".replace(",", " "))
        print()

    # --- Contrôle 1 : rien avant le sentier
    check("1. aucune plaque avant l'ouverture du sentier (26 min)",
          all(r["first"] is None or r["first"] >= GATE_S for r in res.values()))
    # --- Contrôle 2 : central
    c = res["central, part 30 %"]
    check("2. central 30 % : 1er bloc entre 45 et 55 min", c["first"] and 45 * 60 <= c["first"] <= 55 * 60,
          mmss(c["first"] or 0))
    check("2. central 30 % : chalet complet entre 5 h 30 et 6 h 30",
          c["done"] and 330 * 60 <= c["done"] <= 390 * 60, mmss(c["done"] or 0))
    # --- Contrôle 3 : pressé
    p = res["central, pressé (100 %)"]
    check("3. pressé : 1er bloc avant 40 min", p["first"] and p["first"] <= 40 * 60, mmss(p["first"] or 0))
    check("3. pressé : chalet complet entre 3 h et 3 h 40", p["done"] and 180 * 60 <= p["done"] <= 220 * 60,
          mmss(p["done"] or 0))
    # --- Contrôle 4 : autres profils
    pr = res["prudent, part 25 %"]
    check("4. prudent 25 % : complet avant 10 h", pr["done"] and pr["done"] <= 10 * 3600, mmss(pr["done"] or 0))
    r30 = res["rapide, part 30 %"]
    check("4. rapide 30 % : complet pas avant 4 h", r30["done"] and r30["done"] >= 4 * 3600, mmss(r30["done"] or 0))
    rp = res["rapide, pressé (100 %)"]
    check("4. rapide pressé : complet pas avant 2 h 30", rp["done"] and rp["done"] >= 150 * 60, mmss(rp["done"] or 0))
    # --- Contrôle 5 : rythme (central 30 %)
    g = c["gaps"]
    check("5. central 30 % : écart entre deux blocs entre 25 et 40 min", 25 * 60 <= min(g) and max(g) <= 40 * 60,
          f"{min(g) / 60:.0f} à {max(g) / 60:.0f} min, moyenne {sum(g) / len(g) / 60:.0f} min")
    check("5. central 30 % : écarts réguliers (max / min <= 1,5)", max(g) / min(g) <= 1.5,
          f"rapport {max(g) / min(g):.2f}")
    worst = 0.0
    for t, bid, price, _ in c["buys"]:
        t_vis = c["shown"][bid]
        worst = max(worst, price / 100 / income_per_minute(t_vis / 60.0, central))
    check("5. central : chaque bloc <= 20 min de recette pleine quand sa plaque apparaît", worst <= 20,
          f"pire {worst:.1f} min")
    # --- Contrôle 6 (suite) : ordre suivi = ordre conseillé ; annexe ouverte < tronc visible
    order = [bid for _, bid, _, _ in c["buys"]]
    check("6. le joueur central suit l'ordre conseillé", order == IDS, " > ".join(order))
    annex_cheaper = True
    for _, _, _, vis in c["buys"] + p["buys"]:
        sp = [v for v in vis if KIND[v] == "tronc"]
        an = [v for v in vis if KIND[v] == "annexe"]
        if sp and an and PRICE[an[0]] >= PRICE[sp[0]]:
            annex_cheaper = False
    check("6. annexe visible toujours moins chère que le tronc visible", annex_cheaper)
    check("6. jamais plus de 2 plaques visibles",
          all(len(vis) <= MAX_PLATES for r in res.values() for _, _, _, vis in r["buys"]))

    # --- Contrôle 7 : avantages
    vip_share = VIP_REF_MINUTES / VIP_EVERY_MIN
    t_suite = next(t for t, bid, *_ in c["buys"] if bid == "Suite")
    inc_suite = income_per_minute(t_suite / 60.0, central)
    payback_h = PRICE["Suite"] / 100 / (inc_suite * vip_share) / 60
    check("7. suite VIP <= 3 % des recettes", vip_share <= 0.03, f"{vip_share * 100:.1f} %")
    check("7. suite VIP : rentabilité >= 6 h de jeu", payback_h >= 6, f"{payback_h:.1f} h à {mmss(t_suite)}")
    check("7. soirée <= +5 de réputation par jour", PARTY_REPUTATION <= 5, f"+{PARTY_REPUTATION}")
    check("7. plafond hors ligne +25 % au plus", OFFLINE_EXTRA_S <= 0.25 * OFFLINE_BASE_S,
          f"{OFFLINE_BASE_S // 60} -> {(OFFLINE_BASE_S + OFFLINE_EXTRA_S) // 60} min")
    xp_levels = len(IDS) * XP_PCT_PER_BLOCK
    check("7. XP des 11 blocs <= 2 niveaux", xp_levels <= 2.0, f"{xp_levels:.2f} niveau")
    print(f"Suite VIP : 1 hôte par {VIP_EVERY_MIN} min = {vip_share * 100:.1f} % ; à {mmss(t_suite)} "
          f"(central) un hôte paie {inc_suite * VIP_REF_MINUTES:,.0f} € ; rentabilité {payback_h:.1f} h de jeu.\n"
          .replace(",", " "))

    # --- Avant / après (DEC-059) : mêmes profils avec les prix de la v1.0
    print("Avant / après (DEC-059) : prix v1.0 (total "
          f"{sum(PRICE_V10.values()) / 100:,.0f} €) -> v1.1 (total {total / 100:,.0f} €)".replace(",", " "))
    for label, scn_name, share, delay in scenarios:
        _, b10, _ = run(scn_name, share, delay, price=PRICE_V10)
        d10 = b10[-1][0] if len(b10) == len(IDS) else None
        r = res[label]
        print(f"  {label:<26} 1er bloc {mmss(b10[0][0]):>7} -> {mmss(r['first']):>7} ; complet "
              f"{mmss(d10) if d10 else '> 16 h':>7} -> {mmss(r['done']) if r['done'] else '> 16 h':>7}")
    print()

    # --- Contrôle 8 : sauvegarde
    roundtrip = True
    for mask in range(2**11):
        for site_b in (False, True):
            for disc in (False, True):
                for day in (0, 20_795, MAX_DAY):
                    if decode(encode(mask, site_b, disc, day)) != (mask, site_b, disc, day):
                        roundtrip = False
    worst_v = encode(2**11 - 1, True, True, MAX_DAY)
    field = json.dumps({"gc": worst_v}, separators=(",", ":"))[1:-1] + ","  # "gc":2147483647,
    spawn_extra = len('"Summit"') - len('"Chalet"')  # valeur d'apparition en plus (même champ)
    added = len(field.encode()) + max(0, spawn_extra)
    after = PROFILE_WORST_NOW + added
    check("8. codage : aller-retour exact (8 192 masques × sites × découverte × jours)", roundtrip)
    check("8. entier <= 2^31 - 1 (nombre JSON exact)", worst_v <= 2**31 - 1, str(worst_v))
    check("8. ajout au profil <= 20 octets", added <= 20, f"{added} octets : {field}")
    check("8. profil au pire cas <= 16 384 octets avec >= 900 octets de marge",
          after <= PROFILE_BUDGET and PROFILE_BUDGET - after >= 900,
          f"{PROFILE_WORST_NOW} + {added} = {after}, marge {PROFILE_BUDGET - after}")

    print("Contrôles :")
    for line in checks:
        print("  " + line)
    print("\nRésultat : " + ("TOUS LES CONTRÔLES PASSENT" if ok else "AU MOINS UN CONTRÔLE ÉCHOUE")
          + f" ({sum(1 for c_ in checks if c_.startswith('OK'))}/{len(checks)})")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
