# Collection v8 : ce qu'on enlève, ce qu'on met à la place (proposition)

Propriétaire : game-economy-designer · Relecteurs : Studio Director, lead-luau-developer (ordre figé, sauvegarde), art-blender-artist (charges, budgets) · Dernière mise à jour : 2026-12-11 · Statut : **proposition seulement**. Aucune Config, aucun modèle, aucun son n'est modifié.

Sources lues : `docs/design/COLLECTION_PAR_RARETE.md`, `src/shared/Config/Catalog.luau` (catalogue v7), `docs/design/COFFRES_V7.md`, `docs/reports/audit-revenir-acheter-2026-12-11.md`, `docs/reports/inventaire-objets-2026-12-11.md`, `docs/Decisions.md` (DEC-096, DEC-097, DEC-100, DEC-101, DEC-106, DEC-107, DEC-116, DEC-133, DEC-147, DEC-148, **DEC-149, DEC-150**), `docs/ART_BIBLE.md` §55.3.

---

## 0. En bref

- **Ce que le créateur a décidé (2026-12-11)** :
  - l'objet est montré **en 3D** dans l'arène, avec une petite icône seulement dans l'inventaire ;
  - **chaque objet a son propre son** quand il sort du coffre ;
  - **les autres joueurs voient nos objets** ;
  - **un effet visible pour chaque Épique** ;
  - **chaque objet doit faire plaisir**, Communs et Rares compris.
- **Ce que le créateur a décidé ensuite (DEC-149 et DEC-150)** :
  - une **échelle d'effets par rareté** : Rare = léger éclat, Épique = lueur qui pulse, Légendaire = étincelles dorées, Mythique = braises et traînée, Divin = couleur qui change et coule sur l'objet ;
  - des **skins « waouh »** pour tout ce qui est porté (compagnons, glisses, traînées, habillages), et plus tard plusieurs skins par rareté ;
  - des **objets posés cohérents avec le décor**, plus luxueux à chaque rareté, avec des lueurs propres seulement au-dessus de Légendaire, et **jamais un skin complet recoloré** ;
  - une **galerie des trouvailles** dès la sortie, où les objets gagnés sont exposés sur des socles avec leurs effets.

  Ces décisions sont intégrées ici : §2, §5, §6.3, §7.3, et une nouvelle partie §7.4 pour la galerie.
- **On retire 27 objets** des coffres : 15 Communs, 4 Rares, 4 Épiques, 4 Légendaires. **Aucun Mythique ni Divin n'est retiré.**
- **On ajoute 27 objets neufs**, rareté par rareté, en nombre égal. Les effectifs restent donc **28 / 18 / 25 / 21 / 15 / 8**. **Les chances par objet, la pitié et le temps de collection ne changent pas** (§7.2).
- **Les 8 Divins changent de thème** (glace, feu bleu, cristal, étoiles, comète, aurore, soleil de minuit, orage de neige) **sans changer d'identifiant**. Ils gardent une signature divine commune. Leur révélation est spéciale et une annonce est faite à tout le serveur.
- **Ordre figé** : les 27 objets retirés gardent leur rang (marqués « retirés »), qui n'est jamais réutilisé. Les 27 nouveaux prennent les rangs **125 à 151** (256 au plus).
- **Ce qui ne bouge pas** : les Limited, les objets secrets, la radio, la motoneige Pionnier et la famille « Héritage de Steve ».
- **Charge estimée** : environ **67 jours d'Art, 47 jours de code et 5 jours de son** (estimation d'agent, non mesurée). C'est trop pour une seule fois : un découpage en 2 lots est proposé (§8).

---

## 1. Recherche : ce qui fait « waouh » dans les collections Roblox

Une recherche courte a été faite le 2026-12-11. Les sources sont surtout des guides de fans et des notes de mise à jour : les chiffres sont approximatifs. **On n'en retient que des mécaniques.** Aucun nom ni aucun design d'un autre jeu n'est repris.

