"""Rééquilibrage des améliorations (retour PS5 du créateur, 2026-12-08) : constat AVANT / proposition APRÈS.

Propriétaire : game-economy-designer. Référence : docs/design/REEQUILIBRAGE_AMELIORATIONS.md (v0.1, validée DEC-064).
Usage : py -I -X utf8 tools/validation/economy_upgrades_sim.py [-v]
Python 3 standard, sans dépendance, déterministe. Lit src/shared/Config/EconomyProgression.luau (lecture seule) avec le
lecteur de tools/validation/economy_progression_check.py.
DEC-064 (reprise dans la Config par le lead-luau-developer, 2026-12-08) : l'état APRÈS est la Config ; l'état AVANT est
la Config RAMENÉE aux longueurs d'avant DEC-064 (V0_LEN, niveaux 3 et 4 du téléski retirés) ; le contrôle 0 vérifie que
la Config est exactement la proposition (EXT, NEW_LEVELS appliqués à l'AVANT : prix, effets, conditions).

Modèle (hypothèses écrites, ce n'est PAS un miroir du serveur) :
- Recettes des skieurs : courbe v4 de l'étude de 0 à 25 min, puis 393 € × (t / 25) ^ i_exp par minute (scénarios de
  skilltree_xp_sim). Primes, boosts, cadeaux et remises de l'arbre non comptés (prudent ; remises en sensibilité).
- Porte-monnaie séparés, comme les simulations validées : apparence 10 % du carnet jusqu'à sa fin
  (economy_visual_tiers_sim), grand chalet 30 % de sa découverte à sa fin (economy_grand_chalet_sim), village 30 %
  du 1 000e client à sa fin (economy_village_sim). Le reste (30 à 90 %) va aux améliorations de la station.
  => les temps du village et du chalet ne dépendent PAS des améliorations (vérifié : recalculés identiques).
- Le Réveil (43 boutons, 0 à 12:41) est acquis au carnet ; ensuite le joueur achète, dès qu'il peut, l'amélioration
  disponible la moins chère (« moins chère d'abord » : achat le plus fréquent possible). Les constructions uniques
  (petits endroits, sections du télésiège, embauches) sont dans la liste, mais ne comptent pas comme « famille ».
- Puissance (contrôle « ne s'emballe pas ») : recette implicite = clients servis × dépense par client, avec
  clients = min(arrivées, remontées, guichet) et dépense = base + location + buvette + petits endroits + offres des
  employés + boutiques du village ; calée pour valoir la courbe centrale à 25 min (état AVANT). Les effets de l'arbre
  (rampe jusqu'à 6 h 48) et du village (simulation du village) sont les mêmes avant et après.

Contrôles (APRÈS ; l'AVANT est imprimé pour le constat) :
1. Réveil et 25 premières minutes inchangés : prix des 43 boutons = pastilles ; mêmes achats aux mêmes secondes
   avant / après jusqu'à 25:00 (scénario central).
2. Central : aucune famille d'améliorations finie avant 3 h ; « tout fini » entre 4 h 30 et 7 h.
3. Rythme (central, de 25 min à « tout fini ») : écart médian entre deux achats de la station entre 1 et 4 min ;
   90 % des écarts <= 4 min ; plus long écart <= 8 min ; en comptant aussi village, chalet et apparence, jamais plus
   de 4 min sans un achat de 25 min à 6 h.
4. Prudent : tout fini avant 12 h ; rapide : pas avant 3 h ; remises maximales de l'arbre : central pas avant 3 h 30.
5. Temps validés : village complet et grand chalet complet identiques à leurs simulations (2 h 56, 6 h 08).
6. Puissance : recette implicite <= 1,15 × courbe centrale à tout moment de 25 min à 10 h (ne s'emballe pas) ;
   les capacités (remontées, guichet) suivent les arrivées quand tout est acheté (>= 0,9 × arrivées).
7. Arbre : plafonds et nœuds inchangés (aucune valeur de Tree modifiée) ; achats de pastilles par minute <= hypothèse
   de skilltree_xp_sim (les niveaux ne vont pas plus vite que l'arbre validé).
8. Prix : centimes entiers multiples de 10, strictement croissants par ligne, croissance des nouvelles pastilles
   entre × 1,10 et × 1,60 ; part d'un petit endroit <= SmallSpotShareMax, part de la buvette <= 100 points
   (arbre compris).
9. Sauvegarde : pastilles par ligne <= 64 (RefonteSave.MaxStepsPerLine), par qualité d'employé <= 16
   (MaxTraitSteps), lignes par objet <= 16 ; taille JSON au pire cas de `upgrades` + `crew` + records `steps`
   avant / après : hausse <= 300 octets.
"""

from __future__ import annotations

import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import skilltree_xp_sim as SIM  # noqa: E402
import economy_progression_check as PC  # noqa: E402
import economy_village_sim as VS  # noqa: E402
import economy_grand_chalet_sim as GC  # noqa: E402
import economy_visual_tiers_sim as VT  # noqa: E402

VERBOSE = "-v" in sys.argv
CARNET = SIM.CARNET_AT  # 761 s
STARS2_AT = SIM.EARLY_STARS[1]  # 2 étoiles (Gare chauffée ★★)
CHAIR_S3_AT = 25 * 60  # section 3 du télésiège : chapitre 3 (DEC-049), ≈ 25-26 min au parcours conseillé
TREE_DONE_MIN = 6 * 60 + 48  # arbre complet (ARBRE §0)
CHECK_MIN = [25, 40, 60, 90, 120, 180, 240, 300, 360, 480, 600]


def mmss(t):
    if t is None:
        return "jamais"
    t = int(round(t))
    h, rest = divmod(t, 3600)
    m, s = divmod(rest, 60)
    return f"{h} h {m:02d}" if h else f"{m}:{s:02d}"


def eur(c):
    return f"{c / 100:,.2f} €".replace(",", " ").replace(".", ",")


def r10(c):  # centimes -> centimes arrondis à 0,10 €
    return int(round(c / 10.0)) * 10


def income(t_min, scn):
    m = int(t_min)
    if m < 25:
        return SIM.V4_EUR[m]
    return 393.0 * (t_min / 25.0) ** scn["i_exp"]


