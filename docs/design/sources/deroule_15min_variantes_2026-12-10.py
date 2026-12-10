"""Variantes du déroulé des 15 premières minutes (étude du 2026-12-10, docs/design/DEROULE_15_MIN_2026-12-10.md).

Propriétaire : game-economy-designer. Pièce jointe d'un document : ce script NE MODIFIE RIEN (ni Config, ni
simulateur officiel). Il relit tools/validation/economy_onboarding_sim.py (source texte), y applique en mémoire de
petits branchements optionnels, puis rejoue des scénarios. Sans option, le simulateur rejoué est identique à
l'officiel (contrôle 0 ci-dessous).

Usage (depuis la racine du dépôt) : py -3 -I -X utf8 docs/design/sources/deroule_15min_variantes_2026-12-10.py [-v]

Branchements ajoutés (seulement si le scénario les demande) :
- `arrival_s` : secondes avant que le joueur ait la main (officiel : 6 s de plan d'ouverture ; DEC-125 l'a retiré) ;
- `pos` + `speed` : temps de marche réel d'une plaque à la suivante (mètres du repère de la vallée ; vitesse ×2 du
  début allumée = 40 studs/s = 16 m/s, marche normale = 8 m/s : le ×2 est coupé à chaque connexion, L1 l'allume) au
  lieu de 4 s fixes ; 2 s d'achat en plus ;
- `repair_s` : réparation jouée + « L'héritage » (officiel : 21 s ; code : maintien 3 s, lanternes ~5 s, 44 s de
  cinématique, + carrousel et cadeau ~25 s si demandé) ;
- `gift_party_s` : Fête ×2 lancée à l'ouverture du 1er cadeau (option A de CALENDRIER_CADEAUX §11.2) ;
- `carnet_party_s` : Fête ×2 lancée à l'achat du carnet (option C) ;
- `after_carnet` : plaques ajoutées après le carnet (sections 1 et 2 du télésiège, 20 000 € et 40 000 €) pour lire
  13:00-15:00 ; ce prolongement est une approximation (arrivées figées au niveau du carnet).
Les montants du simulateur sont des entiers « centimes » d'avant DEC-126 : l'écran du jeu affiche le même entier en
euros (2 500 stockés = « 2 500 € »). Le script affiche donc les euros DU JEU (entier stocké).
"""

from __future__ import annotations

import math
import os
import sys
import types

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
VAL = os.path.join(ROOT, "tools", "validation")
sys.path.insert(0, VAL)
VERBOSE = "-v" in sys.argv
sys.argv = [sys.argv[0]]  # le simulateur relit sys.argv (-v) : on le laisse muet


def load_patched():
    path = os.path.join(VAL, "economy_onboarding_sim.py")
    with open(path, encoding="utf-8") as f:
        src = f.read()
    patches = [
        # 1. main rendue après `arrival_s` (officiel : 6 s).
        ("    cinematic_until = (6 + FIRST_WALK_AFTER_S) if after else (8 + FIRST_WALK_S)\n",
         "    cinematic_until = (sc.get('arrival_s', 6) + FIRST_WALK_AFTER_S) if after else (8 + FIRST_WALK_S)\n"),
        # 2. Fête x2 : crédit « Customer » doublé pendant la Fête.
        ("        price += round(cafe_pts / 100 * cafe_price)\n        money += price\n",
         "        price += round(cafe_pts / 100 * cafe_price)\n"
         "        if t < sc.get('_party_until', -1):\n            price *= 2\n        money += price\n"),
        # 3. Fête du 1er cadeau (option A).
        ("            money += GIFT_CENTS  # cadeau du jour 1 : à la fin de l'accueil (icône qui pulse, ouverte tout de suite)\n",
         "            money += GIFT_CENTS  # cadeau du jour 1 : à la fin de l'accueil (icône qui pulse, ouverte tout de suite)\n"
         "            if sc.get('gift_party_s'):\n                sc['_party_until'] = t + sc['gift_party_s']\n"
         "                events['Fête x2 (cadeau)'] = t\n"),
        # 4. Marche réelle après un achat (vers la prochaine plaque).
        ("            buy(pid)\n            busy_until = t + PAD_S\n",
         "            buy(pid)\n            busy_until = t + _walk_after(sc, pid, affordable())\n"),
        # 5. Carnet : Fête (option C) et prolongement facultatif après le carnet.
        ("                carnet_at = t\n                break\n",
         "                carnet_at = t\n                if sc.get('carnet_party_s'):\n"
         "                    sc['_party_until'] = t + sc['carnet_party_s']\n"
         "                    events['Fête x2 (carnet)'] = t\n"
         "                if not sc.get('after_carnet'):\n                    break\n"
         "                continue\n"),
    ]
    for old, new in patches:
        if src.count(old) != 1:
            raise SystemExit(f"Branchement introuvable ou ambigu dans le simulateur officiel : {old[:70]!r}")
        src = src.replace(old, new)
    src = src.replace("\nif __name__ == \"__main__\":\n    sys.exit(main())\n", "\n")
    mod = types.ModuleType("onb_variantes")
    mod.__file__ = path
    exec(compile(src, path, "exec"), mod.__dict__)

    def _walk_after(sc, pid, nxt):
        pos = sc.get("pos")
        if not pos:
            return mod.PAD_S
        a = pos.get(pid)
        b = pos.get(nxt) if nxt else None
        if a is None or b is None:
            return mod.PAD_S
        d = math.dist(a, b)
        return max(2, round(2 + d / sc.get("speed", 16.0)))

    mod._walk_after = _walk_after
    return mod


