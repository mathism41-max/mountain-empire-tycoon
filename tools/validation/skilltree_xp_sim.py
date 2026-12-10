"""Arbre de compétences et XP du joueur (Mountain Empire Tycoon, DEC-045).

Propriétaire : game-economy-designer. Référence : docs/design/ARBRE_COMPETENCES_XP.md.
Usage (depuis n'importe quel dossier) : py -I -X utf8 tools/validation/skilltree_xp_sim.py [-v]
Python 3 standard, sans dépendance. Résultat déterministe (aucun tirage au hasard).

Ce que le script fait :
1. 0 à 25 min : rejoue la courbe « v4 » de l'étude (docs/design/ETUDE_TYCOONS_ROBLOX.md §4.3 :
   skieurs servis minute par minute, les 67 achats du parcours conseillé avec leur heure).
2. Après 25 min : modèle d'activité par scénario (prudent, central, rapide), car l'économie de l'alpha
   n'est pas encore re-simulée avec la refonte. Ce sont des HYPOTHÈSES écrites ci-dessous, pas un miroir du serveur.
3. Calcule l'XP (sources et garde-fous du document), les niveaux, les points, l'achat des nœuds de l'arbre,
   et vérifie que le rythme reste constant (contrôles en fin de sortie).
4. Contrôles anti-abus (construire/démolir, décor en boucle, Fête, absence) et chiffres des maquettes
   (cadeau du jour, employés).
"""

from __future__ import annotations

import math
import sys

VERBOSE = "-v" in sys.argv

# ---------------------------------------------------------------------------
# 1. Valeurs proposées (à reporter dans Config par le Lead). XP en entiers.
# ---------------------------------------------------------------------------
LEVEL = {
    "A": 36.0,       # XP du niveau n -> n+1 : R(n) = arrondi à 5 de A * n ** B + C
    "B": 0.80,
    "C": 44.0,
}
POINTS = {
    "per_level": 1,          # 1 point de compétence par niveau gagné
    "bonus_every": 10,       # +1 point en plus à chaque niveau multiple de 10
    "per_chapter": 1,        # +1 point par chapitre de l'histoire terminé
}
# Sources d'XP. "pct" = part du niveau en cours (R(niveau actuel)), arrondie au-dessus, minimum 1.
XP = {
    "client_staff": 1,        # client qui paie, encaissé par un employé
    "client_manual": 3,       # client encaissé par le joueur lui-même (action directe ×3)
    "pct_small": 0.02,        # petit plus au sol (décor, vestige) pendant le Réveil
    "pct_step": 0.05,         # pastille de sous-amélioration, palier, qualité d'employé
    "pct_build": 0.15,        # nouvel objet (bâtiment, remontée, piste, section, embauche) : record par type
    "pct_level_up_building": 0.30,  # bâtiment qui passe au niveau supérieur
    "pct_beauty_point": 0.01, # par point de beauté gagné au-dessus du record du lieu
    "pct_objective": 0.20,    # objectif du journal
    "pct_star": 0.50,         # étoile (réputation, Guide des Neiges)
    "pct_mission": 0.30,      # mission de l'histoire
    "pct_chapter": 0.50,      # fin de chapitre (en plus du point)
    "pct_revenue_milestone": 0.25,  # palier de recettes cumulées des skieurs (1-2-5)
}
MAX_COPIES_XP = 3            # XP de construction : au plus les 3 premières copies d'un même type (record)
CARNET_AT = 12 * 60 + 41      # le carnet d'Émile (s) : construction libre, fin du chapitre 1
TREE_OPEN_LEVEL = 3           # l'arbre s'ouvre au niveau 3 (≈ 4 min), une branche à la fois

