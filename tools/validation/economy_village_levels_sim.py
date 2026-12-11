"""Niveaux 2 et 3 des commerces du village (café, restaurant, 3 boutiques) : prix, effets, rentabilité, rythme.

Propriétaire : game-economy-designer. Référence : docs/design/VILLAGE_NIVEAUX.md (v0.1, proposition, 2026-12-09).
Usage : py -I -X utf8 tools/validation/economy_village_levels_sim.py [-v]
Python 3 standard, déterministe, LECTURE SEULE. Réutilise le modèle de station le plus complet du dépôt :
economy_v1_content_sim (Config actuelle + contenu V1 : école, bar, cabane, hôtel ; recette possible = clients servis ×
dépense, comparée à la courbe centrale) ; economy_village_sim (plaques du village, parts et prix des commerces).

Règles modélisées (VILLAGE_NIVEAUX §2) :
- Même logique que l'école et l'hôtel (CONTENU_V1 §3.6) : un niveau = 1 plaque (2 étapes pour le niveau 3 du café et
  du restaurant), débloqué au N-ième client ET au niveau précédent du même bâtiment ; chaque étape rapporte dès son
  achat (règle 4 du village : la 1re étape d'un niveau en 2 étapes donne la moitié du gain).
- Effet = part des clients encaissés qui achètent × prix (même règle déterministe que les petits endroits) ; le
  niveau remplace la part et le prix du niveau d'avant. Chaque plaque : beauté du village +5 (BEAUTE_QUI_RAPPORTE).
- Porte-monnaie séparé : 15 % des recettes à partir du 1er déblocage, la plaque la moins chère d'abord (comme le V1).

Contrôles (sortie « TOUS LES CONTRÔLES PASSENT » attendue) : voir la fin de main().
Limites : pas un miroir du serveur ; les recettes après 25 min sont celles du modèle V1 (hypothèses de l'arbre) ; le
porte-monnaie de 15 % n'est pas retiré des améliorations (retard estimé et imprimé) ; Fête, primes, arbre et beauté
non comptés ; la part des commerces n'est pas réduite par la file de la buvette.
"""
from __future__ import annotations

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import economy_v1_content_sim as V  # noqa: E402

U, SIM, VS = V.U, V.SIM, V.VS
VERBOSE = "-v" in sys.argv
WALLET_SHARE = 0.15

# Niveau 1 = la dernière étape d'aujourd'hui (economy_village_sim.PLATES) : (part %, prix €).
LEVEL1 = {"Cafe": (25, 2.00), "Restaurant": (20, 4.50), "Boutique1": (25, 2.00), "Boutique2": (20, 2.50),
          "Boutique3": (20, 2.50)}
NAMES = {"Cafe": "Café du village", "Restaurant": "Restaurant", "Boutique1": "Boutique (souvenirs)",
         "Boutique2": "Boutique (sport)", "Boutique3": "Boutique (fromages et douceurs)"}
