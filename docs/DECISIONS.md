# Journal des décisions

Propriétaire : technical-writer · Dernière mise à jour : 2026-12-06 · Statut : **squelette initial, à remplir**

## DEC-001 — Emplacement et structure du projet (2026-12-06)
Statut : proposée (à valider par le propriétaire)
Contexte : aucun dépôt existant n'a été trouvé.
Décision : projet créé dans `Documents\MountainEmpireTycoon`, structure de la Partie 6 du prompt maître, plus `CLAUDE.md` (instructions natives du coordinateur pour Claude Code), `rokit.toml`, `selene.toml`, `stylua.toml`, `docs/reports/`.
Conséquences : Claude Code charge automatiquement `CLAUDE.md`, les agents de `.claude/agents/` et les skills de `.claude/skills/` quand il est lancé dans ce dossier.

## DEC-002 — Parallélisme initial des agents (2026-12-06)
Statut : acceptée (prompt maître, Partie 4)
Décision : 2 agents simultanés maximum jusqu'à réussite des tests de délégation.

## DEC-003 — Modèle des agents (2026-12-06)
Statut : proposée
Décision : tous les agents utilisent `model: inherit` (même modèle que la session principale). À revoir si le coût devient un problème (ex. modèle plus léger pour technical-writer).

## DEC-004 — Planches de référence visuelle v1 (2026-12-06)
Statut : acceptée (par le propriétaire)
Contexte : le propriétaire a fourni 5 planches de références visuelles.
Décision : elles servent de direction artistique (stockées dans `assets/references/moodboard-2026-12-06/`), pas de spécification technique. Les exigences sont dans `docs/ART_BIBLE.md` v0.1. Les assets sont des créations 3D originales.
Conséquences : toute validation d'asset s'appuie sur les critères de l'Art Bible §18.

## DEC-005 — Résultat des tests de délégation (2026-12-06)
Statut : acceptée (Studio Director)
Décision : routage validé (T0–T7). La limite de 2 agents simultanés est maintenue. L'écriture des sous-agents en mode non interactif passe par des permissions explicites par chemin.
