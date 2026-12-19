# Nouveau début : essais à 2 joueurs et à la manette (19/12/2026, nuit)

Statut : **vérifié en jeu dans Studio** (Play), profils d'essai neufs `_DEV` (192 et 193). Pas testé sur PS5 ni sur un serveur en ligne.

## 1. Plusieurs joueurs (serveur + clients séparés, `StudioTestService`)
Script temporaire, retiré après l'essai.

| Essai | Résultat |
|---|---|
| 2 joueurs, un profil et une boucle chacun, guichets à 1 000 studs | ok |
| Début complet joué en même temps pour les deux (preuve `HandsOnProof`, 147 étapes chacun, argent compris) | ok, 0 échec |
| 3e joueur qui arrive en cours de partie | ok, il reçoit sa boucle |
| Joueur 1 qui part | ok, sa boucle est retirée |
| Joueur 2 après ce départ | ok, 6 clients, l'argent continue |
| Erreurs rouges serveur et clients | 0 |

**Non prouvé** : un joueur qui appuie au guichet d'un autre. Le téléporter là-bas n'a pas tenu (il était resté à 1 006 studs, refus `TooFar`). À voir à deux, en marchant.

## 2. Manette
**Limite importante** : l'outil de Studio envoie les touches de manette comme un clavier, et aucune manette virtuelle ne peut être branchée. J'ai donc déclenché, pour chaque touche, l'action du jeu qui lui est liée (contexte actif de plus haute priorité). Cela vérifie les liaisons, l'ordre des contextes et la sélection à l'écran. Cela ne vérifie **ni les sticks, ni les vibrations, ni les icônes PS5, ni la touche physique**.

| Étape | Touches | Résultat |
|---|---|---|
| Réparer le téléski | Carré (gros plan ouvert avec E lors d'un contrôle) | ok |
| Ouvrir le PC, changer d'onglet, revenir | Carré, R1, L1, Rond | ok, une sélection visible à chaque écran |
| Poser la 1re piste | Croix, Croix | ok |
| Tamponner, prendre, donner | Carré | ok, jusqu'à 20 clients servis |
| Acheter verte B, 4 paires, skis neufs, 2e râtelier, verte C | Croix, Croix | ok, un achat par validation |
| Embaucher Léa, l'améliorer 2 fois | R1, Croix | ok, un niveau par appui |
| Revenir dans la partie | aucune | ok, achats et Léa retrouvés |

Argent d'essai ajouté (800 000 €) avant les achats : le rythme d'argent n'est pas testé ici. 0 erreur rouge.

## 3. Corrigé
- Fiche de Léa : le « € » de « +10 € » passait seul à la ligne. Espace insécable (`HandsOnPcController`), vu à l'écran. Pas de test automatique : c'est un texte fixe.

## 4. Fausse alerte
Caméra parfois figée pendant l'essai : c'est l'outil de Studio qui la remet en mode fixe (message dans la console). Sans lui, le geste rend bien la caméra.

## 5. Tests automatiques
242 fichiers, 2 777 réussis, 0 échoué.