# (id, bâtiment, niveau, étape, nb d'étapes, nom de la plaque, prix en centimes, déblocage (clients), (part %, prix €)
#  à la fin du niveau, beauté du village)
PLAQUES = [
    ("Cafe2", "Cafe", 2, 1, 1, "Café : terrasse chauffée", 150_000, 15_000, (30, 2.50), 5),
    # 2026-12-11 (CARTE_6_HEURES, accord du créateur) : les 3 boutiques niv. 2 au 20 000e client (45 000e avant).
    # Effets réduits pour le contrôle d'inflation (pic 1,23 sinon) : souvenirs (30 %, 3 €) -> (25 %, 2,75 €), sport et
    # fromages (25 %, 3,50 €) -> (20 %, 3 €) ; prix réduits pour la rentabilité (4 000 / 3 500 € -> 1 500 / 1 000 €).
    # Le niveau 3 (inchangé) remplace le niveau 2 : la fin de partie (10 h) ne bouge pas.
    ("Shop1L2", "Boutique1", 2, 1, 1, "Souvenirs : vitrine et auvent", 150_000, 20_000, (25, 2.75), 5),
    ("Shop2L2", "Boutique2", 2, 1, 1, "Sport : vitrine et auvent", 100_000, 20_000, (20, 3.00), 5),
    ("Shop3L2", "Boutique3", 2, 1, 1, "Fromages : vitrine et auvent", 100_000, 20_000, (20, 3.00), 5),
    ("Resto2", "Restaurant", 2, 1, 1, "Restaurant : salle à l'étage", 600_000, 50_000, (25, 6.00), 5),
    ("Cafe3a", "Cafe", 3, 1, 2, "Café : véranda vitrée", 350_000, 55_000, (40, 3.50), 5),
    ("Cafe3b", "Cafe", 3, 2, 2, "Café : salon de thé et poêle", 500_000, 55_000, (40, 3.50), 5),
    ("Shop1L3", "Boutique1", 3, 1, 1, "Souvenirs : étage et enseigne lumineuse", 550_000, 60_000, (35, 3.50), 5),
    ("Shop2L3", "Boutique2", 3, 1, 1, "Sport : étage et atelier de fartage", 550_000, 60_000, (30, 4.00), 5),
    ("Shop3L3", "Boutique3", 3, 1, 1, "Fromages : étage et cave d'affinage", 550_000, 60_000, (30, 4.00), 5),
    ("Resto3a", "Restaurant", 3, 1, 2, "Restaurant : terrasse panoramique", 400_000, 65_000, (30, 7.00), 5),
    ("Resto3b", "Restaurant", 3, 2, 2, "Restaurant : cheminée et table du chef", 600_000, 65_000, (30, 7.00), 5),
]
IDS = [p[0] for p in PLAQUES]
PQ = {p[0]: p for p in PLAQUES}


def shop_value(part_price):
    part, price = part_price
    return part / 100.0 * price


def level_shop(building, owned):
    """(part, prix) en vigueur pour un bâtiment, et fraction appliquée (étape 1 d'un niveau à 2 étapes = moitié)."""
    cur = LEVEL1[building]
    value = shop_value(cur)
    for pid in IDS:
        p = PQ[pid]
        if p[1] != building or pid not in owned:
            continue
        new_value = shop_value(p[8])
        if p[4] == 2 and p[3] == 1 and not any(q[0] in owned for q in PLAQUES if q[1] == building and q[2] == p[2]
                                                and q[3] == 2):
            value = value + (new_value - value) / 2  # 1re étape d'un niveau en 2 étapes : la moitié du gain
        else:
            value = new_value
    return value


def delta_per_client(owned):
    return sum(level_shop(b, owned) - shop_value(LEVEL1[b]) for b in LEVEL1)


def requires(pid):
    p = PQ[pid]
    if p[3] == 2:
        return [q[0] for q in PLAQUES if q[1] == p[1] and q[2] == p[2] and q[3] == 1]
    if p[2] == 3:
        return [q[0] for q in PLAQUES if q[1] == p[1] and q[2] == 2]
    return []


def buy_timeline(scn_name):
    scn = SIM.SCENARIOS[scn_name]
    ct = V.client_times(scn, sorted({p[7] for p in PLAQUES}))
    first = min(ct.values()) if ct else None
    owned, out, wallet = {}, [], 0.0
    if first is None:
        return out, ct
    for t in range(first, 14 * 3600):
        wallet += U.income(t / 60.0, scn) * 100 / 60.0 * WALLET_SHARE
        while True:
            cands = [pid for pid in IDS if pid not in owned and ct.get(PQ[pid][7]) is not None
                     and ct[PQ[pid][7]] <= t and all(r in owned for r in requires(pid))]
            if not cands:
                break
            pid = min(cands, key=lambda x: (PQ[x][6], IDS.index(x)))
            if wallet + 1e-9 < PQ[pid][6]:
                break
            wallet -= PQ[pid][6]
            owned[pid] = t
            out.append((t, pid))
        if len(owned) == len(IDS):
            break
    return out, ct


