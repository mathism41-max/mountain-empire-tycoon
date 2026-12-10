# Art Bible — Mountain Empire Tycoon

Propriétaire : art-blender-artist (D5) · Relecteur : Studio Director · Dernière mise à jour : 2026-12-09 (§55 échelle de prestige des raretés, DEC-097 ; §56 objets Légendaires ; §54 objets Épiques du catalogue ; §53 chiens de traîneau du refuge ; §50 à §52 skis de Steve, chalets 2 et 3, objets Rare ; §49 kit de la forêt et des rochers, lot I ; §48 kit du télésiège, lot H ; §46 kit des récompenses, lot K ; §47 traitement visuel des 7 raretés, proposition, DEC-091 ; §38 kit étals et vitrines, §39 kit intérieurs, DEC-088 ; §35 kit village n° 1, grille commune des kits, DEC-084 ; §15 interface « Carnet de Steve », DEC-076 ; §32 palier 1 « blocs » en couleurs bois, DEC-077, références série 5 ; §28.3 file d'attente du portique, DEC-078) · Précédente : 2026-12-07 (§32 trois versions par objet, lot V1, DEC-056 ; §29 plaques d'achat, guidage et tenues, proposition ; §27.5 rendu lointain ; `RockFar` #4E596B validé, DEC-046) · Statut : **v0.3 — phase 3 : horizon, montagne, lumière et pistes** (v0.2 : charte du kit, direction artistique validée par le propriétaire, DEC-021 ; v0.1 : exigences tirées des planches). Les sections 20 à 28 complètent les sections 1 à 19 sans les remplacer. Les 15 idées du §26 sont toutes retenues (DEC-022) ; leur ordre de production est au §26 bis. Les valeurs de lumière et de terrain du §27 sont des **valeurs de départ, non testées en jeu**.

> Les planches de `assets/references/moodboard-2026-12-06/` sont une **référence de direction artistique**, pas une spécification technique. On n'en reproduit aucune image : on en tire des règles, puis on crée des assets 3D originaux (Blender + Roblox Studio) optimisés pour Roblox. Aucune planche n'est intégrée dans le jeu.

## 0. Planches de référence

| Fichier | Contenu principal |
|---|---|
| planche-01-vue-ensemble.png | Vue d'ensemble, village, ski, remontées, hôtel, HUD de gestion, mode construction, ambiance de nuit, expérience joueur |
| planche-02-catalogue-elements.png | Catalogue : bâtiments, remontées, pistes par couleur, éléments de piste, véhicules, personnages, événements, découvertes, effets météo |
| planche-03-direction-artistique.png | Styles architecturaux, paysages, snowpark, UI, économie, systèmes signature, choix de spécialisation |
| planche-04-13-sections.png | 13 sections numérotées : du bâtiment au multijoueur, avec poste de secours, parking, lodge, spa, musée, cabane secrète |
| planche-05-references-completes.png | 16 sections : intérieurs, équipements, carte, réputation, saisons/heures, objets de décor, concepts artistiques |

## 1. Identité visuelle globale
- **Réaliste stylisé premium** : formes réalistes et proportions crédibles, mais matières lisibles, contrastes francs et couleurs légèrement saturées. Pas de photoréalisme bruité, pas de style « low poly plat ».
- **Contraste signature** : neige froide et bleutée ↔ lumière chaude des fenêtres, des lampadaires et du bois. Chaque vue doit contenir ce duo chaud/froid.
- **Lisibilité de loin** : silhouettes nettes des bâtiments et des remontées sur fond de neige ; les pistes de couleur se lisent depuis le village.
- **Personnages Roblox** : les planches montrent des avatars Roblox à proportions classiques dans un décor détaillé. Règle : le décor est plus détaillé que les personnages, mais l'échelle des portes, des sièges et du mobilier est calée sur l'avatar Roblox (≈ 5 studs), jamais sur une échelle humaine réelle.

## 2. Palette (valeurs de départ, estimées à l'œil sur les planches, à affiner par l'Art Director)

| Rôle | Couleur | Usage |
|---|---|---|
| Neige au soleil | #F4F7FB | Sol, toits |
| Neige à l'ombre | #C9D6EA | Ombres, pentes nord |
| Ciel de jour | #6E9BDA → #CFE0F5 | Dégradé `Sky`/`Atmosphere` |
| Bleu nuit | #1B2A4E | Ciel nocturne, fond d'UI |
| Bois de chalet | #6B4528 / #8A5A34 | Façades, balcons |
| Pierre de soubassement | #8C8C88 | Rez-de-chaussée, cheminées |
| Lumière chaude | #FFB65C | Fenêtres, lampadaires, guirlandes |
| Sapins | #1F3B2D | Forêts |
| Rouge signalétique | #C8282E | Cabines, filets, secours |
| Couleurs de pistes | Vert #2FA84F · Bleu #2F6FD6 · Rouge #D63A3A · Noir #1A1A1A | Balisage, carte, UI |

## 3. Architecture et bâtiments
Référence : planches 01 « Infrastructures », 02/03/04 « Architecture & Bâtiments », 05 §2.
- Typologie à couvrir : chalet, hôtel (standard et luxe / lodge), restaurant, magasin de location, gare de remontée, école de ski, poste de secours, parking, spa, boutique.
- Style alpin cohérent : **soubassement en pierre**, étages en **bois sombre**, **toits à deux pans à forte pente** chargés de neige, **balcons en bois ouvragés**, grandes baies vitrées éclairées, cheminées en pierre.
- Plusieurs **styles architecturaux** (planche 03) : traditionnel, chalet de luxe, moderne bois/verre. Un même secteur garde un seul style dominant.
- Hôtel de luxe : volume plus haut (4–5 niveaux), terrasses, piscine extérieure chauffée avec vapeur (planche 01).
- Les bâtiments sont des **kits modulaires** (murs, toits, balcons, fenêtres) réutilisés, pour la variété et la performance.
- Enseignes : texte et logos **originaux** au jeu, aucune marque réelle.

## 4. Remontées mécaniques
Référence : planches 01, 02, 03, 04 §2, 05 §3.
- Quatre types : téléski, télésiège, télécabine, téléphérique. Silhouettes distinctes et reconnaissables de loin.
- Pylônes **gris acier**, cabines **rouges** à vitrages sombres (accent de couleur du domaine), gares avec charpente et toit enneigé.
- Câbles fins et continus, pylônes réguliers alignés sur la pente.
- Contraintes Roblox : cabines et sièges en un seul mesh chacun, réutilisés ; animation côté client ; pas de physique sur les câbles.

## 5. Pistes, éléments de piste et snowpark
Référence : planches 02 « Pistes & Environnement », « Éléments de piste », 03, 04 §3, 05 §4.
- Pistes damées plus claires et lisses que la neige vierge, **bordées de balises de la couleur de la piste**. Lecture claire vert/bleu/rouge/noir, cohérente avec la légende de la carte et de l'UI.
- Éléments : portiques de départ, filets de protection rouges, panneaux de signalisation, kickers, rails et modules du snowpark.
- Snowpark : modules blancs/gris aux arêtes nettes, lisibles en vue de dessus.

## 6. Environnement et paysages
Référence : planches 02/03 « Environnements & Paysages », 05 §1.
- Biomes : sommets rocheux enneigés, forêts de sapins denses, vallées, lacs gelés ou alpins, zones de pistes.
- Étagement réaliste : village en fond de vallée, forêt dense, limite des arbres, alpage, crêtes (voir skill `alpine-environment-design`).
- Profondeur : chaînes de montagnes en arrière-plan avec perspective atmosphérique bleutée.
- Arrière-plans lointains en meshes simples ou en skybox ; le terrain jouable en Roblox Terrain.

## 7. Village, commerces et services
Référence : planche 01 « Village & Ambiance », 02 « Activités & Services », 03 « Activités & Commerces », 04 §7, 05 §8.
- Rue piétonne pavée et enneigée, terrasses de restaurant avec tables en bois, sapin décoré, guirlandes lumineuses.
- Façades commerciales identifiables par leur **vitrine** et leur **enseigne** (location : skis exposés ; restaurant : terrasse ; boutique : vitrine éclairée).

## 8. Intérieurs
Référence : planche 03 « Activités & Commerces », 04 §7, 05 §5, musée 04 §11.
- Bois chaud, cheminée en pierre, fauteuils en cuir, éclairage tamisé ambre.
- Intérieurs simplifiés et chargés seulement à proximité (streaming) ; musée de la station : vitrines, trophées, cadres d'archives, cordons rouges.

## 9. Personnages et visiteurs
Référence : planches 02, 03, 04 §4, 05 §6.
- Avatars Roblox en tenue de ski : casque, masque, veste colorée, pantalon de ski.
- Archétypes lisibles par la silhouette et la couleur : skieurs, familles (avec enfants), touristes (valise), moniteurs, experts, personnel en **rouge avec croix blanche** pour le secours.
- Les tenues sont des créations originales (pas de reproduction de marques).

## 10. Véhicules et équipements
Référence : planches 02, 03, 04, 05 §7.
- Dameuse rouge (chenilles, lame avant, fraise arrière), motoneige, quad, engin de service.
- Équipements : skis, snowboard, bâtons, casque, masque, chaussures (pour location, boutique et récompenses).

## 11. Objets et décoration
Référence : planche 05 §14.
- Kit de décor : sapins (plusieurs tailles), bancs, lampadaires, bacs à fleurs enneigés, bannières, bonhomme de neige, mini-cabines décoratives.
- Tous ces objets sont plaçables en mode construction et servent à la personnalisation.

## 12. Ambiance, lumière, météo et heures
Référence : planche 02 « Ambiance & Effets », 04 §8, 05 §13.
- États à prévoir : ensoleillé, neige, tempête, nuit (avec aurore boréale rare), lever/coucher de soleil.
- Nuit : fenêtres et lampadaires allumés, ciel bleu nuit, étoiles.
- Effets : chute de neige en particules légères, poudreuse soulevée par les skis, vapeur de la piscine.
- **Hiver permanent** : les planches montrent des « saisons » ; on les interprète comme des **variations d'ambiance et d'heure dans l'hiver** (voir question ouverte 1).

## 13. Événements dynamiques
Référence : planches 01, 02, 04 §9, 05 §11.
- Festival d'hiver (arche, feux d'artifice, sapin géant), compétition de ski (podium, trophée), ski nocturne, tempête de neige.
- Les décors d'événement sont des kits temporaires ajoutés au monde, puis retirés.

## 14. Découvertes cachées et exploration
Référence : planches 02, 04 §12, 05 §10.
- Cabane secrète éclairée, panneaux de bois, tour d'observation, indices visuels subtils (lueur, trace, cairn).

## 15. Interface (direction visuelle)
**Style retenu le 2026-12-09 : « Carnet de Steve » (DEC-076, planche 101 `assets/references/objets/101_interface-carnet-emile_CHOISIE.jpg`)** : papier crème texturé, cuir brun surpiqué, coins et détails en laiton brossé, chiffres dorés et à l'encre, titres manuscrits, teintes naturelles ; icônes dessinées façon gravure à l'encre (aplats à 3 tons, hachures dans les ombres, contour brun foncé #3B2416) posées dans des médaillons ronds cuir et laiton. Il **remplace** les panneaux bleu nuit et les icônes blanches ci-dessous pour toutes les interfaces en jeu. Le nom, le logo et les annotations de la planche ne sont pas repris ; l'icône de la pièce est différente de celle de la planche (pièce de laiton gravée d'un sapin). Premier lot : 14 icônes du HUD + médaillon vide (`assets/textures/ui/icons/`, `tools/blender/render_hud_icons.py`, fiche `docs/reports/import-icons-hud-2026-12-09.md`).
Deuxième lot (décision du créateur du 2026-12-10, « tous les logos dans le style du carnet ») : 59 icônes d'objets, de bâtiments et de branches, une par clé de `UI/Icons` (`assets/icons/carnet/`, `tools/blender/render_carnet_icons.py` qui réutilise le moteur du premier lot, contour au trait légèrement variable ; planche `docs/reports/icones-carnet-planche-2026-12-10.png`, fiche `docs/reports/import-icones-carnet-2026-12-10.md`). Règles de la série : un objet par icône, vue de 3/4 légèrement plongeante, neige sur le dessus, lisible à 48 px, deux clés jamais distinguées par la seule couleur.
Ancienne direction (avant DEC-076), gardée pour mémoire : planches 01 « Gestion & Tycoon », 02/03/04/05 « UI/UX ».
- Panneaux **bleu nuit translucides** à coins arrondis, icônes blanches, accents : vert (gains, validation), or (réputation, récompenses), rouge (annulation).
- HUD : argent, visiteurs, note (étoiles) avec variation en %, menu latéral (Construire, Gestion, Pistes, Personnel, Événements, Boutique, Carte, Paramètres).
- Mode construction : **empreinte au sol lumineuse** (verte = valide, à prévoir rouge = invalide), barre d'outils (rotation, annuler, valider).
- Fiches d'objet (ex. « Chalet de luxe », coût, bonus, bouton Acheter/Améliorer) ; écran de choix de spécialisation (Familiale, Sportive, Luxe, Naturelle, Festive).
- Le détail des écrans revient à l'ui-ux-designer (`docs/ui/`) ; l'Art Bible fixe seulement le style.

## 16. Systèmes signature (représentation visuelle)
Référence : planche 03 « Systèmes signatures ».
- Mountain Pulse : carte stylisée des flux de la station (lignes colorées).
- Musée, Reportages (vignette vidéo), Souvenirs (visiteurs avec mémoire), Découvertes (coffre), Mountain Creator (carte éditable).

## 17. Exigences techniques (pour tous les assets)
Les planches ajoutent : « Modèles optimisés Roblox, textures haute qualité, animations fluides, effets de neige réalistes, performances stables, support mobile & PC ».
- Budgets : voir skills `blender-asset-pipeline` et `roblox-performance-review` (≤ 20 000 triangles par MeshPart, textures 1024² par défaut, kits modulaires, `StreamingEnabled`).
- `Lighting.Technology` Future pour la qualité, avec un mode dégradé validé par le performance-engineer sur mobile.
- Matériaux : SurfaceAppearance PBR pour les assets héros, MaterialVariants partagés pour le reste.

## 18. Critères de validation d'un asset par l'Art Director
1. Respect de la palette et du contraste chaud/froid.
2. Style architectural cohérent avec son secteur.
3. Échelle calée sur l'avatar Roblox.
4. Silhouette lisible à distance.
5. Budget technique respecté (fiche asset remplie).
6. Aucune reprise directe d'une image de référence ni d'un élément protégé.

## 19. Décisions du propriétaire (DEC-006, 2026-12-06)
1. **Hiver permanent** : aucune saison. Les variations « Saisons & Ambiances » des planches deviennent des variations de météo et d'heure dans l'hiver.
2. **Logo** : la version **blanche** (planches 01 à 03) sert de base au logo officiel.
3. **Monnaie** : l'**euro (€)** est la monnaie affichée (icône et HUD), monnaie de jeu sans valeur réelle.
## 20. Palette du kit (source unique : `tools/blender/met_kit.py`, `PALETTE`)
Couleurs en sRGB. Chaque clé est le **suffixe** d'une MeshPart (`MET_<Catégorie>_<Nom>_<Variante>_<Clé>`) ; `tools/blender/apply_palette_studio.luau` (généré depuis la même table) pose matière et couleur dans Studio.

| Clé | Couleur | Matière Roblox | Usage |
|---|---|---|---|
| Snow / SnowShade | #F4F7FB / #C9D6EA | Snow | toits, chapeaux de neige / congères, neige à l'ombre |
| WoodDark / WoodLight / Timber / Bark | #6B4528 / #8A5A34 / #4A3020 / #4A3222 | WoodPlanks / Wood | bardage / balcons, cadres, mobilier / poutres, portes / troncs |
| Stone / Concrete / Roof | #8C8C88 / #9A9A96 / #3B3F46 | Cobblestone / Concrete / Slate | soubassements, cheminées / socles / rives de toit |
| Glass / GlassDark / Light | #FFB65C / #2B3A4F / #FFB65C | SmoothPlastic / Glass / Neon | fenêtres éclairées / vitrages éteints / ampoules |
| Steel / Iron / Rubber | #8E959C / #2A2D33 / #1C1C1E | Metal / Metal / Rubber | pylônes (gris acier) / fer forgé / galets, pneus |
| Red / Yellow / Orange / White | #C8282E / #F2C230 / #E8772E / #F2F2EE | SmoothPlastic | signalétique, secours / canon à neige / filets à neige / pictogrammes |
| PisteGreen / PisteBlue / PisteRed / PisteBlack | #2FA84F / #2F6FD6 / #D63A3A / #1A1A1A | SmoothPlastic | panneaux de piste (§23) |
| Accent | #2F6FD6 (par défaut) | SmoothPlastic | **couleur posée par le code** : jalons, fanions, portes de slalom prennent la couleur de la piste |
| Fabric / FabricCream | #C8282E / #EDE3CF | Fabric | parasols, drapeaux, transats, auvents |
| Fir | #1F3B2D | Grass | aiguilles de sapin |
| Plaster | #ECE6DA | Plaster | enduit blanc cassé (chapelle, murs crépis) ; ajouté en v0.3 |
| Rock / RockFar / SnowFar | #7A7D84 / #4E596B / #DCE6F3 | Rock / SmoothPlastic | rochers et falaises proches / roche lointaine ardoise bleutée (DEC-046, §27.5) et neige lointaine (sans texture) |
| Skin / Hair / HairGrey | #DEB296 / #D2CFC8 / #8F8B84 | SmoothPlastic | personnages (lot P7) : peau / moustache et sourcils blancs / cheveux gris vus de dos |
| WoolCharcoal / WoolBrown / WoolNavy / Leather | #3A3A40 / #6B4528 / #2B3A55 / #3B2A20 | Fabric / Fabric / Fabric / Leather | tenues de Steve et de Marcel (lot P7) : laines, cuir des bottes, gants, ceinture, carnet |
| PaintFir / Rust | #3C6B4E / #8B4A2B | Wood / CorrodedMetal | objets d'époque de Steve (1962, §29) : lattes peintes vert sapin / fer rouillé (pince, suspente) |
| Jacket / Helmet / Beanie / SkiBase | #2F6FD6 / #F2F2EE / #C8282E / #1B2A4E | Fabric / SmoothPlastic / Fabric / SmoothPlastic | visiteurs (lot P9, §31) : **couleurs posées par le code** (valeurs ci-contre = défaut) |
| Gear / Lens | #2B2D33 / #2E3F66 | Fabric / SmoothPlastic | visiteurs (lot P9) : pantalon, chaussures, gants, sangles, sac / écran du masque de ski |
| DownNight / HairBrown | #1B2A4E / #5B3A29 | Fabric / SmoothPlastic | Léa (lot P9) : doudoune Nuit / cheveux châtains |

**Lot P7 (2026-12-07, généré et exporté, pas encore importé)** : `MET_Char_Emile_A` (2 972 triangles, 10 MeshParts), `MET_Char_Marcel_A` (3 984, 15), `MET_Lift_ChairSeat_A` (1 124, 4). Personnages découpés en pièces nommées (`<Modèle>_<Pièce>_<Clé>` : `Body`, `LeftArm`, `RightArm`, `Lantern`, `Notebook`, `Cord`) pour les poses de `Props.PoseArm` ; finition Studio par `tools/blender/finish_cinematic_p7_studio.luau`. Planche : `assets/models/characters/p7_sheet.png`.

Règles : le rouge `Red` est réservé à la signalétique, au secours, aux enseignes et aux remontées (pas de façade entière rouge sauf la cabane des pisteurs) ; le jaune et l'orange sont réservés aux équipements techniques ; une seule couleur vive par objet en plus du bois et de la neige.
- **Exception (DEC-037, 2026-12-07)** : l'enseigne de la **location** est en **bois** (planche de bois clair cloutée, `WoodLight` + texture `rough_wood`), pas en rouge, à tous les niveaux. Le texte « Location » (jamais « SKI RENTAL », jamais de marque, DEC-036) est posé par le jeu en SurfaceGui sur la face avant de la pièce `_Red` ; il n'est jamais modélisé. La couleur vive de la location reste portée par les skis exposés.

## 21. Matières et pipeline (leçons du banc, `docs/MCPTestReport.md`)
- Le 3D Importer ne garde pas les couleurs Blender : **un objet par matière** (une MeshPart par clé), matière et couleur posées dans Studio par `apply_palette_studio.luau`. Pas de texture au stade du kit : les matières Roblox (Wood, Snow, Cobblestone…) donnent le grain. SurfaceAppearance PBR plus tard, seulement pour quelques assets héros.
- Unités en mètres, import en « Mètre » (« Compteur ») : 1 stud = 0,28 m, échelle vérifiée sur le banc (écart < 0,1 %). Origine au sol, au centre de l'emprise ; **façade côté +Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels`.
- Géométrie construite en bmesh par des scripts reproductibles (`tools/blender/build_assets.py`) : rotation passée dans la matrice de chaque primitive, rien sous le sol (coupé automatiquement), UV en projection boîte (1 UV = 2 m), arêtes vives au-delà de 40° (28 à 30° pour la roche).
- Chaque export est **relu** dans une scène vide (triangles, dimensions, sol, limite de 2 048 studs par axe, budget) ; la fiche `_FICHE.md` est écrite à partir de cette relecture.
- **Pipeline SurfaceAppearance validé dans Studio** (chalet de location v2, `MET_Sandbox`, captures `docs/reports/chalet-test/`) :
  1. Textures Poly Haven CC0 en **cartes séparées** (couleur, normales OpenGL, rugosité ; pas d'ORM, pas d'AO, pas de MetalnessMap pour le bois et la pierre), originaux gardés dans `assets/textures/polyhaven/<nom>/`, crédits dans `CREDITS.md`.
  2. Copies `_met` en **PNG 1 024 px, RVB 8 bits sans alpha** ; les originaux 16 bits restent à côté, ils ne sont pas envoyés.
  3. Envoi en **`assetType "Image"`** (pas « Decal ») ; les IDs obtenus sont notés dans la fiche de l'asset (`rental_l1_v2_FICHE.md`) et **réutilisés** par les modèles suivants (location V3 : aucun nouvel envoi).
  4. **UV à l'échelle réelle**, projetées par face dans le sens du fil du bois (la répétition est portée par les UV : Roblox n'a pas de réglage de répétition).
  5. Les pièces recolorables (`_Primary`, `_Secondary`, `_Accent`) n'ont **pas** de ColorMap ; elles gardent une matière Roblox.
  6. Vérifié dans Studio (v2, `MET_Sandbox`) : textures visibles en qualité graphique **haute et basse** ; pas encore vérifié en jeu (le jeu pose toujours la v1).

