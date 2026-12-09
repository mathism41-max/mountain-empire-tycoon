# « L'héritage d'Émile » : musique, 10 risques et plan de travail (DEC-109)

Studio Director, 2026-12-09, 19:15 UTC. Le créateur ne teste pas ce soir : il testera quand la cinématique sera prête. Le travail commence donc tout de suite.

## 1. Musique (choisie par le Studio, consigne du créateur)

Deux morceaux de la bibliothèque musicale Roblox (APM), gratuits et sous licence pour les jeux Roblox :

| Plans | Morceau | Pourquoi |
|---|---|---|
| 1 à 5 (0-31 s) | **« My Mother B »** `rbxassetid://9043683845`, 30 s, piano seul | Description de l'éditeur : « serene and sweet sound with a thread of melancholy ». Le piano est seul, et la fin d'un montage de 30 s se termine sur un accord tenu, qui donne la note tenue du plan 5. |
| 6 à 8 (31-45 s) | **« Returning Hope (30a) »** `rbxassetid://9045879466`, piano et cordes | Il vient de l'album « Hope and Beauty » (piano intime et cordes) et est déjà proposé dans le jeu. C'est la renaissance. Fondu de sortie à partir de 43 s. |

- **Si l'un ne colle pas** : « Nostalgic Times (a 60) » `rbxassetid://9042153604`, de 60 s (piano feutré et quatuor à cordes), sur toute la cinématique. Le passage piano seul / cordes se fait alors au mixage, avec le volume.
- **Honnêteté** : le Studio ne peut pas écouter. Ces choix reposent sur les descriptions de l'éditeur. Pour caler précisément, le Lead mesure l'enveloppe de volume (`AudioAnalyzer.RmsLevel`, relevée toutes les 0,05 s en Studio). Il en déduit l'instant exact de l'accord final de « My Mother B » et la montée des cordes. Le créateur juge à l'oreille au test PS5.

## 2. Les 10 risques et le compromis retenu pour chacun

