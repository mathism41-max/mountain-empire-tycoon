# Art Bible — Mountain Empire Tycoon

Propriétaire : art-director · Dernière mise à jour : 2026-12-06 · Statut : **v0.1 — exigences tirées de la première série de planches du propriétaire**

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
Référence : planches 01 « Gestion & Tycoon », 02/03/04/05 « UI/UX ».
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

## 19. Questions ouvertes pour le propriétaire
1. **Saisons** : les planches montrent des variations « Saisons & Ambiances » alors que la vision dit « hiver permanent ». Proposition : rester en hiver, avec des variations de météo et d'heure seulement. À confirmer.
2. **Logo** : le logo des planches varie (blanc, ou doré avec contour). Lequel sert de base au logo officiel ?
3. **Monnaie affichée** : les planches montrent « $ ». Garder une monnaie fictive propre au jeu (proposition) ou le symbole $ ?
