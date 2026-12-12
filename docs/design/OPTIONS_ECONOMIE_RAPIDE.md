# Économie plus rapide : 3 options pour les 15 premières minutes

Dernière mise à jour : 2026-12-12 (soir). Auteur : game-economy-designer.
Statut : **simulation exécutée localement**, rien de branché, aucune valeur de Config changée.
Simulateur : `py -3 -I -X utf8 tools/validation/economy_fast_options_sim.py` (8 contrôles, tous passent ; environ 1 min).
Point de départ : le jeu de ce soir (commit `44079195`, SpendFactor = 2). Détails du modèle : en-tête du simulateur.

## Ce qu'il faut savoir avant de lire

- **Ce soir** : 283 €/s à 5 min, **561 €/s à 10 min** (le chiffre que tu as vu), Léa à 5:02, carnet à 7:53.
- **La courbe A' (DEC-168), branchée demain avec ses prix ×2, donne déjà 1,8 k €/s à 10 min et 3,4 k à 15 min** (colonne « R0 » ci-dessous). C'est la référence de toutes les options. Les 3 options s'ajoutent à elle.
- **Deux garde-fous limitent tout** : le solde à 35 h doit rester sous 50 % de la limite 2^53, et la limite 2^53 doit tenir au-delà de 58 h. R0 est déjà à 45 % et 58,1 h : **un facteur permanent de plus casse les deux**. Le contenu du lancement (garde 27 h) tient dans tous les cas si on recale les prix d'après le carnet.
- **Le rythme des achats est déjà bon** : un achat toutes les 9 à 10 s en moyenne, jamais plus de 45 s d'attente pour le joueur moyen et le rapide (repère : 20 à 40 s). Le remboursement médian reste à 3 à 7 min (repère : 2 min) : aucune option ne l'atteint (la plus proche, C : 3 min).

## Les profils

| Profil | Ce qu'il fait |
|---|---|
| Moyen | achète tout dans l'ordre, sert au guichet |
| Améliore peu | une plaque sur deux, sert une demi-minute sur deux, n'ouvre pas la fiche du téléski ; après le carnet : joueur « prudent » (efficacité 0,85) |
| Rapide | achète vite, saute la cinématique |

## R0, la référence (A' avec prix ×2)

| Profil | Rembours. médian | Écart moyen / pire | €/s à 5 / 10 / 15 min | Léa | Carnet |
|---|---|---|---|---|---|
| Moyen | 309 s | 10 s / 34 s | 283 / 1,8 k / 3,4 k | 5:02 | 7:53 |
| Améliore peu | 1 358 s | 27 s / 128 s | 76 / 317 / 570 | 5:09 | 7:17 |
| Rapide | 426 s | 10 s / 33 s | 320 / 2,8 k / 4,3 k | 4:16 | 6:33 |

Contenu du lancement : 28,1 h. 2^53 : 58,1 h. Solde à 35 h : 45 %.

## Option A : tous les prix et tous les gains ×10 (ou ×100)

| Profil | Rembours. médian | Écart moyen / pire | €/s à 5 / 10 / 15 min (×10) | Léa | Carnet |
|---|---|---|---|---|---|
| Moyen | 309 s | 10 s / 34 s | 2,8 k / 18,2 k / 34,4 k | 5:02 | 7:53 |
| Améliore peu | 1 358 s | 27 s / 128 s | 767 / 3,1 k / 5,7 k | 5:09 | 7:17 |
| Rapide | 426 s | 10 s / 33 s | 3,2 k / 28,5 k / 43,1 k | 4:16 | 6:33 |

Avec ×100 : 28,3 k / 182,8 k / 344,4 k €/s (moyen). **Le rythme est exactement celui de R0** (même Léa, même carnet, vérifié par simulation) : les chiffres impressionnent, le jeu n'avance pas plus vite. **Le coût est lourd** : la limite 2^53 tombe à 41,4 h avec ×10 (27,6 h avec ×100, avant la fin du contenu) et le solde à 35 h dépasse la limite (450 % avec ×10) ; le contenu de 28,1 h tient. Le forfait passerait de 500 à 5 000 € (DEC-126 avait déjà mis ×100 sur les prix) et il faudrait migrer les sauvegardes. *Complexité : code et migration (réécrire toute la Config, convertir les soldes).* Seule la version « affichage » (`MoneyDisplay.UnitsPerEuro`, ×10 à l'écran sans toucher aux valeurs) est sans risque, et purement cosmétique.

## Option B : recette par client ×3 ou ×4 plus forte que les prix

Deux versions, car un facteur permanent casse les garde-fous.

