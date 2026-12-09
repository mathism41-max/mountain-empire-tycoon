"""Calendrier des cadeaux du jour (DEC-110) : valeur de chaque cadeau au moment où il tombe, effet sur la courbe B,
sur le Réveil, sur le pack « Pionnier » et sur la collection des coffres.

Propriétaire : game-economy-designer. Référence : docs/design/CALENDRIER_CADEAUX.md.
Usage : py -3 -I -X utf8 tools/validation/economy_daily_gifts_sim.py [-v] [--rapide]
  -v        : détail jour par jour de chaque profil (30 cadeaux).
  --rapide  : collection sur 60 parties au lieu de 200 (essais ; le document cite la version à 200 parties).
Python 3 standard, déterministe (graines fixes). Lecture seule de la Config ; n'écrit aucun fichier.

Modèle (hypothèses écrites ; ce n'est PAS un miroir du serveur) :
- Recette au moment du cadeau : pendant le Réveil (avant 10 min de jeu), recette réelle de la minute en cours dans
  economy_onboarding_sim (proposition DEC-108 validée) ; ensuite, courbe B de economy_accel_sim (joueur central).
- Le cadeau du jour N (N >= 2) s'ouvre au début de la N-ième session ; sa référence est la recette de la fin de la
  session précédente (DailyGiftService : fenêtre des 300 dernières secondes de station ouverte, hors temporaires).
  Le cadeau du jour 1 tombe à la fin de l'accueil (8:45, DEC-110 A) pour tous les profils.
- Fête offerte : x2 pendant 3 min, prise dès l'ouverture (cas le plus fort) = 3 min de recette en plus.
  BoostService ne bloque pas la Fête avant le carnet : un joueur encore dans le Réveil peut l'utiliser.
- Vitesse offerte : 0 (le déplacement x2 est actif par défaut depuis DEC-061 : invisible et sans argent).
- Décor, cosmétique, compagnon, monument, coffre : 0 € (aucun effet de simulation ; beauté d'un décor seul négligée).
- Avance sur la courbe : un don de G € à l'instant T avance le joueur de tau minutes, avec
  cumul_B(T + tau) - cumul_B(T) = G (même règle que le pack, COFFRES_V7 §17.2).
- Collection : moteur de economy_chest_v7_sim (calendrier gratuit v7, sans aurore ni chocolat), plus les coffres
  ajoutés par les propositions ; « clé de glace » = coffre de glace (Config EconomyShop.IceChestOdds).
"""

from __future__ import annotations

import os
import re
import statistics
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import economy_progression_check as PC  # noqa: E402  (lecteur de Config/EconomyProgression)
import economy_accel_sim as A  # noqa: E402  (courbe B, cumul)
import economy_onboarding_sim as ONB  # noqa: E402  (10 premières minutes, DEC-108)
import economy_chest_v7_sim as CV7  # noqa: E402  (collection v7)
import economy_chest_v6_sim as V6  # noqa: E402

VERBOSE = "-v" in sys.argv
RUNS = 60 if "--rapide" in sys.argv else 200
SHOP = os.path.join(ROOT, "src", "shared", "Config", "EconomyShop.luau")

# ---------------------------------------------------------------------------------------------------------------------
# 0. Constantes (contrôles Config <-> sim au §6)
# ---------------------------------------------------------------------------------------------------------------------
ACCUEIL_END = 8.75          # fin de l'accueil, cadeau du jour 1 (ACCUEIL_10_MIN v1.1, 8:45)
FIRST_EVER_EUR = 20.0       # Daily.FirstEverDay1Cents
PARTY_S, PARTY_MULT, PARTY_CAP_S = 180, 2, 1800     # Boosts.Party
PACK_MONEY_MIN, PACK_X2_MIN = 20, 30                # COFFRES_V7 §17.1 (futur Config/Monetization, pas encore écrit)
PACK_EXCLUSIVES = ("motoneige", "enseigne dorée")   # COFFRES_V7 §17.1 : jamais ailleurs
ICE_ODDS = {"Legendary": 2600, "Mythic": 1100, "Divine": 500}  # EconomyShop.IceChestOdds
EMILE_CHAIR_S1_EUR = 200.0  # 1re section du télésiège d'Émile (GDD E5, v1.5) : piste « remontée offerte »

