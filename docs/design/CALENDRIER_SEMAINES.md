# Calendrier des cadeaux v3 : l'argent de la version A, avec des skins de rareté qui donnent envie de revenir

Version 3.0 · 2026-12-11 · Propriétaire : game-economy-designer · Relecteur : lead-luau-developer
Statut : **proposition**. La Config reste la version A (DEC-146, branchée). **La v3 n'est pas branchée** : elle attend le créateur.
Retour du créateur sur la v1 et la v2 :
- jours 4 et 5 validés ;
- jour 6 à changer ;
- jour 7 : les **skis en bois avec un skin de rareté** (Mythique ou Divin) ;
- skins aux couleurs de rareté acceptés **sur les cosmétiques seulement** (ni bâtiments, ni objets) ;
- jour 8 : « voir plus grand » qu'une plaque ;
- jour 9 : un titre n'est pas assez tape-à-l'œil ;
- **chaque jour donne mieux que la veille** ; en semaine 1, les jours 2 à 4 doivent donner envie de revenir.

Simulateur : `py -3 -I -X utf8 tools/validation/economy_calendar_weeks_sim.py` (variante « v3 proposée », contrôles S1 v3 à S7 v3). Exécuté localement le 2026-12-11 : **18/18 contrôles OK**. Les versions A (Config) et B restent simulées.

---

## 0. En bref

- **L'argent, les boosts et les coffres sont ceux de A**, rangés pour que l'argent ne baisse jamais d'un jour au suivant, en semaine 2 et dans les semaines générées.
  - Le seul changement de contenu est le jour 6 : un coffre du sommet et 2 chocolats remplacent la Fête de 3 min et le coffre alpin.
  - Sur 30 cadeaux : 307 minutes de recette, contre 312 pour A. La fin du contenu bouge de 2 minutes.
- **3 points d'escalade.**
  1. **Jours 2 à 4 forts** : coffre de glace Épique+, puis clé de glace Légendaire+, puis **les skis en bois de Steve** (skin Rare), visibles à chaque descente.
  2. **Jour 7** : les skis passent au **skin Mythique**, en rouge brillant. Ils montent d'un skin chaque jour : Rare, Épique, Légendaire, Mythique.
  3. **Jour 14, plus grand encore** : le **chien de Steve en skin Divin**. Les skis et la traînée passent eux aussi au **Divin**, en arc-en-ciel doré. La clé de glace et 15 min de recette s'y ajoutent.
- **Jour 8** : la **cabine-œuf de Steve**, un monument de la place qui s'allume la nuit. C'est un monument, donc sans skin de rareté.
- **Jour 9** : à la place du titre, la **traînée de poudreuse de Steve** (skin Épique), qui monte ensuite en Légendaire (jour 11), Mythique (jour 13) et Divin (jour 14).
- **Pack Pionnier** : la 1re semaine reste à 55 % du pack en argent (limite : 60 %). Le pack garde **le seul Divin de la 1re semaine**, la motoneige Pionnier : le meilleur skin du calendrier, cette semaine-là, est Mythique.
- **Aucun vêtement** (DEC-100 tient toujours) : skis, traînée, compagnon et monument seulement.

---

## 1. Le calendrier jour par jour (pour le créateur)

« min » = minutes de recette du joueur moyen au moment du cadeau. Fêtes et boosts sont comptés comme lancés tout de suite. Chaque coffre compte l'argent moyen de son bonus.

