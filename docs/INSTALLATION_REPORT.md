# Rapport d'installation du studio multi-agents

Date : 2026-12-06 · Machine : DESKTOP-GGK91QA · Auteur : Studio Director
Statut : **studio en place, en attente de validation du propriétaire. Aucune ligne de gameplay n'a été programmée.**

## 1. Outils détectés (vérifiés par commande le 2026-12-06)

| Outil | Résultat | Preuve |
|---|---|---|
| Windows | 11 Professionnel 10.0.26300 | `Win32_OperatingSystem` |
| Matériel | i5-12450H (8 cœurs / 12 threads), 15,7 Go RAM (**1,5 Go libres au moment de l'audit**), RTX 4050 Laptop + Intel UHD | CIM |
| Disques | C: 209,6 Go libres · E: 525,6 Go libres · D: 0,8 Go libres | `Get-PSDrive` |
| Claude Code (CLI) | 2.1.337 | `claude --version` |
| Git | 2.52.0.windows.1 — **`user.name` global non configuré** | `git --version`, `git config` |
| Roblox Studio | 0.749.0.7491426 installé ; un place « Place1 » ouvert en mode Edit, joignable via le connecteur Roblox Studio (MCP) de l'app Claude | exécutable + `list_roblox_studios` |
| Blender | 5.3.0 dans `C:\Program Files\Blender Foundation\Blender 5.3\` (**hors PATH**) ; Python Blender 3.13 ; **exécution headless de script vérifiée** | `blender --background --python-expr` → `BLENDER_OK 5.3.0` |
| VS Code | 1.148.0 (aucune extension Luau/Roblox installée) | `code --version`, `--list-extensions` |
| Node.js | 24.22.3 | `node --version` |
| Python | 3.13.17 | `py --version` |

## 2. Outils manquants

| Outil | Rôle | Action proposée |
|---|---|---|
| **Rokit** | Gestionnaire d'outils Roblox | Installer (dernière version 1.2.0) |
| **Rojo** | Synchronisation fichiers ↔ Studio | `rokit install` (version épinglée 7.7.1 dans `rokit.toml`) |
| **Plugin Rojo pour Studio** | Connexion Studio → `rojo serve` | `rojo plugin install` après installation de Rojo |
| StyLua 2.6.0, Selene 0.33.0 | Formatage et lint Luau | `rokit install` |
| Extension VS Code « Luau Language Server » | Autocomplétion Luau | Installation manuelle dans VS Code |
| Krita | Textures 2D | Non trouvé dans Program Files ; à installer si besoin |
| GitHub CLI (`gh`) | Dépôt distant | Optionnel |

Versions vérifiées sur les pages de release GitHub le 2026-12-06. Je n'ai **rien installé** : c'est une modification du système que je te laisse valider.

## 3. Fonctionnalités Claude Code vérifiées
- Sous-agents de projet (`.claude/agents/*.md` avec `name`, `description`, `tools`, `model`, `skills`) : format conforme à la documentation officielle actuelle.
- Skills de projet (`.claude/skills/<nom>/SKILL.md`) : supportées.
- Règles (`.claude/rules/*.md`, avec `paths:` optionnel) et `CLAUDE.md` : supportés.
- **Validation réelle** : `claude plugin validate` (outil officiel de Claude Code) a chargé et reconnu les **16 agents** et les **12 skills** sans aucune erreur ni avertissement sur leurs fichiers. Un contrôle négatif (agent volontairement invalide) a bien été signalé, ce qui prouve que la validation n'est pas vide. Les en-têtes YAML ont aussi été vérifiés par un parseur strict (0 problème).
- **Non vérifié à ce stade** : l'appel effectif d'un agent par une session Claude Code ouverte dans le projet. Le CLI `claude` en terminal n'est **pas connecté** (`claude auth status` → `loggedIn: false`), donc le test headless était impossible. Ce test est le T0/T2 du plan de délégation.
- Le dossier n'est pas encore « de confiance » pour Claude Code : tant que la boîte de dialogue de confiance n'est pas acceptée, les permissions de `.claude/settings.json` sont ignorées (message constaté).

## 4. Agents créés (`.claude/agents/`)
01 game-designer · 02 narrative-designer · 03 lead-luau-developer · 04 blender-3d-artist · 05 environment-designer · 06 animation-specialist · 07 ui-ux-designer · 08 simulation-engineer · 09 economy-designer · 10 audio-designer · 11 multiplayer-engineer · 12 qa-engineer · 13 security-engineer · 14 performance-engineer · 15 art-director · 16 technical-writer.

Chaque fichier contient : description (utilisée par Claude pour choisir l'agent), outils autorisés, skills préchargées, mission, responsabilités, périmètre de fichiers, limites, livrables, condition de validation, format de rapport et interdits communs.
Outils : les designers ont lecture/écriture + recherche web ; les développeurs ont lecture/écriture + shell ; le security-engineer est un agent de revue ; le technical-writer n'a pas de shell.
Le coordinateur (AGENT 00 — Studio Director) est défini dans `CLAUDE.md`, chargé automatiquement par la session principale : c'est le mécanisme natif pour l'agent principal (un sous-agent ne peut pas en lancer d'autres).

## 5. Compétences créées (`.claude/skills/`)
roblox-luau-standards · roblox-security-review · roblox-performance-review · blender-asset-pipeline · alpine-environment-design · ski-resort-game-design · npc-simulation-design · tycoon-economy-balancing · multiplayer-architecture · game-ui-design · qa-testing-workflow · technical-documentation.
Chacune contient des éléments concrets (gabarits, checklists, budgets chiffrés, commandes), pas une répétition des consignes générales.

## 6. Chevauchements de périmètre
Contrôlés dans `.claude/rules/file-ownership.md` : un propriétaire par zone, relecteurs désignés. Zones sensibles séparées explicitement : Blender 3D Artist / Environment Designer (par dossier), Lead Luau / Simulation / Multiplayer (par service, contrats écrits par le Lead), UI / Animation.

## 7. Autres fichiers créés
`CLAUDE.md`, `.claude/settings.json` (lecture Git autorisée, push/reset/suppressions soumis à confirmation, secrets et `push --force` interdits), 4 règles dans `.claude/rules/`, `docs/` (GDD, NARRATIVE_BIBLE, TECHNICAL_ARCHITECTURE, ART_BIBLE, ECONOMY_DESIGN, QA_PLAN, SECURITY, ROADMAP, DECISIONS, DELEGATION_TEST_PLAN, ce rapport), `default.project.json` (Rojo), `rokit.toml`, `selene.toml`, `stylua.toml`, `.gitignore`, `README.md`, arborescence `src/ assets/ tests/ tools/` de la Partie 6 (dossiers vides avec `.gitkeep`).
Ajouts par rapport à la Partie 6, justifiés : `CLAUDE.md` (instructions du coordinateur), fichiers de configuration Rokit/Selene/StyLua, `docs/reports/` (rapports des agents).
Dépôt Git initialisé (branche `main`), **aucun commit** : ton identité Git n'est pas configurée et je ne l'invente pas.

## 8. Tests réalisés
| Test | Résultat |
|---|---|
| Exécution headless d'un script Python dans Blender 5.3 | Réussi |
| Connexion au Roblox Studio ouvert (lecture seule, aucune modification) | Réussi |
| Reconnaissance des 16 agents et 12 skills par `claude plugin validate` | Réussi |
| Contrôle négatif du validateur | Réussi |
| Parsing YAML strict des en-têtes | Réussi |
| Appel réel d'un agent dans une session | **Non réalisé** (voir §3) |
| Rojo / Rokit | **Non testables** (non installés) |

## 9. Limites techniques
- Les agents ne peuvent pas « voir » Roblox Studio par eux-mêmes : l'accès passe par le connecteur Roblox Studio de l'app Claude, disponible pour la session principale. Toute modification du place via ce connecteur demande ton accord.
- L'import de modèles, la publication d'animations et l'upload d'audio sur Roblox restent des actions manuelles (ou Open Cloud avec une clé que tu gardes hors du projet).
- Mémoire libre faible au moment de l'audit (1,5 Go) : garder 2 agents simultanés maximum, et éviter Blender + Studio + plusieurs agents en même temps.

## 10. Actions restantes pour toi
1. Lire ce rapport et valider (ou corriger) la structure et l'emplacement (DEC-001).
2. Configurer ton identité Git : `git config --global user.name "…"` et `user.email`.
3. Installer Rokit, puis `rokit install` dans le dossier, puis `rojo plugin install`.
4. Ouvrir Claude Code dans `Documents\MountainEmpireTycoon`, accepter la confiance du dossier, taper `/agents`.
5. Dérouler `docs/DELEGATION_TEST_PLAN.md`.

## 10 bis. Mise à jour du 2026-12-06 (après validation du propriétaire)
| Élément | Résultat | Preuve |
|---|---|---|
| Rokit 1.2.0 | Installé (`%USERPROFILE%\.rokit\bin`, ajouté au PATH utilisateur) | `rokit --version` |
| `rokit install` | **Échec** : Rokit n'arrive pas à joindre l'API GitHub (« Request failed after 3 retries »), alors que PowerShell et curl y arrivent. Cause probable, non confirmée : l'analyse HTTPS d'Avast, que les outils écrits en Rust n'acceptent pas. | sortie `rokit -vvv install` |
| Rojo 7.7.1, StyLua 2.6.0, Selene 0.33.0 | Installés depuis les releases GitHub officielles dans `%LOCALAPPDATA%\RobloxTools\bin` (ajouté au PATH utilisateur) | `--version` de chaque outil |
| Plugin Rojo pour Studio | Installé (`RojoManagedPlugin.rbxm`) ; visible après redémarrage de Studio | `rojo plugin install` |
| `rojo build` | Réussi (place de test généré dans un dossier temporaire) | sortie `rojo build` |
| `stylua --check src` | Réussi | code de sortie 0 |
| `selene src` | **Échec** : Selene ne télécharge pas l'API Roblox (même cause probable que Rokit) | message « error when getting API dump » |
| Appel réel d'un agent | **Non réalisé** : la session de l'app qui a créé le studio a démarré hors du dossier et ne charge pas ses agents ; le CLI `claude` n'est pas connecté | erreur « Agent type 'game-designer' not found » |
| Premier commit Git | **Bloqué** : aucune identité Git trouvée (`git config --list --show-origin`) | — |

## 10 ter. Tests de délégation (2026-12-06)
Après connexion du CLI et acceptation de la confiance du dossier :
- **Agents reconnus par Claude Code** : une session lancée dans le dossier liste les 16 agents, les 12 skills et charge `CLAUDE.md` (T0).
- T1 à T7 : routage correct, limite de 2 agents respectée, renvoi vers le propriétaire de fichier, Blender vérifié par l'agent, refus de publication. Détail dans `docs/DELEGATION_TEST_PLAN.md`.
- Limite constatée : en mode `claude -p`, les sous-agents n'écrivent qu'avec une permission explicite par chemin.
- Premier commit Git effectué après vérification de l'identité Git.

## 11. Prochaines étapes (après ta validation)
1. Premier commit Git.
2. Tests de délégation T0 à T7.
3. Phase 1 de la roadmap : le game-designer complète le GDD (boucles de jeu), le lead-luau-developer rédige l'architecture et les contrats d'interface, puis seulement le code des fondations (parcelles, données joueurs, économie de base).