**B1, ×3 permanent jusqu'au palier 1, qui s'éteint aux paliers 2 à 4** (SpendFactor 6 ; prix d'après le carnet ×6 au palier 1, puis ×4,3, ×2,3, ×2 : recalage par `economy_curve_b_sim --write`).

| Profil | Rembours. médian | Écart moyen / pire | €/s à 5 / 10 / 15 min | Léa | Carnet |
|---|---|---|---|---|---|
| Moyen | 243 s | 9 s / 38 s | 1,3 k / 9,1 k / 12,9 k | 3:25 | 5:24 |
| Améliore peu | 1 334 s | 23 s / 128 s | 949 / 1,6 k / 2,0 k | 3:04 | 4:11 |
| Rapide | 416 s | 9 s / 45 s | 5,0 k / 9,8 k / 14,9 k | 2:29 | 4:07 |

Le moyen a **×5 sur R0 à 10 min** et le carnet 2:29 plus tôt. Contenu : **28,0 h si on recale les prix d'après le carnet** (sans recalage : 9,4 h, la garde 27 h est cassée). 2^53 58,1 h et solde 45 % comme R0 : le facteur revient à ×2 au palier 4 (soit environ 1 h 15 de jeu). Les grands achats des paliers 2 et 3 ne font plus que +5 % de recette au lieu de ×1,47 et ×2 (le facteur qui s'éteint absorbe le saut) : **les paliers se sentent moins**. Variante qui garde le palier 2 : X = 6, 6, 3,15, 2,0 (palier 3 : +5 %, palier 4 : +6 %). *Complexité : Config + code (facteur lu au palier de renommée, prix d'après le carnet par palier, passe de calage), relecture d'un 2e agent (argent).*

**B2, ×4 qui s'éteint avec l'arche** (comme le coup de pouce de DEC-162 : table de `WelcomeBoost` 4,0 / 4,0 / 2,9 / 2,1 / 2,0 / 1,9 / 1,6 / 1,3 / 1,1 / 1,0 / 1,0, SpendFactor 2 inchangé, valeur 1 au carnet : l'après-carnet est celui de R0).

| Profil | Rembours. médian | Écart moyen / pire | €/s à 5 / 10 / 15 min | Léa | Carnet |
|---|---|---|---|---|---|
| Moyen | 345 s | 9 s / 36 s | 445 / 3,0 k / 4,2 k | 3:24 | 5:36 |
| Améliore peu | 1 365 s | 23 s / 128 s | 316 / 546 / 668 | 3:04 | 4:11 |
| Rapide | 417 s | 9 s / 40 s | 1,0 k / 3,1 k / 4,7 k | 2:27 | 4:58 |

Le moyen gagne 2:17 sur le carnet et **×1,7 sur R0 à 10 min** (×5 sur ce soir). Contenu 28,0 h, garde-fous inchangés (aucun facteur permanent). **Limite** : avec la table, un joueur qui saute des plaques de l'arche voit le compteur reculer de 8 à 20 % à un achat (3 cas mesurés avec ×3) ; indexer le facteur par les arrivées de l'arche (puissance, simulée : jamais de recul) règle cela. *Complexité : Config seule pour la table (le Lead branche SpendFactor, déjà prévu), un peu de code pour l'indexation par les arrivées.*

## Option C : chaque plaque multiplie la recette (×1,12 par plaque, 10 plaques)

| Profil | Rembours. médian | Écart moyen / pire | €/s à 5 / 10 / 15 min | Léa | Carnet |
|---|---|---|---|---|---|
| Moyen | **183 s** | 9 s / 34 s | 445 / 6,9 k / 12,2 k | 4:50 | 6:36 |
| Améliore peu | 492 s | 28 s / 169 s | 107 / 626 / 1,0 k | 5:01 | 6:27 |
| Rapide | 217 s | 10 s / 40 s | 958 / 9,9 k / 14,7 k | 3:54 | 5:28 |

C est la **seule option qui rapproche le remboursement des 2 min** (3 min pour le moyen) : chaque plaque rapporte un vrai saut, avec la même recette que B1 au carnet (×3,1 par rapport à R0). Même problème de garde-fous que B1 (2^53 à 51,2 h, solde 140 %, contenu 9,1 h sans recalage) : il faut le même facteur qui s'éteint aux paliers (X 6,2 → 4,4 → 2,3 → 2,0), prix recalés. Si on abaisse plutôt le départ pour tenir les garde-fous, le jeu devient trop lent (carnet à 13:32). *Complexité : la plus grosse (code : effet multiplicatif des plaques, `PadIncomePerSecond` et affichages à refaire, calage complet), à garder pour après le lancement.*

## Recommandation

1. **Garder A' avec prix ×2 demain** (R0) : 1,8 k €/s à 10 min contre 561 ce soir, sans nouvelle décision.
2. **B2 en premier** (Config seule, rapide à brancher) : Léa à 3:24, carnet à 5:36, 3,0 k €/s à 10 min, garde-fous intacts. Prendre l'indexation par les arrivées si le Lead peut.
3. **B1 si tu veux de vrais gros chiffres** (9 k à 10 min, 13 k à 15 min) : à faire demain avec le branchement de la courbe, parce qu'il touche le calage des prix des paliers ; coût : paliers 2 et 3 moins marqués.
4. **Ne pas faire A en vrai** (casse 2^53 et le solde, ne change pas le rythme). **C après le lancement.**
5. **Le joueur « améliore peu »** reste à 317 à 1 358 s de remboursement dans toutes les options : le mal vient des prix fixes d'après le carnet, pas du début. Une piste à simuler à part : un prix d'après le carnet qui suit le niveau de l'arche du joueur.

## Limites de la simulation

- Après le carnet, les profils « peu » et « rapide » utilisent la courbe A' du joueur central, étirée dans le temps (même modèle que B et A') ; le facteur qui s'éteint par les arrivées laisse au joueur « peu » un reste de facteur après le carnet (borne basse indiquée par le simulateur : 546 et 668 €/s à 10 et 15 min).
- Option C : les multiplicateurs s'ajoutent à l'additif actuel (la vraie C le remplacerait).
- Le remboursement compte les achats qui ajoutent des €/s au compteur ; les autres (Léa, apparences, caisse) sont écartés.
- `economy_curve_b_sim --write` n'a **pas** été lancé : les prix par palier de B1 et C sont des rapports, pas des valeurs de Config.
