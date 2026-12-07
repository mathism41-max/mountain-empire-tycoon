# Import du portail de tunnel du village — 2026-12-08

Statut : **importé dans Studio** (MET_Sandbox), rangé dans `ReplicatedStorage.MET_Assets.Village.MET_Village_TunnelPortal_A`. Pas encore posé dans les vallées (le Lead le branchera avec le village), donc pas « vérifié en jeu ».

- Asset : **116039524445648** (Open Cloud `POST /assets/v1/assets`, modération Approved), `insert_asset` dans `MET_ImportStaging`, puis `FinishImport` (dossier `Village` créé).
- FinishImport : taille 66,98 × 30,95 × 48,20 studs (attendue identique), 9 MeshParts sur 9, facteur 3,5714, lien de paquet retiré.
- Finition de l'Art (`tools/blender/finish_tunnel_portal_studio.luau`, recopiée telle quelle) : 1 SurfaceAppearance (pierre), 11 Parts de collision, attributs `CarveCenter` (0 ; 11,85 ; 14,05) et `CarveSize` (21 ; 23,7 ; 20,1).
- Contrôle visuel sur une copie (supprimée) : arc à l'endroit, pierre texturée, neige sur la corniche, glaçons. Capture : `docs/reports/img/village-tunnel-portal-2026-12-08.jpg`.
- Non vérifié : qualité graphique basse, collisions en Play, creusement du terrain (`FillBlock Air`) au moment de la pose.
