"""« La beauté qui rapporte vraiment » (DEC-073 point 7, plan Ultra U2) : paliers de beauté par lieu, effet en jeu.

Propriétaire : game-economy-designer. Référence : docs/design/BEAUTE_QUI_RAPPORTE.md (v0.1, proposition, 2026-12-09).
Usage : py -I -X utf8 tools/validation/economy_beauty_sim.py [-v]
Python 3 standard, déterministe, LECTURE SEULE. Réutilise :
- economy_village_levels_sim.Station (modèle V1 : Config actuelle + contenu V1, recette possible = clients servis ×
  dépense, comparée à la courbe centrale) et buy_timeline (niveaux des commerces du village) ;
- economy_village_sim (plaques du village : parts et prix des commerces) ; skilltree_xp_sim (courbe v4, 0 à 25 min).

Règle proposée (BEAUTE_QUI_RAPPORTE §2) :
- La beauté d'un lieu (0 à 100, règles du GDD §10.3 inchangées) donne 4 PALIERS : 25 Coquet, 50 Charmant,
  75 Superbe, 100 Carte postale. Superbe demande un bâtiment du lieu en version 2 (apparence), Carte postale en
  version 3 (village : un commerce au niveau 2 / 3).
- Chaque palier fait ACHETER plus dans le lieu : +1, +1, +2, +2 clients sur 100 (pied des pistes : petits endroits ;
  location : skis de test loués par les clients déjà équipés ; buvette : un chocolat à l'encaissement, comme
  BarShare ; village : un achat en plus dans les commerces du village, à tour de rôle). Même règle déterministe que les petits endroits, à l'encaissement.
  Aucun argent direct, aucun multiplicateur (D11) ; la Fête double ces achats comme les autres (×2, jamais ×3).
- Effets existants gardés tels quels : satisfaction (beauté de la station / 10, +10 au plus), 2e tasse à la buvette
  (40 % × beauté / 100), critère Beauté du Guide des Neiges (20 points sur 100).

Profils (trajectoires de beauté ÉCRITES, hypothèses : le modèle ne place pas les décors) :
- « ignore »      : n'achète ni décor ni apparence ; le village a seulement ses décors fixes et ses niveaux ;
- « décor seul »  : décore comme le central, n'achète jamais d'apparence (paliers 1 et 2 seulement) ;
- « central »     : petits plus du Réveil, décor après le carnet, apparences au rythme de PALIERS_VISUELS (10 %) ;
- « pressé »      : met tout dans la beauté dès que possible (apparences du joueur « pressé » de PALIERS_VISUELS).

Contrôles (sortie « TOUS LES CONTRÔLES PASSENT » attendue) : voir la fin de main().
Limites : pas un miroir du serveur ; rattachement des décors du Réveil aux lieux estimé d'après ValleyTemplate.Spots
(rayon 30 m) ; avant 25 min, clients de la courbe v4 ; les achats « en plus » ne sont pas limités par les files ;
la note, les étoiles et le Guide ne sont pas resimulés (effets existants inchangés).
"""
from __future__ import annotations

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import economy_village_levels_sim as VL  # noqa: E402

V, U, SIM, VS = VL.V, VL.U, VL.SIM, VL.VS
VERBOSE = "-v" in sys.argv
INF = math.inf

# ---------------------------------------------------------------------------
# 1. Valeurs proposées (à reporter dans Config/Economy.Beauty si Mathis valide).
# ---------------------------------------------------------------------------
THRESHOLDS = (25, 50, 75, 100)
NAMES = ("Coquet", "Charmant", "Superbe", "Carte postale")
GATE_VERSION = (None, None, 2, 3)  # version d'apparence demandée pour chaque palier
POINTS = {  # points de part ajoutés par palier (cumulés)
    "Base": (1, 1, 2, 2), "Rental": (1, 1, 2, 2), "Cafe": (1, 1, 2, 2), "Village": (1, 1, 2, 2)}
LIEUX = ("Base", "Rental", "Cafe", "Village")
LABEL = {"Base": "Pied des pistes", "Rental": "Location", "Cafe": "Buvette", "Village": "Village"}
CAFE_PRICE = 2.50  # chocolat de la buvette (poêle, niv. 2)
RENTERS = 0.5  # 1 client sur 2 loue (NoGearShare) ; les paliers de la location visent l'AUTRE moitié (skis de test)
SECOND_CUP_MAX = 0.40
POINTS_CAP = 6  # par lieu

