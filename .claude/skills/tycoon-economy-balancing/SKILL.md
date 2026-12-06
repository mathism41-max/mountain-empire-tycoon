---
name: tycoon-economy-balancing
description: "Méthode d'équilibrage économique d'un tycoon : courbes de coûts et revenus, temps de rentabilité, détection de stratégies dominantes, monétisation éthique. À utiliser pour fixer ou modifier une valeur économique."
---
# Équilibrage économique tycoon

## Métriques clés
- **Temps de rentabilité (payback)** = coût / revenu net par minute. Cible : 2–6 min en début de jeu, 10–30 min en milieu, jamais > 60 min sans objectif intermédiaire.
- **Temps entre déblocages** : un nouvel objectif significatif toutes les 3–10 minutes de jeu actif en début de partie.
- **Ratio actif/passif** : l'action directe rapporte 1,5–3× l'automatisation sur la même tâche.

## Courbes
- Coût d'amélioration niveau n : `base × croissance^n` avec croissance 1,15–1,6 selon la catégorie.
- Revenu : croissance plus lente que le coût pour créer des choix, compensée par de nouvelles sources (diversification > empilement).

## Stratégies dominantes
Pour chaque catégorie de bâtiment, calculer revenu/coût/espace. Si une option est meilleure sur les trois axes à tous les stades, c'est un bug d'équilibrage.

## Outil
Les simulations se font en Python dans `tools/validation/economy_sim.py` (à créer) lisant les valeurs de `src/shared/Config/Economy*`. Sortie : tableau des temps d'atteinte de chaque palier.

## Monétisation éthique
- Achats Robux **uniquement cosmétiques** (décors, thèmes, tenues, effets) : aucun accélérateur, aucun revenu doublé, aucun visiteur en plus, aucun effet sur la simulation (audit, section Boutique et fidélisation ; DEC-009).
- Coffres : gagnables en jouant et achetables avec les mêmes chances, chances affichées (total 100 %), doublons convertis en éclats, aucun faux « presque gagné », ni échange ni revente, achat masqué si `PolicyService.ArePaidRandomItemsRestricted`.
- Pas de série de connexion punitive, pas de compte à rebours d'achat.
- Aucune création de produit développeur/gamepass réel sans accord du propriétaire.

## Format de proposition
Valeur actuelle → nouvelle valeur, justification, simulation avant/après, effet sur les autres catégories.