| Cadeau | Ce que le joueur reçoit | Pourquoi c'est mieux que la veille | Argent |
|---|---|---|---|
| 1 | 20 € + Fête ×2 de 5 min + coffre en pin (Config) | le 1er cadeau | 5 min |
| 2 | **coffre de glace Épique ou mieux** (Config) | un coffre rare garanti, ouvert dans l'arène | 0,5 min |
| 3 | **clé de glace : Légendaire ou mieux** (Config) | la rareté garantie monte d'un cran | 3,3 min |
| 4 | coffre en pin + coffre alpin + 2 chocolats de chance (validé) + **les skis en bois de Steve, skin Rare (bleu)** | le 1er objet **à soi pour toujours**, visible à chaque descente ; l'écran « Demain » montre la barre des skins (1/5) | 0,3 min |
| 5 | coffre de l'aurore + coffre en pin (validé) + **skin Épique des skis (violet)** | les skis changent de couleur ; le coffre de l'aurore remplace l'alpin | 0,5 min |
| 6 *(changé)* | 5 min de recette + **coffre du sommet** + 2 chocolats + **skin Légendaire des skis (or brillant)** | 1er argent de la semaine depuis le jour 1 ; coffre du sommet ; skin doré | 6 min |
| 7, sommet | 10 min + coffre de l'aurore + coffre du sommet + **skin Mythique des skis (rouge brillant)** | le plus gros argent et les plus beaux skis de la semaine | 11,5 min |
| 8 | Fête 5 min + coffre en pin + **la cabine-œuf de Steve** (monument de la place, s'allume la nuit, les clients s'y prennent en photo) | un **monument**, plus grand qu'une plaque | 5 min |
| 9 | Fête 5 min + 2 coffres en pin + 2 chocolats + **traînée de poudreuse de Steve, skin Épique** | un effet qui se voit à chaque virage, et un coffre de plus | 5 min |
| 10 | 5 min + coffre de l'aurore | plus d'argent, coffre de l'aurore | 5,5 min |
| 11 | 5 min + Fête 3 min + coffre en pin + **skin Légendaire de la traînée** | plus d'argent, traînée dorée | 8 min |
| 12 | 10 min + coffre en pin | plus d'argent | 10 min |
| 13 | 10 min + Fête 3 min + coffre en pin + **skin Mythique de la traînée** | plus d'argent, traînée rouge brillant | 13 min |
| 14, grand sommet | 15 min + coffre de l'aurore + **clé de glace** (DEC-120) + **le chien de Steve, skin Divin** + **skin Divin des skis et de la traînée** | tout passe au Divin ; un compagnon qui suit le joueur partout | 18,8 min |
| **Semaine générée**, jour 1 | Fête 5 min + coffre en pin | — | 5 min |
| jour 2 | 5 min + coffre de l'aurore | plus d'argent | 5,5 min |
| jour 3 | 5 min + Fête 3 min + coffre en pin | plus d'argent | 8 min |
| jour 4 | 10 min + coffre en pin | plus d'argent | 10 min |
| jour 5 | 10 min + Fête 3 min + coffre en pin | plus d'argent | 13 min |
| jour 6 | **boost ×3 15 min** + 2 coffres en pin + 2 chocolats | un boost ×3 | 30 min |
| jour 7 | **boost ×3 15 min** + coffre de l'aurore | 2e boost, coffre de l'aurore | 30,4 min |

- **La semaine générée se répète.** Elle reprend exactement le contenu de A, rangé du plus petit au plus grand : les deux boosts ×3 passent aux jours 6 et 7. Elle ne donne pas de cosmétique ; ce sont les coffres qui changent ce qu'on reçoit.
- **Option pour plus tard** : un skin de saison des skis de Steve (sans couleur de rareté) apporté par chaque saison.
- **Semaine 1** : l'argent ne peut pas monter, à cause de la règle du pack (§2). L'escalade se fait donc par les coffres (Épique+, puis Légendaire+) et par le skin des skis, qui monte d'un rang chaque jour du 4 au 7.
- **Les jours 4 et 5 validés** gardent tout leur contenu ; seul le skin du jour s'ajoute. Si le créateur ne veut rien ajouter au jour 5, l'échelle peut aller directement du Rare au Légendaire.

---

## 2. Contrôles (variante v3, exécutés le 2026-12-11)

| Règle | Résultat v3 | Version A (Config) |
|---|---|---|
| Aucun palier sauté | 0 | 0 |
| Aucun palier raccourci de plus de 25 % par un cadeau (5 profils) | **20,0 %** au pire (joueur de 15 min par jour, cadeau 20) | 21,5 % |
| Plafonds des boosts (Fête ≤ 9 min par cadeau ; boosts gagnés de la Config ; ≤ 30 min par jour ; ≤ ×5) | oui | oui |
| Chocolat de chance : jamais vendu, au plus 2 par cadeau | oui | oui |
| Collection : au plus +2,5 semaines d'avance (DEC-120). Les cosmétiques du calendrier sont hors de la collection des coffres | **+1,55 sem.** | +1,86 sem. |
| Pack Pionnier : 1re semaine sous 60 % en argent, et aucun Divin du calendrier avant le cadeau 8 | **55 %** ; meilleur skin de la semaine : Mythique | 59 % |
| Cosmétiques donnés une seule fois ; skins de rareté seulement sur les cosmétiques portés ; échelles strictement croissantes ; jour 7 Mythique, jour 14 Divin | oui (skis 4:Rare → 5:Épique → 6:Légendaire → 7:Mythique → 14:Divin ; traînée 9:Épique → 11 → 13 → 14:Divin) | — |
| Chaque jour au moins la veille : en semaines 2 à 4, l'argent ne baisse jamais ; en semaine 1, un skin de rang plus haut chaque jour du 4 au 7 | oui (semaine 2 : 5,0 / 5,0 / 5,5 / 8,0 / 10,0 / 13,0 / 18,8 min) | non (A : 5 puis 8 puis 10 puis 5…) |
| Recette donnée par 30 cadeaux | 306,7 min | 311,5 min |
| Avance sur la courbe B, joueur moyen | 7 h 58 (A : 8 h 00) ; fin du contenu vers 21 h, comme A | — |

