# Maquette — Ouverture d'un coffre par la bande (2026-12-10)

Statut : **généré** (image de maquette, aucun code de jeu modifié). À montrer au créateur avant de coder.
Décisions : DEC-129 §4-6 (tout dans l'interface, carte actuelle refusée), DEC-130 §1 (la bande, très soignée), DEC-076 (Carnet d'Émile). Règle non négociable de l'audit (§ coffres) et ECONOMIE_BOUTIQUE_V2 §2.8 : **aucun faux « presque gagné »**.
Image : `ouverture-coffre-bande-2026-12-10.png` (1920 × 1080, 4 vignettes ; chaque vignette est un écran 1080p réduit). Source : `ouverture-coffre-bande-2026-12-10.html`, rendu par Edge headless :
`msedge --headless=new --hide-scrollbars --allow-file-access-from-files --user-data-dir=<dossier temporaire> --window-size=1920,1080 --screenshot=<png> file:///<html>`.
Inspiration générale « caisses » (bande horizontale, repère central) ; rien n'est repris d'un autre jeu : cuir surpiqué, papier crème, repère de laiton, socles de rareté, sons de bois et pictos propres au jeu.

## Ce qui change par rapport à la carte refusée
- **Plus de coffre sorti de la neige** : tout se passe à l'écran, même pour un seul coffre (le monde reste visible, flouté et assombri ; le HUD s'efface).
- **Chaque carte montre la vraie image de l'objet** (plus de paquet cadeau générique), cadre et **socle** de la couleur de rareté, lueur derrière l'objet.
- **Ni mot « Commun » ni losanges sur les cartes.** La rareté se lit par la couleur **et** par le motif du socle (accessibilité, daltonisme) : Commun uni, Rare hachures, Épique pois clairs, Légendaire filet d'or, Mythique braises, Divin nacre arc-en-ciel.
- Le nom (« Igloo aux lanternes ») n'apparaît **qu'à l'arrêt**, écrit à la main ; la rareté est un mot discret à côté (« Épique · Nouveau ! »), pas un bandeau.
- Autocollants présentés **découpés** (bord blanc, légère inclinaison) ; chaque catégorie aura sa présentation (voir « Images »).

## Chorégraphie (1 coffre, réglage normal)
| Temps | Image | Son | Manette |
|---|---|---|---|
| 0 → 0,35 s | le HUD s'efface (0,25 s), voile sombre, plaque « Coffre alpin » et bande de cuir se déroulent depuis le centre (largeur 0 → 1, sortie douce) ; les cartes arrivent déjà en mouvement | « fwip » de cuir, petit claquement de laiton | — |
| 0,35 → 1,2 s | vitesse de pointe ≈ 28 cartes/s, traînées sur les cartes, lignes de vitesse | crécelle de bois en boucle (au-dessus de 20 cartes/s), un tic sur deux en plus | grondement doux continu |
| 1,2 → 4,6 s | ralentissement continu, courbe **quartique** : position = D · (1 − (1 − u)⁴), vitesse = v₀ · (1 − u)³ ; à 2,2 s ≈ 10 cartes/s, à 3,6 s ≈ 0,7 carte/s ; la carte sous le repère grossit de 6 %, les autres baissent un peu ; le voile se resserre en vignette | **un tic de bois par carte** qui passe sous le repère (son `ChestTick`, hauteur ± 3 % au hasard, 30/s au plus) ; les tics s'espacent, les 3 derniers plus forts et plus graves | une petite impulsion par tic quand il passe moins de 6 cartes/s |
| 4,6 s | **arrêt net au milieu de la carte gagnée** (± 18 % de sa largeur), aucun rebond, aucun recul | « clac » de laiton | coup sec |
| 4,6 → 5,1 s | la carte sort de la bande et grossit ×1,75 (léger dépassement 1,8 → 1,75), les autres se ternissent ; rayon vertical et éventail de rayons de la couleur de rareté ; gerbe d'étincelles | son de la rareté (`RarityReveal`, version courte) | dès Épique : vibration de la rareté |
| 5,1 → 5,8 s | le nom s'écrit à la main (0,4 s), « Nouveau ! » se tamponne ; doublon : « +1 ★ · +25 éclats » | grattement de plume, tampon | — |
| ✕ ou 2,5 s après | **résumé** (vignette d) : la carte glisse à gauche (0,35 s), la page du carnet arrive de droite (0,3 s), boutons actifs après 0,4 s | froissement de page | — |

