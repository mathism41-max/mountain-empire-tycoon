# Interface : paliers de beauté et niveaux des commerces du village (DEC-087)

Propriétaire : ui-ux · Relecteur : lead-luau-developer · Dernière mise à jour : 2026-12-09 (v0.2 : relecture QA `docs/reports/qa-beaute-village-2026-12-09.md`, BEAUTE_QUI_RAPPORTE v0.2 §3 et §7) · Statut : **généré** (stylua, `check_top_locals`, `rojo build` ; `BeautyTierUi.spec` écrite, non exécutée ; rien de vérifié en jeu).

Sources : `docs/design/BEAUTE_QUI_RAPPORTE.md` (§2, §3), `docs/design/VILLAGE_NIVEAUX.md` (§1, §2, §4), contrats `Types/Beauty`, `Types/VillageLevels`, `ClientContract` (attributs `BeautyTier<Lieu>`, `BeautyNeed<Lieu>`, `BeautyEarn<Lieu>`, `VillageLevels` ; v0.2 : `BeautyVersion<Lieu>`, `BeautyVillagePlatesLeft`, `BeautyVillageLevelsLeft`, attributs de plaque `LookPlace`, `LookOpensTier`). Style : fenêtres existantes (Carnet de Steve, DEC-076), aucun nouvel écran.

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
| Ma station › Station, carte Beauté | Titre « Beauté 87 · rapporte ≈ +14 €/min » ; 4 lignes (Pied des pistes, Location, Café, Village) : jauge, valeur, étoiles et ce que le lieu rapporte en ce moment (« ★★☆☆ · ≈ +4 €/min », QA m2 ; étoiles seules s'il ne rapporte rien) ; village ouvert : aide en bas de carte « Le village compte pour 25 au plus dans la beauté de la station » (v0.2 M3, `Economy.Beauty.VillageStationCap`) ; dessous, le lieu mis en avant : « Café · Superbe : +4 clients sur 100 prennent un chocolat (≈ +9 €/min) » puis ce qu'il lui manque (§2.1). Lieu mis en avant : contour et nom Lanterne. | `StationBoardView`, `StationPanel.Report`, `BeautyTierRules` |
| Bannière de palier (`ProgressEvent BeautyTier`) | Carte titrée « ★★★☆ Superbe ! », texte « Café : +4 clients sur 100 prennent un chocolat » ; étincelles et ding existants (`PlaceBeauty100`) ; file `Notices` (attend la fin d'une cinématique). Remplace « Lieu magnifique ! » quand les paliers existent. | `BeautyUi` |
| Aperçu de pose d'une décoration | « +22 Beauté (Café) · Charmant ! », « · encore 5 pour Superbe », « · Superbe avec la version « Bois » » seulement si le lieu n'a pas déjà cette version (`BeautyVersion<Lieu>`, QA m1 : sinon « · Superbe ! »). | `BuildCatalog`, `BeautyTierRules.PreviewSuffix` |
| Plaque d'apparence `Look_*` au sol (QA M4) | Ligne d'état (≤ 20 caractères), prête ou trop chère : « +4 beauté → Superbe » (forme serrée « +4 → Carte postale »), « Look seulement » (hors des lieux ou lieu déjà Carte postale) ; si l'achat n'ouvre pas encore de palier : « +4 beauté » quand elle est prête, le temps d'attente sinon. Le « +2 clients sur 100 » se lit dans la bannière qui suit l'achat (la ligne de 150 px ne le contient pas). | `PadGuide`, `BeautyTierRules.LookStatus` |
| Plaque du village à deux effets (v0.2 §2.6 : Station3, Resto2, Inn2, Rink2, Inn3) | Court (plaque, ≤ 20 car.) : « 4,50 € · +5 beauté », « +4 % · +5 beauté » ; long (onglet Village, messages) : effet complet puis « · +5 beauté au village ». | `VillageText.Effect` |
| Plaque `Village_N<n>` au sol | Nom court (≤ 18 car.), prix, ligne d'état « 30 sur 100 · 2,50 € » (1re étape d'un niveau en 2 : « Étape 1/2 · moitié du gain ») ; grise : « 15 000 clients » ; icône du commerce (café, boutique, restaurant). Refus « Locked » : « Pas encore : accueille 15 000 clients pour ouvrir ce niveau. » | `Strings.PadName`, `VillageText.PadEffect`, `VillageLevelText`, `PadGuide` |
| Après l'achat (`ProgressEvent VillageLevel`) | Carte titrée « Niveaux 1 / 12 » : « Café du village : terrasse chauffée : niveau 2 ! 30 clients sur 100 achètent à 2,50 € · +5 beauté au village » ; 1re étape d'un niveau en 2 : « … · étape 1 / 2, la moitié du gain tout de suite, puis 40 clients sur 100 à 3,50 € · +5 beauté au village » (QA m11) ; 12 / 12 : « Les 5 commerces sont au niveau 3 : le village brille ! » | `VillageUi`, `VillageLevelText.Built` |
| Ma station › Village, résumé | 2e ligne : « Commerces : niveaux 3 / 12 · prochain niveau : 45 000 clients » ou « · prête : Sport : auvent (3 500 €) ». | `VillageView`, `VillageLevelText.Summary` |

### 2.1 Ce qu'il manque (v0.2 §3)
| Cas | Texte |
|---|---|
| Version manquante, location (M5 : le guichet est le bâtiment de la location) | « Passe le guichet en version « Bois » pour Superbe » |
| Version manquante, pied des pistes | « Passe le téléski (ou un objet du pied des pistes) en version « Bois » pour Superbe » |
| Version manquante, café | « Passe la buvette (ou un objet tout près) en version « Réaliste » pour Carte postale » |
| Village, commerce trop bas | « Monte un commerce du village au niveau 3 pour Carte postale » |
| Beauté manquante, lieu de la station | « Encore 7 beauté pour Charmant : décore autour » |
| Village, il reste des plaques du village à beauté (M2) | « Encore 20 beauté pour Charmant : continue le village » |
| Village, il ne reste que des niveaux | « Encore 20 beauté pour Charmant : améliore les commerces du village » (aussi sans les attributs `BeautyVillage*Left`) |
| Village, ce qui reste ne suffit pas (ou plus rien) | « Village : Superbe, le plus beau palier du village pour l'instant » : jamais une promesse impossible |
| Palier maximum | « Café : Carte postale, le plus beau palier ! » |

## 3. Les 12 plaques
| n | Plaque (court) | Nom complet | Ligne d'état |
|---|---|---|---|
| 1 | Café : terrasse | Café du village : terrasse chauffée | 30 sur 100 · 2,50 € |
| 2 | Souvenirs : auvent | Boutique de souvenirs : vitrine et auvent | 30 sur 100 · 3 € |
| 3 | Sport : auvent | Boutique de sport : vitrine et auvent | 25 sur 100 · 3,50 € |
| 4 | Fromages : auvent | Boutique de fromages : vitrine et auvent | 25 sur 100 · 3,50 € |
| 5 | Resto : étage | Restaurant : salle à l'étage | 25 sur 100 · 6 € |
| 6 | Café : véranda | Café du village : véranda vitrée | Étape 1/2 · moitié du gain |
| 7 | Café : salon | Café du village : salon de thé et poêle | 40 sur 100 · 3,50 € |
| 8 | Souvenirs : étage | Boutique de souvenirs : étage et enseigne lumineuse | 35 sur 100 · 3,50 € |
| 9 | Sport : fartage | Boutique de sport : étage et atelier de fartage | 30 sur 100 · 4 € |
| 10 | Fromages : cave | Boutique de fromages : étage et cave d'affinage | 30 sur 100 · 4 € |
| 11 | Resto : panorama | Restaurant : terrasse panoramique | Étape 1/2 · moitié du gain |
| 12 | Resto : cheminée | Restaurant : cheminée et table du chef | 30 sur 100 · 7 € |

Les valeurs viennent de `Config/EconomyVillage.Levels` (rien en dur) ; `Strings.VillageLevels.Order` en est la copie (avertissement au chargement si elles divergent). Noms relus par la narration (2026-12-09 : « Café : salon », « Resto : cheminée », « Boutique de fromages »).

## 4. Pas fait ici (propositions)
- Plaque d'apparence : le « +2 clients sur 100 » n'entre pas dans la ligne d'état de 150 px ; s'il faut le montrer avant l'achat, il faudrait une 2e ligne au panneau des plaques `Look_*` (panneau plus haut) : à décider après le Play.
- Plaques du village à deux effets : la forme courte « +4 % · +5 beauté » perd le mot « clients » pour tenir en 20 caractères : à relire en Play sur la télé.
- Vue de 2 s « carte postale » sur le lieu au palier 4 (cadre, caméra) : contrôleur caméra (Lead) et cadre (Art).
- Vue construction du HUD (3 jauges pendant la pose) : inchangée ; l'aperçu de pose porte déjà le palier visé.
- « Montrer » de l'onglet Village ne guide pas encore vers une plaque de niveau (le guidage automatique des plaques, lui, les prend comme les autres).
