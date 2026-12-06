---
name: qa-testing-workflow
description: "Méthode QA du studio : plan de test, cas de test, rapport de bug, tests unitaires/intégration/manuels Roblox, preuve de validation. À utiliser pour tester, reproduire un bug ou valider une fonctionnalité."
---
# Workflow QA

## Types de tests
- **Unitaires** (`tests/unit/`) : modules purs (calculs économiques, utilitaires). Exécution prévue via un runner Luau (choix à enregistrer : TestEZ/Jest-Lua dans Studio, ou Lune hors Studio).
- **Intégration** (`tests/integration/`) : services ensemble, en Studio (Play Solo / Clients et serveur).
- **Manuels** (`tests/manual/`) : procédures pas à pas pour le propriétaire.

## Gabarit de cas de test
```
ID : TC-<système>-<n°>
Préconditions :
Étapes : 1. ... 2. ...
Résultat attendu :
Résultat obtenu :
Preuve : (sortie, log Studio, capture)
Statut : Réussi | Échoué | Bloqué | Non exécuté
```

## Gabarit de rapport de bug
```
BUG-<n°> — titre court
Gravité : bloquant | majeur | mineur | cosmétique
Reproduction (étapes exactes) :
Attendu / Obtenu :
Fréquence :
Environnement : Studio version, mode, nb de joueurs
Module propriétaire présumé :
```

## Règles
- « Le code a l'air correct » n'est **jamais** une preuve.
- Sauvegardes : tester avec un DataStore de développement (suffixe `_DEV`), jamais celui de production.
- Chaque critère d'acceptation de la spécification devient au moins un cas de test.
- Un correctif est validé seulement après ré-exécution du cas qui échouait.
