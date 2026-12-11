"""Contrôle de Config/EconomyProgression (refonte DEC-040 à DEC-047) contre la simulation.

Propriétaire : game-economy-designer. Références : docs/design/ARBRE_COMPETENCES_XP.md (§3.3, §3.4, §3.7, §3.8),
docs/design/ETUDE_TYCOONS_ROBLOX.md §4.3 a (timeline v4), tools/validation/skilltree_xp_sim.py.
Usage (depuis n'importe quel dossier) : py -I -X utf8 tools/validation/economy_progression_check.py [-v]
Python 3 standard, sans dépendance. Lit le fichier Luau (lecture seule) avec un petit lecteur de tables littérales.

Contrôles :
1. Les valeurs reprises par skilltree_xp_sim.py (XP, niveaux, ❄, arbre, cadeau du jour, employés) sont identiques.
2. Boutons au sol : 43 (33 chantiers + 10 petits plus), identifiants valides et uniques, prix entiers, maintien 0,5 s
   au-delà de 50 €, carnet gratuit en dernier, `requires` vers un chantier antérieur.
3. Le parcours conseillé v4 (43 achats, ordre, prix, catégories d'XP de skilltree_xp_sim.V4_PURCHASES) est jouable
   avec « un bouton visible par voie » : chaque achat est la tête de sa voie au moment où il a lieu.
   DEC-108 : dès que la Config prend l'ordre de l'accueil recalibré (economy_onboarding_sim.PROPOSAL), c'est ce
   parcours qui est contrôlé (prix, conditions, ordre rejoué par la simulation de l'accueil).
4. Cohérence boutons <-> sous-améliorations <-> employés (prix identiques, pastilles prises dans l'ordre).
5. Sous-améliorations : longueurs, centimes entiers, prix croissants par ligne, barres de niveau réalisables.
DEC-064 (lignes allongées, lead-luau-developer 2026-12-08) : les contrôles 1, 4 et 5 portent sur le DÉBUT des lignes (les
valeurs d'avant, inchangées) ; la suite des lignes est contrôlée par tools/validation/economy_upgrades_sim.py (contrôle 0).
6. Petits endroits construits (B6, CONSTRUCTION_ENCADREE §5.5) : SmallSpots = valeurs de l'étude §4.4 (prix, part,
   recette) ; anciennes lignes « Opens » de Upgrades.SmallSpots absentes ou neutralisées (miroir de prix, minLevel
   >= 99 : aucun double achat) ; part maximale <= SmallSpotShareMax <= 100 ; Economy.RefundCeilings >= prix.
"""

from __future__ import annotations

import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
CONFIG = os.path.join(ROOT, "src", "shared", "Config", "EconomyProgression.luau")
ECONOMY = os.path.join(ROOT, "src", "shared", "Config", "Economy.luau")
sys.path.insert(0, HERE)  # -I retire le dossier du script : on l'ajoute pour relire la simulation voisine
import skilltree_xp_sim as SIM  # noqa: E402

VERBOSE = "-v" in sys.argv


# ---------------------------------------------------------------------------
# Petit lecteur de tables Luau littérales (nombres, chaînes, booléens, nil, tables, + - * / entre nombres).
# Un identifiant nu (ex. NODES) est rendu comme ("ident", nom).
# ---------------------------------------------------------------------------
TOKEN = re.compile(r'\s+|--[^\n]*|"(?:[^"\\]|\\.)*"|\d+(?:\.\d+)?|[A-Za-z_][A-Za-z_0-9]*|[{}=,()*/+\-]')


def tokenize(src):
    """Jetons de la 1re table de `src` (s'arrête à l'accolade fermante correspondante)."""
    out, i, depth = [], 0, 0
    while i < len(src):
        m = TOKEN.match(src, i)
        if not m:
            raise ValueError(f"caractère inattendu : {src[i:i + 20]!r}")
        t = m.group(0)
        i = m.end()
        if t.isspace() or t.startswith("--"):
            continue
        out.append(t)
        depth += (t == "{") - (t == "}")
        if depth == 0:
            break
    return out


