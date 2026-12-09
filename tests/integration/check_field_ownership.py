"""Verification statique E2-05 : propriete des champs sensibles du profil joueur.

Proprietaire : qa-engineer. Origine : docs/reports/security-jalon2.md (E2-05), security-jalon3.md.
Lancement (racine du depot) :  py -I tests/integration/check_field_ownership.py   (voir README.md)

Echoue (code 1) si du code dans src/ ECRIT le solde (cents, totaux, solde de depart, objectifs reussis),
les champs de la station, la reputation / les etoiles / les statistiques de visiteurs et les decorations
offertes en attente (jalon 5), ou remplace un profil entier, hors des fichiers autorises ci-dessous.
Codes de sortie : 0 = conforme, 1 = ecriture interdite trouvee, 2 = erreur du script (auto-test, chemin).
"""

# =====================================================================================================
# LISTES BLANCHES : chemins relatifs a src/ (separateur "/"). Ajouter un fichier ici est une decision
# de securite : la faire valider par le QA ou le Studio Director (voir tests/integration/README.md).
# =====================================================================================================
ALLOWED = {
    # Argent : solde, totaux gagnes/depenses, solde de depart verse, objectifs reussis.
    "money": [
        "server/Services/EconomyService.luau",
        "server/Services/ObjectiveService.luau",
        "shared/Types/PlayerData.luau",  # defauts, migration v1 -> v2, assainissement
        # V1 (security-v1-2026-12-08) : result.cents = table de decompte du hors ligne, pas le solde
        "server/Services/OfflineService.luau",
        "shared/Utilities/OfflineRules.luau",
        # Courbe B (QA, 2026-12-09) : RenownRules.Restore est PUR, ecrit out.cents / stats.* dans une COPIE
        # (table.clone de l'enregistrement) ; seul appelant : MET_Debug "RenownDryRun" (lecture seule, _DEV).
        "shared/Utilities/RenownRules.luau",
    ],
    # Station : station, nextId, listes buildings/slopes/lifts, champs paid/gifted/level des objets.
    "station": [
        "server/Services/ConstructionService.luau",
        "shared/Utilities/StationCodec.luau",
        "shared/Types/PlayerData.luau",  # migration v1 -> v2 (out.station = ...)
        "shared/Utilities/SpotRules.luau",  # V1 : cloneRecords, copie de travail (security-v1-2026-12-08)
        # Jalon 4 (valide par le Studio Director, 2026-12-06) :
        "server/Services/SlopeService.luau",
        "server/Services/LiftService.luau",
        "shared/Utilities/StationLedger.luau",  # InsertThenPay / RemoveThenRefund (E3-01, E3-02)
        "client/Controllers/BuildController.luau",  # copie locale pour l'apercu, aucun effet serveur
        # Faux positifs releves par le QA le 2026-12-09 : listes LOCALES nommees slopes / lifts, jamais le profil.
        "client/UI/UpgradePanel.luau",  # fiche de la dameuse : pistes lues dans les attributs du monde
        "server/Services/SkillVisualService.luau",  # contexte d'affichage (LiftService.Describe, GetValidSlopes)
        "shared/Utilities/RenownRules.luau",  # Restore : out.station = MapStationPaid(...) sur une copie
        # A decommenter seulement quand le service ecrit reellement la station :
        # "server/Services/StationService.luau",
    ],
    # Jalon 5 (ajoute par le QA, docs/reports/security-prototype-d3.md, E5-04) : reputation, etoiles et
    # statistiques de visiteurs (skiersWelcomed, chocolatesServed). Proprietaire : VisitorService.
    "visitor": [
        "server/Services/VisitorService.luau",
        "shared/Types/PlayerData.luau",  # defauts, migrations v1 -> v2 (stats) et v2 -> v3
        # Module PUR : ecrit state.reputation / state.stars de la COPIE DE TRAVAIL (SimState), jamais le profil ;
        # VisitorService la recopie ensuite dans profile.Data. Relu par le QA au jalon 5.
        "shared/Utilities/VisitorRules.luau",
    ],
    # Jalon 5 : decorations offertes en attente. Seul proprietaire : ConstructionService (GrantGift, Place).
    "gifts": [
        "server/Services/ConstructionService.luau",
        "shared/Types/PlayerData.luau",  # defaut, migration v2 -> v3
    ],
    # Profil entier : remplacer profile.Data contourne toutes les regles ci-dessus.
    "profile": [
        "server/Services/PlayerDataService.luau",
    ],
}

import argparse
import re
import sys
from pathlib import Path

# Operateur d'affectation Luau (=, +=, -=, *=, /=, //=, %=, ^=, ..=), sans ==.
ASSIGN = r"\s*(?:\+|-|\*|//|/|%|\^|\.\.)?=(?!=)"
TABLE_MUTATORS = r"table\.(?:insert|remove|clear|move|sort)\(\s*"


