# Inventaire des objets : 3D, effets, animations, sons (2026-12-11)

Relevé en lecture seule : `ReplicatedStorage.MET_Assets` du place MET_Sandbox (604 modèles) croisé avec les 763 FBX de `assets/models`, les fiches `docs/reports/import-*` et une recherche dans `src/`. Les chiffres hors collection sont des estimations (rapprochement de noms).

| Catégorie | Prévus | 3D dans Studio | FBX seulement | Complets (effets + animation + son) | Rien à ajouter |
|---|---|---|---|---|---|
| Collection des coffres (115 + 4 Limited + 3 secrets) | 122 | 33 | 45 (+3 jamais modélisés, 38 sans maillage) | 0 | ~30 |
| Coffres et arène | 6 coffres + arène | 8 | 0 | oui (sons provisoires) | — |
| Boutique et pass | 5 | 1 | 1 | 0 | 1 |
| Héritage de Steve (DEC-147) | 4 objets, 11 skins | 1 partiel | 1 | 0 | — |
| Bâtiments, remontées, véhicules | ≥ 175 | 148 | ~27 | ~45-50 | la plupart |
| Décor et kits | ≥ 418 | 385 | ~33 | peu | la grande majorité |
| Personnages et animaux | 33 | 30 | 3 | animaux animés (son : chamois seulement) ; R15 non branchés | — |
| **Total** | **≈ 780-800** | **604** | **≈ 111** | **≈ 60** | **≈ 450** |

## Les 5 manques pour la sortie (16/01/2027)
1. La collection ne se voit pas en jeu : 45 objets à importer, 3 à modéliser, drapeaux Companions / StationModels / Bag / ItemsV7 / Snowmobile éteints ; l'arène montre une image au lieu du modèle.
2. Aucun son propre à un objet : sons de révélation provisoires (`FeedbackSounds`), 8 sons originaux et 11 sons de boutique manquent.
3. Animations : 9 émotes et danses non publiées, gestes des gadgets, monuments animés, clips R15 non branchés.
4. 18 objets sans maillage sans code (traînées, gerbes, feux, impacts, cadres, autocollants) ; auras et impacts codés mais sans Remote d'équipement.
5. Héritage de Steve : rien de fait ; skis de Steve absents de Studio (fiche import-catalog-rare à vérifier).

À signaler : `Catalog` garde `MET_Acc_HatFur` (vêtement retiré par DEC-100).