O = load_patched()

# ---------------------------------------------------------------------------
# Positions (mètres, repère de la vallée) : Config/ValleyTemplate.Spots, Config/Heritage, allées A2/A3 (pied des pistes
# et gare aval du téléski conseillé ≈ (42 ; -3)), PadPlaces (carnet sur le quai de la gare historique). Les plaques
# « Front » sont posées devant l'objet : approximation à quelques mètres près. Vieux panneaux : pied du versant
# gauche (estimation, à mesurer en Play).
# ---------------------------------------------------------------------------
C = (20, -66)          # devant le guichet
WS = (-20, -96)        # devant le panneau d'accueil (plaques « Venir »)
TB = (42, -3)          # gare aval du téléski de Steve
RENT = (-5, -45)
CAFE = (60, -78)
GAR = (-40, -40)
POS_NOW = {
    "OpenSlope": (18, -3), "OpenTBar": TB, "RentalCabin": RENT, "HireTickets": C, "CashRegister": C,
    "PayTerminal": C, "SecondCounter": C, "NewSkis": RENT, "RentalLevel2": RENT, "CafeCrepes": CAFE,
    "CafeCounter": CAFE, "CafeStove": CAFE, "Garage": GAR, "GroomerRestart": GAR, "Notebook": (-150, -60),
    "DecorFir": (-15, -75), "DecorBench": (69, -62), "DecorBunting": (20, -48), "DecorLantern": (10, -40),
    "DecorSled": (77, -62), "DecorFlagPole": (0, -60), "DecorDeckchair": (73, -62), "OldSign1": (-150, 40),
    "StationFacade": (-150, -60), "OldSign2": (-150, 60), "ChairS1": (-125, 10), "ChairS2": (-125, 10),
}
POS_NOW.update({f"Welcome{i}": WS for i in range(1, 11)})
POS_NOW.update({f"TBar{i}": TB for i in range(1, 9)})
# Regroupé (proposition) : panneau « Venir » à côté du guichet, location, buvette et garage autour de la place, carnet
# remis par Marcel devant le guichet ; le téléski ne bouge pas.
POS_GROUPED = dict(POS_NOW)
POS_GROUPED.update({f"Welcome{i}": (0, -74) for i in range(1, 11)})
POS_GROUPED.update({"RentalCabin": (2, -50), "NewSkis": (2, -50), "RentalLevel2": (2, -50), "CafeCrepes": (42, -70),
                    "CafeCounter": (42, -70), "CafeStove": (42, -70), "Garage": (-18, -52),
                    "GroomerRestart": (-18, -52), "Notebook": (10, -72)})

REAL = {"arrival_s": 3, "pos": POS_NOW, "speed": 16.0}
REPAIR_REAL_S = 3 + 5 + 44          # maintien R2 3 s, lanternes ~5 s, « L'héritage » 44 s (Config/HeritageCinematic)
WELCOME_END_UI_S = 25               # carrousel « Bienvenue » 4 cartes + cadeau (20 € + coffre de glace) : ~25 s

