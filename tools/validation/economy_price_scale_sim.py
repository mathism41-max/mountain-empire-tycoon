"""Prix réalistes : un facteur unique sur les prix ET les gains garde-t-il exactement le rythme ? (2026-12-10)

Propriétaire : game-economy-designer. Référence : docs/design/PRIX_REALISTES.md (PROPOSITION, rien n'est appliqué).
Usage : py -3 -I -X utf8 tools/validation/economy_price_scale_sim.py [-v]
Python 3 standard, déterministe, LECTURE SEULE : la Config est lue (par economy_progression_check), jamais modifiée.
Le facteur est appliqué à une COPIE des valeurs, en mémoire, dans ce script.

Ce que le script fait :
  1. Accueil (economy_onboarding_sim, modèle seconde par seconde) : tous les montants (prix des plaques, lignes
     d'amélioration, départ, forfait, location, buvette, primes, cadeau, étoile, seuil « argent qui dort », paliers de
     recettes de l'XP) sont multipliés par K ; on compare la chronologie (achats, Léa, guichet, réparation, carnet,
     attentes) à celle de K = 1.
  2. Courbe B (economy_accel_sim) : paliers et table v4 multipliés par K ; on compare le rythme d'achat des 3 profils
     (achats par heure, plus longue attente) à K = 1, puis on mesure la marge sous 2^53 selon l'unité de stockage.
  3. Les 15 premiers achats et des repères plus tardifs, affichés avant -> après pour chaque option.

Options comparées (K = facteur sur tous les montants ; unité = ce que vaut 1 dans l'entier sauvegardé) :
  ×100  : unité 1 € (l'entier sauvegardé ne change pas : les « centimes » d'aujourd'hui se lisent comme des euros)
  ×500  : unité 1 € (entiers ×5)
  ×1000 : unité 1 € (entiers ×10) ; variante en centimes (entiers ×1000) pour information
Contrôles : voir la fin de main() ; sortie « TOUS LES CONTRÔLES PASSENT » attendue.
"""
from __future__ import annotations

import copy
import inspect
import math
import os
import sys

VERBOSE = "-v" in sys.argv
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import economy_accel_sim as AS  # noqa: E402
import economy_onboarding_sim as OS  # noqa: E402

PC = OS.PC
INT_EXACT = 2 ** 53
T_LAUNCH = 29 * 60

# (nom, K, entiers sauvegardés multipliés par M par rapport à aujourd'hui)
OPTIONS = [("×100", 100, 1), ("×500", 500, 5), ("×1000", 1000, 10)]
RECOMMENDED = "×100"


# ---------------------------------------------------------------------------
# Affichage proposé après le changement : euros ENTIERS (plus de centimes), puis format court.
# ---------------------------------------------------------------------------
def group(n: int) -> str:
    return f"{n:,}".replace(",", " ")


def money_new(euros: float) -> str:
    """Euros entiers groupés sous 1 M€ ; au-delà 3 chiffres significatifs + M / Md / Bn (arrondi vers le bas)."""
    e = int(math.floor(euros + 1e-9))
    if e < 1_000_000:
        return f"{group(e)} €"
    for base, suf in ((10 ** 12, "Bn"), (10 ** 9, "Md"), (10 ** 6, "M")):
        if e >= base:
            whole = e // base
            dec = 2 if whole < 10 else (1 if whole < 100 else 0)
            scaled = e // (base // 10 ** dec)
            txt = f"{scaled // 10 ** dec},{scaled % 10 ** dec:0{dec}d}" if dec else group(scaled)
            return f"{txt} {suf} €"
    return f"{group(e)} €"


def money_now(cents: float) -> str:
    return AS.money_short(cents)


# ---------------------------------------------------------------------------
# 1. Accueil : copie des montants × K
# ---------------------------------------------------------------------------
_ORIG = {name: copy.deepcopy(getattr(OS, name)) for name in
         ("START_CENTS", "PASS_CENTS", "PRIMES", "STAR1_PRIME", "CAFE", "GIFT_CENTS", "PROPOSAL", "V13", "V12")}