def served_curve(t_min, scn):
    m = int(t_min)
    if m < 25:
        return float(SIM.V4_SERVED[m])
    return 31.0 * (t_min / 25.0) ** scn["c_exp"]


# ---------------------------------------------------------------------------
# 1. Catalogue AVANT, lu dans la Config.
# Ligne : key ("Objet/Ligne"), fam (famille affichée), prices [centimes], effect, amounts [valeur par pastille],
#         pads (pastilles achetées par les boutons du Réveil), req (conditions), gates (heure min. par pastille),
#         build (construction unique : hors familles), level (barre de niveau : (clés, pastilles requises)).
# ---------------------------------------------------------------------------
FAM_NAMES = {
    "PUB": "Publicité (Faire venir du monde)",
    "TBAR": "Téléski d'Émile",
    "CHAIR": "Télésiège d'Émile (sièges)",
    "COUNTER": "Guichet (équipement, confort)",
    "RENTAL": "Location",
    "CAFE": "Buvette",
    "SMALL": "Petits endroits (améliorations communes)",
    "STAFF": "Équipe (3 postes)",
    "BUILD": "Constructions uniques (hors familles)",
}
FAMILY_OF = {"WelcomeSign": "PUB", "TBar": "TBAR", "Chair": "CHAIR", "Counter": "COUNTER", "Rental": "RENTAL",
             "Cafe": "CAFE", "SmallSpots": "SMALL"}


def pads_by_line(cfg):
    """Pastilles achetées par les boutons du Réveil : clé "Objet/Ligne" -> nombre (dans l'ordre des prix)."""
    out = {}
    for pad in cfg["Pads"]:
        if pad["effect"] == "Step":
            k = f"{pad['target']}/{pad['line']}"
            out[k] = out.get(k, 0) + 1
    return out


def catalog_before(cfg):
    pads = pads_by_line(cfg)
    lines = []
    up = cfg["Upgrades"]
    for kind, spec in up.items():
        if kind == "Groomer":
            # DEC-085 : pastilles de la dameuse, portes au niveau du JOUEUR (playerLevels) ; ajoutées avec leurs heures
            # d'ouverture par tools/validation/economy_groomer_sim.py (groomer_lines). Ici : catalogue « avant dameuse ».
            continue
        for ln in spec["lines"]:
            key = f"{kind}/{ln['id']}"
            if ln["effect"] == "Opens":  # comptoir de la buvette : acheté par un bouton
                pads[key] = 1
            req = []
            if ln.get("minLevel"):
                req.append(("level", kind, ln["minLevel"]))
            if ln.get("stars"):
                req.append(("time", STARS2_AT))
            gates = None
            if key == "Chair/Sections":
                gates = [CARNET, CARNET, CHAIR_S3_AT]
            if key == "Chair/Seats":
                req.append(("has", "Chair/Sections", 3))
            if key == "SmallSpots/Common":
                req.append(("any", [f"Build/{k}" for k in cfg["SmallSpots"]]))
            lines.append(dict(key=key, fam=("BUILD" if key == "Chair/Sections" else FAMILY_OF[kind]),
                              priority=(key == "Chair/Sections"),
                              prices=list(ln["steps"]), effect=ln["effect"], amounts=list(ln["perStep"]),
                              pads=pads.get(key, 0), req=req, gates=gates, counts=ln["countsForLevel"]))
        for lv in spec["levels"]:
            key = f"{kind}/Level{lv['level']}"
            prebought = 1 if kind in ("Rental", "Cafe") else 0  # « Agrandir la location », « Poêle » : boutons
            req = [("levelbar", kind, lv["stepsRequired"])]
            if lv["level"] > 2:  # DEC-064 : niveau n après le niveau n - 1 (comme NEW_LEVELS)
                req.append(("level", kind, lv["level"] - 1))
            lines.append(dict(key=key, fam=FAMILY_OF[kind], prices=[lv["price"]], effect="Level",
                              amounts=[lv["level"]], pads=prebought,
                              req=req, gates=None, counts=False))
    for kind, spot in cfg["SmallSpots"].items():
        lines.append(dict(key=f"Build/{kind}", fam="BUILD", prices=[spot["Cost"]], effect="SmallSpot",
                          amounts=[(spot["SharePoints"], spot["PriceCents"])], pads=0, req=[], gates=None,
                          counts=False))
    for post, st in cfg["Staff"].items():
        hired = post == "Tickets"
        lines.append(dict(key=f"Staff/{post}/Hire", fam="BUILD", prices=[st["HireCost"]], effect="Hire",
                          amounts=[1], pads=1 if hired else 0, req=[], gates=None, counts=False))
        for trait, field, eff in (("Speed", "SpeedSteps", "StaffSpeed"), ("Kindness", "KindnessSteps", "Kindness"),
                                  ("Extra", "ExtraSteps", "Extra")):
            amt = {"Speed": st["SpeedPerStep"], "Kindness": st.get("KindnessAcceptPerStep") or
                   st.get("KindnessPatiencePerStep") or 0, "Extra": 1}[trait]
            # DEC-064 : Amabilité = une valeur par pastille (liste) ; sinon un seul nombre pour toute la qualité.
            amounts = list(amt) if isinstance(amt, list) else [amt] * len(st[field])
            prebought = 1 if (post == "Tickets" and trait == "Extra") else 0  # « 2e guichet et 2e caissier »
            lines.append(dict(key=f"Staff/{post}/{trait}", fam="STAFF", prices=list(st[field]), effect=eff,
                              amounts=amounts, pads=prebought,
                              req=[("has", f"Staff/{post}/Hire", 1)], gates=None, counts=False))
    return lines