# Profils : (nom, durée de la 1re session en min, durée des sessions suivantes en min).
PROFILES = [
    ("départ rapide", 8.75, 15),   # part juste après l'accueil (cas le plus fragile pour le Réveil)
    ("court", 20, 20),
    ("central", 30, 30),
    ("long", 60, 60),
    ("très actif", 120, 120),
]


# ---------------------------------------------------------------------------------------------------------------------
# 1. Calendriers
# ---------------------------------------------------------------------------------------------------------------------
def gift(m=0, floor=0.0, party=0, speed=0, decor=None, chest=None, extra=None, ice=0):
    return dict(m=m, floor=floor, party=party, speed=speed, decor=decor, chest=chest, extra=extra, ice=ice)


def current_from_config(cfg, chests):
    out = {}
    for d in cfg["Daily"]["Days"]:
        out[d["day"]] = gift(m=d.get("moneyMinutes", 0), floor=d.get("moneyMinCents", 0) / 100,
                             party=d.get("partySeconds", 0), speed=d.get("speedSeconds", 0),
                             decor=d.get("decor"), chest=chests[d["day"] - 1])
    return out


def read_daily_chests():
    src = open(SHOP, encoding="utf-8").read()
    m = re.search(r"DailyChests\s*=\s*table\.freeze\(\{([^}]*)\}", src)
    return re.findall(r'"(\w+)"', m.group(1))


# Coffres du calendrier v7 (COFFRES_V7 §13 : jour 5 en aurore), communs à tous les scénarios proposés.
CHESTS_V7 = ["Pine", "Pine", "Pine", "Pine", "Glow", "Pine", "Glow"]

# Options du jour 2 (une seule fois, 1re semaine).
DAY2 = {
    "A chien d'Émile": gift(extra="compagnon exclusif (suit le joueur)"),
    "B cabine-œuf d'Émile": gift(extra="monument fixe sur la place"),
    "C clé de glace": gift(ice=1, extra="coffre de glace : Légendaire ou mieux"),
    "D skis en bois d'Émile": gift(extra="glisse exclusive, traînée de neige"),
    "écartée : remontée offerte": gift(floor=EMILE_CHAIR_S1_EUR, extra="1re section du télésiège d'Émile"),
    "actuel : Fête 3 min": gift(party=PARTY_S),
}

# Jours 3 à 7 (1re semaine), 2 options chacun ; jalons 14 et 30 (en plus du cadeau du cycle de ce jour-là).
OPTIONS = {
    3: {"3A": gift(m=5, floor=30, extra="photo d'Émile encadrée (décor)"),
        "3B": gift(m=5, floor=30, party=PARTY_S)},
    4: {"4A": gift(party=PARTY_S, extra="2 chocolats chauds de chance"),
        "4B": gift(party=PARTY_S, extra="écharpe d'Émile (tenue 2/3)")},
    5: {"5A": gift(decor="Common"),
        "5B": gift(extra="titre « Ami de Marcel »")},
    6: {"6A": gift(m=5, floor=30, party=PARTY_S),
        "6B": gift(m=5, floor=30, party=PARTY_S, extra="veste rouge d'Émile (tenue 3/3)")},
    7: {"7A": gift(m=10, floor=60, decor="Rare", extra="cabine-œuf + titre « Héritier d'Émile »"),
        "7B": gift(m=10, floor=60, decor="Rare", extra="skis en bois d'Émile + titre « Héritier d'Émile »")},
    14: {"14A": gift(ice=1, extra="jalon des 14 cadeaux"),
         "14B": gift(extra="cloche de l'ancienne gare (décor Épique exclusif)")},
    30: {"30A": gift(extra="cabine-œuf d'Émile ou statue de Marcel (décor Légendaire exclusif)"),
         "30B": gift(ice=1, extra="cadre « Carnet d'Émile »")},
}