class Station:
    """Modèle V1 (APRÈS : Config actuelle + contenu V1), calé comme economy_v1_content_sim."""

    def __init__(self):
        cfg = U.PC.load_config()
        self.lines = U.catalog_before(cfg)
        self.central = SIM.SCENARIOS["central"]
        self.sc = U.side_runs("central")
        b_buys, _, _, _, _ = V.simulate(self.lines, "central", self.sc, with_v1=False)
        self.buys, self.owned, _, self.up_done, _ = V.simulate(self.lines, "central", self.sc, with_v1=True)
        n25 = U.owned_at(self.lines, b_buys, 25 * 60)
        pw25 = U.power(self.lines, n25, 25 * 60, self.sc)
        self.a0 = 34.1 / pw25["arrivals"]
        served25 = min(pw25["arrivals"] * self.a0, pw25["lifts"], pw25["counter"])
        self.base = (U.income(25, self.central) - sum(min(r, served25 * e) * a * p for r, e, a, p in pw25["offers"])) \
            / served25 - pw25["value"]
        self._cache = {}

    def at(self, m):
        """(recette possible €/min, détail) au temps m (minutes, entier ou non)."""
        key = round(m, 3)
        if key not in self._cache:
            r, inc, d = V.ratio_at(self.lines, self.buys, self.owned, self.sc, self.a0, self.base, m, True,
                                   self.central)
            self._cache[key] = (inc, d)
        return self._cache[key]

    def curve(self, m):
        return U.income(m, self.central)


