# Point phase 2 : sensation de jeu et HUD corrigé (2026-12-06)

Statut : **vérifié en jeu** (Studio, place de test, entrées clavier simulées). Commit 5640421.

## Fait
- Module `Feedback` (UI/UX) branché par le Lead : pose, achat, amélioration, démolition, revenus des visiteurs, prime, étoile, cadeau, station ouverte, refus. Sons préchargés (identifiants encore vides : à remplir par le propriétaire, `src/client/UI/FeedbackSounds.luau`). Vibrations manette via HapticEffect.
- HUD : libellés de touches lisibles (plus de « +/+ » ni de « , »), mode avancé sur **V** (au lieu de M), « Vise le sol » ne reste plus affiché, contrastes de la charte (panneaux, texte secondaire, rouge), nouvelle ligne d'objectif « il te manque X € · ~N min » ou « prêt ! ».

## Vérifications réelles
- Sources Studio identiques aux fichiers (10 modules comparés).
- `RunAll` en Play : **9 specs, 155 réussis, 0 échoué**.
- Profil remis à neuf, puis B, E, Entrée : piste tracée, téléski posé, **station ouverte en 3 pressions** ; bandeau « Station ouverte ! », ligne « il te manque 21,60 € ». Capture : `img/phase2-feedback-hud.jpg`.
- Console : aucune erreur ; un seul avertissement connu, sans lien (asset 203785492, voir MCPTestReport).

## Non vérifié
- Sons réels (identifiants vides), vibrations sur vraie manette PS5, tactile.
- Durée « ~N min » quand le revenu est nul : la ligne affiche seulement le manque (voulu).

## Suites
- UI/UX : déplacer les textes « il te manque » / « prêt ! » dans `Strings`.
- Propriétaire : sons gratuits à importer, test PS5 (GAME_FEEL §7, HUD §7).