L'écart de collection entre v3 (+1,55) et A (+1,86) est du bruit de tirage, environ ±0,3 semaine. La v3 donne un coffre du sommet au lieu d'un alpin, une seule fois.

---

## 3. Cosmétiques et skins nécessaires

| Objet | Existe déjà ? | À faire | Art (estimation) | Code (estimation) |
|---|---|---|---|---|
| **Skis en bois de Steve** | **oui** : `MET_Skis_Emile` et son bâton (ce sont déjà les skis équipés du joueur, `Config/Equipment`). Les skis du catalogue changent seulement l'image du dessus (`MET_Skis_Emile_SkiTop`, bande `Stripe`) | 5 skins de rareté : Rare bleu, Épique violet, Légendaire or brillant, Mythique rouge brillant, Divin arc-en-ciel doré (règles de l'ART_BIBLE §47) | ~0,5 j (5 images de dessus + bandes ; brillant et reflets) | ~0,5 j (choix du skin, 5 bits sauvegardés hors de l'ordre des coffres) |
| **Effet Divin animé** (skis, traînée, chien) | le style `Rainbow` existe pour les cadres d'interface (`Config/Rarities`), pas en 3D | un dégradé doré qui tourne lentement | ~0,5 j | ~0,25 j |
| **Traînée de poudreuse de Steve** | des traînées existent : `TrailFlakes`, `TrailBlueMist`, `TrailStars` (Rare) | 1 réglage de particules, en 4 skins (Épique, Légendaire, Mythique, Divin) | ~0,5 j | ~0,25 j |
| **Chien de Steve** (compagnon) | **en partie** : le chien d'attelage `MET_Animal_SledDog_Run` existe, avec un rig quadrupède ; le suivi des compagnons existe (`CompanionService`, `Config/Companions`) | animations Idle, Walk, Sit et Joy ; pelage Divin ; nom (narration) | ~1 à 1,5 j (rig réutilisé, au lieu de 2 j) ; **action manuelle** : publier les animations | ~0,5 j |
| **Cabine-œuf de Steve** (monument) | non | modèle de la cabine rouge des années 60, éclairage de nuit | ~1 j | ~0,5 j (emplacement fixe + `GrantGift` + photo des clients) |
| **Écran « Demain »** et barre des skins (1/5) | l'écran du cadeau existe (DEC-146) | silhouette du cadeau suivant, barre de progression des skins | — | ui-ux ~0,5 j |
| **Total** | | | **~3,5 à 4 j d'Art** | **~2,5 j de code + 0,5 j d'UI** |

Sauvegarde : environ 11 identifiants (5 skins de skis, 4 skins de traînée, chien, cabine), rangés hors de l'ordre figé des coffres, comme les objets du pack. Le budget DEC-065 est à vérifier par le Lead.

---

## 4. Proposition pour `PLAN_BOUTIQUE.md` (rien n'est appliqué)

**Le risque.** Le calendrier donne gratuitement un skin Mythique au jour 7, puis un compagnon et des skins Divins au jour 14. Si rien ne les distingue des objets vendus, trois choses perdent de leur attrait : un Divin tiré d'un coffre de l'aurore (129 R$), le titre doré du VIP, et la motoneige du pack.

**Règle de complémentarité proposée : trois familles qui ne se mélangent jamais.**

| Famille | D'où elle vient | Ce qu'elle dit du joueur | Règle |
|---|---|---|---|
| **Héritage de Steve** | calendrier seulement | « je reviens chaque jour » | jamais vendue, jamais en coffre ; un seul modèle par objet (les skis de Steve, sa traînée, son chien) ; petit sceau « Héritage » sur la carte de l'objet |
| **Collection** | coffres (gagnés ou achetés) | « je collectionne » | inchangée : 115 objets, chances affichées |
| **Boutique** | achat direct en Robux | « je choisis mon style » | jamais dans le calendrier ni dans un coffre |

**Ce qui reste attractif en boutique, et comment le garder.**
1. **Pack Pionnier** : il reste le seul Divin de la 1re semaine (contrôle S5 v3). Ajouter au texte : « la seule motoneige Divine du jeu ».
2. **Coffres en Robux** : le calendrier ne donne qu'un modèle par famille Héritage. Les 115 objets de la collection, dont 8 Divins avec leurs capacités, ne se gagnent que par les coffres. Le calendrier fait découvrir les raretés et donne envie des autres.
3. **Nouveau, à la mise à jour 1 : un « atelier des skins »**, en vente directe.
   - Il vend des **skins de rareté pour les cosmétiques de la collection que le joueur possède déjà** : glisses, traînées, compagnons. On choisit l'objet et la couleur.
   - **Jamais pour les objets Héritage.** Jamais sur un bâtiment ni un objet de station (règle du créateur).
   - C'est la suite naturelle : le calendrier montre ce qu'est un skin de rareté, la boutique laisse en mettre partout.
   - Les prix sont à caler avec `economy_robux_prices_sim.py` **avant** toute décision. Piste : Épique au prix d'un coffre du sommet (49 R$), Divin sous le pass VIP.
4. **VIP** : garder la traînée dorée déjà proposée (§3.3 du plan), dans la famille Boutique. Ne jamais lui donner un skin des skis de Steve.
5. **Offre de la semaine** (mise à jour 1) : seulement des objets de la famille Boutique.
6. **Rien ne s'achète pour avancer dans le calendrier** : pas de « rattraper un jour », pas de « débloquer le skin suivant ». De toute façon, un jour manqué ne fait rien perdre (DEC-110).

**Ce que ça change au lancement** : rien. Les 8 produits du 26/12 restent les mêmes. L'atelier des skins et le sceau « Héritage » sont pour la mise à jour 1, après accord.

---

## 5. Questions pour le créateur

1. La v3 vous convient-elle : skis Rare → Mythique du jour 4 au jour 7, cabine-œuf au jour 8, traînée au jour 9, chien et tout en Divin au jour 14 ?
2. Jour 5 (validé) : ajouter le skin Épique, ou passer directement du Rare au Légendaire ?
3. Le chien du jour 14 est-il Divin ? Ou bien Mythique, pour garder le Divin aux coffres et seulement aux skis ?
4. Boutique : oui à la règle des trois familles et à un atelier des skins à la mise à jour 1 ?

---

## 6. Critères d'acceptation (après l'accord, testables en `_DEV`)

- [ ] Profil neuf : les cadeaux 1 à 14 donnent exactement le tableau du §1. Le 15e donne le jour 1 de la semaine générée.
- [ ] Le 4e cadeau équipe les skis de Steve en skin Rare. Chaque skin reçu ensuite s'ajoute au choix, et les skins déjà reçus restent.
- [ ] Le skin équipé se voit sur les autres joueurs du serveur.
- [ ] Les objets Héritage n'apparaissent jamais en vitrine, à l'atelier, dans un coffre ni dans un produit Robux. Leur effet est nul : la recette d'une minute de référence est la même au centime près, avec et sans eux.
- [ ] La cabine-œuf se pose sur son emplacement fixe sans chevauchement (`economy_construction_spots_check.py`).
- [ ] Le chien ne bloque jamais un client ni la file, et peut être rangé dans les Paramètres.
- [ ] Après une reconnexion ou un changement de serveur, rien n'est redonné (numéro du cadeau = `streak`).
- [ ] `economy_calendar_weeks_sim.py` passe, avec son contrôle K1 basculé sur la v3 si elle est choisie.

---

## 7. Sortie du simulateur (2026-12-11, 200 parties)

```
  v3 proposée          | 30 cadeaux : central  306.7
                       | avance : départ rapide 768.1 (+372.9) | court 651.9 (+342.2) | central 478.2 (+259.9) | long 225.1 (+105.9) | très actif 85.9 (+24.7)
                       | pire palier raccourci : départ rapide 20.0 % (cadeau 20) ; paliers sautés 0 ; 1re semaine 27.3 min = 55 % du pack
  v3 proposée          | médiane sem.  46, 186/200 en 1 an, moyenne  45.9 (avance +1.55 sem.)
 [OK] K0 moteur : la Config redonne l'avance de economy_daily_gifts_sim (J8) : +1.70 sem.
 [OK] K1 Config Daily (DEC-146) = variante A : cadeaux 1 et 4 à 14, semaine générée ; glace aux 2e, 3e et 14e : cadeau par cadeau
 [OK] S1 v3 ... pire 20.0 % (cadeau 20)
 [OK] S2 v3 plafonds des boosts   [OK] S3 v3 chocolat
 [OK] S4 v3 collection : +1.55 sem.
 [OK] S5 v3 pack : 27.3 min = 55 % ; meilleur skin de la 1re semaine : rang 4 (Mythique)
 [OK] S6v3 cosmétiques : skis 4:1 -> 5:2 -> 6:3 -> 7:4 -> 14:5 ; traînée 9:2 -> 11:3 -> 13:4 -> 14:5 (rangs : 1 Rare … 5 Divin)
 [OK] S7 v3 chaque jour au moins la veille : semaine 2 : 5.0, 5.0, 5.5, 8.0, 10.0, 13.0, 18.8 ; générée : 5.0, 5.5, 8.0, 10.0, 13.0, 30.0, 30.4
18/18 contrôles OK
```

Historique : la v1.0 (habits et titres de Steve) a été refusée. La v2.0, variante A, est branchée (DEC-146). La variante B (généreuse) reste simulée pour mémoire : 1re semaine à 189 % du pack, palier raccourci de 37 %.