def main():
    results = []

    def chk(label, ok, detail=None):
        results.append(ok)
        print(f"  [{'OK' if ok else 'ÉCHEC'}] {label}" + ("" if ok or detail is None else f" : {detail}"))

    st = Station()
    tl = {s: buy_timeline(s) for s in ("central", "prudent", "rapide")}
    central_tl, ct = tl["central"]
    bought = dict((pid, t) for t, pid in central_tl)

    print("Niveaux des commerces du village : achats (scénario central, porte-monnaie 15 %)")
    print(f"  {'heure':>7}  {'plaque':<44} {'prix':>10} {'gain':>10} {'rentable en':>12}")
    paybacks = {}
    for t, pid in central_tl:
        p = PQ[pid]
        m = t / 60.0
        before = {k for k, tb in bought.items() if tb < t}
        after = before | {pid}
        _, d = st.at(m)
        gain = d["served"] * (delta_per_client(after) - delta_per_client(before))
        pb = (p[6] / 100.0) / gain if gain > 0 else math.inf
        paybacks[pid] = pb
        print(f"  {U.mmss(t):>7}  {p[5]:<44} {p[6] / 100:>9,.0f}€ {gain:>8,.0f}€/min {pb:>9.0f} min".replace(",", " "))
    total = sum(p[6] for p in PLAQUES) / 100.0
    print(f"  total {total:,.0f} € ; déblocages : ".replace(",", " ")
          + ", ".join(f"{n} clients {U.mmss(t)}" for n, t in sorted(ct.items())))

    print("\nPar bâtiment : dépense par client encaissé (part × prix)")
    full = set(IDS)
    for b in LEVEL1:
        lv = [shop_value(LEVEL1[b])] + [shop_value(p[8]) for p in PLAQUES if p[1] == b and p[3] == p[4]]
        print(f"  {NAMES[b]:<32} niv. 1 {lv[0]:.2f} € → niv. 2 {lv[1]:.2f} € → niv. 3 {lv[2]:.2f} €")
    vil1 = sum(shop_value(v) for v in LEVEL1.values())
    print(f"  5 commerces : {vil1:.2f} € → {vil1 + delta_per_client(full):.2f} € par client "
          f"(patinoire non concernée)")

    print("\nRecette possible / courbe centrale (modèle V1), sans et avec les niveaux du village")
    marks = [180, 240, 300, 360, 420, 480, 540, 600]
    ratios = {}
    for m in marks:
        inc, d = st.at(m)
        owned = {pid for pid, tb in bought.items() if tb <= m * 60}
        extra = d["served"] * delta_per_client(owned)
        r0 = inc / st.curve(m)
        r1 = (inc + extra) / st.curve(m)
        ratios[m] = (r0, r1)
        print(f"  {U.mmss(m * 60):>7}  sans {r0:.2f}  avec {r1:.2f}  (+{extra:,.0f} €/min)".replace(",", " "))
    peak0 = max(st.at(m)[0] / st.curve(m) for m in range(180, 601, 5))
    peak1, peak1_at, rise, rise_at = 0.0, 180, 0.0, 180
    for m in range(180, 601, 5):
        inc, d = st.at(m)
        owned = {pid for pid, tb in bought.items() if tb <= m * 60}
        r1 = (inc + d["served"] * delta_per_client(owned)) / st.curve(m)
        if r1 > peak1:
            peak1, peak1_at = r1, m
        if r1 - inc / st.curve(m) > rise:
            rise, rise_at = r1 - inc / st.curve(m), m
    print(f"  pic : sans {peak0:.2f} ; avec {peak1:.2f} à {U.mmss(peak1_at * 60)} ; plus forte hausse +{rise:.2f}"
          f" à {U.mmss(rise_at * 60)}")

    print("\nAutres profils (déblocages au N-ième client, même porte-monnaie de 15 %)")
    ends = {}
    for s in ("prudent", "central", "rapide"):
        tls, cts = tl[s]
        ends[s] = tls[-1][0] if len(tls) == len(IDS) else None
        first = min(cts.values()) if cts else None
        print(f"  {s:<8} 1er déblocage {U.mmss(first) if first else '—'} ; 1re plaque "
              f"{U.mmss(tls[0][0]) if tls else '—'} ; tout fini {U.mmss(ends[s]) if ends[s] else 'après 14 h'}")

    late = sorted([t for t, _ in central_tl if t >= st.up_done] + [tb for tb in st.owned.values() if tb >= st.up_done])
    gaps = U.gaps_of([st.up_done] + late) if late else [0.0]
    early_cost = sum(PQ[pid][6] for pid, tb in bought.items() if st.up_done is None or tb < st.up_done) / 100.0
    delay = early_cost / st.curve(st.up_done / 60.0) / (1 - WALLET_SHARE) if st.up_done else 0.0
    inc_window = sum(U.income(m, st.central) for m in range(central_tl[0][0] // 60, central_tl[-1][0] // 60 + 1))
    print(f"\nRythme (central) : après les améliorations ({U.mmss(st.up_done)}), {len(late)} plaques (village et V1),"
          f" écarts {min(gaps):.1f} à {max(gaps):.1f} min ; "
          f"coût = {total / inc_window * 100:.1f} % des recettes de la fenêtre ; retard estimé des améliorations "
          f"(finies à {U.mmss(st.up_done)}) : {delay:.1f} min")

    print("\nContrôles")
    pb2 = [paybacks[p[0]] for p in PLAQUES if p[2] == 2]
    pb3 = [paybacks[p[0]] for p in PLAQUES if p[2] == 3]
    chk(f"rentabilité de chaque plaque entre 20 et 120 min ({min(paybacks.values()):.0f} à "
        f"{max(paybacks.values()):.0f})", all(20 <= v <= 120 for v in paybacks.values()))
    chk(f"rentabilité moyenne : niv. 2 <= 60 min ({sum(pb2) / len(pb2):.0f}), niv. 3 <= 90 min "
        f"({sum(pb3) / len(pb3):.0f})", sum(pb2) / len(pb2) <= 60 and sum(pb3) / len(pb3) <= 90)
    chk("toutes les plaques achetées avant 10 h (central)", ends["central"] is not None and ends["central"] <= 600 * 60,
        ends["central"])
    chk(f"rythme de fin : après les améliorations, jamais plus de 45 min entre deux plaques village ou V1"
        f" (max {max(gaps):.1f})", max(gaps) <= 45)
    chk(f"pas d'inflation : pic de la recette / courbe (3 h à 10 h) monte de 0,03 au plus (sans {peak0:.2f},"
        f" avec {peak1:.2f})", peak1 <= peak0 + 0.03)
    chk(f"le creux de la fin se comble : 10 h >= 0,95 (sans {ratios[600][0]:.2f}, avec {ratios[600][1]:.2f})",
        ratios[600][1] >= 0.95)
    chk(f"coût <= 10 % des recettes de la fenêtre ({total / inc_window * 100:.1f} %)", total / inc_window <= 0.10)
    ok_shape = True
    for b in LEVEL1:
        seq = [LEVEL1[b]] + [p[8] for p in PLAQUES if p[1] == b and p[3] == p[4]]
        ok_shape &= all(seq[i + 1][0] >= seq[i][0] and seq[i + 1][1] > seq[i][1] for i in range(len(seq) - 1))
        ok_shape &= all(s[0] <= 100 for s in seq)
    chk("parts <= 100, part et prix croissants à chaque niveau", ok_shape)
    chk("prix multiples de 500 € et niveau 3 plus cher que le niveau 2 (par bâtiment)",
        all(p[6] % 50_000 == 0 for p in PLAQUES)
        and all(sum(p[6] for p in PLAQUES if p[1] == b and p[2] == 3) > sum(p[6] for p in PLAQUES if p[1] == b
                                                                              and p[2] == 2) for b in LEVEL1))
    chk("D11 : seuls des effets « part × prix » et beauté (aucun argent direct, aucun multiplicateur)",
        all(isinstance(p[8], tuple) and len(p[8]) == 2 and 0 < p[8][0] <= 100 and p[8][1] > 0
            and isinstance(p[9], int) and 0 <= p[9] <= 5 and len(p) == 10 for p in PLAQUES))
    chk(f"borné : 5 commerces au niv. 3 <= 2,5 × le niv. 1 ({(vil1 + delta_per_client(full)) / vil1:.2f} ×)",
        (vil1 + delta_per_client(full)) / vil1 <= 2.5)

    # K1 (2026-12-11) : Config/EconomyVillage (lecture seule) = PLAQUES simulées (même ordre, mêmes valeurs).
    import re
    cfg_path = os.path.join(os.path.dirname(os.path.dirname(HERE)), "src", "shared", "Config", "EconomyVillage.luau")
    with open(cfg_path, encoding="utf-8") as f:
        cfg_src = f.read()
    rows = re.findall(r'level\("(\w+)", "\w+", (\d), (\d), (\d), ([\d_]+), ([\d_]+), (\d+), (\d+)\)', cfg_src)
    sim_rows = [(p[2], p[3], p[4], p[6], p[7], p[8][0], round(p[8][1] * 100)) for p in PLAQUES]
    cfg_rows = [(int(a), int(b), int(c), int(d.replace("_", "")), int(e.replace("_", "")), int(g), int(h))
                for _, a, b, c, d, e, g, h in rows]
    diff = [rows[i][0] for i in range(min(len(rows), len(sim_rows))) if cfg_rows[i] != sim_rows[i]]
    chk(f"K1. Config/EconomyVillage (niveaux) = plaques simulées ({len(cfg_rows)} plaques lues"
        + (f" ; écarts : {', '.join(diff)}" if diff else "") + ")", len(rows) == len(PLAQUES) and not diff)

    print("\nRésultat : " + ("TOUS LES CONTRÔLES PASSENT" if all(results) else f"{results.count(False)} CONTRÔLE(S) EN ÉCHEC"))
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