# Homonymes a ignorer pour la regle ".champ" : champ -> noms de table parente qui designent AUTRE CHOSE.
# - "stars" sous "collection" : etoiles des objets de la collection v6 (collection.stars[itemId], 0..3,
#   ChestService / ChestOpenRules), pas les etoiles de la station (data.stars, VisitorService). Faux positif
#   signale par le Lead le 2026-12-09 (ChestService.luau:184). Limite : une variable locale nommee
#   "collection" qui pointerait sur profile.Data echapperait a la regle (aucun cas dans src/ a cette date).
HOMONYMS = {
    "stars": ["collection"],
}


def dotted_field_pattern(fields):
    parts = []
    for name in fields:
        guards = "".join(rf"(?<!\b{parent})" for parent in HOMONYMS.get(name, []))
        parts.append(rf"{guards}\.{name}\b")
    return "(?:" + "|".join(parts) + ")"


def field_rules(group, fields):
    names = "|".join(fields)
    return [
        # x.cents = ...  /  x.stats.totalEarned += ...  (homonymes de HOMONYMS ignores)
        (group, f"ecriture .champ", re.compile(rf"{dotted_field_pattern(fields)}{ASSIGN}")),
        # x["cents"] = ...
        (group, "ecriture [\"champ\"]", re.compile(rf"\[\s*[\"'](?:{names})[\"']\s*\]{ASSIGN}")),
        # rawset(x, "cents", ...)
        (group, "rawset", re.compile(rf"\brawset\(\s*[^,]+,\s*[\"'](?:{names})[\"']")),
    ]


MONEY_FIELDS = ["cents", "totalEarned", "totalSpent", "startingBalanceGranted", "objectivesCompleted"]
STATION_FIELDS = ["station", "nextId", "buildings", "slopes", "lifts", "paid", "gifted", "level"]
VISITOR_FIELDS = ["reputation", "stars", "skiersWelcomed", "chocolatesServed"]
GIFT_FIELDS = ["giftsPending"]

RULES = (
    field_rules("money", MONEY_FIELDS)
    + [
        ("money", "objectivesCompleted[...] =", re.compile(rf"\bobjectivesCompleted\s*\[[^\]]*\]{ASSIGN}")),
        ("money", "table.* sur objectivesCompleted",
         re.compile(rf"{TABLE_MUTATORS}(?:[\w]+\.)*objectivesCompleted\s*[,)]")),
    ]
    + field_rules("station", STATION_FIELDS)
    + [
        ("station", "table.* sur une liste de station",
         re.compile(rf"{TABLE_MUTATORS}(?:[\w]+\.)*(?:buildings|slopes|lifts)\s*[,)]")),
    ]
    + field_rules("visitor", VISITOR_FIELDS)
    + field_rules("gifts", GIFT_FIELDS)
    + [("profile", "remplacement de .Data", re.compile(rf"\.Data\b{ASSIGN}"))]
)


def strip_comments(source):
    """Remplace les commentaires Luau par des espaces (sauts de ligne gardes). Les chaines restent."""
    out = []
    i, n = 0, len(source)
    long_open = re.compile(r"\[(=*)\[")
    while i < n:
        c = source[i]
        if source.startswith("--", i):
            m = long_open.match(source, i + 2)
            if m:
                end = source.find("]" + m.group(1) + "]", m.end())
                end = n if end < 0 else end + len(m.group(1)) + 2
            else:
                end = source.find("\n", i)
                end = n if end < 0 else end
            out.append(re.sub(r"[^\n]", " ", source[i:end]))
            i = end
        elif c in "\"'`":
            j = i + 1
            while j < n and source[j] != c and source[j] != "\n":
                j += 2 if source[j] == "\\" else 1
            out.append(source[i:j + 1])
            i = j + 1
        elif c == "[" and long_open.match(source, i):
            m = long_open.match(source, i)
            end = source.find("]" + m.group(1) + "]", m.end())
            end = n if end < 0 else end + len(m.group(1)) + 2
            out.append(source[i:end])
            i = end
        else:
            out.append(c)
            i += 1
    return "".join(out)


def scan_text(text):
    """Liste (groupe, regle, ligne, extrait) des ecritures trouvees dans un texte Luau."""
    clean = strip_comments(text)
    lines = text.splitlines()
    hits = []
    for group, label, pattern in RULES:
        for m in pattern.finditer(clean):
            line = clean.count("\n", 0, m.start()) + 1
            excerpt = lines[line - 1].strip() if line <= len(lines) else ""
            hits.append((group, label, line, excerpt))
    # Une meme ligne peut toucher plusieurs regles du meme groupe : une seule entree.
    seen, unique = set(), []
    for hit in sorted(hits, key=lambda h: (h[2], h[0])):
        if (hit[0], hit[2]) not in seen:
            seen.add((hit[0], hit[2]))
            unique.append(hit)
    return unique


