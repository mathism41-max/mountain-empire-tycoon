# Courbe des euros par seconde : aujourd'hui, A et B

Dernière mise à jour : 2026-12-12
Auteur : game-economy-designer. Statut : **proposition** (aucune valeur changée pour la courbe). Simulation **exécutée localement** le 2026-12-12.
Demande : DEC-165, « à discuter : €/s qui grimpe beaucoup plus fort (simulation d'abord), temps mort vers 11 min ».
Simulateur : `py -3 -I -X utf8 tools/validation/economy_curve_eps_sim.py` (7 contrôles, tous passent). Graphique : `COURBE_EUROS_PAR_SECONDE.png` (même script, avec `--png`, sans `-I`).

![Euros par seconde, 0 à 60 min](COURBE_EUROS_PAR_SECONDE.png)

## 1. Ce que le jeu fait aujourd'hui

Joueur moyen qui sert au guichet. Primes, Fête ×2 et boosts non comptés.

| | 5 min | 10 min | 15 min | 30 min | 60 min | Gagné à 60 min |
|---|---|---|---|---|---|---|
| Aujourd'hui | 132 €/s | 210 €/s | 375 €/s | 771 €/s | 1,4 k €/s | 2,6 M € |

- **Ton test de midi est retrouvé** : avec 1,5 min de retard sur le joueur moyen (Léa vers 8 min au lieu de 6), le simulateur donne 272 €/s à 15 min et 422 €/s à 18 min. Tu as vu 278 et 420-600.
- **Pourquoi ça grimpe peu** : après le carnet, le jeu suit encore l'ancienne courbe (recette × temps^0,9). C'est moins qu'une droite : de 15 à 60 min, le €/s ne fait que ×4. La courbe B (paliers de renommée, DEC-093) est prête dans `Config/EconomyRenown`, mais elle n'est **pas allumée** (`Enabled = false`).
- **Le temps mort vers 11 min** : entre Léa et le carnet, **48 % des euros dépensés n'ajoutent aucun €/s**. Il y a la réparation du téléski (16 000 €) et l'équipement du guichet (caisse, 2e guichet, terminal : 20 500 €). En plus, le coup de pouce de l'ouverture baisse à chaque plaque de l'arche (×1,35 vers ×1,0) et mange une partie des gains. Le compteur affiché reste donc **deux fois plat pendant 2 min** : 198 €/s de 7:07 à 9:06, puis 245 €/s de 10:11 à 12:06. L'attente la plus longue est de 52 s, juste avant le 2e guichet. Pour ton rythme, elle tombe vers 11:20.
- Juste après le carnet, il y a même une attente de 69 s, puis jusqu'à 134 s entre deux achats avant 60 min.

## 2. Deux propositions

| | 15 min | 20 min | 30 min | 45 min | 60 min | 2 h | 3 h | Gagné à 60 min |
|---|---|---|---|---|---|---|---|---|
| Aujourd'hui | 375 | 604 | 771 | 1,1 k | 1,4 k | — | — | 2,6 M € |
| **A** | 914 | 1,7 k | 4,9 k | 12,4 k | **28,5 k** | 134 k | 914 k | 27 M € |
| **B** | 1,6 k | 5,1 k | 23 k | 96 k | **130 k** | 1,0 M | 5,0 M | 173 M € |

(€/s. Les 12 premières minutes ne changent pas.)

**A : allumer la courbe B de DEC-093 (déjà chiffrée objet par objet)**
- Leviers :
  - 10 paliers de renommée. On passe chacun par un grand achat, et la recette fait un saut de ×1,5 à ×1,67. Le carnet ouvre le palier 1 : 240 → 500 €/s environ.
  - Dans un palier, des niveaux sans fin sur 6 lignes (arche, téléski, télésiège, guichet, location, café). Chaque niveau coûte environ 0,3 à 1 min de recette et rapporte un peu plus d'affluence.
  - Les prix suivent la recette (règle des minutes de recette).
- Rythme : le €/s double toutes les 5 min environ de 13 à 27 min (palier 1, ×6,7), puis toutes les 15 min (palier 2, ×5), puis toutes les 30 min (palier 3, ×4,8).
- Attentes : 34 s au plus du carnet à 15 min, 70 s au plus de 15 à 60 min. Il y a 220 achats par heure, un toutes les 16 s.
- Sécurité : le contenu du lancement est fini en 29 h. La limite 2^53 n'est atteinte qu'à 65 h. `economy_curve_b_sim` et `economy_accel_sim` passent tous leurs contrôles.

**B : « départ express »**
- Leviers : les mêmes objets que A, mais les prix des paliers 1 et 2 coûtent 2,5 fois moins de minutes de recette, et ceux du palier 3 deux fois moins. Le joueur traverse ces paliers 2 à 2,5 fois plus vite. Ensuite, c'est A avec 64 min d'avance.
- Rythme : le €/s double toutes les 2 min au début. On atteint 1 M €/s vers 2 h.
- Attentes : 29 s au plus. Il y a 373 achats par heure, un toutes les 10 s.
- Sécurité : le contenu du lancement est fini en 27,9 h (minimum permis : 27 h). La limite 2^53 recule à 63,9 h (minimum permis : 58 h).

## 3. Recommandation : A

1. **Ça grimpe vraiment.** Par rapport à aujourd'hui, A donne ×6 à 30 min et ×20 à 60 min. On a gagné 27 M € à 1 h et presque 1 M €/s à 3 h (914 k). Le compteur ne cesse jamais de monter.
2. **Tout est déjà fait côté économie.** Les prix sont recalés objet par objet, simulés jusqu'à 35 h et validés (DEC-093, DEC-144). Il faut seulement les brancher : c'est du travail du Lead (liste du §24 de `ARGENT_QUI_ACCELERE.md`), pas une nouvelle conception.
3. **Les attentes après le carnet disparaissent** : 69 → 34 s, et 134 → 70 s.
4. **B monte plus vite, mais il a trois défauts.**
   - Il s'essouffle au mauvais moment : de 33 à 60 min, il ne fait que ×2,2, contre ×4,8 pour A. Tu retrouverais la sensation « ça ne grimpe plus », mais à 130 k €/s.
   - Il demande un achat toutes les 10 s.
   - Il use le contenu une heure plus tôt.
   B reste un réglage possible : si A paraît encore lent en test, on règle la vitesse des paliers 1 et 2 (2 au lieu de 2,5, par exemple), toujours avec le simulateur.

**Pour le temps mort de 11 min** (en plus de A, à trancher) : placer le 2e guichet après le carnet. Il ne sert pas avant : Léa suit seule les arrivées jusqu'au carnet. Simulé : le carnet arrive environ 1 min plus tôt (11:12) et l'attente de 52 s disparaît. Mais 6 contrôles du début fixent l'heure du carnet pour que la courbe B démarre au même endroit. Il faudrait les recaler, ce qui demande ton accord. Ce n'est pas appliqué.

## 4. Ce qu'il faut pour allumer A (Lead, puis QA)

- `Limits.MaxCents` passe de 1e14 à 9e15, avec un aller-retour de sauvegarde vérifié en Studio.
- Gardes de gains (earnRate) à formules : `EconomyRenown.Guards`.
- Renommée et affluence branchées sur toute recette client.
- Niveaux sans fin par palier.
- Migration des profils (sur la place de test d'abord).
- Format court de l'argent (k, M, Md, Bn).
- Specs qui figent des prix.

Détail : `ARGENT_QUI_ACCELERE.md` §24. Ensuite, `EconomyRenown.Enabled = true` après un Play. La relecture par un 2e agent est obligatoire (argent, sauvegarde).
