# Test manuel : « Jouer seul » et retour sur un serveur public (lot V1-5)

Lead Luau, 2026-12-08 · Pour : le créateur · Code : `Services/SoloService`, `Utilities/SoloRules`, `Services/OfflineService` (MarkTeleport / ClearTeleport) · Spec : `docs/design/CONTENU_V1.md` §3.8 · Statut du code : **généré, non exécuté** (la téléportation ne marche pas dans Studio : ce test sur la place publiée est le seul qui la vérifie).

## Ce que ce test prouve
Que « Jouer seul » envoie le joueur sur un serveur à lui, avec **la même sauvegarde**, sans gain hors ligne ni cadeau en double, et que le retour sur un serveur public marche aussi. Il prouve aussi que la sauvegarde de départ et le verrou de session passent d'un serveur à l'autre sans perte.

## Prérequis (à faire par toi : le Studio ne publie jamais)
1. Le bouton « Jouer seul » de l'interface existe (travail de ui-ux : textes et bouton dans le menu et dans Paramètres). Sans bouton, ce test ne peut pas se faire : aucune commande ne remplace le clic (MET_Debug ne marche que dans Studio).
2. **Publier la place de test** `MET_Sandbox` (PlaceId 128183074660709, DEC-013, DEC-017) depuis Studio avec la synchro Rojo à jour : Fichier, Publier sur Roblox. Rappel : le schéma de sauvegarde est passé en **v13** ; l'ancienne version publiée refuse le profil DEV tant que tu n'as pas republié.
3. Lancer le jeu depuis l'application Roblox (page de l'expérience `MET_Sandbox`), **pas** depuis Studio.
4. Garde la console du jeu ouverte (F9, onglet « Server » puis « Client ») : tu y liras les lignes `[Solo]`, `[Offline]` et `[PlayerData]` citées plus bas.
5. Le profil de test est ta sauvegarde de test (store `MET_PlayerData_DEV`). Joue un peu avant (un chantier V1 en cours, un boost actif) : c'est ce qui rend le test parlant.

## Avant de partir : relever
- [ ] Argent affiché : `___` €
- [ ] Un chantier V1 en cours (ex. école ou hôtel à l'étape 2 sur 3) : lequel ? `___`
- [ ] Un boost Vitesse ou Fête actif, temps restant : `___` s (active-en un depuis le menu des boosts, ou mange le chocolat d'Émile à la cabane)
- [ ] Le bouton affiche « Jouer seul » (le serveur est public)

## Séquence
- **S1 Refus dans Studio** (déjà vérifiable sans publier) : dans Studio, Play, `D:Invoke("SoloPlay")` : la réponse doit contenir `checkSolo` avec la raison `"Studio"` et **rien ne change** (pas de téléportation). Le bouton, lui, doit afficher une raison lisible (texte de ui-ux pour `Studio`).
- **S2 Départ** : sur le serveur public publié, clique « Jouer seul » puis confirme.
  - [ ] Un message d'attente apparaît tout de suite (raison `Starting`).
  - [ ] Dans les secondes qui suivent, écran de chargement puis arrivée dans ta station.
  - [ ] Console serveur (ancien serveur) : `[Solo] <ton id> : départ Solo demandé`, puis la ligne `[PlayerData]` de sauvegarde, puis ton départ.
- **S3 Arrivée sur le serveur réservé**
  - [ ] Même argent qu'avant (à quelques centimes de recettes près), mêmes bâtiments, même chantier V1 en cours (même étape, même emplacement).
  - [ ] **Aucune carte « Pendant ton absence… »** et aucun gain hors ligne. Console serveur : `[Offline] <id> : Teleport, absence ... s, comptée 0 s, taux ... %, 0 centimes`.
  - [ ] Le boost actif a gardé son temps restant (à quelques secondes près).
  - [ ] Pas de nouveau « cadeau du jour » ni de nouveau chocolat d'Émile (déjà reçus aujourd'hui : le jour est dans la sauvegarde).
  - [ ] Le bouton propose maintenant « Rejoindre un serveur public » (attribut `ServerKind` = `Solo`) ; « Jouer seul » n'est plus proposé.
  - [ ] Tu es seul : personne d'autre sur ce serveur (même si des amis jouent).
- **S4 Retour public**
  - [ ] Clique « Rejoindre un serveur public ». Même vérification qu'en S3 (aucun gain hors ligne, même état), et le bouton redevient « Jouer seul ».
- **S5 Limite de fréquence**
  - [ ] Sur un serveur public, clique « Jouer seul » et, **avant la fin du chargement**, reclique : un seul départ, pas de double téléportation.
  - [ ] Si tu reviens vite et reclique en moins de 60 s sur le même serveur : raison « Cooldown » (ou « Busy »), lisible.
- **S6 Une vraie absence compte toujours** (vérifie que l'indicateur de téléportation ne reste pas collé)
  - [ ] Depuis le serveur réservé (après S3), quitte le jeu **normalement** (menu Roblox, Quitter), station ouverte, reviens après plus de 5 minutes : la carte « Pendant ton absence… » doit apparaître avec un gain (console : `[Offline] ... Paid`).
- **S7 Sécurité** (lecture, rien à cliquer)
  - [ ] Dans le catalogue `Types/Network`, `SoloPlay` et `PublicJoin` n'ont aucun argument et sont limitées à 1 par minute ; le serveur ne téléporte que le joueur qui demande, vers `game.PlaceId` seulement (voir en-tête de `SoloService`).

## Échec simulé (si tu veux aller plus loin)
`TeleportInitFailed` est difficile à provoquer volontairement. Si tu y arrives (ex. connexion coupée pendant le chargement), on doit voir `[Solo] ... départ Solo annulé (TeleportFailed)` côté serveur, rester dans la station avec un message d'échec lisible, et un futur départ normal (fermer le jeu) doit **bien** compter comme une absence (`ClearTeleport`). Non vérifié : à signaler comme tel dans le rapport.

## Résultats à renvoyer
Une ligne par case : OK, ou « KO + ce que tu as vu » (photo de l'écran et du texte de la console si possible). Pas de risque pour la production : tout se passe sur la place de test et le store `_DEV`.

## Limites connues
- Si tu quittes toi-même le jeu entre la demande et la téléportation (quelques secondes), le gain hors ligne de ta prochaine session est perdu une fois (l'indicateur est consommé à ce moment-là).
- Deux appareils sur le même compte : le verrou de session reste celui de `PlayerDataService` (libération accélérée par MessagingService ; repli : expiration 10 minutes). Non testé ici.