_ORIG_V4 = list(PC.V4_ORDER)
_SIM_SRC = inspect.getsource(OS.simulate)
_SUBS = [  # montants écrits en dur dans simulate() (centimes) ; chaque motif doit être trouvé exactement une fois
    ("arr_mult, rental_price, cafe_pts, cafe_price = 1.0, 300, 0, 200",
     "arr_mult, rental_price, cafe_pts, cafe_price = 1.0, 300 * _K, 0, 200 * _K"),
    ("rental_price = 350", "rental_price = 350 * _K"),
    ("rental_price = 400", "rental_price = 400 * _K"),
    ('by_id[w_head]["price"] + 1000:', 'by_id[w_head]["price"] + 1000 * _K:'),
    ("milestones[mi] * 100:", "milestones[mi] * 100 * _K:"),
]


def onboarding_patch(k: int):
    """Remplace, en mémoire, chaque montant du simulateur d'accueil par montant × k."""
    for name, v in _ORIG.items():
        setattr(OS, name, copy.deepcopy(v))
    OS.START_CENTS *= k
    OS.PASS_CENTS *= k
    OS.PRIMES = {a: b * k for a, b in OS.PRIMES.items()}
    OS.STAR1_PRIME *= k
    OS.CAFE = {a: (pts, pr * k) for a, (pts, pr) in OS.CAFE.items()}
    OS.GIFT_CENTS *= k
    for d in (OS.PROPOSAL,):
        d["pad_prices"] = {a: b * k for a, b in d["pad_prices"].items()}
        d["primes"] = {a: b * k for a, b in d["primes"].items()}
        d["start_cents"] *= k
        d["look_cents"] *= k
    OS.V13 = {**OS.V13, "look_cents": OS.V13["look_cents"] * k,
              "pad_prices": {a: b * k for a, b in OS.V13["pad_prices"].items()}}
    PC.V4_ORDER[:] = [(i, p * k) for i, p in _ORIG_V4]
    src = _SIM_SRC
    for old, new in _SUBS:
        assert src.count(old) == 1, f"motif introuvable ou ambigu dans simulate() : {old!r}"
        src = src.replace(old, new)
    ns = OS.__dict__
    ns["_K"] = k
    exec(compile(src, OS.__file__, "exec"), ns)


def scaled_config(cfg, k: int):
    c = copy.deepcopy(cfg)
    for p in c["Pads"]:
        p["price"] = p["price"] * k
    for kind in c["Upgrades"]:
        for ln in c["Upgrades"][kind]["lines"]:
            ln["steps"] = [s * k for s in ln["steps"]]
    return c


def onboarding_run(k: int):
    onboarding_patch(k)
    cfg = scaled_config(PC.load_config(), k)
    pads = cfg["Pads"]
    after = OS.build_scenario(cfg, pads, after=True)
    before = OS.build_scenario(cfg, pads, after=False)
    ra, rb = OS.simulate(after), OS.simulate(before)
    variants = []
    saved = (OS.PAD_S, OS.COUNTER_WALK_S)
    for ps, cw in ((3, 2), (5, 4), (6, 5)):
        OS.PAD_S, OS.COUNTER_WALK_S = ps, cw
        rv = OS.simulate(OS.build_scenario(cfg, pads, after=True))
        variants.append((max(OS.early_gaps(rv)), rv["lost_counter"] + rv["lost_rental"], rv["carnet"]))
    OS.PAD_S, OS.COUNTER_WALK_S = saved
    return ra, rb, variants


def onboarding_summary(r):
    ev = r["events"]
    return {
        "achats (heure, plaque)": [(t, pid) for t, pid, *_ in r["log"]],
        "Léa": ev.get("Léa"),
        "guichet v2": ev.get("1re amélioration (guichet)"),
        "réparation": ev.get("grande réparation 1/3, 2/3, 3/3"),
        "carnet": r["carnet"],
        "plus longue attente avant 3:00": max(OS.early_gaps(r)),
        "clients servis": r["served"],
        "clients perdus": r["lost_counter"] + r["lost_rental"],
        "argent qui dort (s)": r["max_hoard"],
        "secondes sans rien d'abordable": len(r["nothing"]),
    }


# ---------------------------------------------------------------------------
# 2. Courbe B : copie des paliers × K
# ---------------------------------------------------------------------------
_PAL = list(AS.PALIERS)
_V4 = list(AS.V4_EUR)