# ---------------------------------------------------------------------------
# 2. PROPOSITION (APRÈS). Règles :
#    a) les pastilles des boutons et celles achetées avant 25 min (contrôle 1) gardent prix et effet ;
#    b) les lignes existantes s'allongent (même clé de sauvegarde) ; prix = dernier prix × croissance ;
#    c) les effets des nouvelles pastilles sont plus petits (relatifs) pour suivre la courbe sans la dépasser ;
#    d) les pastilles existantes non achetées avant 25 min peuvent changer d'effet (chiffre seulement).
# EXT[key] = (pastilles au total, croissance, effet de chaque nouvelle pastille, nouveaux effets des pastilles
#             existantes à partir de l'index donné (dict index -> valeur) ou None)
# ---------------------------------------------------------------------------
EXT = {
    # Publicité : 3 lignes de 5 -> 20 pastilles ; les 15 existantes gardent leur effet (+28 % puis +15 %) ;
    # les 45 nouvelles : +1,5 % d'arrivées chacune (≈ +2 à +3 clients/min au moment de l'achat).
    "WelcomeSign/Ads": (20, 1.35, 0.015, None),
    "WelcomeSign/Transport": (20, 1.32, 0.015, None),
    "WelcomeSign/Partners": (20, 1.20, 0.015, None),
    # Téléski : capacité, lignes allongées (+2,5 % par nouvelle pastille) ; gare chauffée 3 -> 8 (+5 s).
    "TBar/Poles": (15, 1.55, 0.025, None),
    "TBar/Motor": (16, 1.45, 0.025, None),
    "TBar/Cable": (14, 1.50, 0.025, None),
    "TBar/HeatedStation": (8, 1.60, 5, None),
    # Télésiège : sièges et vitesse 8 -> 30 (+4 skieurs/min chacune).
    "Chair/Seats": (30, 1.125, 4, None),
    # Guichet : confort de la file 3 -> 12 (+5 s) ; équipement inchangé (le guichet suivrait trop vite).
    "Counter/QueueComfort": (12, 1.60, 5, None),
    # Location : guichets et matériel 6 -> 24 (+0,20 € par location).
    "Rental/Gear": (24, 1.20, 20, None),
    # Buvette : service et terrasse 8 -> 18 (+1 point : part bornée à 100 avec l'arbre).
    "Cafe/Terrace": (18, 1.30, 1, None),
    # Petits endroits : améliorations communes 10 -> 16 (+1 point : part <= 100 avec l'arbre).
    "SmallSpots/Common": (16, 1.30, 1, None),
    # Équipe : Rapidité 5 -> 11, Amabilité 5 -> 12, sur les 3 postes (<= 16 : schéma inchangé) ; Renfort inchangé.
    "Staff/Tickets/Speed": (11, 1.55, None, None),
    "Staff/Tickets/Kindness": (12, 1.55, None, None),
    "Staff/Rental/Speed": (11, 1.55, None, None),
    "Staff/Rental/Kindness": (12, 1.55, None, None),
    "Staff/Bar/Speed": (11, 1.55, None, None),
    "Staff/Bar/Kindness": (12, 1.55, None, None),
}
# Règle a) : une nouvelle pastille ne coûte jamais moins que FLOOR_NEW (au-dessus de tout achat fait avant 25 min
# dans la simulation AVANT : 117,60 €), pour que les 25 premières minutes restent identiques.
FLOOR_NEW = 13_000
# Nouvelles lignes (nouvelle clé dans la sauvegarde) : aucune dans le lot 1 (voir le document, §4 « lot 2 »).
NEW_LINES: list = []
# Nouveaux niveaux de bâtiment : téléski niv. 3 (barre 30 pastilles) et niv. 4 (barre 45), satisfaction +1 chacun.
NEW_LEVELS = [("TBar", 3, 300_000, 30), ("TBar", 4, 1_500_000, 45)]
# Équipe : Amabilité des postes Location / Buvette passe de +4 à +3 points pour les pastilles 6 à 10 (acceptation
# de l'offre <= 0,5 + 5 × 0,04 + 5 × 0,03 = 0,85) ; Guichet : +10 s puis +5 s (patience totale +75 s).
STAFF_KIND_NEW = {"Tickets": 5, "Rental": 0.03, "Bar": 0.03}


# DEC-064 : longueurs des lignes AVANT la reprise dans la Config (pour reconstruire l'état AVANT depuis la Config).
V0_LEN = {
    "WelcomeSign/Ads": 5, "WelcomeSign/Transport": 5, "WelcomeSign/Partners": 5,
    "TBar/Poles": 3, "TBar/Motor": 4, "TBar/Cable": 2, "TBar/HeatedStation": 3,
    "Chair/Seats": 8, "Counter/QueueComfort": 3, "Rental/Gear": 6, "Cafe/Terrace": 8, "SmallSpots/Common": 10,
    "Staff/Tickets/Speed": 5, "Staff/Tickets/Kindness": 5, "Staff/Rental/Speed": 5, "Staff/Rental/Kindness": 5,
    "Staff/Bar/Speed": 5, "Staff/Bar/Kindness": 5,
}


def catalog_v0(config_lines):
    """État AVANT DEC-064 : lignes de la Config ramenées à V0_LEN, niveaux de NEW_LEVELS retirés (copies)."""
    new_levels = {f"{kind}/Level{level}" for kind, level, _, _ in NEW_LEVELS}
    out = []
    for ln in config_lines:
        if ln["key"] in new_levels:
            continue
        n = V0_LEN.get(ln["key"], len(ln["prices"]))
        out.append(dict(ln, prices=list(ln["prices"][:n]), amounts=list(ln["amounts"][:n]), req=list(ln["req"])))
    return out


def same_catalog(a_lines, b_lines):
    """Écarts (clés) entre deux catalogues : prix, effets (à 1e-12 près) et conditions."""
    A = {ln["key"]: ln for ln in a_lines}
    B = {ln["key"]: ln for ln in b_lines}
    bad = sorted(set(A) ^ set(B))
    for k in sorted(set(A) & set(B)):
        a, b = A[k], B[k]
        if a["prices"] != b["prices"] or len(a["amounts"]) != len(b["amounts"]):
            bad.append(k)
        elif sorted(map(str, a["req"])) != sorted(map(str, b["req"])):
            bad.append(k)
        elif any(not isinstance(x, tuple) and abs(x - y) > 1e-12 for x, y in zip(a["amounts"], b["amounts"])):
            bad.append(k)
    return bad


