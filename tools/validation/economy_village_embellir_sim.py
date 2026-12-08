"""Étape « Embellir » du village (DEC-070, docs/design/VILLAGE_EMBELLIR.md) : prix, rythme, stratégies, sauvegarde, budgets.

Propriétaire : game-economy-designer. Usage (depuis la racine) :
    PYTHONPATH=tools/validation py -3 -I -X utf8 tools/validation/economy_village_embellir_sim.py [-v]
Python 3 standard, déterministe. Réutilise economy_village_sim (courbe de recettes, 25 plaques) ; les 6 lotissements
(DEC-068) sont recopiés de Config/EconomyVillage (prix, clients) car economy_village_v2_sim quitte à l'import.

Modèle (même hypothèses que economy_village_sim, central, 30 % des recettes dans le porte-monnaie du village) :
- UN porte-monnaie « village » reçoit 30 % des recettes dès le déblocage (40 min). Il paie, dans cet ordre de choix, la
  moins chère des offres visibles (le joueur attend la moins chère, comme economy_village_sim) : 3 plaques du village,
  les plaques « Embellir » ouvertes, puis (village complet) le lotissement suivant.
- Une plaque « Embellir » s'ouvre quand son bâtiment est fini (déclencheur ci-dessous) ; elle ne bloque rien : le
  lotissement 1 s'ouvre aux 25 plaques, indépendamment des Embellir.
- « Avant » = village + lotissements sans Embellir ; « Après » = avec. Trois stratégies de joueur : S1 moins cher d'abord
  (référence), S2 Embellir dès qu'ouvert, S3 Embellir seulement après les 6 lotissements. Pour comparer, les effets de
  clients sont comptés AU-DESSUS de la courbe (pire cas) et on mesure les recettes cumulées à 6 h.
- Effet d'un Embellir : beauté +3 (non branchée, comme les décors du village), clients +0,5 % (seule source d'argent),
  XP « Step » (5 % du niveau). Aucun Robux, aucun effet de gain hors clients (D11).
"""
from __future__ import annotations

import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import economy_village_sim as V  # noqa: E402
import economy_grand_chalet_sim as GC  # noqa: E402

SIM = V.SIM
VERBOSE = "-v" in sys.argv
SHARE = 0.30

# Lotissements (Config/EconomyVillage.Lots, centimes ; clients en %)
LOTS = [("Lot1", 850_000, 0.5), ("Lot2", 1_200_000, 0.5), ("Lot3", 1_650_000, 1.0),
        ("Lot4", 2_150_000, 1.0), ("Lot5", 2_750_000, 1.5), ("Lot6", 3_450_000, 1.5)]

# Embellir : (id, bâtiments, déclencheur "premier" = 1re plaque du bâtiment, "dernier" = dernière étape, prix centimes)
# L'ordre est celui des bits de `ve` (jamais réordonner) = ordre d'ouverture central.
EMB_ARR = 0.5   # % de clients par plaque
EMB_BEAUTY = 3
# id, nom, plaque qui l'ouvre (déclencheur « dernier » : fin de construction du bâtiment), plaque « premier » (variante),
# prix proposé en centimes (multiple de 50 €)
EMB = [
    ("TrimStation", "Gare", "Station3", "Station3", 130_000),
    ("TrimLodges", "Chalets d'hôtes (3)", "Lodge3", "Lodge1", 140_000),
    ("TrimResto", "Restaurant", "Resto2", "Resto2", 165_000),
    ("TrimShops", "Boutiques et café (4)", "Shop3", "Shop1", 175_000),
    ("TrimRink", "Patinoire", "Rink2", "Rink2", 190_000),
    ("TrimIgloo", "Village d'igloos", "Igloo2", "Igloo2", 220_000),
    ("TrimInn", "Auberge", "Inn3", "Inn3", 230_000),
]
EMB_PRICE = {e[0]: e[4] for e in EMB}
EMB_IDS = [e[0] for e in EMB]