AFTER = ["ChairS1", "ChairS2"]
CHAIR = {"ChairS1": 20000, "ChairS2": 40000}   # Config/EconomyProgression Upgrades.Chair Sections 1 et 2


def scenario(name, base_prop=None, *, real=False, repair_s=21, welcome_ui=False, work=None, prices=None,
             no_decor=False, grouped=False, gift_party_s=0, carnet_party_s=0, after_carnet=True, speed=16.0):
    cfg, pads = O.load()
    prop = dict(base_prop or O.PROPOSAL)
    if work is not None:
        prop["work"] = list(work)
    if prices:
        prop["pad_prices"] = {**prop["pad_prices"], **prices}
    if no_decor:
        prop["requires"] = {sid: ["__jamais__"] for sid in O.SMALL_IDS}
    sc = O.build_scenario(cfg, pads, after=True, prop=prop)
    if real:
        sc.update(REAL)
        sc["speed"] = speed
        if grouped:
            sc["pos"] = POS_GROUPED
    if after_carnet:
        sc["after_carnet"] = True
        for pid in AFTER:
            sc["by_id"][pid] = {"id": pid, "lane": "Work", "price": CHAIR[pid], "effect": "Build", "target": "Chair"}
        sc["work"] = sc["work"] + AFTER
    if gift_party_s:
        sc["gift_party_s"] = gift_party_s
    if carnet_party_s:
        sc["carnet_party_s"] = carnet_party_s
    O.REPAIR_CINEMATIC_S = repair_s + (WELCOME_END_UI_S if welcome_ui else 0)
    res = O.simulate(sc)
    O.REPAIR_CINEMATIC_S = 21
    res["name"], res["sc"] = name, sc
    return res


def mmss(s):
    return "—" if s is None else f"{int(s) // 60}:{int(s) % 60:02d}"


def at(res, pid):
    return next((t for t, p, *_ in res["log"] if p == pid), None)


def eur(v):
    return f"{int(v):,}".replace(",", " ") + " €"


def summary(res):
    rep = res["events"].get("grande réparation 1/3, 2/3, 3/3") or []
    ev = res["events"]
    cin_end = (rep[-1] + O.PAD_S) if rep else None
    t3 = sum(1 for t, p, *_ in res["log"] if t <= 180 and p != "LookCounter")
    t10 = sum(1 for t, p, *_ in res["log"] if t <= 600)
    t15 = sum(1 for t, p, *_ in res["log"] if t <= 900)
    gaps = O.early_gaps(res)
    return {
        "Léa": mmss(ev.get("Léa")), "réparation 1/3": mmss(rep[0] if rep else None),
        "gare 3/3": mmss(rep[-1] if rep else None), "fin de l'accueil (cadeau)": mmss(ev.get("cadeau du jour (20 €)")),
        "1er décor": mmss(min((at(res, s) for s in O.SMALL_IDS if at(res, s) is not None), default=None)),
        "carnet": mmss(res["carnet"]), "télésiège section 1": mmss(at(res, "ChairS1")),
        "achats à 3:00 / 10:00 / 15:00": f"{t3} / {t10} / {t15}",
        "plus longue attente avant 3:00": f"{max(gaps) if gaps else 0} s",
        "perdus": res["lost_counter"] + res["lost_rental"],
        "_cin_end": cin_end,
    }


def money_at(res, sec):
    """Argent en poche (entier du jeu = euros affichés) juste après le dernier achat avant `sec`."""
    last = [m for t, p, price, spent, gained, m, *_ in res["log"] if t <= sec]
    return last[-1] if last else None


def gained_at(res, sec):
    last = [g for t, p, price, spent, g, *_ in res["log"] if t <= sec]
    return last[-1] if last else 0