**Montée de rareté (honnête)** : pendant le ralentissement, la lueur du repère et du fil de la surpiqûre change de couleur, en partant d'au plus 3 crans sous le résultat (jamais sous la rareté la plus basse du coffre), et **monte d'un cran à la fois** ; elle ne dépasse jamais la vraie rareté et finit dessus à l'arrêt (même règle que la lumière du couvercle, déjà testée dans `ChestOpeningRules`). Chaque montée : petit « ding » plus aigu.

**Honnêteté (aucun « presque gagné »)** : toutes les cartes de remplissage suivent les vraies chances du coffre ; aucune carte rare n'est placée exprès à côté de la gagnée ; l'arrêt se fait au milieu d'une carte, jamais au bord ; **les tics sont identiques quelle que soit la carte qui passe** (aucun son spécial quand une Légendaire défile). Le suspense vient du ralentissement et de la montée de couleur, pas d'un faux arrêt sur la voisine : la demande « presque arrêt sur la carte voisine » est donc **remplacée** par « la carte gagnée glisse lentement sous le repère » (vignette b). Chances visibles sous la bande (pastilles et pourcentages, △ pour le détail).

## Couleurs des 7 raretés (Config/Rarities)
| Rareté | Couleur | Socle (motif) | Effet à l'arrêt |
|---|---|---|---|
| Commun | vert `#60BA60` | uni | petite lueur, 8 étincelles |
| Rare | bleu `#4682DC` | hachures | rayon court, 14 étincelles |
| Épique | violet `#9650C8` | pois clairs | rayon complet, éventail, 30 étincelles, vibration |
| Légendaire | or `#E2B03C` | filet d'or double | + pluie d'or, titre crié « LÉGENDAIRE ! », l'objet flotte et tourne |
| Mythique | rouge `#DC323C` | braises | voir ci-dessous |
| Divin | or nacré arc-en-ciel (base `#F0C85A`) | nacre arc-en-ciel | voir ci-dessous |
| Limitée | noir caméléon `#141418` | reflets changeants | jamais en coffre aujourd'hui (`ChestLimitedIds` vide) |

À trancher : Commun (vert) et Mythique (rouge) se confondent pour un daltonien rouge-vert : le motif du socle est **toujours** affiché, et le mode daltonien ajoute le mot de rareté sous chaque carte arrêtée. Légendaire et Divin sont tous deux dorés : proposer un Divin plus blanc nacré.

## Objet très rare (Mythique, Divin)
- **Plus long** : ralentissement de 3,4 s → 4,6 s (Mythique) ou 5,4 s (Divin) ; la montée de couleur a plus de crans.
- **Le fond s'assombrit** presque au noir (voile 0,95) dans la dernière seconde ; les cartes voisines s'éteignent ; seul le repère brille.
- **Battement de cœur** (deux coups, son + vibration, coupé par le réglage Vibrations) pendant les 1,5 dernières secondes, puis silence de 0,3 s avant le « clac ».
- À l'arrêt : éclair doux (pas de flash stroboscopique), titre crié (« MYTHIQUE ! », « DIVIN ! », déjà dans `Strings.Rarity.Shout`), braises qui montent (Mythique) ou rayon arc-en-ciel et poussière d'or (Divin), couche de son finale (`RevealMythic`, `RevealDivine`), révélation complète de `RarityReveal` (8 s pour Divin, passable).
- Versions givrée et diamant givré : l'effet `FrostScreen` existant se joue après l'arrêt.