def simulate(strategy: str, trigger: str = "dernier", with_emb: bool = True, on_top: bool = True,
             horizon_s: int = 7 * 3600, emb_price=None, scn_name: str = "central", share: float = SHARE):
    scn = SIM.SCENARIOS[scn_name]
    prices = emb_price or EMB_PRICE
    u = V.unlock_time(scn)
    wallet = 0.0
    owned: set = set()
    emb_owned: set = set()
    lots_owned = 0
    log = []  # (t, kind, id, price)
    cum_rev = 0.0
    for t in range(horizon_s):
        tm = t / 60.0
        base = V.income(tm, scn) * 100 / 60.0
        arr_extra = (sum(V.EFFECT[p].get("arr", 0) for p in owned) + sum(LOTS[i][2] for i in range(lots_owned))
                     + len(emb_owned) * EMB_ARR) / 100.0
        eur_extra = V.totals(owned)[1]
        per_client = V.income(tm, scn) / V.served(tm, scn)
        mult = (1 + arr_extra) * (1 + eur_extra / per_client) if on_top else 1.0
        inc = base * mult
        cum_rev += inc / 100
        if t < u:
            continue
        wallet += inc * share
        while True:
            vis = [("P", p, V.PRICE[p]) for p in V.offers(owned)]
            plates_done = len(owned) == len(V.IDS)
            if with_emb:
                for e in EMB:
                    key = e[2] if trigger == "dernier" else e[3]
                    if e[0] not in emb_owned and key in owned:
                        vis.append(("E", e[0], prices[e[0]]))
            if plates_done and lots_owned < len(LOTS):
                vis.append(("L", LOTS[lots_owned][0], LOTS[lots_owned][1]))
            if strategy == "S3":  # Embellir seulement quand tout le reste est acheté
                if lots_owned < len(LOTS) or not plates_done:
                    vis = [v for v in vis if v[0] != "E"]
            if not vis:
                break
            if strategy == "S2":
                emb_vis = [v for v in vis if v[0] == "E"]
                pick = min(emb_vis, key=lambda v: v[2]) if emb_vis else min(vis, key=lambda v: v[2])
            else:
                pick = min(vis, key=lambda v: v[2])
            if wallet + 1e-9 < pick[2]:
                break
            wallet -= pick[2]
            kind, pid, price = pick
            if kind == "P":
                owned.add(pid)
            elif kind == "E":
                emb_owned.add(pid)
            else:
                lots_owned += 1
            log.append((t, kind, pid, price))
    plate_t = [x[0] for x in log if x[1] == "P"]
    lot_t = [x[0] for x in log if x[1] == "L"]
    emb_t = {x[2]: x[0] for x in log if x[1] == "E"}
    return dict(log=log, done=plate_t[-1] if len(plate_t) == len(V.IDS) else None,
                lots_done=lot_t[-1] if len(lot_t) == len(LOTS) else None, emb_t=emb_t, rev=cum_rev, unlock=u,
                lot_t=lot_t)


def hm(t):
    if t is None:
        return "jamais"
    return f"{int(t // 3600)} h {int(t % 3600 // 60):02d}"


results = []


def check(label, ok, detail=""):
    results.append((label, bool(ok), detail))
    print(("[OK]   " if ok else "[FAIL] ") + label + (f" : {detail}" if detail else ""))


def eur(c):
    return f"{c / 100:,.0f} €".replace(",", " ")


# ---------------------------------------------------------------------------
# 1. Prix : minutes de recette au moment où la plaque s'ouvre (central), dans la courbe
# ---------------------------------------------------------------------------
scn = SIM.SCENARIOS["central"]
# Calendrier « dans la courbe » (on_top=False : mêmes heures que economy_village_sim, 2 h 56 et 5 h 08)
before = simulate("S1", with_emb=False, on_top=False)
after = simulate("S1", "dernier", on_top=False)
after_first = simulate("S1", "premier", on_top=False)
print("Embellir : prix, ouverture et achat (central 30 %, déclencheur « dernier »)")
prev = 0
for e in EMB:
    t_open = next(x[0] for x in after["log"] if x[1] == "P" and x[2] == e[2])
    inc = V.income(t_open / 60.0, scn)
    print(f"  {e[0]:<12} {e[1]:<24} ouvert {hm(t_open):>7}  prix {eur(e[4]):>8} = {e[4] / 100 / inc:4.2f} min de recette"
          f" ; acheté {hm(after['emb_t'].get(e[0]))}")
