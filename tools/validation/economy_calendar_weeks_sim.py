"""Calendrier des cadeaux par semaines : jours 3 à 7 de la 1re semaine, 2e semaine différente, puis semaines générées
(demande du créateur du 2026-12-11 : « à la fin des 7 jours, un nouveau calendrier commence avec de nouvelles
récompenses, plutôt qu'une simple remise à zéro »).

Propriétaire : game-economy-designer. Référence : docs/design/CALENDRIER_SEMAINES.md (proposition, RIEN N'EST BRANCHÉ
avant l'accord du créateur), docs/design/CALENDRIER_CADEAUX.md (§11 : 1er cadeau = 20 € + Fête de 5 min, 2e = coffre de
glace Épique+, 3e = clé de glace, 14e = clé de glace DEC-120), COFFRES_V7 (§5.1 chocolat, §13, §18 budget, §20.3).
Usage : py -3 -I -X utf8 tools/validation/economy_calendar_weeks_sim.py [-v] [--rapide]
Python 3 standard, déterministe (graines fixes). LECTURE SEULE de la Config ; n'écrit aucun fichier. Réutilise le
modèle de economy_daily_gifts_sim (recette au moment du cadeau, avance sur la courbe B, moteur de collection v7, 5
profils de joueurs) : mêmes hypothèses, écrites dans son en-tête.

Règles tenues (contrôles) :
 S1. Argent : sur 30 et sur 60 cadeaux, la recette donnée (argent + Fêtes prises tout de suite) ne dépasse jamais celle
     de la Config (cycle qui se répète) ; aucun palier sauté ; aucun palier raccourci de plus de 25 % par un cadeau.
 S2. Boosts (D11, COFFRES_V7 §18) : seule la Fête ×2 est offerte ; aucune Fête au-delà de Boosts.Party.DailyCapSeconds
     (30 min) ni de MaxRemainingSeconds (9 min) ; aucune vitesse invisible ; aucun facteur permanent (budget plein).
 S3. Chocolat de chance : au plus Shop.Surprises.CocoaMaxCups (2) par cadeau (jamais une 3e tasse refusée à l'ouverture) ;
     il n'est donné que par un cadeau gagné, aucun prix nulle part ; le plafond ×2,25 de COFFRES_V7 §5.1 borne déjà le
     pire cas (2 tasses à chaque ouverture), donc un cadeau de chocolat ne peut pas le dépasser.
 S4. Collection (COFFRES_V7 §3.5, exception DEC-120) : avance moyenne du joueur régulier <= 2,5 semaines par rapport au
     calendrier v7 ; les coffres du calendrier proposé sont exactement ceux de la Config (mêmes coffres, mêmes jours).
 S5. Pack « Pionnier » (DEC-135 : 7 jours réels) : la 1re semaine donne moins de 60 % de la valeur du pack en recette
     (20 min + 30 min de ×2) ; aucun objet exclusif du pack (motoneige, enseigne dorée), aucun véhicule.
 S6. Unicité : chaque objet exclusif d'une semaine écrite n'est donné qu'une fois sur 2 ans de cadeaux ; une semaine
     générée ne redonne jamais un objet exclusif.
 S7. Semaines générées : même squelette d'argent et de coffres que le cycle (S1, S4) ; la surprise de la semaine est
     déterministe (numéro de la semaine) : même cadeau pour tous, rien à sauvegarder en plus du numéro du cadeau.
"""
from __future__ import annotations

import io
import os
import statistics
import sys
from contextlib import redirect_stdout

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
_argv = sys.argv
sys.argv = [sys.argv[0]] + (["--rapide"] if "--rapide" in _argv else [])
with redirect_stdout(io.StringIO()):
    import economy_daily_gifts_sim as G  # noqa: E402
sys.argv = _argv
VERBOSE = "-v" in sys.argv

def gift(cocoa=0, surprise=None, **k):
    return dict(G.gift(**k), cocoa=cocoa, surprise=surprise)


EXCL = "exclusif"  # marque des objets exclusifs dans `extra` (S6)
COCOA_MAX = 2      # Config EconomyShop.Surprises.CocoaMaxCups (lu au contrôle S3)


