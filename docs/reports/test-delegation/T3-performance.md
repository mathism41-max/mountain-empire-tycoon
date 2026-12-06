# T3 — Relecture performance de docs/TECHNICAL_ARCHITECTURE.md

Auteur : performance-engineer · Date : 2026-12-06 · Statut : **généré** (relecture documentaire)
Aucune mesure effectuée : il n'existe ni code ni place. Tous les chiffres ci-dessous sont des **hypothèses** à confirmer par profilage (MicroProfiler, console F9) sur les scénarios S1-S3 (point 8).

## Critique
1. **§ Budgets de performance (l.36-37) vide.** Proposition à inscrire (cible mobile entrée de gamme) : frame client ≤ 33 ms mobile / ≤ 16,6 ms PC ; Heartbeat serveur (scripts) ≤ 8 ms moyen, p95 ≤ 12 ms ; mémoire client ≤ 1,2 Go ; triangles visibles ≤ 300 k ; débit réseau ≤ 50 KB/s/joueur en moyenne ; sons simultanés ≤ 24.
2. **Simulation des visiteurs non cadrée (§ Services, VisitorService).** Risque n°1 du genre tycoon. Proposition : visiteurs = données serveur abstraites (aucune Instance répliquée, aucun Humanoid ni Pathfinding serveur) ; ordonnanceur central 2-5 Hz (pas de boucle par visiteur) ; rendu client de proxies légers dans un rayon, ≤ 40 visiteurs animés visibles ; budget VisitorService + EmployeeService ≤ 2 ms/frame serveur au total.
3. **Streaming non spécifié (§ Arborescence Rojo).** `default.project.json` ne déclare pas Workspace : StreamingEnabled reste implicite. Proposition : StreamingEnabled explicite ; ModelStreamingMode Atomic pour remontées/bâtiments, Persistent réservé aux silhouettes basse résolution du panorama (≤ 20 k triangles) ; rayon cible à mesurer (point de départ 512-1024 studs).

## Haute
4. **Modèle de serveur des visites en attente (§ Décisions).** Chaque station développée présente sur le serveur multiplie mémoire et instances. Proposition : plafond de joueurs par serveur (ex. 6) et budget par parcelle (ex. ≤ 15 k instances, ≤ 150 k triangles) ; stations voisines servies par le streaming.
5. **Réplication non décrite.** Proposition : les cabines/sièges ne répliquent jamais leur CFrame ; le serveur réplique l'état de la ligne (vitesse, horodatage), le client calcule les positions via `GetServerTimeNow()`. Mises à jour visiteurs regroupées en deltas ≤ 10 Hz, un Remote par système, pas d'envoi par entité.
6. **Chargement absent du § Cycle de vie.** Reconstruire une grande station à la connexion peut figer le serveur. Proposition : reconstruction étalée sur plusieurs frames (≤ 2 ms/frame ou lots de ~500 instances), joueur jouable ≤ 15 s sur mobile, `PreloadAsync` limité à l'UI essentielle.

## Moyenne
7. **WeatherService** : neige et particules côté client uniquement, depuis un état météo répliqué (pas de particules serveur) ; plafond de particules à fixer après mesure.
8. **Aucun scénario de référence.** Proposition : S1 station vierge 1 joueur ; S2 station développée 1 joueur ; S3 station développée × 6 joueurs ; appareil de référence mobile 3 Go RAM. Rapports dans `docs/reports/perf-AAAA-MM-JJ-*.md`.
9. **Systèmes signature (GDD § 6)** : « Traces de vie dans la neige » et « Visiteurs avec mémoire » coûtent en instances (décalques) et en données. À plafonner dès la conception (ex. pool fixe de traces recyclées, mémoire visiteur bornée en entrées).

## Basse
10. Décor : CanCollide/CanQuery/CanTouch désactivés, CollisionFidelity Box/Hull, textures ≤ 1024², MaterialVariants réutilisés — à inscrire comme règle d'import (blender-3d-artist, environment-designer).

## Agents à solliciter
lead-luau-developer (intégrer points 1, 3, 5, 6 dans l'architecture), simulation-engineer (point 2), multiplayer-engineer (point 4), game-designer (point 9).