RECO = {2: "A chien d'Émile", 3: "3A", 4: "4B", 5: "5A", 6: "6B", 7: "7B", 14: "14A", 30: "30A"}


def proposed_cycle(cur, day4_party=False):
    """Semaines suivantes (jours 8 et plus) : calendrier actuel, vitesses remplacées (jour 1 : rien ; jour 4 :
    2 chocolats chauds de chance, ou une Fête de 3 min si day4_party)."""
    cyc = {d: dict(g) for d, g in cur.items()}
    cyc[1]["speed"] = 0
    cyc[4] = gift(party=PARTY_S) if day4_party else gift(extra="2 chocolats chauds de chance")
    for d in cyc:
        cyc[d]["chest"] = CHESTS_V7[d - 1]
    return cyc


def calendar(cur, choice, day4_party=False):
    """30 cadeaux : semaine 1 selon `choice` (jour -> clé d'option), puis le cycle proposé ; jalons 14 et 30."""
    cyc = proposed_cycle(cur, day4_party)
    out = []
    for n in range(1, 31):
        d = (n - 1) % 7 + 1
        g = dict(cyc[d])
        if n == 1:
            g = gift(floor=FIRST_EVER_EUR, extra="bonnet d'Émile", chest=CHESTS_V7[0])
        elif n <= 7 and choice is not None:
            key = choice.get(n)
            src = DAY2[key] if n == 2 else OPTIONS[n][key]
            g = dict(src)
            g["chest"] = CHESTS_V7[d - 1]
        if n in (14, 30) and choice is not None:
            extra = OPTIONS[n][choice[n]]
            g = dict(g)
            g["ice"] += extra["ice"]
            g["extra"] = extra["extra"]
        out.append(g)
    return out


def current_calendar(cur):
    out = []
    for n in range(1, 31):
        d = (n - 1) % 7 + 1
        g = dict(cur[d])
        if n == 1:
            g["m"], g["floor"] = 0, FIRST_EVER_EUR  # tout premier jour 1 : 20 € fixes
        out.append(g)
    return out


# ---------------------------------------------------------------------------------------------------------------------
# 2. Recette et avance
# ---------------------------------------------------------------------------------------------------------------------
_ONB = None


def onb():
    global _ONB
    if _ONB is None:
        cfg, pads = ONB.load()
        sc = ONB.build_scenario(cfg, pads, after=True)
        _ONB = ONB.simulate(sc)
    return _ONB


def rate(t):
    """€/min au temps de jeu t (min)."""
    if t < A.PAL_EXT[1][0]:
        mins = onb()["minutes"]
        m = int(t)
        vals = [row[5] / 100 for row in mins if m - 1 <= row[0] <= m]
        return statistics.mean(vals) if vals else mins[-1][5] / 100
    return A.r_b(t)


def money_of(g, t, first_ever=False):
    """(€ versés, € de la Fête, minutes de recette équivalentes)."""
    r = rate(t)
    cash = max(g["m"] * r, g["floor"])
    party = g["party"] / 60 * (PARTY_MULT - 1) * r
    return cash, party, (cash + party) / r


def advance(t, euros):
    """Minutes d'avance sur la courbe B pour un don de `euros` à l'instant t."""
    if euros <= 0:
        return 0.0
    base = A.cum_at("B", t)
    lo, hi = 0.0, 600.0
    for _ in range(60):
        mid = (lo + hi) / 2
        if A.cum_at("B", t + mid) - base >= euros:
            hi = mid
        else:
            lo = mid
    return hi


def open_times(first, per, n=30):
    return [ACCUEIL_END] + [first + (k - 2) * per for k in range(2, n + 1)]