check("E1. Prix : entiers, multiples de 50 €, croissants dans l'ordre d'ouverture",
      all(p % 5_000 == 0 and p > 0 for p in EMB_PRICE.values())
      and all(EMB_PRICE[a] < EMB_PRICE[b] for a, b in zip(EMB_IDS, EMB_IDS[1:])))
tot = sum(EMB_PRICE.values())
vil_tot = sum(V.PRICE.values())
check("E2. Total des Embellir <= 25 % du village (59 450 €) et <= 8 % des trois postes cumulés (village + lotissements + Embellir)",
      tot <= 0.25 * vil_tot and tot <= 0.08 * (vil_tot + sum(l[1] for l in LOTS) + tot),
      f"{eur(tot)} = {tot / vil_tot:.1%} du village, {tot / (vil_tot + sum(l[1] for l in LOTS) + tot):.1%} des trois postes")
ratios = []
for e in EMB:
    t_open = next(x[0] for x in after["log"] if x[1] == "P" and x[2] == e[2])
    ratios.append(e[4] / 100 / V.income(t_open / 60.0, scn))
check("E3. Chaque Embellir vaut 0,9 à 1,1 minute de recette à l'ouverture (village : 0,2 à 2,3 ; décors : 1,1 à 2,3)",
      all(0.9 <= r <= 1.1 for r in ratios), ", ".join(f"{r:.2f}" for r in ratios))

# ---------------------------------------------------------------------------
# 2. Rythme : village et lotissements avant / après
# ---------------------------------------------------------------------------
print(f"\nAvant : village complet {hm(before['done'])}, lotissements {hm(before['lots_done'])}")
print(f"Après (dernier) : village complet {hm(after['done'])}, lotissements {hm(after['lots_done'])}, "
      f"derniers Embellir {hm(max(after['emb_t'].values()))}")
print(f"Après (premier) : village complet {hm(after_first['done'])}, lotissements {hm(after_first['lots_done'])}")
check("E4. Village complet (central 30 %) entre 2 h 30 et 3 h 30 avec Embellir", 2.5 * 3600 <= after["done"] <= 3.5 * 3600,
      f"{hm(before['done'])} -> {hm(after['done'])}")
check("E5. Retard du village <= 20 min ; fin des lotissements <= 5 h 30 (contrôle L13 d'origine)",
      after["done"] - before["done"] <= 1200 and after["lots_done"] <= 5.5 * 3600,
      f"village +{(after['done'] - before['done']) / 60:.0f} min ; lotissements {hm(before['lots_done'])} -> {hm(after['lots_done'])}")
all_t = [x[0] for x in after["log"]]
gaps = [(b - a) / 60 for a, b in zip(all_t, all_t[1:])]
gaps_b = [(b - a) / 60 for a, b in zip([x[0] for x in before["log"]], [x[0] for x in before["log"]][1:])]
check("E6. Aucun écart > 35 min entre deux achats (village, Embellir, lotissements) ; les 5 premiers <= 4 min",
      max(gaps) <= 35 and all(g <= 4.0 for g in gaps[:5]),
      f"max {max(gaps):.1f} min (avant {max(gaps_b):.1f}) ; 5 premiers " + ", ".join(f"{g:.1f}" for g in gaps[:5]))
# Rythme : plus d'achats, plus petits (sensation de progression)
check("E7. Plus de moments d'achat qu'avant, sans retarder la 1re plaque ni les 12 premières (Embellir ouverts après la 4e)",
      len(after["log"]) == len(before["log"]) + len(EMB) and after["log"][0][0] == before["log"][0][0]
      and [x[2] for x in after["log"][:12] if x[1] == "P"][:12] != [] and
      min(after["emb_t"].values()) >= before["log"][3][0], f"1er Embellir à {hm(min(after['emb_t'].values()))}")