# ---------------------------------------------------------------------------
# 2. L'arbre : 7 branches actives de 16 nœuds + Village (16, verrouillée).
#    Chaîne de 14 nœuds (étages I : 1-6, II : 7-11, III : 12-14) + 2 signatures (SA après le 6e, SB après le 14e).
# ---------------------------------------------------------------------------
BRANCHES = ["ACC", "REM", "PIS", "SER", "EQU", "EVE", "REP"]
# Arbre v2 (DEC-074, validé DEC-080, ARBRE_COMPETENCES_XP.md §3.7), 2026-12-09.
# v1 (DEC-046) : A 15/20/25/30/35/40/45/50 ; B 60/70/80/90/100/110/120/130.
SIG_A_LEVEL = {"ACC": 10, "REM": 14, "PIS": 16, "SER": 14, "EQU": 18, "EVE": 22, "REP": 26, "VIL": 50}
SIG_B_LEVEL = {"ACC": 40, "REM": 50, "PIS": 50, "SER": 70, "EQU": 60, "EVE": 60, "REP": 70, "VIL": 130}
STAGE_LEVEL = {1: 1, 2: 10, 3: 30}
# Ouverture des branches : Accueil au niveau 3, puis une nouvelle branche par palier de niveau (3 visibles vers 10 min, comme la maquette).
BRANCH_OPEN = {"ACC": 3, "REM": 5, "SER": 7, "PIS": 10, "EQU": 13, "EVE": 16, "REP": 20, "VIL": 1}
COST = {1: 1, 2: 1, 3: 1, "SA": 2, "SB": 2}
MASTERY_COST = 1


def stage_of(i: int) -> int:
    return 1 if i <= 6 else (2 if i <= 11 else 3)


def build_nodes(branches):
    nodes = []
    for b in branches:
        for i in range(1, 15):
            st = stage_of(i)
            nodes.append({"id": f"{b}-{i:02d}", "b": b, "i": i, "kind": st, "cost": COST[st],
                          "lvl": max(STAGE_LEVEL[st], BRANCH_OPEN[b]), "pre": f"{b}-{i - 1:02d}" if i > 1 else None})
        nodes.append({"id": f"{b}-SA", "b": b, "i": 6.5, "kind": "SA", "cost": COST["SA"],
                      "lvl": SIG_A_LEVEL[b], "pre": f"{b}-06"})
        nodes.append({"id": f"{b}-SB", "b": b, "i": 14.5, "kind": "SB", "cost": COST["SB"],
                      "lvl": SIG_B_LEVEL[b], "pre": f"{b}-14"})
    return nodes


def R(n: int) -> int:
    v = LEVEL["A"] * n ** LEVEL["B"] + LEVEL["C"]
    return int(5 * round(v / 5))


# ---------------------------------------------------------------------------
# 3. Données 0-25 min : modèle v4 de l'étude (exécuté le 2026-12-07, flow4.py, parcours conseillé).
# ---------------------------------------------------------------------------
V4_SERVED = [1, 4, 4, 5, 6, 6, 7, 10, 10, 11, 14, 14, 16, 20, 24, 24, 24, 25, 30, 30, 31, 31, 31, 30, 31]
V4_EUR = [6.50, 26.00, 26.00, 33.25, 40.50, 41.10, 50.85, 75.50, 76.82, 87.64, 113.68, 113.68, 129.92,
          163.44, 214.80, 225.20, 253.13, 266.69, 327.02, 339.26, 362.77, 374.64, 380.20, 376.04, 393.08]
V4_MANUAL_CUM = [1, 5, 9, 14, 20, 21, 21, 21, 22, 23, 23, 23, 23, 23, 23, 23, 23, 23, 24, 24, 25, 25, 26, 26, 27]
# (heure "m:ss", catégorie) des 67 achats. small = petit plus ; step = palier/pastille ; build = nouvel objet ;
# lvl = niveau de bâtiment ; free = carnet (aucune XP d'achat).
# 2026-12-07 : catégories alignées sur Config/EconomyProgression.Pads (crêpes 5:38 = buvette restaurée, nouvel objet ;
# comptoir 6:32 = pastille de la buvette). Contrôle : tools/validation/economy_progression_check.py.
V4_PURCHASES = """0:10 build;0:14 build;0:18 build;0:22 step;0:26 small;0:30 step;0:34 step;0:38 small;0:48 step;
1:07 small;1:25 step;1:42 step;2:14 step;2:18 small;2:41 step;3:21 step;3:47 step;4:19 step;4:23 small;
5:09 build;5:38 build;6:08 step;6:32 step;6:36 step;6:40 small;6:55 step;7:21 step;7:57 step;8:33 lvl;
8:45 small;9:25 step;9:37 lvl;10:00 step;10:04 small;10:31 build;10:56 step;11:21 step;11:30 small;
11:55 build;11:59 small;12:33 step;12:37 step;12:41 free;13:44 build;14:01 build;14:14 build;14:36 build;
14:49 step;15:54 build;16:11 step;16:26 step;17:34 build;17:54 step;18:11 step;18:27 build;18:52 step;
19:06 step;19:18 step;19:51 step;20:13 step;20:28 step;20:59 step;21:27 step;21:48 step;22:49 step;
23:24 step;23:55 step"""
# Objectifs (primes de l'étude aux paliers de skieurs servis : 30, 60, 100, 150, 200, 300) et étoiles.
EARLY_OBJECTIVES = [400, 600, 780, 900, 1020, 1260]       # secondes (d'après le cumul de servis v4)
EARLY_STARS = [600, 840, 1080]                             # 1, 2, 3 étoiles (ordre de grandeur GDD §10)
EARLY_MISSIONS = [60, 309, 540]                            # chapitre 1 : missions 1.1 à 1.3
CHAPTER1_END = CARNET_AT                               # fin du chapitre 1 = le carnet d'Émile