# Auto-test : prouve que le detecteur trouve les ecritures interdites et ignore les lectures/commentaires.
SELF_TEST_MUST_HIT = {
    "profile.Data.cents = 1e9": "money",
    "data.cents += 100": "money",
    "data.stats.totalEarned  ..= x": "money",
    "d.startingBalanceGranted = false": "money",
    "data[\"cents\"] = 5": "money",
    "rawset(data, 'totalSpent', 0)": "money",
    "profile.Data.objectivesCompleted[id] = os.time()": "money",
    "table.clear(profile.Data.objectivesCompleted)": "money",
    "station.nextId += 1": "station",
    "profile.Data.station = {}": "station",
    "table.insert(\n\tprofile.Data.station.buildings,\n\trecord\n)": "station",
    "table.remove(buildings, 1)": "station",
    "record.paid = 0": "station",
    "record.gifted = true": "station",
    "profile.Data = newData": "profile",
    "profile.Data.reputation = 100": "visitor",
    "data.stars += 1": "visitor",
    "profile.Data.stars = 5": "visitor",
    "state.stars = 8": "visitor",
    "mycollection.stars = 3": "visitor",  # garde sur le nom entier, pas un suffixe
    "stats.skiersWelcomed = 1e9": "visitor",
    "data[\"chocolatesServed\"] = 0": "visitor",
    "data.giftsPending += 1": "gifts",
    "rawset(data, 'giftsPending', 32)": "gifts",
}
SELF_TEST_MUST_PASS = [
    "if data.cents == 0 then end",
    "if data.cents ~= 0 or data.cents <= 5 or data.cents >= 9 then end",
    "local c = profile.Data.cents",
    "-- data.cents = 0 (commentaire)",
    "--[[ station.nextId += 1 ]]",
    "--[==[\nstation.buildings = {}\n]==]",
    "local t = { cents = 0, station = Station.Empty() }",
    "table.insert(list, record)",
    "data.centsLabel = 'x'",
    "warn(\"--\") local ok = data.cents",
    "if data.giftsPending > 0 and data.stars >= 1 then end",
    "local reputation = VisitorRules.ClampReputation(value)",
    # Collection v6 (2026-12-09) : etoiles des objets, pas celles de la station.
    "collection.stars = batch.state.stars",
    "profile.Data.collection.stars = stars",
]


def self_test():
    errors = []
    for snippet, group in SELF_TEST_MUST_HIT.items():
        groups = {h[0] for h in scan_text(snippet)}
        if group not in groups:
            errors.append(f"non detecte ({group}) : {snippet!r}")
    for snippet in SELF_TEST_MUST_PASS:
        hits = scan_text(snippet)
        if hits:
            errors.append(f"faux positif {hits} : {snippet!r}")
    return errors


def main():
    parser = argparse.ArgumentParser(description="Verification statique E2-05 (propriete des champs).")
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2],
                        help="racine du depot (defaut : deux dossiers au-dessus de ce script)")
    parser.add_argument("--verbose", action="store_true", help="lister aussi les ecritures autorisees")
    args = parser.parse_args()
    try:
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    except AttributeError:
        pass

    errors = self_test()
    if errors:
        print("[E2-05] ERREUR : auto-test du detecteur en echec")
        for e in errors:
            print("  - " + e)
        return 2
    print(f"[E2-05] auto-test : {len(SELF_TEST_MUST_HIT)} ecritures detectees, "
          f"{len(SELF_TEST_MUST_PASS)} non-ecritures ignorees")

    src = args.root / "src"
    if not src.is_dir():
        print(f"[E2-05] ERREUR : dossier introuvable : {src}")
        return 2
    files = sorted(p for p in src.rglob("*") if p.suffix in (".luau", ".lua") and p.is_file())
    if not files:
        print(f"[E2-05] ERREUR : aucun fichier Luau dans {src}")
        return 2

    for group, paths in ALLOWED.items():
        for rel in paths:
            if not (src / rel).is_file():
                print(f"[E2-05] avertissement : liste blanche '{group}' : fichier absent src/{rel}")

    violations, allowed_counts = [], {}
    for path in files:
        rel = path.relative_to(src).as_posix()
        text = path.read_text(encoding="utf-8", errors="replace")
        for group, label, line, excerpt in scan_text(text):
            if rel in ALLOWED[group]:
                allowed_counts[(group, rel)] = allowed_counts.get((group, rel), 0) + 1
                if args.verbose:
                    print(f"  autorise [{group}] src/{rel}:{line}  {excerpt}")
            else:
                violations.append((group, label, rel, line, excerpt))

    print(f"[E2-05] {len(files)} fichier(s) analyse(s) dans src/")
    for (group, rel), count in sorted(allowed_counts.items()):
        print(f"  autorise [{group}] src/{rel} : {count} ligne(s)")
    if violations:
        print(f"[E2-05] ECHEC : {len(violations)} ecriture(s) hors des fichiers autorises")
        for group, label, rel, line, excerpt in violations:
            print(f"  INTERDIT [{group}] src/{rel}:{line} ({label})  {excerpt}")
        print("  -> passer par le service proprietaire, ou faire valider un ajout a ALLOWED (en tete du script).")
        return 1
    print("[E2-05] OK : aucune ecriture d'argent, de station, de visiteurs, de cadeaux ou de profil "
          "hors des fichiers autorises")
    return 0


if __name__ == "__main__":
    sys.exit(main())
