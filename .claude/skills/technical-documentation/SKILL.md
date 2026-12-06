---
name: technical-documentation
description: "Conventions de documentation du studio : structure des docs, journal des décisions (ADR courts), README, guides, statut de vérification. À utiliser pour écrire ou mettre à jour un document dans docs/ ou un README."
---
# Documentation technique

## Où écrire quoi
| Document | Propriétaire |
|---|---|
| docs/GDD.md | Game Designer |
| docs/NARRATIVE_BIBLE.md | Narrative Designer |
| docs/TECHNICAL_ARCHITECTURE.md | Lead Luau Developer |
| docs/ART_BIBLE.md | Art Director |
| docs/ECONOMY_DESIGN.md | Economy Designer |
| docs/QA_PLAN.md | QA Engineer |
| docs/SECURITY.md | Security Engineer |
| docs/ROADMAP.md | Studio Director |
| docs/DECISIONS.md, README.md, docs/guides/ | Technical Writer |

## Journal des décisions (format)
```
## DEC-<n°> — <titre> (AAAA-MM-JJ)
Statut : proposée | acceptée (par le propriétaire / le Studio Director) | remplacée par DEC-x
Contexte :
Décision :
Conséquences :
```
Une décision « acceptée par le propriétaire » ne se rediscute pas sans nouvel élément.

## Style
- Français, phrases courtes, titres explicites, tableaux pour les données.
- Toute commande documentée porte un statut : **vérifiée le AAAA-MM-JJ** ou **non vérifiée**.
- Pas de secret, pas de chemin personnel inutile.
- Mettre à jour la date « Dernière mise à jour » en tête de document.