def curve_patch(k: float):
    AS.PALIERS[:] = [(t, n, s * k, e * k) for t, n, s, e in _PAL]
    AS.V4_EUR[:] = [v * k for v in _V4]
    AS.PAL_EXT[:] = AS.paliers_ext()
    AS.CUM["B"] = AS.cumul_table(AS.r_b)
    AS.CUM["ACTUELLE"] = AS.cumul_table(AS.r_current)


def curve_run(k: float):
    curve_patch(k)
    out = {}
    for prof, s in (("prudent", 0.75), ("central", 1.0), ("rapide", 1.25)):
        buys, _, left = AS.simulate("B", s)
        out[prof] = (len(buys), left, AS.rhythm(buys))
    return out


def overflow_time_scaled(m: float, minutes_of_income=10):
    """Premier instant où un prix de 10 min de recettes dépasse 2^53 dans l'entier sauvegardé (entiers × m)."""
    curve_patch(1)
    t = 0.0
    while t < 200 * 60:
        if AS.r_b(t) * minutes_of_income * 100 * m >= INT_EXACT:
            return t
        t += 1.0
    return math.inf


# ---------------------------------------------------------------------------
# 3. Repères plus tardifs (prix de la Config de la courbe B, EconomyRenown, centimes ; lus ici à titre d'exemple)
# ---------------------------------------------------------------------------
LATER = [  # (libellé, centimes aujourd'hui, heure du joueur central)
    ("Télésiège de Steve, 3e section (Chair/Sections #3)", 173_000, "≈ 30 min"),
    ("École de ski, 1re partie (School1)", 1_710_000, "1 h 01"),
    ("Bar d'altitude (Bar1)", 1_940_000, "1 h 34"),
    ("Hôtel, 1re partie (Hotel1)", 16_000_000, "2 h 11"),
    ("Hôtel, 3e partie (Hotel3)", 50_800_000, "2 h 42"),
    ("Hôtel, 4e partie (Hotel4)", 6_000_000_000, "7 h"),
]


def renown_value(key: str):
    """Lit un prix nommé de EconomyRenown.luau (contrôle : l'exemple cité = la Config)."""
    import re
    path = os.path.join(HERE, "..", "..", "src", "shared", "Config", "EconomyRenown.luau")
    src = open(path, encoding="utf-8").read()
    if key.startswith("Chair/Sections"):
        m = re.search(r'\["Chair/Sections"\]\s*=\s*\{[^}]*\[3\]\s*=\s*([\d_]+)', src)
    else:
        m = re.search(rf"\b{key}\s*=\s*([\d_]+)\s*,", src)
    return int(m.group(1).replace("_", "")) if m else None


def fmt_t(s):
    return OS.mmss(s)