## Réglages et plateformes
- **Réduire les mouvements** : aucun défilement ; la bande apparaît arrêtée sur l'objet (fondu 0,3 s), rayon fixe, ni éclair ni secousse. **Ouverture rapide** et Cinématiques courtes : bande de 2,0 s. **Effets visuels** bas : 8 étincelles au plus, pas d'éventail.
- **Manette PS5 d'abord** : « Passer » sélectionné pendant la bande (✕ ou ○ passent directement à l'arrêt, sans couper la révélation) ; résumé : « Ouvrir encore » sélectionné (✕), □ Poser / Équiper, ○ Plus tard. Pictos par `GetImageForKeyCode`. Clavier : Espace, Retour arrière ; souris et tactile : boutons (≥ 44 px).
- « Ouvrir encore » n'existe que s'il reste des coffres **en réserve** ; jamais un achat sur cet écran.
- Plusieurs coffres : les bandes empilées existantes (`ChestStrips`) reprennent les mêmes cartes, socles et sons.
- Textes : ~30 % de marge pour la traduction, noms d'objets ≤ 28 caractères sur une ligne de 52 px.
- Performance PS5 : 9 cartes visibles au plus, cadres réutilisés (déjà le cas dans `ChestStrips`), une seule position écrite par image, étincelles en `ImageLabel` recyclées (40 au plus).

## Images des objets
- **Existe** : 59 icônes « Carnet » 512 × 512 (`assets/icons/carnet/`, ids dans `docs/reports/icones-carnet-ids-2026-12-10.txt`) : bâtiments, décor, véhicules, Marcel. Elles servent de **remplaçants** dans la maquette (banc, lampadaire, lanterne, bonhomme, luges, sapins, igloo, arche, râtelier, dameuse pour l'autocollant).
- **Manque** : une image pour chacun des **≈ 115 objets de coffre** du catalogue v7 (+ 3 secrets, + 4 Limited), aucun n'a la sienne. À demander à l'Art (même moteur `tools/blender/render_carnet_icons.py`, 512 × 512, fond transparent, sans texte), par catégorie : Décor et Façades (≈ 32), Monuments (≈ 9), Compagnons (≈ 8, portrait de face), Glisse et skins de skis (≈ 10), Effets, Auras et Impacts (≈ 20, trace ou halo sur fond neutre), Danses et gestes (≈ 9, silhouette en pose), Skins de télésiège / téléski / panneaux (≈ 5), Autocollants (4, découpés), Cadres (3), Équipement (1). Les **Titres** (≈ 4) n'ont pas besoin d'image : plaque gravée dessinée par l'interface.
- Branchement : le Lead fournit `{ [rareté] = { ids } }` par `ChestStrips.SetPool` et l'image de l'objet gagné dans le résultat ; l'interface garde une pastille de couleur tant qu'une image manque.

## Estimation pour coder (ui-ux, puis relecture Lead)
| Tâche | Heures |
|---|---|
| Retirer le coffre du monde dans `ChestOpening` (garder orchestration, règles et tests) | 2 |
| Nouvelle carte (image, cadre, socle à motif, lueur, présentation par catégorie) dans `ChestStrips` | 3 |
| Bande seule pour 1 coffre : déroulé, courbe quartique, montée de couleur du repère | 3 |
| Arrêt et révélation (grossissement, rayon, éventail, étincelles recyclées), variantes Mythique et Divin | 4 |
| Résumé 1 coffre (page du carnet, boutons, navigation manette, Ouvrir encore) | 2,5 |
| Sons (crécelle, tics, clac, plume, tampon, battement) et vibrations, réglages (réduire les mouvements, rapide, effets) | 2 |
| Règles pures + tests unitaires (courbe, arrêt au milieu, montée honnête, durées par rareté) | 2 |
| `stylua`, `rojo build`, mesures en Play, corrections | 2,5 |
| **Total** | **≈ 21 h** (hors images de l'Art et sons définitifs) |
