# Écran Paramètres — spécification

Propriétaire : ui-ux · Relecteurs : lead-luau-developer (sauvegarde, performance), qa-engineer · Version 0.2 · 2026-12-06
Source : `docs/Audit_2026-12-06.md`, section « Interface en jeu et paramètres » (D10, DEC-010), plus D12 (cinématiques, DEC-015) et DEC-020 (vibrations et sons d'action, `GAME_FEEL.md`).
Statut : **en cours de code** (2026-12-06). Sauvegarde et validation serveur : faites par le Lead Luau (`SettingsService`, `SettingsController`, statut « vérifié en jeu » non encore atteint pour l'écran). Écran : `src/client/UI/SettingsScreen.luau` (statut « généré », voir §8). Charte : `STYLE_GUIDE.md`.

## 1. Règles
- **Aucun réglage ne donne d'avantage de jeu.** Tous agissent sur l'affichage, le son, les contrôles et le confort, jamais sur la simulation, l'économie ou la portée de construction.
- **Le curseur graphique de Roblox appartient au joueur** : le jeu le lit (`UserGameSettings`) mais ne le modifie jamais. Les réglages agissent sur ce que le jeu contrôle lui-même (effets, densité, affichage, sons, contrôles).
- **Sauvegardés avec les données du joueur** et appliqués sur PC, mobile et PS5 (même profil). Un réglage propre à un appareil (taille d'interface, sensibilité) est enregistré par famille d'appareil (`Gamepad`, `KeyboardMouse`, `Touch`).
- **Chaque option a une phrase d'explication courte** (≤ 90 caractères), affichée sous l'option sélectionnée.
- **Tout l'écran se pilote à la manette.** Le **mode geek** est **replié par défaut**.
- **Respect automatique des réglages d'accessibilité de Roblox** (taille du texte, réduire les mouvements, transparence de l'interface) : le jeu les lit et les applique, sans les dupliquer.
- **La silhouette de la montagne reste visible à tous les niveaux de qualité** (règle de design commune avec l'Art).
- Changer un seul réglage d'un préréglage le fait passer en **Personnalisé**.

## 2. Préréglages
Bas, Moyen, Élevé, Ultra, Personnalisé. Au premier lancement, le préréglage est proposé d'après le niveau graphique Roblox lu : 1 à 3 → Bas, 4 à 6 → Moyen, 7 à 8 → Élevé, 9 à 10 → Ultra, automatique → Moyen (puis assistant §5).

| Réglage | Bas | Moyen | Élevé | Ultra |
|---|---|---|---|---|
| Ombres | Désactivées | Simples | Complètes | Complètes |
| Post-traitement (lueur, flou de profondeur, rayons du soleil) | Aucun | Lueur | Lueur + rayons | Tout |
| Densité des flocons et de la météo | 25 % | 50 % | 100 % | 100 % |
| Distance du décor lointain (la silhouette reste) | Courte | Moyenne | Longue | Maximale |
| Traces dans la neige | Désactivées | Courtes | Normales | Longues |
| Visiteurs visibles dans sa vallée (budget D3 : 15 au plus) | 10 | 15 | 15 | 15 |
| Aurores et feux d'artifice | Simplifiés | Simplifiés | Détaillés | Détaillés |
| Matériaux du décor lointain et des intérieurs (à étudier : variantes d'assets) | Simplifiés | Simplifiés | Détaillés | Détaillés |

En haut de l'écran : bouton **Mode performance** (un appui = Bas + effets visuels d'action « Réduits » ; un second appui rétablit le préréglage précédent).

## 3. Catégories et réglages
Onglets dans cet ordre (L1 / R1), version du prototype : **Graphismes** (préréglage, mode performance, détails), **Contrôles**, **Audio**, **Interface**, **Confort**, **Cinématiques**, **Mode geek** (infos techniques). Les réglages de l'ancien onglet « Général » sont répartis : préréglage et mode performance en tête de Graphismes, cinématiques dans leur propre onglet.

| Catégorie | Réglage | Valeurs (défaut en gras) | Phrase d'explication | Faisabilité |
|---|---|---|---|---|
| Général | Préréglage | Bas, Moyen, Élevé, Ultra, Personnalisé (**proposé**) | « Règle tous les graphismes d'un coup. » | Faisable |
| Général | Mode performance | Activé / **Désactivé** | « Plus fluide sur les appareils modestes. » | Faisable |
| Général | Cinématiques (D12) | **Complètes**, Courtes, Désactivées | « Courtes : quelques secondes. Toujours passables d'une touche. » | Faisable (cinématiques en alpha) |
| Graphismes | Ombres, post-traitement, flocons, décor lointain, traces, visiteurs visibles, aurores | voir §2 | une phrase par réglage | Faisable, côté joueur |
| Graphismes | Champ de vision (exploration) | 60 à 90°, **70** | « Plus large : on voit plus, mais plus petit. » | Faisable (caméra de construction non concernée) |
| Graphismes | Luminosité | −20 à +20 %, **0** | « Éclaircit ou assombrit l'image du jeu. » | Faisable (`ColorCorrection` locale) |
| Graphismes | Matériaux détaillés | Détaillés / Simplifiés | « Simplifiés : plus léger pour la mémoire. » | À étudier (variantes d'assets) |
| Interface | Taille de l'interface | **Auto**, Télévision, PC, Mobile | « Auto s'adapte à ton écran. » | Faisable (`UIScale`) |
| Interface | Aides de touches | Toujours, **Au début**, Jamais | « Au début : icônes de touches pendant les premières sessions. » | Faisable |
| Interface | Position des notifications | **En haut**, En bas | « Où s'affichent les messages. » | Faisable |
| Interface | Mode daltonien (pistes) | **Aucun**, Protanopie, Deutéranopie, Tritanopie | « Couleurs de pistes adaptées ; les symboles restent toujours. » | Faisable |
| Interface | Masquer l'interface | raccourci + option | « Pour les photos (belvédère des chalets). » | Faisable |
| Contrôles | Vibrations (DEC-020) | **Activées** / Désactivées | « La manette vibre à chaque pose, achat et récompense. » | Faisable (`Feedback`) |
| Contrôles | Intensité des vibrations | 25, 50, 75, **100 %** | « Force des vibrations de la manette. » | Faisable |
| Contrôles | Sensibilité de la caméra de construction | 1 à 10, **5** | « Vitesse de déplacement de la vue de construction. » | Faisable |
| Contrôles | Inverser l'axe vertical | Oui / **Non** | « Inverse haut et bas de la caméra. » | Faisable |
| Contrôles | Réassigner les touches | liste des actions | « Change la touche d'une action. » | À confirmer (Input Action System : changement de `InputBinding.KeyCode` en jeu, TechnicalArchitecture §7) |
| Audio | Musique, Ambiance, Effets, Interface | 0 à 100 %, **80 / 80 / 100 / 100** | « Volume de … » | Faisable (`SoundGroup`) |
| Audio | Sons d'action (DEC-020) | **Activés** / Désactivés | « Petits sons à chaque pose, achat et récompense. » | Faisable (`Feedback`) |
| Audio | Alertes visuelles des sons importants | **Activées** / Désactivées | « Affiche une icône quand un son important retentit (panne, file). » | Faisable |
| Confort | Effets visuels d'action | **Complets**, Réduits, Désactivés | « Particules et textes qui s'affichent quand tu agis. » | Faisable (`Feedback`) |
| Confort | Réduire les secousses | Oui / **Non** | « Moins de secousses de caméra et d'interface. » | Faisable |
| Confort | Réduire les flashs | Oui / **Non** | « Adoucit feux d'artifice, aurores et étincelles. » | Faisable |
| Cinématiques | Ouverture rapide des coffres (DEC-097 point 23.7, 2026-12-09) | Oui / **Non** | « Animations raccourcies : bandes ou carte tout de suite. » | À brancher (Lead : champ `chests.fastOpen` dans SettingsRules ; ligne cachée tant qu'il manque ; `ChestOpening.SetPreferences`). Voir `docs/ui/OUVERTURE_COFFRE.md` §8 |
| Partie | Les boules de neige peuvent me toucher (DEC-097 point 10, 2026-12-09) | Tout le monde, **Amis seulement**, Personne | « Ne change que ce qui peut te toucher : tu peux toujours lancer les tiennes. » | Faisable (lu par le serveur, `social.snowballHits` ; ligne visible si `SnowballsOn`) |
| Infos techniques | Afficher les infos techniques | **Désactivé**, Compact (coin), Détaillé (panneau) | « Pour les curieux : fluidité, réseau, mémoire. » | Faisable |
| Infos techniques | Images par seconde | moyenne sur 1 s (`RunService.RenderStepped`) | — | Faisable |
| Infos techniques | Ping | `Player:GetNetworkPing()` en ms (à vérifier : aller simple ou aller-retour) | — | Faisable |
| Infos techniques | Mémoire utilisée | `Stats:GetTotalMemoryUsageMb()` | — | Faisable (à vérifier sur PS5) |
| Infos techniques | Niveau graphique Roblox (lecture seule) | 1 à 10 ou Auto | « Réglé dans le menu Roblox, pas ici. » | Faisable en lecture |

Réglages de Roblox lus et respectés (jamais dupliqués) : `GuiService.ReducedMotionEnabled` (réduit pop, secousses, mouvements de caméra des cinématiques), `GuiService.PreferredTextSize` (agrandit nos textes), `GuiService.PreferredTransparency` (opacité de nos panneaux).

## 4. Navigation et disposition
- Ouverture : bouton « Paramètres » du menu du jeu ; manette : croix bas en exploration (proposition, à confirmer avec l'Input Action System ; la touche Options ouvre le menu Roblox, on ne compte jamais dessus) ; clavier : Échap est réservé à Roblox, donc touche dédiée (proposition : P) ; tactile : bouton engrenage.
- Manette : L1 / R1 changent d'onglet ; croix haut / bas parcourent les réglages ; croix gauche / droite changent la valeur ; Croix valide (ouvre une liste) ; Rond retour / ferme ; Carré « Réinitialiser cet onglet » (avec confirmation). Sélection avec `GuiService.SelectedObject`, cadres en `SelectionGroup`, sortie de sélection bloquée aux bords.
- Disposition (1280 × 720 de référence) : onglets en haut, liste à gauche (60 %), explication et aperçu à droite (40 %), barre d'aide de touches en bas. Tout dans la zone sûre TV (`STYLE_GUIDE.md` §5).
- Application immédiate et aperçu en direct ; sauvegarde à la fermeture de l'écran (une seule requête).
- Pas de fenêtre de chat sur console.

## 5. Assistant automatique de performance
Si la moyenne d'images par seconde reste sous 25 (mobile) ou 45 (PC, PS5) pendant 20 s hors chargement, une carte propose une fois par session : « Le jeu rame ? Active le mode performance. » [Activer] [Plus tard]. « Plus tard » deux fois = ne plus proposer (enregistré).

## 6. Sauvegarde (forme finale du Lead Luau, schéma v4 du profil)
Contrat : `src/shared/Types/Settings.luau` ; règles pures : `src/shared/Utilities/SettingsRules.luau` (propriétaire : lead-luau-developer). Champ `settings` du profil (schéma v4), forme lisible :
`{ v = 1, preset, perf, cinematics, geek, perfDeclines, graphics = { shadows, post, snow, distance, tracks, visitors, aurora, materials, fov, brightness }, ui = { scale = { Gamepad, KeyboardMouse, Touch }, keyHints, notifications, colorblind }, controls = { vibration, vibrationIntensity, buildSensitivity = { Gamepad, KeyboardMouse, Touch }, invertY }, audio = { music, ambience, effects, interface, actionSounds, visualAlerts }, comfort = { visualEffects, reduceShake, reduceFlashes } }`.

| Champ | Valeurs (défaut en gras) |
|---|---|
| `preset` | `Proposed` = **0** (pas encore choisi : le client propose d'après le niveau Roblox, §2), Low 1, Medium 2, High 3, Ultra 4, Custom 5 |
| `perf` | booléen, **faux** (Mode performance : Bas + effets Réduits appliqués par le client ; `preset` et `graphics` gardés) |
| `cinematics` | Full **0**, Short 1, Off 2 |
| `geek` | Off **0**, Compact 1, Detailed 2 |
| `perfDeclines` | 0..2, **0** : nombre de « Plus tard » de l'assistant (§5) ; 2 = ne plus proposer |
| `graphics` | énumérations de §2 ; `snow` % 0..100 ; `visitors` 0..15 ; `fov` 60..90 (**70**) ; `brightness` -20..20 (**0**). Défauts = Moyen. Font foi seulement si `preset` = Custom |
| `ui.scale` | par appareil : Auto **0**, TV 1, PC 2, Mobile 3 |
| `ui.keyHints` / `notifications` / `colorblind` | Always 0, **Start 1**, Never 2 / **Top 0**, Bottom 1 / **None 0**, Protanopia 1, Deuteranopia 2, Tritanopia 3 |
| `controls` | `vibration` **vrai** ; `vibrationIntensity` 25, 50, 75, **100** ; `buildSensitivity` 1..10 par appareil (**5**) ; `invertY` **faux** |
| `audio` | volumes % : **80 / 80 / 100 / 100** ; `actionSounds` **vrai** ; `visualAlerts` **vrai** |
| `comfort` | `visualEffects` Full **0**, Reduced 1, Off 2 ; `reduceShake` **faux** ; `reduceFlashes` **faux** |

- Disque et attribut Player `Settings` : forme **compacte** (37 entiers, environ 100 octets, plafond 300). Lecture tolérante (`Decode`) côté disque ; validation **stricte** (`Validate`) de la charge venant du client : table complète, aucun champ inconnu, types, bornes, énumérations.
- Remote `SettingsSave` (ToServer) : serveur limité à un envoi toutes les 5 s ; le client (`SettingsController`) regroupe ses envois (au plus un toutes les 6 s, le dernier état part toujours). Aucun effet sur la simulation.
- Client : `SettingsController.Get()`, `IsLoaded()`, `Set(patch) -> (ok, raison?)`, signal `Changed`. Lecture de l'attribut une seule fois au chargement ; repli sur les défauts 5 s après `DataState = "Loaded"` si l'attribut manque.
- Les réglages de sensation de jeu passent par `Feedback.SetSettings` (appliqués par `SettingsController`, `GAME_FEEL.md` §3).

## 7. Veille (6 décembre 2026, rien de copié)
Repris de l'audit : réglages séparés plutôt qu'un curseur unique ; bouton Mode performance ; assistant automatique (la plupart des joueurs n'ouvrent jamais les réglages) ; silhouette du décor toujours visible ; respect des réglages d'accessibilité de Roblox ; mode daltonien avec symboles ; luminosité, alertes visuelles, touches personnalisables. Ajouts retenus : champ de vision, Mode performance, assistant, luminosité, alertes visuelles, masquer l'interface, symboles de pistes, accessibilité Roblox, cinématiques.

## 8. Code de l'écran (prototype, statut « généré », non vu en jeu)
Module `src/client/UI/SettingsScreen.luau` (ui-ux), charte dans `src/client/UI/Theme.luau`, textes dans `Strings.Settings`.
- API : `Init(controller)`, `Open()`, `Close()`, `Toggle()`, `IsOpen()`, signaux `Opened` et `Closed` ; `GetUiScale()` (facteur pour une interface dessinée en 1280 × 720 de référence) et `UiScaleChanged` ; `GetUiScalePreference()` (facteur seul du réglage : 1 ; 1,1 ; 1,2 ; 1,3, pour une interface en Scale comme le HUD) ; `GetEffectiveGraphics()` (préréglage, Personnalisé ou Bas en Mode performance).
- Taille de l'interface : Auto = 1,1 à la manette, 1,3 en tactile, 1 au clavier-souris ; Télévision 1,2 ; PC 1 ; Mobile 1,3 ; multiplié par `min(largeur / 1280, hauteur / 720)`, borné à 0,5..3.
- Préréglage : tant que `preset` = Proposed, l'écran affiche le préréglage conseillé (« Élevé (conseillé) ») sans rien écrire ; changer un détail graphique écrit `preset = Custom` avec la table complète ; choisir un préréglage ou un détail quitte le Mode performance. Champ de vision et luminosité ne font pas partie des préréglages.
- Manette : seules les lignes sont sélectionnables (groupe fermé aux bords) ; Croix fait défiler la valeur (en boucle), croix gauche / droite règle (maintien = répétition sur les curseurs), L1 / R1 onglets, Carré deux fois en 3 s réinitialise l'onglet (réglages par appareil : appareil actif seulement), Rond ferme. Clavier-souris : clic, flèches de la ligne, survol + flèches du clavier. Tactile : toucher la ligne ou ses flèches.
- Mode geek : infos (images par seconde, ping, mémoire, niveau Roblox) mesurées seulement quand elles sont affichées ; Compact = une ligne en haut à droite, Détaillé = petit panneau.
- Pas encore appliqués en jeu (aucun module ne les lit) : détails graphiques, champ de vision, luminosité, aides de touches, daltonisme, sensibilité et inversion de la caméra de construction, volumes Musique et Ambiance, alertes visuelles, cinématiques. Non affichés au prototype : position des notifications, masquer l'interface, réassignation des touches, assistant de performance (§5).

## Précisions du créateur
_(à compléter par le propriétaire au fil de l'eau)_