def main():
    results = []
    # 0. Contrôle : sans option, le simulateur rejoué donne les chiffres officiels (Léa 1:57, gare 7:55, carnet 13:10).
    off = scenario("0. Officiel (economy_onboarding_sim, modèle)", after_carnet=False)
    ok0 = (mmss(off["events"].get("Léa")) == "1:57" and mmss(off["carnet"]) == "13:10"
           and mmss((off["events"].get("grande réparation 1/3, 2/3, 3/3") or [0])[-1]) == "7:55")
    print(f"[{'OK' if ok0 else 'ÉCHEC'}] contrôle 0 : simulateur rejoué = officiel (Léa 1:57, gare 7:55, carnet 13:10)")
    results.append(off)

    # 1. Code d'aujourd'hui, estimé : pas de plan d'ouverture (DEC-125), marche réelle, réparation jouée + 44 s,
    #    carrousel et cadeau à la fin de l'accueil.
    now = scenario("1. Code du 10/12 (estimé)", real=True, repair_s=REPAIR_REAL_S, welcome_ui=True)
    results.append(now)
    # Même chose sans la vitesse ×2 de marche (elle est COUPÉE à chaque connexion : MovementService ; L1 l'allume).
    now_walk = scenario("1 bis. Code du 10/12, marche normale (×2 jamais allumé)", real=True, repair_s=REPAIR_REAL_S,
                        welcome_ui=True, speed=8.0)
    results.append(now_walk)

    # P1 « Retouches » : plan et prix inchangés ; seulement les 10 petits décors retirés du Réveil (ils passent dans
    # « Construire » après le carnet). Puis la même avec la Fête x2 du 1er cadeau lancée à l'achat du carnet (option C).
    p1 = scenario("P1. Retouches (code + sans petits décors)", real=True, repair_s=REPAIR_REAL_S, welcome_ui=True,
                  no_decor=True)
    results.append(p1)
    p1c = scenario("P1 + Fête ×2 au carnet (option C)", real=True, repair_s=REPAIR_REAL_S, welcome_ui=True,
                   no_decor=True, carnet_party_s=300)
    results.append(p1c)

    # P2 « Téléski en bloc » : juste après Léa, Téléski 1 à 5 puis la grande réparation, sans « Venir » entre deux ;
    # réparation 1 600 / 1 500 / 2 500 € (au lieu de 3 500 / 5 000 / 7 500) ; « Venir » 4 à 8 ensuite. Aucune
    # compensation : le carnet reste au même endroit (les « Venir » arrivent plus tard).
    work_p2 = ["OpenSlope", "OpenTBar", "RentalCabin", "Welcome1", "Welcome2", "Welcome3", "HireTickets",
               "TBar1", "TBar2", "TBar3", "TBar4", "TBar5", "TBar7", "TBar8", "TBar6",
               "Welcome4", "Welcome5", "Welcome6", "Welcome7", "Welcome8", "CafeCrepes", "CashRegister", "CafeCounter",
               "NewSkis", "CafeStove", "SecondCounter", "RentalLevel2", "Garage", "Welcome9", "PayTerminal",
               "GroomerRestart", "Welcome10", "Notebook"]
    prices_p2 = {"TBar7": 1600, "TBar8": 1500, "TBar6": 2500}
    p2 = scenario("P2. Téléski en bloc juste après Léa", real=True, repair_s=REPAIR_REAL_S, welcome_ui=True,
                  work=work_p2, prices=prices_p2)
    results.append(p2)

    # P3 « Accueil resserré » : P2 + aucun petit décor dans le Réveil + bâtiments regroupés autour du guichet
    # (POS_GROUPED) ; les ~6 000 € des décors et la marche gagnée sont repris par le garage et la dameuse
    # (4 300 -> 10 300 € chacun) pour garder le carnet au même endroit.
    prices_p3 = {**prices_p2, "Garage": 10300, "GroomerRestart": 10300}
    p3 = scenario("P3. Accueil resserré (P2 + sans décor + regroupé)", real=True, repair_s=REPAIR_REAL_S,
                  welcome_ui=True, work=work_p2, prices=prices_p3, no_decor=True, grouped=True)
    results.append(p3)
    p3c = scenario("P3 + Fête ×2 au carnet (option C)", real=True, repair_s=REPAIR_REAL_S, welcome_ui=True,
                   work=work_p2, prices=prices_p3, no_decor=True, grouped=True, carnet_party_s=300)
    results.append(p3c)
    p3a = scenario("P3 + Fête ×2 au cadeau (option A)", real=True, repair_s=REPAIR_REAL_S, welcome_ui=True,
                   work=work_p2, prices=prices_p3, no_decor=True, grouped=True, gift_party_s=300)
    results.append(p3a)
    p3w = scenario("P3, marche normale (×2 jamais allumé)", real=True, repair_s=REPAIR_REAL_S, welcome_ui=True,
                   work=work_p2, prices=prices_p3, no_decor=True, grouped=True, speed=8.0)
    results.append(p3w)
    p3n = scenario("P3 sans compensation (garage et dameuse à 4 300 €)", real=True, repair_s=REPAIR_REAL_S,
                   welcome_ui=True, work=work_p2, prices=prices_p2, no_decor=True, grouped=True)
    results.append(p3n)
    # Code d'aujourd'hui + Fête du cadeau (ce que donnerait la décision du 10/12 soir sans rien d'autre).
    now_a = scenario("1 + Fête ×2 au cadeau (option A)", real=True, repair_s=REPAIR_REAL_S, welcome_ui=True,
                     gift_party_s=300)
    results.append(now_a)
    now_c = scenario("1 + Fête ×2 au carnet (option C)", real=True, repair_s=REPAIR_REAL_S, welcome_ui=True,
                     carnet_party_s=300)
    results.append(now_c)

    keys = ["Léa", "réparation 1/3", "gare 3/3", "fin de l'accueil (cadeau)", "1er décor", "carnet",
            "télésiège section 1", "achats à 3:00 / 10:00 / 15:00", "plus longue attente avant 3:00", "perdus"]
    print("\n=== Jalons (temps de jeu, la main rendue au joueur = 0:00 du modèle + arrivée) ===")
    for r in results:
        s = summary(r)
        print(f"\n{r['name']}")
        print("  " + " ; ".join(f"{k} {s[k]}" for k in keys))
        print("  argent gagné (clients + primes + cadeau) à 5:00 / 10:00 / 15:00 : "
              + " / ".join(eur(gained_at(r, x)) for x in (300, 600, 900)))
        ev = {k: v for k, v in r["events"].items() if k.startswith("Fête")}
        if ev:
            print("  " + " ; ".join(f"{k} {mmss(v)}" for k, v in ev.items()))
    # Contrôles de la proposition B (ceux qui comptent pour la courbe et les décisions)
    print("\n=== Contrôles des variantes ===")
    chk = []

    def c(label, cond, detail):
        chk.append(bool(cond))
        print(f" [{'OK' if cond else 'NON'}] {label} : {detail}")

    for r in (p2, p3):
        s = summary(r)
        rep = r["events"].get("grande réparation 1/3, 2/3, 3/3") or []
        lea = r["events"].get("Léa")
        n3 = sum(1 for t, p, *_ in r["log"] if t <= 180 and p != "LookCounter")
        c(f"{r['name']} : gare 3/3 avant 6:00", rep and rep[-1] <= 360, s["gare 3/3"])
        c(f"{r['name']} : Léa entre 1:50 et 2:30 (inchangée)", lea is not None and 110 <= lea <= 150, s["Léa"])
        c(f"{r['name']} : 6 à 8 plaques à 3:00", 6 <= n3 <= 8, str(n3))
        c(f"{r['name']} : carnet à ±45 s du code d'aujourd'hui (courbe B au même endroit)",
          r["carnet"] and now["carnet"] and abs(r["carnet"] - now["carnet"]) <= 45,
          f"{s['carnet']} contre {mmss(now['carnet'])}")
        c(f"{r['name']} : aucun client perdu", s["perdus"] == 0, str(s["perdus"]))
        c(f"{r['name']} : plus longue attente avant 3:00 ≤ 16 s (le code d'aujourd'hui fait 16 s dans ce modèle)",
          max(O.early_gaps(r)) <= 16, s["plus longue attente avant 3:00"])
        lines_ok = all(v == sorted(v) for v in r["sc"]["lines"].values())
        c(f"{r['name']} : lignes d'amélioration toujours croissantes", lines_ok, "Poles, Cable, Motor")
    if VERBOSE:
        for r in results:
            print(f"\n--- {r['name']} : achats (temps, plaque, prix à l'écran, en poche après) ---")
            for t, pid, price, spent, gained, money, *_ in r["log"]:
                if t <= 960:
                    print(f"   {mmss(t):>6} {pid:<16} {eur(price):>10} {eur(money):>10}")
    print("\nRésultat : " + ("contrôle 0 OK ; " if ok0 else "contrôle 0 EN ÉCHEC ; ")
          + f"{sum(chk)}/{len(chk)} contrôles des variantes OK")
    return 0 if ok0 else 1


if __name__ == "__main__":
    sys.exit(main())