def main():
    results = []

    def chk(name, ok, detail=""):
        results.append((bool(ok), name, detail))

    print("Prix réalistes : facteur unique sur les prix et les gains (PROPOSITION, Config inchangée)\n")

    # --- 1. Accueil ----------------------------------------------------------------------------------------------
    base_a, base_b, base_var = onboarding_run(1)
    sa, sb = onboarding_summary(base_a), onboarding_summary(base_b)
    print("=== 1. Accueil (economy_onboarding_sim), K = 1 (aujourd'hui) ===")
    for key in ("Léa", "guichet v2", "réparation", "carnet"):
        print(f"  {key:12} {fmt_t(sa[key])}")
    print(f"  plus longue attente avant 3:00 : {sa['plus longue attente avant 3:00']} s ; servis {sa['clients servis']} ;"
          f" perdus {sa['clients perdus']}")
    scaled_runs = {}
    for name, k, _ in OPTIONS:
        ra, rb, var = onboarding_run(k)
        scaled_runs[name] = ra
        s_a, s_b = onboarding_summary(ra), onboarding_summary(rb)
        same_a = s_a == sa
        same_b = s_b == sb
        same_var = var == base_var
        prices_ok = all(p == k * p0 for (_, _, p, *_), (_, _, p0, *_) in zip(ra["log"], base_a["log"]))
        diff = [key for key in sa if s_a[key] != sa[key]]
        print(f"  K = {k:>5} : chronologie identique {same_a} (référence AVANT : {same_b}, variantes de joueur : {same_var})"
              f" ; prix = K × prix d'aujourd'hui : {prices_ok}" + (f" ; écarts : {diff}" if diff else ""))
        chk(f"accueil {name} : mêmes achats aux mêmes secondes, Léa {fmt_t(s_a['Léa'])}, guichet "
            f"{fmt_t(s_a['guichet v2'])}, réparation {fmt_t(s_a['réparation'])}, carnet {fmt_t(s_a['carnet'])}, "
            f"attente max {s_a['plus longue attente avant 3:00']} s, 0 client perdu ; variantes de joueur identiques",
            same_a and same_b and same_var and prices_ok and s_a["clients perdus"] == 0)
    onboarding_patch(1)
    print()

    # --- 2. Courbe B : rythme ----------------------------------------------------------------------------------
    print("=== 2. Courbe B (economy_accel_sim) : rythme des achats, K = 1 puis K ===")
    base_curve = curve_run(1)
    for prof, (n, left, rh) in base_curve.items():
        print(f"  K = 1    {prof:8} {n:4d} achats ; " + " ".join(f"{ph:3.0f}/h·{g:3.1f}" for *_, ph, g in rh))
    for name, k, _ in OPTIONS:
        cr = curve_run(k)
        worst_n = max(abs(cr[p][0] - base_curve[p][0]) for p in cr)
        worst_g = max(abs(a[4] - b[4]) for p in cr for a, b in zip(cr[p][2], base_curve[p][2]))
        worst_ph = max(abs(a[3] - b[3]) for p in cr for a, b in zip(cr[p][2], base_curve[p][2]))
        for prof, (n, left, rh) in cr.items():
            if VERBOSE:
                print(f"  K = {k:<5}{prof:8} {n:4d} achats ; " + " ".join(f"{ph:3.0f}/h·{g:3.1f}" for *_, ph, g in rh))
        print(f"  K = {k:<5} écart avec K = 1 : achats {worst_n} au plus (sur ~960) ; achats/h {worst_ph:.1f} au plus ;"
              f" plus longue attente {worst_g:.2f} min au plus")
        chk(f"courbe B {name} : même rythme que K = 1 pour les 3 profils (achats ±2, attente max ±0,1 min)",
            worst_n <= 2 and worst_g <= 0.1, f"achats ±{worst_n}, attente ±{worst_g:.2f} min")
    curve_patch(1)
    print()

    # --- 2 bis. Limite 2^53 selon l'unité de stockage -----------------------------------------------------------
    print("=== 2 bis. Limite 2^53 (prix de 10 min de recettes ; cumul du joueur rapide à 29 h) ===")
    rb = AS.r_b
    r29 = rb(T_LAUNCH - AS.DT)
    cum_fast = AS.cum_at("B", T_LAUNCH) / 1.25 + (T_LAUNCH - T_LAUNCH / 1.25) * r29     # euros d'aujourd'hui
    ov_today = overflow_time_scaled(1)
    print(f"  aujourd'hui (centimes, entiers ×1) : 2^53 dépassé à {AS.fmt_t(ov_today)} ; cumul rapide 29 h "
          f"{money_now(cum_fast * 100)} = {cum_fast * 100 / INT_EXACT:.0%} de 2^53 (en centimes)")
    rows = [(n, k, m) for n, k, m in OPTIONS] + [("×1000 en centimes", 1000, 1000)]
    margin = {}
    for name, k, m in rows:
        ov = overflow_time_scaled(m)
        cum_units = cum_fast * 100 * m
        margin[name] = ov
        print(f"  {name:18} entiers ×{m:<5} : 2^53 dépassé à {AS.fmt_t(ov) if ov < math.inf else 'jamais'} ;"
              f" cumul rapide 29 h = {cum_units / INT_EXACT:.0%} de 2^53 ; recette 29 h affichée "
              f"{money_new(r29 * k)}/min ; plus gros prix du lancement affiché "
              f"{money_new(max(p for *_, p in AS.catalogue('B')) / 100 * k)}")
    chk("2^53 : l'option recommandée (×100, entier sauvegardé inchangé) garde exactement la marge d'aujourd'hui (≥ 58 h)",
        margin[RECOMMENDED] == ov_today and ov_today >= 58 * 60, AS.fmt_t(margin[RECOMMENDED]))
    chk("2^53 : ×1000 en centimes casse avant la fin du lancement (29 h) : écarté",
        margin["×1000 en centimes"] < T_LAUNCH, AS.fmt_t(margin["×1000 en centimes"]))
    chk("2^53 (constat) : ×500 et ×1000 stockés en euros passent sous le seuil de 58 h de la règle d'économie (unité de "
        "stockage à changer plus tôt) ; le cumul du rapide à 29 h dépasse 2^53 s'il reste en unités de base",
        margin["×500"] < 58 * 60 and margin["×1000"] < 58 * 60 and cum_fast * 100 * 5 > INT_EXACT,
        f"×500 {AS.fmt_t(margin['×500'])} ; ×1000 {AS.fmt_t(margin['×1000'])}")
    top = money_new(INT_EXACT)   # le plus grand montant exact, lu en euros (×100 : l'entier d'aujourd'hui en euros)
    chk("affichage du plus grand montant exact (2^53 lu en euros) : au plus 9 caractères avant « € »",
        len(top.replace(" €", "")) <= 9, top)
    print()

    # --- 3. Tableaux avant -> après ---------------------------------------------------------------------------------
    print("=== 3. Les 15 premiers achats payants (chronologie de l'accueil, joueur modèle) ===")
    print(f"  {'heure':>5}  {'achat':16} {'aujourd hui':>12}" + "".join(f" {n:>10}" for n, *_ in OPTIONS))
    paid = [(t, pid, p) for t, pid, p, *_ in base_a["log"] if p > 0][:15]
    for t, pid, p in paid:
        print(f"  {fmt_t(t):>5}  {pid:16} {money_now(p):>12}" + "".join(f" {money_new(p / 100 * k):>10}"
                                                                         for _, k, _ in OPTIONS))
    print("\n  Gains (aujourd'hui -> options) :")
    gains = [("forfait d'un skieur (Economy.Prices.LiftPass)", _ORIG["PASS_CENTS"]),
             ("location de skis (niveau 1)", 300), ("chocolat de la buvette", 200),
             ("recette par minute à 10 min (courbe B)", AS.r_b(10) * 100),
             ("recette par minute à 1 h", AS.r_b(60) * 100), ("recette par minute à 4 h", AS.r_b(240) * 100),
             ("recette par minute à 29 h", r29 * 100)]
    for label, c in gains:
        print(f"    {label:46} {money_now(c):>12}" + "".join(f" {money_new(c / 100 * k):>11}" for _, k, _ in OPTIONS))
    print("\n  Repères plus tardifs (prix de EconomyRenown, courbe B ; pas encore branchés) :")
    later_ok = True
    for label, c, when in LATER:
        key = label.split("(")[-1].rstrip(")").replace(" #3", "")
        cfg_v = renown_value(key)
        later_ok &= cfg_v == c
        print(f"    {when:>7} {label:52} {money_now(c):>12}" + "".join(f" {money_new(c / 100 * k):>11}"
                                                                      for _, k, _ in OPTIONS))
    chk("exemples tardifs cités = valeurs actuelles de EconomyRenown (lecture seule)", later_ok)
    print()

    # --- 4. Lisibilité ---------------------------------------------------------------------------------------------
    samples = [p for *_, p in paid] + [c for _, c in gains] + [c for _, c, _ in LATER]
    long_new = {n: max(len(money_new(c / 100 * k).replace(" €", "")) for c in samples) for n, k, _ in OPTIONS}
    print("=== 4. Lisibilité : plus long affichage (caractères avant « € ») parmi les exemples ===")
    print("  " + " ; ".join(f"{n} : {v}" for n, v in long_new.items()))
    chk("affichage : au plus 9 caractères avant « € » pour toutes les options, jamais « e+ »",
        all(v <= 9 for v in long_new.values()))
    print()

    print("Contrôles :")
    for ok, name, detail in results:
        print(f"  {'OK' if ok else 'ÉCHEC'} {name}" + (f" ({detail})" if detail else ""))
    if all(ok for ok, *_ in results):
        print("\nTOUS LES CONTRÔLES PASSENT")
        return 0
    print("\nAU MOINS UN CONTRÔLE ÉCHOUE")
    return 1


if __name__ == "__main__":
    sys.exit(main())
