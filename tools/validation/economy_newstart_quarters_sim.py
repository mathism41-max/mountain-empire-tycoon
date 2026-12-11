"""Quartiers de renommée 6 à 10 ouverts par les niveaux de l'arche, courbe B allumée (DEC-143 point 3).

Propriétaire : game-economy-designer. Références : docs/design/NOUVEAU_DEBUT_ECONOMIE.md §11, docs/design/COURBE_B_TERMES.md,
docs/design/MODELES_STATION.md §9 bis (DEC-098 option A), docs/design/ARGENT_QUI_ACCELERE.md §17 à §26.
Usage (depuis la racine du dépôt) : py -3 -I -X utf8 tools/validation/economy_newstart_quarters_sim.py [-v]
Python 3 standard, déterministe, environ 3 min. LECTURE SEULE : réutilise economy_curve_b_sim (même calage, mêmes
joueurs) ; n'écrit aucun fichier. Montants affichés en EUROS DU JEU (DEC-126 : l'entier de la Config se lit en euros ;
le simulateur de la courbe B compte en « centimes » d'avant DEC-126, d'où le facteur 100 de eur_jeu()).

Décision du créateur (DEC-143, 2026-12-11) : les quartiers 6 à 10 sortent aux niveaux 48, 51, 54, 57 et 60 de l'arche
(pastilles des 3 lignes de Upgrades.WelcomeSign ; Welcome1 à Welcome10 = niveaux 1 à 10), avec +3, +4, +5, +6 et +7 %
de visiteurs, courbe B allumée à la sortie. Aujourd'hui (Config/EconomyRenown), chaque quartier sort à l'ouvreur de
son palier et ses visiteurs sont PRIS dans le saut de renommée (renommée du palier p divisée par 1 + Q_p / 100).

Variantes (4 joueurs : prudent, central, rapide, rapide + boosts de la courbe B) :
  AVANT   : Config d'aujourd'hui (quartier p au palier p).
  ARCHE   : quartiers par l'arche, Config EconomyRenown INCHANGÉE (renommée toujours divisée par les quartiers du palier).
  ARCHE-R : quartiers par l'arche + renommée recalée (PROPOSÉE, pas dans la Config) : palier 6 divisé par 1 + 12 / 100,
            paliers 7 à 10 par 1 + 25 / 100 (RESPLIT_PCT). Les 5 quartiers sortent pendant les paliers 5 et 6 pour les
            4 joueurs : leurs visiteurs sont pris dans les sauts des paliers 6 et 7 au lieu de 6 à 10.

Contrôles :
 N1. Config ↔ simulation : EconomyNewStart.Quarters = ARCH_QUARTERS (DEC-143), mêmes % et même ordre que
     EconomyRenown.Quarters ; niveaux strictement croissants entre 11 et 60 ; l'arche a bien 60 pastilles (10 plaques du
     Réveil + 50 dans le calendrier de la courbe B).
 N2. EconomyNewStart.Provisional = false (DEC-143).
 N3. Garde-fou : tant que EconomyRenown n'est pas recalée (Tiers[7].quarterVisitorsPct != RESPLIT_PCT[7]),
     EconomyNewStart.QuartersNeedRenownResplit = true ; et ARCHE tel quel fait bien échouer au moins un contrôle de la
     courbe B (sinon le garde-fou serait inutile et devrait être retiré).
 N4. ARCHE-R tient la courbe B (mêmes seuils que economy_curve_b_sim, aucun desserré) : paliers 7 à 10 à ±3 % d'AVANT
     (4 joueurs) ; fins du contenu central 27-31 h, rapide >= 20 h, rapide + boosts >= 15 h ; recette du central entre
     0,85 et 1,25 × B' (hors ±15 min d'un changement de palier) ; cumul <= 1,15 × B' après le palier 5 ; central au
     plus 2,5 min sans achat, prudent au plus 6 min ; solde jamais écrêté à MaxCents avant 35 h.
 N5. Chaque quartier se voit : en ARCHE-R, chaque ouverture de quartier fait monter la recette du joueur du % annoncé
     (rien n'est repris au même moment).
 Information (pas de seuil) : sauts vus au changement de palier (le contrôle 7 de la courbe B demande « renommée seule
 >= ×1,4 » : ARCHE-R donne ×1,34 au palier 7 ; à trancher avec le créateur, COURBE_B_TERMES terme 1) ; heures des
 quartiers comparées à la carte des 6 heures (courbe B éteinte).
"""
from __future__ import annotations

