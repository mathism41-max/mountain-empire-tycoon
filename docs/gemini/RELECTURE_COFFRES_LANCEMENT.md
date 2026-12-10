# Relecture de la réponse Gemini « coffres du lancement » (2026-12-10)

Studio Director. Réponse de Gemini au prompt `docs/gemini/PROMPT_COFFRES_LANCEMENT.md`, collée par le créateur dans le fil le 2026-12-10 à 02:07 (heure de Mathis). Gemini n'avait pas accès à internet : toute sa partie 1 est marquée « non vérifié ». Le Studio a donc vérifié lui-même la page officielle de Roblox.

**Source vérifiée** : https://create.roblox.com/docs/production/monetization/paid-random-items (lue par `http_get`, page mise à jour le 2026-12-09T23:31Z) et les bonnes pratiques Roblox de Studio (mises à jour le 2026-12-03, rubrique « Paid random items »).

## 1. Règles de Roblox : ce qui est confirmé, ce qui manquait à Gemini

Confirmé :
- Un coffre acheté avec des € du jeu, eux-mêmes obtenables avec des Robux (pack Pionnier), **est un objet aléatoire payant**.
- `PolicyService:GetPolicyInfoForPlayerAsync` → `ArePaidRandomItemsRestricted` : le joueur restreint ne peut pas acheter le coffre, ni en Robux ni en € du jeu. Le chemin gratuit (quêtes, cadeau du jour) est une solution autorisée, comme « bloquer l'achat avec un message ». Pas de liste de pays codée à la main.
- Un coffre **gagné sans rien payer** (quête, cadeau) n'oblige pas à afficher les chances. Nous les affichons quand même.
- À déclarer dans le questionnaire de maturité ; tester dans Studio avec Test > Player Emulator.

**À corriger dans notre jeu (Gemini ne le disait pas)** :
1. **Chances de chaque objet, pas seulement par rareté.** Il faut montrer toutes les issues possibles avec leur pourcentage, et leur somme doit faire exactement 100 %. Si la liste est trop longue, elle peut s'ouvrir dans une fenêtre, avec un bouton qui porte un **mot** (« Détails ») : un simple (i) ne suffit pas. Si plusieurs objets ont la même chance, on peut l'écrire une fois en tête de liste (« Chance de chaque objet ci-dessous : X % »). Pour les très petites chances (Limited de 1 sur 6 000 à 1 sur 50 000), on arrondit à quatre décimales au-delà du premier chiffre non nul, avec la mention « Chances arrondies : le total affiché peut ne pas faire exactement 100 % ».
2. **La pitié compte comme un modificateur de chances.** Elle doit être expliquée avec des chiffres (après combien d'ouvertures, quelle garantie), et les chances affichées doivent tenir compte de l'état de la pitié du joueur.
3. **Le chocolat chaud de chance** (+25 % de chance de variantes par tasse, 2 tasses au plus) : son effet doit être expliqué en chiffres, et les chances affichées doivent être recalculées pendant qu'il est actif.
4. **Un objet qu'on ne peut avoir qu'une fois** : les chances des issues restantes doivent être mises à jour pour ce joueur. Chez nous, un doublon devient des éclats ; l'écran doit donc montrer « déjà possédé → N éclats » sur la ligne de l'objet.
5. Échanges entre joueurs : nous n'en avons pas. Si un jour il y en a, vérifier `IsPaidItemTradingAllowed`.

## 2. Textes (partie 2) : repris, avec retouches
- Bons dans l'ensemble : ton juste, lignes courtes. À retoucher par ui-ux :
  - « atelier » : utiliser le vrai nom de l'endroit où l'on échange les éclats dans notre jeu ;
  - EN : « crate » → « chest » (nous disons coffre = chest partout) ;
  - ajouter le bouton « Détails » (« Details ») et la mention des chances arrondies (§1, point 1) ;
  - ajouter une ligne pour la pitié avec le chiffre réel, et une ligne « chocolat de chance actif : chances mises à jour ».
- Les noms et couleurs des raretés restent ceux de `Config/Rarities.luau` (les codes couleur de Gemini ne sont pas repris).

## 3. Mises en scène (partie 3) : bonne base pour ui-ux
- Respecte nos contraintes : 3 s au plus, bouton Passer, pas de flash, version « Réduire les mouvements ». Couleurs à remplacer par celles de `Config/Rarities.luau`.
- Le Limited garde son numéro de série affiché, sans maximum (DEC-106, correction de 18:18 UTC : pas de stock).
- Les séquences « type animé » des Mythic, Divine et Limited (DEC-116) viendront après le lancement, scénarisées avec le créateur. Au lancement, on utilise ces mises en scène simples.

## 4. Scénarios de test (partie 4) : repris par le QA
- Les 30 scénarios vont dans la relecture QA des coffres. Les n° 15 (deux serveurs, même Limited : SerialService) et n° 26 (appuis répétés) sont prioritaires.
- Le n° 11 (doublon d'un Limited) : à trancher par l'économie d'après COFFRES_V7 (nouveau numéro ou éclats).
- Ajouter : affichage des chances par objet qui somme à 100 % ; pitié et chocolat qui mettent à jour les chances ; Player Emulator réglé sur un pays restreint.
