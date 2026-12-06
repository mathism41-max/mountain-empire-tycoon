# Mountain Empire Tycoon

Jeu Roblox de simulation, construction, gestion, exploration et coopération : le joueur hérite d'une petite station de ski presque abandonnée et la transforme en empire touristique alpin.

> Statut (2026-12-06) : **mise en place du studio multi-agents**. Aucune ligne de gameplay n'a encore été programmée ; la programmation démarre après validation du propriétaire.

## Organisation
- `CLAUDE.md` : instructions du coordinateur (AGENT 00 — Studio Director).
- `.claude/agents/` : 16 agents spécialisés. `.claude/skills/` : 12 compétences. `.claude/rules/` : règles transverses.
- `docs/` : GDD, bibles, architecture, économie, QA, sécurité, roadmap, décisions, rapport d'installation.
- `src/` : code Luau synchronisé par Rojo (`shared` → ReplicatedStorage, `server` → ServerScriptService, `client` → StarterPlayerScripts).
- `assets/` : sources Blender, modèles, textures, animations, audio, références.
- `tests/` : unitaires, intégration, manuels. `tools/` : scripts Blender et de validation.

## Démarrer (non vérifié tant que Rokit/Rojo ne sont pas installés)
```powershell
rokit install
rojo serve
```
Puis, dans Roblox Studio, plugin Rojo → Connect.

## Travailler avec le studio
Ouvrir Claude Code dans ce dossier et parler au Studio Director en langage naturel (« Ajoute un système de télécabines »). Voir `docs/DELEGATION_TEST_PLAN.md`.
