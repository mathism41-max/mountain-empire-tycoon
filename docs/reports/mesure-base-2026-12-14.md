# Mesure de la base en jeu, 14/12 (MET_Debug MeasureBase, Studio, profil d'essai neuf, drapeau MultiplicativeBuys allumé)

Liste rejouée : trajectoire du simulateur (docs/design/trajectoire_A_25min.csv), du carnet à Ads#8, SANS la 2e piste (pas de tracé prédéfini).
Statut : exécuté localement (Play Studio), commande `D:Invoke("MeasureBase", liste)`.

## Constats
1. **Guichet saturé à 26,5 clients/min**, alors que le modèle compte 53,3/min (15 × Léa et renforts × Equipment…). Les arrivées montent de 19 à 40/min, mais les clients servis plafonnent à 26,5 dès Partners#3 (vers 7:20 simulé). La file monte de 0 à 40 et la réputation baisse de 44,8 à 38,8. Tous les achats « arrivées » qui suivent ne servent donc plus qu'à allonger la file.
2. **Les améliorations du guichet sont rangées aux paliers 4 à 6** (Confort, Rapidité, Renfort de Léa) et sont cachées depuis DEC-179 : le joueur n'a aucun moyen de débloquer le goulot avant ~40 min.
3. **Base mesurée** : 554 €/s au carnet (544 prévus), 1 159 €/s à Ads#7, contre 1 831 €/s prévus (sans la 2e piste, x1,26 dans le modèle). Le facteur multiplicatif suit le modèle.
4. **Sans 2e piste, pas de télésiège**, donc pas de palier 2 : la liste s'arrête au palier 1 (Locked).

## Piste de recalage (pour demain, avec le game-economy-designer)
- Mettre la capacité du guichet dans le modèle (C mesurée = 26,5/min avec Léa seule) et ranger au moins une amélioration du guichet (débit) dans le palier 1, juste avant que les arrivées le dépassent ; ou baisser les arrivées des premières pastilles.
- Mesurer de la même façon avec la 2e piste tracée, et l'encaissement auto (DEC-179) du joueur derrière le guichet.

## Données brutes
Relancer `D:Invoke("MeasureBase", liste)` en Play (profil d essai) : une ligne `[Measure]` par achat dans le journal.