def parse_purchases():
    out = []
    for tok in V4_PURCHASES.replace("\n", "").split(";"):
        tm, cat = tok.strip().split(" ")
        m, s = tm.split(":")
        out.append((int(m) * 60 + int(s), cat))
    return out


# ---------------------------------------------------------------------------
# 4. Hypothèses après 25 min (par scénario). t en minutes.
# ---------------------------------------------------------------------------
SCENARIOS = {
    # c_exp : skieurs servis/min = 31 × (t/25)^c_exp ; p0, p_exp : pastilles/min = p0 × (t/25)^p_exp
    # build : nouveaux objets/min ; lvl : niveaux de bâtiment/min ; beauty : points de beauté record/min
    # manual : part des clients servis à la main ; obj_every : minutes entre objectifs ; story : missions faites
    # i_exp : revenu €/min = 393 × (t/25)^i_exp
    "prudent": dict(c_exp=0.40, p0=1.6, p_exp=-0.30, build=0.08, lvl=0.02, beauty=0.30, manual=0.02,
                    obj_every=(8, 14), story=False, i_exp=0.7),
    "central": dict(c_exp=0.60, p0=1.9, p_exp=-0.15, build=0.12, lvl=0.03, beauty=0.50, manual=0.05,
                    obj_every=(6, 10), story=True, i_exp=0.9),
    "rapide": dict(c_exp=0.80, p0=2.2, p_exp=-0.05, build=0.15, lvl=0.04, beauty=0.70, manual=0.10,
                   obj_every=(5, 8), story=True, i_exp=1.1),
}
LATE_STARS_MIN = [60, 150, 300, 540]      # 4e à 7e étoile (Guide des Neiges, alpha) : hypothèse
MISSION_EVERY_MIN = 12                     # D13 : missions de 5 à 15 min
CHAPTER_EVERY_MIN = 120                    # D13 : ≈ 2 h par chapitre
VILLAGE_OPENS_MIN = 30                     # DEC-043 : 20 à 30 min (quand le village existera)


def revenue_milestones(limit=1e9):
    out, k = [], 0
    while True:
        for m in (1, 2, 5):
            v = m * 10 ** (k + 2)
            if v > limit:
                return out
            out.append(v)
        k += 1


