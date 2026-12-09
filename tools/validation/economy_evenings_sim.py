"""Soirs orangés et soirs violets (DEC-105) : durée, fréquence du soir violet, bonus et cumuls avec l'aurore, le
chocolat (plafond x2,25), la radio, l'affiche, le pass x2, les boosts et BonusCap.

Propriétaire : game-economy-designer. Référence : docs/design/SOIREES.md.
Usage : py -3 -I -X utf8 tools/validation/economy_evenings_sim.py [-v]
Python 3 standard, sans dépendance, DÉTERMINISTE. Réutilise economy_chest_v7_sim (profils, coffres, chance de
variantes), economy_accel_sim (courbe B, gardes) SANS les modifier ; lit Config/EconomyAlpha.luau (DayCycle) en lecture
seule. Aucune valeur de Config n'est écrite.
"""

from __future__ import annotations

import hashlib
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import economy_chest_v7_sim as V7  # noqa: E402
import economy_chest_v6_sim as V6  # noqa: E402
import economy_accel_sim as A  # noqa: E402

VERBOSE = "-v" in sys.argv
ALPHA_LUAU = os.path.normpath(os.path.join(HERE, "..", "..", "src", "shared", "Config", "EconomyAlpha.luau"))

# =====================================================================================================================
# 1. VALEURS PROPOSÉES (miroir de docs/design/SOIREES.md)
# =====================================================================================================================
EVENING_FROM_H, EVENING_TO_H = 16.75, 19.5  # heure du cycle : 16 h 45 -> 19 h 30 (coucher, puis crépuscule)

PURPLE_ONE_IN = 6  # en moyenne un soir sur 6 est violet
PURPLE_MAX_ORANGE_RUN = 8  # garantie : jamais plus de 8 soirs orangés d'affilée (≈ 2 h 40)
PURPLE_NEVER_TWICE = True  # jamais deux soirs violets de suite
PURPLE_SALT = "MET_PurpleEvening_v1"  # tirage déterministe par numéro de cycle (même ciel sur tous les serveurs)

BONUS = {
    #           chance de variantes   dépense des clients   pourboire (x montant)   visiteur légendaire
    "orange": dict(luck=0.25, spend=0.10, tip_mult=1.5, legend=False),
    "purple": dict(luck=0.75, spend=0.20, tip_mult=2.0, legend=True),
}
LEGEND_MIN_GAP_MIN = 10  # le soir violet fait venir le prochain visiteur légendaire s'il n'en est pas venu depuis 10 min
LEGEND_BASE_EVERY_MIN = 25  # ECONOMIE_BOUTIQUE_V2 §6 : une visite toutes les 25 ± 5 min de station ouverte


# =====================================================================================================================
# 2. Lecture de la Config (DayCycle)
# =====================================================================================================================
def read_daycycle():
    text = open(ALPHA_LUAU, encoding="utf-8").read()
    block = text.split("DayCycle = {", 1)[1].split("}", 1)[0]

    def val(name):
        m = re.search(name + r"\s*=\s*([\d\s*]+),", block)
        return eval(m.group(1))  # noqa: S307 - expressions « 15 * 60 » de la Config, lecture seule
    return dict(day=val("DaySeconds"), night=val("NightSeconds"), dawn=val("DawnClock"), dusk=val("DuskClock"))


def hour_to_cycle_s(h, dc):
    """Heure du cycle -> secondes depuis l'aube (le jour va de dawn à dusk en `day` s, la nuit de dusk à dawn)."""
    day_h = dc["dusk"] - dc["dawn"]
    night_h = 24 - day_h
    if dc["dawn"] <= h <= dc["dusk"]:
        return (h - dc["dawn"]) / day_h * dc["day"]
    hh = (h - dc["dusk"]) % 24
    return dc["day"] + hh / night_h * dc["night"]


# =====================================================================================================================
# 3. Soir violet : tirage déterministe par numéro de cycle, avec garanties
# =====================================================================================================================
def purple_schedule(n_cycles, start=0):
    out, run, prev = [], 0, False
    for c in range(start, start + n_cycles):
        h = int(hashlib.sha256(f"{PURPLE_SALT}:{c}".encode()).hexdigest()[:8], 16) / 2 ** 32
        purple = h < 1 / PURPLE_ONE_IN
        if PURPLE_NEVER_TWICE and prev:
            purple = False
        if run >= PURPLE_MAX_ORANGE_RUN:
            purple = True
        out.append(purple)
        run = 0 if purple else run + 1
        prev = purple
    return out


