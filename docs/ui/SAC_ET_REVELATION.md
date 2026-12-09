# Sac de 4 places, carte de révélation v2, boules de neige, annonces (DEC-097 points 12 à 20)

Statut : **généré** le 2026-12-09 (ui-ux). Rien n'est vu en Play. Tout est **éteint** tant que le serveur n'est pas branché (§7).
Code : `src/client/UI/GadgetBagRules.luau` (règles pures), `GadgetBag.luau` (barre, choix d'une place, bouton tactile de lancer), `ServerBannerRules.luau` + `ServerBanner.luau` (annonces), `RarityRevealRules.luau` / `RarityReveal.luau` (boutons, doublons, givré, diamant givré, objet secret), `SettingsScreen.luau` (réglage des boules), `Strings.luau` (`Bag`, `Collection`, `Banner`, `Rarity`, `Settings`). Tests : `tests/unit/GadgetBag.spec.luau` (écrits, non exécutés).
Travail **générique** : aucune liste d'objets dans l'interface (liste v6 encore à l'économie). Le nom, l'icône, la rareté et le genre d'un objet viennent de l'appelant.
Vocabulaire : un jouet de neige, jamais d'arme. Ni « arme », ni « fusil », ni « tuer », ni « munitions » (test sur tout `Strings`).

## 1. Sac (point 18 : 4 places ; point 20 : 5e place)

### 1.1 Touches et conflit relevé
La croix est **déjà prise en exploration** (`Config/InputActions`, contexte `Explore`) : haut = Ma station, bas = Paramètres, gauche = Quêtes, droite = Cadeaux. Une place « par direction de la croix » ne peut donc pas être lue directement sans déplacer ces 4 raccourcis. Deux modes sont codés (`GadgetBagRules.GamepadMode`) :

| | Mode **Maintien** (par défaut, rien ne change pour l'existant) | Mode **Direct** (à valider par le créateur) |
|---|---|---|
| Utiliser la place 1 à 4 | **L2 maintenu + croix** haut, droite, bas, gauche | croix seule |
| 5e place (objet qui l'ajoute) | **L2 maintenu + R2** | R2 seul |
| Les 4 raccourcis actuels | inchangés (croix seule) | à déplacer (ex. L2 + croix) : décision du créateur |

Clavier : **1 à 5** (libres : le jeu n'a pas d'outil Roblox ; le contexte `Admin`, ouvert par le créateur seulement, prend 1 et 2 par-dessus, sans gêne). Souris : clic sur la place. Tactile : toucher la place.
L2 et R2 sont libres en exploration (en construction, `Build` les garde pour le zoom : pas de sac en construction).

### 1.2 Utiliser un objet
- **Une pression** sur la place : l'objet sert. Deux sortes (donnée par l'appelant, `use`) : **Instant** (thermos, clarine, appareil photo : l'effet part) ; **En main** (lance-boules : la 1re pression le prend en main, la place s'entoure d'or ; R1 / T lance ; une 2e pression le range).
- Place en **recharge** : cadran qui se vide + « 3 s » ; pression = son doux de refus, rien ne part.
- Place **bloquée** (course, intérieur, dameuse…) : objet grisé + cadenas + raison écrite au toucher (jamais la couleur seule).
- Place **vide** : anneau de cuir en pointillés, « + » au centre, mot « Vide » quand la barre est dépliée ; pression : « Place vide : range un objet à utiliser depuis ta Collection. »
- Sac entièrement vide : la barre ne s'affiche pas (HUD léger) ; L2 maintenu la montre quand même, avec ses places vides.

### 1.3 Échanger avec la Collection
- La **Collection** est le stock illimité. Rien n'est jamais perdu : un objet retiré du sac y retourne.
- Fenêtre **« Ranger dans le sac »** (`GadgetBag.PickSlot`) : la croix des places autour de l'objet à ranger. Manette : une direction choisit la place (la croix va toujours à la même place, d'où qu'on parte), Croix range, Rond annule. Clavier : 1 à 5 rangent directement, Retour arrière annule. Tactile : toucher la place. Place occupée : l'ancien objet est écrit dessous (« Échange avec : Thermos »), puis « Thermos retourne dans ta Collection. »
- Sélection d'office : la 1re place vide, sinon la 1re place.
- Ouverte depuis la carte de révélation (« Mettre dans le sac » quand le sac est plein) et, plus tard, depuis l'écran Collection (bouton « Mettre dans le sac » sur un objet à utiliser).

### 1.4 Place à l'écran
```
manette (croix, bas droite)            clavier (rangée, bas droite)       tactile (au-dessus du bouton de saut)
          [1]                          [1][2][3][4]                         [1][2][3][4]
   (L2) [4][5][2]                                                               [❄]  (saut)
          [3]
```
- Bas droite, dans la zone sûre (64 × 36 px de référence), sous la colonne des boosts ; ne touche ni l'invite du bas au centre, ni le Guide des Neiges en bas à gauche, ni la colonne de gauche. L'état « STATION : OUVERTE » (lot 2 du carnet, pas encore fait) ira à gauche de la barre.
- Compacte (48 px) ; dépliée (64 px, nom de l'objet sous la place) quand L2 est maintenu ou au survol de la souris.
- Cachée pendant une fenêtre, une cinématique, la construction, la dameuse, ou quand le HUD est caché.
- Style carnet : places = médaillons de cuir à cœur de papier, liseré de la couleur de rareté + losanges sur l'objet, glyphe de touche en cuir au coin.

## 2. Carte de révélation v2 (point 17, points 13 à 16)
| Genre de l'objet (catégorie) | Bouton principal | Effet |
|---|---|---|
| Décor, monument, façade, enseigne | **Poser maintenant** | ferme et ouvre la construction avec l'objet en main (`onPlace`) |
| Tenue, glisse, compagnon, effet, émote, titre | **Équiper** | `onEquip` ; petit message « Équipé ! » |
| Objet à utiliser (dont objets secrets) | **Mettre dans le sac** | place libre : rangé tout de suite ; sac plein : fenêtre « Ranger dans le sac » (§1.3) |
| tous | **Plus tard** | toujours présent ; l'objet reste dans la Collection |

- Sans rappel fourni par l'appelant, le bouton principal n'apparaît pas et l'autre bouton dit « Super ! » (comportement d'avant).
- Manette : le bouton principal est choisi d'office, mais ne répond qu'après 0,4 s (l'appui qui passe l'animation ne pose rien par erreur). Rond = Plus tard.
- **Doublon** : aucun bouton principal (l'objet ne prend pas de place) ; ligne « +1 étoile · +12 éclats », étoiles ★★☆ sur la carte ; 3e étoile : « 3 étoiles : effet en plus ! » (étoiles qui sautent, fanfare) ; déjà 3 étoiles : « Déjà 3 étoiles · +12 éclats ».
- **Givré** (toutes raretés) : cartouche « ❄ Givré », cristaux bleu glacier en plus, givre sur la carte, son de givre, +0,8 s ; titre « VERSION GIVRÉE ! ».
- **Diamant givré** (dès Légendaire) : cartouche « ◆ Diamant givré · N° 12 », éclats de diamant blancs, scintillement de la carte, éclair et vibration en plus, +1,6 s ; titre « DIAMANT GIVRÉ ! ». Annonce sur le serveur (§4) par le serveur, pas par ce client.
- **Objet secret** : nom « ??? » et silhouette jusqu'à 0,6 s après l'éclatement, puis le nom apparaît ; ruban « Objet secret », titre « OBJET SECRET ! ». Passer révèle tout de suite.
- Réglages respectés comme avant (Réduire les mouvements, Effets visuels, Confort, Cinématiques courtes) : le givre et les éclats suivent les mêmes règles, les cartouches restent.

## 3. Réglage « Les boules de neige peuvent me toucher » (DEC-097 point 10)
Onglet **Partie** des Paramètres : Tout le monde / **Amis seulement** (défaut) / Personne. Aide : « Ne change que ce qui peut te toucher : tu peux toujours lancer les tiennes. » Ligne visible seulement quand le serveur propose les boules (attribut `SnowballsOn`). « Réinitialiser l'onglet » remet « Amis seulement ».

## 4. Annonce sur le serveur
- Diamant givré (« Léa a trouvé la Lanterne volante en diamant givré, n° 12 ! ») et neige dorée de la boule à neige (« Léa a secoué la boule à neige : neige dorée sur la vallée ! »).
- Ruban de cuir fin à liseré doré, sous la bande du haut **et sous la planche du Réveil ou le prochain achat** (`RefonteHud.TopBandBottom`), 2 lignes au plus, 5 s, fondu (pas de glissement si « Réduire les mouvements »). Ne passe jamais devant une fenêtre ni une cinématique : il attend (45 s au plus, puis il est oublié).
- **Une annonce par minute au plus** (`ServerBannerRules`) : pendant la minute, une seule annonce attend (le diamant passe avant la neige dorée), les autres sont oubliées. L'auteur ne voit pas sa propre annonce (il a déjà sa révélation ou sa neige).
- Petit carillon doux (volume Interface).

## 5. Libellés et album
`Strings.Collection` : catégories « Décor », « Façades », « Tenues », **« Glisse »** (Ride), « Effets », « Enseignes », **« Objets à utiliser »** (Gadget), plus les catégories prévues par la liste v6 (Compagnons, Monuments, Émotes et titres, Objets secrets). `Strings.AlbumPageName(clé)` nomme les 13 pages de `Types/Shop.AlbumOrder` (6 raretés + 7 catégories, la 13e = « Objets à utiliser »).
Bouton tactile **« Lancer »** (boule de neige) : à gauche du bouton de saut, visible seulement sur appareil tactile quand le serveur propose les boules ; grisé quand le lancer n'est pas possible.

## 6. Contrôles en Play (Studio Director)
1. Barre de commande : `local B = require(game.Players.LocalPlayer.PlayerScripts.Client.UI.GadgetBag) ; B.Preview(true)` : barre avec 3 objets d'essai et une place vide ; `B.Preview(true, 5)` : 5 places. Manette, clavier, tactile (Device Simulator) : position, pas de chevauchement à 80 / 100 / 120 %.
2. `B.PickSlot({ id = "Essai", name = "Essai" }, print)` : croix, Croix, Rond ; 1 à 4 au clavier ; toucher.
3. Révélation : `RarityReveal.Play({ rarity = "Legendary", name = "Essai", category = "Gadget", variant = "DiamondFrost", serial = 12 }, { onBag = print })`, puis `duplicate = true, stars = 3, starAdded = true`, puis `secret = true`.
4. `require(…UI.ServerBanner).Show({ kind = "GoldenSnow", playerName = "Léa", userId = 1 })` deux fois : la 2e attend la minute.
5. Paramètres > Partie : la ligne apparaît quand `SnowballsOn` est vrai.

## 7. Branchements à faire par le Lead (rien n'est écrit hors de `src/client/UI`)
Voir le rapport ui-ux du 2026-12-09 : actions d'entrée `BagModifier` et `BagSlot1..5`, attributs `BagOn` / données du sac, appels `GadgetBag.SetSlots`, `SetHandlers`, `UseSlot`, `SetModifierHeld`, `SetInHand`, rappels `onEquip` / `onBag` de la révélation, Remote d'annonce vers `ServerBanner.Show`.