# ---------------------------------------------------------------------------
# 2. Trajectoires de beauté brute (minute, beauté) et dates des versions 2 / 3 du bâtiment du lieu.
#    Réveil (ARBRE §3.3, achats v4) : sapin 0:26 (pied des pistes), fanions 1:07 et lanterne 2:18, mât 6:40
#    (location / pied des pistes, ValleyTemplate.Spots), banc 0:38, luge 4:23, transat 8:45 (coin détente de la
#    buvette, comptés quand la buvette existe : 5:38). Apparences : PALIERS_VISUELS §3.2 (central 10 % : téléski v2
#    26 min, v3 1 h 21 ; buvette v2 24 min, v3 1 h 10 ; guichet v2 17 min, v3 50 min). Village : décors fixes +5
#    (fontaine 59:44, sapin 1 h 24, kiosque 1 h 56, éclairage 2 h 32, bar de glace 2 h 48), décor libre du joueur,
#    +5 par niveau de commerce (VILLAGE_NIVEAUX).
# ---------------------------------------------------------------------------
VILLAGE_FIXED = [(59.7, 5), (84, 10), (116, 15), (152, 20), (168, 25)]
PROFILES = {
    "ignore": dict(
        raw={"Base": [], "Rental": [], "Cafe": [], "Village": []},
        gates={"Base": (INF, INF), "Rental": (INF, INF), "Cafe": (INF, INF)}, village_decor=[]),
    "décor seul": dict(
        raw={"Base": [(0.43, 19), (2.3, 57), (6.67, 100)], "Rental": [(1.12, 25), (14.2, 60), (16, 100)],
             "Cafe": [(5.63, 52), (8.75, 70), (14, 100)], "Village": []},
        gates={"Base": (INF, INF), "Rental": (INF, INF), "Cafe": (INF, INF)},
        village_decor=[(65, 30), (84, 50), (116, 70)]),
    "central": dict(
        raw={"Base": [(0.43, 19), (2.3, 57), (6.67, 100)], "Rental": [(1.12, 25), (14.2, 60), (16, 100)],
             "Cafe": [(5.63, 52), (8.75, 70), (14, 100)], "Village": []},
        gates={"Base": (26, 81), "Rental": (17, 50), "Cafe": (24, 70)},
        village_decor=[(65, 30), (84, 50), (116, 70)]),
    "pressé": dict(
        raw={"Base": [(0.43, 19), (2.3, 57), (6.67, 100)], "Rental": [(1.12, 25), (13, 100)],
             "Cafe": [(5.63, 52), (8.75, 70), (13, 100)], "Village": []},
        gates={"Base": (20, 55), "Rental": (13, 35), "Cafe": (18, 45)},
        village_decor=[(42, 40), (50, 60), (60, 75)]),
}


def step_value(points, m):
    v = 0.0
    for t, b in points:
        if t <= m:
            v = b
    return v


class Beauty:
    def __init__(self):
        tl, _ = VL.buy_timeline("central")
        self.levels = [(t / 60.0, pid) for t, pid in tl]
        lv2 = [t for t, pid in self.levels if VL.PQ[pid][2] == 2]
        lv3 = [t for t, pid in self.levels if VL.PQ[pid][2] == 3 and VL.PQ[pid][3] == VL.PQ[pid][4]]
        self.village_gates = (min(lv2) if lv2 else INF, min(lv3) if lv3 else INF)

    def raw(self, prof, lieu, m):
        p = PROFILES[prof]
        if lieu != "Village":
            return step_value(p["raw"][lieu], m)
        if m < 41.25:  # 1re plaque du village (VILLAGE §4.2, central)
            return 0.0
        fixed = step_value(VILLAGE_FIXED, m)
        levels = 5 * sum(1 for t, _ in self.levels if t <= m)
        return min(100.0, fixed + levels + step_value(p["village_decor"], m))

    def gates(self, prof, lieu):
        return self.village_gates if lieu == "Village" else PROFILES[prof]["gates"][lieu]

    def palier(self, prof, lieu, m):
        """Nombre de paliers acquis (0 à 4) : seuil de beauté brute ET version demandée."""
        b = self.raw(prof, lieu, m)
        v2, v3 = self.gates(prof, lieu)
        n = 0
        for i, th in enumerate(THRESHOLDS):
            gate = GATE_VERSION[i]
            ok_gate = gate is None or (gate == 2 and m >= v2) or (gate == 3 and m >= v3)
            if b >= th and ok_gate:
                n = i + 1
            else:
                break
        return n

    def points(self, prof, lieu, m):
        return min(POINTS_CAP, sum(POINTS[lieu][:self.palier(prof, lieu, m)]))

    def palier_times(self, prof, lieu, horizon=600):
        out, last = [], 0
        m = 0.0
        while m <= horizon:
            n = self.palier(prof, lieu, m)
            if n > last:
                out.extend((m, NAMES[k]) for k in range(last, n))
                last = n
            m = round(m + 1 / 60, 6) if m < 30 else m + 1
        return out