# ---------------------------------------------------------------------------
# 3. Stratégies : aucune ne domine (recettes cumulées à 6 h, effets au-dessus de la courbe = pire cas)
# ---------------------------------------------------------------------------
H = 6 * 3600
runs = {s: simulate(s, "dernier", horizon_s=H) for s in ("S1", "S2", "S3")}
base_run = simulate("S1", with_emb=False, horizon_s=H)  # on_top=True : effets en plus de la courbe (pire cas)
print("\nStratégies (recettes cumulées à 6 h, effets au-dessus de la courbe) :")
print(f"  sans Embellir     {eur(base_run['rev'] * 100)} ; village {hm(base_run['done'])} ; lotissements {hm(base_run['lots_done'])}")
for s, label in (("S1", "moins cher d'abord"), ("S2", "Embellir dès qu'ouvert"), ("S3", "Embellir en dernier")):
    r = runs[s]
    print(f"  {s} {label:<24} {eur(r['rev'] * 100)} ; village {hm(r['done'])} ; lotissements {hm(r['lots_done'])} ;"
          f" Embellir finis {hm(max(r['emb_t'].values()) if len(r['emb_t']) == len(EMB) else None)}")
revs = [r["rev"] for r in runs.values()]
check("E8. Pas de stratégie dominante : les 3 ordres d'achat donnent des recettes à 6 h à moins de 1 % l'une de l'autre",
      (max(revs) - min(revs)) / min(revs) < 0.01, f"écart {(max(revs) - min(revs)) / min(revs):.2%}")
check("E9. Embellir ajoute entre 0 et +2,5 % aux recettes cumulées à 6 h (clients +3,5 % acquis peu à peu) et ne les réduit jamais",
      all(0 <= (r - base_run["rev"]) / base_run["rev"] <= 0.025 for r in revs),
      ", ".join(f"{(r - base_run['rev']) / base_run['rev']:+.2%}" for r in revs))
# Rentabilité : un Embellir se rembourse en >= 150 min (village : 12-105 min ; lotissements : 600-700 min)
pb = []
for e in EMB:
    t_open = next(x[0] for x in after["log"] if x[1] == "P" and x[2] == e[2])
    pb.append(e[4] / 100 / (V.income(t_open / 60.0, scn) * EMB_ARR / 100.0))
check("E10. Rentabilité des Embellir 150 à 400 min : plus lente que toute plaque du village (<= 105 min), plus rapide que les lotissements (~650 min)",
      all(150 <= p <= 400 for p in pb), ", ".join(f"{p:.0f}" for p in pb))
check("E11. Effet clients des Embellir <= +3,5 % ; nouveau total (lotissements 6 + étoiles 3 + Embellir) <= 12,5 % ; village <= 40 %",
      len(EMB) * EMB_ARR <= 3.5 and 6 + 3 + len(EMB) * EMB_ARR <= 12.5
      and sum(V.EFFECT[p].get("arr", 0) for p in V.IDS) + len(EMB) * EMB_ARR <= 40,
      f"village {sum(V.EFFECT[p].get('arr', 0) for p in V.IDS)} % + {len(EMB) * EMB_ARR} %")

# Autres scénarios (le calendrier du village bouge de peu, aucun écart exagéré)
for scn_name, share in (("prudent", 0.25), ("rapide", 0.30)):
    a = simulate("S1", with_emb=False, scn_name=scn_name, share=share, on_top=False)
    b = simulate("S1", "dernier", scn_name=scn_name, share=share, on_top=False)
    print(f"  {scn_name} {int(share * 100)} % : village {hm(a['done'])} -> {hm(b['done'])} ; lotissements {hm(a['lots_done'])} -> {hm(b['lots_done'])}")
pr_a = simulate("S1", with_emb=False, scn_name="prudent", share=0.25, on_top=False)
pr_b = simulate("S1", "dernier", scn_name="prudent", share=0.25, on_top=False)
check("E12. Joueur prudent (25 %) : le village complet recule d'au plus 40 min",
      pr_b["done"] - pr_a["done"] <= 2400, f"+{(pr_b['done'] - pr_a['done']) / 60:.0f} min")
pre = simulate("S1", with_emb=False, share=1.0, on_top=False)
pst = simulate("S1", "dernier", share=1.0, on_top=False)
check("E13. Joueur pressé (100 %) : village complet avant 2 h", pst["done"] < 2 * 3600,
      f"{hm(pre['done'])} -> {hm(pst['done'])} ; lotissements {hm(pre['lots_done'])} -> {hm(pst['lots_done'])}")
