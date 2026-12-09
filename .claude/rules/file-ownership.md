# Propriété des fichiers (organisation D5 : 5 rôles + UI/UX depuis la phase 2, D10)

Un seul agent propriétaire par zone. Un autre agent **propose** une modification dans son rapport ; le Studio Director la transmet au propriétaire.

| Zone | Propriétaire | Relecteur |
|---|---|---|
| CLAUDE.md, .claude/, docs/Decisions.md, docs/ROADMAP.md, README.md, docs/reports/point-* | Studio Director (session principale) | — |
| docs/GDD.md, docs/design/, src/shared/Config/Economy* (valeurs), tools/validation/economy* | game-economy-designer | lead-luau-developer |
| docs/TechnicalArchitecture.md, default.project.json, test.project.json, rokit.toml | lead-luau-developer | qa-engineer |
| src/ (code serveur, client, partagé) et tests/unit/, sauf src/client/UI/ | lead-luau-developer | qa-engineer |
| docs/ui/, src/client/UI/ (modules d'interface, Strings) | ui-ux | lead-luau-developer |
| assets/, tools/blender/, docs/ART_BIBLE.md | art-blender-artist | Studio Director |
| docs/NARRATIVE_BIBLE.md, docs/narrative/ (depuis D13, DEC-028) | narrative-designer | Studio Director |
| docs/analytics/, docs/reports/stats-* (depuis le 2026-12-09) | analyste-statistiques | game-economy-designer |
| docs/QA_PLAN.md, tests/integration/, tests/manual/, docs/reports/qa-*, docs/reports/security-*, docs/reports/perf-* | qa-engineer | — |

Agents archivés (`.claude/agents-archive/`, non chargés par Claude Code) : ils ne possèdent plus aucun fichier.
Documents en pause (gardés, plus mis à jour) : (NARRATIVE_BIBLE repris par narrative-designer depuis D13), ECONOMY_DESIGN, QA_PLAN, SECURITY, ROADMAP, DELEGATION_TEST_PLAN, design/PHASE1_SPEC, (docs/ui/ repris par ui-ux en phase 2). Voir DEC-008 dans `docs/Decisions.md`.