# ---------------------------------------------------------------------------
# 5. Simulation
# ---------------------------------------------------------------------------
def simulate(scn_name: str, horizon_min: int = 600, village: bool = False, tree_policy="cheapest"):
    scn = SCENARIOS[scn_name]
    branches = BRANCHES + (["VIL"] if village else [])
    nodes = build_nodes(branches)
    owned, owned_t = set(), []
    st = {"xp": 0, "lvl": 1, "pts": 0, "spent": 0, "xp_by": {}, "levels_t": [], "mastery": 0}
    cum_eur = 0.0
    milestones = revenue_milestones()
    mi = 0

    def add_xp(src, amount):
        st["xp"] += amount
        st["xp_total"] = st.get("xp_total", 0) + amount
        st["xp_by"][src] = st["xp_by"].get(src, 0) + amount

    def add_pct(src, pct, count=1.0):
        # count peut être fractionnaire (taux) : on compte la valeur moyenne
        add_xp(src, max(1, math.ceil(pct * R(st["lvl"]))) * count)

    def level_check(t):
        while st["xp"] >= R(st["lvl"]):
            st["xp"] -= R(st["lvl"])
            st["lvl"] += 1
            gain = POINTS["per_level"] + (1 if st["lvl"] % POINTS["bonus_every"] == 0 else 0)
            st["pts"] += gain
            st["levels_t"].append((t, st["lvl"]))

    def available(t):
        res = []
        for n in nodes:
            if n["id"] in owned:
                continue
            if n["b"] == "VIL" and t < VILLAGE_OPENS_MIN * 60:
                continue
            if n["pre"] and n["pre"] not in owned:
                continue
            if st["lvl"] < n["lvl"]:
                continue
            res.append(n)
        return res

    def spend(t):
        if st["lvl"] < TREE_OPEN_LEVEL:
            return
        while True:
            av = available(t)
            if not av:
                # arbre fini (ou rien d'ouvert) : maîtrise si une branche est complète
                complete = any(all(n["id"] in owned for n in nodes if n["b"] == b) for b in branches)
                if complete and st["pts"] >= MASTERY_COST:
                    st["pts"] -= MASTERY_COST
                    st["mastery"] += 1
                    owned_t.append((t, "MAI", MASTERY_COST))
                    continue
                return
            sigs = [n for n in av if n["kind"] in ("SA", "SB")]
            if sigs:  # une signature ouverte : le joueur garde ses points pour elle
                n = sigs[0]
            else:
                # le moins cher, puis l'étage le plus bas, puis la branche la moins avancée
                prog = {b: sum(1 for x in owned if x.startswith(b)) for b in branches}
                n = min(av, key=lambda x: (x["cost"], x["i"], prog[x["b"]]))
            if st["pts"] < n["cost"]:
                return
            st["pts"] -= n["cost"]
            st["spent"] += n["cost"]
            owned.add(n["id"])
            owned_t.append((t, n["id"], n["cost"]))

    purchases = parse_purchases()
    pi = 0
    dt = 5
    acc = {}  # accumulateurs de taux (événements fractionnaires)

    def tick_rate(key, rate_per_min):
        acc[key] = acc.get(key, 0.0) + rate_per_min * dt / 60.0
        n = int(acc[key])
        acc[key] -= n
        return n

    obj_next = None
    stars_late = [m * 60 for m in LATE_STARS_MIN]
    early_events = sorted([(s, "objective") for s in EARLY_OBJECTIVES] + [(s, "star") for s in EARLY_STARS]
                          + [(s, "mission") for s in EARLY_MISSIONS] + [(CHAPTER1_END, "chapter")])
    ei = 0
    next_mission = None
    next_chapter = None
    snapshots = {}
    marks = [10, 25, 60, 80, 180, 600]
    for t in range(0, horizon_min * 60 + dt, dt):
        tm = t / 60.0
        # --- clients servis et recettes
        if tm < 25:
            mi_ = min(int(tm), 24)
            served = V4_SERVED[mi_] * dt / 60.0
            manual_in_min = V4_MANUAL_CUM[mi_] - (V4_MANUAL_CUM[mi_ - 1] if mi_ > 0 else 0)
            manual = manual_in_min * dt / 60.0
            eur = V4_EUR[mi_] * dt / 60.0
        else:
            served = 31 * (tm / 25) ** scn["c_exp"] * dt / 60.0
            manual = served * scn["manual"]
            eur = 393 * (tm / 25) ** scn["i_exp"] * dt / 60.0
        add_xp("clients", (served - manual) * XP["client_staff"] + manual * XP["client_manual"])
        cum_eur += eur
        while mi < len(milestones) and cum_eur >= milestones[mi]:
            add_pct("paliers de recettes", XP["pct_revenue_milestone"])
            mi += 1
        # --- achats
        if tm < 25:
            while pi < len(purchases) and purchases[pi][0] <= t:
                cat = purchases[pi][1]
                key = {"small": "pct_small", "step": "pct_step", "build": "pct_build",
                       "lvl": "pct_level_up_building"}.get(cat)
                if key:
                    add_pct("achats", XP[key])
                pi += 1
        else:
            steps = tick_rate("step", scn["p0"] * (tm / 25) ** scn["p_exp"])
            for _ in range(steps):
                add_pct("achats", XP["pct_step"])
            for _ in range(tick_rate("build", scn["build"])):
                add_pct("achats", XP["pct_build"])
            for _ in range(tick_rate("lvl", scn["lvl"])):
                add_pct("achats", XP["pct_level_up_building"])
            for _ in range(tick_rate("beauty", scn["beauty"])):
                add_pct("beauté", XP["pct_beauty_point"])
        # --- objectifs, étoiles, histoire
        while ei < len(early_events) and early_events[ei][0] <= t:
            kind = early_events[ei][1]
            if kind == "objective":
                add_pct("objectifs", XP["pct_objective"])
            elif kind == "star":
                add_pct("étoiles", XP["pct_star"])
            elif kind == "mission":
                if scn["story"] or True:  # le chapitre 1 se joue avec les boutons (tout le monde)
                    add_pct("histoire", XP["pct_mission"])
            elif kind == "chapter":
                add_pct("histoire", XP["pct_chapter"])
                st["pts"] += POINTS["per_chapter"]
            ei += 1
        if tm >= 25:
            if obj_next is None:
                obj_next = 25 * 60
            if t >= obj_next:
                add_pct("objectifs", XP["pct_objective"])
                gap = scn["obj_every"][0] if tm < 180 else scn["obj_every"][1]
                obj_next = t + gap * 60
            while stars_late and stars_late[0] <= t:
                add_pct("étoiles", XP["pct_star"])
                stars_late.pop(0)
            if scn["story"]:
                if next_mission is None:
                    next_mission, next_chapter = t + MISSION_EVERY_MIN * 60, 15 * 60 + CHAPTER_EVERY_MIN * 60
                if t >= next_mission:
                    add_pct("histoire", XP["pct_mission"])
                    next_mission = t + MISSION_EVERY_MIN * 60
                if t >= next_chapter:
                    add_pct("histoire", XP["pct_chapter"])
                    st["pts"] += POINTS["per_chapter"]
                    next_chapter = t + CHAPTER_EVERY_MIN * 60
        level_check(t)
        spend(t)
        for m in marks:
            if t == m * 60:
                n_nodes = sum(1 for x in owned_t if x[1] != "MAI")
                snapshots[m] = dict(lvl=st["lvl"], pts_total=st["spent"] + st["pts"] + st["mastery"] * MASTERY_COST,
                                    pts_free=st["pts"], nodes=n_nodes, mastery=st["mastery"], eur=cum_eur,
                                    xp_by=dict(st["xp_by"]), xp_total=st.get("xp_total", 0))
    return snapshots, owned_t, st, nodes