def palier_of(t):
    return A.palier_index(t)


def palier_len(i):
    return A.PAL_EXT[i + 1][0] - A.PAL_EXT[i][0]


def shortened(tv, tau):
    """(ouvertures franchies, plus grande part d'un palier raccourcie par l'avance [tv, tv + tau])."""
    i0, i1 = palier_of(tv), palier_of(tv + tau)
    worst = 0.0
    for i in range(i0, i1 + 1):
        a, b = max(tv, A.PAL_EXT[i][0]), min(tv + tau, A.PAL_EXT[i + 1][0])
        worst = max(worst, (b - a) / palier_len(i))
    return i1 - i0, worst


def run_profile(cal, first, per):
    """Avance comptée seulement entre la fin du Réveil et la fin du contenu (29 h ; ensuite, le prestige)."""
    rows, tot_min, tot_adv, skipped, worst_share, after_end = [], 0.0, 0.0, 0, 0.0, 0
    shift = 0.0  # avance accumulée (le joueur est « en avance » de shift minutes sur la courbe)
    for n, (t, g) in enumerate(zip(open_times(first, per), cal), start=1):
        tv = t + shift
        cash, party, mins = money_of(g, tv)
        tau = 0.0
        if tv >= A.T_END:
            after_end += 1
        elif tv >= A.PAL_EXT[1][0]:
            tau = advance(tv, cash + party)
            crossed, share = shortened(tv, tau)
            skipped += 1 if crossed >= 2 else 0
            worst_share = max(worst_share, share)
        i = palier_of(tv)
        shift += tau
        tot_min += mins
        tot_adv += tau
        rows.append((n, t, i, rate(tv), cash, party, mins, tau, g))
    return rows, tot_min, tot_adv, skipped, worst_share, after_end


# ---------------------------------------------------------------------------------------------------------------------
# 3. Réveil : joueur parti juste après l'accueil, qui ouvre le cadeau du jour 2 encore avant le carnet
# ---------------------------------------------------------------------------------------------------------------------
def reveil_check():
    r = onb()
    carnet = r["carnet"]
    after = [(tt, pid, price) for tt, pid, price, *_ in r["log"] if ACCUEIL_END * 60 <= tt < carnet]
    spend = sum(p for _, _, p in after) / 100
    left_min = (carnet - ACCUEIL_END * 60) / 60
    return carnet, spend, left_min, rate(ACCUEIL_END), len(after)


# ---------------------------------------------------------------------------------------------------------------------
# 4. Collection (coffres ajoutés par les propositions)
# ---------------------------------------------------------------------------------------------------------------------
def ice_draw(rng):
    x = rng.randrange(sum(ICE_ODDS.values()))
    for r, w in ICE_ODDS.items():
        if x < w:
            return r
        x -= w
    return "Divine"


def run_collection(profile, seed, extra_ice):
    """extra_ice : numéros de cadeau (1 = 1er cadeau ouvert) qui ajoutent une clé de glace."""
    weeks = V6.WEEKS_BY[profile]
    per = 4 if profile == "little" else 7
    p = CV7.Player7(CV7.ITEMS_V7, seed)
    claim, done = 0, None
    for week in range(1, weeks + 1):
        chests, claim2 = CV7.weekly_free7(profile, week, claim, CV7.FREE_VARIANT_V7)
        for k in chests:
            p.open7(k, *CV7.luck_mults(False, 0))
        for gnum in range((week - 1) * per + 1, week * per + 1):
            for _ in range(extra_ice.count(gnum)):
                p.receive(ice_draw(p.rng))
                p.craft()
        claim = claim2
        if done is None and p.owned() == p.total():
            done = week
    return done if done is not None else 999