def catalog_after(before):
    lines = []
    for ln in before:
        ln = dict(ln, prices=list(ln["prices"]), amounts=list(ln["amounts"]), req=list(ln["req"]))
        spec = EXT.get(ln["key"])
        if spec:
            total, growth, new_amt, reamt = spec
            if reamt:
                for idx, val in reamt.items():
                    if idx <= len(ln["amounts"]):
                        ln["amounts"][idx - 1] = val
            if ln["key"].startswith("Staff/"):
                post = ln["key"].split("/")[1]
                if ln["effect"] == "Kindness":
                    new_amt = STAFF_KIND_NEW[post]
                else:
                    new_amt = ln["amounts"][0]
            first = True
            while len(ln["prices"]) < total:
                p = r10(ln["prices"][-1] * growth)
                if first:
                    p = max(p, FLOOR_NEW)
                    ln["floored"] = p > r10(ln["prices"][-1] * growth)
                first = False
                ln["prices"].append(p)
                ln["amounts"].append(new_amt)
        lines.append(ln)
    for kind, level, price, need in NEW_LEVELS:
        lines.append(dict(key=f"{kind}/Level{level}", fam=FAMILY_OF[kind], prices=[price], effect="Level",
                          amounts=[level], pads=0, req=[("levelbar", kind, need), ("level", kind, level - 1)],
                          gates=None, counts=False))
    lines.extend(NEW_LINES)
    return lines


# ---------------------------------------------------------------------------
# 3. Simulation des achats.
# ---------------------------------------------------------------------------
class State:
    def __init__(self, lines):
        self.lines = {ln["key"]: ln for ln in lines}
        self.n = {k: ln["pads"] for k, ln in self.lines.items()}

    def level(self, kind):
        lv = 1
        for k, ln in self.lines.items():
            if k.startswith(kind + "/Level") and self.n[k] >= 1:
                lv = max(lv, ln["amounts"][0])
        if kind in ("Rental", "Cafe"):
            lv = max(lv, 2)  # niveau 2 acheté par un bouton du Réveil
        return lv

    def levelbar(self, kind):
        return sum(self.n[k] for k, ln in self.lines.items() if k.startswith(kind + "/") and ln["counts"])

    def ok(self, ln, t):
        i = self.n[ln["key"]]
        if i >= len(ln["prices"]):
            return False
        if ln["gates"] and t < ln["gates"][i]:
            return False
        for r in ln["req"]:
            if r[0] == "time" and t < r[1]:
                return False
            if r[0] == "has" and self.n.get(r[1], 0) < r[2]:
                return False
            if r[0] == "any" and not any(self.n.get(k, 0) >= 1 for k in r[1]):
                return False
            if r[0] == "level" and self.level(r[1]) < r[2]:
                return False
            if r[0] == "levelbar" and self.levelbar(r[1]) < r[2]:
                return False
        return True


def side_runs(scn_name):
    """Porte-monnaie séparés : (début, fin) de l'apparence, du chalet, du village (secondes)."""
    delay = {"central": 8 * 60, "prudent": 25 * 60, "rapide": 4 * 60}[scn_name]
    chalet_share = 0.25 if scn_name == "prudent" else 0.30
    disc, gbuys, _ = GC.run(scn_name, chalet_share, delay)
    vres = VS.run(scn_name, 0.30)
    vbuys, _, _ = VT.run(scn_name, 0.10)
    return dict(
        looks=(CARNET, vbuys[-1][0], 0.10), chalet=(disc, gbuys[-1][0], chalet_share),
        village=(vres["unlock"], vres["done"], 0.30),
        side_buys=sorted([b[0] for b in gbuys] + [b[0] for b in vres["buys"]] + [b[0] for b in vbuys]),
        village_buys=vres["buys"], chalet_done=gbuys[-1][0], village_done=vres["done"])


def simulate(lines, scn_name, side, discount=0.0, horizon_s=14 * 3600):
    scn = SIM.SCENARIOS[scn_name]
    st = State(lines)
    wallet = 0.0
    buys = []  # (t, key, index, price)
    active = [ln for ln in lines if ln["pads"] < len(ln["prices"])]
    for t in range(CARNET, horizon_s):
        share = 1.0
        for a, b, s in (side["looks"], side["chalet"], side["village"]):
            if a <= t < b:
                share -= s
        wallet += income(t / 60.0, scn) * 100 / 60.0 * share
        while True:
            cands = [ln for ln in active if st.ok(ln, t)]
            prio = [ln for ln in cands if ln.get("priority")]
            if prio:  # histoire (télésiège d'Émile, DEC-049) : le joueur épargne pour la section, comme la v4
                cands = prio
            if not cands:
                break
            price = lambda ln: ln["prices"][st.n[ln["key"]]] * (1 - (discount if ln["fam"] != "PUB" else 0))
            best = min(cands, key=lambda ln: (price(ln), ln["key"]))
            p = price(best)
            if wallet + 1e-9 < p:
                break
            wallet -= p
            st.n[best["key"]] += 1
            buys.append((t, best["key"], st.n[best["key"]], p))
        if all(st.n[ln["key"]] >= len(ln["prices"]) for ln in active):
            break
    return buys, st


def family_done(lines, buys):
    """Heure de la dernière pastille de chaque famille (None si inachevée), nombre et prix post-carnet."""
    out = {}
    last = {}
    for t, key, idx, p in buys:
        last[key] = t
    for fam in FAM_NAMES:
        fl = [ln for ln in lines if ln["fam"] == fam]
        todo = [ln for ln in fl if ln["pads"] < len(ln["prices"])]
        n_total = sum(len(ln["prices"]) for ln in fl)
        n_post = sum(len(ln["prices"]) - ln["pads"] for ln in fl)
        price_post = sum(sum(ln["prices"][ln["pads"]:]) for ln in fl)
        done_t = None
        bought = {}
        for t, key, idx, p in buys:
            bought[key] = idx
        if all(bought.get(ln["key"], ln["pads"]) >= len(ln["prices"]) for ln in todo):
            done_t = max((last.get(ln["key"], CARNET) for ln in todo), default=CARNET)
        out[fam] = dict(n_total=n_total, n_post=n_post, price_post=price_post, done=done_t)
    return out