class Reader:
    def __init__(self, tokens):
        self.t, self.i = tokens, 0

    def peek(self, k=0):
        return self.t[self.i + k] if self.i + k < len(self.t) else None

    def take(self, expected=None):
        tok = self.t[self.i]
        if expected is not None and tok != expected:
            raise ValueError(f"attendu {expected!r}, lu {tok!r}")
        self.i += 1
        return tok

    def value(self):
        tok = self.peek()
        if tok == "{":
            return self.table()
        if tok.startswith('"'):
            self.take()
            return tok[1:-1]
        if tok in ("true", "false"):
            self.take()
            return tok == "true"
        if tok == "nil":
            self.take()
            return None
        if re.match(r"[\d(\-]", tok):
            return self.expr()
        self.take()
        return ("ident", tok)

    def expr(self):  # nombres et + - * / ( ) : évalué par Python (tokens numériques seulement)
        parts, depth = [], 0
        while True:
            tok = self.peek()
            if tok is None or (depth == 0 and tok in (",", "}")):
                break
            if not re.match(r"^(\d+(\.\d+)?|[()*/+\-])$", tok):
                raise ValueError(f"expression non numérique : {tok!r}")
            depth += tok == "("
            depth -= tok == ")"
            parts.append(self.take())
        return eval("".join(parts), {"__builtins__": {}}, {})  # noqa: S307 (jetons numériques vérifiés)

    def table(self):
        self.take("{")
        arr, rec = [], {}
        while self.peek() != "}":
            if re.match(r"^[A-Za-z_]\w*$", self.peek()) and self.peek(1) == "=":
                key = self.take()
                self.take("=")
                rec[key] = self.value()
            else:
                arr.append(self.value())
            if self.peek() == ",":
                self.take()
        self.take("}")
        if arr and rec:
            raise ValueError("table mixte")
        return arr if arr or not rec else rec


def load_config():
    src = open(CONFIG, encoding="utf-8").read()
    start = src.index("local EconomyProgression: ProgressionConfig = {")
    body = src[src.index("{", start):]
    return Reader(tokenize(body)).table()


# ---------------------------------------------------------------------------
# Référence : parcours conseillé v4 (étude §4.3 a), dans l'ordre d'achat : (identifiant, prix en centimes).
# ---------------------------------------------------------------------------
V4_ORDER = [
    ("OpenSlope", 7160), ("OpenTBar", 10000), ("RentalCabin", 800), ("Welcome1", 300), ("DecorFir", 300),
    ("Welcome2", 430), ("TBar1", 500), ("DecorBench", 500), ("Welcome3", 600), ("DecorBunting", 200),
    ("TBar2", 720), ("TBar3", 1050), ("Welcome4", 860), ("DecorLantern", 200), ("TBar4", 1520),
    ("NewSkis", 1500), ("Welcome5", 1220), ("TBar5", 2210), ("DecorSled", 300), ("HireTickets", 3000),
    ("CafeCrepes", 2500), ("Welcome6", 1730), ("CafeCounter", 3500), ("CashRegister", 1500), ("DecorFlagPole", 1000),
    ("Welcome7", 2460), ("TBar6", 3200), ("TBar7", 4650), ("CafeStove", 4500), ("DecorDeckchair", 1000),
    ("SecondCounter", 6000), ("RentalLevel2", 5500), ("Welcome8", 3490), ("OldSign1", 500), ("Garage", 5000),
    ("Welcome9", 4960), ("PayTerminal", 4500), ("StationFacade", 1500), ("GroomerRestart", 5000), ("OldSign2", 500),
    ("TBar8", 6740), ("Welcome10", 7040), ("Notebook", 0),
]
# Catégorie d'XP de chaque effet de bouton (skilltree_xp_sim : small, step, build, lvl, free).
EFFECT_CATEGORY = {"Decor": "small", "Step": "step", "Renfort": "step", "Build": "build", "Hire": "build",
                   "LevelUp": "lvl", "Notebook": "free"}
ID_RE = re.compile(r"^[A-Za-z][A-Za-z0-9_]*$")