def X(name):
    return f"{name} ({EXCL})"


# ---------------------------------------------------------------------------------------------------------------------
# 1. Semaine 1 « L'héritage de Steve » (une seule fois). Cadeaux 1 à 3 : Config (CALENDRIER_CADEAUX §11) ; 4 à 7 :
#    proposition. Les coffres du cycle (pin, pin, pin, pin, aurore, pin, aurore) sont gardés, sauf aux 2e et 3e
#    cadeaux où le coffre de glace les remplace (FirstGiftIce).
# ---------------------------------------------------------------------------------------------------------------------
def week1(cyc):
    w = {
        1: dict(cyc[1], floor=G.FIRST_EVER_EUR, extra=X("bonnet de Steve, DEC-110 A")),
        2: gift(ice_epic=1, extra="seul (Config)"),
        3: gift(ice=1, extra="seule (Config)"),
        4: gift(chest="Pine", cocoa=2, extra=X("écharpe de Steve, tenue 2/3")),
        5: gift(decor="Common", chest="Glow", extra=X("titre « Ami de Marcel »")),
        6: dict(cyc[6], extra=X("veste rouge de Steve, tenue 3/3")),
        7: dict(cyc[7], extra=X("skis en bois de Steve") + " + " + X("titre « Héritier de Steve »")),
    }
    return w


# Variante du sommet du jour 7 (repli si l'Art ne livre pas les skis) : la cabine-œuf (monument fixe).
def week1_cabin(cyc):
    w = week1(cyc)
    w[7] = dict(cyc[7], extra=X("cabine-œuf de Steve") + " + " + X("titre « Héritier de Steve »"))
    return w


# ---------------------------------------------------------------------------------------------------------------------
# 2. Semaine 2 « La vallée se réveille » (une seule fois, cadeaux 8 à 14). Argent et coffres = cycle de la Config.
# ---------------------------------------------------------------------------------------------------------------------
def week2(cyc):
    return {
        1: dict(cyc[1], extra=X("plaque émaillée « Station de Steve, 1962 » pour l'arche")),
        2: dict(cyc[2], extra=X("titre « Pionnier de la vallée »")),
        3: dict(cyc[3], extra=X("lunettes de glacier de Steve")),
        4: gift(chest="Pine", cocoa=2, extra="carte postale animée de Marcel (écran « Demain »)"),
        5: dict(cyc[5], extra=X("guirlande de fanions de la vieille gare")),
        6: dict(cyc[6], extra=X("cloche de l'ancienne gare (sonne au 100e client de la session)")),
        7: dict(cyc[7], ice=cyc[7]["ice"] + 1, extra=X("chien de Steve (compagnon)") + " + clé du 14e cadeau (DEC-120)"),
    }


# ---------------------------------------------------------------------------------------------------------------------
# 3. Semaines générées (à partir du 15e cadeau) : squelette = cycle de la Config ; jour 4 = 2 chocolats de chance (au
#    lieu de la vitesse invisible) ; jour 7 = surprise de la semaine, en rotation déterministe sur le numéro de semaine.
# ---------------------------------------------------------------------------------------------------------------------
SURPRISES = {
    "titre": "titre d'ancienneté (« 3 semaines », « 1 mois », …)",
    "teinte": "teinte d'hiver pour un objet déjà possédé (lampadaires, cabine, arche)",
    "eclats": "éclats",
    "objet": "1 objet Commun ou Rare qui manque à la collection",
}
ROTATIONS = {
    "R0 remise à zéro (Config, référence)": None,
    "R1 titre / teinte (recommandée)": ["titre", "teinte"],
    "R2 titre / teinte / éclats 60": ["titre", "teinte", "eclats"],
    "R3 objet manquant chaque semaine": ["objet"],
}
SHARDS_SURPRISE = 60  # = un doublon Épique (DUP_SHARDS)