| Mécanique observée | Où | Ce qu'on en retient pour nous |
|---|---|---|
| **Variantes qui brillent** (doré, arc-en-ciel, brillant), plus rares que l'objet de base | Pet Simulator 99 (gold, rainbow, shiny) ; Fisch (« Shiny » = reflet métallique, « Sparkling » = forte lueur, ~1 %) | On l'a déjà avec le givré et le diamant givré. **Règle ajoutée** : une variante doit **se voir à 20 m** (matière, lueur), pas seulement dans un menu. |
| **Lueur sur certaines parties du corps**, puis **couleurs qui défilent** au niveau supérieur | Adopt Me (Neon, puis Mega Neon qui change de couleur) | **Signature divine** : une pièce qui change lentement de teinte (déjà prévue, pièce `_Aurora`). La lueur est placée sur une partie de l'objet, jamais sur tout l'objet. |
| **Ce qu'on fait AVEC l'objet** compte plus que son apparence (voler, monter dessus) | Adopt Me (potions de vol et de monture : la combinaison la plus recherchée) | Chaque nouvel objet a **une action** (s'asseoir, glisser, viser, se balancer, jongler). Les montures restent refusées (DEC-100) : on garde l'idée de l'action, pas celle de la monture. |
| **Compagnons à capacité passive**, dont certains vont chez les autres joueurs | Grow a Garden (animaux qui agissent sur le jardin, un qui « rend visite » aux autres fermes) | Compagnons qui **réagissent** (au joueur, aux amis, au monde). Pas de visite chez les autres sans accord : D1, et les visites se font déjà par la vallée. |
| **Ciel qui change pour tout le serveur** (aurore, lune rouge) avec un bonus pendant l'événement | Grow a Garden (événements météo) | C'est déjà notre aurore boréale (Divin) et le ciel étoilé (Limited). **On garde une seule aurore**, pour qu'elle reste unique. |
| **Annonce à tout le serveur** quand quelqu'un tire un objet très rare ; classement de « la plus grosse prise » | Pet Simulator 99 (message global, nom affiché sur tous les serveurs) | **Annonce Divine** (§6.4) : un bandeau pour le serveur et une colonne de lumière dans le monde. Le nom du joueur n'est jamais montré sur d'autres serveurs sans son accord (question Q6). |
| **Taille** comme preuve de rareté (objets « énormes », « titanesques ») | Pet Simulator 99 | Retenu seulement pour les **monuments** (Légendaire et plus), qu'on voit de toute la vallée. Les compagnons géants ont été refusés par le créateur (DEC-100). |
| **Un petit signe sur la case** (contour doré) pour reconnaître un objet rare dans sa collection | Bee Swarm Simulator (abeilles « gifted ») | **Icône d'inventaire** : un liseré de la couleur de la rareté, plus une étoile pour le givré. C'est la « petite icône » demandée par le créateur. |
| **Réactions des compagnons** (s'ennuie, s'agace, fait une petite fête près de son maître) | Proposition de joueurs sur un forum de jeu ; pratique courante (DevForum Roblox) | Chaque compagnon a **3 réactions** : arrêt long, saut du joueur, ami proche. |
| **Événements d'hiver** sur Roblox : récompenses gagnées en jouant, glisse, bataille de boules de neige | Roblox Winter Spotlight 2024 ; jeux de neige | Notre thème est déjà le bon. **Ce qui manque, ce sont les jeux de neige entre amis** : cible, fort, glissade, toboggan, patinoire. |

**Les 4 leçons qu'on applique partout :**
1. **Un objet se voit hors du menu**, par les autres aussi.
2. **Un objet sert à quelque chose qu'on a envie de refaire** : un geste, une glisse, un jeu.
3. **Un objet réagit** quand on l'utilise ou qu'on s'en approche.
4. **Le moment du tirage est un spectacle** : en 3D, avec un son propre et une annonce pour les plus rares.

---

## 2. Règles de cette proposition

| Règle | Source | Comment elle est tenue |
|---|---|---|
| Chaque rareté est nettement au-dessus de la précédente, et a ses objets propres | DEC-097 points 1, 10 et 13 | Aucun nouvel objet n'existe à deux raretés. Le mobilier reste Commun. Les monuments restent Légendaire ou plus. Les skis restent Légendaire (les habillages de skis existent déjà en Épique). |
| **Échelle d'effets par rareté** | **DEC-149** (remplace « aucune particule de Commun à Épique », Art Bible §47.3, et la limite du mouvement de DEC-097 point 5) | Commun : aucun effet permanent. Rare : **léger éclat**. Épique : **lueur qui pulse**. Légendaire : **étincelles dorées**. Mythique : **braises et traînée**. Divin : **couleur qui change et coule** sur l'objet. Tout cela dans un budget de particules par objet (§7.3), avec « Réduire les mouvements » respecté. |
| Objets posés (bâtiments, monuments, décors) | **DEC-150 point 2** | Cohérents avec le décor : la rareté se voit par le **luxe** (matières, finitions). Les lueurs et effets propres s'ajoutent **au-dessus de Légendaire**. **Jamais un skin complet recoloré** : la Aiguille de cristal et la fontaine gelée restent en pierre, en bois ou en cristal, et seules leurs lueurs changent. |
| Objets portés (compagnons, glisses, traînées, habillages) | **DEC-150 point 1** | Direction « waouh » : lueur, effets et couleur qui bouge, selon l'échelle de DEC-149. Chaque nouveau compagnon et chaque nouvelle glisse est conçu pour accepter **plusieurs skins par rareté** plus tard (pièces nommées recolorables, comme `SkiSkin_<Rarity>` de SteveLegacy). |
| Commun : réaction à l'usage | DEC-149 ne donne rien au Commun | Pour que chaque Commun fasse plaisir, on propose une **réaction au moment de l'usage** : courte (1,5 s au plus), déclenchée par le joueur, 15 particules au plus, jamais permanente. **À confirmer (Q3).** |
| Effet visible pour les Épiques | Créateur, 2026-12-11 ; DEC-149 | §5 : **lueur violette qui pulse** sur tous les Épiques, plus un effet au moment de l'usage. |
| Galerie des trouvailles | **DEC-150 point 4** | Chaque objet, même porté, a une **présentation sur socle**, en vraie taille et avec ses effets (§7.4). |
| Capacités : style, confort ou jeu entre amis ; pas d'argent | DEC-097 points 14 et 20, DEC-101 | Aucun nouvel objet ne touche l'argent, la recette, la renommée ni l'XP. Toutes les capacités s'appliquent **hors course**. |
| Aucun vêtement | DEC-100 | Aucun objet porté sur le corps. La mésange se pose sur l'épaule : c'est un **compagnon**, pas un vêtement (Q9). |
| Idées déjà refusées | DEC-100 (16:23, 16:48, 16:51 UTC) | Aucune ne revient : personnages décoratifs, ambiances sonores, raquettes, piolet, bobsleigh, compagnons géants, montures, effets d'arrivée, célébrations de victoire, guichet sculpté. La **fontaine gelée** et la **sculpture de glace** étaient « reportées à plus tard » : la fontaine revient ici (Q8). |
| Ordre figé et identifiants | `Catalog.luau` (en-tête) ; `Limits.SchemaMaxCatalog` = 256 ; `Limits.CatalogIdMaxLength` = 16 | Rangs gardés, nouveaux rangs à la fin (§7.1). Tous les nouveaux identifiants ont 16 caractères au plus. |
| Limited, objets de Steve, objets secrets, radio, Pionnier | DEC-106, DEC-147, DEC-107 C, DEC-120 | Aucun n'est touché. |

---

## 3. Ce qu'on peut honnêtement enlever (27 objets)

Le critère est simple : **est-ce qu'un joueur sourit quand cet objet sort du coffre ?** Si la réponse est « non » ou « à peine », l'objet sort.

La mention « modèle gardé » veut dire qu'un modèle existe déjà (fiche d'import ou planche). Il reste dans `assets/` sans rien supprimer : il peut resservir plus tard (décor gratuit, événement).

### 3.1 Commun : 15 sur 28

| Rang | Objet | id | Raison, en une ligne |
|---|---|---|---|
| 17 | Autocollant sommet | `StickerPeak` | Une petite image sur un badge : personne ne la voit. |
| 18 | Autocollant dameuse | `StickerGroomer` | Idem. |
| 19 | Autocollant chocolat | `StickerCocoa` | Idem. |
| 20 | Autocollant cœur | `StickerHeart` | Idem. |
| 24 | Titre « Skieur du dimanche » | `TitleSunday` | Un texte seul, sans rien à voir ni à faire. |
| 25 | Titre « Marmotte » | `TitleMarmot` | Idem. |
| 26 | Titre « Chocolat chaud » | `TitleCocoa` | Idem. |
| 21 | Émote « Saluer » | `EmoteWave` | Roblox donne déjà ce geste à tout le monde : on « gagne » ce qu'on avait. |
| 22 | Émote « Pouce levé » | `EmoteThumb` | Idem (geste de base de Roblox). |
| 23 | Émote « Se frotter les mains » | `EmoteRubHands` | Un geste qu'on ne refait pas pour le plaisir. |
| 13 | Volets rouges de la location (modèle gardé) | `RentalShutRed` | La façade change à peine : on ne voit pas la différence à 10 m. |
| 16 | Enseigne dorée de l'auberge (modèle gardé) | `InnGoldSign` | Petite, et l'or en Commun brouille l'échelle (l'or annonce Légendaire). |
| 5 | Balises lanternes (modèle gardé) | `PathLightLantern` | 4e objet « lumière » du Commun (avec le lampadaire, l'arche et la guirlande), et presque invisible au sol. |
| 9 | Drapeau doré (modèle gardé) | `FlagGold` | Un drapeau de plus parmi ceux de la station, et l'or brouille l'échelle. |
| 11 | Râtelier peint (modèle gardé) | `SkiRackPainted` | On ne le remarque pas, même posé devant soi. |

**Gardés (13), avec un petit plus** pour que chacun fasse plaisir (charge S chacun) :

| Objet gardé | Petit plus proposé |
|---|---|
| Lagopède, hermine | 3 réactions : il s'assoit si tu t'arrêtes, saute avec toi, salue un ami proche. Petit cri propre à chacun. |
| Banc en fonte | On s'y assoit ; la neige du dossier tombe quand on se lève. |
| Lampadaire couronne | S'allume quand on passe dessous le soir (lueur fixe, pas de PointLight). |
| Guirlande dorée | Devient « guirlande d'ampoules chaudes » (moins d'or) ; s'allume au coucher du soleil. |
| Transat à carreaux | On s'y allonge (pose « soleil d'hiver »). |
| Parasol rayé | La neige glisse du toit quand on s'assoit dessous. |
| Lanterne d'arche | Le carillon de l'arche tinte quand on passe. |
| Sapin à ruban | Le ruban se dénoue un instant quand on le frôle (comme la neige des sapins, DEC-103). |
| Store rayé du café, restaurant chalet | Les 2 façades gardées sont **enrichies** (jardinières, lanternes, panneau du jour) pour qu'on voie le changement de loin. |
| Impact « Pof » | Inchangé (c'est déjà drôle). |
| Chocolat de chance | Moustache de chocolat 3 s et vapeur en forme de trèfle, visibles par les autres. |

### 3.2 Rare : 4 sur 18

| Rang | Objet | id | Raison |
|---|---|---|---|
| 32 | Luge rouge (modèle gardé) | `RideSledRed` | Doublon de la luge en bois : même objet, autre couleur. |
| 35 | Traînée d'étoiles | `TrailStars` | Les étoiles reviennent en Épique (gerbe d'étoiles, skis peints aurore) et dans le VIP : on la retrouve plus haut, en mieux. |
| 39 | Thermos (modèle gardé) | `GadgetThermos` | « Sans effet » : on boit, il ne se passe rien. C'est la déception type. |
| 42 | Famille de bonshommes (modèle gardé) | `SnowmanFamily` | 4e « bonhomme » de la collection (avec le bonhomme skieur, l'émote et l'impact) : doublon d'idée. |

