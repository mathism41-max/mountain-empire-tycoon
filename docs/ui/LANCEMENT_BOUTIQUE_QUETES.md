# Écrans du lancement : boutique Robux, célébration du pack, quêtes du jour

ui-ux, 2026-12-10. Cadre : DEC-118 (V1 du 26/12), DEC-101 et DEC-107 (boutique, pack « Pionnier »), DEC-113 (carnet A, bois B, passe anti-IA de MENUS_V2 §9), DEC-076 (charte Carnet). Statut : **généré** (stylua et rojo build passent ; rien n'est vérifié en jeu).

## 1. Boutique Robux (`src/client/UI/RobuxShopView.luau`, règles `RobuxShopRules.luau`)
- **Objectif** : acheter le pack, le VIP ou le ×2 en 2 pressions (Croix sur le prix, puis la fenêtre de Roblox).
- **Données** : `{ offers = { { id, owned, available, priceRobux?, endsAt? } } }`. Prix lu par le Lead (`GetProductInfo`), jamais écrit en dur.
- **États** : disponible (bouton de prix en laiton) ; possédé (tampon vert « À TOI », « REÇU » pour le pack) ; masqué (`available = false`, ou `endsAt` passé) ; en cours (« Patiente… » entre `onBuy` et `SetPending(nil)` ou la possession, au plus 60 s) ; vide (« Rien en vitrine pour l'instant », Fermer choisi).
- **Honnêteté** : compte à rebours = vrai temps restant (`endsAt`, horloge du serveur), « 23:41:08 », encre or calme, ni rouge ni clignotement ; aucune phrase qui presse ou culpabilise (testé par la spec).
- **Manette** : prix de l'offre mise en avant choisi à l'ouverture ; croix gauche / droite entre l'affiche et les forfaits ; Croix achète ; Rond ou Retour arrière ferme. Toucher et souris : boutons de prix (≥ 52 px de référence).

```
+-- BOUTIQUE (planche gravée) ------------------------------ [Rond] Fermer --+
| (punaise)                          (punaise) |  +-- forfait épinglé ----+ |
|  Pack Pionnier                               |  | Pass VIP               | |
|  Une seule fois, pendant 24 h  Encore 23:41:08|  | * Titre doré           | |
|  ------------------------------------------  |  | # Tag « VIP » (chat)   | |
|  € 20 min de recette, 500 € minimum          |  |          [ 249 Robux ] | |
|  ⏱ Clients ×2 pendant 30 min de jeu          |  +------------------------+ |
|  🛷 Motoneige Pionnier, rouge et bois         |  +------------------------+ |
|  ⭐ Enseigne dorée sur ton guichet            |  | Argent ×2      À TOI   | |
|  👟 3 thermos de vitesse                      |  +------------------------+ |
|              [   99 Robux   ]                |                             |
+------------ [Croix] Acheter  [Croisée] Choisir  [Rond] Fermer -------------+
```

## 2. Célébration du pack (`PackCelebration.luau`, règles `PackCelebrationRules.luau`)
Voile, fanfare, vibration ; carte de Steve (médaillon à l'initiale, « Bienvenue, pionnier ! », sa réplique) qui monte ; 48 confettis ; 16 pièces qui tombent sur la plaque d'argent du HUD ; ticket de la motoneige qui glisse avec des flocons dorés. Passable (Croix, Rond, Entrée, Espace, Retour arrière, « Super ! », « Passer ») ; se ferme seule à 12 s. Mode calme : ni confettis, ni pluie, ni glissement ; le son reste. Réplique de Steve **provisoire** (narrative-designer).

## 3. Quêtes du jour (`DailyQuestsView.luau`, règles `DailyQuestsRules.luau`)
- **Où** : page à part qui reprend le carnet du journal (cuir, intercalaires **Histoire · Du jour**). L'intercalaire Histoire (L1 / R1, flèches, clic) appelle `callbacks.onOpenStory` : le Lead ferme la page et ouvre `StoryJournal`. Choix fait pour ne pas toucher aux 1 772 lignes de `StoryJournal` pendant que deux Leads codent en parallèle ; la réciproque (onglet « Du jour » dans le journal) est une petite étape suivante.
- **Gauche** : une quête en grand (titre manuscrit, gros compte entouré au crayon, ticket de récompense, « Réclamer » en laiton, tampon RÉUSSIE ou REÇU). **Droite** : une ligne par quête (case au crayon, titre, compte ou « Réclamer »), pense-bête « Nouvelles quêtes dans 5 h 12 min ».
- **Manette** : 1re quête à réclamer choisie ; haut / bas change de ligne (la page de gauche suit) ; Croix sur une ligne réussie = réclamer. Toucher une ligne = détail ; toucher une ligne réussie = réclamer.
- Le serveur décide : « Réclamer » n'apparaît que si `done` est vrai.

## 4. Vérification Play (Studio Director)
Barre de commandes en contexte **Client** pendant le Play :
```
local D = require(game.Players.LocalPlayer.PlayerScripts.Client.UI.LaunchUiDemo)
D.Shop()   D.ShopOwned()   D.ShopNoPrice()   D.ShopEmpty()
D.Celebration()   D.Quests()   D.QuestsDone()   D.QuestsEmpty()   D.HideAll()
```
À contrôler : manette seule (rien sans sélection, Rond ferme, Croix achète / réclame), compte à rebours qui défile, achat imité (1,5 s) puis tampon et célébration, pièces qui tombent sur la plaque d'argent, Réduire les mouvements (Paramètres de Roblox) : aucune animation ; Device Simulator téléphone et console : aucun chevauchement (mesurer `AbsolutePosition` des forfaits et de la barre d'aides). Specs : `LaunchShopUi.spec` (à ajouter à `EXPECTED_SPECS`).

## 5. Pour le Lead Luau (branchement)
1. `RobuxShopView.Show(model, { onBuy, onClose })` depuis la tuile Boutique ; dans `onBuy`, `PromptProductPurchase` (pack) ou `PromptGamePassPurchase` (VIP, ×2) ; à `Prompt*PurchaseFinished`, `RobuxShopView.SetPending(nil)` puis `Update(model)` avec la possession lue côté serveur.
2. Pack crédité (reçu traité par le serveur) : `RobuxShopView.Hide()` puis `PackCelebration.Play()` ; geler les entrées de jeu tant que `PackCelebration.IsPlaying()` ; `PackCelebration.Stop()` si une cinématique démarre.
3. `DailyQuestsView.Show(model, { onClaim, onClose, onOpenStory })` ; `onOpenStory` = `StoryJournal.Open()`.
4. Ajouter `"LaunchShopUi.spec"` à `EXPECTED_SPECS` de `tests/unit/RunAll.luau`.
5. Portée du ×2 tranchée (COFFRES_V7 §22, 2026-12-10) : pass « Tes clients paient ×2, pour toujours » + « Primes, cadeaux, hors ligne aussi » ; pack « Clients ×2 pendant 30 min de jeu ». Pass VIP : titre doré et tag « VIP » seulement au lancement (DEC-121, belvédère en mise à jour 1).

## Ajout du 2026-12-10 (ui-ux)
- Refus `QuestCollect` « Full » (réserve de coffres pleine, 99) : message de refus « Ta réserve de coffres est pleine : ouvre-en quelques-uns ! » (`Strings.QuestCollectError`, routé par `UI/Refonte` ; autres refus : `Strings.RefonteError`).
- Notice `QuestsCollected` avec `chestsLost` > 0 : information (famille Erreur) « N coffres perdus : réserve pleine » / « 1 coffre perdu : réserve pleine » (`Strings.QuestChestsLost`, écoute de la Remote Notice dans `UI/Refonte`).
- Anglais dans `Strings.QuestNotes.English`. Statut : **généré**.

## Ajout du 2026-12-11 (ui-ux) : quêtes du jour branchées dans le journal (Features.Quests allumé)
- Constat : `DailyQuestsView` n'était ouvert que par `LaunchUiDemo` ; aucun écran du jeu ne montrait les quêtes (l'astuce T12 en parlait). La fenêtre citée « par RefonteKit.Window » était bien `DailyQuestsView` (flou MenuBlur compris), jamais ouverte en jeu.
- **Où** : 4e intercalaire « Du jour » du journal (`UI/StoryJournal`, médaillon **Quêtes**, croix gauche / J), après Histoire · Souvenirs · Lettre ; « Du jour (2) » s'il y a des quêtes à réclamer ; pastille du médaillon Quêtes = ce nombre. L1 depuis Histoire ou R1 depuis Lettre (ou clic) ouvre la page ; L1 y ramène à Lettre, R1 ou « Histoire » à Histoire. Un seul carnet pour le Lead : `Opened` / `Closed` une fois, `IsOpen` vrai sur les deux pages, `Close()` et ToggleJournal ferment les deux. Nouvelle entrée `StoryJournal.OpenDaily()`.
- **Branchement** : `UI/DailyQuestsBook` lit `QuestController.GetViewModel()` (quêtes du jour seulement), écrit la récompense (« Coffre en pin · 25 éclats · +10 % d'XP », `DailyQuestsRules.RewardText`), réclame par `QuestController.Claim(id)` (Croix sur une ligne réussie : une pression), suit `Changed`, `Collected` (refus : bouton rendu), `Finished` (message « Quête réussie : … · Réclame-la dans Quêtes, onglet « Du jour » ») et `AutoCollected` (« N quêtes finies récupérées pour toi »).
- Tableau pas encore ouvert par le serveur (chapitre 1 et `OpenAfterSeconds`) : l'intercalaire est là, la page dit « Les quêtes du jour arrivent après le chapitre 1, quand ta station a bien tourné. »
- Pas encore d'écran pour les quêtes de la **semaine** (carnet de Marcel) : elles se récupèrent automatiquement au changement de semaine.
- Règles pures et tests : `DailyQuestsRules.FromViewModel`, `RewardText`, `TitleKey`, `JournalTab`, `BackTab` (`tests/unit/QuestBook.spec`). Statut : **généré**.

## Ajout du 2026-12-11 (ui-ux) : soirs orangés et violets, Fête offerte au carnet
- **Bandeau du soir** (`UI/EveningBadge`, règles `UI/EveningBadgeRules`, DEC-105, `docs/design/SOIREES.md` §6.8) : sous les plaques Niveau et Réputation, aligné à droite (`RefonteHud.RightPlatesBottom`). Pastille orangée ou violette + icône du couchant, « Soir violet · 2:41 », « Clients +20 % · Pourboires ×2 », « Chance des coffres +75 % » (valeurs lues dans `Config/Evenings`). Rien de sélectionnable ; caché avec le HUD (fenêtre, cinématique) ; glisse de la droite (0,3 s), halo qui respire ; mouvements réduits : ni glissement ni halo animé. Messages : « Le ciel rosit… un soir violet arrive ! » (`EveningAnnounce`) et « Soir violet ! Ouvre tes coffres… » au début ; le soir orangé n'a que le bandeau.
- **Fête du 1er cadeau au carnet** (option C) : dans le cadeau du jour, ligne « 🎉 Fête ×2 offerte à l'ouverture du carnet » tant que le carnet de Steve n'est pas acheté (ou si la réponse contient `partyAtNotebook`), message « Ta Fête ×2 t'attend… » après « Récupérer ». ProgressEvent `NotebookParty` : « Fête ×2 offerte ! Tes clients dépensent ×2 pendant 5 min. » (ou rangée dans la réserve, ou perdue), en file (attend la fin de la cinématique du carnet). Statut : **généré**.