import io
import os
import re
import sys
from contextlib import redirect_stdout

VERBOSE = "-v" in sys.argv
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
_saved_argv = sys.argv
sys.argv = [sys.argv[0]]
with redirect_stdout(io.StringIO()):
    import economy_curve_b_sim as CB  # noqa: E402
sys.argv = _saved_argv

NEWSTART_CFG = os.path.join(ROOT, "src", "shared", "Config", "EconomyNewStart.luau")
RENOWN_CFG = os.path.join(ROOT, "src", "shared", "Config", "EconomyRenown.luau")

# ---------------------------------------------------------------------------
# 0. Valeurs (DEC-143) et proposition.
# ---------------------------------------------------------------------------
ARCH_QUARTERS = {48: 3, 51: 4, 54: 5, 57: 6, 60: 7}   # niveau de l'arche -> % de visiteurs (DEC-143 point 3)
ARCH_PADS_BEFORE_CARNET = 10                         # Welcome1 à Welcome10 (plaques du Réveil)
ARCH_MAX = 60                                        # 3 lignes de 20 pastilles (Upgrades.WelcomeSign)
# ARCHE-R (proposée) : % par lequel la renommée du palier p est divisée. Palier 6 : 12 (les quartiers 6 et 7, puis
# une partie du 8, sont sortis au milieu du palier 6 pour le central) ; paliers 7 à 10 : 25 (les 5 sont sortis).
RESPLIT_PCT = {6: 12, 7: 25, 8: 25, 9: 25, 10: 25}
# Heures des niveaux de l'arche dans la carte des 6 heures (courbe B ÉTEINTE ; NOUVEAU_DEBUT_ECONOMIE §7, lues dans
# economy_v1_content_sim le 2026-12-11) : rapide, moyen, flâneur. Information seulement.
CARTE_B_OFF = {"rapide": (227, 254, 272, 289, 304), "central": (270, 307, 331, 355, 376),
               "prudent": (315, 369, 403, 435, 470)}
TIER_TOL = 0.03                                      # N4 : paliers 7 à 10 à ±3 % d'AVANT
BOOST = (180 + 30 * 2 + 30 * 5) / 240                # rapide + boosts (contrôle 9 de economy_curve_b_sim)
PROFILES = {"prudent": (0.85, 30, 1.0), "central": (1.0, CB.DT_S, 1.0), "rapide": (1.15, CB.DT_S, 1.0),
            "rapide+boosts": (1.15, CB.DT_S, BOOST)}
MARKS = (90, 120, 180, 240, 300, 360, 420, 480, 540, 600, 720, 840, 960, 1080, 1200, 1320, 1440, 1560, 1680, 1735)
fmt = CB.fmt_t


def eur_jeu(c):
    """Montant du simulateur de la courbe B (centimes d'avant DEC-126) -> affichage du jeu (euros entiers ×100)."""
    return CB.eur(c * 100)


# ---------------------------------------------------------------------------
# 1. Lecture de la Config (lecture seule).
# ---------------------------------------------------------------------------
def read_newstart():
    src = open(NEWSTART_CFG, encoding="utf-8").read()
    m = re.search(r"\bQuarters\s*=\s*\{((?:[^{}]|\{[^{}]*\})*)\}", src)
    quarters = ([(int(a), int(b)) for a, b in re.findall(r"archLevel\s*=\s*(\d+)\s*,\s*visitorsPct\s*=\s*(\d+)",
                                                          m.group(1))] if m else None)
    prov = re.search(r"\bProvisional\s*=\s*(true|false)", src)
    guard = re.search(r"\bQuartersNeedRenownResplit\s*=\s*(true|false)", src)
    return dict(quarters=quarters, provisional=(prov.group(1) == "true") if prov else None,
                guard=(guard.group(1) == "true") if guard else None)


