# Import du grand chalet, lot 1 — 2026-12-07

Statut : **importé dans Studio** (MET_Sandbox, place enregistré en version 215, rangé dans `ReplicatedStorage.MET_Assets.Buildings`). Pas encore branché dans le jeu, donc pas « vérifié en jeu ».

Méthode : DEC-025 (Open Cloud `POST /assets/v1/assets`, `insert_asset` dans `MET_ImportStaging`, puis `FinishImport`). Les 3 blocs ont ensuite reçu `tools/studio/FinishSummitChalet.luau` (SurfaceAppearance avec des images déjà envoyées, `_Anchor` invisible, dossier `Colliders`).

## Identifiants

| Modèle | Asset | Pièces | Taille mesurée (studs) |
|---|---|---|---|
| MET_SummitChalet_01_Foundation | 104797361507648 | 4 | 64 × 48 × 48 (boîte commune) |
| MET_SummitChalet_02_Frame | 87490559605910 | 4 | 64 × 48 × 48 (boîte commune) |
| MET_SummitChalet_03_Ground | 138208519292136 | 11 | 64 × 48 × 48 (boîte commune) |
| MET_SummitChalet_Scaffold_A | 80619292838672 | 3 | 8,00 × 20,00 × 3,64 |
| MET_SummitChalet_Piles_A | 117276744028781 | 2 | 8,58 × 2,42 × 6,85 |
| MET_SummitChalet_Piles_B | 117778312502310 | 2 | 7,83 × 2,77 × 6,00 |

Nombres de pièces et tailles conformes aux fiches. Plus aucun PackageLink. Dossier de transit vide.

## Finition des blocs

- Fondations : 1 SurfaceAppearance (pierre), 11 Parts de collision.
- Charpente : 3 SurfaceAppearance, 12 Parts de collision.
- Rez-de-chaussée : 3 SurfaceAppearance, 10 Parts de collision.

## Vérification visuelle

Capture : `docs/reports/img/summit-chalet-lot1-2026-12-07.jpg`. Les 3 blocs posés au même pivot s'emboîtent (fondations, charpente, rez), façade vers −Z ; à côté, les fondations seules avec l'échafaudage et les deux tas de matériaux, à la bonne échelle. Copie de contrôle supprimée après la capture.

Non vérifié : rendu en qualité graphique basse, collisions en Play (marches, rampe d'escalier).

## Reste à faire

- Brancher les blocs dans le code du grand chalet (en cours, Lead).
- Lots Art suivants : blocs 4 à 11, cairn, balises du sentier, portail.