# =====================================================================================================================
# 4. Chance de variantes : soir ajouté aux sources de V7 (même plafond x2,25)
# =====================================================================================================================
def luck_with_evening(under_aurora, cups, globe=False, evening=None):
    cocoa = V7.COCOA_PCT / 100 * min(cups, V7.COCOA_MAX_CUPS)
    ev = BONUS[evening]["luck"] if evening else 0.0
    frost_src = max(V7.AURORA_FROST_MULT - 1 if under_aurora else 0, V6.FROST_GLOBE_MULT - 1 if globe else 0)
    frost = min(V7.LUCK_CAP, 1 + frost_src + cocoa + ev)
    diamond = min(V7.LUCK_CAP, 1 + (V7.AURORA_DIAMOND_MULT - 1 if under_aurora else 0) + cocoa + ev)
    return frost, diamond


def main():
    checks = []

    def check(name, cond, detail=""):
        checks.append((bool(cond), name, detail))

    print("Soirs orangés et soirs violets (DEC-105) : simulation\n")

    # ----- S1. Durée
    dc = read_daycycle()
    cycle = dc["day"] + dc["night"]
    ev_s = hour_to_cycle_s(EVENING_TO_H, dc) - hour_to_cycle_s(EVENING_FROM_H, dc)
    share = ev_s / cycle
    print("=== S1. Cycle (Config/EconomyAlpha.DayCycle, lecture seule) et durée du soir ===")
    print(f"  jour {dc['day']} s ({dc['dawn']} h -> {dc['dusk']} h), nuit {dc['night']} s : cycle {cycle / 60:.0f} min ; "
          f"1 h de jeu = {dc['day'] / (dc['dusk'] - dc['dawn']):.0f} s le jour, "
          f"{dc['night'] / (24 - dc['dusk'] + dc['dawn']):.0f} s la nuit")
    print(f"  soir : {EVENING_FROM_H:.2f} h -> {EVENING_TO_H:.2f} h du cycle = {ev_s:.0f} s "
          f"({ev_s / 60:.1f} min), soit {share:.1%} du temps ; un soir toutes les {cycle / 60:.0f} min")
    check("S0. Config lue : cycle de 20 min (15 min de jour, 5 de nuit, 7 h -> 19 h)",
          dc == dict(day=900, night=300, dawn=7, dusk=19), f"{dc}")
    check("S1. un soir dure ≈ 3 min (2 min 30 à 3 min 30) et au plus 20 % du temps : il reste un moment, pas un mode",
          150 <= ev_s <= 210 and share <= 0.20, f"{ev_s:.0f} s, {share:.1%}")

    # ----- S2. Fréquence du soir violet
    sched = purple_schedule(20_000)
    rate = sum(sched) / len(sched)
    runs, run, twice = [], 0, 0
    for i, p in enumerate(sched):
        if p:
            runs.append(run)
            run = 0
            if i and sched[i - 1]:
                twice += 1
        else:
            run += 1
    max_run = max(runs)
    p1h = sum(1 for i in range(0, len(sched) - 3) if any(sched[i:i + 3])) / (len(sched) - 3)
    p2h = sum(1 for i in range(0, len(sched) - 6) if any(sched[i:i + 6])) / (len(sched) - 6)
    print("\n=== S2. Soir violet : 1 soir sur 6 en moyenne, tirage par numéro de cycle (même ciel sur tous les serveurs) ===")
    print(f"  sur 20 000 cycles : {rate:.1%} de soirs violets (1 sur {1 / rate:.1f}), soit un toutes les "
          f"{cycle / 60 / rate:.0f} min en moyenne ; plus longue série orangée {max_run} soirs "
          f"({max_run * cycle / 60:.0f} min) ; deux violets de suite : {twice}")
    print(f"  chance de voir au moins un soir violet : session de 1 h (3 soirs) {p1h:.0%} ; 2 h (6 soirs) {p2h:.0%}")
    for trial in (3, 10):
        print(f"  essai 1 sur {trial} : un toutes les {cycle / 60 * trial:.0f} min ; " +
              ("trop fréquent : il n'est plus rare (2 par heure de jeu sur 3)" if trial == 3 else
               "trop rare : un joueur de 1 h par jour en voit 1 tous les 3 à 4 jours"))
    check("S2. soir violet rare mais vu : 1 sur 5 à 1 sur 7, jamais deux de suite, jamais plus de 8 orangés d'affilée, "
          "au moins 1 chance sur 3 d'en voir un en 1 h de jeu",
          1 / 7 <= rate <= 1 / 5 and twice == 0 and max_run <= PURPLE_MAX_ORANGE_RUN and p1h >= 1 / 3,
          f"1 sur {1 / rate:.1f}, série max {max_run}, 1 h : {p1h:.0%}")

    # ----- S3. Chance de variantes et cumuls
    print("\n=== S3. Chance de variantes (givré, diamant) : le soir est une source de plus, même plafond x2,25 ===")
    for lab, args in (("soir orangé", (False, 0, False, "orange")), ("soir violet", (False, 0, False, "purple")),
                      ("soir orangé + 2 tasses", (False, 2, False, "orange")),
                      ("soir violet + 2 tasses", (False, 2, False, "purple")),
                      ("aurore + soir orangé", (True, 0, False, "orange")),
                      ("aurore + soir violet + 2 tasses", (True, 2, False, "purple"))):
        fm, dm = luck_with_evening(*args)
        print(f"    {lab:<34} givré {V6.FROST_P * fm:.2%} (x{fm:.2f}) ; diamant 1 sur "
              f"{1 / (V6.DIAMOND_P * dm):,.0f} des Lég. ou mieux (x{dm:.2f})".replace(",", " "))
    worst = max(luck_with_evening(True, 9, True, e) for e in ("orange", "purple"))
    check("S3. aucun cumul ne dépasse le plafond x2,25 de COFFRES_V7 (givré <= 4,5 %, diamant <= 1 sur 444)",
          max(worst) <= V7.LUCK_CAP)
    # Joueur stratège : garde ses coffres et les ouvre au soir (orangé : tous les soirs ; violet : 1 sur 6)
    orig = V7.luck_mults
    res = {}
    try:
        for tag, ev in (("orange", "orange"), ("purple", "purple")):
            V7.luck_mults = lambda u, c, g=False, _e=ev: luck_with_evening(u, c, g, _e)  # noqa: E731
            for profile in ("regular", "active"):
                s_, md, cp, a = V7.batch7(profile, V7.ITEMS_V7, aurora_share=0.0, cups=0)
                res[(profile, tag)] = a
        V7.luck_mults = orig
        for profile in ("regular", "active"):
            s_, md, cp, a = V7.batch7(profile, V7.ITEMS_V7)
            res[(profile, "none")] = a
    finally:
        V7.luck_mults = orig
    for profile in ("regular", "active"):
        b, o, p = res[(profile, "none")], res[(profile, "orange")], res[(profile, "purple")]
        print(f"  {profile:<8} ouvre tout au soir orangé : givrés/an {o['frost']:6.1f} (sans {b['frost']:.1f}), diamants/an "
              f"{o['diamond']:.2f} (sans {b['diamond']:.2f}) ; tout au soir violet : givrés/an {p['frost']:6.1f}, "
              f"diamants/an {p['diamond']:.2f}")
    exp_active_orange = res[("active", "none")]["legplus"] * V6.DIAMOND_P * (1 + BONUS["orange"]["luck"])
    print(f"  espérance très actif, tout au soir orangé : {exp_active_orange:.2f} diamant par an ; pire cas de COFFRES_V7 "
          f"(aurore + 2 tasses, plafond) inchangé : le soir n'ajoute rien quand le plafond est atteint")
    check("S3b. tout ouvrir au soir orangé (chaque soir, donc facile) garde le diamant à « 1 ou 2 par an » pour le très "
          "actif (espérance <= 2,0)", exp_active_orange <= 2.0, f"{exp_active_orange:.2f}")
    check("S3c. tout ouvrir au soir violet reste sous le pire cas de l'aurore (espérance très actif <= 3,0 par an)",
          res[("active", "none")]["legplus"] * V6.DIAMOND_P * (1 + BONUS["purple"]["luck"]) <= 3.0)

    # ----- S4. Argent : dépense des clients
    print("\n=== S4. Dépense des clients : orangé +10 %, violet +20 % (recette « Customer », comme la radio et l'affiche) ===")
    avg = share * ((1 - rate) * BONUS["orange"]["spend"] + rate * BONUS["purple"]["spend"])
    print(f"  effet moyen sur la recette : {share:.1%} du temps x ({1 - rate:.0%} x 10 % + {rate:.0%} x 20 %) = +{avg:.2%}")
    one_or = ev_s / 60 * BONUS["orange"]["spend"]
    one_pu = ev_s / 60 * BONUS["purple"]["spend"]
    print(f"  un soir orangé = {one_or:.2f} min de recette en plus ; un soir violet = {one_pu:.2f} min")
    t_end = A.T_END
    r_radio = 1 + V7.RADIO_PCT / 100
    for name, speed in (("central", 1.0), ("rapide", 1.25)):
        base = t_end / speed
        with_ev = base / (1 + avg)
        t_r = 40.4 / speed
        rr = t_r + (base - t_r) / (r_radio * (1 + avg))
        print(f"  {name:<8} fin du contenu {A.fmt_t(base)} -> {A.fmt_t(with_ev)} avec les soirs ; {A.fmt_t(rr)} avec "
              f"les soirs et la radio dès {A.fmt_t(t_r)}")
        if name == "rapide":
            rapide_all = rr
    for trial in (0.25, 0.50):
        a_t = share * ((1 - rate) * trial + rate * 2 * trial)
        print(f"  essai orangé +{trial:.0%} / violet +{2 * trial:.0%} : +{a_t:.1%} en moyenne ; " +
              ("un joueur qui ne joue que le soir gagne 25 % de plus : le soir devient une obligation" if trial == 0.25
               else "trop fort : le reste de la journée paraît vide"))
    check("S4. soirs : effet moyen <= +2,5 % de recette ; le rapide avec la radio finit encore après 20 h",
          avg <= 0.025 and rapide_all >= 20 * 60, f"+{avg:.2%}, rapide {A.fmt_t(rapide_all)}")
    # earnRate : le soir compte comme un boost temporaire (avec l'affiche et la Fête / les boosts), PAS dans R_ref
    worst_r, worst_no = 0.0, 0.0
    mult_perm = V7.PASS_MULT * r_radio
    temp = A.BOOST_MAX * (1 + V7.ADVERT_PCT / 100) * (1 + BONUS["purple"]["spend"])
    for sp in (0.75, 1.0, 1.25):
        for k in range(1, int(A.T_END)):
            tau = min(sp * k, A.T_END - A.DT)
            ref = mult_perm * A.r_ref(tau)
            legit = mult_perm * (A.r_b(tau) * A.TREE_A * temp * A.NIGHT * A.RUSH + 3 * A.r_b(tau))
            worst_r = max(worst_r, legit / A.earn_seuil(ref, temp))
            worst_no = max(worst_no, legit / A.earn_seuil(ref, A.BOOST_MAX * (1 + V7.ADVERT_PCT / 100)))
    print(f"  earnRate, pire cumul (pass x2, radio, boost x5, affiche x1,2, soir violet x1,2, arbre, nocturne, pointe) : "
          f"{worst_r:.2f} du seuil si le soir compte dans le boost actif ; {worst_no:.2f} si on l'oublie")
    check("S4b. earnRate jamais déclenché avec tous les multiplicateurs, à condition que le soir entre dans le boost actif",
          worst_r <= 0.60 and worst_no <= 1.0, f"{worst_r:.2f} / {worst_no:.2f}")
    top = 2 * r_radio * A.BOOST_MAX * 1.2 * 1.2
    print(f"  multiplicateur maximal d'une minute : pass x2 x radio x1,1 x boost x5 x affiche x1,2 x soir violet x1,2 = "
          f"x{top:.1f} (sans le soir : x{top / 1.2:.1f}) ; écrêté par Limits.MaxCents comme tout crédit")

    # ----- S5. Pourboires et BonusCap
    print("\n=== S5. Pourboires du soir (même plafond : 12 par 60 min, 6 par minute) et BonusCap ===")
    tip_real_s = V7.TIP_REF_SECONDS * A.CAP_MARGIN
    for ev in ("orange", "purple"):
        worst_tip = V7.TIP_PER_HOUR * tip_real_s * BONUS[ev]["tip_mult"] / 3600
        print(f"  soir {ev:<6} : pourboire x{BONUS[ev]['tip_mult']} ({V7.TIP_REF_SECONDS * BONUS[ev]['tip_mult']:.0f} s "
              f"de R_ref) ; mitrailleur qui place ses 12 pourboires de l'heure au soir : {worst_tip:.1%} de la recette "
              f"(sans soir : {V7.TIP_PER_HOUR * tip_real_s / 3600:.1%})")
        if ev == "purple":
            worst_tip_p = worst_tip
    share_primes = (0.288 + worst_tip_p) / (1 + worst_tip_p + avg)
    print(f"  part des primes, 1 h par jour, pire cas (pourboires du soir violet) : au plus {share_primes:.1%} ; la "
          f"dépense du soir est de la recette « Customer » (pas une prime) ; plafond 35 % gardé")
    check("S5. pourboires du soir : au plus 4 % de la recette pour un mitrailleur, part des primes < 35 %",
          worst_tip_p <= 0.04 and share_primes < 0.35, f"{worst_tip_p:.1%}, {share_primes:.1%}")
    tip_minute = V7.TIP_PER_MINUTE * V7.TIP_REF_SECONDS * BONUS["purple"]["tip_mult"] / 60
    worst_t = 0.0
    for sp in (0.75, 1.0, 1.25):
        for k in range(1, int(A.T_END)):
            tau = min(sp * k, A.T_END - A.DT)
            ref = A.r_ref(tau)
            legit = A.r_b(tau) * A.TREE_A * A.BOOST_MAX * A.NIGHT * A.RUSH + 3 * A.r_b(tau) + tip_minute * ref
            worst_t = max(worst_t, legit / A.earn_seuil(ref, A.BOOST_MAX))
    check("S5b. earnRate avec la pire minute de pourboires du soir violet (6 x 8 s de R_ref) : jamais déclenché",
          worst_t <= 0.60, f"{worst_t:.2f}")

    # ----- S6. Visiteur légendaire du soir violet
    print("\n=== S6. Soir violet : le prochain visiteur légendaire arrive au début du soir ===")
    per_h_base = 60 / LEGEND_BASE_EVERY_MIN
    purple_per_h = 60 / (cycle / 60) * rate
    # Un soir violet n'avance la visite que si la dernière date de plus de 10 min : il remplace une visite à venir,
    # il n'en ajoute pas (la visite suivante repart de 25 ± 5 min). Gain : l'attente moyenne raccourcie.
    p_gap = max(0.0, (LEGEND_BASE_EVERY_MIN - LEGEND_MIN_GAP_MIN) / LEGEND_BASE_EVERY_MIN)
    gain = purple_per_h * p_gap * (LEGEND_BASE_EVERY_MIN - LEGEND_MIN_GAP_MIN) / 2 / LEGEND_BASE_EVERY_MIN
    per_h_new = per_h_base * (1 + gain)
    print(f"  visites par heure : {per_h_base:.2f} -> {per_h_new:.2f} (+{gain:.0%}) ; la prime d'un visiteur n'est payée "
          f"qu'à sa 1re demande exaucée (15 visiteurs) : les soirs violets les font connaître plus tôt, sans argent en plus "
          f"ensuite (un visiteur déjà venu dépense comme 5 clients, recette « Customer »)")
    check("S6. le soir violet avance les visiteurs légendaires de 10 % au plus (il ne crée pas de visite en plus)",
          gain <= 0.10, f"+{gain:.0%}")

    print("\n=== Contrôles ===")
    ok = sum(1 for c in checks if c[0])
    for good, name, detail in checks:
        print(f"  {'OK' if good else 'ÉCHEC'} {name}" + (f" ({detail})" if detail else ""))
    print(f"\nRésultat : {'TOUS LES CONTRÔLES PASSENT' if ok == len(checks) else 'ÉCHECS'} ({ok}/{len(checks)})")
    return 0 if ok == len(checks) else 1


if __name__ == "__main__":
    sys.exit(main())
