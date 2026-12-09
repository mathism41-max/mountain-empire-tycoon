---
name: relecture-code-ia
description: "Relecture et correction des défauts typiques du code et des textes écrits par une IA (Claude, Gemini) dans Mountain Empire Tycoon : API Roblox inventées ou dépassées, code à moitié écrit, tests affaiblis, valeurs en dur contraires aux specs, doublons, textes d'écran. À utiliser pour la relecture d'un lot (surtout argent, sauvegarde, missions, boutique) ou d'un script importé (Gemini)."
---
# Relecture du code écrit par une IA

Le code de ce projet est écrit par des agents IA. Il compile souvent, il a l'air propre, et il se trompe de façons prévisibles. Cette skill liste ces façons et dit comment les trouver et les corriger. Elle complète `roblox-security-review` (sécurité) et `qa-testing-workflow` (méthode de test) ; elle ne les remplace pas.

## 0. Avant de commencer
- Délimite le périmètre : `git diff <base>..<branche> --stat`, puis lis chaque fichier modifié **en entier**, pas seulement le diff.
- Relis la spec du lot (docs/design, docs/narrative, docs/ui) et les décisions concernées dans `docs/Decisions.md`. Une relecture sans la spec ne trouve que des fautes de forme.
- Pour toute API Roblox douteuse : appelle l'outil MCP `get_best_practices` si tu l'as ; sinon, consulte la doc (`create.roblox.com/docs/reference/engine/...`) ou demande la vérification au Studio Director. Ne juge jamais une API « de mémoire ».

## 1. API Roblox inventées, mal utilisées ou dépassées
Chercher (`Grep`) puis vérifier chaque occurrence :
- **Inventées** : méthode ou propriété qui n'existe pas (ex. `Humanoid:SetSpeed`, `DataStore:SaveAsync`, `Players:GetPlayerByName`). Toute méthode inconnue du reste du dépôt est suspecte.
- **Dépassées** : `wait(`, `spawn(`, `delay(` (→ `task.*`), `Instance.new(x, parent)`, `:connect(` minuscule, `ContextActionService:BindAction` pour une action de jeu (→ Input Action System, cf. `Config/InputActions`), `Sound`/`SoundGroup` pour un nouveau son (→ Audio API si le projet l'a adoptée), `SetNetworkOwner` comme anti-triche.
- **Mal utilisées** : `GetAsync`/`SetAsync` sans `pcall` ni nouvelle tentative ; `SetAsync` là où `UpdateAsync` est nécessaire ; clé de DataStore sans l'UserId ; store sans suffixe `_DEV` en test ; `OrderedDataStore` avec des non-entiers ou des valeurs > 2^53 ; `MarketplaceService.ProcessReceipt` (interdit tant que D11 et le plan l'excluent).
- **Hypothèses sur le monde** : noms d'instances codés en dur (`"Slope"`, `"PlayerModule"`, `"ControlModule"`) au lieu des attributs ou tags du contrat (`Types/ClientContract`). Vérifie dans le place ou dans le code qui crée l'instance que le nom existe vraiment. *Cas réel du 2026-12-09 : SkiProbe cherchait un Model nommé `Slope` alors que SlopeService les renomme `Slope_<id>` : les skis ne voyaient aucune piste.*

## 2. Code à moitié écrit
- `TODO`, `FIXME`, `à faire`, `stub`, `placeholder`, `NotImplemented`, fonctions qui ne font que `return` ou `return nil`, branches `else` vides, `pcall` dont l'erreur est jetée sans journal.
- Signal ou événement déclaré mais jamais émis (`:Fire()` absent) ou jamais écouté.
- Remote déclarée dans `Types/Network` sans gestionnaire serveur, ou gestionnaire sans validation de schéma.
- Configuration lue nulle part (clé de Config morte) ou lue sous un autre nom (faute de frappe : chercher chaque clé dans tout `src/`).
- Rapport d'agent qui dit « fait » pour une partie que le code ne contient pas : compare la liste du rapport au diff, ligne par ligne.