def mmss(t):
    t = int(t)
    if t >= 3600:
        return f"{t // 3600} h {(t % 3600) // 60:02d}"
    return f"{t // 60}:{t % 60:02d}"


def intervals(times, start, end):
    ts = [t for t in times if start <= t < end]
    if len(ts) < 2:
        return None
    gaps = [b - a for a, b in zip(ts, ts[1:])]
    gaps.sort()
    return dict(n=len(ts), mean=sum(gaps) / len(gaps), median=gaps[len(gaps) // 2], max=gaps[-1])


WINDOWS = [(0, 25 * 60, "0-25 min"), (25 * 60, 60 * 60, "25 min-1 h"), (3600, 3 * 3600, "1 h-3 h"),
           (3 * 3600, 6 * 3600, "3 h-6 h"), (6 * 3600, 10 * 3600, "6 h-10 h")]


def report(scn_name, village=False):
    snaps, owned_t, st, nodes = simulate(scn_name, village=village)
    title = f"Scénario {scn_name}" + (" + village (ouvert à 30 min)" if village else "")
    print(f"\n=== {title} ===")
    print(" moment | niveau | points gagnés | nœuds achetés | maîtrise | € des skieurs (cumul) | XP du niveau suivant")
    for m, s in snaps.items():
        if m == 80:
            continue
        lab = {10: "10 min", 25: "25 min", 60: "1 h", 180: "3 h", 600: "10 h"}[m]
        print(f" {lab:>6} | {s['lvl']:>6} | {s['pts_total']:>13} | {s['nodes']:>13} | {s['mastery']:>8} | "
              f"{s['eur']:>20,.0f} € | {R(s['lvl']):>6}".replace(",", " "))
    total_nodes = len(nodes)
    print(f" nœuds de l'arbre : {total_nodes} ; points pour tout l'arbre : {sum(n['cost'] for n in nodes)}")
    done = [t for t, nid, c in owned_t if nid != "MAI"]
    if len([1 for _, nid, _ in owned_t if nid != "MAI"]) == total_nodes:
        print(f" arbre complet à {mmss(done[-1])}")
    else:
        print(f" arbre complet : pas avant 10 h ({len(done)} / {total_nodes})")
    lv_times = [t for t, _ in st["levels_t"]]
    all_tree = [t for t, _, _ in owned_t]
    print(" fenêtre        | passages de niveau : nb, écart moyen / max | achats dans l'arbre (nœuds + maîtrise) : nb, écart moyen / médian / max")
    res = {}
    for a, b, lab in WINDOWS:
        li = intervals(lv_times, a, b)
        ti = intervals(all_tree, a, b)
        res[lab] = (li, ti)
        ls = f"{li['n']:>3}, {li['mean'] / 60:4.1f} / {li['max'] / 60:4.1f} min" if li else "   -"
        ts = (f"{ti['n']:>3}, {ti['mean'] / 60:4.1f} / {ti['median'] / 60:4.1f} / {ti['max'] / 60:4.1f} min"
              if ti else "   -")
        print(f" {lab:<14} | {ls:<38} | {ts}")
    tot = sum(snaps[600]["xp_by"].values())
    parts = ", ".join(f"{k} {100 * v / tot:.0f} %" for k, v in sorted(snaps[600]["xp_by"].items(), key=lambda kv: -kv[1]))
    print(f" origine de l'XP sur 10 h : {parts}")
    t25 = sum(snaps[25]["xp_by"].values())
    parts25 = ", ".join(f"{k} {100 * v / t25:.0f} %" for k, v in sorted(snaps[25]["xp_by"].items(), key=lambda kv: -kv[1]))
    print(f" origine de l'XP sur 25 min : {parts25}")
    if VERBOSE:
        print(" premiers achats dans l'arbre :", ", ".join(f"{mmss(t)} {nid}" for t, nid, _ in owned_t[:16]))
        sig = [(t, nid) for t, nid, _ in owned_t if nid.endswith(("SA", "SB"))]
        print(" signatures :", ", ".join(f"{mmss(t)} {nid}" for t, nid in sig))
        print(" niveaux :", ", ".join(f"{mmss(t)} n{l}" for t, l in st["levels_t"][:14]))
    return snaps, res, owned_t, st


# ---------------------------------------------------------------------------
# 6. Contrôles anti-abus (règles du record, appliquées comme le serveur devra le faire)
# ---------------------------------------------------------------------------
class RecordXP:
    """Règle du record : l'XP d'un compteur n'est donnée que quand il dépasse son plus haut historique."""

    def __init__(self, cap=None):
        self.best = {}
        self.cap = cap

    def on_count(self, key, new_count):
        best = self.best.get(key, 0)
        limit = new_count if self.cap is None else min(new_count, self.cap)
        gained = max(0, limit - best)
        self.best[key] = max(best, limit)
        return gained


def anti_abuse_checks(active_xp_20min):
    print("\n=== Contrôles anti-abus ===")
    ok = True
    level = 20
    r = R(level)
    # 1. Construire puis démolir 100 fois le même bâtiment (remboursement 100 %)
    rec = RecordXP(cap=MAX_COPIES_XP)
    xp = 0
    for _ in range(100):
        xp += rec.on_count("buvette", 1) * math.ceil(XP["pct_build"] * r)
        rec.on_count("buvette", 0)
    print(f" construire/démolir 100 fois une buvette (niveau {level}) : {xp} XP (attendu : une seule fois, "
          f"{math.ceil(XP['pct_build'] * r)})")
    ok &= xp == math.ceil(XP["pct_build"] * r)
    # 2. Poser 10 copies, tout démolir, reposer 10 : XP seulement pour 3 copies, une fois
    rec = RecordXP(cap=MAX_COPIES_XP)
    xp = sum(rec.on_count("banc", k) for k in range(1, 11))
    xp += sum(rec.on_count("banc", k) for k in range(1, 11))
    print(f" poser 10 bancs, tout démolir, reposer 10 bancs : XP de construction pour {xp} copies (attendu 3)")
    ok &= xp == 3
    # 3. Décor en boucle quand la beauté du lieu est déjà à 100 : 0 XP
    rec = RecordXP(cap=100)
    rec.on_count("lieu:buvette", 100)
    xp = sum(rec.on_count("lieu:buvette", 100) for _ in range(200))
    print(f" 200 décors posés dans un lieu déjà à 100 de beauté : {xp} point(s) de beauté payé(s) en XP (attendu 0)")
    ok &= xp == 0
    # 4. Sous-améliorations : remboursées à la démolition, rachetées sur un bâtiment reconstruit : pas de nouvelle XP
    rec = RecordXP()
    xp = rec.on_count("pastilles:telesiege", 8) + rec.on_count("pastilles:telesiege", 0) + rec.on_count("pastilles:telesiege", 8)
    print(f" 8 pastilles du télésiège, démolition, 8 pastilles rachetées : XP pour {xp} pastilles (attendu 8)")
    ok &= xp == 8
    # 5. Fête ×2 : l'XP des clients ne dépend pas des euros
    c = 50
    xp_normal = c * XP["client_staff"]
    xp_fete = c * XP["client_staff"]
    print(f" 50 clients pendant une Fête ×2 : {xp_fete} XP, sans Fête : {xp_normal} XP (identique)")
    ok &= xp_normal == xp_fete
    # 6. Absent 20 min (employés seulement) contre actif, à 1 h, scénario central
    c1h = 31 * (60 / 25) ** 0.6
    afk = 20 * c1h * XP["client_staff"]
    print(f" 20 min sans rien faire à 1 h (employés seulement) : {afk:.0f} XP = {afk / R(24):.1f} niveau ; "
          f"le joueur actif (scénario central, 1 h à 1 h 20) : {active_xp_20min:.0f} XP (× {active_xp_20min / afk:.1f})")
    ok &= active_xp_20min >= 1.5 * afk
    print(" contrôles anti-abus :", "OK" if ok else "ÉCHEC")
    return ok


# ---------------------------------------------------------------------------
# 7. Chiffres des maquettes : cadeau du jour, employés
# ---------------------------------------------------------------------------
DAILY = [  # (jour, minutes de revenu de référence, plancher €, boost)
    # Créateur, 2026-12-10 soir (CALENDRIER_CADEAUX §11) : jour 1 = Fête x2 de 5 min seule (avant : 3 min de recette).
    (1, 0, 0.0, "Fête 5 min"), (2, 0, 0.0, "Fête 3 min"), (3, 5, 30.0, None), (4, 0, 0.0, "Vitesse 5 min"),
    (5, 0, 0.0, "décoration offerte"), (6, 5, 30.0, "Fête 3 min"), (7, 10, 60.0, "décoration rare"),
]


def floor50(x):
    return math.floor(x * 2) / 2


def daily_checks():
    print("\n=== Cadeau du jour (7 jours) : montants selon le revenu de référence (€/min de station ouverte) ===")
    refs = [("1er jour", 0.0), ("après 10 min", 88.0), ("après 25 min", 393.0), ("après 3 h", 393 * (180 / 25) ** 0.9),
            ("après 10 h", 393 * (600 / 25) ** 0.9)]
    paid = [d for d, mins, _, _ in DAILY if mins > 0]  # jours qui donnent de l'argent (J3, J6, J7 depuis le 10/12 soir)
    print(" profil | revenu de réf. | " + " | ".join(f"J{d}" for d in paid)
          + " | argent du cycle | part d'une semaine à 30 min/jour")
    ok = True
    for lab, rr in refs:
        amounts = [max(floor, floor50(mins * rr)) for d, mins, floor, _ in DAILY if mins > 0]
        cycle = sum(amounts)
        week_income = rr * 30 * 7 if rr > 0 else 6.5 * 30 * 7
        share = 100 * cycle / (week_income + cycle)
        ok &= share < 18
        cells = " | ".join(f"{a:>8,.2f} €" for a in amounts)
        print(f" {lab:<12} | {rr:>10,.0f} €/min | {cells} | {cycle:>10,.2f} € | {share:4.1f} %".replace(",", " "))
    print(" part des cadeaux < 18 % du revenu (D11, marge de l'étude) :", "OK" if ok else "ÉCHEC")
    return ok


EMPLOYEES = {  # poste : embauche €, base/min, Rapidité (base €, ×), Amabilité (base €, ×), Renfort (prix)
    # Guichet : base 7,5 -> 15 clients/min le 2026-12-08 (test PS5, commit a3084b0 ; Rapidité +25 %/pastille en Config).
    "Guichet des forfaits": dict(hire=30, base=15.0, rap=(80, 1.4), ama=(40, 1.5), ren=[60, 150, 240]),
    "Location": dict(hire=60, base=6.0, rap=(90, 1.4), ama=(50, 1.5), ren=[120, 240, 400]),
    "Buvette": dict(hire=45, base=6.0, rap=(70, 1.4), ama=(40, 1.5), ren=[100, 200, 350]),
}


def employee_checks():
    print("\n=== Employés : prix (5 Rapidité, 5 Amabilité, 3 Renfort) et rentabilité ===")
    for post, e in EMPLOYEES.items():
        rap = [math.floor(e["rap"][0] * e["rap"][1] ** k + 0.5) for k in range(5)]  # arrondi à l'euro, demi vers le haut
        ama = [math.floor(e["ama"][0] * e["ama"][1] ** k + 0.5) for k in range(5)]
        print(f" {post:<21} embauche {e['hire']} € ; Rapidité {rap} ; Amabilité {ama} ; Renfort {e['ren']}")
    # rentabilité des postes Location et Buvette (supplément : pack 2 € ; crêpe 1,50 € ; 50 % acceptent)
    for lab, served in (("10 min", 11), ("25 min", 31), ("1 h", 52)):
        renters = served * 0.5 * 0.5
        loc = min(6.0, renters) * 2.0
        buv = min(6.0, served * 0.45 * 0.5) * 1.5
        print(f" à {lab:<6} ({served} skieurs/min) : Location +{loc:.1f} €/min (embauche rentabilisée en "
              f"{60 / loc:.0f} min) ; Buvette +{buv:.1f} €/min ({45 / buv:.0f} min)")


# ---------------------------------------------------------------------------
def main():
    print("Courbe d'XP : R(n) = arrondi à 5 de", f"{LEVEL['A']} × n^{LEVEL['B']} + {LEVEL['C']}")
    print(" " + " ; ".join(f"n{n} : {R(n)}" for n in (1, 2, 3, 5, 10, 20, 30, 50, 75, 100, 150, 200)))
    results = {}
    for s in ("central", "prudent", "rapide"):
        results[s] = report(s)
    report("central", village=True)
    checks = []
    # Contrôles du rythme (scénario central)
    snaps, res, owned_t, st_c = results["central"]
    s10, s25, s60, s180, s600 = (snaps[m] for m in (10, 25, 60, 180, 600))
    print("\n=== Contrôles du rythme (scénario central) ===")

    def chk(label, cond):
        checks.append(cond)
        print(f" [{'OK' if cond else 'ÉCHEC'}] {label}")

    chk(f"1er nœud de l'arbre avant 6 min : {mmss(owned_t[0][0])}", owned_t[0][0] <= 360)
    chk(f"niveau à 25 min entre 9 et 14 : {s25['lvl']}", 9 <= s25["lvl"] <= 14)
    chk(f"1er passage de niveau avant 3 min : {mmss(st_c['levels_t'][0][0])}", st_c["levels_t"][0][0] <= 180)
    for lab, (li, ti) in res.items():
        if ti:
            chk(f"{lab} : un achat dans l'arbre en moyenne toutes les ≤ 6 min ({ti['mean'] / 60:.1f} min)", ti["mean"] <= 360)
            chk(f"{lab} : jamais plus de 12 min sans achat possible dans l'arbre ({ti['max'] / 60:.1f} min)", ti["max"] <= 720)
        if li:
            chk(f"{lab} : écart moyen entre niveaux entre 1 et 6 min ({li['mean'] / 60:.1f} min)", 60 <= li["mean"] <= 360)
    means = [ti["mean"] for li, ti in res.values() if ti]
    later = means[1:]
    chk(f"rythme constant après 25 min : écart moyen max / min ≤ 2,0 ({max(later) / min(later):.2f})",
        max(later) / min(later) <= 2.0)
    for s in ("prudent", "rapide"):
        sn, rs, _, _ = results[s]
        mm = [ti["mean"] for li, ti in list(rs.values())[1:] if ti]
        chk(f"scénario {s} : écart moyen entre achats dans l'arbre entre 2 et 8 min après 25 min "
            f"({min(mm) / 60:.1f} à {max(mm) / 60:.1f} min)", 120 <= min(mm) and max(mm) <= 480)
    active = snaps[80]["xp_total"] - snaps[60]["xp_total"]
    checks.append(anti_abuse_checks(active))
    checks.append(daily_checks())
    employee_checks()
    print("\nRésultat :", "TOUS LES CONTRÔLES PASSENT" if all(checks) else "AU MOINS UN CONTRÔLE ÉCHOUE")
    return 0 if all(checks) else 1


if __name__ == "__main__":
    sys.exit(main())