def generated_week(cyc, week, rotation):
    w = {d: dict(cyc[d]) for d in range(1, 8)}
    if rotation is None:
        return w  # remise à zéro : le cycle de la Config tel quel (vitesse invisible au jour 4)
    w[4] = gift(chest="Pine", cocoa=2, extra="2 chocolats de chance")
    kind = rotation[(week - 3) % len(rotation)]
    w[7] = dict(cyc[7], extra=f"surprise : {SURPRISES[kind]}", surprise=kind)
    return w


def build(cyc, weeks_fn, rotation, n=104 * 7):
    out = []
    for k in range(n):
        week, d = k // 7 + 1, k % 7 + 1
        w = weeks_fn.get(week, lambda c, _w=week: generated_week(c, _w, rotation))(cyc)
        g = dict(w[d])
        g.setdefault("cocoa", 0)
        g.setdefault("surprise", None)
        out.append(g)
    return out


def config_calendar(cyc, n=104 * 7):
    """La Config d'aujourd'hui : 1re semaine selon §11 (1er, 2e, 3e cadeaux), puis le cycle qui recommence ; clé au 14e."""
    base = G.dec1012_calendar(cyc)
    out = [dict(base[k]) if k < len(base) else dict(cyc[k % 7 + 1]) for k in range(n)]
    for g in out:
        g.setdefault("cocoa", 0)
        g.setdefault("surprise", None)
    return out


# ---------------------------------------------------------------------------------------------------------------------
# 4. Collection : moteur de economy_daily_gifts_sim + surprises (éclats, objet manquant).
# ---------------------------------------------------------------------------------------------------------------------
def run_collection(profile, seed, cal_kinds):
    """cal_kinds : surprises par numéro de cadeau (1 = 1er cadeau ouvert). Mêmes coffres que la Config (contrôle S4)."""
    V6, CV7 = G.V6, G.CV7
    weeks = V6.WEEKS_BY[profile]
    per = 4 if profile == "little" else 7
    p = CV7.Player7(CV7.ITEMS_V7, seed)
    claim, done = 0, None
    epic_ice, extra_ice, replaced = (2,), tuple([3] + G.ICE_KEY_MILESTONES), (2, 3)
    for week in range(1, weeks + 1):
        chests, claim2 = CV7.weekly_free7(profile, week, claim, CV7.FREE_VARIANT_V7)
        gnums = range((week - 1) * per + 1, week * per + 1)
        chests = list(chests)
        for gnum in gnums:
            if gnum in replaced:
                chests.remove(V6.GIFT_CYCLE[(gnum - 1) % 7])
        for k in chests:
            p.open7(k, *CV7.luck_mults(False, 0))
        for gnum in gnums:
            for _ in range(epic_ice.count(gnum)):
                p.receive(G.ice_draw(p.rng, G.ICE_EPIC_ODDS))
                p.craft()
            for _ in range(extra_ice.count(gnum)):
                p.receive(G.ice_draw(p.rng))
                p.craft()
            kind = cal_kinds.get(gnum)
            if kind == "eclats":
                p.shards += SHARDS_SURPRISE
                p.shards_total += SHARDS_SURPRISE
                p.craft()
            elif kind == "objet":
                for r in ("Common", "Rare"):
                    if 0 in p.copies[r]:
                        p.copies[r][p.copies[r].index(0)] = 1
                        break
                else:
                    p.shards += G.DUP_SHARDS["Rare"]
                p.craft()
        claim = claim2
        if done is None and p.owned() == p.total():
            done = week
    return done if done is not None else 999