## 22. Silhouettes des bâtiments alpins
- Corps simple et trapu, posé sur un **soubassement de pierre** (0,25 à 0,9 m) ; murs en **bois sombre** avec poteaux d'angle et lisses plus sombres ; **toit à deux pans de 32 à 38°**, débord de 0,15 à 0,35 m, **couche de neige de 16 cm** et faîtière de neige arrondie ; cheminée en pierre coiffée de neige.
- Le toit et le débord **restent dans l'emprise** de `Config/Buildings` (le jeu teste les chevauchements sur l'emprise).
- **La montée de niveau se lit à la silhouette**, pas seulement à la couleur : chaque niveau ajoute du volume, de la pierre, du vitrage et de l'animation devant la façade. Le niveau 2 est 15 à 25 % plus haut que le niveau 1 (location : V3 → v2 = +15,5 %).
- **Location : signatures des 3 niveaux (planche 31, `assets/references/objets/31_location-3-niveaux.jpg`, DEC-036)**. Les trois niveaux partagent l'emprise de `Config/Buildings.Rental` (20 × 14 studs) : le niveau 1 en occupe une partie, le niveau 3 la remplit.
  - **Niveau 1, petite cabane** (`MET_Building_Rental_L1_V3`) :
    - Pignon tourné vers l'avant, toit à deux pans de 35° très enneigé, avec stalactites.
    - Larges planches horizontales sombres, pignon en planches verticales, poteaux d'angle.
    - Une fenêtre à 4 carreaux, chaude ; une porte en planches avec pentures ; une lanterne murale.
    - Paires de skis posées contre le mur (dont une paire ancienne en bois) ; soubassement de pierre discret.
    - Enseigne en bois clair sous le faîte.
  - **Niveau 2, chalet moyen bois et pierre** (`MET_Building_Rental_L2_V2`, enveloppe reprise de la v2 de la planche 09 ; le suffixe `_V2` évite d'écraser `MET_Building_Rental_L2` du kit, déjà importé) :
    - Rez-de-chaussée en pierre ; étage et pignon en bois.
    - Guichet ouvert avec comptoir en bois et enseigne au-dessus ; une deuxième enseigne en bois.
    - Skis croisés sur le pignon ; fenêtres de pignon chaudes.
    - Râteliers de skis colorés ; gouttière et descente.
    - Couronnes ou guirlande ; lanterne.
  - **Niveau 3, grand chalet de luxe** :
    - Grand pignon entièrement vitré ; bois et pierre massifs.
    - Escalier extérieur et balcon ; terrasse avec brasero.
    - Plusieurs râteliers garnis ; éclairage chaud généreux.
  - **Constantes des 3 niveaux** : bois sombre texturé (`wood_plank_wall`), pierre `rustic_stone_wall_02`, bois clair `rough_wood` pour la charpente, les poteaux et les enseignes, skis colorés devant la façade, enseigne « Location » en bois (DEC-037).
- Chaque service a un **signe distinctif** visible de loin : location = skis colorés et pictogramme skis croisés ; café = auvent rouge ou terrasse, pictogramme tasse ; caisse = pictogramme ticket ; secours = façade rouge et pastille à croix blanche sur le toit. **Aucun texte en géométrie** : les mots viendront de SurfaceGui (traduisibles).
- Fenêtres chaudes (#FFB65C) sur au moins une façade visible : c'est le contraste chaud/froid de §1.

## 23. Niveau de détail et budgets
| Famille | Budget triangles | Plus petit détail | Segments des cylindres |
|---|---|---|---|
| Bâtiment | ≤ 10 000 (kit : 650 à 2 200) | 4 cm (encadrements), 2 cm pour les pictogrammes | 8 à 12 ; poulies 24 |
| Pylône | ≤ 1 500 (kit : 632) | 3 cm (échelle) | 10 à 12 |
| Accessoire, décor | ≤ 2 000, viser < 600 | 1,5 à 2 cm | 6 à 12 |
| Sapin | ≤ 1 500 (kit : 270 à 470) | couronnes dentelées 12 segments | — |
| Horizon, falaise | ≤ 4 000 par module (kit : 900 à 2 600) | — (vu à plus de 1 500 studs) | — |
- Mobile d'abord : moins de MeshParts vaut mieux que moins de triangles (un bâtiment = 12 à 16 MeshParts, un accessoire = 2 à 5). Limite de 2 000 instances par station (TechnicalArchitecture §6) : 40 sapins × 3 pièces = 120.
- Pas de « low poly plat » : les rochers sont subdivisés et bosselés, les sapins ont un bord dentelé, la neige est arrondie (biseaux, faîtières).

## 24. Lisibilité vue de loin (caméra de construction à 55°)
- **Valeur avant teinte** : chaque objet posé sur la neige contient une masse sombre (bois, fer, aiguilles) ; aucun objet entièrement blanc (le portique d'arrivée a un damier noir, le bonhomme de neige un chapeau et une écharpe).
- **Le toit est la façade vue d'en haut** : la neige couvre les toits, donc le repère d'un bâtiment doit aussi se lire depuis le dessus (cheminée, pastille du secours, auvent rouge, terrasse en bois).
- **Pistes : couleur + symbole** (accessibilité daltonisme) : verte = cercle, bleue = carré, rouge = triangle, noire = losange. Même code à reprendre dans l'interface et la carte (skill UI/UX, phase 2). Jalons et fanions en couleur de piste, posés par le code (`Accent`).
- Silhouettes distinctes par famille : bâtiments trapus à toit blanc, remontées en acier gris fin avec une touche rouge (carter), sapins sombres pointus, équipements jaune/orange.
- Horizon : couleurs désaturées et bleutées (`RockFar`, `SnowFar`), aucune texture, laissées à la brume de l'`Atmosphere`.

## 25. Kit produit (2026-12-06, phase 2 en préparation de la phase 3)
57 objets **générés, exportés et relus**, aucun importé dans Studio. Index complet : `assets/models/CATALOGUE.md` ; planches : `assets/references/kit-2026-12-06/kit_P1.png`, `kit_P2.png`, `kit_P3.png`.
- **P1 (21 objets du prototype)** : location niv. 1 et 2, café niv. 1 et 2, caisse à forfaits, gare aval et gare amont du téléski, pylône, perche déployée et repliée, sapins 3 / 5 / 8 m, banc, lampadaire, panneaux de piste vert / bleu / rouge / noir, jalon, fanion.
- **P2 (29 objets d'ambiance)** : 5 rochers, 2 souches, 3 sapins enneigés (dont limite des arbres), ganivelle, filet à neige, filet de sécurité, porte de slalom, piquets de balisage, poteau directionnel, poubelle, râtelier, transat, parasol, borne lumineuse, bonhomme de neige, tas de bois, 2 luges, mât et drapeau, portique d'arrivée, cabane des pisteurs, canon à neige.
- **P3 (7 modules)** : 3 sommets lointains (corne, dôme glaciaire, crête dentelée), 2 modules de rideau d'horizon raccordables, 2 modules de falaise raccordables.
- **Phase 3 (v0.3, 2026-12-06)** : +16 objets **générés, exportés et relus**, aucun importé. P3 : sommets lointains D (dents jumelles) et E (épaule glaciaire), chaînes lointaines A et B (574 triangles chacune). P4 (12 objets) : lot A des idées du §26 et compléments de piste (§28). Total du kit : **73 objets**. Planches : `assets/references/kit-phase3-2026-12-06/kit_P4.png` et `kit_HORIZON.png`. Liste d'import pas à pas pour le propriétaire : `assets/models/IMPORT_PHASE3.md`.
- Point d'attention d'échelle : les modèles sont à l'échelle de l'avatar (1 stud = 0,28 m), alors que le jeu compte ses distances avec `Config/World.StudsPerMeter = 1` (1 « mètre de jeu » = 1 stud). Une piste de « 316 m » mesure donc ≈ 88 m à l'échelle des bâtiments, et les pylônes « tous les 40 m » sont espacés de ≈ 11 m visuels. Cohérent à l'œil autour de l'avatar ; à trancher en phase 3 (garder, ou agrandir la greybox).

## 26. Idées en plus (15 visuels, toutes retenues par le propriétaire, DEC-022)
Classées par intérêt pour le pilier construction + gestion (D4). Coût : S (moins d'une demi-journée de script), M (une journée), L (plusieurs).

| # | Visuel | Pourquoi | Coût |
|---|---|---|---|
| 1 | **Kit de file d'attente** : barrières à sangle, tapis, portillon de contrôle des forfaits | Rend la file du téléski (le « problème lisible » du GDD) encore plus visible | S |
| 2 | **Télésiège 4 places** : siège, pince, gare débrayable, pylône | Prochaine remontée après le téléski ; silhouette distincte de loin | L |
| 3 | **Dameuse rouge** (lame avant, fraise arrière) | Prévue en phase 2 (DEC-013), objet héros de la station | M |
| 4 | **Arche d'accueil de la station** avec le logo blanc (DEC-006) | Entrée de la vallée, photo souvenir, repère visuel | S |
| 5 | **Chapelle d'alpage** (petit oratoire à clocher) | Repère visuel de secteur (skill alpine-environment-design) | M |
| 6 | **Refuge d'altitude** et **cabane dans les arbres** | Base visuelle des chalets personnels (D9), à valider avec Game & Economy | M |
| 7 | **Snowpark** : kicker, box, rail, table | Ouvre la spécialisation « Sportive » ; modules à arêtes nettes | M |
| 8 | **Matelas de protection de pylône** rouges | Détail de sécurité crédible, très lisible | S |
| 9 | **Panneau de risque d'avalanche** avec drapeau (échelle 1 à 5) | Ambiance de haute montagne, lien avec la météo future | S |
| 10 | **Station météo et webcam** (mât, anémomètre, panneau solaire) | Habille le sommet, annonce la météo du jeu | S |
| 11 | **Motoneige des pisteurs** avec traîneau | Vie de la station sans PNJ supplémentaire | M |
| 12 | **Lac gelé** : patinoire, bancs, braseros | Activité de soutien, contraste chaud/froid | M |
| 13 | **Tour d'observation et cairns** | Découvertes cachées (§14), repères discrets | S |
| 14 | **Décor de fête d'hiver** : sapin géant décoré, guirlandes, arche lumineuse | Événements (§13) et ski nocturne | M |
| 15 | **Parking enneigé et navette** (abri-bus, chasse-neige) | Arrivée crédible des visiteurs (ils arrivent à pied aujourd'hui) | M |

## 26 bis. Ordre de production des 15 idées (DEC-022, fixé au début de la phase 3)
Principe : d'abord ce qui rend la station et l'horizon lisibles tout de suite (repères, abords du téléski), puis ce qui ouvre du jeu, puis l'ambiance, enfin ce qui dépend d'une spécification encore ouverte. Budgets du §23.

| Lot | Idées (n° du §26) | Objets prévus | Budget du lot | Statut |
|---|---|---|---|---|
| **A** | 1 file d'attente, 4 arche d'accueil, 5 chapelle, 8 matelas de pylône, 9 panneau d'avalanche, 10 station météo, 13 tour d'observation et cairn | 10 objets (+ 2 de piste, §28) | ≤ 15 000 triangles | **généré, exporté, relu** : 6 945 triangles pour les 12 objets P4 (catalogue) ; pas importé |
| B | 7 snowpark, 3 dameuse, 11 motoneige et traîneau | kicker, box, rail, table (≤ 800 chacun), dameuse (≤ 3 000), motoneige + traîneau (≤ 1 500) | ≤ 9 000 | dameuse : **modèle réaliste généré et exporté** (`MET_Vehicle_Groomer_A`, planche 01, 7 662 triangles ; budget de 8 000 **proposé, en attente d'accord du créateur**), pas importé ; le reste à faire |
| C | 14 fête d'hiver, 12 lac gelé, 15 parking et navette | sapin géant (≤ 2 000), guirlande module (≤ 300), arche lumineuse (≤ 1 500), brasero (≤ 600), abri-bus (≤ 1 500), chasse-neige (≤ 2 500), navette (≤ 3 000) ; glace du lac en Terrain `Ice` | ≤ 12 000 | à faire (1 à 2 jours) |
| D | 2 télésiège 4 places | siège (≤ 1 200, réutilisé), pince, pylône (≤ 1 500), gares aval et amont débrayables (≤ 10 000 chacune) | ≤ 30 000 (remontée complète) | à faire ; attend les valeurs de Game & Economy et le système d'animation du Lead |
| E | 6 refuge d'altitude et cabane dans les arbres | 2 bâtiments (≤ 10 000 chacun) | ≤ 20 000 | cabane dans les arbres : **générée et exportée** au lot V1-0 (§33, spécification CONTENU_V1 §3.4) ; refuge d'altitude : à faire |

## 27. Horizon, montagne et lumière (phase 3)
Retours du propriétaire à corriger : carte trop petite, montagne qui ne ressemble pas à une montagne, pas de sensation d'horizon. Cause principale vue sur la greybox : un relief lisse et entièrement blanc, sans arrière-plan. Trois leviers : la **silhouette** du massif (générateur du Lead, `tools/studio/BuildMountain.luau`), la **profondeur** (plans successifs de plus en plus bleutés), la **lumière** (ombres bleutées, soleil chaud).

### 27.1 Trois plans de profondeur
| Plan | Distance du point d'apparition | Contenu | Modèles |
|---|---|---|---|
| Premier plan | 0 à 600 studs | vallée jouable, station, forêt | kit P1, P2, P4 |
| Massif commun | 600 à 1 500 studs | relief en Roblox Terrain (D2), pistes, crêtes | falaises `MET_Nature_Cliff_A/B`, rochers |
| Horizon proche | 1 500 à 3 000 studs | 3 à 5 sommets isolés, tournés pour varier | `MET_Horizon_Peak_A` à `_E` |
| Horizon lointain | 3 000 à 6 000 studs | rideau continu + chaînes lointaines sur 2 rangs | `MET_Horizon_Curtain_A/B`, `MET_Horizon_FarRange_A/B` |

- Tout l'horizon de la planche `kit_HORIZON.png` (9 chaînes, 7 rideaux, 5 sommets) pèse environ 21 600 triangles en 42 MeshParts : léger (v1 ; la v2 du §27.5 ajoute ≈ 40 % de triangles, toujours dans le budget de chaque module). Pièces sans collision, `CastShadow = false`, `RenderFidelity = Precise` (DEC-044, au lieu de Performance), couleurs `RockFar` / `SnowFar` en SmoothPlastic ; **chaque Model d'horizon** (y compris les copies des modèles importés, pas seulement le Model parent) en `LevelOfDetail = Disabled`.
- **Streaming** (à vérifier par le Lead) : avec `StreamingEnabled`, un modèle hors du rayon de streaming disparaît. Les modèles d'horizon doivent être dans un Model en `ModelStreamingMode = Persistent` (comme le dossier `Zones`), et le rayon de streaming doit couvrir le massif commun. Rendu à grande distance sur mobile en qualité graphique basse : **non vérifié**, à tester par le QA.
- Limite Roblox de 2 048 studs par pièce et par axe : les modules font au plus 2 000 studs ; pour plus large, en poser plusieurs, chevauchés (les chaînes lointaines retombent à zéro aux deux bouts).

### 27.2 Lisibilité de la silhouette (ce que le générateur de montagne doit viser)
1. **Un sommet principal dominant**, le repère du massif, **asymétrique** : une face raide et rocheuse (plus de 45°, au nord du décor) et une face plus douce où descendent les pistes (vers la vallée). Hauteur ≈ 0,6 à 0,9 fois sa demi-largeur de base. Jamais un cône régulier, jamais un dôme.
2. **Une ligne de crête brisée** : 2 ou 3 épaules ou sommets secondaires à 60–85 % de la hauteur du principal, séparés par des cols. Pas de crête plate, pas de dents régulières.
3. **De la roche visible** : 15 à 25 % de la surface vue depuis la vallée en roche sombre (arêtes, faces raides, barres rocheuses). C'est ce contraste de valeur qui fait lire « montagne » ; un relief tout blanc se lit comme une colline.
4. **Côtes et couloirs** : des sillons qui descendent des crêtes tous les 40 à 80 studs ; les côtes en roche, les couloirs remplis de neige.
5. **Des combes pour les pistes** : vallons concaves de 60 à 120 studs de large, bordés d'épaulements convexes boisés. Les pistes restent visibles depuis le village.
6. **Une limite des arbres nette** à 55–60 % de la hauteur du massif : forêt sombre en dessous (elle donne l'échelle), sapins clairsemés et couchés par le vent (`MET_Tree_FirTreeline_A`) juste au-dessus, plus rien ensuite.
7. **Pas de bord du monde visible** : au-delà de la zone jouable, le terrain remonte en contreforts jusqu'au pied de l'horizon ; aucun plateau plat qui s'arrête net.
8. **Depuis le point d'apparition**, le sommet principal se détache sur le ciel (rien derrière lui de plus haut à l'écran) ; les sommets d'horizon remplissent les côtés et les cols.
9. Ordres de grandeur proposés, à trancher par le Lead avec `StudsPerMeter` : sommet du massif 500 à 800 studs au-dessus du fond de vallée, fond de vallée de 400 à 600 studs de large, sommet à 900 à 1 400 studs du point d'apparition.

### 27.3 Matériaux du terrain par altitude et par pente (Roblox Terrain)
Couleurs posées par `Terrain:SetMaterialColor` (une couleur par matière pour tout le terrain). H = hauteur du massif au-dessus du fond de vallée.

| Zone | Condition | Matière Terrain | Couleur |
|---|---|---|---|
| Neige (partout par défaut, hiver permanent) | pente < 30° | `Snow` | #E3EAF4 (un peu plus sombre que le ruban de piste, §28) |
| Neige et roche mêlées | pente 30 à 42°, par taches de bruit (≈ 30 % de roche) | `Snow` + `Slate` | #E3EAF4 / #69707C |
| Roche | pente 42 à 55°, neige seulement sur les replats | `Rock` | #7A7D84 (comme `Rock` du kit) |
| Paroi | pente > 55° | `Basalt` | #4E535C |
| Névé, glacier | altitude > 75 % de H et pente < 30°, face nord | `Glacier` | #CFE0F2 |
| Crêtes | altitude > 90 % de H | `Rock` / `Slate`, neige sur les replats | voir ci-dessus |
| Lac gelé (lot C) | fond de vallée | `Ice` | #BFD3E8 |
| Chemins et parvis du village | zones de construction | `Snow` (pas de sol nu : hiver permanent) | #E3EAF4 |

### 27.4 Palette de lumière (valeurs de départ, à régler en jeu)
**Jour (référence)**

| Objet | Propriété | Valeur |
|---|---|---|
| Lighting | Technology | `Future` (§17), repli `ShadowMap` si le QA le demande sur mobile |
| Lighting | ClockTime / GeographicLatitude | 13,5 / 46 (Alpes) |
| Lighting | Brightness / ExposureCompensation | 2,6 / −0,2 (la neige ne doit pas « brûler ») |
| Lighting | Ambient / OutdoorAmbient | #4B5568 / #8E9CB4 (ombres bleutées) |
| Lighting | ColorShift_Top / ColorShift_Bottom | #FFE6C4 (soleil chaud) / #9DB4D6 |
| Lighting | EnvironmentDiffuseScale / EnvironmentSpecularScale | 0,7 / 0,6 |
| Lighting | GlobalShadows / ShadowSoftness | true / 0,15 |
| Atmosphere | Density / Offset | 0,32 / 0,30 |
| Atmosphere | Color / Decay | #C9D6EA / #7F93B0 (inchangé ; ancienne couleur de `RockFar`, qui est passée à #4E596B pour se détacher de la brume, DEC-046) |
| Atmosphere | Glare / Haze | 0,25 / 1,0 |
| Sky | textures | celles par défaut de Roblox (aucune image importée) ; CelestialBodiesShown true, SunAngularSize 14, MoonAngularSize 9, StarCount 3 000 |
| ColorCorrectionEffect | Contrast / Saturation / TintColor | 0,08 / 0,06 / #F6F9FF |
| BloomEffect | Intensity / Size / Threshold | 0,35 / 24 / 1,8 (seules les lumières `Neon` brillent, pas la neige) |
| SunRaysEffect | Intensity / Spread | 0,04 / 0,5 |

**Variantes** (mêmes propriétés, seules celles qui changent)

| Ambiance | ClockTime | OutdoorAmbient | ColorShift_Top | Atmosphere Color / Decay / Density | Autres |
|---|---|---|---|---|---|
| Coucher de soleil | 17,6 | #8A8FB0 | #FFB65C | #F2C9A8 / #8A7FB5 / 0,36 | Brightness 2,0 |
| Nuit | 21 | #3C4A6E | #9FB4E8 (lune) | #1B2A4E / #2A3A66 / 0,36 | Brightness 1,0, BloomEffect Threshold 1,2 (fenêtres et lampadaires), StarCount 5 000 |
| Neige qui tombe | 13,5 | #9AA6BA | #E6ECF5 | #D5DEEA / #9AA8BE / 0,45 | SunRays 0, Haze 2,0 |

Règle : la nuit, le contraste chaud/froid du §1 vient des matières `Glass` passées en `Neon` et des `Light` (code du Lead). Aucune lumière dynamique par fenêtre (coût) : au plus une `PointLight` par bâtiment, désactivable dans les Paramètres.

### 27.5 Rendu lointain (2026-12-07, mission « bugs d'affichage à longue distance »)
**Sommets d'horizon « en éclats »** (captures `docs/reports/rendu-lointain/5` et `6`, `MET_Horizon_Peak_C` à ≈ 2 100 studs).
- Diagnostic sur les FBX v1 (`tools/blender/render_horizon_check.py`, Blender, faces arrière éliminées comme dans Roblox) : normales toutes vers le haut, sens cohérent, aucune face dégénérée ni manquante ; **vus de face, roche + neige ensemble : 0 pixel de trou** pour les 9 modèles. Le défaut n'est donc pas dans l'orientation des faces. En revanche, **la roche seule** a 79 à 1 485 pixels de trous (sur 320 × 180) : en v1, roche et neige se partagent la surface en pièces imbriquées, et toute simplification qui touche une pièce sans l'autre (niveau de détail du moteur, maillage simplifié d'un Model en `LevelOfDetail` automatique) ouvre des fentes ; les rideaux et chaînes v1 sont en plus ouverts au dos (≈ 6 000 pixels de trous vus de dos). La cause exacte côté moteur reste **à confirmer dans Studio** (voir la fiche de mission du Studio Director : `LevelOfDetail` des Models copiés, vue rapprochée en Édition).
- **Règle v2 (tous les modules d'horizon)** : la roche (`RockFar`) est un **volume fermé** (dessus complet, murs, fond plat, faces vers l'extérieur) ; la neige (`SnowFar`) est une **surcouche** posée dessus (relevée de 0,6 % de la taille du module). La roche seule n'a plus aucun trou, de face, de trois-quarts, de côté et de dos (0 pixel, planche `assets/references/horizon-check-2026-12-07/horizon_check.png`). Coût : 928 à 3 826 triangles par module, budgets respectés. Hauteurs +1 à +2 % (épaisseur de la neige).

**Massif commun coupé de loin** (capture `4`) : en qualité moyenne et basse, le moteur n'affiche plus le terrain au-delà d'environ 700 à 1 500 studs (en qualité maximale, il l'affiche jusqu'à ≈ 2 000 studs depuis le rayon de 3 072).
- Réponse : **maillage silhouette de toute la carte** (`MET_Horizon_Massif_R?C?`, `tools/blender/model_massif_silhouette.py`), calculé avec le même relief que le terrain (`tools/blender/massif_relief.py`), toujours **sous** la surface (neige ≥ 6 studs, roche ≥ 4 studs, contrôlé par 60 000 rayons) : invisible en qualité maximale, il remplace le terrain là où le moteur ne le dessine plus. Il couvre aussi les crêtes et cirques de chaque vallée (inutile d'en faire un second). 10 modules, ≈ 24 700 triangles, ≤ 3 783 par module. Couleurs `SnowFar` / `RockFar`, roche là où le terrain est en Rock, Slate ou Basalt.

**Couleur de la roche lointaine (VALIDÉ, DEC-046, 2026-12-07)**. L'ancienne `RockFar` #7F93B0 était **exactement** la couleur `Decay` de l'`Atmosphere` (§27.4) : la brume la tirait vers… sa propre couleur, si bien qu'elle restait collée au ciel brumeux à toute distance ; seule la neige se détachait. **`RockFar` = #4E596B** (gris ardoise bleuté, même valeur que le Basalt du terrain ; le repli plus doux #5E6B80 n'a pas été retenu). Après 60 % de brume, #4E596B devient #6B7C94, encore nettement plus sombre que la brume et que la neige ; planche `assets/references/horizon-check-2026-12-07/rockfar_proposition.png` (lignes : ancienne, #5E6B80, #4E596B ; colonnes : 0, 40, 60, 80 % de brume). L'`Atmosphere` garde `Decay` #7F93B0. Reporté dans `met_kit.PALETTE`, `apply_palette_studio.luau`, `finish_massif_silhouette_studio.luau` et les fiches d'horizon ; appliqué dans MET_Sandbox le 2026-12-07 par le Studio Director (51 pièces d'horizon et de la silhouette, modèles source de `ReplicatedStorage`). Les FBX ne portent pas la couleur (posée dans Studio) : aucun ré-export. Reste à changer `ROCK_FAR` dans `BuildMountain.luau` (Lead) pour les formes de repli.

**Silhouette du massif dans Studio (import du 2026-12-07, asset 125932037538758, `Workspace.MET_Map.Horizon.MassifSilhouetteMesh`)** : l'importeur 3D a retourné chaque pièce (demi-tour autour de Y, corrigé par `CFrame.Angles(0, math.pi, 0)`) ; une fois la roche foncée, des bords (surtout la jupe sud du bord de carte) perçaient la neige : silhouette abaissée de 12 studs (`STUDIO_SINK`), sans perte visible en qualité moyenne. Les deux corrections sont dans le générateur (`model_massif_silhouette.py`, option `--finish-only`) et la fiche `massif_silhouette_FICHE.md`.

## 28. Pistes : rendu visuel
Objectif : une piste se lit depuis la caméra de construction (55°) et depuis le télésiège par trois signes : une **bande plus claire et lisse**, des **points de couleur réguliers** sur ses bords, un **portique** à chaque bout.

### 28.1 Ruban de piste
| Élément | Valeur proposée (studs) | Remarque |
|---|---|---|
| Largeur visuelle du ruban | verte 48, bleue 40, rouge 36, noire 32 ; **jamais moins de 32** | `World.SlopeWidth` vaut 16 aujourd'hui : il se lit comme un chemin, pas comme une piste (16 avatars de front à 32 studs) |
| Surface damée | Material `Snow`, Color #FAFCFF, posée 0,05 à 0,1 stud au-dessus du terrain | plus claire que le terrain (#E3EAF4, §27.3) ; pas de marche visible au bord |
| Bords damés (bourrelets) | 2 studs de large de chaque côté, 0,4 à 0,8 stud de haut, arrondis, Color #D6E0EE | le cordon de neige repoussée par la dameuse dessine le bord |
| Tracé | courbes douces, rayon ≥ 2 fois la largeur, aucun angle vif | la piste suit les combes (§27.2) |
| Matériau du terrain sous la piste | inchangé (D2 : on ne sauvegarde pas le terrain) | le ruban est un objet posé par le jeu, pas une peinture du terrain |

### 28.2 Jalons et couleurs
- `MET_Sign_Marker_A` à 1 stud à l'extérieur du bourrelet, **tous les 24 studs**, en quinconce (gauche et droite décalés de 12) ; tous les 16 studs dans les virages.
- Couleur `Accent` posée par le code, **avec le symbole** (daltonisme, §24) : verte #2FA84F cercle, bleue #2F6FD6 carré, rouge #D63A3A triangle, noire #1A1A1A losange. Les panneaux `MET_Sign_Piste_<Couleur>` portent le symbole.
- Filets rouges `MET_Decor_SafetyNet_A` et matelas `MET_Lift_PylonPad_A` partout où le ruban passe à moins de 8 studs d'un pylône, d'un bâtiment ou d'une falaise.

### 28.3 Aire de départ
- Replat de 24 × 24 studs (pente < 5°) où le ruban s'élargit.
- `MET_Sign_StartGate_A` en travers de la piste, **face avant (LookVector) vers l'amont** : les skieurs arrivent de la gare amont et passent dessous. Passage de 17,9 studs ; bandeau et fanions en couleur de piste (`Accent`).
- Panneau `MET_Sign_Piste_<Couleur>` à droite du portique dans le sens de la descente ; `MET_Sign_Directions_A` à la sortie de la gare amont quand il y a plusieurs pistes.
- **File d'attente du portique (DEC-078, planche 115 `assets/references/objets/115_portique-depart-pistes-3-paliers.jpg`)** : le portique de départ est **au bout d'une file d'attente réaliste**, délimitée par des **poteaux rouges reliés par des cordons** (le client paie au portique). À prévoir dans le kit des pistes à l'étape U3 : portique en 3 paliers (§32), poteaux et cordons ; **pas de modélisation avant U3**.

### 28.4 Aire d'arrivée
- Le ruban s'évase à 1,5 fois sa largeur sur les 40 derniers studs, puis replat de 40 × 32 studs.
- `MET_Sign_FinishArch_A` en travers de la piste, 8 à 16 studs avant le replat (damier noir et blanc lisible de loin).
- `MET_Sign_FinishFence_A` en entonnoir : 2 ou 3 modules de 4 m de chaque côté, ouverts à 30°, bâche en couleur de piste.
- Ski de nuit (plus tard) : bornes `MET_Decor_BollardLight_A` le long des bords, tous les 48 studs.

## 29. Plaques d'achat, guidage et tenues du personnel (refonte, 2026-12-07, validé DEC-050)
Source : planches 50 et 44 (`assets/references/objets/`), fiche complète dans `docs/reports/point-art-planches-39-55-2026-12-07.md` §A et §B. **Tranché (DEC-050)** : dalle **carrée** de la planche 50, avec l'anneau et la lanterne de la maquette `REFONTE_UI` §6 ; lueur **verte** (Pine) pour « disponible », comme la charte. Aucun texte « ALPIKA » affiché : seulement l'emblème de la montagne.
- **Plaque de Steve** : dalle de planches `WoodPlanks` cerclée de fer `Iron` #2A2D33, 6 × 6 studs (petit plus) ou 8 × 8 (chantier), anneau d'état en `Neon` en retrait du bord, lanterne sur poteau (2 pour le chantier). États : verrouillée = bois `Locked` #7C879B + cadenas, anneau et lanterne éteints ; trop cher = bois #8A5A34, anneau Or #FFC857 faible ; disponible = anneau `Pine` #6EE09A qui respire + lanterne allumée (1 `PointLight`) ; achetée = bois clair #B9824F + tampon « Steve », puis la plaque s'enfonce. Texte et icônes en SurfaceGui.
- **Règle de contraste** : le vert, l'or et la Lueur de la charte font environ 1,5:1 sur la neige ; ils sont toujours bordés de sombre (fer, contour `Night` #1B2A4E).
- **Empreintes** : maillage de chaussure de 1,1 × 1,8 studs en `Neon` `Glow` #6FD0FF (cyan, distinct du bleu des pistes) + contour `Night` ; un pas tous les 3,5 studs ; vague de brillance de l'avatar vers la cible (période 1,2 s), aucune si « réduire les mouvements ».
- **Tenues** : une couleur vive par métier : pisteur `Red`, croix blanche ; moniteur `PisteBlue` ; perchman `Orange` + bonnet ; dameuse `Steel` + bandes `Yellow` ; accueil : doudoune `Night`, Léa au bonnet rouge avec crayon. Prototype : `BodyColors` + un couvre-chef ; vêtements classiques ensuite.
- **Modèles produits (lot P5, 2026-12-07, générés et exportés, pas encore importés)** : `MET_Pad_Small` (490 triangles) et `MET_Pad_Work` (676), `MET_Pad_Footprint_A` (99), `MET_Pad_GuideArrow_A` (38), `MET_Char_Helmet_A` (208), `MET_Char_Goggles_A` (76, se porte sur le casque), `MET_Char_Beanie_A` (238, crayon de Léa en pièce `_Yellow` à part). Fiches dans `assets/models/pads/` et `assets/models/characters/`, planche `docs/reports/art-plaques-tenues-2026-12-07.png`. Écarts assumés avec la fiche §A.5 : la lanterne fait partie du modèle de plaque (pièces `_Timber`, `_Cage`, `_Light`) ; le bois s'appelle `_WoodLight` et passe en matière `Wood` (les planches sont modélisées : `WoodPlanks` doublerait les joints) ; l'anneau `_Ring` est fait de 4 bandes qui passent sous les coins de fer.
- **Plaque d'emplacement (lot P6, 2026-12-07, générée et exportée, pas encore importée)** : `MET_Pad_Spot_A` (928 triangles, budget 1 500) = la plaque 8 × 8 de `MET_Pad_Work` (même `_Ring`, mêmes lanternes) + un pupitre de bois au milieu du bord arrière (plateau incliné à 55° vers l'allée) portant le plan de Steve : papier crème `Paper` #EDE3CF cloué, traits de crayon `Pencil` #4A4F57 (cadre, petite montagne, cercle de l'emplacement, cote, cartouche ; aucun texte). Le pictogramme de la famille se pose par SurfaceGui au centre du cercle (repères dans `assets/models/pads/pad_spot_FICHE.md`). Écarts assumés avec CONSTRUCTION_ENCADREE §6.1 : pupitre en arrière (et non au centre) pour garder la dalle praticable ; papier crème (et non bleu-gris), recolorable par le code.
- Couleur proposée pour les objets d'époque de Steve (télésiège de 1962) : `PaintFir` #3C6B4E (peinture vert sapin), à ajouter à `met_kit.PALETTE` avec le premier modèle qui l'utilise.

## 30. Petits endroits de la construction encadrée (lot P8, B6, 2026-12-07)
Générés, exportés et relus dans Blender ; **pas encore importés dans Studio**. Script `tools/blender/assets_p8.py`, fiches dans `assets/models/buildings/`, planche `assets/models/buildings/p8_sheet.png` (3/4 avant, façade, caméra de construction à 55°, 3/4 arrière, avatar de 5 studs, contour de l'emprise).
- **Règles communes** : chaque modèle remplit l'emprise de `Config/Buildings` (12 × 10, 12 × 6, 16 × 56, 14 × 12 studs), pivot au sol au centre, **boîte englobante centrée sur le pivot** (FinishImport pose le pivot au centre de la boîte), façade vers −Z Roblox. Chacun porte un **panneau de bois vierge** à part, `<Nom>_Sign_WoodLight`, face vers −Z : le mot viendra d'un SurfaceGui (aucun texte en géométrie, §22). Une masse sombre (bois, fer) et une touche chaude (`Light`) par objet (§1, §24).
- `MET_Bld_PhotoSpot_A` (1 704 triangles) : terrasse, grand cadre de bois ouvert sur la montagne, cimier avec l'emblème de montagne blanc (sans texte), sapin et ampoules aux coins, appareil photo d'époque sur trépied.
- `MET_Bld_SkiLockers_A` (1 482) : 10 casiers de bois sur socle de pierre, auvent en appentis enneigé, banc, skis rouges et bleus au pignon (signe distinctif de loin).
- `MET_Bld_SledRun_A` (2 706) : butte de neige damée à couloir creusé, départ en haut à l'arrière (+Z Roblox), plate-forme sur échafaudage avec escalier, portique, barrières, matelas rouges, 2 luges.
- `MET_Bld_MulledWine_A` (2 694) : chalet-comptoir à pignon vers l'allée, volet en auvent avec lambrequin rouge, guirlandes, chaudron pendu à un trépied sur un feu de bûches devant le stand.
- **Nouvelles clés de palette** : `SnowPack` #EEF3FA (matière Snow, **collision activée** : neige sur laquelle on marche, la clé `Snow` reste sans collision) et `Wine` #5A1A26 (surface du vin).

## 31. PNJ modélisés : visiteurs et Léa (lot P9, 2026-12-07)
Demande du créateur après son 2e test PS5 (« PNJ non modélisés »). Générés, exportés et relus dans Blender ; **pas encore importés dans Studio**. Script `tools/blender/assets_p9.py`, fiches `assets/models/characters/npc_*_FICHE.md`, planche `assets/models/characters/p9_sheet.png`, finition Studio `tools/blender/finish_p9_studio.luau` (généré par `make_finish_p9.py`), contrôle des faces `check_normals_p9.py` (0 anomalie).

### 31.1 Décision technique : figurants en MeshParts, sans Humanoid
- **Constat dans le code** : les visiteurs ne sont **pas** des rigs R15 animés. `VisitorController` crée au plus `Economy.Visitors.MaxVisible` (15, D3) figurants **sans Humanoid** (6 Parts soudées à une racine ancrée, déplacée par CFrame à chaque image, skis masqués à pied). L'audit (risque R6) a retenu « PNJ visibles recyclés, sans Humanoid complet ».
- **Retenu** : garder ce principe et remplacer les Parts par **un modèle de MeshParts par archétype**, cloné dans le pool : même coût CPU qu'aujourd'hui (une CFrame par visiteur et par image, aucune physique, aucun Animator), maillages identiques partagés entre clones. Pas de rig R15 + accessoires : un Humanoid par visiteur coûte cher (×15 à ×40), et les vêtements classiques ne donnent pas la silhouette de skieur.
- **Vie sans animation** : les **jambes sont des pièces à part** dont le haut de la boîte est la hanche (même convention que les bras de P7 pour `Props.PoseArm`) : balancement à pied (±25°) et pose assise sur le télésiège (70°) par une simple rotation, les skis suivant la position du pied (spatules baissées de 15°). Planche : colonnes « à pied » et « assis ».
- **Variété** : `Jacket`, `Helmet` / `Beanie` et `SkiBase` sont recolorés par le code (les 6 couleurs de `JACKETS` du contrôleur) ; 4 archétypes × 6 couleurs suffisent pour une foule variée.

### 31.2 Archétypes (une couleur vive par visiteur : la veste)
| Modèle | Silhouette | Triangles | MeshParts | Taille (studs, L × H × P) |
|---|---|---|---|---|
| `MET_NPC_Skier_A` | veste de ski à bande de poitrine sombre, casque + masque, skis 5,6, bâtons | 2 292 | 9 | 3,03 × 5,41 × 5,60 |
| `MET_NPC_Child_A` | 0,68 × l'adulte, tête 1,22 fois plus grosse, casque + masque, pas de bâtons | 2 144 | 8 | 1,84 × 3,85 × 3,13 |
| `MET_NPC_Tourist_A` | doudoune matelassée mi-cuisse, bonnet à pompon et écharpe assortis, lunettes de soleil | 2 420 | 8 | 3,03 × 5,69 × 5,30 |
| `MET_NPC_Expert_A` | veste coque ajustée, casque à visière, sac à dos, skis longs 6,0 | 2 480 | 9 | 2,97 × 5,41 × 6,00 |

- **Budget visiteur : ≤ 2 500 triangles et ≤ 9 MeshParts** (≈ un avatar R15 simple). 15 visibles ≈ 36 000 triangles ; 40 visibles ≈ 100 000 au pire, ramenés par `RenderFidelity = Automatic` au loin. À mesurer en jeu (QA), non vérifié.
- Pièces après finition : `Jacket`, `Helmet` ou `Beanie`, `Skin`, `Gear`, `Lens`, `LeftLeg`, `RightLeg`, `Skis` (`HeldBy = LeftLeg`), `Poles`. Pivot au sol sous les skis, entre les pieds ; attribut `SoleHeight` (0,13 stud, 0,09 pour l'enfant) à retirer à pied ; `PrimaryPart = Jacket` ; aucune collision, `CastShadow = false`.
- Couleurs conseillées : skieur veste des 6 couleurs + casque blanc ou anthracite ; enfant couleurs vives ; touriste doudoune plus douce (crème, rouge, bleu nuit) ; expert orange ou rouge, casque anthracite.
- Restent à faire (non demandés dans ce lot) : moniteur `PisteBlue`, pisteur `Red` à croix blanche, perchman, conducteur de dameuse (§29), et la valise des touristes (§9) si le code montre une arrivée à pied.

### 31.3 Léa (accueil, même finition que Steve et Marcel)
`MET_Char_Lea_A` : 3 970 triangles (budget 4 000), 15 MeshParts, 2,49 × 5,60 × 1,20 studs. Doudoune matelassée `DownNight`, bonnet rouge à revers et pompon, crayon jaune dans le revers au-dessus de l'oreille droite, natte basse au lien rouge, badge vierge sur cordon rouge (prénom par SurfaceGui), après-ski à revers de fourrure crème, porte-bloc dans la main gauche. Bras séparés pour `Props.PoseArm` (`LeftArm`, `RightArm`), mains et porte-bloc tenus (`HeldBy`). Visage tourné vers le joueur (yeux, sourcils, nez, sourire).

## 32. Trois versions par objet (paliers visuels, DEC-056, lot V1, 2026-12-07)
Décision du créateur : chaque objet existe en 3 versions et le passage à la suivante s'achète (plaque « Apparence », `docs/design/PALIERS_VISUELS.md`). **Référence des 3 versions : planche 64** (`assets/references/objets/64_guichet-3-paliers.png`, guichet des forfaits). Planches par objet pour les versions 2 et 3 : 64b et 64c (location), 65 (garage de Steve, utilisée au lot V1), 65b (atelier de réparation), 66 (téléski), 67b (télécabine). Sur ces planches le palier 1 est en bois simple : **la version 1 se déduit de la silhouette, toujours selon la logique « blocs » de la planche 64**. On ne reprend aucun texte ni logo des planches (aucun nom de marque en jeu, DEC-050) : les mots viennent des SurfaceGui.

### 32.1 Ce qui distingue les versions (la version se lit à 30 m et depuis la caméra de construction)
| | Version 1 « blocs » | Version 2 « bois et détails » | Version 3 « réaliste » |
|---|---|---|---|
| Formes | volumes simples : un corps cubique, une dalle de toit plate avec sa couche de neige, ouvertures découpées au carré | **la silhouette définitive** : toit à deux pans avec débord, poteaux et poutres, comptoir, auvent | même silhouette, **volumes enrichis** : piliers de pierre massifs, charpente apparente (consoles, abouts de chevrons, jambes en A sur le pignon), vitrages à petits bois |
| Matières | `SmoothPlastic` uni, **teintes bois** (DEC-077) : bruns unis, un peu de gris pierre et de blanc, **jamais de couleur vive** ; **aucun grain de bois** | matières Roblox (`WoodPlanks`, `Wood`, `Cobblestone`, `Slate`) aux couleurs de la palette (§20), sabots ou soubassement de pierre bas | **textures PBR** (SurfaceAppearance, cartes séparées, images Poly Haven déjà envoyées, §21) sur les grandes surfaces de bois et de pierre ; le reste en matières Roblox |
| Détails | aucun : seulement le panneau vierge (le joueur doit reconnaître l'objet) | détails modélisés simples : 1 à 2 lanternes, enseigne en bois, accessoire principal du métier (casiers, chaudron, skis) ; aucun biseau, aucune guirlande | tous les détails du lot P8 : guirlandes et ampoules, accessoires secondaires (outils, tasses, appareil photo), plantes en bac, congères, stalactites, arêtes biseautées |
| Lumière | aucune touche chaude, ou une seule fenêtre | 1 à 2 lanternes `Light` (contraste chaud/froid du §1) | lanternes ouvragées, ampoules, fenêtres chaudes sur plusieurs faces |
| Budget de triangles | ≤ 30 % de la version 3 (souvent une greybox en Parts, faite par le Lead) | **environ la moitié de la version 3** (30 à 55 % mesurés au lot V1) | budgets du §23 (bâtiment ≤ 10 000, décor ≤ 2 000, viser < 600) |

**Palier 1 « blocs » en couleurs bois (DEC-077, 2026-12-09, décision du créateur)** : blocs lisses couleur bois, bruns unis (`WoodDark` #6B4528, `WoodLight` #8A5A34, `Timber` #4A3020…), un peu de gris pierre (`Stone` #8C8C88) et de blanc (`Snow`, `Plaster`) ; **jamais de bleu, de rouge ni de jaune vifs**, y compris pour l'enseigne (la « seule couleur vive par objet » ci-dessous ne vaut qu'aux versions 2 et 3). Les planches qui montrent un palier 1 en couleurs vives (64, 68, 70, 71, 104 à 108…) ne servent que pour les formes.
**Références série 5** (`assets/references/objets/`, 104 à 115, liste dans le README du dossier) : **la planche 112 (télécabine, `112_telecabine-3-paliers_MODELE-PALIER1.jpg`) est LE modèle du palier 1** (blocs lisses, teintes bois naturelles). Les planches 104 à 111 ont un palier 1 en couleurs vives : **formes seulement**. Planche 106 (kiosque à crêpes) : les drapeaux français sont remplacés par des **fanions de la station**, sans nom de marque (DEC-050). Planche 115 : voir §28.3 (DEC-078).

**Règles communes aux 3 versions** : même emprise et même pivot (boîte englobante centrée, contrôlée par `tools/blender/check_v1.py` : écart de centre 0,000 stud au lot V1) ; mêmes clés solides (`solidParts` inchangé) ; même panneau vierge `<Nom>_Sign_WoodLight` au même endroit ; une masse sombre et une seule couleur vive par objet (§20, §24). Les exceptions (location, grand chalet, dameuse, Marcel, Steve) sont réalistes dès le départ (spec §1).

**Nommage** : version 3 = nom sans suffixe (`MET_Bld_PhotoSpot_A`, déjà importé et branché) ; version 2 = suffixe **`_Look2`** ; version 1 = suffixe **`_Look1`** seulement quand l'Art fournit un modèle (sinon greybox du code). Ces noms se rangent dans `Config/Buildings` en `lookAssets[2]` / `lookAssets[3]`. Le suffixe `_V2`/`_V3` reste réservé aux refontes successives d'un même modèle (location), à ne pas confondre.

### 32.2 Lot V1 (généré, exporté et relu dans Blender ; pas encore importé)
Script `tools/blender/assets_v1.py` (lot `V1` de `build_assets.py`), contrôles `tools/blender/check_v1.py` (faces : 0 anomalie ; garage : 0 intersection avec la dameuse garée, marge de 0,51 stud sous le toit ; emprise identique à la version 3), planche de comparaison `assets/models/buildings/v1_sheet.png` (même angle et même cadrage pour chaque version, dameuse posée dans le garage).

| Objet | Version 1 | Version 2 | Version 3 |
|---|---|---|---|
| Point photo | greybox (Lead) | `MET_Bld_PhotoSpot_A_Look2` 518 tri. | `MET_Bld_PhotoSpot_A` 1 704 (P8) |
| Casiers à skis | greybox | `MET_Bld_SkiLockers_A_Look2` 674 | `MET_Bld_SkiLockers_A` 1 482 (P8) |
| Piste de luge | greybox | `MET_Bld_SledRun_A_Look2` 1 406 (butte identique) | `MET_Bld_SledRun_A` 2 706 (P8) |
| Vin chaud | greybox | `MET_Bld_MulledWine_A_Look2` 920 | `MET_Bld_MulledWine_A` 2 694 (P8) |
| Panneau d'accueil | greybox | `MET_Sign_Welcome_A_Look2` 478 | lot V3 (`MET_Sign_Welcome_A`) |
| Garage de la dameuse (planche 65) | greybox | `MET_Building_GroomerGarage_A_Look2` 1 096 | `MET_Building_GroomerGarage_A` 2 836, 16 MeshParts (UV prêtes pour les textures, finition `tools/blender/finish_garage_v3_studio.luau`) |
| Fanions (emprise proposée 12 × 2) | `MET_Decor_Bunting_A_Look1` 168 | `MET_Decor_Bunting_A_Look2` 272 | `MET_Decor_Bunting_A` 592 |

- Garage, écart assumé avec la planche 65 : la planche ferme les côtés ; le modèle les garde **ouverts** (exigence du code : aucun avatar coincé à côté de la dameuse). Repris de la planche : coffre à outils rouge, étagères, panneau à outils, pneus, jerricans, clé plate blanche (pictogramme, sans texte) sur le bandeau rouge ; en version 3, piliers de pierre, cheminée, fenêtre chaude dans le pignon.
- Nouvelles clés de palette : `FabricBlue` #2F6FD6 et `FabricGreen` #2FA84F (matière Fabric, fanions de toile de la version 3).
- Limite constatée : les versions 3 du lot P8 sont en matières Roblox, sans texture ; l'écart entre leurs versions 2 et 3 tient donc aux détails seulement. Pour l'élargir comme sur la planche 64, le lot V3 posera des SurfaceAppearance (images déjà envoyées) sur leurs pièces `_WoodDark` et `_Stone`, après un recalage des UV à l'échelle réelle (même méthode que le garage : `Asset.uv_scale` de `met_kit`).

### 32.3 Avis sur le kit existant pour le guichet et la buvette
- **Guichet de Steve (`Counter`)** : `MET_Building_TicketBooth_A` (654 triangles, 10,71 × 12,44 × 9,80 studs) a la silhouette d'une version 2 (bois, toit enneigé, lanterne, enseigne rouge à pictogramme), mais c'est une **cabane fermée** : vitre pleine, aucun intérieur, alors que Léa se tient derrière le comptoir (le tapis `CounterMat` est à 4 m, soit 10 studs, derrière le comptoir : il tomberait derrière la cabane). Utilisable tout de suite en version 2 seulement si le Lead recale le tapis à ≈ 1 m derrière la vitre et accepte une Léa vue à travers une vitre. **Recommandé** : une version 2 dédiée (`MET_Building_Counter_A_Look2`, ≈ 1 200 triangles, guichet ouvert avec comptoir, intérieur où se tient Léa, deux lanternes, poteaux à barrière à sangle sombre), tirée du kiosque ; la version 3 suit la planche 64 palier 3 et la planche 32 (lot V3).
- **Vieille buvette (`Cafe`)** : **version 2 = `MET_Building_Cafe_L1`** (cabane de bois, auvent rouge, conduit de poêle, tonneau ; 21,21 × 14,32 studs, tient dans l'emprise 24 × 16) : c'est la lecture la plus juste d'une « vieille buvette » remise en état, et son conduit de poêle va avec le poêle acheté à 8:33. `MET_Building_Cafe_L2` (terrasse, cheminée de pierre, grandes baies, guirlande ; 23,93 × 15,94) est trop riche pour une version 2 : **le garder comme base de la version 3** (textures PBR, soubassement de pierre, lanternes, planche 33). Point à vérifier par le Lead : le pivot des deux modèles est au centre de leur boîte, et non de l'emprise de 24 × 16 (Cafe_L1 est plus petit : centré dans l'emprise, il laisse 1,4 stud libre de chaque côté).

## 33. Contenu V1 : école de ski, terrain des débutants, bar d'altitude, cabane dans les arbres, hôtel, moniteur, inspecteur (lot V1-0, DEC-066, 2026-12-08)
Générés, exportés et relus dans Blender ; **pas encore importés dans Studio**. Même méthode que le village (`tools/blender/village_kit.py`, sorties dans `assets/models/v1/`, fiches `docs/reports/import-v1-*.md`, finitions `tools/blender/finish_v1_*_studio.luau`).
- **École de ski** (`model_v1_school.py`, emprise 48 × 40) : `MET_School_Building_1` fondations, plancher, poteaux, échafaudages et tas du grand chalet aux repères (1 176 triangles) ; `_2` murs, baies chaudes, charpente apparente, casiers à skis bleus, 3 drapeaux vert, bleu, rouge (2 060) ; `_3` toit enneigé, balcon, enseigne vierge sur le garde-corps, pastille du pictogramme, mât du point de rassemblement (2 309). Couleur vive de l'école : **`PisteBlue`** (§29, moniteur en bleu).
- **Terrain des débutants** (`model_v1_beginner.py`) : `MET_School_Ground_A`, butte damée de 100 × 150 studs, pente de **8 %**, stries de damage, balisage à têtes vertes (piste verte = cercle, §24), 2 arches légères (3 796) ; `MET_School_Carpet_A`, tapis de 120 studs à carters jaunes et galerie d'arceaux (2 100). Le relief du jeu n'est pas touché (D2) : la butte est un modèle, comme la piste de luge.
- **Bar d'altitude** (`model_v1_altbar.py`, emprise 32 × 24) : `MET_AltBar_1` terrasse, comptoir, parasols repliés rouges (1 682) ; `MET_AltBar_2` chalet à guichet, poêle, braseros, marmite et bols (2 444).
- Écart signalé : CONTENU_V1 §3.2 « moniteurs en rouge » contre §29 « moniteur `PisteBlue` » ; à trancher par le créateur.
- **Cabane dans les arbres** (`model_v1_treehouse.py`, emprise 24 × 24, planche 14b pour l'usure et l'échelle, lumière chaude de la planche 14) : `MET_Treehouse_1` 3 sapins porteurs (troncs nus jusqu'à 25 studs, couronnes dentelées enneigées), plateforme à 11 studs sur poutres boulonnées, garde-corps, **échelle de corde** (collision = **TrussPart** invisible, l'avatar grimpe), palan et planches de chantier (2 548) ; `MET_Treehouse_2` cabane de vieilles planches **visitable** (porte ouverte, intérieur creux : poêle, coffre de rangement, table du chocolat de Steve, tapis rouge), toit à 40° très enneigé, lanterne allumée (2 220). Repères `Spawn`, `Chest`, `Cocoa`, `InsideZone` + attribut `InsideSize` pour le code.
- **Hôtel** (`model_v1_hotel.py`, emprise 64 × 44, bâtiment fini = palier 3 de la planche 71, terrasse de la planche 11) : `MET_Hotel_1` rez de pierre, perron, piliers d'angle, abouts de solives, **grue à tour jaune** (pièces `Worksite`), échafaudages et tas du grand chalet aux repères (4 332) ; `_2` deux étages de madriers, balcons à balustres découpés, charpente apparente (4 812) ; `_3` toit à 32° débord 2 studs, pignon habillé et balcon des combles, 2 cheminées, porche à pignon, enseigne vierge pendue à une potence, jardinières de sapin, valises, terrasse à parasols (5 934). Toutes les vitres éteintes par défaut (allumées le soir par le code). Rien ne dépasse l'arrière de l'emprise : 5,2 m de marge entre `Hotel_A` et le terrain des débutants.
- **PNJ** (`assets_v1npc.py`, lot V10 de `build_assets.py`, finition `finish_p9_studio.luau`) : `MET_NPC_Instructor_A` moniteur `PisteBlue` à emblème blanc de la montagne (2 296 triangles, 10 MeshParts) ; `MET_NPC_Inspector_A`, inspecteur du Guide des Neiges **provisoire** (long manteau, chapeau, écharpe, lunettes, moustache, **carnet rouge**, 2 460 triangles, 11 MeshParts : 2 de plus que le budget des visiteurs, un seul visible à la fois).
- Nouvelle clé de palette du village : `Rope` #9C8560 (Fabric, sans collision), corde de chanvre ; posée par le script de finition (table `EXTRA`). Nouvelle option du kit : `Cols.add(..., truss=True)` crée une **TrussPart** (tailles multiples de 2 studs).
- **Agrandissements de fin de V1 (lot V1-6, CONTENU_V1 §3.6)**, annexes posées par le code à côté du bâtiment fini (`Config/V1Look`, `SCHOOL_L2` et `HOTEL_L2`), 2 étapes empilées sur le même pivot (générées, exportées, relues dans Blender ; **pas encore importées**) :
  - **École niv. 2** (`model_v1_school_l2.py`, emprise 40 × 28, derrière l'école) : `MET_School_Annex_1` dalle de neige damée, butte des enfants (2 studs, 13 %), 2e tapis roulant à carters jaunes (repères et collisions `Belt_*` comme `MET_School_Carpet_A`), haies de neige taillées, jardin des neiges (bonhomme de neige, plots, cubes de mousse, petit slalom, arche), panneau vierge (3 920 triangles) ; `MET_School_Annex_2` **club des moniteurs**, chalet bas **blanc et bleu** (enduit `Plaster`, pignon, porte et volets `PaintBlue`), enseigne vierge sur l'auvent éclairée chaud, pastille du pictogramme (2 300).
  - **Hôtel niv. 2** (`model_v1_hotel_l2.py`, emprise 48 × 36, à ±62 studs de l'hôtel, symétrique) : `MET_Hotel_Annex_1` aile des suites, rez de pierre, piliers d'angle, 2 étages de madriers à balcons fleuris, toit à 32° à faîtage parallèle à la façade et pignon central (8 312) ; `MET_Hotel_Annex_2` **verrière du spa** adossée au rez (vitrage `GlassDark` à transparence 0,45 posée par la finition : bassin chaud, transats et lampes visibles), 2 bains nordiques en bois chauffés au poêle (3 500). Rien ne sort de l'emprise (la boîte de repli de la verrière en sortait de 6 studs).
  - Nouvelles clés du village (table `EXTRA` des finitions) : `PaintBlue` #2F6FD6 Wood (bois peint des moniteurs), `Water` #3E8DAE Glass (eau chaude).

## 34. Arbre de compétences v2, lot 1 : objets visibles (DEC-074, DEC-080, 2026-12-09)
Générés, exportés et relus dans Blender ; **pas encore importés**. Script `tools/blender/model_tree_lot1.py`, sorties `assets/models/tree/`, planche `assets/models/tree/lot1_sheet.png`, fiche `docs/reports/import-arbre-lot1-2026-12-09.md`, finition `tools/blender/finish_tree_lot1_studio.luau`. Nommage `MET_Tree_<Objet>` ; pivot au centre de la boîte, au sol ; avant vers −Z Roblox (§21).
- **Véhicules** (couleurs gardées : DEC-077 ne vise que les bâtiments de palier 1) : car de Steve `MET_Tree_EmileBus` (rouge et crème des années 1960, capot, chromes, lanterneaux, galerie à skis de bois ; signature de l'Accueil), autocar bleu `MET_Tree_Coach` (3 essieux, toit blanc), bus jaune `MET_Tree_ShuttleBus` (2 portes), minibus blanc à bande verte `MET_Tree_Minibus` (coffre à skis). Formes génériques inventées, aucune marque ni plaque lisible (DEC-050).
- **Signatures** : levier rouge et gyrophare `MET_Tree_RushLever`, gyrophare seul `MET_Tree_Beacon`, lampadaire de piste `MET_Tree_PisteLamp` (mât de bois, projecteur), cloche du guichet `MET_Tree_CounterBell` (bronze, corde). Pièces mobiles en groupes nommés (`Lever`, `Beacon`, `Bell`, `Head`, `Fan`) avec leurs repères d'axe.
- **Accessoires** : kiosque de l'office du tourisme (bois, toit en pavillon, drapeau rouge à montagne blanche), 2 bornes de forfaits habillées de bois (écrans Neon bleu clair), ardoise vierge du plat du jour (texte en SurfaceGui), chaudron de vin chaud (trépied, braises, guirlande), canon à neige **version bois de la planche 111** (tour, tonneau cerclé, hélice), table d'orientation (pilier de pierre, plateau de laiton incliné).
- Nouvelles clés (couleur et matière posées par la finition, table `EXTRA`) : `CarBlue` #2C5AA0 SmoothPlastic, `Screen` #8FD3F5 Neon, `Chalk` #2E3833 SmoothPlastic, `Brass` #B08D57 Metal, `Fire` #FF8A3A Neon.

## 35. Kit village n° 1 : pièces modulaires (DEC-084, 2026-12-09)
Premier kit réutilisable (priorité du créateur : agrandir et améliorer le village). Généré, exporté et relu dans Blender ; **pas encore importé**. Script `tools/blender/model_kit_village.py` (régénérable, rien à la main), sorties `assets/models/kit_village/` (86 FBX, `recipes.json`, `kit_summary.json`), source `assets/blender/kit_village/kit_village.blend`, fiche `docs/reports/import-kit-village-2026-12-09.md`, finition `tools/blender/finish_kit_village_studio.luau`. Planches : `kit_village_pieces.png` (80 pièces étiquetées, avatar de 5 studs), `kit_village_houses.png` (assemblages), `kit_village_street.png` (rue composée avec le kit). Inspirations : planches 43 (kit de façade), 81 (maisons en rondins, pierre, colombages), 112 (palier 1) ; rien de copié.

### 35.1 Grille commune (règle de tous les kits de bâtiments à venir)
| Règle | Valeur |
|---|---|
| Module horizontal | **4 studs** : murs de 8 (plein, fenêtre, porte, vitrine) et de 4 (plein) |
| Étage | **10 studs** ; mur épais de 1 stud |
| Socle de pierre | **1,5 stud** = seuil des portes = dessus des terrasses (`Deck_*`) = haut des marches (`Steps_Stone`) |
| Ouvertures (dans un mur de 8) | fenêtre 3 × 4,5 (de 3,5 à 8) ; porte 4 × 7,5 ; vitrine 6 × 6,5 (de 1,5 à 8) |
| Toits | pente 35°, débords 1,5, neige 0,6 ; portées 16 et 24 ; tronçons de 8 et 4 ; **haut des murs = pivot du toit + 2,05** (place des glaçons sous l'égout) |
| Pivot | **le point d'accroche** : bas de la pièce, au milieu, dans le plan de la face extérieure du mur (extérieur = LookVector, −Z Roblox) ; **une fenêtre, des volets, une porte, une jardinière se posent au même CFrame que leur mur** ; angles : coin extérieur ; toits : plan du mur, faîtage le long du LookVector ; mobilier : centre au sol |
| Points d'accroche nommés | Attachments `Snap_L`, `Snap_R`, `Snap_Up`, `WallTop`, `Ridge`, `Floor`, `Top`, `Bottom`, `Seat`, `Sign`, `Light_*`, `Fire_1`, `Smoke_1`, `Glow` |
| Budgets mesurés | pièces **20 à 364 triangles** (moyenne 145, 80 pièces, 11 625 au total) ; maisons A 5 766, B 5 878, C 9 484 ; palier 1 de A 1 128 ; modules d'étage 4 098 et 4 484 |

Le pivot est forcé par 2 micro-tétraèdres `_Anchor` (boîte symétrique) : `FinishImport` retombe exactement sur l'origine du script.

### 35.2 Contenu
- **Murs** : bois (bardage `WoodDark`, lisses `Timber`), pierre (`Stone`, linteau de bois), crépi à colombages (`Plaster` + `Timber`) × plein 8, plein 4, fenêtre, porte ; vitrines bois et crépi. **Angles** : poteau de bois, pierres de taille alternées. **Socle** 8, 4 et angle ; **bandeau d'étage** 8 et 4.
- **Ouvertures** : fenêtre à croisillon (appui et linteau enneigés), vitrine (tablette), volets ouverts (`Timber`, recolorables), porte en planches, porte vitrée (boutique ou porte-fenêtre), jardinière à petits sapins.
- **Toits** : deux pans (portées 16 et 24, tronçons 8 et 4, bouts à rives et pannes apparentes), croupe (portée 16), appentis, toit vitré de véranda ; pignons bois et crépi ; cheminée de pierre, conduit de poêle.
- **Extérieurs** : marches de pierre, escalier de bois (sol → étage), balcon 8 × 4 sur consoles, garde-corps à balustres découpés 8 et 4, planchers de terrasse 4 × 4 et 8 × 4, pilotis, poteau de porche ; clôture à lisses, palissade, portillon, pilier de pierre ; enseignes **vierges** (murale, potence à 2 faces, éclairée) ; lampadaire de rue, lanterne murale ; table, chaise, banc, parasol, brasero (braises `Fire` en Neon), plaid, guirlande ; auvent rayé ; véranda (poteau, panneau vitré, toit vitré) ; pile de bûches.
- **Palier 1 (DEC-077)** : murs plein 8 et 4, fenêtre et porte découpées au carré, angle, socle, dalle de toit à gradin enneigée, en clés `Block*`.
- **Assemblages d'exemple, faits uniquement de pièces du kit** (fusionnés par matière, 8 à 14 MeshParts) : maison A (bois, pignon sur rue, terrasse à garde-corps), maison B (pierre, faîtage parallèle à la rue, volets vert sapin, bûcher en appentis), maison C (colombages, 2 étages, croupes, balcon, volets sang-de-bœuf, escalier sur palier), maison A au palier 1, **modules d'étage** 20 × 16 et 24 × 16 (VILLAGE_NIVEAUX §5, proposition non validée : à poser sur un rez existant, le code cache l'ancien toit).

### 35.3 Nouvelles clés de palette (couleur et matière posées par la finition, table `EXTRA`)
| Clé | Couleur | Matière | Usage |
|---|---|---|---|
| `Stripe` | #C8282E (défaut) | Fabric | toile rayée des auvents et parasols ; **couleur posée par le code** : rouge #C8282E, vert sapin #3C6B4E ou bleu nuit #2B3A55 |
| `Pane` | #CFE3F0 | Glass | vitrage clair de véranda, transparence 0,45 |
| `Oxblood` | #7B3328 | Wood | bois peint sang-de-bœuf (volets) |
| `PaintFir` | #3C6B4E | Wood | bois peint vert sapin (volets) ; déjà dans `met_kit.PALETTE`, repris dans `EXTRA` |
| `Fire` | #FF8A3A | Neon | braises des braseros |
| `BlockDark` / `BlockLight` / `BlockTimber` / `BlockStone` | #6B4528 / #8A5A34 / #4A3020 / #8C8C88 | SmoothPlastic | palier 1 « blocs » (DEC-077) |

### 35.4 Règles d'usage
- **Village : bâtiments fusionnés** (une recette `Rec` du script = un modèle, une MeshPart par matière) ; le même bâtiment posé plusieurs fois partage ses maillages. L'assemblage par clones dans Studio (`recipes.json`) sert aux essais : 100 à 500 instances par maison.
- Recolorer sans nouveau maillage : `Timber`, `Plaster`, `Concrete`, `Stripe`, `FabricCream`, `Block*`. Les pièces texturées gardent la couleur de leur image (teinte par `SurfaceAppearance.Color`, non vérifiée).
- Règle PS5 du village (`VILLAGE.md` §9, 2 500 à 5 500 triangles par bâtiment) : tenue à peu près par A et B ; C (2 étages, escalier) la dépasse mais reste sous le plafond du §23.
- Kits suivants proposés : intérieurs visibles, étals et présentoirs, kit des pistes (portique en 3 paliers, poteaux et cordons, DEC-078), kit de forêt.

## 36. Arbre de compétences v2, lot 2 : objets visibles restants (DEC-074, DEC-084, 2026-12-09)
Numéroté 36 parce que le §35 est pris par le kit du village n° 1 (travail parallèle). Générés, exportés et relus dans Blender ; **pas encore importés**. Script `tools/blender/model_tree_lot2.py`, sorties `assets/models/tree/`, planche `assets/models/tree/lot2_sheet.png`, fiche `docs/reports/import-arbre-lot2-2026-12-09.md` (table emplacement → modèle), finition `tools/blender/finish_tree_lot2_studio.luau`. Mêmes conventions que le §34 (pivot au centre au sol, avant −Z, une MeshPart par matière, collisions en Parts, repères sous `Markers`).
- **28 modèles `MET_Tree_*` pour 29 emplacements** (14 998 triangles au total, 140 à 1 922 par modèle) : caisse enregistreuse de laiton, thermos à pompe, présentoir de forfaits, râtelier de perches repeintes, haut-parleur à pavillons, fût d'huile, abri de file, moteur révisé vert sapin, plateforme de maintenance, plans de Steve au crayon, pupitre de commande à écran, coussins rouges, caisses de pièces, poêle et conduit de la gare, mange-debout en tonneau, comptoir à crêpes (planche 106, formes seulement), casiers repeints bleus, chambre photo sur trépied, camion plateau des fournisseurs, étagère à casques, pupitre du tampon, carnet de Steve, plateau du serveur, neige tassée, traces de damage, champ de bosses, préchauffeur de dameuse, treuil de rechange.
- **Personnages** : aucun nouveau PNJ ; le saisonnier, le technicien, le photographe et le serveur sont des figurants du lot P9 (`MET_NPC_Tourist_A`, `MET_NPC_Expert_A`, skis masqués) posés sur les repères `Stand` / `Grip` des accessoires. Limite : pas de bras séparés (plateau tenu à la taille). Un lot de PNJ du personnel (planches 124b, 129b) reste à faire si le créateur le demande.
- **Effets** : fumée, vapeur, notes de musique, éclats = repères pour les particules du code (`Smoke_*`, `Steam_*`, `Notes`, `Shine_*`), aucun maillage d'effet ; aucune PointLight ni SpotLight (Neon seulement, décision QA M2 du lot 1).
- **Effets au sol** (neige tassée, traces du matin, bosses) : maillages plats très légers ; le code les aligne sur la normale du relief.
- **Réutilisation (DEC-084)** : caisse, palette, tasse, pupitre, casque et cabine/roues de véhicule sont des fonctions communes du script ; le même pupitre porte le tampon et le carnet de Steve.
- Nouvelles clés (finition, table `EXTRA`) : `PaintGreen` #3C6B4E SmoothPlastic (moteur, camion), `Cocoa` #5C3A24 SmoothPlastic (boissons), `Crepe` #D9A55B SmoothPlastic (crêpes, fromages) ; reprises du lot 1 : `Screen`, `Brass`, `Fire`.

## 37. Ressources CC0, accessoires de rue et dameuse améliorable (DEC-083, DEC-084, DEC-085, 2026-12-09)
Générés, exportés et relus dans Blender ; **pas encore importés**. Deux scripts régénérables : `tools/blender/model_kit_village_props.py` (accessoires et textures du village) et `tools/blender/model_groomer_kit.py` (pièces de la dameuse et bandes damées). Fiches `docs/reports/import-kit-village-props-2026-12-09.md` et `docs/reports/import-groomer-kit-2026-12-09.md`, finitions `tools/blender/finish_kit_village_props_studio.luau` et `tools/blender/finish_groomer_kit_studio.luau`, planches `assets/models/kit_village_props/kit_village_props_sheet.png` et `assets/models/groomer_kit/groomer_kit_sheet.png` (avatar de 5 studs).

### 37.1 Ressources tierces (règle permanente)
- Sources officielles seulement (Poly Haven, Kenney ; Quaternius non téléchargé : parcours d'achat itch.io). Licence CC0 notée dans `assets/thirdparty/LICENSES.md`, index `assets/THIRD_PARTY.md`.
- Fichiers bruts dans `assets/thirdparty/<source>/<pack>/`, **non versionnés** (`.gitignore`), retéléchargeables par `tools/blender/fetch_thirdparty_cc0.py` ; seules les conversions sont versionnées.
- **Tout texte ou marquage d'un scan est effacé** (DEC-050) : monogramme de `wooden_crate_02`, tampons et nom de `CheeseBox_01`.
- Recoloration : gain par canal vers la palette, luminosité du scan gardée. Décimation (Collapse) jusqu'au budget des petits objets.

### 37.2 Accessoires de rue `MET_Prop_*` (9 modèles, 6 054 triangles)
Tonneau, 2 caisses, seau, boîtes à fromage, pile de caisses (scans Poly Haven) ; luge (forme Kenney) ; charrette à bras à bidons de lait et chevalet à bûches avec billot (modélisés). **300 à 760 triangles** par objet (pile composée : 1 979), 1 à 5 MeshParts, pivot au centre au sol, neige sur les dessus.
- **Atlas partagé** `assets/textures/met/kit_village_props/met_props_atlas_{color,normal,roughness,metalness}_1k.png` : une seule SurfaceAppearance (clé `Scan`, #8A5A34 Wood en repli) pour tous les scans, régions de 512 px, marges de 4 px. **30 % de l'occlusion du scan est multipliée dans la couleur** (Roblox n'a pas de carte AO).
- Combinaisons et étals proposés : fiche §« Combinaisons proposées ».

### 37.3 Textures du village (prêtes, pas encore branchées)
| Texture | Clé | 1 image = | Teinte visée |
|---|---|---|---|
| `white_stucco_02` (Poly Haven) | `Plaster` | 1,80 m (6,4 studs) | #ECE6DA (crépi chaud) |
| `dark_planks` (Poly Haven) | sous-faces et rives de toit | 2,00 m (7,1 studs) | #5A3B26 |
Copies `*_1k_met.png` (8 bits, RVB, 1024 px) dans `assets/textures/polyhaven/<id>/`. Branchement dans le kit n° 1 : passe suivante.

### 37.4 Dameuse améliorable : kit de 8 pièces (DAMEUSE_AMELIORABLE §10)
- **Repère commun** : chaque pièce est un Model dont le pivot coïncide avec celui de `MET_Vehicle_Groomer_A` (`piece:PivotTo(groomer:GetPivot())`, rangée dans le Model de la dameuse). Aucune collision propre.
- Pièces : `TrackCleats` (V1), `TillerFast` (V2, gerbe `Spray` cachée), `V8Exhaust` (V3, double échappement chromé), `BladeWide` (L1, 16 studs, vérins `Rams` pour L4), `TillerWings` (L2-L3, ailes repliables autour des repères `Hinge_L/R`, 22 studs dépliées), `FinisherWide` (L3-L4, peigne et rouleau larges), `CabHeated` (C3 : buée `Fog`, radio, voyant, dégivrage), `CabPanorama` (C4 : toit vitré, barre de LED blanches).
- **Budget mesuré** : 208 à 872 triangles par pièce (plafond 1 500) ; dameuse complète **11 968** triangles (plafond 12 000).
- Recoloration : `_Primary` (carrosserie, carters d'aile) et `_Accent` (lame graphite) suivent la couleur choisie par le joueur ; rouge #C8282E seule couleur vive.
- Compatibilité contrôlée par le script (boîtes par îlot de maillage) : aucune intersection avec le treuil PIS-11 ni le gyrophare PIS-03 aux positions de pose indiquées dans la fiche ; la fumée du chauffe-moteur PIS-07 part des repères `Smoke_1/2`.
- **Bandes damées** `MET_GroomerKit_Tracks_W16/W19/W22/W25` (74 triangles chacune, 16 studs de long) avec la texture procédurale **`groom_tracks`** (`assets/textures/met/groom_tracks/`, 1 image = 2,24 m = 8 studs, 32 stries, raccordable).

### 37.5 Nouvelles clés de palette (finitions, table `EXTRA`)
| Clé | Couleur | Matière | Usage |
|---|---|---|---|
| `Scan` | #8A5A34 | Wood | pièces des scans (atlas en SurfaceAppearance) |
| `Chrome` | #D5D9DE | Metal | échappements V8 |
| `LedWhite` | #EEF4FF | Neon | barre de LED et feux C4 |
| `Fog` | #E8EEF3 | SmoothPlastic, transparence 0,55 | buée de cabine (cachée par défaut) |
| `Brass` | #B08D57 | Metal | filaments de dégivrage (reprise du lot 1) |
| `Groom` | #F4F7FB | Snow | bandes damées (texture `groom_tracks`) |
Convention des normales du projet : **OpenGL** (`nor_gl`), jamais DirectX.

## 38. Kit étals et vitrines du village, lot A (DEC-084, DEC-087, DEC-088, 2026-12-09)
Pièces manquantes de `docs/design/VILLAGE_NIVEAUX.md` §5 pour les 3 boutiques niv. 2, d'après les planches 104, 107, 46, 79 et 78. Script `tools/blender/model_kit_shop.py` (module commun `tools/blender/kit_sheet.py`), fiche `docs/reports/import-kit-shop-2026-12-09.md`, planches `assets/models/kit_shop/kit_shop_sheet.png` et `kit_shop_vitrines.png`. Statut : **généré, exporté, FBX relus** ; rien d'importé.

| Objet `MET_KitShop_…` | Triangles | Rôle |
|---|---|---|
| `SkiRack_A` / `_Look2` / `_Look1` | 1 260 / 345 / 200 | râtelier à skis des 3 paliers (planche 104) |
| `SouvenirRack_A` / `_Look2` / `_Look1` | 1 772 / 1 272 / 272 | présentoir de souvenirs des 3 paliers (planche 107) |
| `PostcardSpinner_A` | 856 | tourniquet à cartes, tête tournante (groupe `Spin`) |
| `CheeseShelf_A`, `BreadShelf_A` | 716, 1 280 | étagères de vitrine garnies (meules, pains) |
| `CowBells_8` | 632 | 9 cloches de laiton, module de 8 |
| `CheeseStall_A` | 884 | étal de meules et de bocaux, ardoise vierge |
| `SignOrnate_A` | 902 | enseigne potence à volutes, emblème meule (défaut) ou pain |

Règles propres au kit :
- **Pose** : objets au sol, pivot au centre au sol, avant vers −Z Roblox. Étagères de vitrine **au même CFrame que le mur à vitrine** du kit n° 1 (§35) : leur niveau bas prolonge la tablette de `MET_KitV_Window_Shop`. Cloches et enseigne : plan de la face extérieure du mur.
- **Enseignes et ardoises vierges** (DEC-050) : le texte vient d'un SurfaceGui posé par le jeu (repères `Sign`, `Sign_B`). L'emblème sculpté est un groupe à montrer ou cacher (`CrestCheese`, `CrestBread`).
- **Palier 1** (`_Look1`) : uniquement les clés `Block*`, `White` et `BlockStone` (DEC-077) ; les couleurs vives des planches 104 et 107 ne sont reprises que pour les paliers 2 et 3.
- **Objets souples** (oursons, bonnets, pains) : normales lissées par le script, aucune facette.
- **Nouvelles clés** (table EXTRA de la finition) : `Cheese` #E0A23E, `Bread` #DDA35C, `BreadDark` #B8742F, `Brass` #B08D57 Metal, `KnitRed` #C8282E, `KnitBlue` #2F6FD6, `KnitYellow` #E0B33A, `KnitGreen` #2F8A6A (Fabric), `Plush` #9A6A3E, `PlushCream` #EDE3CF (Fabric), `CardSky` #6E9BDA, `Jam` #7E2430 et `Honey` #D9952B (Glass), `Chalk` #2E3833.

## 39. Kit intérieurs du chalet et de l'auberge, lot B (DEC-084, DEC-087, DEC-088, 2026-12-09)
Intérieurs de `VILLAGE_NIVEAUX` §5 (poêle en fonte, banquettes, grande cheminée de pierre, table du chef), d'après les planches 55 (salon) et 76 (salle d'auberge). Script `tools/blender/model_kit_interior.py`, fiche `docs/reports/import-kit-interior-2026-12-09.md`, planches `assets/models/kit_interior/kit_interior_sheet.png` et `kit_interior_salon.png`. Statut : **généré, exporté, FBX relus** ; rien d'importé.

| Objet `MET_KitIn_…` | Triangles | Rôle |
|---|---|---|
| `Fireplace_Stone` | 798 | grande cheminée de pierre texturée, hotte jusqu'à 12 studs, feu en Neon |
| `Stove_Iron` | 508 | poêle en fonte à porte vitrée, conduit de 10,25 studs |
| `Armchair_Club`, `Sofa_Plaid` | 380, 652 | fauteuil club et canapé 3 places en cuir fauve, plaid rouge |
| `CoffeeTable`, `Rug_8` | 184, 392 | table basse, tapis 8 × 5,6 à franges |
| `Bookcase`, `Buffet` | 720, 552 | bibliothèque (dos de livres vierges), buffet bas |
| `TableLong`, `BenchLong`, `Chair_Inn` | 356, 116, 244 | table du chef 10 × 3,5, banquette 4 places, chaise à barreaux |
| `Chandelier_Antler` | 928 | lustre de 5 bois de cerf, 5 bougies, repère `Mount` au plafond |

Règles propres au kit :
- **Pose** : pivot au centre au sol, façade vers −Z Roblox ; les meubles adossés ont le dos à +Z Roblox. Lustre : pivot au bas, accroche au repère `Mount`.
- **Feu et lumière** : braises et flammes en Neon (`Fire` #FF8A3A), bougies `Light` ; aucune PointLight dans les modèles (repère `Fire` pour le code).
- **Pierre et bois** réutilisent les scans Poly Haven déjà envoyés (§37) : aucune nouvelle image.
- **Nouvelles clés** : `LeatherTan` #8A4A2A (Leather), `Plaid` #A3322B, `PlaidDark` #3B4A3A, `Cushion` #E6DCC6, `RugRed` #7E2E28 (Fabric), `BookRed` #7B3328, `BookGreen` #3C6B4E, `BookNavy` #2E3B5C, `Bone` #D8CBB0, `Brass` #B08D57, `Fire` #FF8A3A (Neon).

## 40. Kit intérieurs, suite, lot C (DEC-084, DEC-087, DEC-088, 2026-12-09)
D'après les planches 55 (chambre, décor), 76 (mezzanine à balustres découpés), 79 (cave d'affinage) et 104 (coin du loueur). Script `tools/blender/model_kit_interior_c.py`, fiche `docs/reports/import-kit-interior-c-2026-12-09.md`, planches `assets/models/kit_interior/kit_interior_c_sheet.png` et `kit_interior_c_rooms.png`. Statut : **généré, exporté, FBX relus** ; rien d'importé. 17 objets, 7 764 triangles (44 à 1 208).

| Objet `MET_KitIn_…` | Triangles | Rôle |
|---|---|---|
| `Bed_Double`, `Nightstand_Lamp`, `Wardrobe` | 504, 408, 216 | lit à colonnes, table de nuit et lampe, armoire (planche 55) |
| `Skis_Wall`, `Frame_L`, `Frame_S` | 164, 120, 120 | skis anciens, cadres à photo VIERGE (`_Picture_Sepia`) |
| `Plant_Pot`, `Sheepskin`, `Lantern_Storm`, `FloorLamp` | 680, 356, 476, 179 | plante, peau de mouton, lanterne tempête, lampadaire |
| `Railing_Carved_8`, `Mezzanine_8`, `Mezzanine_Post` | 940, 200, 44 | mezzanine de la planche 76 : garde-corps à balustres découpés (module 8), plancher 8 × 8 à 12 studs, poteau de fin |
| `CheeseCellar_Rack` | 916 | rayonnage de cave d'affinage, 18 meules (planche 79) |
| `WaxBench`, `HelmetShelf`, `BootRack` | 389, 1 208, 844 | établi de fartage, étagère à casques, râtelier à chaussures (planche 104) |

Règles propres au kit :
- **Balustres découpés** (règle pour tous les balcons à venir) : planches de 1 stud jointives au profil festonné ; les jours en forme de vase naissent entre deux planches voisines (aucun trou percé : polygones simples, peu de triangles).
- **Abat-jour et globes** en `Glass` ambre : ils s'allument la nuit comme les vitres (code des vitres `*_Glass`) ; aucune PointLight.
- **Photos** : aplat sépia vierge, image posée par le jeu (aucun visage ni photo réelle modélisés).
- **Nouvelles clés** : `Duvet` #E8DEC9, `Fleece` #F1EADB (Fabric), `Leaf` #4E7A3A (Grass), `Terracotta` #B0643C, `Sepia` #8A7A62 (SmoothPlastic) ; `Cushion`, `Brass`, `Cheese` reprises des lots A et B.

## 41. Kit des pistes, lot D (DEC-078, DEC-084, DEC-088, 2026-12-09)
D'après les planches 115 (portique et borne des 3 paliers), 133 (arche, bannières, portes de slalom) et 134 (torche, projecteur, lampadaire à bannière). Script `tools/blender/model_kit_slope.py`, fiche `docs/reports/import-kit-slope-2026-12-09.md`, planches `assets/models/kit_slope/kit_slope_sheet.png` et `kit_slope_depart.png`. Statut : **généré, exporté, FBX relus** ; rien d'importé. 15 objets, 6 340 triangles (80 à 1 552).

| Objet `MET_KitSlope_…` | Triangles | Rôle |
|---|---|---|
| `StartGate_A` / `_Look2` / `_Look1` | 1 552 / 640 / 92 | portique de départ des 3 paliers (même emprise, 3 couloirs `Gate_1` à `Gate_3`) |
| `Turnstile_A` / `_Look2` / `_Look1` | 384 / 168 / 80 | borne de forfait à tourniquet tripode (groupe `Arms`) |
| `QueuePost_Red`, `QueueRope_8`, `QueueRope_4` | 280, 272, 272 | file d'attente de DEC-078 : poteau rouge à pommeau de laiton, cordons rouges (entraxe 8 ou 4) |
| `BannerArch_A`, `BannerPole_A`, `SlalomGate_A` | 344, 248, 260 | arche à banderole vierge, bannière sur mât, porte de slalom (`Accent`) |
| `Floodlight_A`, `Torch_A`, `LampBanner_A` | 1 036, 324, 388 | projecteur sur pylône, torche (groupe `Flame`), lampadaire à bannière |

Règles propres au kit :
- **Nom de la station** : les planches montrent un nom et un logo ; dans le jeu, bannières et enseignes sont **vierges** (`_Sign_*`, repères `Sign`, `Sign_B`, `Sign_Back`), le texte vient du SurfaceGui (DEC-050).
- **Bleu nuit des bannières** `BannerNavy` #1E3A78 : couleur d'événement, de signalétique de course et des drapeaux de la mairie (§45) ; jamais comme couleur de façade, de toit ou de menuiserie.
- **Palier 1** : clés `Block*` et `White` uniquement (DEC-077), bornes et portique.
- **Nouvelles clés** : `BannerNavy` (Fabric), `Cord` #9E1F27 (Fabric), `Screen` #4FA3D9 (Neon), `Fire` #FF8A3A (Neon) ; `Brass` reprise.

## 42. Plaque d'achat sculptée, lot E (planche 116, DEC-079, 2026-12-09)
Version unique (palier 3 de la planche) pour toutes les plaques dès le début : `MET_Pad_Ornate_Small` (dalle 6) et `MET_Pad_Ornate_Work` (dalle 8), 1 440 triangles chacune. Script `tools/blender/model_pad_ornate.py`, fiche `docs/reports/import-pad-ornate-2026-12-09.md`, planche `assets/models/pads/pad_ornate_sheet.png`. Statut : **généré, exporté, FBX relus** ; rien d'importé ni branché.
- Bordure de pierre texturée, liseré d'état `_Ring` (Neon) dans la gorge, cadre de laiton, dalle `_WoodLight` centrée (couleur d'état et prix posés par le client), volutes et étoiles de laiton aux coins (le centre reste libre pour le prix), fronton à étoile à l'arrière, 4 piliers à lanternes (`_Light`).
- Contrat identique aux plaques P5 (§29) : mêmes clés, même pivot, même enfoncement de 0,25 stud. Les pas au sol et la flèche ne changent pas ; la ligne lumineuse de la planche n'est pas faite (DEC-079).

## 43. Bâtiments à niveaux : repère `StoreyBase` et toit « Roof » (DEC-087, 2026-12-09)
Règle pour tout bâtiment du village qui peut recevoir un module d'étage (`MET_KitV_Storey_W20` / `_W24`) :
- Repère `StoreyBase` (Attachment de `Markers`) au **milieu du haut des murs du rez**, LookVector = façade ; le module se pose 2 studs plus bas (son repère `Base`).
- **Tout ce qui dépasse le haut des murs** (pans, neige, pignon, rives, glaçons, fenêtre de pignon, cheminée, guirlande de rive) est dans le groupe `Roof` (`<Modèle>_Roof_<Clé>`, guirlande `RoofGarland`) ; **aucune autre pièce** ne contient « Roof » dans son nom (ardoise hors toit : clé `Slate`, même couleur que `Roof`).
- Appliqué à `MET_Village_Shop` et `MET_Village_Resto_1` (à ré-importer : `docs/reports/import-village-niveaux-reimport-2026-12-09.md`).
- Appliqué aussi aux 5 bâtiments du lot G (§45) : repère `StoreyBase` au haut des murs du **dernier** étage ; horloge et clocheton dans `Roof` (`RoofHands`, `RoofBell`).

## 44. Kit de la rue du village, lot F (planches 17, 18, 51, 82, 81 ; DEC-084, DEC-088, 2026-12-09)
19 objets `MET_KitStreet_*` (16 714 triangles) : script `tools/blender/model_kit_street.py`, fiche `docs/reports/import-kit-street-2026-12-09.md`, planches `assets/models/kit_street/kit_street_sheet.png` et `kit_street_rue.png`. Statut : **généré, exporté, FBX relus** ; rien d'importé.
- Lampadaires (planche 17) : `Lamp_Classic`, `Lamp_Double`, `Lamp_Alpine`, `Lamp_Low` ; lanternes hexagonales `_Light` (Neon, aucune PointLight), bannières vierges `_Sign_Fabric`.
- Mobilier (planche 18) : `Planter_Long`, `Planter_Square` (houx `Berry`), `Bench_Cast`, `Bin_Wood`.
- Sol (planche 51), grille de 8 : `Path_Straight_8`, `Path_Paved_8`, `Path_Curve_8`, `Path_Cross_8`, `Curb_Snow_8`, `Wall_Stone_8`, `Steps_Stone_5`.
- Pont et torrent (planche 82) : `Bridge_Stone` (44 × 10, arche de 10, le plus lourd : 4 356), `Torrent_16` (glace et berges, se met bout à bout).
- Maisons (planche 81) : `Mailbox_A`, `WoodShed_A` (bûcher ouvert, bouts de bûches `EndGrain`).
- **Nouvelles clés** : `EndGrain` #C99A62 (Wood, bouts de bûches), `Berry` #9E1F27 (SmoothPlastic, baies de houx).

## 45. Bâtiments du village par le kit, lot G (planches 80, 77, 81_v2 ; DEC-084, DEC-088, 2026-12-09)
12 objets `MET_KitTown_*` (43 388 triangles) : script `tools/blender/model_kit_town.py`, fiche `docs/reports/import-kit-town-2026-12-09.md`, planches `assets/models/kit_town/kit_town_sheet.png` et `kit_town_place.png` (place de la mairie avec le kit de la rue), recettes `assets/models/kit_town/recipes.json`. Statut : **généré, exporté, FBX relus** ; rien d'importé.
- **Méthode** : chaque bâtiment est assemblé avec les pièces du kit n° 1 (§35, chargées sans relancer son pipeline) et 7 pièces nouvelles, puis fusionné par matière. Les pièces nouvelles sont aussi exportées seules : `Belfry` (clocheton, cloche `Bell`), `Clock_Face` (cadran **sans chiffres**, aiguilles `Hands`), `Notice_Board` (liège vierge `_Sign_Cork`), `Flag_Wall` (toile vierge `_Sign_BannerNavy`), `Perron_8`, `Door_Double`, `Wall_Stone_Shop`.
- **Bâtiments** : `TownHall` 24 × 16 (9 970), `ShopChalet_A` 24 × 16 (9 860), `ShopChalet_B` 20 × 16 (9 152), `House_D` 16 × 16 (5 664), `House_E` 24 × 16 (6 274). Tous sous le plafond de §23 (10 000).
- **Économie de triangles** : volets côté rue et sur les côtés visibles seulement, fenêtres arrière sans volets ; palissade et portillon du jardinet de `House_E` posés à part (repère `Garden`).
- **Nouvelles clés** : `Cork` #A8784A (Fabric) ; `Brass` et `BannerNavy` reprises.

## 46. Kit des récompenses : coffres, podium, trophées, lot K (planches 91 et 42 ; DEC-084, DEC-088, DEC-089 à DEC-091, 2026-12-09)
11 objets `MET_KitReward_*` (12 005 triangles) : script `tools/blender/model_kit_reward.py`, fiche `docs/reports/import-kit-reward-2026-12-09.md`, planches `assets/models/kit_reward/kit_reward_sheet.png`, `kit_reward_coffres.png` (chaque coffre fermé puis ouvert) et `kit_reward_podium.png`. Statut : **généré, exporté, FBX relus** ; rien d'importé.

| Objet `MET_KitReward_…` | Triangles | Taille Studio X × Y × Z (studs) | Rôle |
|---|---|---|---|
| `Chest_Pine` | 1 048 | 3,5 × 2,7 × 2,7 | coffre en pin (`Pine`) : petit coffre de la planche 91, bois clair texturé, fer, neige sur le couvercle |
| `Chest_Alpine` | 1 880 | 4,9 × 3,3 × 3,7 | coffre alpin (`Alpine`) : coffre moyen, planches sombres, 4 cerclages rivetés, poignées, cadenas |
| `Chest_Summit` | 2 442 | 5,5 × 4,4 × 4,1 | coffre du sommet (`Summit`) : grand coffre, acajou `WoodRed`, dorures, volutes, flocon doré, pieds boules |
| `Chest_Glow` | 2 774 | 5,9 × 5,4 × 4,3 | **coffre de l'aurore** (`Glow`, DEC-091) : bois laqué `NightWood`, argent, flocon et cimier de cristal Lueur, liserés `Aurora` |
| `Podium_A` | 872 | 19,7 × 3,2 × 7,9 | podium à 3 marches, chiffres 1-2-3 dorés en relief, marches à l'arrière |
| `Trophy_Gold` / `_Silver` / `_Bronze` | 724 chacun | hauteur 2,6 / 2,2 / 1,9 | coupes tournées à anses sur socle, plaque vierge |
| `TrophyTable_A`, `Timer_A`, `Barrier_8` | 148, 313, 356 | — | table à bandeau vierge, chronomètre sur trépied (écrans `Display` vierges), barrière de bois de 8 |

- Les tailles incluent la boîte symétrique `_Anchor` (le cadenas avance : la profondeur Studio est plus grande que la caisse). Les coffres sont des objets « héros » vus en gros plan à l'ouverture : budget 1 500 à 2 900 triangles, au-dessus des 800 d'un petit objet de décor.
- **Le 4e coffre** n'a pas de planche : il prolonge la gradation de la planche 91 (bois simple → fer → or → **argent, nuit et lumière**). Le bleu nuit `NightWood` #1E2A4A, l'argent et la Lueur `Glow` #6FD0FF le rattachent à l'histoire (lueur bleue du sommet) sans reprendre de rareté.
- **Ouverture animable (contrat)** : couvercle = toutes les pièces `_Lid_` (pivot `Hinge`, axe X, 0 à 105°, angle positif) ; cadenas = `_Lock_` (Alpine, Summit, Glow) ; lit lumineux `_Inner_Rarity` (Neon, couleur de la rareté tirée) ; éclats `_Shards_Crystal` (cachés) ; repères `Burst`, `Light`, `Reveal`, `Sparkle_L`, `Sparkle_R`, `Lock`, `Cam`. Attributs `ChestKind`, `LidOpenDeg`.
- **Pas de pièces d'or** dans les coffres (la planche en montre) : un coffre donne une apparence ou des éclats, jamais de l'argent ; le lit lumineux et les éclats de cristal les remplacent.
- **Chiffres du podium** : seul texte modélisé du jeu (chiffres universels, pas une marque, DEC-050). Vu de face, la 2e place est à gauche (+X du modèle), la 3e à droite.
- **Nouvelles clés** (table `EXTRA` de la finition) : `Gold` #E2B03C, `Silver` #D5DBE3, `Bronze` #B0703A (Metal) ; `WoodRed` #6E3222, `NightWood` #1E2A4A (Wood) ; `Rarity` #F2EBD3, `Aurora` #59E8B5 (Neon, couleur posée par le code) ; `Crystal` #BFE9FF (Ice) ; `Display` #0E0F12 (SmoothPlastic) ; `Brass`, `BannerNavy` reprises.

## 47. Traitement visuel des 7 raretés (proposition de l'Art, DEC-091, 2026-12-09 ; à valider, mise en œuvre ui-ux et Lead)
Liste, ordre et couleurs de départ : `Config/Rarities` (source unique). Ce paragraphe dit **comment chaque rareté se voit**, dans l'interface « Carnet de Steve » (DEC-076 : cuir, papier crème, laiton) et dans la scène d'ouverture des coffres (§46). Rien n'est codé ni importé.

### 47.1 Principes
- **La rareté se lit à 3 indices à la fois**, jamais à la couleur seule (daltonisme, écran de télévision) : la couleur, la **forme du cadre** (de plus en plus ouvragé) et le **mouvement** (aucun de Commun à Rare, de plus en plus vivant ensuite). Le nom de la rareté est toujours écrit sous l'objet.
- **Le cadre reste dans la charte** : carte de cuir à coins de laiton ; la rareté s'exprime par une **pierre sertie** en haut du cadre, un **liseré** intérieur et le **fond** de la carte. Le laiton n'est jamais remplacé par du plastique vif.
- **Dans le monde**, un objet de collection posé ne porte **aucun halo permanent** (beauté identique à l'objet gratuit, DEC-087 ; budget PS5) : sa rareté se voit à sa finition (matières, détails) ; seuls Divin et Limited ont un effet discret intégré à l'objet (§47.3).
- **Honnêteté** (ECONOMIE_BOUTIQUE_V2 §2.8) : la couleur de la rareté n'apparaît dans la scène d'ouverture qu'**une fois le couvercle ouvert** ; aucun « faux départ » (une lueur dorée qui retombe en vert est interdite).
- **Contraste** : comme le vert, l'or et la Lueur de la charte (§29), chaque couleur est **bordée de sombre** (#3B2416 brun encre ou #1B2A4E nuit) sur la neige et le papier.

### 47.2 Tableau par rareté (cartes de l'album, vitrine, résultat d'un coffre)

| Rareté | Couleur (départ) | Cadre et pierre | Fond de la carte | Lueur et mouvement (UI) | Ouverture de coffre (scène §46) |
|---|---|---|---|---|---|
| Commun | vert #60BA60 | cuir simple, coins de laiton, pierre ronde verte mate | papier crème uni | aucun | lit `Rarity` vert, PointLight 1 (portée 8), 6 étincelles |
| Rare | bleu #4682DC | + filet de laiton intérieur, pierre ronde bleue facettée (petit reflet blanc) | crème, coin bleu pâle en dégradé (UIGradient 0 → 15 %) | aucun | bleu, PointLight 1,5, 10 étincelles |
| Épique | violet #9650C8 | + coins de laiton ouvragés (volutes, comme les plaques §42), pierre ovale violette | dégradé violet très léger par le bas | reflet lent sur la pierre (un passage toutes les 4 s) | violet, PointLight 2, gerbe courte au repère `Burst` |
| Légendaire | or #E2B03C | double filet doré, pierre taillée en étoile, petit flocon doré en cimier | crème doré (dégradé or 0 → 25 %) | **brillance** : bande de lumière qui traverse le cadre (Offset d'un UIGradient qui glisse, 1,2 s toutes les 3 s), UIStroke or | or, PointLight 2,5, gerbe + 16 étincelles, flocon doré qui monte au repère `Reveal` |
| Mythique | rouge brillant, proposé #E8343F (plus clair et plus saturé que #DC323C de la Config ; « à ajuster », DEC-091) | cadre doré à flammes stylisées aux coins, pierre rubis à 2 tons (#E8343F → #FF7A5C) | dégradé rouge profond → crème | brillance + **pulsation** lente de la pierre (luminosité 85 → 100 %, 1,6 s), UIStroke rouge à dégradé | rouge, PointLight 3, gerbe haute, braises montantes (ParticleEmitter, 20 au plus) |
| Divin | arc-en-ciel doré | cadre d'or à rayons (soleil), pierre de cristal clair qui renvoie les couleurs | crème lumineux, rayons dorés très légers | **arc-en-ciel doré** : UIGradient à 7 clés (or #F0C85A, pêche #F6C3A0, rose #EFB3C8, lilas #CDB8EE, ciel #A9D3F2, menthe #B5E8CF, or #F0C85A), **pastel tiré vers l'or** (saturation 35 à 50 %, jamais un arc-en-ciel criard), Rotation qui tourne (8 s par tour) sur le liseré et la pierre ; brillance or comme Légendaire | lit `Rarity` dont la couleur parcourt les 7 clés (4 s par tour), PointLight or, Beam vertical doré au repère `Burst`, étincelles multicolores (ColorSequence des 7 clés) |
| Limited | noir caméléon brillant | cadre de **fer noirci** à rivets (pas de laiton : il se distingue de tout le reste), pierre d'onyx | noir #141418 grainé (papier assombri) | **caméléon** : liseré et pierre en UIGradient sombre à reflets irisés (violet #4B2A7A, sarcelle #0F6B6B, vert #1F6B3A, cuivre #7A4A22) qui **glisse lentement** (12 s) + un éclat blanc fin en diagonale toutes les 5 s ; étiquette « Limited » et nom de l'événement (sans date ni décompte, ECONOMIE_BOUTIQUE_V2 §2.9) | **pas de coffre** (Limited ne sort jamais d'un coffre) : remise par l'événement, même mise en scène que Divin, en noir irisé |

### 47.3 Effets dans le monde (objets posés), budget PS5
- **Commun à Mythique** : aucun effet ajouté. La différence vient de l'objet lui-même (exemple pour un banc : Commun = autre bois, Rare = coussins et plaid, Épique = fer forgé ouvragé, Légendaire = dorures et lanterne, Mythique = forme unique). Règle pour l'Art : un objet plus rare a **plus de détails et de matières**, pas plus de lumières.
- **Divin** : une seule pièce `_Aurora` (Neon) par objet, dont la couleur parcourt doucement les 7 clés de l'arc-en-ciel doré (un seul script client pour tous les objets Divins posés, 10 mises à jour par seconde au plus, arrêt au-delà de 120 studs).
- **Limited** : matière sombre brillante (`Foil` ou `Glass` sombre, Reflectance 0,2 à 0,3, **à vérifier en qualité basse**) et liseré Neon dont la teinte glisse entre les 4 couleurs irisées (même script que Divin, plus lent). `Highlight` **déconseillé** dans le monde (coût, limite d'instances) : seulement dans l'album ou l'aperçu.
- Aucune PointLight ajoutée par un objet de collection posé (quota de lumières, DEC-082). Commun, Rare, Épique : aucune particule. **À partir de Légendaire** : signatures de §55 (scintillement `Glint` validé, DEC-097 point 8 ; mouvement ; braises Mythiques ; pièce `_Aurora` Divine), avec le budget PS5 de **§55.3**, qui prime sur ce paragraphe.

### 47.4 Faisabilité dans Roblox
- Sûr : `UIGradient` (Color, Transparency, Offset, Rotation animables par TweenService ou Heartbeat), `UIStroke` avec `UIGradient`, `ImageLabel` en 9-slice pour les cadres de cuir, Neon, `ParticleEmitter` avec `ColorSequence`, `Beam`, `PointLight`, `ViewportFrame` (sans lumière dynamique : la couleur Neon y reste visible).
- **À vérifier dans Studio avant de produire** : le rendu des matières `Foil` / `Glass` sombres en qualité basse (Limited) ; l'existence d'une teinte réglable sur `SurfaceAppearance` (sinon, la pièce animée des objets Divins et Limited n'a pas de SurfaceAppearance : seulement Neon et couleur).
- Images à produire par l'Art après validation : 7 pierres (PNG 128², fond transparent), 4 cadres 9-slice (cuir simple, cuir à filet, or ouvragé, fer noirci), 1 texture de papier noir grainé, dans le style des icônes du HUD (§15, `tools/blender/render_hud_icons.py`).

## 48. Kit du télésiège 4 places, lot H (planches 67, 27, 05, 06 ; DEC-056, DEC-077, DEC-084, DEC-088, 2026-12-09)
12 objets `MET_KitChair_*` (13 090 triangles) : script `tools/blender/model_kit_chair.py`, fiche `docs/reports/import-kit-chair-2026-12-09.md`, planches `assets/models/kit_chair/kit_chair_sheet.png` et `kit_chair_ligne.png` (ligne composée). Statut : **généré, exporté, FBX relus** ; rien d'importé.

| Objet `MET_KitChair_…` | Palier 3 / 2 / 1 (triangles) | Rôle |
|---|---|---|
| `Seat_A` (+ `_Look2`, `_Look1`) | 1 640 / 920 / 80 | siège 4 places de 7,6 studs : coussins rouges `SeatRed` et noirs `SeatDark`, garde-corps `Bar` relevable ; banc de bois ; blocs |
| `Pylon_A` (+ 2 paliers) | 1 572 / 468 / 68 | pylône tubulaire, 2 balanciers de 4 galets, échelle, passerelle, protection rouge unie (groupe `Pad`) |
| `StationBottom_A` (+ 2 paliers) | 3 210 / 1 912 / 188 | gare aval 16 × 16 : poulie horizontale, charpente et piliers de pierre, portillons `Gates`, cabine du perchman `Cabin` |
| `StationTop_A` (+ 2 paliers) | 1 956 / 936 / 140 | gare amont 12 × 12 : poulie de retour, même charpente, sans cabine |

- **Grille du télésiège** : câbles à ±5 studs (écart 10), à 20 studs sur les pylônes et à 9,7 studs dans les gares ; pince du siège 8,5 studs au-dessus de son repose-pieds (repère `Grip`, attribut `GripDrop`). −Z Roblox = haut de la ligne (convention de `TrackModels`) ; câble montant à +X. Ces valeurs **remplacent** celles du greybox (`cableOffset` 3,5, `stationCableHeight` 12) : proposition au Lead dans la fiche.
- **Public côté aval** : pour les gares, la face vue par le public est +Z Roblox (l'inverse des bâtiments du village, qui regardent −Z) ; l'enseigne vierge est sous le pignon aval.
- **Paliers** : mêmes emprises et mêmes repères aux 3 paliers ; palier 1 en `Block*` et `White` (DEC-077).
- **Nouvelles clés** : `SeatRed` #C8282E (Fabric), `SeatDark` #1E1F24 (Leather) (noms distincts de `Cushion`, crème, des intérieurs) ; `Screen` reprise du lot D.

## 49. Kit de la forêt et des rochers, lot I (planches 135 et 54 ; DEC-084, DEC-088, 2026-12-09)
20 objets `MET_KitForest_*` (4 935 triangles) : script `tools/blender/model_kit_forest.py` (formes tirées au hasard avec une graine fixe), fiche `docs/reports/import-kit-forest-2026-12-09.md`, planches `assets/models/kit_forest/kit_forest_sheet.png` et `kit_forest_lisiere.png`. Statut : **généré, exporté, FBX relus** ; rien d'importé.

| Objets `MET_KitForest_…` | Triangles | Rôle |
|---|---|---|
| `Rock_S_A/B/C`, `Rock_M_A/B/C`, `Rock_L_A/B/C` | 76 à 116 | rochers isolés à facettes, 3 tailles × 3 variantes (planche 54) |
| `Rock_Cluster` | 454 | amas : un gros bloc et 7 éclats |
| `Cliff_Straight_A/B`, `Cliff_Corner_A/B` | 178 à 264 | falaises de 16 studs bout à bout (bords plats à ±8, repères `End_L`, `End_R`), angles droits |
| `Spur_A` | 118 | éperon de 14 studs (repère `Peak`) |
| `Log_Fallen`, `Stump_Split` | 228, 204 | tronc couché enneigé, souche à racines (planche 135) |
| `Bush_S/M/L` | 533 à 948 | buissons enneigés, sans collision (planche 135) |

- **Style « plat » de la planche 54** : roche `RockFlat` #8C8C88 en **ombrage plat** (facettes visibles, aucun lissage), neige #F4F7FB (clé `Snow`) en calotte qui suit les facettes. Matière Rock de Roblox, aucune SurfaceAppearance.
- **Falaises** : face sculptée vers +Z Roblox, dos plat contre le talus de Terrain (la falaise habille le relief, elle ne le remplace pas, §27).
- **Réutilisation** : tourner et mettre à l'échelle (0,8 à 1,3) les 9 rochers pour en tirer des dizaines sans nouveau maillage (DEC-084).
- **Nouvelles clés** : `RockFlat` #8C8C88 (Rock, ombrage plat), `EndGrain` #C99A62 (Wood), `Shrub` #2C4A33 (Grass) (distinct de `Leaf`, plante d'intérieur).

## 50. Skis de Steve, objets de l'histoire (lot J) et premiers objets Commun du catalogue (DEC-084, DEC-088 à DEC-091, 2026-12-09)
Statut : **généré, exporté, FBX relus** ; rien d'importé. Images dessinées par les scripts (numpy, `tools/blender/tex_tools.py`), aucune ressource extérieure, aucun texte lisible ni logo (DEC-050).

### 50.1 Skis de Steve (skis du joueur, base `PlayerSkis`)
`MET_Skis_Emile` (940 triangles, 1,30 × 0,64 × 5,22 studs) et `MET_Skis_Emile_Pole` (un bâton, 404) ; script `tools/blender/model_skis_emile.py`, fiche `docs/reports/import-skis-emile-2026-12-09.md`, planches `assets/models/skis/skis_emile_*.png`.
- Contrat de `Utilities/SkiModels` : à plat, spatules vers −Z, pivot au centre de la paire **0,05 stud au-dessus de la semelle** (`FinishImport` avec `groundOffset = -0.05`), toutes pièces silencieuses.
- Allure (SCENE_CH02 §7) : bois verni miel, spatule relevée de 0,6 stud, bande rouge signal (groupe `Stripe`), fixations à câble (groupe `Binding`), semelle goudronnée, plaque claire sous le ski droit pour la gravure (groupe `Engraving`, SurfaceGui de l'ui-ux).
- **Règle des skis du catalogue** : un seul modèle ; une apparence = une image 512 × 128 sur la pièce `_SkiTop` (UV dédiées le long du ski) + couleur ou visibilité de `Stripe`. Images : `assets/textures/skis/MET_SkiTop_{Emile,Oak,RedStripe,Fir}.png`.
- Bâtons : modèle à part (repères `Grip`, `Tip`, `Basket`) pour ne jamais finir à plat sous les pieds.

### 50.2 Objets de l'histoire, lot J (planches 85, 84, 52, 86)
10 objets `MET_Story_*` (7 215 triangles) : script `tools/blender/model_kit_story.py`, fiche `docs/reports/import-kit-story-2026-12-09.md`, planches `assets/models/kit_story/kit_story_sheet.png`, `kit_story_objets.png` et `kit_story_vs_planches.png` (planche à gauche, rendu sous le même angle à droite).

| Objet | Triangles | Note |
|---|---|---|
| `Envelope`, `Letter`, `Journal`, `Map`, `Photo` | 24 à 288 | ≈ 2 fois la taille réelle (objets à ramasser) ; lettre, carte, photo : image entière sur la feuille (UV dédiées) |
| `LanternBrass` | 1 120 | lanterne-tempête, verre `LampGlass` (transparence 0,45), flamme `Flame` |
| `OldCabin_1` | 2 432 | cabine verte et crème n° 1, vitres `Glass` (cachées = vestiges), repères `TrackCable`, `HaulCable`, `Door` |
| `Pulley_Bent`, `Motor_Rusty` | 730, 1 712 | morceaux du vieux télésiège à réparer (matière CorrodedMetal) |
| `GlowBeacon` | 555 | support de la Lueur (cairn, mât, lentille `Lens`) ; halo `assets/textures/fx/MET_FX_GlowHalo.png` |

- **Papier ancien** : `PaperOld` #E3D3B0 (revers, enveloppe), feuilles à image `LetterPaper`, `MapPaper`, `PhotoPrint` ; cire `Wax` #9E1E22 ; cuir fauve `LeatherTan` #7A4A2A ; laiton `Brass` #B08D57.
- **Vieille cabine** : bas vert sapin `PaintGreen` #3C6B4E, haut et toit `Cream` #E6DCC3, liserés `Steel` ; le numéro est le seul chiffre modélisé (crème, en relief).

### 50.3 Premiers objets Commun du catalogue (proposition, ids non gelés)
5 modèles (3 294 triangles) : `MET_Decor_FirSmall_Ribbon` (`FirRibbon`), `MET_Decor_Snowman_Knit` (`SnowmanScarf`), `MET_Acc_BeaniePompom`, `MET_Acc_ScarfStripe` (accessoires rigides, repères `HatAttachment`, `NeckAttachment`), `MET_Decor_FlagCloth_A` (toile à UV dédiées posée sur le mât `MET_Decor_FlagPole_A`) ; script `tools/blender/model_catalog_commun.py`, fiche `docs/reports/import-catalog-commun-2026-12-09.md`.
- Drapeaux : `assets/textures/catalog/MET_Flag_{Fir,Snowflake,Mountain}.png` (600 × 400). Particules blanches à colorer par le code : `assets/textures/fx/MET_FX_{SnowSpray,SnowPuff,FrostSparkle,FireworkSpark}.png` (128 × 128).
- Commun = autre couleur ou petit accessoire (§47.3) : banc de bouleau, lanterne basse, volets et auvents, panneaux de bois, guirlandes chaudes sont des recolorations ou des réemplois (table de la fiche).
- **Nouvelles clés** (finition, table `EXTRA`) : `SkiWood`, `SkiTop`, `SkiSole`, `SkiEngrave`, `PaperOld`, `Wax`, `LetterPaper`, `MapPaper`, `PhotoPrint`, `LeatherTan`, `LampGlass`, `FlagCloth`, `FabricFir`, `Straw` ; `Brass` et `PaintGreen` reprises des lots K et de l'arbre.

## 51. Chalets 2 et 3 : « Refuge de la forêt » et « Chalet du lac gelé » (DEC-092, DEC-084, DEC-088, 2026-12-09)
Même méthode que le grand chalet de Steve : un modèle par morceau acheté, tous au **même pivot** (repère `_Anchor`), posés par le code avec un seul `PivotTo`. Bibliothèque commune : `tools/blender/chalet_kit.py` (rondins, murs percés, encadrements d'ouvertures, toits à deux pans enneigés, pignons en planches, garde-corps à planches découpées, palettes de style, sections de fiche).

### 51.1 Chaque chalet plus grand que le précédent (mesuré par Blender)
| Chalet | Boîte commune (studs X × Y × Z Roblox) | Corps | Point le plus haut (base) |
|---|---|---|---|
| Grand chalet de Steve | 64 × 48 × 48 | 44 × 30 | 48 (cheminées) |
| Refuge de la forêt | 72 × 58 × 56 | 52 × 34 | 46 (cheminée) ; **55,6 en Grand lodge** |
| Chalet du lac gelé | 84 × 60 × 64 | 56 × 34 sur pilotis | 47,5 (faîte), 49,2 (cheminée) |

Planche : `assets/models/chalet_lac/chalets_comparaison.png` (silhouettes d'avatar de 5 studs, emprises en rouge).

### 51.2 Refuge de la forêt (7 morceaux, 18 922 triangles en base)
Rondins de bois clair (rough_wood, fil le long du rondin), soubassement de pierre, volets sombres, toit à 42° enneigé avec lucarne, porche à poteaux, grand poêle de faïence crème. Script `tools/blender/model_refuge_foret.py`, fiche `docs/reports/import-refuge-foret-2026-12-09.md`, contrat `assets/models/chalet_refuge/refuge_styles.json`.
- Styles extérieurs : **Rondins bruts** (gratuit) ; **Cabane de trappeur** (bois assombri, volets presque noirs, peaux, bois de cerf, lampes à pétrole, raquettes) ; **Grand lodge** (étage de rondins en plus, baie, balcon à planches découpées, volets vert sapin, rondins miel, pierre claire ; le toit monte de 9,6).
- Styles intérieurs : Salle commune (longues tables, lustres de bois de cerf), Coin du poêle (fauteuils club, tapis rouge, peaux), Scandinave clair (plancher blond, canapés blancs, plantes).

### 51.3 Chalet du lac gelé (6 morceaux, 16 606 triangles en base)
Maison sur pilotis de rondins posée sur la glace, rez en pierre côté rive, bois côté lac, étage en planches, toit à 45° et **grande verrière** de 20 studs de large sur deux niveaux et le pignon, au centre de la façade, terrasse à garde-corps découpé, ponton avec kiosque (chocolat et patins), patinoire ovale, 3 cabanes de pêche peintes (sang-de-bœuf, vert sapin, bleu des moniteurs), pavillon octogonal vitré du « salon des 3 chalets ». Script `tools/blender/model_lac_gele.py`, fiche `docs/reports/import-lac-gele-2026-12-09.md`, contrat `assets/models/chalet_lac/lac_styles.json`.
- Styles extérieurs : **Pêcheur** (gratuit) ; **Maison de verre** (toit plat enneigé à rive d'acier, verrière et mur-rideau vitrés, galets lumineux sur la glace ; cache le morceau 3) ; **Manoir du lac** (2 tourelles de pierre à toit en poivrière d'ardoise, ponton à garde-corps sculpté et lanternes, pierre claire, bois miel, volets bleu nuit).
- Styles intérieurs : Ponton (tables de pêcheurs, poêle de fonte, filet et rames), Salon panoramique (canapés face au lac, **cheminée suspendue**), Grand salon des glaces (**lustres de cristal**, parquet clair, bleu glacier #8EB8D6 et blanc glace #EAF2F8).

### 51.4 Règles des styles (valables pour les futurs chalets)
- **Un style = une palette + un habillage facultatif**, jamais un second modèle complet : la géométrie de base est réutilisée ; un habillage ne contient que ce qui s'ajoute (tourelles, balcon, étage, toit plat).
- Palette par règles sur le nom des MeshParts (1re règle qui correspond) : `tint` (teinte d'une pièce texturée), `maps` (reprendre le bois clair pour éclaircir), `color` (pièce unie), `hide`. Teintes multiplicatives : pour un bois plus clair que la texture, partir de `WoodLight`. Une règle ne vise jamais un nom de morceau (`_Roof_` attraperait aussi la neige du toit) : viser la clé ou le groupe.
- Styles intérieurs : **uniquement** des pièces de kit (lots B, C + 3 nouvelles pièces `MET_KitIn_Fireplace_Hanging`, `MET_KitIn_Chandelier_Crystal`, `MET_KitIn_Oars_Net`), recolorées par clé ; listes de pose dans le JSON du chalet.
- Aucune nouvelle texture : les 3 scans CC0 déjà envoyés (wood_plank_wall, rough_wood, rustic_stone_wall_02).
- Enseignes, bannières et panneaux **vierges** (DEC-050) : le jeu pose emblèmes et textes.
- **Nouvelles clés** (finition, table `EXTRA`) : `Hide`, `Fur`, `Bone`, `Pane` (vitrage clair, transparence 0,45), `Oxblood`, `Crystal` (transparence 0,3), `Float` ; `Brass`, `Fire`, `Cream`, `Straw`, `RugRed`, `PaintFir`, `PaintBlue`, `Ice`, `Rope` reprises.

## 52. Objets Rare du catalogue (proposition, ids non gelés ; DEC-087, DEC-091, 2026-12-09)
Rare = **un accessoire en plus** (§47.3). Script `tools/blender/model_catalog_rare.py`, fiche `docs/reports/import-catalog-rare-2026-12-09.md`, planches `assets/models/catalog/catalog_rare_sheet.png` et `catalog_rare_contexte.png`.

| Objet | Réalisation | Triangles |
|---|---|---|
| `InnFlowerBox` | `MET_Facade_Curtains_A` (rideaux de velours #8E2A2A, embrasses, tringle de laiton, derrière la vitre) + jardinières `MET_KitStreet_Planter_Long` | 556 |
| `LightsIcicle` | `MET_Decor_Garland_Icicle` : module de 8 studs, 12 glaçons `IceLight` bleu pâle (Neon, aucune PointLight) | 430 |
| `ArchGarland` | `MET_Decor_ArchGarland` au CFrame de l'arche d'accueil : festons de sapin, 8 nœuds rouges, spirales sur les poteaux | 1 352 |
| `SkisRetro1960` | `MET_Skis_Retro_Kit` (lanières de cuir, laiton) au CFrame des skis + `MET_SkiTop_Retro1960.png` (noyer, filets crème) | 344 |
| `SkisGlacier` | `MET_SkiTop_Glacier.png` (bleu profond vers blanc glace, givre) | image |
| `TrailFlakes` | `MET_FX_Snowflake6.png` (flocon à 6 branches, 128 × 128) | image |
| `BenchCastIron`, `LampDouble`, `RentalCarved`, `GateBanners` | réemplois des lots C, D et F | — |
| `JacketNight`, `SweaterNordic` | vêtements classiques : **en attente du gabarit officiel** Roblox | — |

- **Nouvelles clés** : `Curtain`, `IceLight` ; `Leather`, `Brass`, `Rope` reprises.

## 53. Chiens de traîneau du Refuge de la forêt (DEC-092, DEC-088, 2026-12-09)
Statut : **généré, exporté, FBX relus** ; rien d'importé. Script `tools/blender/model_sled_dogs.py` (bibliothèque `tools/blender/dog_kit.py`), fiche `docs/reports/import-sled-dogs-2026-12-09.md`, planches `assets/models/animals/sled_dogs_sheet.png`, `sled_dogs_robes.png`, `sled_dogs_chenil.png`. Modélisés par l'Art, aucune ressource extérieure.

| Modèle | Pose | Size Studio (studs) | Triangles |
|---|---|---|---|
| `MET_Animal_SledDog_Lying` | couché (sphinx, tête levée) | 1,65 × 1,88 × 3,34 | 790 |
| `MET_Animal_SledDog_Sitting` | assis | 1,74 × 2,87 × 2,46 | 783 |
| `MET_Animal_SledDog_Standing` | debout, harnais facultatif (groupe `Harness`, caché par défaut ; repère `Tug`) | 0,89 × 2,59 × 3,59 | 1 009 |

- **Chien nordique stylisé** (façon husky, aucune race ni marque copiée) : 1,75 stud au garrot (0,49 m, un tiers de l'avatar), oreilles dressées, queue en panache, masque clair, collier rouge signalétique.
- **Méthode des formes organiques** (réutilisable pour d'autres animaux) : ellipsoïdes et chapelets de boules → metaball (surfaces fondues) → Decimate symétrique au budget (corps ≈ 560 triangles) → robe en 2 MeshParts par règle de dominance (dos sombre, ventre, pattes et masque clairs) → **normales personnalisées du corps entier** sur les deux pièces (ombrage continu à la frontière des couleurs, aucune arête vive) → collier et harnais en **coques** (tranche du corps coupée net, poussée de 0,03 à 0,05 stud). Yeux et truffe posés sur la surface par BVH.
- **Robes par le code** (une couleur de `DogCoat` par chien, aucun nouveau modèle) : gris loup #5A6068, noir et blanc #2E3136, cuivre #8A5333, sable #8C7A63 ; `DogLight` crème #EEE9E0 ; `DogNose` #1E1B1A.
- Repères `Dog_1` à `Dog_8` du chenil **déplacés** (model_refuge_foret.py) : 4 devant les portes, 4 entre la ligne d'attache et les niches tournés vers le traîneau ; aucun chien ne traverse une niche, un piquet, une gamelle ni la corde.
- **Nouvelles clés** (finition, table `EXTRA`) : `DogCoat`, `DogLight`, `DogNose` ; `Fabric`, `Brass` reprises.
- Statiques : une animation squelettique (galop) serait souhaitable pour l'attelage de la balade ; proposition dans la fiche, à décider.

## 54. Objets Épiques du catalogue (proposition, ids non gelés ; DEC-087, DEC-091, 2026-12-09)
Statut : **généré, exporté, FBX relus** ; rien d'importé. Script `tools/blender/model_catalog_epic.py`, fiche `docs/reports/import-catalog-epic-2026-12-09.md`, finition `tools/blender/finish_catalog_epic_studio.luau`, planches `assets/models/catalog/catalog_epic_sheet.png`, `catalog_epic_contexte.png`, `catalog_epic_particules.png`. Épique = **fer forgé et sculpture** (§47.3). Réemploi maximal : 4 des 6 modèles sont des **habillages** posés sur un modèle existant, les 3 images reprennent un modèle existant (skis) ou un effet gratuit.

| Modèle | Objet | Size Studio (studs) | Triangles / budget |
|---|---|---|---|
| `MET_Decor_Deckchair_Plaid` | `DeckchairPlaid` : transat sculpté (pieds tournés, accoudoirs à volute, fronton festonné), plaid écossais, coussin crème | 2,32 × 2,88 × 4,24 | 1 128 / 1 200 |
| `MET_Facade_CafeAlpine_L1` / `_L2` | `CafeAlpine` : fermes de pignon sculptées, lambrequins, épis et pendentifs, sur le café niv. 2 et niv. 3 | 21,72 × 16,51 × 14,32 / 24,72 × 15,85 × 15,94 | 564 / 1 600 chacun |
| `MET_Facade_GroomerHangar` | `GroomerHangar` : portes coulissantes à chevrons sur rail de fer, lanternes ; bois brûlé #4A3B33 (teinte posée par le code) | 20,00 × 20,00 × 28,00 | 1 716 / 2 000 |
| `MET_Acc_HatFur` | `HatFur` : chapka, calotte de cuir #3E2C22, revers et 4 rabats de fourrure #8A6A4E, lacet noué ; repère `HatAttachment` | 1,72 × 1,23 × 1,69 | 736 / 800 |
| `MET_Sign_PisteIron_Frame` | `PisteSignIron` : cadre de fer forgé commun aux 4 panneaux de piste (6 volutes, 2 consoles, bagues, pied de fonte) | 2,93 × 6,88 × 0,88 | 672 / 700 |

- **Règle des habillages** (reprise du lot Rare) : boîte `_Anchor` centrée en plan sur la base, de 0 à la hauteur de la base, donc **même pivot** ; pose par le code `PivotTo(base:GetPivot())`. Attribut `OverlayOf` sur chaque habillage. Les versions « blocs » (palier 1, DEC-077) n'ont pas d'habillage.
- Le panneau garde sa couleur et son symbole (lisibilité, daltonisme) : le fer forgé n'encadre que le bord.
- **Images** dessinées par le script (aucune ressource extérieure) : `MET_SkiTop_Carbon.png` (512 × 128, dessus des skis de Steve, bande `Stripe` cachée), `MET_FX_PaperLantern.png` et `MET_FX_GoldDust.png` (128 × 128, particules `PartyLanterns` et `TrailGoldDust`, mêmes taux que l'effet gratuit).
- **Nouvelles clés** (finition, table `EXTRA`) : `PlaidRed` #9E2B2B, `PlaidGreen` #2F4F3A, `FurHat` #8A6A4E, `LeatherDark` #3E2C22 ; `Brass`, `Iron` reprises.
- `CoatPisteur` (vêtement) : **non produit**, gabarit officiel de vêtement toujours manquant.

## 55. Échelle de prestige des raretés : grille notée, paliers, signature dans le monde (DEC-096, DEC-097, 2026-12-09)
Règle du créateur (DEC-097, obligatoire) : chaque rareté est **nettement au-dessus** de la précédente dans chaque catégorie ; la rareté se voit **dans l'objet lui-même** (travail, matières, lumière), pas seulement par une couleur ou un cadre ; **mouvement seulement à partir de Légendaire** ; un **vrai palier visible entre Rare et Épique** ; « waouh » croissant sur toutes les sensations ; l'objet posé est en partie reconnaissable à sa rareté. Ce paragraphe complète §47 (interface) et **nuance §47.3** (voir 55.3). Outil : `tools/blender/make_prestige_sheets.py` (planches `assets/models/catalog/prestige_<catégorie>.png`, notes `assets/models/catalog/prestige_scores.json`, contrôle automatique des paliers et de l'ordre).

### 55.1 Grille (6 axes, total sur 22)
| Axe | 0 | 1 | 2 | 3 | 4 |
|---|---|---|---|---|---|
| **S** Silhouette et taille | identique à l'objet gratuit | petit détail ajouté | élément visible à 20 studs, proportions changées | silhouette nouvelle : un élément dépasse (étoile, couronne, enseigne en potence, lanternes sur piliers) | forme unique qui domine la scène |
| **D** Détail et matières | recoloration | 1 matière ou couleur nouvelle | accessoire en plus (ruban, coussin, bannière) | travail artisanal : fer forgé, sculpture, ≥ 3 matières | **matières nobles** (or, cristal, laque) + ornement sur toutes les faces |
| **L** Lumière (Neon seulement, aucune PointLight, DEC-082) | aucune | lumière de la base gardée ou recolorée | nouvelles ampoules ou lanterne | la lumière dessine la silhouette (étoile, couronne de lanternes) | lumière animée en couleur (aurore) |
| **P** Particules | aucune | effet de base recoloré | image propre, ou scintillement `Glint` discret (proche seulement) | effet riche (2 émetteurs, retombée, braises proches) | effet permanent animé (aurore, poussière de cristal) |
| **M** Mouvement | statique | flamme qui vacille, cœur qui respire | pièce qui bouge (étoile qui tourne, enseigne qui se balance) | couleur qui parcourt une pièce (`_Aurora`) | forme et couleur animées ensemble |
| **Son** (ui-ux et son ; l'Art propose) | aucun | son propre à la pose ou à l'ouverture | son d'ambiance propre (carillon, crépitement) | — | — |

Pour les **Effets**, D note la richesse de l'image (aucune matière) et n'a pas de minimum ; pour les **Tenues**, lumière et particules ne sont pas exigées à Épique.

### 55.2 Paliers par rareté (total et minimums ; les plages ne se touchent pas)
| Rareté | Total | Minimums | Signature visible **dans le monde** (proposée au créateur) |
|---|---|---|---|
| Commun | 1 à 3 | M = 0, L ≤ 1, P ≤ 1 | autre bois, autre couleur de la palette ; rien qui brille |
| Rare | 4 à 6 | D ≥ 2, M = 0 | **un accessoire textile ou végétal** (ruban rouge, coussin, plaid, guirlande de sapin) |
| *(7 : écart obligatoire Rare → Épique)* | | | |
| Épique | 8 à 10 | D ≥ 3 (fer forgé, sculpture), **lumière ou particules ≥ 2**, M = 0 | **le fer forgé et une lueur chaude** : volutes noires + lanterne ou ampoules ambre #FFB65C |
| *(11 : écart)* | | | |
| Légendaire | 12 à 14 | S ≥ 2, D = 4 (or), lumière ou particules ≥ 2, **M ≥ 1** | **l'or qui scintille** : dorures #E2B03C, une étoile, couronne ou enseigne qui dépasse, cœur `GoldLight` #FFD27A, scintillement `Glint` et un mouvement doux (étoile qui tourne, enseigne qui se balance, flamme) |
| Mythique | 15 à 17 | S ≥ 3 (forme unique), L ≥ 3, P ≥ 3, M ≥ 2, son ≥ 1 | **la braise rouge** : liseré Neon rouge brillant #E8343F, braises proches (20 particules au plus), forme unique, crépitement |
| Divine | 18 à 22 | L = 4, P ≥ 3, M ≥ 3 (pièce `_Aurora`), son 2 | **l'aurore** : pièce `_Aurora` arc-en-ciel doré qui parcourt les 7 clés (§47.2), poussière de cristal, carillon |
| Limited | ≥ 12 | D = 4 (noir caméléon irisé), M ≥ 3 | **le noir irisé** : matière sombre brillante + liseré Neon qui glisse entre violet, sarcelle, vert et cuivre ; étoile de cristal |

Règle d'ordre (contrôlée par le script) : dans une catégorie, le total le plus haut d'une rareté reste **strictement sous** le plus bas de la rareté suivante.

### 55.3 Budget PS5 des signatures (nuance de §47.3, validé (DEC-097 point 8))
- **Aucune PointLight** ajoutée par un objet de collection (inchangé) : la lumière est en Neon (`Light`, `GoldLight`, `_Aurora`).
- **Scintillement `Glint`** (Légendaire et plus) : un seul `ParticleEmitter` par objet, sur l'Attachment `Glint` (`Glint_1`, `Glint_2`, `Glint_L`, `Glint_R` pour les objets doubles), image `MET_FX_FrostSparkle.png` du lot Commun teintée #FFD27A (aucune nouvelle image), `Rate` 1,5, durée 0,6 à 1 s ; activé par le client seulement à moins de 80 studs et en qualité graphique ≥ 4 ; **6 émetteurs actifs au plus** dans la vue. **Validé par le créateur (DEC-097 point 8)**. Remplace, pour Légendaire et au-dessus, « aucune particule permanente » de §47.3 ; Commun, Rare, Épique : toujours aucune particule. Les repères `Glint*` sont sous une Part séparée `Glint` (coupée en qualité basse) ; chaque Légendaire tient son palier même sans lui (12 sans, 14 avec).
- **Mouvement** : un seul script client pour tous les objets posés (10 mises à jour par seconde au plus, arrêt au-delà de 120 studs) : groupes `Star` (rotation lente, 1 tour en 8 s), `HangSign` (balancement ± 4°, 3 s), cœurs `GoldLight` et flammes `Light` (Transparency), pièces `_Aurora` (couleur).
- Mythique : braises 20 particules au plus par objet, 4 objets actifs au plus. Divine : 1 pièce animée par objet.

### 55.4 Notes de tous les objets déjà produits (planches comparatives, 2026-12-09)
Planches : `assets/models/catalog/prestige_{decor,facade,outfit,skis,effect,sign}.png` (chaque objet sous le même angle à côté d'un avatar de 5 studs, trié par rareté, note et « SOUS LE PALIER » sur l'image). Les recolorations non modélisées montrent leur base ; les effets, leur image de particule. Non produits (gabarit de vêtement manquant) : `JacketRed`, `JacketNight`, `SweaterNordic`, `CoatPisteur`, manteau de `CoatLoden`.

| Catégorie | Rareté | Objet | S | D | L | P | M | Son | Total | Palier | Verdict |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Decor | Commun | `BenchBirch` | 0 | 1 | 0 | 0 | 0 | 0 | 1 | 1–3 | ok |
| Decor | Commun | `FirRibbon` | 0 | 2 | 0 | 0 | 0 | 0 | 2 | 1–3 | ok |
| Decor | Commun | `LampLantern` | 1 | 1 | 1 | 0 | 0 | 0 | 3 | 1–3 | ok |
| Decor | Commun | `SnowmanScarf` | 1 | 2 | 0 | 0 | 0 | 0 | 3 | 1–3 | ok |
| Decor | Rare | `BenchCastIron` | 1 | 3 | 0 | 0 | 0 | 0 | 4 | 4–6 | ok |
| Decor | Rare | `LampDouble` | 2 | 2 | 2 | 0 | 0 | 0 | 6 | 4–6 | ok |
| Decor | Épique | `DeckchairPlaid` | 2 | 3 | 0 | 0 | 0 | 0 | 5 | 8–10 | **sous le palier**, et sous `LampDouble` (ordre cassé) |
| Decor | Légendaire | `LampCrown` | 3 | 4 | 3 | 2 | 1 | 0 | 13 | 12–14 | ok |
| Decor | Légendaire | `FirGoldStar` | 3 | 4 | 3 | 2 | 2 | 0 | 14 | 12–14 | ok |
| Facade | Commun | `RentalShutRed` | 0 | 1 | 0 | 0 | 0 | 0 | 1 | 1–3 | ok |
| Facade | Commun | `ShopShutBlue` | 0 | 1 | 0 | 0 | 0 | 0 | 1 | 1–3 | ok |
| Facade | Commun | `CafeAwnStripe` | 1 | 1 | 0 | 0 | 0 | 0 | 2 | 1–3 | ok |
| Facade | Rare | `InnFlowerBox` | 1 | 2 | 0 | 0 | 0 | 0 | 3 | 4–6 | **sous le palier** |
| Facade | Rare | `RentalCarved` | 1 | 3 | 0 | 0 | 0 | 0 | 4 | 4–6 | ok |
| Facade | Épique | `CafeAlpine` | 2 | 3 | 0 | 0 | 0 | 0 | 5 | 8–10 | **sous le palier** |
| Facade | Épique | `GroomerHangar` | 2 | 3 | 2 | 0 | 0 | 0 | 7 | 8–10 | **sous le palier** |
| Facade | Légendaire | `RestoChalet` | 3 | 4 | 3 | 2 | 2 | 0 | 14 | 12–14 | ok |
| Facade | Légendaire | `InnGoldSign` | 3 | 4 | 3 | 2 | 2 | 0 | 14 | 12–14 | ok |
| Outfit | Commun | `BeaniePompom` | 1 | 1 | 0 | 0 | 0 | 0 | 2 | 1–3 | ok |
| Outfit | Commun | `ScarfStripe` | 1 | 1 | 0 | 0 | 0 | 0 | 2 | 1–3 | ok |
| Outfit | Épique | `HatFur` | 2 | 3 | 0 | 0 | 0 | 0 | 5 | 8–10 | **sous le palier** |
| Outfit | Légendaire | `HatTyrol` | 3 | 4 | 2 | 2 | 1 | 0 | 12 | 12–14 | ok |
| Outfit | Légendaire | `CoatLoden` (bâton) | 3 | 4 | 3 | 2 | 1 | 0 | 13 | 12–14 | ok (manteau à venir) |
| Skis | Commun | `SkisOak`, `SkisRedStripe`, `SkisFir` | 0 | 1 | 0 | 0 | 0 | 0 | 1 | 1–3 | ok |
| Skis | Rare | `SkisGlacier` | 0 | 1 | 0 | 0 | 0 | 0 | 1 | 4–6 | **sous le palier**, égal aux Communs (ordre cassé) |
| Skis | Rare | `SkisRetro1960` | 1 | 3 | 0 | 0 | 0 | 0 | 4 | 4–6 | ok |
| Skis | Épique | `SkisCarbon` | 0 | 2 | 0 | 0 | 0 | 0 | 2 | 8–10 | **sous le palier**, et sous `SkisRetro1960` (ordre cassé) |
| Skis | Légendaire | `SkisGoldLeaf`, `SkisIvoryGold` | 3 | 4 | 2 | 2 | 1 | 0 | 12 | 12–14 | ok |
| Effect | Commun | `TrailSnowPuff`, `TrailSparkle` | 0 | 0 | 0 | 1 | 0 | 0 | 1 | 1–3 | ok |
| Effect | Commun | `LightsWarm` | 0 | 0 | 1 | 0 | 0 | 0 | 1 | 1–3 | ok |
| Effect | Rare | `TrailFlakes` | 0 | 1 | 0 | 2 | 0 | 0 | 3 | 4–6 | **sous le palier** |
| Effect | Rare | `LightsIcicle` | 1 | 1 | 2 | 0 | 0 | 0 | 4 | 4–6 | ok |
| Effect | Épique | `TrailGoldDust` | 0 | 2 | 1 | 2 | 0 | 0 | 5 | 8–10 | **sous le palier** |
| Effect | Épique | `PartyLanterns` | 1 | 2 | 1 | 2 | 0 | 0 | 6 | 8–10 | **sous le palier** |
| Effect | Légendaire | `FireGolden` | 3 | 2 | 3 | 3 | 2 | 0 | 13 | 12–14 | ok |
| Effect | Légendaire | `LightsGolden` | 2 | 4 | 3 | 2 | 2 | 0 | 13 | 12–14 | ok |
| Sign | Commun | `FlagFir`, `FlagSnowflake`, `FlagMountain`, `PisteSignWood` | 0 | 1 | 0 | 0 | 0 | 0 | 1 | 1–3 | ok |
| Sign | Rare | `ArchGarland` | 1 | 2 | 0 | 0 | 0 | 0 | 3 | 4–6 | **sous le palier** |
| Sign | Rare | `GateBanners` | 2 | 1 | 0 | 0 | 0 | 0 | 3 | 4–6 | **sous le palier** |
| Sign | Épique | `PisteSignIron` | 1 | 3 | 0 | 0 | 0 | 0 | 4 | 8–10 | **sous le palier** |
| Sign | Légendaire | `ArchLantern` | 3 | 4 | 3 | 2 | 1 | 0 | 13 | 12–14 | ok |
| Sign | Légendaire | `FlagGold` | 2 | 4 | 3 | 2 | 2 | 0 | 13 | 12–14 | ok |

Bilan : 49 objets notés, **13 sous le palier** (8 Épiques sur 8 produits, 5 Rares), **3 ordres cassés** (Decor : Épique 5 ≤ Rare 6 ; Skis : Rare 1 = Commun 1, Épique 2 < Rare 4). Les 12 Légendaires et tous les Communs sont dans leur palier.

### 55.5 Corrections proposées (DEC-096 garde la rareté des objets produits : on **relève l'objet**, sauf avis contraire du créateur)
| Objet | Correction proposée (pièces de kit d'abord) | Note visée |
|---|---|---|
| `DeckchairPlaid` (É) | capote de toile rayée au-dessus du dossier (S3) + lanterne de fer posée sur un tabouret (L2) | 3/3/2/0 = 8 |
| `CafeAlpine` (É) | 2 lanternes de fer forgé aux pignons + ampoules ambre sous les rives (L3) | 2/3/3/0 = 8 |
| `GroomerHangar` (É) | rampe d'ampoules ambre sous l'avant-toit (L3) | 2/3/3/0 = 8 |
| `HatFur` (É) | queue de fourrure qui dépasse (S3) + plaque de laiton (D3) + givre scintillant à l'arrêt (P2) | 3/3/0/2 = 8 |
| `SkisCarbon` (É) | kit carbone : spatule en pointe (S2), plaques et fixations noir et laiton (D3), filet Neon ambre (L2), gerbe noire (P1) | 2/3/2/1 = 8 |
| `TrailGoldDust` (É) | 2 émetteurs (poussière + éclats), `LightEmission` 1 (L2), gerbe plus large (S1) | 1/2/2/3 = 8 |
| `PartyLanterns` (É) | 2 émetteurs (lanternes + étincelles), halo plus fort (L2), lanternes plus grandes (S2) | 2/2/2/3 = 9 |
| `PisteSignIron` (É) | couronne de volutes au sommet du poteau (S3) + petite lanterne de fer (L2) | 3/3/2/0 = 8 |
| `InnFlowerBox` (R) | guirlande de sapin à petites ampoules dans les jardinières (L2) | 1/2/2/0 = 5 |
| `ArchGarland` (R) | ampoules chaudes dans les festons (L2) | 1/2/2/0 = 5 |
| `GateBanners` (R) | fanions et franges sur les bannières (D2) | 2/2/0/0 = 4 |
| `SkisGlacier` (R) | carres de glace translucides (pièce `Ice`, S1, D2) + givre bleu à l'arrêt (P1) | 1/2/0/1 = 4 |
| `TrailFlakes` (R) | second émetteur de poudre (P3) | 0/1/0/3 = 4 |

### 55.6 Interaction, son et regard des visiteurs (DEC-097 point 6, réponses du créateur, 2026-12-09)
Le créateur a validé : une **signature visuelle par rareté sur l'objet posé** (§55.2), des **visiteurs qui voient la rareté, de façon légère**, un **son propre par rareté**, et « plus c'est rare, plus d'effets, de sons et d'interactions » (objet qui réagit à l'approche ou à l'usage ; mouvement dès Légendaire). On s'inspire des conventions du genre (couleur de rareté constante, son qui monte d'un cran à chaque rareté, réaction du public). Rien n'est copié.

**Septième axe, I (Interaction)**, noté à part : il ne compte pas dans le total (les notes de 55.4 restent valables), mais il a un **minimum par rareté**.

| I | Définition |
|---|---|
| 0 | aucune réaction (seul l'usage de base : s'asseoir, éclairer, skier) |
| 1 | **réagit à l'approche** d'un joueur, à moins de 12 studs : la lanterne s'avive, l'étoile accélère, l'enseigne se balance plus fort, un petit jet de `Glint` |
| 2 | **réagit à l'usage** : s'asseoir, passer dessous, poser, skier vite ; la réaction est propre à l'objet (la flamme monte, les lanternes s'allument une à une, une traînée apparaît) |

**Minimums de I** : Commun, Rare, Épique = 0 (aucune réaction, pour garder le palier Légendaire). Légendaire ≥ 1. Mythique ≥ 1 (réaction à l'approche et son). Divine = 2. Limited ≥ 1.

**Son de rareté** (proposé à ui-ux et au son ; joué par le code, aucun fichier son de l'Art) : un **son de pose par rareté**, joué une fois quand le joueur pose ou équipe l'objet, qui monte d'un cran à chaque rareté sur la même famille d'instruments (bois et cloches de montagne, pas de son électronique) :

| Rareté | Son de pose proposé | Son d'ambiance (rayon 20 studs) |
|---|---|---|
| Commun | tapotement de bois | — |
| Rare | bois + une clochette | — |
| Épique | petite cloche de fer forgé | — |
| Légendaire | carillon doré, 3 notes montantes | léger tintement à l'approche (I ≥ 1) |
| Mythique | carillon grave + crépitement de braise | crépitement doux |
| Divine | arpège de harpe et de cloches, comme l'aurore | souffle d'aurore très bas |
| Limited | cloche de cristal à l'envers | — |

**Regard des visiteurs** (léger, proposé au Lead et à ui-ux ; aucun modèle) :
- Commun à Épique : rien. Les visiteurs passent, et la signature de l'objet suffit.
- Légendaire : un visiteur sur cinq qui passe à moins de 15 studs **tourne la tête** 1 à 2 s.
- Mythique : en plus, il s'arrête 2 s, et parfois un **petit pictogramme d'étoile** dorée apparaît au-dessus de lui (style carnet, 1 s).
- Divine et Limited : un visiteur sur trois **prend une photo** (pose existante de `tree/photo_tripod`, sans appareil de marque), et le pictogramme prend la couleur de la rareté.
- Budget PS5 : au plus 3 réactions de visiteurs à la fois dans la vue, et aucune au-delà de 40 studs.

**Interactions proposées pour les 12 Légendaires livrés** (§56, toutes I = 1 ou 2, groupes déjà nommés dans les FBX) :

| Objet | Approche (I 1) | Usage (I 2) |
|---|---|---|
| `FirGoldStar` | l'étoile (`Star`) accélère, `Glint` en gerbe | — |
| `LampCrown` | les 3 lanternes s'avivent (Transparency de `Light`) | — |
| `RestoChalet`, `InnGoldSign` | l'enseigne (`HangSign`) se balance plus fort | les lanternes dorées s'allument quand on entre |
| `CoatLoden` (bâton) | — | la lanterne du bâton s'allume la nuit et quand le joueur s'arrête |
| `HatTyrol` | — | l'edelweiss scintille au saut |
| `SkisGoldLeaf`, `SkisIvoryGold` | — | traînée d'or fine au-dessus d'une vitesse (mêmes taux que l'effet gratuit) |
| `LightsGolden` | les étoiles scintillent en vague | — |
| `ArchLantern` | — | les lanternes des piliers s'allument quand un joueur passe sous l'arche |
| `FlagGold` | l'étoile (`Star`) tourne plus vite | — |
| `FireGolden` | — | effet lancé par l'usage (bouquet) |

**Signatures dans le monde** (complète la dernière colonne de 55.2) : la signature visuelle reste sur l'objet. La rareté se lit aussi par **le son**, par **l'interaction** à partir de Légendaire et par **le regard des visiteurs** à partir de Légendaire, toujours de façon légère. Il n'y a ni halo coloré au sol, ni faisceau, ni contour permanent dans le monde : le contour de couleur de rareté reste réservé au mode construction et au survol (§47).

## 56. Objets Légendaires du catalogue, 12 (DEC-096, DEC-097, 2026-12-09)
Statut : **généré, exporté, FBX relus** ; rien d'importé. Script `tools/blender/model_catalog_legendary.py`, fiche `docs/reports/import-catalog-legendary-2026-12-09.md`, finition `tools/blender/finish_catalog_legendary_studio.luau`, planches `assets/models/catalog/catalog_legendary_{sheet,contexte,particules}.png`. Légendaire = **or, lanterne, silhouette nouvelle, scintillement `Glint`, mouvement doux** (§55.2) ; les 12 sont dans le palier (12 à 14). 10 modèles (10 403 triangles), 5 images dessinées par le script (aucune ressource extérieure).

| Objet (catégorie) | Réalisation | Triangles | Prestige |
|---|---|---|---|
| `FirGoldStar` (Decor) | habillage de `MET_Tree_Fir_L` : étoile d'or à cœur lumineux (groupe `Star`, tourne), ruban d'or, guirlande, 20 boules d'or | 1 032 | 14 |
| `LampCrown` (Decor) | habillage de `MET_Decor_Lamp_A` : couronne à 8 fleurons, bagues d'or, 2 bras à volute et 2 lanternes (1 → 3 lanternes) | 754 | 13 |
| `RestoChalet` (Facade) | habillage de `MET_Village_Resto_1` : **fresque peinte** du pignon (`MET_Facade_RestoFresco.png`, groupe `Roof`), soleil et épi d'or, cadre et cimier dorés de l'enseigne, **enseigne en potence** (groupe `HangSign`, se balance), 2 lanternes dorées | 1 649 | 14 |
| `InnGoldSign` (Facade) | habillage de `MET_Village_Inn_1` : enseigne en potence dorée, fronton doré à étoile, couronnes des lanternes, 2 lanternes dorées | 1 502 | 14 |
| `CoatLoden` (Outfit) | `MET_Acc_GuideStaff` : bâton de guide au dos (`BodyBackAttachment`), corne, écussons d'or, lanterne ; manteau en attente du gabarit | 430 | 13 |
| `HatTyrol` (Outfit) | `MET_Acc_HatTyrol` : feutre loden, cordon, edelweiss d'or lumineux, plume de faisan | 680 | 12 |
| `SkisGoldLeaf`, `SkisIvoryGold` (Skis) | `MET_Skis_Gold_Kit` (spatules et talons gainés d'or, étoiles de spatule, fixations dorées, médaillons) + `MET_SkiTop_GoldLeaf.png` / `MET_SkiTop_IvoryGold.png` | 440 | 12 |
| `FireGolden` (Effect) | `MET_FX_GoldWillow.png` (saule d'or, VelocityParallel) + étincelle de base teintée or | image | 13 |
| `LightsGolden` (Effect) | `MET_Decor_Garland_Star` : module de 8 studs, 7 étoiles d'or, cœurs et ampoules `GoldLight` | 716 | 13 |
| `ArchLantern` (Sign) | `MET_Landmark_WelcomeArch_Lantern` (planche 53) : remplace l'arche, piliers de pierre, linteau doré, grandes lanternes sur les piliers, panneaux vierges `Sign` / `SignBack`, plaque d'altitude vierge | 2 876 | 13 |
| `FlagGold` (Sign) | `MET_Flag_GoldEmbroidered.png` sur la toile du lot Commun + `MET_Decor_FlagPole_GoldTop` (étoile d'or qui tourne, glands d'or) | 324 | 13 |

- **Nouvelles clés** (finition, table `EXTRA`) : `GoldLight` #FFD27A Neon, `Fresco` (blanc, Plaster, ColorMap de la fresque), `Loden` #3F4A3A, `Feather` #8C6A44, `Horn` #D8CBB0 ; `Gold`, `Brass`, `LeatherDark` reprises.
- Groupes animables (§55.3) : `Star`, `HangSign`, `Lights`, `Lanterns`, `Garland`. Repères `Glint` (ou `Glint_1`, `Glint_2`, `Glint_L`, `Glint_R`).


## 57. Animaux de décor animés, planche 163 (DEC-097 point 9, 2026-12-09)
Statut : **généré, exporté, FBX relus** ; rien d'importé (envoi des modèles, images et animations après le « oui » du créateur, DEC-025). Script `tools/blender/model_animals.py`, fiche `docs/reports/import-animaux-2026-12-09.md`, finition `tools/blender/finish_animals_studio.luau`, planches `assets/models/animals/animals_sheet.png`, `animals_closeups.png`, `animals_poses.png`.
- 6 modèles : `MET_Animal_Chamois`, `MET_Animal_Ibex` (bouquetin), `MET_Animal_Fox` (renard assis), `MET_Animal_Marmot` (dressée), `MET_Animal_Birds` (2 mésanges charbonnières et 1 rouge-gorge sur une branche), `MET_Animal_Owl` (chouette type harfang sur une souche). 8 937 triangles en tout ; maillages skinnés de 860 à 2 008 triangles (≤ 2 500 ; oiseaux 1 392 ≤ 1 500).
- Règles : **taille réelle et proportions vraies** (la planche 163 donne les couleurs et les poses, pas ses gros yeux) ; **une MeshPart skinnée par animal** avec une image de couleur 512² peinte par le script (pelage, motifs, bruit de poil ; `TextureID`, pas de SurfaceAppearance) ; socle fixe facultatif en MeshParts de la palette (`Rock`, `Snow`, `Bark`, `WoodLight`, `Fir`, `SnowShade`) ; aucune collision.
- Squelettes simples (7 à 16 os, 3 influences au plus par sommet) et **3 animations en boucle par animal**, nommées `MET_Anim_<Animal>_<Action>` : `Idle` (respiration), `Look` (tête), `Ears` ou `Tail` ; oiseaux `Idle`, `Peck`, `Flutter` (petit envol) ; chouette `Idle`, `Look`, `Blink` (paupières). Seulement des rotations d'os (plus la hauteur du corps pour l'envol) : pas d'échelle animée.
- Lecture par le code : `Idle` en boucle, les autres au hasard toutes les 6 à 15 s, à moins de 80 studs. Aucun son fourni par l'Art.
- À vérifier au premier import : échelle et sens des os d'un modèle skinné (premier du projet), import des animations FBX dans l'éditeur d'animation.

## 58. Kit équipement de ski, planche 151b (DEC-084, DEC-088, 2026-12-09)
4 objets `MET_KitSki_*` (4 342 triangles) : script `tools/blender/model_kit_skigear.py`, fiche `docs/reports/import-kit-skigear-2026-12-09.md`, planche `assets/models/kit_skigear/kit_skigear_sheet.png`. Statut : **généré, exporté, FBX relus** ; rien d'importé.
- Faits (ce qui manquait) : `SkisPlanted_A` (paire dépareillée bleue et orange, bâtons croisés), `SkisPlanted_B` (paire rouge assortie, bâtons appuyés), `BootBench_A` (banc et 8 chaussures), `HelmetBoard_A` (panneau à lattes, 6 casques dont 3 avec masque, 6 masques sur 3 tablettes).
- Réutilisés, non refaits : râteliers à skis (`MET_KitShop_SkiRack*`, `decor/ski_rack`), `WaxBench`, `HelmetShelf`, `BootRack`, `Skis_Wall`. Pas de râtelier à snowboards ni de snowboard (rien au lancement).
- Skis unis à 3 chevrons blancs **génériques**, casques et masques unis : aucun logo ni motif de marque (DEC-050). Chaque couleur de ski est une MeshPart : recolorer dans Studio donne d'autres paires sans nouveau maillage.

## 59. Kit végétation d'hiver, compléments, planche 161 v2 (DEC-084, DEC-088, 2026-12-09)
7 objets `MET_KitVeg_*` (3 051 triangles) : script `tools/blender/model_kit_vegetation.py`, fiche `docs/reports/import-kit-vegetation-2026-12-09.md`, planche `assets/models/kit_vegetation/kit_vegetation_sheet.png`. Statut : **généré, exporté, FBX relus** ; rien d'importé.
- **5 tailles de sapins enneigés** : `FirSnow_XS` (1,5 m, 192 tris, 2 MeshParts) · `MET_Tree_Fir_S` (3 m) · `_M` (5 m) · `_L` (8 m) · `FirSnow_XL` (12 m, 636 tris, 3 MeshParts). XS et XL sortent du même générateur que S, M, L (`assets_p1.fir`).
- **Mélèzes d'hiver dorés** `Larch_S/M/L` (5, 7,8 et 10,8 m ; 486 à 828 tris ; 2 MeshParts) : tronc fin jusqu'à la pointe, verticilles de touffes tombantes, nouvelle clé `Larch` #C8963E (Grass).
- **Herbes sèches** `DryGrass_A` (basse, 134 tris) et `_B` (haute à épis, 187 tris) : clé `DryGrass` #C9A96B (Grass) et petit tas de neige ; 2 MeshParts, sans collision.
- Pièces semées en grand nombre : pas de `_Anchor`, 2 MeshParts (le sapin géant en a 3 : son tronc brun se voit) ; collisions limitées au tronc des grands arbres.

## 60. Cabine de télécabine moderne, planche 153b (et 07) (DEC-084, DEC-088, 2026-12-09)
`MET_KitGondola_Cabin_A` (1 238 triangles, 7 MeshParts) : script `tools/blender/model_kit_gondola.py`, fiche `docs/reports/import-kit-gondola-2026-12-09.md`, planche `assets/models/kit_gondola/kit_gondola_sheet.png`. Statut : **généré, exporté, FBX relu** ; rien d'importé.
- Vérification préalable : la **poulie de renvoi** est déjà visible (gares `MET_KitChair_Station*`, repère `Bullwheel` ; gares de `lift/`) et la **cabine d'opérateur** existe (groupe `Cabin` de `MET_KitChair_StationBottom_A`, cabane du perchman de `lift/`) : non refaites. `MET_Story_OldCabin_1` (vestige) n'est pas touchée.
- Cabine 8 places rouge, vitrage panoramique `GlassDark` (transparence 0,35, faces doublées), 2 vantaux côté +X (extérieur de la boucle), banquettes de bois visibles, porte-skis aux deux bouts, suspente cintrée vers +X, pince à 2 galets. **Repère `Grip`** à 14,6 studs (attribut `GripDrop`), même contrat que les sièges du télésiège. Sans collision (objet mobile).
- Manque encore pour une vraie ligne : la **gare de télécabine** (planche 08, après l'alpha), car le câble des gares du télésiège (9,7 studs) est trop bas pour cette cabine.

## 61. Kit sécurité et balisage, compléments, planche 158b (DEC-050, DEC-084, DEC-088, 2026-12-09)
3 objets `MET_KitSafety_*` (1 282 triangles) : script `tools/blender/model_kit_safety.py`, fiche `docs/reports/import-kit-safety-2026-12-09.md`, planche `assets/models/kit_safety/kit_safety_sheet.png`. Statut : **généré, exporté, FBX relus** ; rien d'importé.
- `RescueSled_A` (764 tris) : traîneau de secours (akja) à coque orange fermée, main courante, sangles, brancards. **Croix blanche sur fond orange** : jamais de croix rouge sur fond blanc (emblème protégé), règle valable pour tout le secours du jeu.
- `SOSPost_A` (356 tris) : borne d'appel à abri enneigé et armoire rouge ; **porte vierge** `_Sign_Red` : « SOS » et pictogramme en SurfaceGui posés par le jeu.
- `DangerPole_A` (162 tris, 2 MeshParts) : jalon à bandes jaunes et noires ; `MET_Sign_Marker_A` ne peut pas l'obtenir par recoloration (une seule pièce `_Accent`, une seule bague blanche).
- Réutilisés, non refaits : filets, matelas de pylône, barrières de file, jalon de piste.

## 62. Échelle de la glisse, lot A (DEC-097 points 15 et 20, 2026-12-09)
3 véhicules de glisse et 1 chien d'attelage animé. Scripts : `tools/blender/model_glisse.py` et `tools/blender/glisse_dog.py`. Fiche : `docs/reports/import-glisse-2026-12-09.md`. Planches : `assets/models/glisse/glisse_*.png`. Statut : **généré, exporté, FBX relus** ; rien d'importé.

| Modèle | Rareté | Triangles | MeshParts | Studio (studs) | Prestige §55 |
|---|---|---|---|---|---|
| `MET_Glisse_Luge_A` | Rare | 1 192 | 5 | 1,42 × 1,52 × 4,5 | 4 |
| `MET_Glisse_Snowboard_A` | Épique | 1 360 | 8 | 1,22 × 0,96 × 5,35 | 8 |
| `MET_Glisse_DogSled_A` | Mythique | 2 792 | 10 | 2,54 × 3,75 × 27,07 (attelage compris) | 16 |
| `MET_Animal_SledDog_Run` | — | 1 009 | 7 | 0,88 × 2,59 × 3,18 (corps) | — |

- Échelle complète : luge (4) < snowboard (8) < skis Légendaires existants (12) < traîneau (16) ; la motoneige existante n'a pas encore de signature Divine (lot à venir). Skis et motoneige ne sont pas refaits.
- **Luge** : patins de frêne cintrés, assise à lattes, corde de tirage. Clés `Primary` (bois #C9A574) et `Secondary` (tissu #B3262E), recolorables par Studio.
- **Snowboard** : fixations à plaque de laiton, dessus peint « artisan » (`MET_BoardTop_Artisan.png`, 512 × 128 : noyer, filets de laiton et de fer, panneau de montagne, volutes, edelweiss) et semelle `BoardBase` #1E1B1A. Aucun nom ni logo (DEC-050).
- **Traîneau à chiens** : bois et cuir, ridelles, lanterne. Le liseré Mythique et les braises (`Ember` Neon #E8343F, 3 repères sur l'hôte séparé `Embers`) suivent le §55.
- **Attelage** : ligne de trait pour 4 chiens dans le modèle (groupe `Gangline`), avec les repères `Dog_WL/WR/LL/LR` et `Tug_*`. Le code pose les chiens.
- **Chien** : `MET_Animal_SledDog_Run` a la même géométrie que les chiens de décor (statiques, sans os). Il a 17 os, 3 animations (Idle, Walk, galop Run) et 3 influences au plus par sommet.
- **Repères communs** : `Seat`, `Passenger` (traîneau), `Runner_*`, `Trail`, `Foot_Front` et `Foot_Back` (snowboard).

## 63. Compagnons, lot B (DEC-097 points 15 et 20, 2026-12-09)
7 compagnons `MET_Companion_*` (11 236 triangles), soit un par rareté, avec 2 au choix pour le Commun. Script : `tools/blender/model_companions.py`. Fiche : `docs/reports/import-compagnons-2026-12-09.md`. Finition : `tools/blender/finish_companions_studio.luau`. Planches : `assets/models/companions/companions_{sheet,closeups,poses}.png`. Statut : **généré, exporté, FBX relus** ; rien d'importé.

| Compagnon | Rareté | Studio X × Y × Z (studs) | Triangles | MeshParts | Signature | Prestige |
|---|---|---|---|---|---|---|
| Lagopède `Ptarmigan` | Commun | 0,76 × 1,24 × 1,84 | 884 | 2 | plumage d'hiver naturel | 2 |
| Hermine `Ermine` | Commun | 0,48 × 0,90 × 2,27 | 1 680 | 2 | pelage d'hiver, bout de queue noir | 2 |
| Marmotte `Marmot` | Rare | 1,00 × 1,03 × 2,49 | 1 928 | 2 | écharpe tricotée rouge peinte | 4 |
| Chouette `Owl` | Épique | 1,02 × 1,59 × 1,06 | 1 390 | 4 | lanterne de fer forgé à cœur ambre | 8 |
| Renard `Fox` | Légendaire | 0,67 × 1,91 × 4,01 | 1 920 | 4 | collier d'or, médaille à étoile qui se balance, `Glint` | 13 |
| Chamois de braise `EmberChamois` | Mythique | 0,82 × 2,84 × 2,51 | 1 622 | 3 | pelage de charbon veiné de braise, cornes et crinière `Ember` | 15 |
| Esprit de l'aurore `AuroraWolf` | Divine | 0,99 × 2,66 × 4,08 | 1 812 | 3 | loup translucide (`Glass` 0,35), crinière `_Aurora` animée | 20 |

- **Méthode** : celle du §57. Chaque compagnon a une MeshPart `_Skin` peinte (512²), un squelette de 8 à 18 os et des animations en FBX séparés : Idle, Walk, Run et Joy pour tous, Fly en plus pour le lagopède et la chouette (30 animations).
- **Reprises** : chouette et chamois reprennent la géométrie de `model_animals.py`. Marmotte et renard sont remodelés à quatre pattes, car la marmotte de décor est dressée et le renard assis.
- **Taille compagnon** : de 0,9 à 2,8 studs de haut à côté d'un avatar de 5 studs, sans socle. Budget : 2 500 triangles et 6 MeshParts au plus (PS5).
- **§2 bis** :
  - tête vers −Z Roblox ;
  - aucun demi-tour ;
  - une **pièce fixe `_Anchor`** (boîte invisible au sol, centrée, non skinnée) dans chaque FBX, pour que le 3D Importer crée la RootPart même sans socle ;
  - pas de `FinishImport` : on mesure sur les MeshParts sans `_Anchor`.
- **Accessoires** : ce sont des MeshParts séparées, skinnées sur le même squelette, avec une clé de couleur chacune :
  - `Iron` et `Light` pour la chouette ;
  - `Gold` et `GoldLight` pour le renard ;
  - `Ember` pour le chamois ;
  - `Aurora` pour le loup.

  C'est la **première fois dans le projet** que plusieurs MeshParts sont skinnées sur un seul squelette ; à vérifier d'abord sur le renard. En repli, une `RigidConstraint` sur l'os.
- **Esprit de l'aurore : loup plutôt qu'aigle**, pour quatre raisons :
  - une silhouette lisible en petit sous tous les angles, alors que des ailes translucides disparaissent ;
  - il marche au sol dans le champ de la caméra ;
  - sa capacité (« emmène jusqu'à un ami ») se lit d'elle-même : il ouvre le chemin ;
  - il réutilise le squelette et les animations des quadrupèdes.
- **Prestige** : la marche n'est pas comptée dans M, car c'est l'usage de base. M note seulement le mouvement en plus : médaille, braises, couleur de l'aurore. Épique et en dessous : aucune particule (§55.3).
- **Lumière** : aucune PointLight posée par l'Art (DEC-082). La lumière éventuelle de la chouette (repère `LightPoint`, os `Body`) est une décision du Lead.

## 64. Coffres de la boutique v2 : modèles d'ouverture (OUVERTURE_COFFRE §12, ECONOMIE_BOUTIQUE_V2 §2.2, 2026-12-09)
4 objets `MET_Chest_<Genre>_A` (5 630 triangles) : script `tools/blender/model_chests.py`, fiche `docs/reports/import-coffres-2026-12-09.md`, planches `assets/models/chests/chests_sheet.png` (fermé et ouvert à 105°, avatar de 5 studs) et `chests_lowq.png` (couleurs plates, approximation de la qualité basse). Statut : **généré, exporté, FBX relus** ; rien d'importé.

| Objet | Triangles | MeshParts | Taille Studio X × Y × Z (studs) | Matières |
|---|---|---|---|---|
| `MET_Chest_Pine_A` | 844 | 4 | 3,52 × 3,02 × 2,65 | pin clair `WoodLight`, fer ; couvercle plat, patins |
| `MET_Chest_Alpine_A` | 1 430 | 6 | 4,56 × 3,36 × 2,86 | `WoodDark`, fer, 3 edelweiss (relief ; celui du couvercle incrusté de `WoodLight`) ; couvercle en voûte |
| `MET_Chest_Summit_A` | 1 534 | 6 | 4,90 × 3,80 × 3,50 | socle et piliers `Stone`, `WoodDark`, argent `Silver`, givre `Snow` ; voûte haute |
| `MET_Chest_Glow_A` | 1 822 | 6 | 5,06 × 4,01 × 3,47 | glace `Crystal` (socle, piliers, couvercle, cimier), `NightWood`, `Silver`, rubans `Aurora` allumés |

- **Crescendo** lisible par trois indices à la fois : taille, silhouette (plat → voûte → voûte haute givrée sur pierre → voûte de glace à cimier) et matière. Règle pour un futur coffre : un cran de plus sur chacun des trois.
- **Contrat** (`ChestOpening`) : pièces `<Modèle>_<Groupe>_<Clé>`, groupes `Base`, `Lid`, `Hinge` (ferrures fixes), `Glow` (lit et fente Neon, éteint #16171D au repos). La finition renomme les pièces (`Base`, `Lid` = Model pivoté sur la charnière, `Glow`, `HingeIron`…), pose l'Attachment `Hinge` et les repères `LidHinge`, `GlowCenter`, `BeamOrigin`, puis range le modèle sous son genre (`MET_Assets.Chests.Pine`…).
- Ces modèles ne remplacent pas les coffres de décor du §46 (kit des récompenses).

## 65. Début premium : gare du téléski, guichet niveau 1, panneau d'accueil v1 (2026-12-10)
Retour d'un essai en partie neuve : la gare du téléski après « Relancer le téléski », le guichet niveau 1 et le panneau d'accueil v1 étaient encore les greybox du code. Script `tools/blender/model_debut_premium.py`, fiche `docs/reports/import-debut-2026-12-10.md`, planche avant / après `docs/reports/img/import-debut-planche-2026-12-10.png` ; généré, exporté et relu, **pas importé**.

| Modèle | Triangles | MeshParts | Size Studio (studs) |
|---|---|---|---|
| `MET_Lift_StationBottom_A_Look1` (plancher de madriers, mât, poulie à rayons à 8 studs, cabane du perchman) | 976 | 9 | 12,06 × 8,27 × 12,00 |
| `MET_Lift_StationTop_A_Look1` (poulie de retour, portique et contrepoids) | 528 | 6 | 9,00 × 8,26 × 9,00 |
| `MET_Building_Counter_L1` (comptoir, vitre à passe-billets, appentis enneigé, lanterne) | 448 | 10 | 8,50 × 9,25 × 9,40 |
| `MET_Building_Counter_Mat_L1` (caillebotis à la place du tapis bleu) | 108 | 2 | 4,00 × 0,20 × 3,00 |
| `MET_Sign_Welcome_A_Look1` (deux rondins, lisses en rondin, planche vierge) | 720 | 6 | 8,90 × 8,58 × 1,40 |

- Palier 1 (DEC-077) : clés `Block*` + `BlockIron` (fer lisse #2A2D33, SmoothPlastic) + `Pane` (vitre claire), neige, **une seule touche chaude par objet** (fenêtre du perchman, lanterne du guichet).
- **Précision du §32.1** : au palier 1, un toit en pente simple (deux pans ou appentis) est permis quand la dalle plate ferait lire un « cube » (retour du créateur du 2026-12-10). Couleurs, matières lisses et absence de grain restent la règle.
- Contrats du code repris : câble des gares à 8 studs et ±2,5 (poulie dont la gorge reçoit les câbles), socles 12 et 9, face clients du guichet à 1,25 devant le point `Counter`, Léa à +2,375, paroi +X pleine pour le calendrier du secret, planche du panneau au même endroit que la version 2.

## 66. Arène d'ouverture des coffres « grotte de glace » et 7 coffres de rareté (DEC-133, 2026-12-10)
Scripts `tools/blender/model_chest_arena.py` (modèles, planches, finition, fiche) et `tools/blender/anim_chest_arena.py` (mouvements), fiche `docs/reports/import-arene-coffres-2026-12-10.md`, planches `assets/models/chest_arena/arena_ice_*.png`, `arena_obsidian.png`, `chests_rarity_sheet.png`, `chests_closeup_sheet.png`, `compare_*.png`. Statut : **généré, exporté, FBX relus** ; rien d'importé.

| Objet | Triangles | MeshParts | Taille Studio X × Y × Z (studs) |
|---|---|---|---|
| `MET_ChestArena_Cave_A` (grotte fermée, socle à gradins, cadre d'or à runes, cercle de runes, arches, cristaux, fissures, rayons) | 9 091 | 20 | 71,00 × 23,03 × 71,00 |
| `MET_ChestArena_Plinth_A` (socle de pierre gravée posé au sol, cloné N fois) | 224 | 3 | 3,00 × 1,90 × 2,60 |
| `MET_ChestArena_ChestKit_A` (gabarit commun + ornements des 7 raretés) | 4 161 | 28 | 7,29 × 5,42 × 4,13 |

**V2 (2026-12-10, soir) d'après les 11 designs du créateur** (`assets/references/coffres-arene-2026-12-10/`) ; planches avant / après / design `compare_*.png`, gros plans `chests_closeup_sheet.png`.
- **Une arène, deux looks** : glace (gradins de glace claire à filets d'or, runes cyan, fissures de givre) et obsidienne pour Limited (noir brillant, filets et **veines violettes lumineuses**, runes violettes) ; le cadre hexagonal reste en or dans les deux ; mêmes MeshParts, la finition recolore (attributs `MET_Obsidian_*`, copie `_Obsidian`).
- **Couleur de la rareté** sur les pièces Neon `Rarity` (plaque du socle, incrustations, anneau du cadre, liseré des socles) et sur le **liseré `Seam`** des coffres.
- **Détails peints = pièces plates** (2 triangles par trait) : runes, gravures de montagnes et de sapins, volutes, fissures de lave ; pas de géométrie lourde. Runes inventées pour le jeu (aucune écriture réelle, aucun logo).
- **Coffres** : même gabarit (caisse 4,4 × 3,0, voûte haute et creuse), 7 pièces partagées + ornements partagés entre paliers ; 1 636 (Commun) à 2 332 (Divin) triangles (budget 2 500), 9 à 14 MeshParts. Commun bois et fer, gemme verte au moraillon ; Rare fer riveté, gemme bleue ; **Épique marbre violet**, ferrures de glace, couronne de cristaux et glaçons ; Légendaire or, couronne à 5 flèches, volutes ; Mythique pierre de lave (`CrackedLava`), fissures lumineuses, cornes, flammes ; Divin nacre et or, ailes, étoile ; Limited obsidienne, éclats, liserés irisés, gemme sertie d'or.
- **Mouvements** (`assets/animations/coffres/*.json`, aperçus MP4 refaits en V2) : `land`, `idle` (boucle), `open`, plus forts et plus longs avec la rareté ; rejoués par le code (CFrame), pas de squelette.

## 67. Paliers manquants de la V1 : tapis roulant 1 et 3, canon à neige 1, location 1, ligne du téléski 1 (2026-12-10)
Script `tools/blender/model_palier1_bois.py`, fiche `docs/reports/import-palier1-bois-2026-12-10.md`, planches `docs/reports/img/import-palier1-bois-*-2026-12-10.png` (avatar de 5 studs) ; généré, exporté et relu, **pas importé**.

| Modèle | Planche | Triangles | MeshParts | Size Studio (studs) |
|---|---|---|---|---|
| `MET_School_Carpet_A_Look1` (bordures et carters en blocs, portique à socles de pierre, tunnel de cadres à dalles plates en escalier) | 114 | 2 072 | 11 | 11,00 × 14,00 × 134,00 |
| `MET_School_Carpet_A_Look3` (portique de bois sur piliers de pierre, galerie vitrée en berceau, lanternes, guirlandes) | 114 | 5 506 | 14 | 11,00 × 14,00 × 134,00 |
| `MET_Equip_SnowCannon_A_Look1` (tour de blocs, fût octogonal, buse grise, gyrophare chaud) | 111 | 736 | 12 | 5,60 × 9,51 × 7,47 |
| `MET_Building_Rental_L1_Look1` (cabane de blocs à pignon, grand comptoir ouvert, étagères de matériel) | 31, 64b | 1 028 | 13 | 17,34 × 13,22 × 13,49 |
| `MET_Lift_Pylon_A_Look1` (mât de bois, matelas sable, galets à 12,3) | 66 | 388 | 7 | 6,60 × 12,18 × 2,80 |
| `MET_Lift_TBarHanger_A_Look1` (perche : pince, ressort, barre en T) | 66 | 68 | 4 | 1,80 × 5,40 × 0,60 |

- **Contrat avant la forme** : chaque version reprend le pivot, la boîte et les repères du modèle déjà branché (tapis : `CARPET_MARKS` et boîte `_Anchor` de `MET_School_Carpet_A` ; canon : `HeadPivot`, `Nozzle`, `FanAxis`, groupes `Head`, `Fan` de `MET_Tree_SnowCannon` ; ligne du téléski : appui du câble à 12,3 et ±2,5, perche pendue 5 studs sous le câble). Une version de palier se remplace sans toucher au code des routes ni des animations.
- **Palier 1** (DEC-077) : nouvelle clé `BlockSand` (#C4A06E, SmoothPlastic) pour les planches d'enseigne vierges et les matelas de protection, à la place du rouge et du jaune des planches. Les emplacements de couleur (`Primary`, `Secondary`, `Accent`) restent bruns par défaut au palier 1.
- **Palier 3** du tapis : textures déjà envoyées seulement (`rough_wood`, `wood_plank_wall`, `rustic_stone_wall_02`), vitres claires `Pane` (transparence 0,45), une guirlande et deux lanternes pour la nuit (DEC-103).
- Nommage des versions (convention du lot V1) : 3 = sans suffixe, 2 = `_Look2`, 1 = `_Look1`. **Exception** : le tapis existant `MET_School_Carpet_A` est déjà le palier 2 en jeu, d'où `_Look3` pour le palier 3 ; et `MET_Lift_Pylon_A` (sans suffixe) est le pylône du téléski restauré, pas la version 3 de `MET_Lift_Pylon_A_Look1`.
