# Achat de coffres en € du jeu et coffre de glace du cadeau du jour (interface)

Agent : ui-ux, 2026-12-10. Décisions : DEC-123 (coffres et achat ouverts le 26/12), DEC-119 / DEC-120 (coffre de glace),
DEC-121 (titre VIP). Relecture QA : `docs/reports/qa-coffres-correctifs-classements-2026-12-10.md` (m-4, m-8).
Statut : **généré** (code + spec `tests/unit/ChestLaunchUi.spec.luau`, non exécutée hors de Studio).

## 1. Objectif
Acheter un coffre en quelques pressions (DEC-018), en voyant ses chances AVANT (règle Roblox des objets aléatoires
payants), sans jamais pousser à l'achat (ton neutre, aucun compte à rebours, aucun « plus que »).

## 2. Données (toutes calculées par le serveur)
| Donnée | Source | Rôle |
|---|---|---|
| `prices[genre]` (centimes) | ChestState (**à ajouter par le Lead**) | absent = pas en vente pour ce joueur (ChestUnlock, palier) |
| `restricted` | ChestState (**à ajouter**), OddsView, refus `RegionRestricted` | plus de bouton d'achat, message bienveillant |
| solde | attribut `Cents` | « Il te manque X € », bouton grisé, en direct |
| réponse | ActionResult `{ action = "ChestBuy", ok, error? }` | succès : menus fermés ; refus : raison écrite |
| ouverture | ChestResult (même chemin qu'un coffre gagné) | `ChestOpening.Play`, scène existante |

## 3. Écrans
**Menu des coffres (`ChestPicker`)** : un coffre en vente a sa ligne même sans réserve : « Acheter · 12 345 € » à
droite (cartouche vert, grisé si le solde manque), sans ligne de garantie (jamais à côté d'un achat). Colonne de droite :
bouton « Acheter · prix » du coffre choisi (en haut, loin de la garantie), « Il te manque X € » dessous, puis les chances.
```
+----------------------------------------------------------------------+
| Mes coffres                                                          |
| Coffre en pin     3 en réserve      ◀ 1 ▶ [ Ouvrir ]   [Acheter · 1 500 €]
|  Divin garanti dans 12 coffres                          Il te manque 300 €
| Coffre alpin      0 en réserve      [ Acheter · 4 500 € ] | Chances · pin |
|                                                           | Commun : 55 % |
|                                                     (Carré) Détails      |
|                                                  (Triangle) Dernières…   |
| ◀ ▶ : nombre · Croix : ouvrir ou acheter · Carré : détails · Rond : fermer
+----------------------------------------------------------------------+
```
**Détails (`ChestOddsView`)** : pied « [Triangle] Acheter · 4 500 € » + « Il te manque X € » entre l'achat et « Fermer ».
Triangle achète en une pression ; Croix aussi sur le bouton (bas depuis la dernière ligne). Restreint : message
« Ici, les coffres se gagnent avec les quêtes et les cadeaux. ». Jamais d'achat sur le repli de la Config (m-8).

**Cadeau du jour (`DailyGift`)** : attribut `DailyIce` → « Argent + Vitesse + Coffre de glace » (1er cadeau),
« Clé de glace » seule (2e cadeau, icône flocon), mot souligné « Détails » (chances du coffre de glace ; Rond revient au
cadeau). Après « Récupérer » avec `gift.ice`, la fenêtre se ferme au bout de 1,2 s : la scène du coffre se joue.

**Scène d'ouverture (`ChestOpening`)** : `batch.ice` → coffre de glace (modèle `MET_Assets.Chests.Ice`, sinon
provisoire en glace bleutée), plaque « Coffre de glace · Épique ou mieux » / « Clé de glace · Légendaire ou mieux »,
éclats de givre (6 /s, coupés par « Réduire les mouvements » ou effets visuels « Off ») ; ouverture rapide : bulle.

## 4. États du bouton (`ChestLaunchRules.View`)
Caché (pas de prix) · Restreint (message, passe avant tout) · En cours (« Achat en cours… », un achat à la fois,
10 s au plus puis « Pas de réponse du serveur. Réessaie dans un moment. ») · Solde insuffisant (grisé + manque exact)
· Prêt. Refus : `Funds` (manque exact), `RegionRestricted`, `Locked`, `Cap`, `Busy`, `NotLoaded`, sinon
`Strings.RefonteError`. Mêmes blocages qu'« Ouvrir » avant d'envoyer (course, scène, construction, véhicule, en mouvement).

## 5. Manette d'abord
Sélection d'entrée sur un coffre EN RÉSERVE (Croix y ouvre : jamais un achat par habitude). Ligne sans réserve : Croix
achète. Coffre en réserve : Carré « Détails » puis Triangle (2 pressions). Pastille Triangle sur le bouton d'achat.

## 6. Veille (sans rien copier) : ajouts proposés, classés
1. Petite pluie de givre sur le bouton au moment de l'achat (court, coupée par « Réduire les mouvements »).
2. « Acheter 5 » quand le solde le permet (après le lancement ; demande un `count` dans ChestBuy).
3. Rappel discret « coffre de glace demain » sur la carte du cadeau la veille du 14e jour (ton neutre).