**Gardés (14), avec un petit plus** (charge S). Tous reçoivent le **léger éclat** du Rare (DEC-149). En plus :
- **marmottes** : elles rapportent quelque chose qu'on voit (pomme de pin, flocon doré, petit cadeau) et le posent à tes pieds ;
- **3 danses** : priorité d'animation, elles ne sont pas encore faites ;
- **pelle** : le mur arrête vraiment les boules de neige, mais jamais un joueur. C'est le premier « bouclier » des batailles ;
- **bonhomme skieur** : son écharpe se tourne vers toi quand tu passes (réaction à l'usage).

### 3.3 Épique : 4 sur 25

| Rang | Objet | id | Raison |
|---|---|---|---|
| 50 | Planche sculptée (modèle gardé) | `RideBoardCarved` | Doublon de la planche en pin : même vitesse, même usage. |
| 54 | Émote bonhomme (« repère 5 min ») | `EmoteSnowman` | Un repère qu'on ne regarde pas, et un 4e bonhomme. |
| 59 | Igloo forgé (modèle gardé) | `IglooForged` | Doublon de l'igloo lanterne : même capacité, même place. |
| 60 | Grand sapin lanterne (modèle gardé) | `BigFirLantern` | Le grand sapin existe déjà en Rare (en laine), et « point de rendez-vous » ne se sent pas. |

Les **sièges rouges, les sièges en bois rétro et la cabine à fresque** ont été validés par le créateur (DEC-100, 16:23). On les garde et on leur donne un effet visible (§5).

### 3.4 Légendaire : 4 sur 21

| Rang | Objet | id | Raison |
|---|---|---|---|
| 74 | Skis ivoire et or (modèle gardé) | `SkisIvoryGold` | Deuxième paire de skis dorés : doublon, et « l'or revient partout ». |
| 80 | Comète dorée | `FireGoldComet` | Même capacité (feu d'artifice à la main) que les feux dorés : doublon. |
| 82 | Titre du gardien | `TitleKeeper` | Un titre seul. Sa capacité (balise pour les amis) passe au lynx (§4.4). |
| 84 | Cor doré (modèle gardé) | `HornGold` | Même capacité que la motoneige chromée (« appel de la montagne ») : doublon. |

### 3.5 Mythique et Divin : rien à retirer

- **Mythique** : c'est la rareté la plus forte en idées (montgolfière, parapente, double saut). On garde les 15 et on les montre mieux.
- **Divin** : les 8 objets sont bons, mais trop semblables. On change leur **thème**, pas la liste (§6).

---

## 4. Les 27 remplaçants, objet par objet

Légende des charges : **S** ≈ une demi-journée d'agent, **M** ≈ 1 à 2 jours, **L** ≈ 3 jours ou plus (estimations, non mesurées).
- « Les autres voient » : ce que voit un autre joueur du serveur.
- « Son » : le son de révélation dans l'arène. Il s'ajoute à la base de la rareté (§6.3).
- Les identifiants sont des **identifiants de travail**. Les noms affichés seront écrits par ui-ux dans `UI/Strings`.

### 4.1 Commun : 15 nouveaux

| Rang | Nom | id | À quoi il ressemble | Effet waouh (toi / les autres) | Son de révélation | Capacité (DEC-097) | Art / code |
|---|---|---|---|---|---|---|---|
| 125 | Lièvre variable | `PalHare` | Lièvre blanc d'hiver aux pointes d'oreilles noires, grandes pattes | Il bondit à côté de toi, s'arrête net, se dresse sur ses pattes et remue le nez / les autres voient le lièvre te suivre et ses empreintes dans la neige | Petit « pof-pof » de bonds dans la neige poudreuse | Suit et réagit (comme le lagopède) | M / S |
| 126 | Mésange sur l'épaule | `PalTit` | Mésange charbonnière ronde, tête noire, joues blanches, ventre jaune | Elle se pose sur ton épaule, s'envole quand tu sautes et revient se poser / les autres la voient sur toi | Trois notes de mésange, claires | Suit (sur l'épaule) ; réagit au saut | M / M |
| 127 | Ange de neige | `EmoteSnowAngel` | Geste : on se laisse tomber sur le dos et on bat des bras et des jambes | Une **empreinte d'ange** reste dans la neige 60 s / les autres la voient et peuvent faire la leur à côté | Chute douce dans la neige, puis petit carillon | Style (empreinte de 60 s) | M / S |
| 128 | Glissade à plat ventre | `EmoteBellySlide` | Geste : on plonge sur le ventre et on glisse 6 à 8 m, bras devant | On file sur la neige en laissant un sillon / les autres voient la glissade et le sillon | Frottement de neige, puis « wouhou » étouffé | Confort (petite glissade hors des pistes et hors course) | M / M |
| 129 | Jongleur de boules | `EmoteJuggle` | Geste : on jongle avec 3 boules de neige | Les 3 boules tournent au-dessus de la tête / la dernière part sur un ami proche en « Pof » (s'il l'accepte dans les réglages des boules) | Trois « tic » de boules rattrapées | Jeu entre amis | M / S |
| 130 | S'ébrouer | `EmoteSnowShake` | Geste : on se secoue comme un chien mouillé | Une gerbe de neige part de tous les côtés / les amis à 3 m reçoivent quelques flocons sur l'écran | Secousse « brrr » et neige qui retombe | Style | S / S |
| 131 | Empreintes de chamois | `StepsHoof` | Nouvelle catégorie « Empreintes » : tes pas laissent des traces de sabots | **Toute ta trace** dans la vallée est faite de sabots / les autres la suivent | Deux petits coups de sabot | Style (système de traces de pas existant, `FootprintController`) | S / M (catégorie) |
| 132 | Empreintes en cœur | `StepsHeart` | Tes pas laissent des petits cœurs | Une piste de cœurs derrière toi / les autres la voient et la suivent | Petit battement de cœur sourd | Style | S / S |
| 133 | Passe-tête du chamois skieur | `PhotoBoard` | Panneau en bois peint : un chamois skieur et une marmotte, deux trous pour les têtes | On s'y place et on fait une photo avec un ami / les visiteurs s'y arrêtent aussi | Clic d'appareil photo d'époque | Jeu entre amis (2 places) | M / S |
| 134 | Fort de neige | `SnowFort` | Petit mur de neige en arc, créneaux, drapeau de chiffon | Les boules de neige **s'y écrasent** (abri des batailles) / les amis s'y cachent avec toi | Pelletée de neige tassée | Jeu entre amis (arrête les boules, jamais les joueurs) | S / S |
| 135 | Cible de boules de neige | `SnowTarget` | Cible ronde en bois peinte en rouge et blanc, sur deux pieds | En plein centre : « DING », la cible tourne une fois et un compteur s'affiche au-dessus / tout le monde voit le score du jour | « Ding » de cloche de foire | Jeu entre amis (score du jour, sans récompense) | S / S |
| 136 | Petit toboggan de neige | `SnowSlide` | Bosse de neige tassée avec une rampe de 4 m et des planches au bord | On monte et on glisse sur le dos / les enfants de la station (visiteurs) y glissent aussi | « Shhhh » de glisse, puis petit rire | Jeu entre amis | M / S |
| 137 | Balançoire de sapin | `FirSwing` | Planche et cordes accrochées à la branche basse d'un vieux sapin | On s'y balance, la neige tombe de la branche / un ami peut te pousser | Grincement de corde, puis un « hop » | Jeu entre amis | M / M |
| 138 | Mangeoire à mésanges | `BirdFeeder` | Petite cabane de bois au toit enneigé, graines, sur un piquet | Quand tu t'approches, 2 ou 3 mésanges viennent picorer / les autres les voient aussi | Gazouillis qui se rapproche | Style (oiseaux du monde vivant, DEC-103 ; Q3) | S / M |
| 139 | Façade « chalet en pain d'épice » | `FacadeGinger` | Habillage du café : bords en glaçage blanc, bonbons rouge et vert, toit qui ressemble à du biscuit | **Le café entier change** : on le reconnaît de toute la place / les visiteurs prennent des photos | Croquant de biscuit, puis petite clochette | Style | M / S |

Emplacements des objets posés (Lead, `Types/Chest.SlotRanks`) :
- `PhotoBoard` et `BirdFeeder` vont sur `SmallDecor` ;
- `SnowFort`, `SnowTarget`, `SnowSlide` et `FirSwing` demandent **un nouveau type `PlayArea`** (rangs 1 à 3), avec 2 à 4 places par modèle de station (Q8) ;
- `FacadeGinger` va sur `Facade`.

### 4.2 Rare : 4 nouveaux

| Rang | Nom | id | À quoi il ressemble | Effet waouh | Son | Capacité | Art / code |
|---|---|---|---|---|---|---|---|
| 140 | Bouée des neiges | `RideSnowTube` | Grosse bouée gonflable rouge et crème, poignées en corde | On dévale **en tournant sur soi-même** et on rebondit sur les bosses / les autres voient la bouée tourner et entendent le rire | Bouée qui se gonfle d'un coup, puis « boing » | Glisse Rare, +5 % hors course (comme la luge) | M / M |
| 141 | Traînée de bulles givrées | `TrailFrostBubble` | Bulles de savon qui gèlent en l'air | Derrière toi, des bulles se couvrent de **cristaux de givre**, puis éclatent en paillettes (phénomène réel des bulles gelées) / tout le monde les voit | Tintement de verre très léger | Style | S / S |
| 142 | Boule de neige géante | `GadgetSnowRoll` | Une boule qu'on pousse et qui grossit en roulant | En 10 s, elle grossit jusqu'à ta taille. Elle reste 2 min, puis s'écrase en un « PLOF » géant / les amis peuvent la pousser avec toi ou en faire le bas d'un bonhomme | Roulement sourd qui grossit | Jeu entre amis (sans collision bloquante, 1 par joueur) | S / M |
| 143 | Château de neige | `SnowCastle` | Château de neige moulé : 4 tours, créneaux, fanions de tissu, porte creusée | Le plus beau décor de neige de la station ; on peut passer la tête par la porte / les visiteurs s'arrêtent devant | Trompette miniature (2 notes) | Style (emplacement `Snowman`) | M / S |

### 4.3 Épique : 4 nouveaux

| Rang | Nom | id | À quoi il ressemble | Effet waouh | Son | Capacité | Art / code |
|---|---|---|---|---|---|---|---|
| 144 | Snowkite | `RideSnowkite` | Snowboard tiré par une grande aile de cerf-volant violette et blanche | L'aile **flotte haut dans le ciel** : on la voit de toute la vallée ; sur les longues pentes, petit saut porté / les autres la voient de loin | Claquement de voile dans le vent | Glisse Épique, +10 % hors course ; saut porté (≤ 3 m, recharge 20 s) | M / M |
| 145 | Feu de camp | `EmoteCampfire` | Geste : on s'assoit et un petit feu de bûches s'allume, guimauves sur des bâtons | Jusqu'à **4 amis** s'assoient autour, braises violettes et orange / tout le monde voit le cercle | Craquement de feu qui démarre | Jeu entre amis (groupe de 4) | M / M |
| 146 | Tour de glace à toboggan | `TowerIceSlide` | Tour de glace bleue avec un escalier taillé et un toboggan en spirale | La glace **s'illumine en violet** sur le passage de celui qui glisse / les visiteurs et les amis y glissent aussi | Glissade sur glace qui descend en spirale | Jeu entre amis (emplacement `Igloo`, à la place de l'igloo forgé) | L / M |
| 147 | Patinoire de poche | `GadgetIceRink` | On pose un disque de glace de 12 m qui gèle en craquant | Pendant 60 s, tout le monde **glisse et tourne** dessus (patinage automatique) / les autres voient la patinoire apparaître | Craquement de glace qui gèle, puis note cristalline | Jeu entre amis (60 s, recharge 3 min, hors pistes et hors course) | S / M |

### 4.4 Légendaire : 4 nouveaux

| Rang | Nom | id | À quoi il ressemble | Effet waouh | Son | Capacité | Art / code |
|---|---|---|---|---|---|---|---|
| 148 | Lynx boréal | `PalLynx` | Lynx gris argenté, pinceaux noirs aux oreilles, yeux qui brillent la nuit | Il marche à pas de velours, saute sur un rocher pour te regarder passer ; la nuit, ses yeux brillent / les amis voient **la trace qu'il dessine vers toi** | Feulement doux, puis ronronnement grave | Pistage : il montre à tes amis le chemin jusqu'à toi (capacité du titre du gardien, `FriendBeacon`, 200 studs) | M / S |
| 149 | Skis de glace | `SkisGlacier` | Skis taillés dans une glace bleue transparente, lumière dans le cœur | Les skis **craquent comme un lac gelé** dans les virages, avec un éclat de givre / tout le monde voit la glace briller | Craquement de glace profond | Glisse Légendaire, +15 % hors course (comme les skis feuille d'or) | S / S |
| 150 | Fontaine gelée | `MonFrozenFount` | Fontaine de pierre dont les jets sont **figés en glace** en plein vol | Quand quelqu'un approche, la glace **dégèle** : l'eau jaillit 5 s en arc-en-ciel, puis regèle en craquant / tout le monde le voit, de loin | Craquement, jaillissement, puis regel cristallin | Rassemblement (point de rencontre animé) | L / M |
| 151 | Tyrolienne des sommets | `MonZipline` | Deux pylônes de bois et de fer reliés par un câble, poulie à poignée | On se **lance dans le vide** au-dessus de la station / les amis et les visiteurs la prennent aussi | Sifflement de poulie sur le câble | Jeu entre amis (descente de 100 studs au plus, hors course) | M / L |

Notes pour le code (Lead) :
- La tyrolienne et la fontaine occupent un emplacement `Monument` (rangs 4 à 7). Il faut vérifier que les modèles de station ont **assez de places Monument** : on passe de 4 à 6 monuments Légendaires.
- La tyrolienne a besoin d'un point de départ et d'un point d'arrivée (deux repères sur un même emplacement allongé, ou un emplacement double). La garde de vol du serveur est levée seulement pendant la descente, comme pour le parapente.

---

## 5. Épiques : un effet visible pour chacun des 25

Règle (DEC-149 ; Q4 ne porte plus que sur le détail) :
- tous les Épiques ont une **lueur violette qui pulse** lentement (Neon qui varie de transparence, aucune PointLight) ;
- un objet **porté ou utilisé** a en plus un **effet visible au moment de l'action** (colonne « Effet visible » ci-dessous).

Pour les Épiques **posés** (igloo, tour de glace, longue-vue), la lueur reste **sur une partie de l'objet** (fenêtres, cœur de la glace, lentille) : DEC-150 point 2 interdit de recolorer tout l'objet.

L'échelle tient : Rare (léger éclat) < Épique (lueur qui pulse et effet à l'usage) < Légendaire (étincelles dorées et mouvement).

Budget :
- 8 effets Épiques actifs au plus dans la vue ;
- seulement à moins de 60 studs ;
- 20 particules au plus par effet ;
- en qualité graphique < 4 (téléphones d'entrée de gamme) : la lueur seule.

| # | Objet | Effet visible (toi et les autres) | Déclenchement | Art / code |
|---|---|---|---|---|
| 1 | Chouette des neiges | Ses yeux s'allument ; **cercle de lumière douce au sol** autour du joueur la nuit (décalque lumineux, sans PointLight) | Nuit | S / S |
| 2 | Chouette à lanterne | Sa lanterne se balance et brille, on la voit de loin la nuit | Nuit, en vol | S / S |
| 3 | Planche en pin | Gerbe de neige violette dans les virages serrés ; la carre scintille 3 s | Virage | S / S |
| 4 | Snowkite (nouveau) | L'aile dans le ciel, la ligne de traction lumineuse | Toujours, en glisse | (inclus §4.3) |
| 5 | Gerbe de glace | Éclats de glace qui tintent ; trace de glace 5 s | Virage | S / S |
| 6 | Gerbe d'étoiles | Étoiles violettes qui s'échappent de la carre | Virage | S / S |
| 7 | Émote chocolat à deux | Deux tasses fumantes ; la vapeur dessine un cœur | Émote | S / S |
| 8 | Feu de camp (nouveau) | Feu, braises violettes et orange | Émote | (inclus) |
| 9 | Appareil photo | Flash doux (jamais rapide, DEC-122) ; une photo instantanée sort et tombe en voletant, les autres la voient 3 s | Photo | S / S |
| 10 | Clarine | Anneau de neige qui s'étend au sol ; les chamois proches lèvent la tête (easter egg gardé) | Usage | S / S |
| 11 | Lance-boules en pin | Boule à traînée violette ; éclat violet à l'impact | Tir | S / S |
| 12 | Igloo lanterne | Les fenêtres s'allument quand quelqu'un est dedans ; lueur violette sous la neige | Occupé, nuit | S / S |
| 13 | Tour de glace à toboggan (nouveau) | La glace s'illumine sur le passage | Glissade | (inclus) |
| 14 | Patinoire de poche (nouveau) | Disque de glace qui craquelle en apparaissant | Usage | (inclus) |
| 15 | Sièges en bois rétro | Petite lanterne sur chaque siège la nuit ; flocons qui tombent du siège à l'embarquement | Montée | S / S |
| 16 | Sièges rouges | Plaid écossais sur le siège ; quand deux amis montent ensemble, un petit cœur de neige s'élève | Montée à deux | S / S |
| 17 | Cabine à fresque | La fresque s'éclaire quand tu passes ; un **fanion de pisteur** flotte sur la cabine pendant ta montée (la priorité se voit) | Montée | S / S |
| 18 | Aura Tourbillon de flocons | Tourbillon autour des pieds, plus fort quand on marche vite | Marche | S / S |
| 19 | Aura Braise de chalet | Braises qui montent ; **halo orangé dans la tempête**, que les amis voient de loin (la « vue claire » devient un repère visible) | Tempête, arrêt | S / S |
| 20 | Motoneige à flammes | Flammes peintes ; **jet de flamme stylisé** au démarrage en trombe | Démarrage | S / S |
| 21 | Skis peints aurore | Trace d'aurore 60 s, visible de tous | Glisse | S / S |
| 22 | Impact bonhomme | La cible devient bonhomme ; son chapeau tombe et roule | Impact | S / S |
| 23 | Longue-vue en laiton | Reflet du soleil sur la lentille ; quand un visiteur légendaire arrive, **étoile au-dessus de lui pour toute la vallée** | Visiteur | S / S |
| 24 | Affiche publicitaire | L'affiche se déroule sur un mur ; pendant 15 min, des confettis violets montent au-dessus des guichets toutes les 30 s | Usage | S / S |
| 25 | Bâton sauteur | Onde de choc de neige à chaque rebond, petit nuage violet | Rebond | S / S |

Avec « Réduire les mouvements », la lueur reste allumée **sans pulser**, et les effets à l'usage sont réduits de moitié.

**Coût** : un système commun « signature Épique » (code M) et 21 réglages S. Total : environ **Art 6 j, code 5 j**.

---

## 6. Divins

### 6.1 Mon avis

Les 8 Divins ont les meilleures capacités du jeu (téléportation, vol, pont de lumière, ciel pour tout le serveur). Mais **ils portent tous le même nom et la même couleur**. Un joueur qui en tire un deuxième a l'impression d'avoir « encore l'aurore ». Un Divin doit donner le sentiment d'un **trésor unique**.

Ma proposition :
- **un élément par objet** ;
- **une signature divine commune**, pour qu'on reconnaisse la rareté au premier coup d'œil ;
- **une seule « aurore »** : le ciel, l'objet du serveur, qui garde ce nom.

Les identifiants ne changent pas (sauvegarde) : seuls les noms affichés, les matières et les effets changent.

### 6.2 Un thème par Divin

| id (inchangé) | Nouveau nom | Élément | Apparence | Effet waouh (toi / les autres) | Son propre |
|---|---|---|---|---|---|
| `PalAuroraSpirit` | Loup de glace éternelle | Glace | Loup au pelage de cristaux de givre, crinière qui scintille, yeux bleu glacier | Ses pas gèlent le sol en étoiles de givre ; il **hurle à la lune** quand tu te téléportes / les autres voient le loup et ses traces de givre | Hurlement long qui se termine en écho de glace |
| `SnowmobileAurora` | Motoneige « Feu bleu » | Feu bleu | Carrosserie nacrée, échappement et phares en flammes bleues froides | Flammes bleues qui lèchent la neige sans la faire fondre ; trace de feu bleu 3 s dans les montées / tout le serveur la reconnaît | Moteur qui gronde, puis souffle de flamme |
| `AuroraSpire` | Aiguille de cristal | Cristal | Grande aiguille de cristal prismatique, plus haute que le grand chalet | Elle **projette des arcs-en-ciel** sur la neige autour d'elle, qui tournent avec le soleil / on la voit de toute la vallée | Accord de cristal qui résonne |
| `GadgetAuroraWand` | Baguette des constellations | Étoiles | Baguette de métal sombre, pointe en étoile, poussière d'étoiles | Le pont de lumière devient une **passerelle d'étoiles reliées** comme une constellation / les autres peuvent l'emprunter | Égrènement de clochettes d'étoiles |
| `LauncherAurora` | Lance-comètes | Comète | Lance-boules d'argent et de cristal, réservoir lumineux | Chaque boule devient une **petite comète** avec une queue de lumière et éclate en poussière d'étoile / tout le monde voit les traînées | Sifflement de comète, puis éclat |
| `SkyAurora` | Aurore boréale (gardé) | Aurore | Lanterne qui libère l'aurore | Le ciel de tout le serveur se couvre d'aurore pendant 10 min (capacité inchangée, §4 de COFFRES_V7) | Nappe chorale douce qui monte |
| `FrameAurora` | Cadre « Soleil de minuit » | Lumière | Couronne de rayons or pâle et rose autour du nom | Ton nom brille comme un soleil bas, visible de toute la vallée ; un ami te rejoint en un instant (capacité inchangée) | Accord lumineux qui s'ouvre |
| `GearAuroraBoard` | Planche « Orage de neige » | Orage | Planche sombre veinée de lumière blanche | En vol, **petits éclairs blancs** autour de la planche et neige qui tourbillonne derrière (jamais de flash rapide, DEC-122) / les autres voient l'orage passer au-dessus d'eux | Tonnerre de neige, sourd et lointain |

### 6.3 Signature divine commune

On la reconnaît sur les 8 Divins, en plus de leur élément :
1. **Couleur qui coule** (DEC-149) : sur chaque Divin, une coulée de couleurs changeantes glisse sans arrêt sur une partie de l'objet.
   - C'est la pièce `_Aurora` existante, qui reste animée. L'« aurore qui coule » du créateur devient **la signature commune**, et l'élément de chaque objet s'y ajoute (givre, flamme bleue, prisme, étoiles…).
   - La coulée prend **les teintes de l'élément** : bleu glacier pour le loup, bleu flamme pour la motoneige, prisme pour la flèche (Q5).
   - Pour le **Divin posé** (Aiguille de cristal), DEC-150 point 2 s'applique : la coulée et les arcs-en-ciel s'ajoutent au cristal, sans recolorer toute la flèche.
2. **Étincelles multicolores** (DEC-097 point 8), dans le budget de l'Art Bible §55.3.
3. **Motif sonore commun** : un carillon de cristal de 3 notes, joué avant le son propre de l'objet.
4. **Liseré blanc nacré** sur l'icône d'inventaire.

Le son de révélation de chaque objet se construit de la même façon partout :
- la **base de la rareté**, qui existe déjà en provisoire ;
- puis un **son propre à l'objet**, d'environ 1 s.

### 6.4 Révélation spéciale et annonce au serveur

**Révélation dans l'arène**, environ 12 s, toujours passable (DEC-133) :
- 0 à 2 s : l'arène s'assombrit, la grotte de glace craque ;
- 2 à 5 s : une colonne de lumière nacrée monte du socle, et les cristaux de la grotte prennent la couleur de l'élément ;
- 5 à 9 s : l'objet apparaît en 3D, tourne lentement, et son élément l'entoure (givre, flamme bleue, prisme, étoiles…) ;
- 9 à 12 s : nom, rareté, « 1 chance sur N » (DEC-106) et boutons.

Pour les Mythiques, les Divins et les Limited, la séquence de geste R15 de DEC-116 se place entre 5 et 9 s. Elle respecte « Réduire les mouvements » et l'absence de flash rapide (DEC-122).

**Annonce au serveur** :
- un **bandeau en haut de l'écran** pour tous les joueurs du serveur, environ 6 s : « *Pseudo* a obtenu le Loup de glace éternelle (1 chance sur 1 600) » ;
- le **carillon divin**, à faible volume ;
- une **colonne de lumière** de 10 s au-dessus du joueur, dans le monde, visible de toute la vallée.

Les **Mythiques** ont seulement une ligne dans le chat du serveur. L'annonce **sur tous les serveurs** (MessagingService) est réservée aux Limited numérotés, et se décide à part (Q6).

---

## 7. Contraintes techniques

### 7.1 Ordre figé (pour le Lead)

- Les **27 rangs retirés** (5, 9, 11, 13, 16 à 26, 32, 35, 39, 42, 50, 54, 59, 60, 74, 80, 82, 84) restent dans `Order` et ne sont **jamais réutilisés**. Ils sortent de `Items`, donc des coffres, de la vitrine, de l'atelier et des éclats. Ils sont marqués « retirés », comme `SteveLegacy` le fait avec `retired = true`.
- Les **27 nouveaux** prennent les **rangs 125 à 151**, à la fin. Total : 151 places sur 256.
- **Un objet retiré déjà possédé reste possédé.** Il s'affiche dans la collection comme « Ancien », et ne sort plus jamais d'un coffre. C'est ma recommandation ; l'autre voie est la conversion en éclats (Q2). Les drapeaux Chests et ItemsV7 étant éteints, très peu de profils, voire aucun, devraient en avoir. **À vérifier par le Lead.**
- **Longueur des identifiants** : tous ont 16 caractères au plus. Le plus long est `TrailFrostBubble`, avec exactement 16.
- **Catégories** :
  - **Titre** et **Petit plaisir** n'ont plus d'objet de coffre : leurs pages d'album disparaissent ;
  - **Empreintes** est une catégorie nouvelle ;
  - l'album passe de 24 à **23 pages**, sous la limite de 30.
- **Nouveau type d'emplacement** : `PlayArea` (rangs 1 à 3), pour le fort, la cible, le toboggan et la balançoire.
- **Sauvegarde** : 27 bits de plus dans la collection, soit environ 5 caractères. Le pire cas de SaveV8 (DEC-147) est à refaire par le Lead. Le budget est de 24 576 octets (DEC-065).

### 7.2 Chances et économie

- **Les effectifs par rareté ne changent pas** (28 / 18 / 25 / 21 / 15 / 8). Par conséquent :
  - la chance d'un objet précis (COFFRES_V7 §3.2), la pitié (§3.3) et le temps de collection (§3.4 et §3.5) **restent identiques** ;
  - `EconomyShop.ItemsPerRarity` ne change pas.
- **Aucun nouvel effet sur l'argent, la recette, la renommée ni l'XP.** Le seul pouvoir déplacé est la balise pour les amis : elle passe du titre du gardien au lynx, sans rien toucher à l'argent.
- **Simulateurs lancés le 2026-12-11** sur l'état actuel, qui est aussi l'état cible pour les chances, puisque les effectifs sont identiques (`py -3 -I -X utf8 tools/validation/<script>.py`) :
  - `economy_chest_v7_sim.py` → **TOUS LES CONTRÔLES PASSENT (28/28)** ;
  - `economy_chest_launch_sim.py` → **TOUS LES CONTRÔLES PASSENT (20/20)** (dont K1 : `ItemsPerRarity` = simulateur) ;
  - `economy_shop_v2_sim.py` → **56/57, ÉCHEC K1** (« 5 écarts » avec `Config/EconomyShop`). **Cet échec existait déjà**, avant cette proposition : ce simulateur v6 est remplacé par les deux précédents, et son contrôle K1 compare encore les valeurs v6. Je le signale sans le modifier : il faudra le retirer ou l'aligner (sans affaiblir le contrôle), dans un lot séparé.
- **Si le créateur change un effectif** (par exemple plus de Communs), il faut relancer `economy_chest_v7_sim.py` et `economy_chest_launch_sim.py` avec les nouveaux nombres avant tout code, et notamment le contrôle « tout en un an » du joueur régulier.

### 7.3 Budgets PS5 et mobile

| Rareté | Triangles visés par objet | Particules | Mouvement | Lumière |
|---|---|---|---|---|
| Commun | ≤ 2 000, viser < 600 (Art Bible §23, décor) | Seulement à l'usage : ≤ 15, ≤ 1,5 s (Q3) | Seulement à l'usage | Neon, aucune PointLight |
| Rare | ≤ 2 000 | **Léger éclat** (DEC-149) : 1 émetteur, ≤ 1 particule/s ; à l'usage : ≤ 15 | Seulement à l'usage | Neon |
| Épique | ≤ 3 000 ; tour de glace ≤ 5 000 | À l'usage : ≤ 20 ; 8 effets actifs au plus dans la vue, < 60 studs | **Lueur qui pulse** (DEC-149) | Neon violet, sur une partie de l'objet |
| Légendaire | ≤ 5 000 ; fontaine et tyrolienne ≤ 8 000 | **Étincelles dorées** `Glint` (§55.3, 6 émetteurs au plus dans la vue) + effets à l'usage | Script client commun (≤ 10 Hz, arrêt à 120 studs) | Neon |
| Mythique | ≤ 6 000 | **Braises et traînée** (DEC-149) : ≤ 20 particules, 4 objets actifs au plus | Idem | Neon |
| Divine | ≤ 8 000 | Étincelles + élément ; 1 Divin actif au plus en plein effet dans la vue | **Couleur qui coule** sans arrêt (1 pièce animée) | Neon |

Autres règles :
- **Compagnons** : 2 à 5 MeshParts au plus. Les autres joueurs voient les compagnons des joueurs à moins de 150 studs (au-delà, ils sont masqués).
- **Qualité graphique < 4** (téléphone d'entrée de gamme) : pas de particules de signature, seulement la lueur et le modèle.
- **Réduire les mouvements** : les pulsations, la couleur qui coule et les traînées s'arrêtent ou ralentissent ; les lueurs restent (DEC-149).
- **Test de performance du gel** (DEC-107) : 6 stations pleines, 60 images/s sur PS5 et 30 sur téléphone d'entrée de gamme. À refaire par QA avec les nouveaux objets posés.

### 7.4 Galerie des trouvailles (DEC-150 point 4)

La galerie est prévue **à la sortie** : des socles où les objets gagnés s'exposent **en vraie taille, avec les effets de leur rareté**. Elle compte 6 socles au départ, puis davantage en avançant, et elle se visite.

Les objets posés s'y exposent tels quels. Pour les objets portés, voici comment chaque type se montre sur un socle :

| Type d'objet | Sur le socle | Charge (une fois par type) |
|---|---|---|
| Compagnon (lièvre, mésange, lynx, loup…) | L'animal **assis sur le socle**, avec son animation de repos et ses réactions quand un joueur s'approche ; la mésange se pose sur un petit perchoir | Code S (réemploi des animations) |
| Glisse (bouée, snowkite, skis de glace, motoneige) | Sur un **support incliné** qui tourne lentement ; l'aile du snowkite flotte au-dessus du socle | Art S, code S |
| Traînée, gerbe, aura (bulles givrées…) | Un **petit tourbillon de neige** sur le socle joue l'effet en boucle, toutes les 4 s | Code S |
| Émote (ange de neige, glissade, jongleur, feu de camp…) | Une **statuette de glace** (silhouette R15 neutre, sans visage de joueur) qui rejoue l'émote quand on approche | Art S (statuette), code S |
| Empreintes (sabots, cœurs) | Une **dalle de neige** où les empreintes apparaissent une à une, en boucle | Code S |
| Gadget, gear, potion (boule géante, patinoire, lance-comètes…) | L'objet tenu par une **main de bois** sculptée, avec son effet d'usage joué quand on approche | Art S, code S |
| Habillage d'installation (sièges, cabine, dameuse) | Une **maquette** de l'installation habillée (siège seul, cabine seule) | Art M |
| Cadre de nom | Une **plaque gravée** au nom du joueur, avec le cadre animé autour | Code S |
| Ciel (aurore boréale) | Une **boule de verre** où l'aurore tourne en petit | Art S |

- Les effets sur les socles suivent la même échelle et le même budget (§7.3). Une galerie pleine compte dans la limite de 6 objets scintillants dans la vue.
- Tous les nouveaux objets de cette proposition trouvent leur présentation dans ce tableau : aucun n'a besoin d'un cas à part.

---

## 8. Chiffrage et découpage

### 8.1 Charge (estimation d'agent, non mesurée)

| Bloc | Art (j) | Code (j) | Son (j) |
|---|---|---|---|
| 15 Communs nouveaux | 16,5 | 12,5 | inclus ci-dessous |
| 4 Rares nouveaux | 4 | 4 | |
| 4 Épiques nouveaux | 6,5 | 6 | |
| 4 Légendaires nouveaux | 6,5 | 5,5 | |
| Petits plus des Communs et Rares gardés | 4 | 4 | |
| Effets des 25 Épiques (§5) | 6 | 5 | |
| Divins : 8 thèmes, signature, révélation, annonce | 15 | 3 | |
| Objets en 3D dans l'arène (système commun) | – | 1,5 | |
| 27 icônes d'inventaire neuves | 1,5 | – | |
| Présentation en galerie par type d'objet (§7.4 ; la galerie elle-même est un chantier à part) | 3 | 3 | |
| Échelle DEC-149 sur les objets gardés (léger éclat des 14 Rares, braises et traînée des 15 Mythiques) | 4 | 2 | |
| Sons propres : 142 sons courts (115 objets de coffre et 27 nouveaux), à créer, aucune copie | – | 0,5 (branchement) | 5 |
| **Total** | **≈ 67** | **≈ 47** | **≈ 5** |

Les **animations R15** de 4 émotes communes et du feu de camp sont comprises dans l'Art. Elles passent par la chaîne Blender (DEC-115) et leur publication sur le compte du créateur est une **action manuelle** (DEC-025).

### 8.2 Découpage proposé (Q7)

- **Lot A, avant la sortie du 16/01, environ 25 jours d'Art et 20 jours de code.** C'est ce que le joueur voit le plus souvent : 80 à 90 % des tirages du coffre en pin sont Communs ou Rares.
  - Les 15 Communs et les 4 Rares (retraits et remplaçants ensemble) ;
  - les petits plus des objets gardés ;
  - les objets en 3D dans l'arène ;
  - l'annonce divine (bandeau et colonne de lumière) ;
  - les sons de rareté, plus les sons propres des Communs et des Rares.
- **Lot B, à la 1re mise à jour.**
  - Les 4 Épiques et les 4 Légendaires (on retire et on remplace en même temps : les effectifs restent justes à chaque lot) ;
  - les effets des 25 Épiques ;
  - les 8 thèmes divins et leur révélation ;
  - les sons propres des Épiques et des raretés au-dessus.

Ce découpage tient compte du temps disponible avec un seul agent Art permanent (DEC-088). Un objet n'est retiré que **dans le même lot** que son remplaçant.

---

## 9. Les 10 remplacements les plus forts

1. **Tyrolienne des sommets** (Légendaire) : on se lance dans le vide au-dessus de sa station, avec ses amis.
2. **Fontaine gelée** (Légendaire) : elle dégèle en arc-en-ciel quand on approche, puis regèle.
3. **Snowkite** (Épique) : une aile violette qu'on voit de toute la vallée.
4. **Tour de glace à toboggan** (Épique) : la glace s'illumine sous celui qui glisse.
5. **Bouée des neiges** (Rare) : on dévale en tournant sur soi-même.
6. **Boule de neige géante** (Rare) : on la roule à plusieurs, puis elle s'écrase en « PLOF » géant.
7. **Ange de neige** (Commun) : une empreinte qui reste, et les amis font la leur à côté.
8. **Glissade à plat ventre** (Commun) : drôle, et on a envie de la refaire.
9. **Mésange sur l'épaule** (Commun) : un compagnon qu'on voit sur soi, qui s'envole quand on saute.
10. **Cible de boules de neige** et **fort de neige** (Communs) : la première bataille de boules de neige entre amis, dès le premier coffre.

---

## 10. Critères d'acceptation (quand la proposition sera validée)

- [ ] `Catalog.Items` compte exactement 28 / 18 / 25 / 21 / 15 / 8 objets ; aucun rang retiré n'y figure ; `ItemsPerRarity` est inchangé (contrôle K1 de `economy_chest_launch_sim.py` vert).
- [ ] Les 27 rangs retirés sont toujours dans `Order`, à leur place ; les 27 nouveaux sont aux rangs 125 à 151 ; aucun identifiant n'a plus de 16 caractères (LiveChecks.Catalog).
- [ ] Un profil de test qui possède un objet retiré le garde après migration ; il ne le tire plus jamais (1 000 000 de tirages simulés sans aucun rang retiré).
- [ ] Chaque objet de coffre a un modèle 3D montré dans l'arène, une icône d'inventaire et un son propre (liste de contrôle QA, 115 lignes).
- [ ] Un deuxième joueur, sur le même serveur, voit le compagnon, la glisse, la traînée, l'empreinte et l'objet posé d'un autre joueur (test à 2 clients dans Studio).
- [ ] Chaque Épique montre l'effet du §5 ; aucun Commun ni Rare n'a de particule permanente (contrôle automatique sur les modèles posés).
- [ ] Un tirage Divin affiche le bandeau à tous les joueurs du serveur en moins de 1 s et la colonne de lumière 10 s ; tout se passe avec « Réduire les mouvements » activé, sans flash rapide.
- [ ] Aucun nouvel objet ne change le solde, la recette, la renommée ni l'XP (test : 10 min avec et sans chaque objet, recettes identiques à ±0 centime hors pourboires existants).
- [ ] Performance : 6 stations pleines avec les nouveaux objets posés, 60 images/s sur PS5 et 30 sur téléphone d'entrée de gamme (QA).

---

## 11. Questions pour le créateur

1. **Q1. Les retraits** : es-tu d'accord pour retirer les 27 objets ? Certains ont été validés ou modélisés : luge rouge, famille de bonshommes, igloo forgé, grand sapin lanterne, skis ivoire et or, cor doré, comète dorée.
2. **Q2. Objets retirés déjà possédés** : on les garde comme « Ancien » (recommandé), ou on les convertit en éclats ?
3. **Q3. Commun** : DEC-149 ne donne aucun effet au Commun. Autorises-tu une **réaction courte au moment de l'usage** (s'asseoir, glisser, la cible qui tourne, les mésanges qui viennent), sans aucun effet permanent ?
4. **Q4. Épiques** : la lueur qui pulse (DEC-149) plus un effet au moment de l'action, comme dans le tableau du §5 : d'accord pour les 25 effets ?
5. **Q5. Divins** : valides-tu les 8 thèmes (glace, feu bleu, cristal, étoiles, comète, aurore, soleil de minuit, orage de neige) ? Les identifiants ne changent pas.
   - L'« aurore qui coule » de DEC-149 devient la signature commune, **teintée par l'élément** de chaque objet. Ou préfères-tu les vraies couleurs de l'aurore (vert et violet) sur les 8 ?
   - DEC-150 dit « **au-dessus** de Légendaire » pour les lueurs des objets posés. Je comprends Mythique et Divin, le Légendaire posé gardant ses étincelles dorées (DEC-149). C'est bien ça ?
6. **Q6. Annonce** : Divin = bandeau et colonne de lumière sur le serveur, Mythique = ligne de chat : d'accord ? Faut-il aussi une annonce sur **tous les serveurs** pour les Limited numérotés ?
7. **Q7. Calendrier** : lot A avant le 16/01 (Communs, Rares, 3D dans l'arène, annonce divine) et lot B à la 1re mise à jour : d'accord ?
8. **Q8. Place dans la station** : d'accord pour un nouveau type d'emplacement « aire de jeux » (fort, cible, toboggan, balançoire) et 2 places Monument de plus (fontaine, tyrolienne) ? La fontaine gelée était « reportée à plus tard » (DEC-100).
9. **Q9. Mésange sur l'épaule** : on la compte bien comme un compagnon, et non comme un vêtement ?
10. **Q10. Sons** : chaque objet a sa signature d'environ 1 s, ajoutée au son de sa rareté. Ce sont 142 sons originaux à créer (aucune copie), et leur envoi sur Roblox est une action manuelle de ta part. D'accord ?

---

## 12. Sources de la recherche (consultées le 2026-12-11)

- [Twinfinite, Rainbow pets dans Pet Simulator 99](https://twinfinite.net/guides/rainbow-pets-pet-simulator-99/)
- [Pocket Gamer, Huge pets dans Pet Simulator 99](https://pocketgamer.com/roblox/pet-simulator-99-huge-pets/)
- [BIG Games, notes de mise à jour 60 de Pet Simulator 99](https://biggames.io/post/pet-simulator-99-update-60) et [mise à jour 79](https://biggames.io/post/pet-simulator-99-update-79)
- [Adopt Me, FAQ Neon (Uplift Games)](https://upliftgames.helpshift.com/hc/en/3-adopt-me/faq/41-neon-faq) et [Neon et Mega Neon expliqués](https://www.adoptmevalues.app/blog/neon-and-mega-neon-pets-explained)
- [Gamezebo, animaux de Grow a Garden (capacités, raretés)](https://www.gamezebo.com/walkthroughs/grow-a-garden-pets/)
- [Beebom, événements météo de Grow a Garden](https://beebom.com/grow-a-garden-weather-events)
- [Bloxodes, abeilles « gifted » de Bee Swarm Simulator](https://bloxodes.com/articles/bee-swarm-simulator-gifted-bees)
- [Allthings.how, mutations de Fisch (Shiny, Sparkling)](https://allthings.how/fisch-mutations-explained-every-multiplier-and-how-to-trigger-them/)
- [Forum Pixeltail, réactions des compagnons (proposition de joueurs)](https://forums.pixeltailgames.com/t/following-pet-improvements/49007)
- [Roblox, Winter Spotlight 2024](https://about.roblox.com/newsroom/2024/12/roblox-winter-spotlight)

Pour Blox Fruits, la recherche n'a rien donné d'utilisable sur les annonces ni sur les effets vus par les autres. Je n'en tire rien.