def read_renown():
    src = open(RENOWN_CFG, encoding="utf-8").read()
    m = re.search(r"\bQuarters\s*=\s*\{((?:[^{}]|\{[^{}]*\})*)\}", src)
    quarters = [(int(a), int(b)) for a, b in re.findall(r"tier\s*=\s*(\d+)\s*,\s*visitorsPct\s*=\s*(\d+)", m.group(1))]
    qv = {int(a): int(b) for a, b in re.findall(r"\bid\s*=\s*(\d+),(?:[^{}])*?quarterVisitorsPct\s*=\s*(\d+)", src)}
    en = re.search(r"\bEnabled\s*=\s*(true|false)", src)
    return dict(quarters=quarters, tier_q=qv, enabled=en.group(1) == "true")


# ---------------------------------------------------------------------------
# 2. Joueur de la courbe B avec l'arche.
# ---------------------------------------------------------------------------
class ArchPlayer(CB.Player):
    """mode : "AVANT" (Config d'aujourd'hui), "ARCHE" (quartiers par l'arche, renommée de la Config), "ARCHE-R"
    (quartiers par l'arche, renommée recalée par RESPLIT_PCT)."""

    def __init__(self, model, eff, check_s, boost_avg=1.0, mode="AVANT", renown_r=None):
        super().__init__(model, eff, check_s, boost_avg=boost_avg)
        self.mode = mode
        self.renown_r = renown_r
        self.arch = ARCH_PADS_BEFORE_CARNET
        self.arch_at = {}
        self.q_steps = []  # (t, recette juste avant, recette juste après) à chaque ouverture de quartier

    def arch_q(self):
        return 1 + sum(v for lv, v in ARCH_QUARTERS.items() if self.arch >= lv) / 100.0

    def income(self):
        if self._inc_cache is None:
            if self.mode == "AVANT":
                q, ren = self.m.quarter[self.tier], self.m.renown[self.tier]
            else:
                q = self.arch_q()
                ren = self.renown_r[self.tier] if self.mode == "ARCHE-R" else self.m.renown[self.tier]
            self._inc_cache = self.m.base(self.n_station, self.owned_v) * ren * q * self.aff * self.ac_mult
        return self._inc_cache * self.eff

    def visitors_factor(self):
        """Clients par skieur visible = renommée × (1 + Q / 100) : ce que le quartier fait monter."""
        if self.mode == "ARCHE-R":
            return self.renown_r[self.tier] * self.arch_q()
        if self.mode == "ARCHE":
            return self.m.renown[self.tier] * self.arch_q()
        return self.m.renown[self.tier] * self.m.quarter[self.tier]

    def buy(self, o, t):
        fam, _price, d = o
        if fam == "UP" and d["line"].startswith("WelcomeSign/"):
            before = self.visitors_factor()
            super().buy(o, t)
            self.arch += 1
            self.arch_at[self.arch] = t
            if self.arch in ARCH_QUARTERS:
                self.q_steps.append((t, self.arch, before, self.visitors_factor()))
            return
        super().buy(o, t)


def renown_resplit(model):
    return {p: model.mult[p] / (1 + RESPLIT_PCT.get(p, 0) / 100.0) for p in model.mult}


def seen_jumps(model, mode, ren_r):
    """Saut de recette vu au changement de palier (l'arche ne bouge pas à cet instant)."""
    if mode == "AVANT":
        return {p: model.mult[p] / model.mult[p - 1] for p in range(5, 11)}
    ren = ren_r if mode == "ARCHE-R" else model.renown
    return {p: ren[p] / ren[p - 1] for p in range(5, 11)}