## 3. Tests affaiblis ou trompeurs
- Tests supprimés, commentés, ou dont l'assertion a été changée pour coller au code (comparer `git diff` des `tests/unit/*.spec.luau`). Une valeur attendue modifiée doit correspondre à une décision ou à une spec ; sinon c'est un défaut.
- Tolérance élargie sans raison (`1e-9` → `0.1`), `expect(true)`, test sans assertion, test qui teste un double au lieu du vrai module.
- Spec ajoutée mais absente de `RunAll` / `EXPECTED_SPECS`.
- Comportement faux validé par un test (ex. un drapeau illisible lu comme « non récupéré » et un test qui l'exige).
- « Tests passent » affirmé sans sortie de Studio : statut maximal « généré ».

## 4. Valeurs en dur qui contredisent les specs
- Tout nombre magique dans `src/server` ou `src/client` qui devrait venir de `src/shared/Config` (prix, durées, plafonds, vitesses, chances). Le comparer à la Config et à la spec.
- Valeurs de Config différentes de la spec économique (les sims `tools/validation/economy*.py` ont des contrôles Config ↔ sim : les relancer).
- Unités mélangées : euros / centimes (`cents`), secondes / minutes, studs / mètres. L'argent est en centimes entiers ; aucun flottant ne doit arriver dans la sauvegarde.
- Règles du créateur à vérifier à chaque lot d'argent : D11 (aucun multiplicateur d'argent vendu), DEC-065 (budget de sauvegarde 24 576 octets), plafonds de crédit par raison, `MaxCents`.

## 5. Doublons et structure
- Même logique écrite deux fois (ex. un RateLimiter ou un TweenUtils de Gemini à côté de celui du projet) : garder celui du projet, supprimer l'autre.
- Module qui écrit dans un fichier dont il n'est pas propriétaire (`.claude/rules/file-ownership.md`).
- Client qui décide d'un montant, d'une récompense ou d'une possession : le serveur doit décider (règle `luau-code.md`).
- `--!strict` absent, propriétaire du module absent de l'en-tête, plus de 180 locales de premier niveau (`py -3 -I tools/code/check_top_locals.py`).

## 6. Textes d'écran
- Anglais restant dans une chaîne affichée (« Loading », « Buy », « Claim », « Level up ») : tout texte joueur passe par `src/client/UI/Strings.luau`, en français.
- Texte trop long pour sa place (plaques ~20 caractères, boutons, bannières) : comparer à la largeur prévue dans docs/ui.
- Ton : simple, chaleureux, « tu », sans jargon technique ni majuscules criardes ; noms propres de l'histoire respectés (Émile, Marcel, Solène…) ; noms de raretés conformes à DEC-091 (Commun, Rare, Épique, Légendaire, Mythique, Divin, Limited).
- Aucune marque réelle (DEC-050), aucun compte à rebours sur les Limited.

## 7. Corriger
- **Défaut sûr et local** (API dépassée, faute de nom, test affaibli sans raison, texte anglais, valeur de Config mal recopiée) : le corriger dans les fichiers de ta zone, sinon écrire le correctif exact (fichier:ligne, avant → après) pour le propriétaire du fichier.
- **Défaut de conception ou de règle** (montant, plafond, design contraire à une décision) : ne pas corriger ; le signaler au Studio Director avec la décision en jeu.
- Chaque correctif a un test ou une procédure de vérification. Ne jamais « corriger » en affaiblissant un test.

## 8. Rapport
Pour chaque défaut : gravité (bloquant / majeur / mineur), catégorie (§1 à §6), fichier:ligne, scénario concret d'échec, correctif proposé ou appliqué, preuve. Terminer par ce qui n'a pas pu être vérifié (Studio, Play, appareils).
