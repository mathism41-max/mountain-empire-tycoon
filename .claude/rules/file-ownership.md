# Propriété des fichiers

Un seul agent propriétaire par zone. Un autre agent **propose** une modification dans son rapport ; le Studio Director la transmet au propriétaire.

| Zone | Propriétaire | Relecteurs |
|---|---|---|
| CLAUDE.md, docs/ROADMAP.md, .claude/ | Studio Director (session principale) | — |
| docs/GDD.md, docs/design/ | game-designer | economy-designer, narrative-designer |
| docs/NARRATIVE_BIBLE.md, docs/narrative/ | narrative-designer | game-designer |
| docs/TECHNICAL_ARCHITECTURE.md, default.project.json, rokit.toml | lead-luau-developer | security-engineer, performance-engineer |
| src/shared/Types, src/shared/Utilities | lead-luau-developer | — |
| src/shared/Types/Network* | multiplayer-engineer | lead-luau-developer, security-engineer |
| src/shared/Config/Economy* (valeurs) | economy-designer | lead-luau-developer |
| src/shared/Config/ (autres) | lead-luau-developer | — |
| src/server/ (bootstrap) et services cœur (PlayerData, Plot, Economy, Build, Progression, Lift, Resort, Weather) | lead-luau-developer | security-engineer |
| src/server/Services/VisitorService*, EmployeeService*, src/server/Simulation/ | simulation-engineer | lead-luau-developer, performance-engineer |
| src/server/Services/MultiplayerService*, src/server/Permissions/ | multiplayer-engineer | security-engineer |
| src/client/ (bootstrap, contrôleurs) | lead-luau-developer | — |
| src/client/UI/, src/client/Controllers/Hud*, docs/ui/ | ui-ux-designer | art-director, lead-luau-developer |
| src/client/Animation/, assets/animations/ | animation-specialist | performance-engineer |
| assets/blender/ (hors environment), assets/models/, assets/textures/, tools/blender/ | blender-3d-artist | art-director, performance-engineer |
| assets/blender/environment/, docs/world/ | environment-designer | art-director |
| assets/audio/, docs/audio/ | audio-designer | — |
| docs/ART_BIBLE.md, assets/references/ | art-director | — |
| docs/ECONOMY_DESIGN.md, tools/validation/economy* | economy-designer | game-designer |
| docs/QA_PLAN.md, tests/integration/, tests/manual/ | qa-engineer | — |
| tests/unit/ | lead-luau-developer | qa-engineer |
| docs/SECURITY.md | security-engineer | — |
| tools/validation/perf* | performance-engineer | — |
| README.md, docs/DECISIONS.md, docs/guides/ | technical-writer | — |
| docs/reports/<préfixe>-* | agent auteur (qa-, security-, perf-, …) | — |

Chevauchements surveillés : Blender 3D Artist ↔ Environment Designer (séparés par dossier), Lead Luau ↔ Simulation/Multiplayer (séparés par service, contrats écrits par le Lead), UI ↔ Animation (animations d'interface : l'Animation Specialist fournit, l'UI intègre).