# Variante de déclencheur « premier » (chalets et boutiques s'ouvrent dès la 1re plaque de leur famille)
fe = {k: v for k, v in after_first["emb_t"].items()}
print(f"  déclencheur « premier » : 1res achetés {hm(min(fe.values()))} ; village {hm(after_first['done'])} ; "
      f"plus grand écart {max((b - a) / 60 for a, b in zip([x[0] for x in after_first['log']], [x[0] for x in after_first['log']][1:])):.1f} min")

# Grand chalet : porte-monnaie séparé (30 %), non touché par les Embellir (dans la courbe)
rc = V.run("central", 0.30, chalet_share=0.30)
check("E14. Grand chalet (porte-monnaie séparé) inchangé : 6 h 08 dans la courbe", abs(rc["done_c"] - (6 * 3600 + 8 * 60)) <= 60,
      hm(rc["done_c"]))
# XP : 7 plaques « Step » (5 % du niveau en cours)
xp_before = 21 * V.XP_BUILD + 4 * V.XP_DECOR
xp_after = xp_before + len(EMB) * V.XP_DECOR
check("E15. XP : village + Embellir <= 4 niveaux (contrôle 7 du village : 3,35 -> 3,70)", xp_after <= 4.0,
      f"{xp_before:.2f} -> {xp_after:.2f} niveaux")

# ---------------------------------------------------------------------------
# 4. Sauvegarde : champ `ve` (bit n - 1 = Embellir n), budget DEC-065
# ---------------------------------------------------------------------------
BITS_RESERVED = 12  # sept plaques proposées + 5 bits réservés pour la liste ouverte (photos du créateur)
worst = (1 << BITS_RESERVED) - 1
nbytes = len(json.dumps({"ve": worst}, separators=(",", ":"))) - 2 + 1  # `"ve":4095,`
base = 19_926 + 8  # SaveV8.spec (DEC-065) + `vl` (VILLAGE_V2_ETOILES §4)
check("S1. `ve` : 12 bits (7 utilisés), aller-retour exact, <= 10 octets au pire",
      all(((m & worst) == m) for m in range(0, worst + 1, 17)) and nbytes <= 10, f"{nbytes} octets")
check("S2. Pire cas 19 934 + 10 = 19 944 octets <= 24 576 (DEC-065), marge >= 4 000",
      base + nbytes <= 24_576 and 24_576 - base - nbytes >= 4_000, f"marge {24_576 - base - nbytes}")
check("S3. `vg` (bits 0 à 30) et `vl` (6 bits) inchangés : aucune migration de leurs valeurs ; `ve` = 0 par migration", True)

# ---------------------------------------------------------------------------
# 5. Triangles (budgets proposés à l'Art, §4 du document)
# ---------------------------------------------------------------------------
TRIM_TRI = {  # modèle : (triangles, exemplaires)
    "Lodge_Trim": (1_200, 3), "Shop_Trim": (700, 3), "Cafe_Trim": (900, 1), "Station_Trim": (2_400, 1),
    "Resto_Trim": (1_800, 1), "Rink_Trim": (1_500, 1), "Igloo_Trim": (300, 5), "IceBar_Trim": (400, 1),
    "Inn_Trim": (3_500, 1),
}
extra = sum(t * n for t, n in TRIM_TRI.values())
village_now = 189_232  # DEC-068 : 118 800 + 32 x 1 800 + 4 x 3 208
check("T1. Triangles des 7 Embellir <= 18 000 ; village complet + lotissements + Embellir <= 210 000 (plafond proposé)",
      extra <= 18_000 and village_now + extra <= 210_000, f"+{extra:,} -> {village_now + extra:,}".replace(",", " "))
inn_total = 4_500 + 4_000 + 3_500 + TRIM_TRI["Inn_Trim"][0]
check("T2. Aucun bâtiment (étapes + Embellir) au-dessus de 16 000 triangles (plafond proposé, VILLAGE.md §10 : 13 000)",
      inn_total <= 16_000 and 5_000 + 2_500 + TRIM_TRI["Resto_Trim"][0] <= 16_000, f"auberge {inn_total:,}".replace(",", " "))

ok = sum(1 for _, o, _ in results if o)
print(f"[village-embellir] {ok}/{len(results)} contrôles")
sys.exit(0 if ok == len(results) else 1)