def r10(euros):  # euros -> centimes arrondis à 0,10 € (demi vers le haut)
    return int(math.floor(euros * 10 + 0.5)) * 10


def main():
    cfg = load_config()
    results = []

    def chk(label, cond, detail=""):
        results.append(bool(cond))
        print(f" [{'OK' if cond else 'ÉCHEC'}] {label}" + (f" : {detail}" if detail and (VERBOSE or not cond) else ""))

    print(f"Config lue : {os.path.relpath(CONFIG, ROOT)}")

    # 1. Valeurs communes avec la simulation de l'arbre ------------------------------------------------------
    print("\n=== 1. Config = skilltree_xp_sim.py ===")
    xp = cfg["Xp"]
    chk("XP par client (employé, joueur)", (xp["ClientStaff"], xp["ClientManual"]) ==
        (SIM.XP["client_staff"], SIM.XP["client_manual"]))
    pct_map = {"SmallPad": "pct_small", "Step": "pct_step", "Build": "pct_build", "BuildingLevel": "pct_level_up_building",
               "BeautyPoint": "pct_beauty_point", "Objective": "pct_objective", "Star": "pct_star",
               "Mission": "pct_mission", "Chapter": "pct_chapter", "RevenueMilestone": "pct_revenue_milestone"}
    chk("XP « % » (10 sources)", set(xp["Pct"]) == set(pct_map) and all(
        abs(xp["Pct"][k] - SIM.XP[v]) < 1e-12 for k, v in pct_map.items()))
    first_ms = SIM.revenue_milestones(10 ** 6)[:3]
    chk("paliers de recettes 100, 200, 500 € (1-2-5)", [xp["RevenueFirstCents"] * m for m in xp["RevenueSeries"]]
        == [v * 100 for v in first_ms], f"{first_ms}")
    chk("copies qui paient l'XP de construction", xp["MaxCopiesPerType"] == SIM.MAX_COPIES_XP)
    lv = cfg["Level"]
    chk("courbe R(n)", (lv["A"], lv["B"], lv["C"], lv["RoundTo"]) == (SIM.LEVEL["A"], SIM.LEVEL["B"], SIM.LEVEL["C"], 5))
    pts = cfg["Points"]
    chk("points ❄", (pts["PerLevel"], pts["BonusEvery"], pts["PerChapter"]) ==
        (SIM.POINTS["per_level"], SIM.POINTS["bonus_every"], SIM.POINTS["per_chapter"]))
    tree = cfg["Tree"]
    chk("ouverture de l'arbre (niveau 3)", tree["OpenLevel"] == SIM.TREE_OPEN_LEVEL)
    chk("ouverture des 7 branches jouables", all(tree["BranchOpenLevel"][b] == SIM.BRANCH_OPEN[b] for b in SIM.BRANCHES)
        and tree["VillageAvailable"] is False)
    chk("étages II et III (10, 30)", (tree["StageLevel"]["II"], tree["StageLevel"]["III"]) ==
        (SIM.STAGE_LEVEL[2], SIM.STAGE_LEVEL[3]))
    chk("niveaux des signatures A / B", all(tree["SignatureLevel"][b] == [SIM.SIG_A_LEVEL[b], SIM.SIG_B_LEVEL[b]]
                                            for b in SIM.SIG_A_LEVEL))
    chk("coûts (étage 1, signature 2, maîtrise 1)", (tree["Cost"]["Stage"], tree["Cost"]["Signature"],
                                                    tree["Cost"]["Mastery"]) == (SIM.COST[1], SIM.COST["SA"], SIM.MASTERY_COST))
    days = cfg["Daily"]["FirstWeek"]  # DEC-146 : 1re semaine (argent inchangé) ; Days = semaine générée
    sim_days = [(d["day"], d.get("moneyMinutes", 0), d.get("moneyMinCents", 0) / 100) for d in days]
    chk("cadeau du jour (minutes de RR, planchers)", sim_days == [(d, m, f) for d, m, f, _ in SIM.DAILY])
    # DEC-156 point 3 (créateur, 2026-12-11) : la cagnotte de Steve (20 €) est retirée du tout 1er cadeau.
    chk("cadeau : 20 h, rien perdu, 1er jour sans cagnotte (DEC-156)", cfg["Daily"]["CooldownSeconds"] == 72000 and
        cfg["Daily"]["ResetOnMiss"] is False and cfg["Daily"]["FirstEverDay1Cents"] == 0)
    post_of = {"Guichet des forfaits": "Tickets", "Location": "Rental", "Buvette": "Bar"}
    for name, e in SIM.EMPLOYEES.items():
        st = cfg["Staff"][post_of[name]]
        rap = [math.floor(e["rap"][0] * e["rap"][1] ** k + 0.5) * 100 for k in range(5)]
        ama = [math.floor(e["ama"][0] * e["ama"][1] ** k + 0.5) * 100 for k in range(5)]
        # DEC-064 : les 5 premières pastilles = simulation de l'arbre ; 16 au plus par qualité (schéma).
        chk(f"employé {post_of[name]} (embauche, Rapidité, Amabilité, Renfort ; 5 premières pastilles)",
            st["HireCost"] == e["hire"] * 100 and st["SpeedSteps"][:5] == rap and st["KindnessSteps"][:5] == ama
            and st["ExtraSteps"] == [p * 100 for p in e["ren"]] and st["BaseRatePerMinute"] == e["base"]
            and all(len(st[f]) <= 16 for f in ("SpeedSteps", "KindnessSteps", "ExtraSteps")))

    # 2. Boutons au sol ---------------------------------------------------------------------------------------
    print("\n=== 2. Boutons au sol (Pads) ===")
    pads = cfg["Pads"]
    by_id = {p["id"]: p for p in pads}
    work = [p for p in pads if p["lane"] == "Work"]
    small = [p for p in pads if p["lane"] == "Small"]
    chk("43 boutons : 33 chantiers + 10 petits plus", (len(pads), len(work), len(small)) == (43, 33, 10),
        f"{len(pads)} = {len(work)} + {len(small)}")
    chk("identifiants uniques, format ^%a[%w_]*$, ≤ 24", len(by_id) == len(pads) and all(
        ID_RE.match(p["id"]) and len(p["id"]) <= 24 for p in pads))
    # DEC-108 : les plaques 1 et 2 (piste et téléski d'Émile) peuvent être « Offert » (0 €, départ à 10 €).
    free_ok = {"Notebook"} | ({"OpenSlope", "OpenTBar"} if by_id.get("OpenSlope", {}).get("price") == 0 else set())
    chk("prix en centimes entiers > 0 (0 pour le carnet, et pour les plaques 1-2 « Offert » de DEC-108)", all(
        isinstance(p["price"], int) and (p["price"] > 0) != (p["effect"] == "Notebook" or p["id"] in free_ok - {"Notebook"})
        for p in pads))
    chk("maintien 0,5 s au-delà de 50 €, sinon 0", all(
        p["holdSeconds"] == (0.5 if p["price"] > 5000 else 0) for p in pads))
    chk("carnet d'Émile : dernier chantier, gratuit", work[-1]["effect"] == "Notebook" and work[-1]["price"] == 0
        and sum(p["effect"] == "Notebook" for p in pads) == 1)
    chk("petits plus entre 2 et 15 €", all(200 <= p["price"] <= 1500 and p["effect"] == "Decor" for p in small))
    work_index = {p["id"]: i for i, p in enumerate(work)}
    chk("chaque `requires` désigne un chantier", all(r in work_index for p in pads for r in (p.get("requires") or [])))
    chk("champs par effet (target/line/post)", all(
        (p["effect"] in ("Build", "Step", "LevelUp", "Decor")) == bool(p.get("target"))
        and (p["effect"] == "Step") == bool(p.get("line"))
        and (p["effect"] in ("Hire", "Renfort")) == bool(p.get("post")) and p.get("spot") for p in pads))

    # 3. Parcours conseillé jouable avec un bouton visible par voie -------------------------------------------------
    # DEC-108 (2026-12-09) : tant que la Config garde l'ordre v4, on contrôle le parcours v4 ; dès que le Lead applique
    # l'ordre de l'accueil recalibré (economy_onboarding_sim.PROPOSAL), on contrôle CE parcours-là (prix et conditions
    # de la proposition, ordre d'achat rejoué par la simulation de l'accueil).
    import economy_onboarding_sim as ONB  # import tardif : ce module importe lui-même celui-ci
    dec108 = [p["id"] for p in work] == ONB.PROPOSAL["work"]
    if dec108:
        print("\n=== 3. Parcours de l'accueil recalibré (DEC-108, economy_onboarding_sim.py) ===")
        sc108 = ONB.build_scenario(cfg, pads, True)
        res108 = ONB.simulate(sc108)
        order = [(pid, price) for _, pid, price, *_ in res108["log"] if pid != "LookCounter"]
        chk("mêmes 43 boutons et mêmes prix que la proposition DEC-108",
            sorted((p["id"], p["price"]) for p in pads) == sorted((i, sc108["by_id"][i]["price"]) for i in by_id),
            ", ".join(f"{p['id']} {p['price']}/{sc108['by_id'][p['id']]['price']}" for p in pads
                      if p["price"] != sc108["by_id"][p["id"]]["price"]))
        chk("conditions des petits plus = proposition DEC-108", all(
            (by_id[i].get("requires") or []) == r for i, r in ONB.PROPOSAL["requires"].items()))
        chk("la simulation de l'accueil achète les 43 boutons jusqu'au carnet", len(order) == 43 and
            order[-1][0] == "Notebook")
        # DEC-110 (2026-12-09) : valeurs de l'accueil hors des Pads (Config/Economy, cadeau du jour), contrôle Config <-> sim.
        eco_src = open(ECONOMY, encoding="utf-8").read()
        start_m = re.search(r"\n\tStartingBalance = ([\d_]+)", eco_src)
        start_c = int(start_m.group(1).replace("_", "")) if start_m else None
        chk("DEC-108 : Economy.StartingBalance = départ de la proposition (10 €)",
            start_c == ONB.PROPOSAL["start_cents"], f"{start_c} / {ONB.PROPOSAL['start_cents']}")
        objs = {m.group(1): int(m.group(2).replace("_", "")) for m in re.finditer(
            r'id = "(\w+)".*?reward = ([\d_]+)', eco_src.split("\tObjectives = {", 1)[1], re.S)}
        obj_of = {"OpenSlope": "TraceSlope", "OpenTBar": "OpenStation", "RentalCabin": "BuildRental",
                  "CafeCrepes": "BuildCafe"}
        chk("DEC-108 : primes Economy.Objectives des 4 plaques = proposition (5, 10, 5, 40 €)", all(
            objs.get(o) == ONB.PROPOSAL["primes"][p] for p, o in obj_of.items()),
            ", ".join(f"{o} {objs.get(o)}/{ONB.PROPOSAL['primes'][p]}" for p, o in obj_of.items()))
        chk("DEC-110 A : cadeau du jour 1 sans Vitesse (remplacée par le bonnet de Steve)",
            cfg["Daily"]["FirstWeek"][0].get("speedSeconds") is None)
        repair = [pid for pid, _ in order if pid in ONB.REPAIR]
        chk("grande réparation dans l'ordre pylône, câble, gare ; TBar6 (gare) en dernier (HeritageLiftRules.RepairPad)",
            repair == list(ONB.REPAIR) and ONB.REPAIR[-1] == "TBar6" and [p["id"] for p in work].index("TBar6") ==
            max([p["id"] for p in work].index(i) for i in ONB.REPAIR), " -> ".join(repair))
    else:
        print("\n=== 3. Parcours conseillé v4 (étude §4.3 a) ===")
        order = V4_ORDER
        chk("mêmes 43 boutons et mêmes prix que la timeline v4",
            sorted((p["id"], p["price"]) for p in pads) == sorted(V4_ORDER))
        cats = [c for _, c in SIM.parse_purchases()][:43]
        mine = [EFFECT_CATEGORY[by_id[i]["effect"]] for i, _ in V4_ORDER]
        chk("catégories d'XP = skilltree_xp_sim.V4_PURCHASES (43 premiers achats)", cats == mine,
            ", ".join(f"{i}:{a}/{b}" for (i, _), a, b in zip(V4_ORDER, cats, mine) if a != b))
    bought, heads, ok_seq, bad = set(), {"Work": 0, "Small": 0}, True, ""
    lanes = {"Work": work, "Small": small}
    for pid, _ in order:
        p = by_id[pid]
        lane = lanes[p["lane"]]
        head = lane[heads[p["lane"]]] if heads[p["lane"]] < len(lane) else None
        reqs_ok = all(r in bought for r in (p.get("requires") or []))
        if head is not p or not reqs_ok:
            ok_seq, bad = False, f"{pid} (tête de voie : {head and head['id']}, requires : {reqs_ok})"
            break
        heads[p["lane"]] += 1
        bought.add(pid)
    chk("chaque achat est la tête de sa voie (un chantier et un petit plus visibles)", ok_seq, bad)
    total = sum(p["price"] for p in pads)
    if dec108:
        chk("DEC-108 + v1.4 : plaques payées = 934,80 € (929,80 € de DEC-108 + 5 € sur Welcome2, ACCUEIL_10_MIN §14)", total == 93480,
            f"{total / 100:.2f} €")
    else:
        chk("total des 43 boutons = 1 101,40 € (somme des 13 tranches de la timeline v4)", total == 110140,
            f"{total / 100:.2f} €")

    # 4. Cohérence boutons <-> sous-améliorations <-> employés ------------------------------------------------
    print("\n=== 4. Boutons = pastilles des objets (ARBRE §3.3) ===")
    ups = cfg["Upgrades"]
    taken = {}
    ok4, bad4 = True, []
    for pid, _ in order:
        p = by_id[pid]
        if p["effect"] == "Step":
            lines = {ln["id"]: ln for ln in ups[p["target"]]["lines"]}
            key = (p["target"], p["line"])
            k = taken.get(key, 0)
            ln = lines.get(p["line"])
            if ln is None or k >= len(ln["steps"]) or ln["steps"][k] != p["price"]:
                ok4 = False
                bad4.append(pid)
            taken[key] = k + 1
        elif p["effect"] == "LevelUp":
            if ups[p["target"]]["levels"][0]["price"] != p["price"]:
                ok4 = False
                bad4.append(pid)
        elif p["effect"] == "Hire":
            ok4 &= cfg["Staff"][p["post"]]["HireCost"] == p["price"]
        elif p["effect"] == "Renfort":
            ok4 &= cfg["Staff"][p["post"]]["ExtraSteps"][0] == p["price"]
    chk("Step = pastille suivante de sa ligne ; LevelUp = prix du niveau ; Hire / Renfort = Staff", ok4, ", ".join(bad4))
    welcome = [s for ln in ups["WelcomeSign"]["lines"] for s in zip(ln["steps"], ln["perStep"])]
    late = sorted(s[0] for s in welcome if s[1] == 0.15) == [10900, 16900, 26200, 40600, 63000]
    if dec108:
        # DEC-108 : les 10 pastilles des boutons = prix de la proposition ; +40 % pour Welcome1-3, +23,18 % ensuite
        # (produit 11,808 contre 1,28¹⁰ = 11,806 : même station au carnet).
        pads_w = {p["id"]: p for p in pads if p["effect"] == "Step" and p["target"] == "WelcomeSign"}
        taken_w, ok_w = {}, True
        for pid, _ in order:
            p = pads_w.get(pid)
            if p is None:
                continue
            ln = next(x for x in ups["WelcomeSign"]["lines"] if x["id"] == p["line"])
            k = taken_w.get(p["line"], 0)
            taken_w[p["line"]] = k + 1
            ok_w &= abs(ln["perStep"][k] - ONB.PROPOSAL["arrivals"][pid]) < 1e-9
        chk("« Faire venir du monde » (DEC-108) : 10 pastilles des boutons aux effets de la proposition, puis 5 à +15 %",
            ok_w and len(pads_w) == 10 and late)
    else:
        first10 = sorted(s for s in welcome if s[1] == 0.28)
        chk("« Faire venir du monde » : 10 pastilles à +28 % (boutons) puis 5 à +15 % (109 à 630 €)",
            len(first10) == 10 and late
            and sorted(s[0] for s in first10) == sorted(r10(3 * 1.42 ** k) for k in range(10)))
    tbar = [s for ln in ups["TBar"]["lines"] if ln["effect"] == "LiftCapacity"
            for s, a in zip(ln["steps"], ln["perStep"]) if a == 0.25]  # DEC-064 : les nouvelles valent +2,5 %
    if dec108:
        chk("téléski (DEC-108) : 9 paliers +25 %, prix ronds 5, 7, 10 € et réparation 35, 50, 75 €", sorted(tbar) ==
            [500, 700, 1000, 1520, 2210, 3500, 5000, 7500, 9770])
    else:
        chk("téléski : 9 paliers +25 % (5 € × 1,45ⁿ, valeurs de l'étude)", sorted(tbar) ==
            [500, 720, 1050, 1520, 2210, 3200, 4650, 6740, 9770])

    # 5. Sous-améliorations -------------------------------------------------------------------------------------
    print("\n=== 5. Sous-améliorations (Upgrades, ARBRE §3.4) ===")
    kinds = {"WelcomeSign", "TBar", "Counter", "Rental", "Cafe", "SmallSpots", "Chair", "Groomer"}  # Groomer : DEC-085
    chk("8 genres (UpgradeTargetKind)", set(ups) == kinds and all(ups[k]["kind"] == k for k in ups))
    chk("familles de remise", {k: ups[k]["family"] for k in ups} == {
        "WelcomeSign": "None", "TBar": "Lifts", "Counter": "None", "Rental": "Services", "Cafe": "Services",
        "SmallSpots": "Services", "Chair": "Lifts", "Groomer": "None"})
    all_lines = [(k, ln) for k in ups for ln in ups[k]["lines"]]
    chk("steps et perStep de même longueur, centimes entiers multiples de 10, croissants", all(
        len(ln["steps"]) == len(ln["perStep"]) and all(isinstance(s, int) and s > 0 and s % 10 == 0 for s in ln["steps"])
        and ln["steps"] == sorted(ln["steps"]) for _, ln in all_lines))
    chk("identifiants de ligne valides (≤ 16) et uniques par genre", all(
        ID_RE.match(ln["id"]) and len(ln["id"]) <= 16 for _, ln in all_lines) and all(
        len({ln["id"] for ln in ups[k]["lines"]}) == len(ups[k]["lines"]) for k in ups))
    ok_lv = True
    for k in ups:
        counted = sum(len(ln["steps"]) for ln in ups[k]["lines"] if ln["countsForLevel"])
        prev = 0
        for lvl in sorted(ups[k]["levels"], key=lambda x: x["level"]):
            # DEC-064 : barres cumulées croissantes (téléski 12, 30, 45), réalisables (<= pastilles qui comptent).
            ok_lv &= prev < lvl["stepsRequired"] <= counted and isinstance(lvl["price"], int)
            prev = lvl["stepsRequired"]
    tbar_levels = [(lv["level"], lv["price"], lv["stepsRequired"]) for lv in ups["TBar"]["levels"]]
    chk("barres « Niveau n : x / N » croissantes et réalisables (téléski 2, 3, 4 : 12, 30, 45 pastilles)", ok_lv and
        tbar_levels == [(2, 15000, 12), (3, 300000, 30), (4, 1500000, 45)], f"{tbar_levels}")
    series = {
        ("Cafe", "Terrace"): [r10(50 * 1.4 ** n) for n in range(8)],
        ("Rental", "Gear"): [r10(60 * 1.4 ** n) for n in range(6)],
        ("SmallSpots", "Common"): [r10(70 * 1.4 ** n) for n in range(10)],
        ("Chair", "Seats"): [r10(120 * 1.3 ** n) for n in range(8)],
    }
    chk("séries × 1,4ⁿ / × 1,3ⁿ (arrondies à 0,10 €, début des lignes allongées par DEC-064)", all(
        next(ln for ln in ups[k]["lines"] if ln["id"] == lid)["steps"][:len(v)] == v for (k, lid), v in series.items()))
    chk("télésiège : 3 sections = 1 200 € (prix total de l'alpha inchangé)",
        sum(next(ln for ln in ups["Chair"]["lines"] if ln["id"] == "Sections")["steps"]) == 120000)
    caps = tree["Caps"]
    chk("plafonds du Village fixés (DEC-047)", (caps["VillageShopShare"], caps["VillageWalk"], caps["VillageSatisfaction"],
                                               caps["VillagePartySatisfaction"], caps["VillageBeauty"]) == (12, 0.15, 3, 2, 0.10))
    if VERBOSE:
        for k in ups:
            for ln in ups[k]["lines"]:
                print(f"   {k}.{ln['id']} : {sum(ln['steps']) / 100:,.2f} € en {len(ln['steps'])} pastilles".replace(",", " "))

    # 6. Petits endroits construits (B6) ------------------------------------------------------------------------
    print("\n=== 6. Petits endroits construits (B6, CONSTRUCTION_ENCADREE §5.5) ===")
    spots = cfg.get("SmallSpots") or {}
    # Étude §4.4 / ARBRE §3.4 : (ancienne ligne, prix de construction, part en points, recette par achat), centimes.
    study = {"KidsSledRun": ("Sled", 8000, 30, 100), "PhotoSpot": ("Photo", 6000, 20, 200),
             "SkiLockers": ("Lockers", 4000, 50, 50), "MulledWineStand": ("MulledWine", 30000, 25, 400)}
    chk("SmallSpots = 4 genres de l'étude (luge 80 €, photo 60 €, casiers 40 €, vin chaud 300 € ; parts et recettes)",
        {k: (v["Line"], v["Cost"], v["SharePoints"], v["PriceCents"]) for k, v in spots.items()} == study)
    small_lines = {ln["id"]: ln for ln in ups["SmallSpots"]["lines"]}
    bad6 = []
    for kind, v in spots.items():
        ln = small_lines.get(v["Line"])
        if ln is not None and not (ln["steps"] == [v["Cost"]] and (ln.get("minLevel") or 0) >= 99):
            bad6.append(f"{v['Line']} (prix {ln['steps']}, minLevel {ln.get('minLevel')})")
    chk("anciennes lignes « Opens » : absentes, ou miroir du prix et jamais achetables (minLevel >= 99)", not bad6,
        ", ".join(bad6))
    chk("aucune ligne « Opens » achetable dans Upgrades.SmallSpots", all(
        (ln.get("minLevel") or 0) >= 99 for ln in ups["SmallSpots"]["lines"] if ln["effect"] == "Opens"))
    common = sum(sum(ln["perStep"]) for ln in ups["SmallSpots"]["lines"] if ln["effect"] == "SmallShare")
    tree_cap = tree["Caps"]["SmallShare"]
    share_max = cfg.get("SmallSpotShareMax", 0)
    worst = max((v["SharePoints"] for v in spots.values()), default=0) + common + tree_cap
    chk(f"part maximale atteignable {worst} points (base + Common {common} + arbre {tree_cap}) <= SmallSpotShareMax "
        f"{share_max} <= 100", bool(spots) and worst <= share_max <= 100)
    eco = open(ECONOMY, encoding="utf-8").read()
    block = eco[eco.index("RefundCeilings = {"):]
    block = block[:block.index("}")]
    ceilings = {k: int(v.replace("_", "")) for k, v in re.findall(r"(\w+)\s*=\s*([\d_]+)", block)}
    chk("Economy.RefundCeilings >= prix de construction des 4 petits endroits", all(
        ceilings.get(k, 0) >= v["Cost"] for k, v in spots.items()), f"{ {k: ceilings.get(k) for k in spots} }")

    print("\nRésultat :", f"TOUS LES CONTRÔLES PASSENT ({len(results)})" if all(results) else
          f"AU MOINS UN CONTRÔLE ÉCHOUE ({results.count(False)} sur {len(results)})")
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