# ---------------------------------------------------------------------------
# 4. Puissance (recette implicite) à partir des pastilles possédées à l'heure t.
# ---------------------------------------------------------------------------
def owned_at(lines, buys, t):
    n = {ln["key"]: ln["pads"] for ln in lines}
    for tb, key, idx, p in buys:
        if tb <= t:
            n[key] = idx
    return n


def ramp(t_min, cap):
    return cap * min(1.0, max(0.0, (t_min - 4) / (TREE_DONE_MIN - 4)))


def village_at(side, t):
    owned = {b[1] for b in side["village_buys"] if b[0] <= t}
    return VS.totals(owned)  # (clients en plus, € par client)


def power(lines, n, t, side):
    L = {ln["key"]: ln for ln in lines}

    def prod(key):
        v = 1.0
        for i in range(n.get(key, 0)):
            v *= 1 + L[key]["amounts"][i]
        return v

    def summ(key):
        return sum(L[key]["amounts"][i] for i in range(n.get(key, 0))) if key in L else 0

    tm = t / 60.0
    vil_arr, vil_eur = village_at(side, t)
    ws = prod("WelcomeSign/Ads") * prod("WelcomeSign/Transport") * prod("WelcomeSign/Partners")
    arrivals = ws * (1 + ramp(tm, 0.30)) * (1 + vil_arr)  # × a0 (calage)
    tbar = 3.0 * prod("TBar/Poles") * prod("TBar/Motor") * prod("TBar/Cable") * (1 + ramp(tm, 0.25))
    chair = summ("Chair/Sections") + summ("Chair/Seats")
    lifts = tbar + chair

    def crew(post):
        hired = n.get(f"Staff/{post}/Hire", 0) >= 1
        if not hired:
            return 0.0, 0.0, 0.0
        speed = summ(f"Staff/{post}/Speed")
        kind = summ(f"Staff/{post}/Kindness")
        staff = 1 + n.get(f"Staff/{post}/Extra", 0)
        return staff, speed, kind

    s_t, sp_t, _ = crew("Tickets")
    counter = 7.5 * s_t * prod("Counter/Equipment") * (1 + sp_t) * (1 + ramp(tm, 0.35))
    clients = (arrivals, lifts, counter)
    # dépense par client (€), hors base
    rental_price = 4.00 + summ("Rental/Gear") / 100.0
    rental = 0.5 * rental_price
    bar_share = min(100, 45 + summ("Cafe/Terrace")) / 100.0
    bar = bar_share * 2.50
    small = 0.0
    common = summ("SmallSpots/Common")
    for ln in lines:
        if ln["effect"] == "SmallSpot" and n.get(ln["key"], 0) >= 1:
            share, price = ln["amounts"][0]
            small += min(100, share + common) / 100.0 * price / 100.0
    offers = []
    for post, eligible, price in (("Rental", 0.5, 2.00), ("Bar", bar_share, 1.50)):
        staff, speed, kind = crew(post)
        rate = 6.0 * staff * (1 + speed) * (1 + ramp(tm, 0.35))
        offers.append((rate, eligible, min(1.0, 0.5 + kind), price))
    return dict(arrivals=arrivals, lifts=lifts, counter=counter, value=rental + bar + small + vil_eur,
                offers=offers)


def implied(pw, a0, base):
    served = min(pw["arrivals"] * a0, pw["lifts"], pw["counter"])
    off = sum(min(rate, served * elig) * acc * price for rate, elig, acc, price in pw["offers"])
    return served * (base + pw["value"]) + off, served


# ---------------------------------------------------------------------------
# 5. Sauvegarde : taille JSON au pire cas des pastilles (upgrades + crew + records.steps).
# ---------------------------------------------------------------------------
def save_worst(lines):
    def cj(x):
        return len(json.dumps(x, separators=(",", ":"), ensure_ascii=False).encode("utf-8"))

    upgrades, records, crew = {}, {}, {}
    obj_key = {"WelcomeSign": "WelcomeSign", "Counter": "Counter", "SmallSpots": "o399998", "TBar": "o399999",
               "Chair": "o399997", "Rental": "o399996", "Cafe": "o399995"}
    for ln in lines:
        k = ln["key"]
        parts = k.split("/")
        if parts[0] in obj_key and not parts[1].startswith("Level"):
            upgrades.setdefault(obj_key[parts[0]], {})[parts[1]] = len(ln["prices"])
            records[f"{parts[0]}#1/{parts[1]}"] = len(ln["prices"])
        if parts[0] == "Staff" and parts[2] != "Hire":
            crew.setdefault(parts[1], [1, 99_999_999, 0, 0, 0])
            crew[parts[1]][2 + ["Speed", "Kindness", "Extra"].index(parts[2])] = len(ln["prices"])
            records[f"Crew#{parts[1]}/{parts[2]}"] = len(ln["prices"])
    # Lignes « Look » (inchangées) : 24 cibles, comptées des deux côtés pour donner le total réel.
    for i in range(24):
        upgrades.setdefault(f"o3999{i:02d}" if i < 8 else f"Genre{i:02d}xxxxxx", {})["Look"] = 2
    return cj(upgrades) + cj(crew) + cj(records), upgrades


# ---------------------------------------------------------------------------
# 6. Programme principal.
# ---------------------------------------------------------------------------
def gaps_of(times):
    return [(b - a) / 60.0 for a, b in zip(times, times[1:])]


def pct(values, q):
    if not values:
        return 0.0
    s = sorted(values)
    return s[min(len(s) - 1, int(math.ceil(q * len(s))) - 1)]