def b_controls(cv, runs):
    """Contrôles 2, 3, 6 et 9 de economy_curve_b_sim, mêmes seuils, sur les joueurs d'une variante."""
    c, cb = runs["central"], runs["rapide+boosts"]
    fid = []
    for m in MARKS:
        near = any(abs(m - cv.starts[p]) < 15 or abs(m - c.tier_at.get(p, -999)) < 15 for p in range(1, 11))
        if not near:
            fid.append((c.samples[m][0] / cv.r(m), m))
    cum = [(c.samples[m][1] / 100 / (cv.c(m) - cv.c(CB.CARNET_MIN)), m) for m in MARKS if m > c.tier_at[6]]

    def gap(pl):
        ts = [t for t, _, _ in pl.buys if 15 <= t <= CB.T_END]
        return max(b - a for a, b in zip(ts, ts[1:]))

    out = dict(fid_min=min(fid), fid_max=max(fid), cum_max=max(cum), gap_c=gap(c), gap_p=gap(runs["prudent"]),
               fin_c=c.finished, fin_r=runs["rapide"].finished, fin_rb=cb.finished, clip=cb.first_clip)
    out["ok"] = {
        "2. recette central / B' entre 0,85 et 1,25": 0.85 <= out["fid_min"][0] and out["fid_max"][0] <= 1.25,
        "2. cumul <= 1,15 × B' après le palier 5": out["cum_max"][0] <= 1.15,
        "3. central <= 2,5 min sans achat, prudent <= 6 min": out["gap_c"] <= 2.5 and out["gap_p"] <= 6.0,
        "3. fin du central entre 27 et 31 h, rapide >= 20 h": (c.finished and 27 * 60 <= c.finished <= 31 * 60
                                                              and runs["rapide"].finished
                                                              and runs["rapide"].finished >= 20 * 60),
        "9. rapide + boosts : contenu >= 15 h": bool(cb.finished) and cb.finished >= 15 * 60,
        "6. MA1 : jamais écrêté à MaxCents avant 35 h": cb.first_clip is None,
    }
    return out