# ---------------------------------------------------------------------------
# 3. Effet en euros par client encaissé (achats « en plus » du lieu).
# ---------------------------------------------------------------------------
def village_shops(st, m):
    owned = {b[1] for b in st.sc["village_buys"] if b[0] <= m * 60}
    shops = {}
    for p in VS.IDS:
        if p in owned and "shop" in VS.EFFECT[p]:
            shops[VS.BUILDING[p]] = VS.EFFECT[p]["shop"]
    return shops


def per_client(st, bea, prof, m, levels_owned):
    """€ en plus par client encaissé, par lieu (paliers de beauté seulement)."""
    out = {}
    pts = {lieu: bea.points(prof, lieu, m) for lieu in LIEUX}
    # Pied des pistes : petits endroits construits (part bornée à 100).
    small = 0.0
    if m * 60 >= U.CARNET and pts["Base"]:
        n = U.owned_at(st.lines, st.buys, m * 60)
        L = {ln["key"]: ln for ln in st.lines}
        common = sum(L["SmallSpots/Common"]["amounts"][i] for i in range(n.get("SmallSpots/Common", 0))) \
            if "SmallSpots/Common" in L else 0
        for ln in st.lines:
            if ln["effect"] == "SmallSpot" and n.get(ln["key"], 0) >= 1:
                share, price = ln["amounts"][0]
                small += (min(100, share + common + pts["Base"]) - min(100, share + common)) / 100.0 * price / 100.0
    out["Base"] = small
    if pts["Rental"]:  # skis de test : clients déjà équipés qui louent quand même, au prix de la location
        rental_price = 3.50
        if m * 60 >= U.CARNET:
            n = U.owned_at(st.lines, st.buys, m * 60)
            L = {ln["key"]: ln for ln in st.lines}
            gear = sum(L["Rental/Gear"]["amounts"][i] for i in range(n.get("Rental/Gear", 0))) \
                if "Rental/Gear" in L else 0
            rental_price = 4.00 + gear / 100.0
        out["Rental"] = (1 - RENTERS) * pts["Rental"] / 100.0 * rental_price
    else:
        out["Rental"] = 0.0
    out["Cafe"] = (pts["Cafe"] / 100.0 * CAFE_PRICE) if m >= 5.63 else 0.0
    # Village : UN achat en plus pour `points` clients sur 100, dans les commerces du village à tour de rôle (prix
    # moyen des commerces construits, au niveau du moment).
    vil = 0.0
    if pts["Village"]:
        prices = []
        for b, (part, price) in village_shops(st, m).items():
            if b in VL.LEVEL1:
                part_price = VL.LEVEL1[b]
                for pid in VL.IDS:
                    q = VL.PQ[pid]
                    if q[1] == b and pid in levels_owned and q[3] == q[4]:
                        part_price = q[8]
                price = part_price[1]
            prices.append(price)
        if prices:
            vil = pts["Village"] / 100.0 * sum(prices) / len(prices)
    out["Village"] = vil
    return out


def served_at(st, m):
    if m < 25:
        return float(SIM.V4_SERVED[int(m)])
    return st.at(m)[1]["served"]


def bar_share_at(st, m):
    if m < 5.63:
        return 0.0
    if m < 6.53:
        return 0.15
    if m < 8.55:
        return 0.40
    if m < 25:
        return 0.45
    n = U.owned_at(st.lines, st.buys, m * 60)
    L = {ln["key"]: ln for ln in st.lines}
    terr = sum(L["Cafe/Terrace"]["amounts"][i] for i in range(n.get("Cafe/Terrace", 0))) if "Cafe/Terrace" in L else 0
    return min(100, 45 + terr) / 100.0


