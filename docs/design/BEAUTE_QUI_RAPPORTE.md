# La beauté qui rapporte vraiment (DEC-073 point 7, plan Ultra U2)

Propriétaire : game-economy-designer · Relecteurs : lead-luau-developer (règles, Config, BeautyService), ui-ux (affichage), qa-engineer (critères) · Dernière mise à jour : 2026-12-09 (§8 : prix sur la courbe B, DEC-093) · Statut : **v0.2**. Règle **validée par le créateur (DEC-087)** et codée (fusion Lead `15a0fd3`, statut *généré*, rien n'est vérifié en jeu). La v0.2 tranche les constats d'équilibre de la relecture QA (`docs/reports/qa-beaute-village-2026-12-09.md` : M2, M3, M5, m5, m6, m9) **sans changer la règle validée** (4 paliers, jusqu'à +6 clients sur 100, les 2 derniers paliers demandent un bâtiment amélioré).

Cadre : D11 (l'argent vient des clients, aucun multiplicateur vendu), DEC-027 (« décorer devient utile, pas seulement joli »), DEC-056 / DEC-058 (apparence en 3 versions, +4 de beauté par version), DEC-070 (Embellir), DEC-073 point 7 (« +4 beauté » ne veut rien dire), GDD §10.3 (beauté par lieu, 0 à 100).
Simulation : `py -I -X utf8 tools/validation/economy_beauty_sim.py` → **« TOUS LES CONTRÔLES PASSENT » (19 contrôles), exécutée localement le 2026-12-09 (v0.2).**

## Journal
| Version | Date | Changement |
|---|---|---|
| v0.1 | 2026-12-09 | Proposition : 4 paliers par lieu, effets, affichage, simulation 12/12. Validée par le créateur (DEC-087). |
| v0.2 | 2026-12-09 | Relecture QA. **M2** : la simulation comptait au village un « décor libre » qui n'existe pas ; recalée sur le modèle du code ; **+5 de beauté sur 5 étapes du village déjà existantes** (gare horloge, restaurant terrasse, auberge étage, patinoire guirlandes, auberge toit) pour que Carte postale du village soit atteignable (§2.6). **M3** : l'apport du village à la beauté de la station est **borné à 25** (son maximum d'avant DEC-087) (§2.3). **M5** : le **guichet est le bâtiment de la location** pour Superbe et Carte postale, où qu'elle soit (§2.1). **m9** : la patinoire est bien un commerce du tour de rôle du village (§2.2). **m6** : chiffres du §0 et du §4 mis à jour. **m5** : `economy_earnrate_guard_check.py` compte les niveaux du village et les paliers (marge 1,55). Aucun point pour le créateur : ce sont des valeurs et des précisions, la règle validée ne change pas. |

---

## 0. En bref
1. **Le problème** : aujourd'hui, un lieu atteint 100 de beauté en quelques minutes avec des décors à 2 à 10 €. Ensuite, chaque « +4 Beauté » (apparence), « +3 » (Embellir) ou « +5 » (fontaine à 950 €) ne fait **rien**. Et ce que la beauté fait vraiment (satisfaction, 2e tasse, note du Guide) ne se voit nulle part.
2. **La proposition** : chaque lieu a **4 paliers** de beauté : **Coquet (25), Charmant (50), Superbe (75), Carte postale (100)**. Chaque palier fait **acheter plus de clients dans ce lieu** : +1, +1, +2, +2 clients sur 100.
3. **Superbe** demande un bâtiment du lieu en **version 2** (bois sculpté), **Carte postale** en **version 3** (réaliste). Les décors seuls s'arrêtent à Charmant. Le « +4 Beauté » de l'apparence devient donc « ouvre le palier Superbe ».
4. **Affichage** : une phrase par lieu, en euros par minute calculés en direct : « Buvette · Superbe · +4 clients sur 100 prennent un chocolat (≈ +6 €/min) ».
5. **Simulé (v0.2)** : rien ne change dans les 10 premières minutes (+0,65 % de recette, mais 5 moments « palier » avant 10:00) ; sur 10 h, la beauté soignée rapporte **+3,8 %** de recette en plus de ce qu'elle donne déjà ; foncer sur la beauté ne rapporte rien de plus ; ignorer la beauté n'est jamais puni (96,7 %) ; pic « recette / courbe » 1,15 → 1,19. Village : Coquet 2 h 04, Charmant 2 h 57 (« Le village renaît »), Superbe 7 h 34, Carte postale 8 h 29.
6. **Aucun argent direct, aucun multiplicateur** : ce sont des achats de clients en plus, avec la même règle que les petits endroits (D11). La Fête les double comme le reste (×2, jamais ×3).

## 1. Ce qui ne va pas aujourd'hui (relevé du 2026-12-09)
| Constat | Chiffre |
|---|---|
| Un lieu plein en quelques minutes | Buvette : banc + luge + transat = 70 à 8:45 ; pied des pistes : 100 dès le mât (6:40). GDD §10.10 : 3 lieux à 100 à 18:16. |
| Plafond 100 par lieu | Après 100, l'apparence (+4 par version, 565 € puis 5 650 €), Embellir (+3, 12 500 €) et les décors du village (+5) ne changent rien. |
| Beauté du village non branchée | Fontaine, sapin, kiosque, éclairage, bar de glace : « +5 Beauté » écrit, effet nul (EconomyVillage, « non branché au lot 1 »). |
| Effets réels mais invisibles | Satisfaction (beauté de la station / 10, +10 au plus) ; 2e tasse à la buvette (40 % × beauté / 100) ; 20 points sur 100 de la note du Guide. Aucun ne s'affiche à côté du chiffre de beauté. |
| Ce que disent les amis du créateur | « On ne comprend pas à quoi sert la beauté (+4 beauté). » (DEC-073 point 7) |

## 2. Règle (validée, DEC-087)

```
Piliers : Construction (décorer, faire évoluer ses bâtiments) et Gestion (choisir où embellir).
Objectif joueur : « Je rends ce coin magnifique, et je vois les clients y dépenser plus. »
Déblocage : dès le 1er décor (Réveil). Paliers 3 et 4 : dès qu'une version 2 / 3 existe (après le carnet, 12:41).
```

### 2.1 Les 4 paliers d'un lieu (validés, DEC-087)
| Palier | Beauté du lieu | Condition en plus | Clients en plus qui achètent dans le lieu | Moment visible |
|---|---|---|---|---|
| ★ **Coquet** | 25 | — | +1 sur 100 | bannière « Coquet ! », son, étincelles sur le lieu |
| ★★ **Charmant** | 50 | — | +1 sur 100 (total +2) | bannière, son, 2 figurants s'arrêtent |
| ★★★ **Superbe** | 75 | **un bâtiment du lieu en version 2** | +2 sur 100 (total +4) | bannière, son, guirlande qui s'allume sur le bâtiment |
| ★★★★ **Carte postale** | 100 | **un bâtiment du lieu en version 3** | +2 sur 100 (total +6) | vue de 2 s sur le lieu (passable), cadre « carte postale », son |

- La beauté du lieu se calcule **comme aujourd'hui** (GDD §10.3 : décors, familles, couleur, apparence +4 par version, plafond 100). Seuls les paliers sont nouveaux.
- **« Bâtiment du lieu »** : tout objet de la liste « Apparence » des catégories `Object` et `Fixture` (guichet, panneau, téléski, buvette, garage, point photo, casiers, luge des enfants, vin chaud, télésiège) rattaché au lieu (même règle que les décors : le lieu le plus proche à 30 m au plus). Les genres de décor (sapins, bancs…) ne comptent pas. **Village** : un commerce au niveau 2 (Superbe) ou 3 (Carte postale) (`VILLAGE_NIVEAUX.md`), en plus des 75 / 100 de beauté.
- **v0.2 (QA M5) : bâtiments attitrés.** La location n'a pas de versions d'apparence (elle est réaliste dès le départ) et le guichet n'est à portée que de `Rental_A` (29,2 m ; `Rental_B` 50,6 m, `Rental_C` 70,7 m). Règle : quelques bâtiments **appartiennent à un lieu, où qu'ils soient** : **guichet → Location** ; **téléski et télésiège → Pied des pistes** ; **buvette → Buvette**. Un bâtiment attitré ne compte que pour son lieu (jamais pour un autre plus proche) ; les autres (panneau, garage, point photo, casiers, luge, vin chaud) suivent la règle des décors. Seule la **version** demandée par Superbe / Carte postale est concernée : les points de beauté (+4 par version) restent rattachés comme aujourd'hui. Effet simulé : une location en B ou C garde ses 4 paliers (sans la règle : bloquée à Charmant, -0,68 point de recette sur 10 h). Écarté : modèles d'apparence de la location (travail Art, aucun gain de jeu de plus) ; rayon plus grand (capte des objets d'autres lieux).
- Un palier gagné **n'est jamais perdu** tant que la beauté et le bâtiment restent : démolir un décor qui fait repasser sous le seuil retire le palier (affiché « Charmant (il manque 3 points pour Superbe) »), sans autre punition.

### 2.2 Ce que chaque lieu fait acheter (unités du jeu)
| Lieu | Achat « en plus » | Prix | Ce qu'on voit |
|---|---|---|---|
| **Pied des pistes** | +N clients sur 100 achètent **dans chaque petit endroit construit** (luge, point photo, casiers, vin chaud) | prix du petit endroit | un figurant fait le détour par le stand ; « +1,00 € » au-dessus |
| **Location** | +N clients **déjà équipés** sur 100 louent quand même des **skis de test** | prix de la location du moment | un skieur ressort avec des skis neufs à étiquette |
| **Buvette** | +N clients sur 100 prennent **un chocolat à l'encaissement** (comme la compétence « part de la buvette ») | prix du chocolat | tasse fumante dans la main d'un client de la file |
| **Village** | +N clients sur 100 font **un achat de plus au village**, dans les commerces construits **à tour de rôle** (3 boutiques, café, restaurant **et patinoire** : tout bâtiment du village qui vend, v0.2 QA m9 ; la simulation la comptait déjà) | prix du commerce servi | un client sort d'une vitrine avec un paquet |

- N = 1, 2, 4 ou 6 selon le palier (§2.1). **Même règle que les petits endroits** : un compteur par lieu ajoute N / 100 à chaque client encaissé, une vente quand il atteint 1 (déterministe, pas de tirage). Les ventes s'ajoutent au paiement du client (raison `Customer`, même XP par client qu'aujourd'hui : aucune).
- Station fermée ou aucun client : rien. Fête : ×2 comme toutes les dépenses des skieurs (jamais ×3). Coup de feu : même règle `max(Fête, Coup de feu)`.
- **Le chocolat de la buvette** : la 2e tasse existante (selon la beauté, 40 % au plus) est **gardée telle quelle** et s'ajoute ; elle est affichée dans la même phrase (§3).

### 2.3 Ce qui ne change pas
- Satisfaction (terme Beauté 0 à +10), réputation, étoiles (88 et 95 demandent une station soignée), note du Guide des Neiges (20 points sur 100), 2e tasse, rattachement des décors, plafond 100 par lieu, prix des décors, de l'apparence et d'Embellir.
- **Le village** : ses « +5 » de plaques (§2.6), les « +3 » d'Embellir (quand il sera codé) et les « +5 » des niveaux de commerce (`VILLAGE_NIVEAUX.md`) **s'additionnent dans la beauté du lieu « Village »** (plafond 100).
- **v0.2 (QA M3) : la beauté de la station garde le village borné à 25.** `BeautyRules.WithVillage` ajoute la beauté du village à la moyenne des 3 lieux. Avant DEC-087, le village valait 25 au plus ; avec les niveaux il vaut jusqu'à 100, ce qui changerait satisfaction, note du Guide et objectif « Station de carte postale » pour une station **non décorée**. Décision : **apport du village à la station = min(beauté du village, 25)** ; la beauté complète du village sert à ses paliers. Simulé (3 lieux sans décor, village retenu) : sans borne, station 50 à 3 h, 100 à 10 h, terme de satisfaction +10, Guide 20 / 20 et objectif « beauté 90 » atteint à 8 h 29 **sans avoir décoré la station** ; avec la borne, 25, +3, 5 / 20, jamais (comme avant DEC-087). Station soignée (central) : aucune différence (100 dès 16:00, objectif à 16:00). Cas QA « 3 lieux à 20, village 85 » : 45 (et non 100). Écarté : village = 4e lieu de la moyenne (ouvrir le village ferait baisser la beauté des stations déjà soignées, raison du choix du lot 2).

### 2.4 Plafonds
- 6 clients sur 100 au plus par lieu (Carte postale) ; une part de petit endroit reste bornée à 100.
- 4 lieux au lancement (pied des pistes, location, buvette, village). **À valider par Mathis** : école, hôtel et bar d'altitude deviennent des lieux plus tard, quand ils auront des niveaux (§6).
- Au maximum, 1,12 € par client encaissé à 10 h (borne vérifiée : 1,26 €), soit ≈ 4 % de la recette.

### 2.5 Cas limites et anti-frustration
- Un lieu à 100 sans bâtiment en version 3 affiche « Superbe · encore la version réaliste de la buvette pour Carte postale » : jamais « +4 » sans dire à quoi il sert.
- Plaque d'apparence d'un lieu déjà Carte postale : la plaque dit « Look seulement : le lieu est déjà Carte postale » (honnête, pas de faux gain).
- Un décor posé hors des lieux : aperçu « Hors des lieux : 0 » (comme aujourd'hui).
- Démolir un bâtiment version 3 : le lieu redescend à Superbe ; remboursement inchangé (règle E3-04).
- Les paliers se recalculent au chargement (aucune donnée sauvegardée en plus : tout se déduit de la station).
- Village au maximum de ce qui existe : le conseil dit ce qui reste vraiment à acheter (plaque du village, puis niveau de commerce) ; jamais « améliore les commerces » quand les 12 niveaux sont achetés (§3).

### 2.6 Beauté du village (v0.2, QA M2)
**Constat** : dans le code, la beauté du village = plaques du village (5 × +5 = 25) + 5 par niveau de commerce (12 × 5 = 60) = **85 au plus** ; Embellir (DEC-070) n'est pas codé et le joueur n'a **aucun décor libre** au village. La v0.1 simulait un décor libre (30 à 70 points) : Carte postale du village était donc **impossible** en jeu et les paliers du village arrivaient bien plus tard qu'annoncé.
**Décision (la plus simple, valeurs seulement, aucun code)** : **+5 de beauté sur 5 étapes du village qui embellissent déjà visiblement la rue**. Total des plaques 25 → **50** ; avec les 12 niveaux, **100**.

| Plaque | N° | Ce qu'on voit (VILLAGE.md) | Beauté | Achat (central) |
|---|---|---|---|---|
| Fontaine gelée, Grand sapin, Kiosque, Éclairage, Bar de glace | 7, 12, 17, 22, 24 | (inchangé) | +5 chacune | 59:44 à 2 h 48 |
| `Station3` Gare : horloge, verrière | 14 | l'horloge sonne, la verrière se pose | **0 → +5** | 1 h 36 |
| `Resto2` Restaurant : terrasse et cheminée | 18 | terrasse chauffée, braseros | **0 → +5** | 2 h 03 |
| `Inn2` Auberge : étage et balcons | 20 | balcons fleuris de sapin | **0 → +5** | 2 h 17 |
| `Rink2` Patinoire : chalet des patins et guirlandes | 21 | guirlandes au-dessus de la glace | **0 → +5** | 2 h 25 |
| `Inn3` Auberge : toit, enseigne, lumières | 25 | cinématique « Le village renaît » | **0 → +5** | 2 h 56 |

**Paliers du village obtenus** (même village pour tous les profils de beauté) :
| Variante | Plaques / tout acheté | Coquet | Charmant | Superbe | Carte postale | Gain cumulé central (25 min-10 h) |
|---|---|---|---|---|---|---|
| v0.1 (décor libre, ne correspond pas au code) | — | 1 h 05 | 1 h 24 | 3 h 38 | 8 h 02 | +4,0 % |
| Code actuel (5 plaques) | 25 / 85 | 2 h 49 | 7 h 34 | 8 h 29 | **jamais** | +3,63 % |
| **Retenu (10 plaques)** | **50 / 100** | **2 h 04** | **2 h 57** | **7 h 34** | **8 h 29** | **+3,81 %** |
| Retenu + Embellir (DEC-070, quand il sera codé) | 71 / 100 | 1 h 57 | 2 h 33 | 3 h 38 | 8 h 02 | +3,95 % |

- Joueur prudent : Coquet 2 h 20, Charmant 3 h 28, Superbe 10 h 25, Carte postale 11 h 52 ; rapide : 1 h 51, 2 h 34, 5 h 51, 6 h 29.
- **Moments** : Charmant tombe sur la dernière plaque du village (« Le village renaît ») ; Superbe au 5e niveau de commerce ; Carte postale au 10e (au plus tard au 12e). Le texte « une fois les 12 niveaux achetés » devient vrai : à 12 niveaux et village fini, le village est **Carte postale**.
- Pourquoi pas les autres pistes : coder Embellir (modèles Art en attente des photos du créateur, nouveau champ de sauvegarde `ve`) n'est pas « minimal » ; il viendra en plus et avancera Superbe à ~3 h 38. Abaisser les seuils du village changerait la règle validée (mêmes seuils partout). Brancher la compétence `VillageBeauty` (branche Village verrouillée) ne suffit pas (+10 % de 85 = 93).
- Effets de bord : la beauté du village ne sert qu'à ses paliers et (bornée à 25, §2.3) à la station. Aucun prix, aucune autre valeur ne change ; Embellir (+3 × 7) reste prévu et n'aura plus à « rattraper » Carte postale.

## 3. Affichage : une phrase par lieu (proposition à l'ui-ux, qui tranche la forme)
**Règle** : chaque chiffre de beauté est toujours suivi de ce qu'il fait, en unités du jeu, et d'un montant **calculé en direct** sur les clients des 5 dernières minutes.

| Endroit | Texte proposé (exemples) |
|---|---|
| Jauge d'un lieu (panneau « Ma station ») | « **Buvette · 82 · Superbe ★★★** · +4 clients sur 100 prennent un chocolat, 2e tasse : 33 sur 100 · ≈ +9 €/min · Encore la version réaliste de la buvette pour Carte postale » |
| Pied des pistes | « **Pied des pistes · Charmant ★★** · +2 clients sur 100 à la luge, au point photo, aux casiers et au vin chaud · ≈ +4 €/min » |
| Location | « **Location · Coquet ★** · +1 skieur équipé sur 100 loue des skis de test · ≈ +1 €/min » |
| Village | « **Village · Superbe ★★★** · +4 clients sur 100 font un achat de plus au village · ≈ +16 €/min » |
| Plaque d'apparence (version 2) | « Buvette en bois sculpté · 50 € · **+4 Beauté → Superbe : +2 clients sur 100** » |
| Aperçu de pose d'un décor | « +22 Beauté (Buvette) · 48 → 70 · **Charmant !** » ou « +22 Beauté (Buvette) · encore 5 pour Superbe » |
| Bannière au palier | « Buvette **Superbe** ! +2 clients sur 100 prennent un chocolat » (2 s, son, étincelles sur le lieu) |
| Panneau de la station | « Beauté de la station 87 · **satisfaction +9** · 4 lieux : 2 Carte postale, 1 Superbe, 1 Charmant » |

Le mot « Beauté » reste ; aucune nouvelle monnaie, aucun nouveau compteur à gagner.

**v0.2 : conseils « ce qu'il manque » (proposition à l'ui-ux, qui tranche la forme)** :
| Cas | Texte proposé |
|---|---|
| Location, version manquante (M5) | « Passe le guichet en version « {version} » pour {tier} » |
| Pied des pistes, version manquante | « Passe le téléski (ou un objet du pied des pistes) en version « {version} » pour {tier} » |
| Buvette, version manquante | « Passe la buvette (ou un objet tout près) en version « {version} » pour {tier} » |
| Village, beauté manquante, il reste des plaques du village à beauté | « Encore {n} beauté pour {tier} : continue le village » |
| Village, beauté manquante, il ne reste que des niveaux | « Encore {n} beauté pour {tier} : améliore les commerces du village » (texte actuel) |
| Village, rien à acheter (ne doit plus arriver avec §2.6) | « {place} : {tier}, le plus beau palier du village pour l'instant » (jamais une promesse impossible) |
| Station (M3) | inchangé : « Beauté de la station 87 · satisfaction +9 » ; le village y compte pour 25 au plus (une ligne d'aide : « le village compte pour 25 au plus dans la beauté de la station »). |

## 4. Simulation (v0.2, exécutée localement le 2026-12-09)
**Commande** : `py -I -X utf8 tools/validation/economy_beauty_sim.py` → « TOUS LES CONTRÔLES PASSENT » (**19 contrôles** : les 12 de la v0.1 + 7 pour M2, M3, M5). Lecture seule ; réutilise le modèle de station le plus complet (Config actuelle + contenu V1, `economy_v1_content_sim.py`, via `economy_village_levels_sim.py`) et la courbe v4 avant 25 min. Trajectoires de beauté **écrites** (hypothèses) pour les 3 lieux et 4 profils : « ignore » (ni décor ni apparence), « décor seul » (jamais de version 2 ou 3), « central » (Réveil, décor après le carnet, apparences au rythme de PALIERS_VISUELS), « pressé » (tout dans la beauté) ; plus « central, location B/C sans règle » (M5). **Village (v0.2) : modèle du code**, le même pour tous les profils (plaques du village achetées + 5 par niveau, aucun décor libre ; Embellir seulement en variante informative).

**Quand arrivent les paliers (central)** : pied des pistes Coquet et Charmant 2:18, Superbe 26:00, Carte postale 1 h 21 ; location Coquet 1:08, Charmant 14:12, Superbe 17:00, Carte postale 50:00 ; buvette Coquet et Charmant 5:38, Superbe 24:00, Carte postale 1 h 10 ; **village Coquet 2 h 04, Charmant 2 h 57, Superbe 7 h 34, Carte postale 8 h 29** (v0.1 : 1 h 05, 1 h 24, 3 h 38, 8 h 02, sur un décor libre qui n'existe pas).

**10 premières minutes** (central) : 5 moments « palier » avant 10:00 ; recette des paliers +3,00 € sur 464,16 € (**+0,65 %**) ; 2e tasse existante +7,23 € (1,6 %). Pas de raccourci : les décors du Réveil sont liés à la voie Chantier, le « pressé » a exactement les mêmes paliers que le central avant le carnet. (Inchangé par la v0.2 : le village ouvre à 41 min.)

**Recette en plus grâce aux paliers** (en % de la recette possible du modèle ; avant → après la v0.2 pour le cumul) :
| Profil | 25 min | 1 h | 2 h | 4 h | 6 h | 8 h | 10 h | Cumul 25 min - 10 h (v0.1 → v0.2) |
|---|---|---|---|---|---|---|---|---|
| ignore | 0,0 % | 0,0 % | 0,0 % | 0,2 % | 0,2 % | 0,5 % | 0,9 % | +0,2 % → **+0,4 %** |
| décor seul | 1,4 % | 1,2 % | 1,3 % | 1,4 % | 1,4 % | 1,6 % | 2,0 % | +1,7 % → **+1,6 %** |
| **central** | 2,2 % | 2,8 % | 3,9 % | 3,7 % | 3,7 % | 3,8 % | 4,2 % | +4,0 % → **+3,8 %** |
| pressé | 2,8 % | 3,6 % | 3,9 % | 3,7 % | 3,7 % | 3,8 % | 4,2 % | +4,0 % → **+3,8 %** |
| central, location B/C sans règle (M5) | 1,8 % | 2,0 % | 3,3 % | 3,0 % | 3,0 % | 3,1 % | 3,5 % | **+3,1 %** (avec la règle : +3,8 %) |

(La v0.1 du 2026-12-09 matin donnait +3,9 % ; le même script relancé par la QA donnait +4,0 % et un pic 1,15 → 1,19 : chiffres du §0 de la v0.1 périmés, QA m6.)

- **Ni inutile** : +3,8 % sur 10 h pour une station soignée (en plus de la 2e tasse : 55 €/min à 2 h, 182 €/min à 10 h, et de la satisfaction). Les versions comptent : +2,3 points entre « central » et « décor seul ».
- **Ni dominante** : ≤ +10 % ; le « pressé » ne gagne rien de plus sur 10 h (+0,01 point) ; ignorer la beauté garde **96,7 %** de la recette ; le pic « recette possible / courbe » passe de **1,15 à 1,19** (contrôle : +0,05 au plus).
- **Village (M2)** : voir §2.6 (code actuel +3,63 %, retenu +3,81 %, avec Embellir +3,95 %).
- **Station (M3)** : voir §2.3 (borne 25 : rien ne change pour une station soignée ; une station non décorée n'atteint plus « beauté 90 » par le village).
- **Location (M5)** : guichet à 29,2 / 50,6 / 70,7 m de `Rental_A` / `B` / `C` ; sans bâtiment attitré, B et C plafonnent à Charmant (-0,68 point).
- **Achats qui ouvrent un palier** (central, prix / gain au moment de l'achat) : guichet v2 25 € → 25 min ; buvette v2 50 € → 32 min ; téléski v2 60 € → 26 min ; guichet v3 250 € → 100 min ; téléski v3 600 € → 141 min ; buvette v3 500 € → **179 min** (contrôle : ≤ 180, la version 3 reste d'abord un achat de look ; marge faible).
- **Garde earnRate (QA m5)** : `py -I -X utf8 tools/validation/economy_earnrate_guard_check.py` → « TOUS LES CONTRÔLES PASSENT » (9 contrôles) ; facteurs à 10 h : niveaux du village ×1,157, paliers ×1,042 ; **pire seuil / recette = 1,55** (1,86 sans eux) ; la dépense par skieur reste sous D(N).
- Essais écartés (v0.1) : +2, +2, +3, +3 par palier et +1 par commerce du village → +7,7 % sur 10 h et pic 1,32 (trop fort) ; +1 partout → versions 3 rentables en 3 h à 6 h (inutiles).
- **Limites honnêtes** : pas un miroir du serveur ; le rattachement des décors du Réveil aux lieux est estimé d'après `ValleyTemplate.Spots` (à relever en Play : `MET_Debug`, beauté par lieu) ; les achats en plus ne sont pas limités par les files ; satisfaction, note du Guide et objectif mesurés en points (§2.3), leur effet sur la réputation et les arrivées n'est pas resimulé ; le village de la simulation suit le parcours central conseillé (toutes les plaques dans l'ordre).

## 5. Critères d'acceptation (testables)
- [ ] Beauté 24 → aucun palier ; 25 → Coquet ; 50 → Charmant ; 75 sans bâtiment version 2 dans le lieu → Charmant ; 75 avec → Superbe ; 100 sans version 3 → Superbe ; 100 avec → Carte postale (test unitaire des règles pures).
- [ ] Sur 100 clients encaissés, avec la buvette Superbe (4 points) : exactement 4 chocolats « en plus », au prix du chocolat, journal `Customer` ; à Coquet : 1 ; sans buvette : 0.
- [ ] Pied des pistes Charmant (2 points), luge à 30 % : sur 100 clients, 32 achats à la luge (au lieu de 30) ; part bornée à 100.
- [ ] Location Carte postale (6 points) : sur 100 clients dont 50 déjà équipés, 3 skis de test au prix de la location ; les clients qui louent déjà ne comptent pas.
- [ ] Village Superbe (4 points) avec 4 commerces : sur 100 clients, 4 achats en plus, un par commerce à tour de rôle ; la patinoire construite fait partie du tour (v0.2, m9).
- [ ] Station fermée : aucune vente ; Fête : ces ventes × 2, jamais × 3.
- [ ] Démolir le bâtiment version 3 d'un lieu à 100 : le lieu passe à Superbe dans la seconde ; rien d'autre ne change ; reconnexion : mêmes paliers (rien de sauvegardé en plus).
- [ ] Chaque jauge de lieu affiche le palier, l'effet en clients sur 100 et un montant en €/min ; chaque plaque d'apparence dit le palier qu'elle ouvre ou « Look seulement ».
- [ ] La beauté n'est jamais envoyée par le client ; une requête forgée ne change aucun palier (revue QA).
- [ ] `economy_beauty_sim.py` passe après tout changement de valeur.
- [ ] **v0.2, M2** : `VillageRules.Effects(village complet).beauty` = 50 ; village complet + 12 niveaux → beauté du village 100 et palier Carte postale (un commerce au niveau 3) ; village complet sans niveau → Charmant.
- [ ] **v0.2, M3** : 3 lieux à 20 + village à 85 → beauté de la station **45** (20 + 25) ; 3 lieux à 90 + village à 25 → 100 (plafond) ; la beauté du lieu « Village » (paliers) reste 85.
- [ ] **v0.2, M5** : location en `Rental_C`, guichet en version 2, location à 75 de beauté → Location **Superbe** ; le même guichet ne donne pas de version au pied des pistes, même s'il en est plus proche ; un objet `Look` non attitré (point photo) suit la règle des 30 m.
- [ ] **v0.2, M2 (texte)** : avec le village complet et les 12 niveaux, aucun conseil « améliore les commerces du village » n'est affiché.

## 6. À valider par Mathis
Rien de nouveau en v0.2. Les 4 points de la v0.1 ont été validés (« oui au deux », DEC-087). Les arbitrages v0.2 (beauté de 5 plaques du village, borne 25 du village dans la station, guichet attitré à la location) sont des valeurs et des précisions qui gardent la règle validée.
Pour mémoire, plus tard : école, hôtel et bar d'altitude comme lieux de beauté quand ils auront des niveaux ; versions d'apparence de la location elle-même si l'Art en fait un jour (le guichet resterait attitré).

## 7. Ce que ça demande aux autres
### v0.1 (fait par la fusion Lead `15a0fd3` et ui-ux `edcc8c3`, statut *généré*)
Règles pures, ventes « en plus », branchement du village, attributs, Config `Economy.Beauty` (Tiers, TierPoints, TierVersion, TierCap), jauges, bannière, aperçu de pose.

### v0.2 : demandes précises
**Fait par le game-economy-designer (valeurs)** : `src/shared/Config/EconomyVillage.luau`, `beauty = 5` ajouté à `Station3`, `Resto2`, `Inn2`, `Rink2`, `Inn3` (rien d'autre) ; miroir `tools/validation/economy_village_sim.py`.

**Lead Luau Developer** :
1. **M3** `src/shared/Config/Economy.luau` : nouvelle valeur `Beauty.VillageStationCap = 25` (type `BeautyConfig` : `VillageStationCap: number`, assertion `> 0 et <= PlaceCap`). `src/shared/Utilities/BeautyRules.luau` `WithVillage` : `station = clamp(result.station + min(village, VillageStationCap), 0, 100)` ; `village` (paliers) garde la valeur complète. Mettre à jour l'en-tête de `WithVillage`.
2. **M5** `Economy.Beauty.TierBuildings = { Counter = "Rental", TBar = "Base", Chair = "Base", Cafe = "Cafe" }` (clé = identifiant de la cible `Looks` d'EconomyProgression, valeur = lieu de `TierPlaces`). `BeautyRules.PlaceVersions` : un `LookInput` dont la cible est attitrée compte pour SON lieu s'il existe (aucune distance), jamais pour un autre ; les autres suivent `PlaceOf`. Il faut donc que `LookRules.BeautyItems` porte l'identifiant de la cible (`target`) sur chaque élément `building = true` (aujourd'hui la clé d'un objet est `o<id>`, sans la cible). `LookBonus` (points +4) inchangé.
3. **Tests** (`tests/unit/`) : `Village.spec.luau:213` (`full.beauty` 25 → 50), `:614-631` (`Equal(full, 25…)` → 50, `result.village` 50, `result.station` **25** avec la borne, message à jour ; `decorOnly` inchangé à 10) ; `Beauty.spec` / `BeautyTiers.spec` : cas M3 et M5 du §5 ; `VillageLevels.spec` inchangé (+5 par niveau).
4. **Commentaire** `src/server/Services/VisitorService.luau:82-86` (garde earnRate) : citer les niveaux du village et les paliers, marge mesurée 1,55 (`economy_earnrate_guard_check.py`, contrôles 8 et 9).
5. Pour l'ui-ux (M2 texte) : publier si le village a encore des plaques à beauté non achetées (ex. attribut `BeautyVillageMore = 0/1` ou la beauté restante des plaques), pour choisir le conseil du §3.
6. Rappel QA m4 (sauvegarde corrompue) et M4 (`LookPlace` / `LookOpensTier`) : avec M5, `LookPlace` d'une cible attitrée = son lieu.

**UI/UX** (`src/client/UI/Strings.luau`, `BeautyTierRules.luau`) :
1. **M5** `Strings.BeautyTiers.Need.Rental` → « Passe le guichet en version « {version} » pour {tier} » ; `Need.Base` → « Passe le téléski (ou un objet du pied des pistes) en version « {version} » pour {tier} » ; `Need.Cafe` → « Passe la buvette (ou un objet tout près) en version « {version} » pour {tier} ».
2. **M2** `NextVillage` : deux textes selon ce qui reste (« Encore {n} beauté pour {tier} : continue le village » s'il reste des plaques à beauté, sinon le texte actuel) ; repli si rien ne reste : « {place} : {tier}, le plus beau palier du village pour l'instant ».
3. **M3** : aide courte sur la carte Beauté de la station : « le village compte pour 25 au plus dans la beauté de la station ».
4. Rien à faire pour les 5 plaques du village : leur « +5 beauté » se lit déjà dans la Config (textes des plaques du village, `Effect.Beauty` / `Effect.BeautyLong`, `Strings.luau:3264-3265`) ; vérifier seulement que la ligne d'effet des plaques à 2 effets (Resto2, Rink2 : commerce + beauté) tient dans la plaque.

**QA** : critères v0.2 du §5 ; TC-BEA-04 (location en B / C) ; relevé en Play de la beauté du village au village complet (attendu 50).

## 8. Courbe B (DEC-093, étape 2) : prix de l'apparence et du village

Source : `ARGENT_QUI_ACCELERE.md` §19 et §25 ; valeurs dans `Config/EconomyRenown.luau` (`Looks`, `VillagePlates`, `VillageLevels`, `VillageLots`). Ces valeurs ne sont pas branchées (`Enabled = false`).

- **La règle de beauté validée (DEC-087) ne change pas.** Seuls les prix suivent la courbe B.
- Prix de l'apparence = prix actuel × F(t) × 0,4 × **0,3**. L'apparence rapporte peu (+3,8 % en tout). Sans cette réduction, une version 3 mettait jusqu'à 168 min à se rembourser.
- Résultat simulé, joueur central : les 34 achats d'apparence se remboursent en 4 à 127 min (médiane 18 min), contre 25 min pour un niveau sans fin du même palier. Plaques du village : 5 à 60 min ; niveaux du village : 24 à 49 min ; lotissements : 29 à 49 min.
- Le joueur qui ignore le village et l'apparence ne garde que **7 à 13 %** de la recette du joueur normal après 6 h. La beauté et le village restent donc toujours rentables.
- Limite : 6 plaques (secours, fontaine, sapin, kiosque, lampadaires, igloo 2) n'ont aucun effet de recette dans le modèle validé. Elles ne sont pas comptées dans la rentabilité.
