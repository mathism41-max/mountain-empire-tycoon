# Interface : paliers de beauté et niveaux des commerces du village (DEC-087)

Propriétaire : ui-ux · Relecteur : lead-luau-developer · Dernière mise à jour : 2026-12-09 · Statut : **généré** (stylua, `check_top_locals`, `rojo build` ; `BeautyTierUi.spec` écrite, non exécutée ; rien de vérifié en jeu).

Sources : `docs/design/BEAUTE_QUI_RAPPORTE.md` (§2, §3), `docs/design/VILLAGE_NIVEAUX.md` (§1, §2, §4), contrats `Types/Beauty`, `Types/VillageLevels`, `ClientContract` (attributs `BeautyTier<Lieu>`, `BeautyNeed<Lieu>`, `BeautyEarn<Lieu>`, `VillageLevels`). Style : fenêtres existantes (Carnet d'Émile, DEC-076), aucun nouvel écran.

## 1. Règle d'affichage
Chaque chiffre de beauté dit **ce qu'il fait** (« clients sur 100 ») et **ce qu'il rapporte en ce moment** (« ≈ +9 €/min », moyenne des 5 dernières minutes publiée par le serveur). Jamais la couleur seule : étoiles (forme) + nom du palier + phrase.

| Palier | Étoiles | Clients en plus sur 100 |
|---|---|---|
| Coquet | ★☆☆☆ | 1 |
| Charmant | ★★☆☆ | 2 |
| Superbe | ★★★☆ | 4 (un bâtiment du lieu en version « Bois » ; village : un commerce au niveau 2) |
| Carte postale | ★★★★ | 6 (version « Réaliste » ; village : un commerce au niveau 3) |

## 2. Où ça se voit
| Endroit | Ce qui s'affiche | Module |
|---|---|---|
| Ma station › Station, carte Beauté | Titre « Beauté 87 · rapporte ≈ +14 €/min » ; 4 lignes (Pied des pistes, Location, Café, Village) : jauge, valeur, étoiles ; dessous, le lieu mis en avant : « Café · Superbe : +4 clients sur 100 prennent un chocolat (≈ +9 €/min) » puis ce qu'il lui manque (« Passe un bâtiment du café en version « Réaliste » pour Carte postale », ou « Encore 7 beauté pour Charmant : décore autour »). Lieu mis en avant : contour et nom Lanterne. | `StationBoardView`, `StationPanel.Report`, `BeautyTierRules` |
| Bannière de palier (`ProgressEvent BeautyTier`) | Carte titrée « ★★★☆ Superbe ! », texte « Café : +4 clients sur 100 prennent un chocolat » ; étincelles et ding existants (`PlaceBeauty100`) ; file `Notices` (attend la fin d'une cinématique). Remplace « Lieu magnifique ! » quand les paliers existent. | `BeautyUi` |
| Aperçu de pose d'une décoration | « +22 Beauté (Café) · Charmant ! », « · encore 5 pour Superbe », « · Superbe avec la version « Bois » ». | `BuildCatalog`, `BeautyTierRules.PreviewSuffix` |
| Plaque `Village_N<n>` au sol | Nom court (≤ 18 car.), prix, ligne d'état « 30 sur 100 · 2,50 € » (1re étape d'un niveau en 2 : « Étape 1/2 · moitié du gain ») ; grise : « 15 000 clients » ; icône du commerce (café, boutique, restaurant). Refus « Locked » : « Pas encore : accueille 15 000 clients pour ouvrir ce niveau. » | `Strings.PadName`, `VillageText.PadEffect`, `VillageLevelText`, `PadGuide` |
| Après l'achat (`ProgressEvent VillageLevel`) | Carte titrée « Niveaux 1 / 12 » : « Café du village : terrasse chauffée : niveau 2 ! 30 clients sur 100 achètent à 2,50 € · +5 beauté au village » ; 12 / 12 : « Les 5 commerces sont au niveau 3 : le village brille ! » | `VillageUi`, `VillageLevelText.Built` |
| Ma station › Village, résumé | 2e ligne : « Commerces : niveaux 3 / 12 · prochain niveau : 45 000 clients » ou « · prête : Sport : auvent (3 500 €) ». | `VillageView`, `VillageLevelText.Summary` |

## 3. Les 12 plaques
| n | Plaque (court) | Nom complet | Ligne d'état |
|---|---|---|---|
| 1 | Café : terrasse | Café du village : terrasse chauffée | 30 sur 100 · 2,50 € |
| 2 | Souvenirs : auvent | Boutique de souvenirs : vitrine et auvent | 30 sur 100 · 3 € |
| 3 | Sport : auvent | Boutique de sport : vitrine et auvent | 25 sur 100 · 3,50 € |
| 4 | Fromages : auvent | Boutique fromages : vitrine et auvent | 25 sur 100 · 3,50 € |
| 5 | Resto : étage | Restaurant : salle à l'étage | 25 sur 100 · 6 € |
| 6 | Café : véranda | Café du village : véranda vitrée | Étape 1/2 · moitié du gain |
| 7 | Salon de thé | Café du village : salon de thé et poêle | 40 sur 100 · 3,50 € |
| 8 | Souvenirs : étage | Boutique de souvenirs : étage et enseigne lumineuse | 35 sur 100 · 3,50 € |
| 9 | Sport : fartage | Boutique de sport : étage et atelier de fartage | 30 sur 100 · 4 € |
| 10 | Fromages : cave | Boutique fromages : étage et cave d'affinage | 30 sur 100 · 4 € |
| 11 | Resto : panorama | Restaurant : terrasse panoramique | Étape 1/2 · moitié du gain |
| 12 | Resto : table chef | Restaurant : cheminée et table du chef | 30 sur 100 · 7 € |

Les valeurs viennent de `Config/EconomyVillage.Levels` (rien en dur) ; `Strings.VillageLevels.Order` en est la copie (avertissement au chargement si elles divergent). Noms à relire par la narration (VILLAGE_NIVEAUX §7 point 3).

## 4. Pas fait ici (propositions)
- Plaque d'apparence qui dit le palier qu'elle ouvre (« +4 Beauté → Superbe : +2 clients sur 100 », « Look seulement : déjà Carte postale ») : il faut savoir à quel lieu appartient l'objet ; proposition au Lead : attribut `LookPlace` sur la plaque `Look_*`.
- Vue de 2 s « carte postale » sur le lieu au palier 4 (cadre, caméra) : contrôleur caméra (Lead) et cadre (Art).
- Vue construction du HUD (3 jauges pendant la pose) : inchangée ; l'aperçu de pose porte déjà le palier visé.
- « Montrer » de l'onglet Village ne guide pas encore vers une plaque de niveau (le guidage automatique des plaques, lui, les prend comme les autres).