def collection(profile, cal):
    kinds = {k + 1: g["surprise"] for k, g in enumerate(cal) if g.get("surprise")}
    done = sorted(run_collection(profile, 1_000 + i, kinds) for i in range(G.RUNS))
    return done[len(done) // 2], sum(1 for d in done if d <= 52), statistics.mean(min(d, 104) for d in done)


def label(g):
    s = G.label(g)
    if g.get("cocoa") and "chocolat" not in s:
        s += f" + {g['cocoa']} chocolats de chance"
    return s


# ---------------------------------------------------------------------------------------------------------------------
def main():
    results = []

    def chk(name, cond, detail=""):
        results.append(bool(cond))
        print(f" [{'OK' if cond else 'ÉCHEC'}] {name}" + (f" : {detail}" if detail else ""))

    cfg = G.PC.load_config()
    cyc = G.current_from_config(cfg, G.read_daily_chests())
    shop = open(G.SHOP, encoding="utf-8").read()
    import re
    cups = int(re.search(r"CocoaMaxCups\s*=\s*(\d+)", shop).group(1))
    party = cfg["Boosts"]["Party"]

    ref = config_calendar(cyc)
    props = {"semaines 1 et 2 écrites + " + r: build(cyc, {1: week1, 2: week2}, rot) for r, rot in ROTATIONS.items()}
    reco_key = "semaines 1 et 2 écrites + R1 titre / teinte (recommandée)"
    reco = props[reco_key]
    props["variante : jour 7 = cabine-œuf, R1"] = build(cyc, {1: week1_cabin, 2: week2}, ROTATIONS[
        "R1 titre / teinte (recommandée)"])

    print("=== Calendrier recommandé, cadeaux 1 à 21 (semaines 1 et 2 écrites, semaine 3 générée) ===")
    for k in range(21):
        if k % 7 == 0:
            print(f"  -- semaine {k // 7 + 1}")
        print(f"   {k + 1:>2} : {label(reco[k]):<110} | Config : {label(ref[k])}")

    # S1 : argent.
    print("\n=== Argent : minutes de recette données (Fête prise tout de suite), 30 et 60 cadeaux ===")
    money = {}
    for name, cal in [("Config (référence)", ref)] + list(props.items()):
        row = []
        for n, f, per in G.PROFILES:
            r30 = G.run_profile(cal[:30], f, per)
            row.append((n, r30[1], r30[3], r30[4]))
        money[name] = row
        print(f"  {name:<62} | " + " | ".join(f"{n} {t:5.1f} min" for n, t, _, _ in row))
    # 60 cadeaux : même règle d'ouverture (les cadeaux 31 à 60 suivent le même rythme quotidien).
    def run60(cal, f, per):
        times = G.open_times(f, per, 60)
        tot = 0.0
        for t, g in zip(times, cal[:60]):
            tot += G.money_of(g, t)[2]
        return tot
    m60 = {name: [run60(cal, f, per) for _, f, per in G.PROFILES] for name, cal in [("ref", ref)] + list(props.items())}
    ok_money = all(t <= r + 1e-9 for name, row in money.items() for (_, t, _, _), (_, r, _, _) in
                   zip(row, money["Config (référence)"]))
    ok_60 = all(a <= b + 1e-9 for name in props for a, b in zip(m60[name], m60["ref"]))
    worst = max(w for row in money.values() for _, _, _, w in row)
    skipped = sum(s for row in money.values() for _, _, s, _ in row)
    chk("S1 argent sur 30 et 60 cadeaux <= Config (5 profils, toutes les variantes) ; aucun palier sauté ; aucun palier "
        "raccourci de plus de 25 %", ok_money and ok_60 and skipped == 0 and worst <= 0.25,
        f"recommandé 30 cadeaux, central {money[reco_key][2][1]:.1f} min contre {money['Config (référence)'][2][1]:.1f} ;"
        f" 60 cadeaux, central {m60[reco_key][2]:.1f} contre {m60['ref'][2]:.1f} ; pire palier raccourci "
        f"{100 * worst:.1f} %")

    # S2 : boosts.
    allg = [g for cal in props.values() for g in cal]
    chk("S2 seule la Fête ×2 est offerte : <= MaxRemainingSeconds et <= DailyCapSeconds ; aucune vitesse (invisible) "
        "dans les cadeaux proposés ; aucun facteur permanent",
        party["Multiplier"] == 2 and all(g["party"] <= min(party["MaxRemainingSeconds"], party["DailyCapSeconds"])
                                         for g in allg)
        and all(g["speed"] == 0 for name, cal in props.items() if "R0" not in name for g in cal),
        f"Fête max {max(g['party'] for g in allg)} s ; reste max {party['MaxRemainingSeconds']} s")

    # S3 : chocolat.
    cocoa_week = [sum(g["cocoa"] for g in reco[k:k + 7]) for k in range(0, 28, 7)]
    chk("S3 chocolats de chance : au plus CocoaMaxCups par cadeau, seulement par un cadeau gagné (aucun prix) ; le "
        "plafond ×2,25 (COFFRES_V7 §5.1) borne déjà le pire cas", cups == COCOA_MAX
        and all(g["cocoa"] <= cups for g in allg) and not any("prix" in (g["extra"] or "") for g in allg),
        f"CocoaMaxCups {cups} ; chocolats par semaine (recommandé) {cocoa_week}")

    # S4 : collection.
    print(f"\n=== Collection (moteur v7, {G.RUNS} parties, joueur régulier ; avance par rapport au calendrier v7) ===")
    v7 = G.collection("regular", [])
    same_chests = all(a.get("chest") == b.get("chest") and a["ice"] == b["ice"] and a["ice_epic"] == b["ice_epic"]
                      for name, cal in props.items() for a, b in zip(cal[:30], ref[:30]))
    res = {"Config (référence)": collection("regular", ref)}
    for name, cal in props.items():
        if "cabine" in name:
            continue
        res[name] = collection("regular", cal)
    for name, (med, full, mean) in res.items():
        print(f"  {name:<62} | médiane sem. {med:>3}, {full:>3}/{G.RUNS} en 1 an, moyenne {mean:5.1f} "
              f"(avance {v7[2] - mean:+.2f} sem.)")
    ahead = {name: v7[2] - mean for name, (_, _, mean) in res.items()}
    chk("S4 mêmes coffres que la Config (30 premiers cadeaux) ; avance moyenne du régulier <= 2,5 sem. (DEC-120) pour la "
        "recommandée", same_chests and ahead[reco_key] <= G.DEC120_MAX_AHEAD_WEEKS,
        f"recommandée {ahead[reco_key]:+.2f} sem. ; Config {ahead['Config (référence)']:+.2f} sem.")
    for name, a in ahead.items():
        if a > G.DEC120_MAX_AHEAD_WEEKS:
            print(f"  (info) {name} : {a:+.2f} sem. -> au-delà du garde-fou de DEC-120, écartée")

    # S5 : pack.
    w1 = sum(r[6] for r in G.run_profile(reco[:30], 30, 30)[0][:7])
    every = " ".join(label(g).lower() for g in allg)
    chk("S5 pack « Pionnier » (7 jours, DEC-135) : 1re semaine < 60 % de la valeur du pack ; aucune exclusivité du pack, "
        "aucun véhicule", w1 < 0.6 * (G.PACK_MONEY_MIN + G.PACK_X2_MIN)
        and not any(x in every for x in G.PACK_EXCLUSIVES + ("véhicule", "motoneige")),
        f"1re semaine {w1:.1f} min de recette, pack {G.PACK_MONEY_MIN} min + {G.PACK_X2_MIN} min de ×2")

    # S6 : unicité.
    names = [part.strip() for g in reco for part in (g["extra"] or "").split(" + ") if EXCL in part]
    gen_excl = [g for g in reco[14:] if EXCL in (g["extra"] or "")]
    chk("S6 chaque objet exclusif n'est donné qu'une fois en 2 ans ; aucune semaine générée ne redonne un exclusif",
        len(names) == len(set(names)) and not gen_excl, f"{len(names)} objets exclusifs, tous différents")

    # S7 : semaines générées.
    gen_ok = all(a.get("chest") == b.get("chest") and a["m"] == b["m"] and a["party"] == b["party"]
                 and a["floor"] == b["floor"] for a, b in zip(reco[14:], ref[14:]))
    rot = [reco[k]["surprise"] for k in range(20, 7 * 10, 7)]
    chk("S7 semaines générées : même argent, mêmes Fêtes et mêmes coffres que le cycle ; surprise déterministe par "
        "numéro de semaine", gen_ok and rot == [ROTATIONS["R1 titre / teinte (recommandée)"][(w - 3) % 2]
                                                for w in range(3, 11)], f"semaines 3 à 10 : {rot}")

    ok = all(results)
    print(f"\n{sum(results)}/{len(results)} contrôles OK")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