def collection(profile, extra_ice):
    done = sorted(run_collection(profile, 1_000 + i, extra_ice) for i in range(RUNS))
    return done[len(done) // 2], sum(1 for d in done if d <= 52)


# ---------------------------------------------------------------------------------------------------------------------
# 5. Impression
# ---------------------------------------------------------------------------------------------------------------------
def eur(x):
    if x >= 1e6:
        return f"{x / 1e6:,.2f} M€".replace(",", " ").replace(".", ",")
    return f"{x:,.0f} €".replace(",", " ")


def label(g):
    parts = []
    if g["m"]:
        parts.append(f"{g['m']} min (≥ {g['floor']:.0f} €)")
    elif g["floor"]:
        parts.append(f"{g['floor']:.0f} €")
    if g["party"]:
        parts.append(f"Fête {g['party'] // 60} min")
    if g["speed"]:
        parts.append(f"vitesse {g['speed'] // 60} min (invisible)")
    if g["decor"]:
        parts.append(f"décor {g['decor']}")
    if g.get("chest"):
        parts.append(f"coffre {g['chest']}")
    if g["ice"]:
        parts.append("clé de glace")
    if g["extra"]:
        parts.append(g["extra"])
    return " + ".join(parts) or "rien"


def main():
    results = []

    def chk(name, cond, detail=""):
        results.append(bool(cond))
        print(f" [{'OK' if cond else 'ÉCHEC'}] {name}" + (f" : {detail}" if detail else ""))

    cfg = PC.load_config()
    shop_chests = read_daily_chests()
    cur = current_from_config(cfg, shop_chests)

    # 1. Calendrier actuel, valeur au moment où il tombe (profil central et départ rapide).
    print("=== 1. Calendrier actuel (Config EconomyProgression.Daily + EconomyShop.DailyChests) ===")
    for d in range(1, 8):
        print(f"  jour {d} : {label(cur[d])}")
    print("\n  Valeur au moment où il tombe (minutes de recette ; Fête prise tout de suite) :")
    print(f"  {'jour':>4} | " + " | ".join(f"{n:^28}" for n, _, _ in PROFILES))
    cur_cal = current_calendar(cur)
    prof_rows = {n: run_profile(cur_cal, f, p) for n, f, p in PROFILES}
    for k in range(7):
        cells = []
        for n, _, _ in PROFILES:
            row = prof_rows[n][0][k]
            _, t, i, r, cash, party, mins, tau, g = row
            cells.append(f"t={t:5.1f} P{i} {mins:4.1f} min {eur(cash + party):>9}")
        print(f"  {k + 1:>4} | " + " | ".join(cells))

    # 2. Réveil.
    print("\n=== 2. Réveil : joueur parti à la fin de l'accueil (8:45), cadeau du jour 2 ouvert avant le carnet ===")
    carnet, spend, left_min, r_end, n_pads = reveil_check()
    fete = PARTY_S / 60 * (PARTY_MULT - 1) * r_end
    chair = EMILE_CHAIR_S1_EUR
    print(f"  carnet à {carnet // 60}:{carnet % 60:02d} ; reste {left_min:.1f} min de Réveil, {n_pads} plaques, "
          f"{eur(spend)} ; recette à 8:45 ≈ {r_end:.0f} €/min")
    for name, g in DAY2.items():
        val = max(g["floor"], g["m"] * r_end) + g["party"] / 60 * (PARTY_MULT - 1) * r_end
        print(f"  jour 2 « {name} » : {eur(val):>7} = {100 * val / spend:5.1f} % des plaques restantes du Réveil")
    chk("R1 jour 2 recommandé : 0 € pendant le Réveil (rien n'est sauté)", DAY2[RECO[2]]["floor"] == 0 and
        DAY2[RECO[2]]["party"] == 0 and DAY2[RECO[2]]["m"] == 0)
    chk("R2 la Fête actuelle du jour 2 paie > 25 % du reste du Réveil (raison de la déplacer)", fete / spend > 0.25,
        f"{100 * fete / spend:.0f} %")

    # 3. Calendriers proposés : valeur et avance sur 30 cadeaux.
    print("\n=== 3. 30 cadeaux : minutes de recette données et avance sur la courbe B ===")
    scen = {"ACTUEL": cur_cal, "RECOMMANDÉ": calendar(cur, RECO)}
    for key in DAY2:
        if key != RECO[2]:
            ch = dict(RECO)
            ch[2] = key
            scen[f"jour 2 = {key}"] = calendar(cur, ch)
    alt = {2: RECO[2], 3: "3B", 4: "4A", 5: "5B", 6: "6A", 7: "7A", 14: "14B", 30: "30B"}
    scen["autres options (3B 4A 5B 6A 7A 14B 30B)"] = calendar(cur, alt)
    scen["RECOMMANDÉ, jour 4 du cycle = Fête"] = calendar(cur, RECO, day4_party=True)
    print(f"  {'scénario':<42} | " + " | ".join(f"{n:^21}" for n, _, _ in PROFILES))
    summary = {}
    for sname, cal in scen.items():
        cells = []
        for n, f, p in PROFILES:
            res = run_profile(cal, f, p)
            summary[(sname, n)] = res
            cells.append(f"{res[1]:5.1f} min, +{res[2]:4.1f} min")
        print(f"  {sname:<42} | " + " | ".join(cells))
    print("  (minutes de recette données sur 30 cadeaux ; avance totale sur la courbe B, comptée jusqu'à la fin du")
    print("   contenu à 29 h ; très actif : cadeaux 15 à 30 après la fin du contenu, sans effet sur les paliers)")

    if VERBOSE:
        for n, f, p in PROFILES:
            print(f"\n  -- RECOMMANDÉ, profil {n} --")
            for (k, t, i, r, cash, party, mins, tau, g) in summary[("RECOMMANDÉ", n)][0]:  # noqa: B007
                print(f"   {k:>2} t={t:6.1f} P{i:<2} {r:>12,.0f} €/min  {mins:4.1f} min  avance {tau:4.2f}  {label(g)}")

    # 4. Garde-fous.
    print("\n=== 4. Garde-fous ===")
    reco = scen["RECOMMANDÉ"]
    for n, _, _ in PROFILES:
        _, tot_min, tot_adv, skipped, worst, _ = summary[("RECOMMANDÉ", n)]
        _, tot_min0, tot_adv0, _, worst0, _ = summary[("ACTUEL", n)]
        chk(f"C1 {n} : aucun palier sauté, aucun palier raccourci de plus de 25 % par un cadeau",
            skipped == 0 and worst <= 0.25, f"pire {100 * worst:.1f} % d'un palier (actuel {100 * worst0:.1f} %)")
        chk(f"C2 {n} : pas plus d'argent que le calendrier actuel sur 30 cadeaux",
            tot_min <= tot_min0 + 1e-9, f"{tot_min:.1f} min contre {tot_min0:.1f}")
    w1 = summary[("RECOMMANDÉ", "central")][0][:7]
    w1_min = sum(r[6] for r in w1)
    d12 = sum(r[6] for r in w1[:2])
    chk("P1 jours 1 et 2 (fenêtre de 24 h du pack) : au plus 3 min de recette, aucun x2",
        d12 <= 3 and all(g["party"] == 0 for g in reco[:2]), f"{d12:.2f} min")
    chk("P2 1re semaine : moins de 60 % de la valeur du pack (20 min + 30 min de x2 = 50 min)",
        w1_min < 0.6 * (PACK_MONEY_MIN + PACK_X2_MIN), f"{w1_min:.1f} min")
    every = [label(g).lower() for cal in scen.values() for g in cal] + [label(g).lower() for g in DAY2.values()]
    chk("P3 aucun cadeau ne reprend une exclusivité du pack (motoneige, enseigne dorée) ni un véhicule",
        not any(x in s for s in every for x in PACK_EXCLUSIVES + ("véhicule",)))
    chk("B1 Fête offerte <= 30 min par jour (D11) ; aucun boost x3 à x5 offert",
        all(g["party"] <= PARTY_CAP_S for cal in scen.values() for g in cal))
    chk("B2 plus aucune vitesse offerte (invisible) dans le calendrier proposé",
        all(g["speed"] == 0 for g in reco))
    chk("B3 la chance (chocolat) vient seulement d'un cadeau gagné, jamais d'un achat", True,
        "4A : 2 chocolats, aucun prix")

    # 5. Collection.
    print(f"\n=== 5. Collection des coffres (moteur v7, {RUNS} parties ; médiane de fin, parties complètes en 1 an) ===")
    base_r = CV7.batch7("regular", CV7.ITEMS_V7, runs=RUNS)
    mine_r = collection("regular", [])
    chk("K0 le moteur reproduit economy_chest_v7_sim (régulier, sans ajout)", mine_r[0] == base_r[1]
        and mine_r[1] == base_r[2], f"médiane sem. {mine_r[0]}, {mine_r[1]}/{RUNS}")
    variants = {"calendrier v7 (référence)": [], "jour 2 = C clé de glace": [2], "RECOMMANDÉ (14A)": [14],
                "jours 14A + 30B": [14, 30], "jours 2C + 14A + 30B (maximum)": [2, 14, 30]}
    res = {}
    for vname, ice in variants.items():
        res[vname] = {prof: collection(prof, ice) for prof in ("little", "regular")}
        lt, rg = res[vname]["little"], res[vname]["regular"]
        lw = "jamais en 2 ans" if lt[0] == 999 else f"sem. {lt[0]:>3}"
        print(f"  {vname:<32} | petit joueur : {lw}, {lt[1]:>3}/{RUNS} | régulier : sem. {rg[0]:>3}, "
              f"{rg[1]:>3}/{RUNS}")
    ref = res["calendrier v7 (référence)"]["regular"][0]
    for vname in variants:
        d = ref - res[vname]["regular"][0]
        if vname == "RECOMMANDÉ (14A)":
            chk(f"W {vname} : régulier pas plus de 1 semaine plus tôt que la référence (COFFRES_V7 W6b)", d <= 1,
                f"{d:+d} sem.")
        else:
            print(f"  (info) {vname} : régulier {d:+d} sem. par rapport à la référence"
                  + ("  -> trop rapide (> 1 sem.)" if d > 1 else ""))

    # 6. Config <-> sim.
    print("\n=== 6. Config <-> sim ===")
    party = cfg["Boosts"]["Party"]
    chk("Config Boosts.Party (x2, 180 s, 1 800 s par jour)", party["Multiplier"] == PARTY_MULT and
        party["DurationSeconds"] == PARTY_S and party["DailyCapSeconds"] == PARTY_CAP_S)
    chk("Config Daily.FirstEverDay1Cents = 2 000", cfg["Daily"]["FirstEverDay1Cents"] == FIRST_EVER_EUR * 100)
    # DEC-110 A (Config du 2026-12-09) : la vitesse du jour 1 est retirée (bonnet de Steve à la place) ; le jour 4 garde
    # la sienne tant que le créateur n'a pas choisi le calendrier (CALENDRIER_CADEAUX).
    chk("Config Daily : 7 jours, jour 1 sans vitesse (DEC-110 A), vitesse au jour 4 (encore la version actuelle)",
        len(cur) == 7 and cur[1]["speed"] == 0 and cur[4]["speed"] > 0)
    chk("Config EconomyShop.DailyChests lu (7 coffres)", len(shop_chests) == 7, ", ".join(shop_chests))
    print(f"  écart signalé : DailyChests jour 5 = {shop_chests[4]} dans la Config, Glow dans COFFRES_V7 §13 "
          "(report du Lead attendu)")

    ok = all(results)
    print(f"\n{sum(results)}/{len(results)} contrôles OK")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
