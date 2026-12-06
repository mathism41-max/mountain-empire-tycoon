---
name: ski-resort-game-design
description: "Cadre de conception gameplay d'un tycoon de station de ski : cinq piliers, boucles de jeu, infrastructures, activités directes, signature features. À utiliser pour écrire une spécification fonctionnelle ou équilibrer les piliers."
---
# Game design — tycoon de station de ski

## Les cinq piliers (chaque fonctionnalité en sert au moins un, idéalement deux)
1. Construction — 2. Gestion — 3. Activités directes — 4. Exploration — 5. Multijoueur/social.

## Boucles
- **Seconde à seconde** : skier, conduire une dameuse, servir, placer un bâtiment.
- **Minute** : encaisser, améliorer, répondre à un besoin visiteur (Mountain Pulse).
- **Session** : débloquer un secteur, une remontée, une spécialisation.
- **Long terme** : réputation, musée de la station, prestige, défis entre amis.

## Actif ET gestionnaire
Toute tâche automatisable par un employé doit aussi être faisable par le joueur, avec un bonus pour l'action directe (qualité, vitesse) sans rendre l'automatisation inutile.

## Gabarit de spécification fonctionnelle
```
# <Fonctionnalité>
Piliers :
Objectif joueur :
Déblocage :
Règles :
États / transitions :
Interactions avec autres systèmes :
Données nécessaires (Config) :
Cas limites :
Anti-frustration :
Critères d'acceptation (testables) :
- [ ] ...
Questions ouvertes pour le propriétaire :
```

## Anti-patterns à refuser
- Attente artificielle sans action possible ; progression bloquée derrière un achat Robux.
- Fonctionnalité qui n'est visible que dans un menu.
- Copie de mécaniques identifiables d'un jeu précis (étudier le principe, réinventer l'exécution).