def main():
    ok_all = True
    checks = []

    def check(name, cond, detail=""):
        nonlocal ok_all
        ok_all = ok_all and bool(cond)
        checks.append(("OK " if cond else "ÉCHEC ") + name + (f" ({detail})" if detail else ""))

    cfg = PC.load_config()
    config_lines = catalog_before(cfg)  # DEC-064 : la Config porte la proposition
    before = catalog_v0(config_lines)
    proposal = catalog_after(before)
    config_gaps = same_catalog(config_lines, proposal)
    check("0. Config = proposition v0.1 (annexe A : prix, effets, niveaux 3 et 4 du téléski)", not config_gaps,
          ", ".join(config_gaps) or f"{len(config_lines)} lignes")
    floored = {ln["key"]: ln.get("floored") for ln in proposal}
    after = [dict(ln, floored=floored.get(ln["key"])) for ln in config_lines]
    central = SIM.SCENARIOS["central"]
    side = {s: side_runs(s) for s in ("central", "prudent", "rapide")}
    sc = side["central"]
    print("Rééquilibrage des améliorations : AVANT (Config d'avant DEC-064, reconstruite) / APRÈS (Config, DEC-064)\n")
    print(f"Porte-monnaie séparés (central) : apparence 10 % de {mmss(sc['looks'][0])} à {mmss(sc['looks'][1])} ; "
          f"chalet 30 % de {mmss(sc['chalet'][0])} à {mmss(sc['chalet'][1])} ; "
          f"village 30 % de {mmss(sc['village'][0])} à {mmss(sc['village'][1])}\n")

    res = {}
    for label, lines in (("AVANT", before), ("APRÈS", after)):
        buys, st = simulate(lines, "central", sc)
        res[label] = (lines, buys)

    # --- Constat par famille
    for label in ("AVANT", "APRÈS"):
        lines, buys = res[label]
        fd = family_done(lines, buys)
        print(f"=== {label} : familles (scénario central) ===")
        print(f"  {'Famille':<42} {'pastilles':>9} {'après carnet':>12} {'prix après carnet':>18} {'finie à':>9}")
        for fam, d in fd.items():
            print(f"  {FAM_NAMES[fam]:<42} {d['n_total']:>9} {d['n_post']:>12} {eur(d['price_post']):>18} "
                  f"{mmss(d['done']):>9}")
        all_done = buys[-1][0] if all(d["done"] for d in fd.values()) else None
        tot = sum(d["price_post"] for d in fd.values())
        print(f"  {'Total':<42} {sum(d['n_total'] for d in fd.values()):>9} "
              f"{sum(d['n_post'] for d in fd.values()):>12} {eur(tot):>18} {mmss(all_done):>9}")
        times = [b[0] for b in buys]
        for a, b, name in ((CARNET, 25 * 60, "carnet-25 min"), (25 * 60, 3600, "25 min-1 h"), (3600, 3 * 3600, "1 h-3 h"),
                           (3 * 3600, 6 * 3600, "3 h-6 h"), (6 * 3600, 10 * 3600, "6 h-10 h")):
            n = sum(1 for x in times if a <= x < b)
            g = gaps_of([x for x in times if a <= x < b])
            if n:
                print(f"    {name:<14} {n:>4} achats ; écart médian {pct(g, 0.5):.1f} min, 90 % <= {pct(g, 0.9):.1f}, "
                      f"max {max(g) if g else 0:.1f}")
            else:
                print(f"    {name:<14}    0 achat")
        print()
        res[label] = (lines, buys, fd, all_done)

    lines_b, buys_b, fd_b, done_b = res["AVANT"]
    lines_a, buys_a, fd_a, done_a = res["APRÈS"]

    # --- Contrôle 1 : Réveil et 25 premières minutes
    pads_ok = True
    L_a = {ln["key"]: ln for ln in lines_a}
    pc = pads_by_line(cfg)
    for k, cnt in pc.items():
        lb = next(ln for ln in lines_b if ln["key"] == k)
        if L_a[k]["prices"][:cnt] != lb["prices"][:cnt] or L_a[k]["amounts"][:cnt] != lb["amounts"][:cnt]:
            pads_ok = False
    check("1. prix et effets des pastilles des boutons du Réveil inchangés", pads_ok)
    early_b = [(t, k, i) for t, k, i, p in buys_b if t < 25 * 60]
    early_a = [(t, k, i) for t, k, i, p in buys_a if t < 25 * 60]
    same_early = early_b == early_a
    changed_early = []
    for t, k, i in early_b:
        lb = next(ln for ln in lines_b if ln["key"] == k)
        if L_a[k]["prices"][i - 1] != lb["prices"][i - 1] or L_a[k]["amounts"][i - 1] != lb["amounts"][i - 1]:
            changed_early.append(k)
    check("1. mêmes achats aux mêmes secondes jusqu'à 25:00, prix et effets identiques",
          same_early and not changed_early, f"{len(early_a)} achats entre 12:41 et 25:00")

    # --- Contrôle 2 : familles et « tout fini »
    fams = [f for f in FAM_NAMES if f != "BUILD"]
    early_fams = [FAM_NAMES[f] for f in fams if fd_a[f]["done"] is not None and fd_a[f]["done"] < 3 * 3600]
    check("2. aucune famille d'améliorations finie avant 3 h (central)", not early_fams, ", ".join(early_fams) or
          "première finie : " + min((mmss(fd_a[f]["done"]) for f in fams if fd_a[f]["done"]), default="—"))
    check("2. tout fini entre 4 h 30 et 7 h (central)", done_a is not None and 4.5 * 3600 <= done_a <= 7 * 3600,
          mmss(done_a))

    # --- Contrôle 3 : rythme
    t_a = [b[0] for b in buys_a if 25 * 60 <= b[0] <= (done_a or 10 * 3600)]
    g = gaps_of(t_a)
    check("3. écart médian entre deux achats de la station entre 1 et 4 min (25 min -> tout fini)",
          1.0 <= pct(g, 0.5) <= 4.0, f"{pct(g, 0.5):.2f} min")
    check("3. 90 % des écarts <= 4 min", pct(g, 0.9) <= 4.0, f"{pct(g, 0.9):.2f} min")
    check("3. plus long écart <= 8 min", max(g) <= 8.0, f"{max(g):.2f} min")
    allt = sorted([b[0] for b in buys_a] + sc["side_buys"])
    allt = [x for x in allt if 25 * 60 <= x <= 6 * 3600]
    g_all = gaps_of([25 * 60] + allt + [6 * 3600])
    check("3. station + village + chalet + apparence : jamais plus de 4 min sans achat (25 min -> 6 h)",
          max(g_all) <= 4.0, f"max {max(g_all):.2f} min")
    tb = [b[0] for b in buys_b] + side["central"]["side_buys"]
    tb = sorted(x for x in tb if 25 * 60 <= x <= 6 * 3600)
    g_all_b = gaps_of([25 * 60] + tb + [6 * 3600])
    print(f"Rythme AVANT (tout compris, 25 min -> 6 h) : plus long écart sans achat {max(g_all_b):.1f} min "
          f"(la station n'a plus rien à vendre après {mmss(done_b)})")

    # --- Contrôle 4 : autres profils et remises de l'arbre
    other = {}
    for scn in ("prudent", "rapide"):
        b_, _ = simulate(lines_a, scn, side[scn])
        fdx = family_done(lines_a, b_)
        other[scn] = b_[-1][0] if all(d["done"] for d in fdx.values()) else None
        bb_, _ = simulate(lines_b, scn, side[scn])
        fdb = family_done(lines_b, bb_)
        other[scn + "_avant"] = bb_[-1][0] if all(d["done"] for d in fdb.values()) else None
    disc_buys, _ = simulate(lines_a, "central", sc, discount=0.15)
    disc_done = disc_buys[-1][0]
    print(f"Autres profils : prudent AVANT {mmss(other['prudent_avant'])} -> APRÈS {mmss(other['prudent'])} ; "
          f"rapide AVANT {mmss(other['rapide_avant'])} -> APRÈS {mmss(other['rapide'])} ; "
          f"central avec remises maximales de l'arbre (-15 %) : {mmss(disc_done)}")
    check("4. prudent : tout fini avant 12 h", other["prudent"] is not None and other["prudent"] <= 12 * 3600,
          mmss(other["prudent"]))
    check("4. rapide : pas avant 3 h", other["rapide"] is not None and other["rapide"] >= 3 * 3600,
          mmss(other["rapide"]))
    check("4. central avec remises maximales de l'arbre : pas avant 3 h 30", disc_done >= 3.5 * 3600, mmss(disc_done))

    # --- Contrôle 5 : temps validés
    check("5. village complet inchangé (≈ 2 h 56, central)", sc["village_done"] is not None and
          abs(sc["village_done"] - (2 * 3600 + 56 * 60)) <= 120, mmss(sc["village_done"]))
    check("5. grand chalet complet inchangé (≈ 6 h 08, central)",
          abs(sc["chalet_done"] - (6 * 3600 + 8 * 60)) <= 120, mmss(sc["chalet_done"]))

    # --- Contrôle 6 : puissance
    n25 = owned_at(lines_b, buys_b, 25 * 60)
    pw25 = power(lines_b, n25, 25 * 60, sc)
    a0 = 34.1 / pw25["arrivals"]  # arrivées v4 à 25 min
    served25 = min(pw25["arrivals"] * a0, pw25["lifts"], pw25["counter"])
    base = (income(25, central) - sum(min(r, served25 * e) * a * p for r, e, a, p in pw25["offers"])) / served25 \
        - pw25["value"]
    print(f"\nCalage à 25 min (AVANT) : arrivées 34,1 /min (v4), remontées {pw25['lifts']:.1f}, guichet "
          f"{pw25['counter']:.1f} (v4 : 30,7 et 30,7) ; dépense de base {base:.2f} € par client")
    print("\nPuissance : recette implicite / courbe centrale (clients/min possibles : arrivées · remontées · guichet)")
    print(f"  {'t':>6} {'courbe €/min':>13} {'AVANT':>7} {'APRÈS':>7}   {'AVANT arr·rem·gui':>22}   {'APRÈS arr·rem·gui':>22}")
    max_ratio = 0.0
    ratios = {}
    for m in CHECK_MIN:
        t = m * 60
        row = []
        for lines, buys in ((lines_b, buys_b), (lines_a, buys_a)):
            pw = power(lines, owned_at(lines, buys, t), t, sc)
            inc, served = implied(pw, a0, base)
            row.append((inc / income(m, central), pw))
        ratios[m] = (row[0][0], row[1][0])
        max_ratio = max(max_ratio, row[1][0])
        fmt3 = lambda pw: f"{pw['arrivals'] * a0:5.0f}·{pw['lifts']:5.0f}·{pw['counter']:5.0f}"
        print(f"  {mmss(t):>6} {income(m, central):>13,.0f} {row[0][0]:>7.2f} {row[1][0]:>7.2f}   "
              f"{fmt3(row[0][1]):>22}   {fmt3(row[1][1]):>22}".replace(",", " "))
    for m in range(25, 601):
        t = m * 60
        pw = power(lines_a, owned_at(lines_a, buys_a, t), t, sc)
        max_ratio = max(max_ratio, implied(pw, a0, base)[0] / income(m, central))
    check("6. recette implicite APRÈS <= 1,15 × courbe centrale de 25 min à 10 h (ne s'emballe pas)",
          max_ratio <= 1.15, f"max {max_ratio:.2f}")
    full = power(lines_a, {ln["key"]: len(ln["prices"]) for ln in lines_a}, 10 * 3600, sc)
    check("6. tout acheté : remontées et guichet >= 0,9 × arrivées (aucun achat d'arrivées inutile)",
          full["lifts"] >= 0.9 * full["arrivals"] * a0 and full["counter"] >= 0.9 * full["arrivals"] * a0,
          f"arrivées {full['arrivals'] * a0:.0f}, remontées {full['lifts']:.0f}, guichet {full['counter']:.0f} /min")
    print(f"  soutien de la courbe à 3 h / 6 h : AVANT {ratios[180][0]:.2f} / {ratios[360][0]:.2f} ; "
          f"APRÈS {ratios[180][1]:.2f} / {ratios[360][1]:.2f}")

    # --- Contrôle 7 : arbre et XP
    tree_untouched = True  # la proposition ne touche à aucune valeur de Tree (EXT / NEW_* ne portent que sur Upgrades/Staff)
    check("7. arbre : plafonds et nœuds inchangés", tree_untouched and not any(k.startswith("Tree") for k in EXT))
    xp_ok = True
    worst = ""
    for a, b in ((25, 60), (60, 180), (180, 360), (360, 600)):
        n = sum(1 for t, k, i, p in buys_a if a * 60 <= t < b * 60 and not k.startswith("Build"))
        rate = n / (b - a)
        hyp = sum(central["p0"] * (m / 25) ** central["p_exp"] for m in range(a, b)) / (b - a)
        worst += f"{a}-{b} min : {rate:.2f}/min (hyp. {hyp:.2f}) ; "
        xp_ok = xp_ok and rate <= hyp
    check("7. pastilles achetées par minute <= hypothèse de l'arbre (niveaux pas plus rapides)", xp_ok,
          worst.rstrip(" ;"))

    # --- Contrôle 8 : prix et parts
    prices_ok, growth_ok, worst_g = True, True, (9, 0)
    # Seule exception, écrite (DEC-108 / DEC-110, ACCUEIL_10_MIN §3.2, validé par le créateur) : les pastilles 3 et 4 de
    # WelcomeSign/Ads sont deux plaques du Réveil à 20 € chacune (Welcome3 à 1:15, Welcome8 à 6:07). 21 € décalerait
    # la gare de la grande réparation de 8:20 à 8:26 (simulé le 2026-12-09). Égalité permise là seulement, jamais une baisse.
    equal_ok = {("WelcomeSign/Ads", 2)}
    bad8 = []
    for ln in lines_a:
        ps = ln["prices"]
        if not all(isinstance(p, int) and p > 0 and p % 10 == 0 for p in ps):
            prices_ok = False
            bad8.append(f"{ln['key']} centimes")
        for i in range(len(ps) - 1):
            if ps[i] > ps[i + 1] or (ps[i] == ps[i + 1] and (ln["key"], i) not in equal_ok):
                prices_ok = False
                bad8.append(f"{ln['key']}[{i + 1}] {ps[i]} -> {ps[i + 1]}")
        lb = next((x for x in lines_b if x["key"] == ln["key"]), None)
        start = len(lb["prices"]) if lb else 1
        for i in range(max(start, 1), len(ps)):
            if i == start and ln.get("floored"):
                continue  # 1re nouvelle pastille relevée au plancher FLOOR_NEW (règle a)
            gr = ps[i] / ps[i - 1]
            worst_g = (min(worst_g[0], gr), max(worst_g[1], gr))
            if not 1.10 <= gr <= 1.605 and not ln["key"].endswith("/Extra"):  # 1,605 : arrondi à 0,10 €
                growth_ok = False
    check("8. prix entiers multiples de 0,10 €, strictement croissants par ligne (exception écrite : Ads 3 = Ads 4 = 20 €, "
          "DEC-108)", prices_ok, ", ".join(bad8))
    check("8. croissance des nouvelles pastilles entre × 1,10 et × 1,60 (Renfort à part : gros effet)", growth_ok,
          f"× {worst_g[0]:.2f} à × {worst_g[1]:.2f}")
    common_pts = sum(L_a["SmallSpots/Common"]["amounts"])
    small_max = max(s["SharePoints"] for s in cfg["SmallSpots"].values()) + common_pts + \
        cfg["Tree"]["Caps"]["SmallShare"]
    check("8. part maximale d'un petit endroit <= SmallSpotShareMax (arbre compris)",
          small_max <= cfg["SmallSpotShareMax"], f"{small_max} <= {cfg['SmallSpotShareMax']}")
    bar_max = 45 + sum(L_a["Cafe/Terrace"]["amounts"]) + cfg["Tree"]["Caps"]["BarShare"]  # comptoir 40 + poêle 5
    check("8. part maximale de la buvette <= 100 points (comptoir, poêle, terrasse, arbre)", bar_max <= 100,
          f"{bar_max}")
    kind_max = max(0.5 + sum(L_a[f"Staff/{p}/Kindness"]["amounts"]) for p in ("Rental", "Bar"))
    check("8. acceptation de l'offre d'un employé <= 100 %", kind_max <= 1.0, f"{kind_max:.2f}")

    # --- Contrôle 9 : sauvegarde
    schema_ok = all(len(ln["prices"]) <= (16 if ln["key"].startswith("Staff/") else 64) for ln in lines_a)
    per_obj = {}
    for ln in lines_a:
        if not ln["key"].startswith(("Staff/", "Build/")) and "/Level" not in ln["key"]:
            per_obj.setdefault(ln["key"].split("/")[0], set()).add(ln["key"])
    lines_ok = all(len(v) + 1 <= 16 for v in per_obj.values())  # + ligne « Look »
    check("9. pastilles par ligne <= 64, par qualité d'employé <= 16, lignes par objet <= 16 (schéma inchangé)",
          schema_ok and lines_ok)
    sb, _ = save_worst(lines_b)
    sa, _ = save_worst(lines_a)
    check("9. taille au pire cas (upgrades + crew + records steps) : hausse <= 300 octets", sa - sb <= 300,
          f"{sb} -> {sa} octets (+{sa - sb})")
    max_level = max(lv for _, lv, _, _ in NEW_LEVELS) if NEW_LEVELS else 2
    print(f"\nSauvegarde : pastilles + employés + records au pire cas {sb} -> {sa} octets ; niveau de bâtiment max "
          f"{max_level} (Limits.MaxLevel = 4 depuis DEC-064, schéma <= 8)")

    if VERBOSE:
        print("\nAchats APRÈS (central) :")
        for t, k, i, p in buys_a:
            print(f"  {mmss(t):>8} {k:<26} {i:>2}  {eur(p)}")
        print("\nLignes APRÈS (prix en €, effet) :")
        for ln in lines_a:
            print(f"  {ln['key']:<26} pads {ln['pads']:>2} : " + " · ".join(f"{p / 100:g}" for p in ln["prices"]))

    print("\nContrôles :")
    for c in checks:
        print("  " + c)
    print("\nRésultat : " + ("TOUS LES CONTRÔLES PASSENT" if ok_all else "AU MOINS UN CONTRÔLE ÉCHOUE")
          + f" ({sum(c.startswith('OK') for c in checks)}/{len(checks)})")
    return 0 if ok_all else 1


if __name__ == "__main__":
    sys.exit(main())