def second_cup(st, bea, prof, m):
    """Effet EXISTANT (GDD §10.3) : € par minute de 2e tasse."""
    b = bea.raw(prof, "Cafe", m)
    price = 2.00 if m < 8.55 else CAFE_PRICE
    return served_at(st, m) * bar_share_at(st, m) * SECOND_CUP_MAX * b / 100.0 * price


def main():
    results = []

    def chk(label, ok, detail=None):
        results.append(ok)
        print(f"  [{'OK' if ok else 'ÉCHEC'}] {label}" + ("" if ok or detail is None else f" : {detail}"))

    st = VL.Station()
    bea = Beauty()
    lv_owned = lambda m: {pid for t, pid in bea.levels if t <= m}  # noqa: E731

    print("Paliers de beauté (heure d'obtention), par profil")
    for prof in PROFILES:
        parts = []
        for lieu in LIEUX:
            tl = bea.palier_times(prof, lieu)
            parts.append(f"{LABEL[lieu]} : " + (", ".join(f"{n} {U.mmss(t * 60)}" for t, n in tl) or "aucun"))
        print(f"  {prof:<11} " + " | ".join(parts))
    print(f"  (village : Superbe possible dès le 1er commerce niv. 2 à {U.mmss(bea.village_gates[0] * 60)}, "
          f"Carte postale dès le 1er niv. 3 à {U.mmss(bea.village_gates[1] * 60)})")

    # --- 10 premières minutes (courbe v4) ---
    print("\n10 premières minutes (central, courbe v4 : clients servis et recettes par minute)")
    rev10 = sum(SIM.V4_EUR[:10])
    new10 = sum(served_at(st, m + 0.5) * sum(per_client(st, bea, "central", m + 0.5, set()).values()) for m in range(10))
    cup10 = sum(second_cup(st, bea, "central", m + 0.5) for m in range(10))
    pal10 = [(lieu, t, n) for lieu in LIEUX for t, n in bea.palier_times("central", lieu, 10)]
    print(f"  recettes 0-10 min : {rev10:,.2f} € ; paliers (nouveau) : +{new10:.2f} € ({new10 / rev10 * 100:.2f} %) ;"
          f" 2e tasse (existant) : +{cup10:.2f} € ({cup10 / rev10 * 100:.1f} %)".replace(",", " "))
    print("  moments « palier » avant 10:00 : " + ", ".join(f"{LABEL[l]} {n} {U.mmss(t * 60)}" for l, t, n in pal10))

    # --- 25 min à 10 h ---
    marks = [25, 40, 60, 90, 120, 180, 240, 300, 360, 480, 600]
    print("\nRecette en plus grâce aux paliers (nouveau), en % de la recette possible du modèle")
    print("  " + f"{'':<12}" + "".join(f"{U.mmss(m * 60):>9}" for m in marks))
    gains, cum = {}, {}
    for prof in PROFILES:
        row = []
        tot_base, tot_new = 0.0, 0.0
        for m in range(25, 601):
            inc = st.at(m)[0]
            extra = served_at(st, m) * sum(per_client(st, bea, prof, m, lv_owned(m)).values())
            tot_base += inc
            tot_new += extra
            if m in marks:
                gains[(prof, m)] = extra / inc
        cum[prof] = tot_new / tot_base
        print(f"  {prof:<12}" + "".join(f"{gains[(prof, m)] * 100:>8.1f}%" for m in marks)
              + f"   cumul 25 min-10 h : {cum[prof] * 100:+.1f} %")
    print("\nDétail central (€ par client encaissé, par lieu) et 2e tasse (existant, €/min)")
    for m in (40, 120, 300, 600):
        d = per_client(st, bea, "central", m, lv_owned(m))
        print(f"  {U.mmss(m * 60):>7} : " + " · ".join(f"{LABEL[k]} {v:.2f} €" for k, v in d.items())
              + f" ; servis {served_at(st, m):.0f}/min ; 2e tasse {second_cup(st, bea, 'central', m):.0f} €/min")

    # --- Rentabilité des achats qui ouvrent un palier (apparences des bâtiments, central) ---
    print("\nAchats qui ouvrent un palier (central) : prix / gain au moment de l'achat")
    gate_buys = [("Guichet v2", "Rental", 17, 25), ("Buvette v2", "Cafe", 24, 50), ("Téléski v2", "Base", 26, 60),
                 ("Guichet v3", "Rental", 50, 250), ("Buvette v3", "Cafe", 70, 500), ("Téléski v3", "Base", 81, 600)]
    paybacks = []
    for name, lieu, m, price in gate_buys:
        before = served_at(st, m) * per_client(st, bea, "central", m - 0.01, lv_owned(m))[lieu]
        after = served_at(st, m) * per_client(st, bea, "central", m + 0.01, lv_owned(m))[lieu]
        gain = after - before
        pb = price / gain if gain > 0 else INF
        paybacks.append((name, pb))
        print(f"  {name:<11} {U.mmss(m * 60):>7} : {price:>4} € pour +{gain:.1f} €/min -> rentable en {pb:.0f} min")

    # --- Inflation : recette / courbe ---
    peak0 = max(st.at(m)[0] / st.curve(m) for m in range(25, 601, 5))
    peak1 = max((st.at(m)[0] + served_at(st, m) * sum(per_client(st, bea, "central", m, lv_owned(m)).values()))
                / st.curve(m) for m in range(25, 601, 5))
    print(f"\nRecette possible / courbe : pic {peak0:.2f} sans les paliers, {peak1:.2f} avec (central, 25 min-10 h)")

    print("\nContrôles")
    chk(f"10 premières minutes : les paliers ajoutent <= 1 % de recette ({new10 / rev10 * 100:.2f} %)",
        new10 / rev10 <= 0.01)
    chk(f"10 premières minutes : au moins 2 moments « palier » visibles avant 10:00 ({len(pal10)})", len(pal10) >= 2)
    chk("10 premières minutes : pas de raccourci (petits plus liés à la voie Chantier : pressé = central avant 12:41)",
        all(bea.palier("pressé", l, m / 60) == bea.palier("central", l, m / 60) for l in LIEUX for m in range(0, 761)))
    chk(f"pas inutile sur 10 h : central +{cum['central'] * 100:.1f} % (cumul 25 min-10 h) >= +3 %",
        cum["central"] >= 0.03)
    chk(f"pas dominant sur 10 h : central <= +10 % ({cum['central'] * 100:.1f} %)", cum["central"] <= 0.10)
    chk(f"pressé pas dominant : pressé - central <= 1 point ({(cum['pressé'] - cum['central']) * 100:.2f})",
        cum["pressé"] - cum["central"] <= 0.01)
    chk(f"les versions comptent : central - décor seul >= 1 point ({(cum['central'] - cum['décor seul']) * 100:.1f})",
        cum["central"] - cum["décor seul"] >= 0.01)
    chk(f"jamais punitif : ignorer la beauté garde >= 90 % de la recette du central (cumul "
        f"{(1 + cum['ignore']) / (1 + cum['central']) * 100:.1f} %)",
        (1 + cum["ignore"]) / (1 + cum["central"]) >= 0.90)
    chk("achats qui ouvrent un palier : versions 2 rentables en 60 min au plus, versions 3 (d'abord un achat de look)"
        " en 180 min au plus (" + ", ".join(f"{n} {p:.0f}" for n, p in paybacks) + ")",
        all(p <= (60 if "v2" in n else 180) for n, p in paybacks))
    chk(f"pas d'inflation : le pic recette / courbe monte de 0,05 au plus ({peak0:.2f} -> {peak1:.2f})",
        peak1 <= peak0 + 0.05)
    chk("plafonds : <= 6 points par lieu, seuils croissants, Superbe et Carte postale liés à une version",
        all(sum(v) <= POINTS_CAP for v in POINTS.values()) and list(THRESHOLDS) == sorted(THRESHOLDS)
        and GATE_VERSION[2:] == (2, 3))
    # D11 : l'effet est une somme d'euros PAR CLIENT ENCAISSÉ (0 client -> 0 €), chaque terme <= prix d'un achat du lieu
    # × points / 100 (aucun multiplicateur de recette). Contrôle : borne par client à 10 h, tous lieux au maximum.
    worst = per_client(st, bea, "central", 600, lv_owned(600))
    bound = POINTS_CAP / 100.0 * (7.50 + (1 - RENTERS) * 6.00 + CAFE_PRICE + 8.00)
    chk(f"D11 : euros par client encaissé seulement, bornés ({sum(worst.values()):.2f} € <= {bound:.2f} € par client)",
        sum(worst.values()) <= bound)

    print("\nRésultat : " + ("TOUS LES CONTRÔLES PASSENT" if all(results) else f"{results.count(False)} CONTRÔLE(S) EN ÉCHEC"))
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