| # | Risque | Compromis | Preuve attendue |
|---|---|---|---|
| 1 | **Musique décalée** (son chargé en retard, surtout sur téléphone) | `ContentProvider:PreloadAsync` sur les 2 morceaux et les bruitages **pendant les 7-9 min qui précèdent** : la quête du téléski commence vers 3 min, on précharge à ce moment-là. Au lancement : attente du chargement (`IsLoaded`), **2 s au plus**, sous un fondu au noir naturel (le plan 1 est noir). **La caméra suit l'horloge de la musique** (`TimePosition`) et non l'inverse : si le son a 0,2 s de retard, l'image aussi, et le calage reste parfait. Si le son ne charge pas en 2 s, la cinématique part quand même, sur l'horloge interne, avec la musique en fondu dès qu'elle arrive. | Journal : écart image/son à chaque changement de plan, sous 0,05 s ; test avec le réseau ralenti de Studio. |
| 2 | **Joueurs dans le plan** | Chez le joueur qui regarde seulement : les autres personnages passent en `LocalTransparencyModifier = 1` pendant 45 s, ainsi que leurs étiquettes et leurs véhicules. Son propre personnage est caché ; seule une copie de ses bras (gants) sert aux plans 6 et 7. Le serveur ne bouge rien. | Capture du plan 2 avec 2 joueurs dans la vallée. |
| 3 | **Décor pas encore chargé** sur téléphone | `Player:RequestStreamingAround` sur les points clés de la caméra (vallée, téléski, chalet), lancé **à la 2e étape de la quête**, puis à nouveau au départ. Le plan 1 noir de 5 s sert de tampon. Les modèles de la cinématique sont dans `ReplicatedStorage` (jamais diffusés en différé). | Capture du plan 8 en qualité basse, sans trou. |
| 4 | **Lumière qui saute** (cycle jour/nuit, soirées, météo) | Pendant 45 s, la lumière du jeu est **figée chez ce joueur**. La cinématique pose ses propres réglages : effets à son nom, que le cycle jour/nuit ne touche pas. Le cycle reprend en fondu de 1 s à la fin. Les soirées violettes et la météo continuent côté serveur, mais ne s'affichent qu'après. | Lancer la cinématique à 1 s d'un passage jour→soir et vérifier qu'aucun saut n'apparaît. |
| 5 | **Interface, notifications et chat visibles** | Tous nos écrans sont masqués. `StarterGui:SetCoreGuiEnabled(All, false)` est appelé dans un `pcall`, puis rétabli à l'état d'avant. Les notifications du jeu sont mises en file et montrées après. Seule l'indication « passer » reste, en bas à droite, et s'efface après 3 s sans action. | Capture de chaque plan sans aucune interface. |
| 6 | **Animations non préchargées** (petit saut au début d'un plan) | `Animator:LoadAnimation` puis `PreloadAsync` de toutes les animations pendant le préchargement de la quête. Chaque personnage est posé dans la **1re pose** de son animation avant le fondu d'entrée de son plan. | Image par image sur le premier quart de seconde des plans 3, 4, 5 et 7. |
| 7 | **Format d'écran** (télé, téléphone, tablette) | Les cadrages sont calculés pour le 16/9. En 4/3 et en 19,5/9, l'outil corrige le champ de vision horizontal pour garder les 60 % centraux. Le sujet clé de chaque plan (la silhouette au plan 8) est vérifié dans le cadre par `WorldToViewportPoint`, avec un resserrement automatique s'il sort. | Captures des plans 3 et 8 en 16/9, 4/3 et 19,5/9 avec l'émulateur d'appareils de Studio. |
| 8 | **Passer la cinématique** | Le serveur répare le téléski **avant** le lancement : la cinématique ne décide de rien. « Passer » (maintenir Rond, Échap ou appui sur « Passer ») fait un fondu au noir de 0,5 s, coupe la musique en 0,5 s, rétablit l'interface, la lumière et les joueurs, puis rend la caméra derrière le personnage, face au téléski réparé. Un seul chemin de sortie est utilisé pour la fin normale et pour « passer ». | Passer à chacun des 8 plans : état final identique. |
| 9 | **Déconnexion en plein milieu** | Réparation et drapeau « cinématique vue » sont sauvegardés par le serveur **au moment de la réparation**. Au retour, le téléski est réparé et la cinématique n'est pas relancée. Elle se revoit au journal d'Émile, comme les autres souvenirs. | Quitter au plan 4, revenir : téléski réparé, aucune relance. |
| 10 | **Poudre dorée** qui ralentit les petits appareils | 3 niveaux, selon le réglage graphique et le préréglage de filtre : particules ×1, ×0,5 ou ×0,33, et lumières des lampes en `PointLight` sans ombre en qualité basse. Le plan reste beau avec ×0,33 : la lumière des lampes porte l'émotion. | Images par seconde mesurées au plan 7 en qualité basse : au moins 30 sur téléphone, 60 sur PS5. |

**Règle d'effort (créateur)** : si Opus échoue 2 fois sur l'un de ces 10 points, on le signale au créateur et on lui **propose** Fable pour ce point seulement.

## 3. Plan de travail
| Quand | Qui | Quoi |
|---|---|---|
| 9/12 au soir | narrative-designer | Découpage plan par plan (`docs/narrative/CINEMATIQUE_HERITAGE.md`) |
| 9/12 au soir | Art | Émile jeune et âgé, l'enfant, la poulie, le levier, la fenêtre : `.blend`, FBX et fiche. **Puis le « oui » du créateur** pour l'import. |
| 10/12 | Lead | Le moteur robuste (les 10 points), avec des modèles provisoires si les vrais ne sont pas importés |
| 10-11/12 | Studio Director | Import (après le « oui ») et animations R15 avec l'outil de Studio. **L'accord du créateur** est demandé pour envoyer les animations sur son compte. |
| 11-12/12 | Lead | Assemblage, calage de la musique, lumières |
| 12/12 | QA | Les 10 preuves ci-dessus |
| 13/12 | Créateur | Test sur PS5 (et sur téléphone si possible) |
| 14/12 au soir | — | **Repli** : si ce n'est pas prêt et beau, on part avec la cinématique de 21 s, et celle-ci vient dans la 1re mise à jour. |