def main():
    results = []

    def check(name, ok, detail=""):
        results.append((bool(ok), name, detail))

    ns, rn = read_newstart(), read_renown()
    cat = CB.build_catalogue()
    model = CB.Model(cat)
    with redirect_stdout(io.StringIO()):
        cal = CB.calibrate_lambda(model)
    cv = cat["curve"]
    ren_r = renown_resplit(model)
    ws = [d for d in cat["base"] if d["src"] == "UP" and d["line"].startswith("WelcomeSign/")]

    print("Quartiers 6 à 10 par l'arche, courbe B allumée (DEC-143). Montants en euros du jeu (DEC-126).")
    print(f"Calage de la courbe B : écart log {cal[-1][0]} en {len(cal)} itérations (même calage que economy_curve_b_sim)\n")
    print("=== Pastilles de l'arche dans le calendrier de la courbe B (joueur central prévu) ===")
    for k, d in enumerate(ws, ARCH_PADS_BEFORE_CARNET + 1):
        if k in ARCH_QUARTERS or VERBOSE:
            print(f"  niveau {k:2d} : {d['key']:<24} prévu à {fmt(d['t']):>8}, prix {eur_jeu(d['price']):>10}, palier {d['tier']}")

    modes = ("AVANT", "ARCHE", "ARCHE-R")
    runs = {m: {n: ArchPlayer(model, e, c, boost_avg=b, mode=m, renown_r=ren_r).run() for n, (e, c, b) in PROFILES.items()}
            for m in modes}
    ctl = {m: b_controls(cv, runs[m]) for m in modes}

    print("\n=== Heures : quartiers (niveaux de l'arche) et paliers ===")
    for m in modes:
        print(f" {m}")
        print("   sauts vus au changement de palier : "
              + ", ".join(f"p{p} ×{v:.2f}" for p, v in seen_jumps(model, m, ren_r).items()))
        for n in PROFILES:
            r, a = runs[m][n], runs["AVANT"][n]
            adv = max((a.tier_at[p] - r.tier_at[p]) / a.tier_at[p] for p in range(7, 11)) * 100
            arch = " ".join(f"{fmt(r.arch_at[lv]):>8}" for lv in ARCH_QUARTERS) if m != "AVANT" else (
                "(quartiers aux paliers 6 à 10)")
            print(f"   {n:14} quartiers {arch} | paliers 6-10 "
                  + " ".join(f"{fmt(r.tier_at[p]):>8}" for p in range(6, 11))
                  + f" | fin {fmt(r.finished):>8} | palier 7-10 en avance de {adv:4.1f} % au plus")

    print("\n=== Recette et cumul gagné, rapport à AVANT ===")
    for m in ("ARCHE", "ARCHE-R"):
        for n in ("prudent", "central", "rapide+boosts"):
            r, a = runs[m][n], runs["AVANT"][n]
            print(f"   {m:8} {n:14} " + " | ".join(
                f"{fmt(t)} ×{r.samples[t][0] / a.samples[t][0]:.2f}/×{r.samples[t][1] / a.samples[t][1]:.2f}"
                for t in (300, 360, 420, 600, 960, 1260, 1735)))
    c0, c1, c2 = (runs[m]["central"].samples[360] for m in modes)
    print(f"   central à 6 h : recette AVANT {eur_jeu(c0[0] * 100)}/min, ARCHE {eur_jeu(c1[0] * 100)}/min, ARCHE-R "
          f"{eur_jeu(c2[0] * 100)}/min ; gagné AVANT {eur_jeu(c0[1])}, ARCHE {eur_jeu(c1[1])}, ARCHE-R {eur_jeu(c2[1])}")

    print("\n=== Contrôles de la courbe B rejoués (mêmes seuils que economy_curve_b_sim) ===")
    for m in modes:
        o = ctl[m]
        print(f"   {m:8} recette/B' {o['fid_min'][0]:.2f} ({fmt(o['fid_min'][1])}) à {o['fid_max'][0]:.2f} "
              f"({fmt(o['fid_max'][1])}) ; cumul/B' max {o['cum_max'][0]:.2f} ({fmt(o['cum_max'][1])}) ; sans achat "
              f"{o['gap_c']:.1f} / {o['gap_p']:.1f} min ; fins {fmt(o['fin_c'])} / {fmt(o['fin_r'])} / {fmt(o['fin_rb'])}"
              f" ; écrêtage {fmt(o['clip']) if o['clip'] else 'jamais'}")
        bad = [k for k, v in o["ok"].items() if not v]
        print(f"            {'tout passe' if not bad else 'ÉCHECS : ' + ' ; '.join(bad)}")

    print("\n=== Carte des 6 heures : heures des quartiers (moyen = central, flâneur = prudent) ===")
    for n in ("rapide", "central", "prudent"):
        r = runs["ARCHE-R"][n]
        on = [r.arch_at[lv] for lv in ARCH_QUARTERS]
        print(f"   {n:8} courbe B éteinte (carte) : " + " ".join(f"{fmt(t):>8}" for t in CARTE_B_OFF[n])
              + f" | courbe B allumée : " + " ".join(f"{fmt(t):>8}" for t in on)
              + f" | dans les 6 h : {sum(1 for t in CARTE_B_OFF[n] if t <= 360)} -> {sum(1 for t in on if t <= 360)}")

    # ------------------------------------------------------------------ contrôles
    cfg_q = ns["quarters"]
    renown_pcts = [v for _t, v in rn["quarters"]]
    levels = list(ARCH_QUARTERS)
    check("N1. Config ↔ simulation : EconomyNewStart.Quarters = DEC-143 (niveaux 48/51/54/57/60, +3/+4/+5/+6/+7 %), "
          "mêmes % et même ordre que EconomyRenown.Quarters ; niveaux croissants entre 11 et 60 ; arche de 60 pastilles",
          cfg_q == list(ARCH_QUARTERS.items()) and [v for _l, v in cfg_q] == renown_pcts
          and all(b > a for a, b in zip(levels, levels[1:])) and 11 <= levels[0] and levels[-1] <= ARCH_MAX
          and ARCH_PADS_BEFORE_CARNET + len(ws) == ARCH_MAX,
          f"Config {cfg_q} ; Renown {renown_pcts} ; arche {ARCH_PADS_BEFORE_CARNET} + {len(ws)} pastilles")
    check("N2. EconomyNewStart.Provisional = false (DEC-143)", ns["provisional"] is False, f"{ns['provisional']}")
    resplit_in_cfg = rn["tier_q"].get(7) == RESPLIT_PCT[7] and rn["tier_q"].get(6) == RESPLIT_PCT[6]
    arche_fails = [k for k, v in ctl["ARCHE"]["ok"].items() if not v]
    check("N3. garde-fou : QuartersNeedRenownResplit = true tant que EconomyRenown n'est pas recalée ; ARCHE tel quel "
          "fait échouer au moins un contrôle de la courbe B (le garde-fou est utile)",
          (resplit_in_cfg or ns["guard"] is True) and (resplit_in_cfg or arche_fails),
          f"EconomyRenown Tiers[6..7].quarterVisitorsPct = {rn['tier_q'].get(6)}, {rn['tier_q'].get(7)} ; garde-fou "
          f"{ns['guard']} ; ARCHE tel quel : {len(arche_fails)} échec(s)")
    adv = {n: max(abs(runs['ARCHE-R'][n].tier_at[p] - runs['AVANT'][n].tier_at[p]) / runs['AVANT'][n].tier_at[p]
                  for p in range(7, 11)) for n in PROFILES}
    rbad = [k for k, v in ctl["ARCHE-R"]["ok"].items() if not v]
    check(f"N4. ARCHE-R tient la courbe B : paliers 7 à 10 à ±{TIER_TOL * 100:.0f} % d'AVANT (4 joueurs) et contrôles "
          "2, 3, 6 et 9 de economy_curve_b_sim aux mêmes seuils",
          max(adv.values()) <= TIER_TOL and not rbad,
          "écart max " + ", ".join(f"{n} {v * 100:.1f} %" for n, v in adv.items()) + (" ; " + " ; ".join(rbad) if rbad else ""))
    steps = [(n, lv, after / before - 1) for n in PROFILES for _t, lv, before, after in runs["ARCHE-R"][n].q_steps]
    # Les clients par skieur visible (renommée × quartiers) montent exactement des points annoncés : rien n'est repris
    # au même moment (la renommée ne change qu'avec le palier). Les % s'additionnent : +4 points sur 1,03 = +3,88 %.
    check("N5. chaque quartier se voit : à son ouverture, les clients par skieur montent exactement des points annoncés "
          "(ARCHE-R, 4 joueurs, 5 quartiers)",
          len(steps) == 5 * len(PROFILES) and all(
              abs((1 + g) - (1 + sum(v for l2, v in ARCH_QUARTERS.items() if l2 <= lv) / 100)
                  / (1 + sum(v for l2, v in ARCH_QUARTERS.items() if l2 < lv) / 100)) < 1e-9 for _n, lv, g in steps),
          f"{len(steps)} ouvertures ; central : " + ", ".join(f"niv. {lv} +{g * 100:.2f} %" for n, lv, g in steps
                                                              if n == "central"))

    print("\nContrôles :")
    for ok, name, detail in results:
        print(f"  {'OK' if ok else 'ÉCHEC'} {name} ({detail})")
    if all(ok for ok, _, _ in results):
        print("\nTOUS LES CONTRÔLES PASSENT")
        return 0
    print("\nAU MOINS UN CONTRÔLE ÉCHOUE")
    return 1


if __name__ == "__main__":
    sys.exit(main())
