# La beauté qui rapporte vraiment (DEC-073 point 7, plan Ultra U2)

Propriétaire : game-economy-designer · Relecteurs : lead-luau-developer (règles, Config, BeautyService), ui-ux (affichage), qa-engineer (critères) · Dernière mise à jour : 2026-12-09 · Statut : **v0.1, PROPOSITION**. Rien n'est codé. Les points marqués **« à valider par Mathis »** changent le jeu et attendent son accord (§6).

Cadre : D11 (l'argent vient des clients, aucun multiplicateur vendu), DEC-027 (« décorer devient utile, pas seulement joli »), DEC-056 / DEC-058 (apparence en 3 versions, +4 de beauté par version), DEC-070 (Embellir), DEC-073 point 7 (« +4 beauté » ne veut rien dire), GDD §10.3 (beauté par lieu, 0 à 100).
Simulation : `py -I -X utf8 tools/validation/economy_beauty_sim.py` → **« TOUS LES CONTRÔLES PASSENT » (12 contrôles), exécutée localement le 2026-12-09.**

---

## 0. En bref
1. **Le problème** : aujourd'hui, un lieu atteint 100 de beauté en quelques minutes avec des décors à 2 à 10 €. Ensuite, chaque « +4 Beauté » (apparence), « +3 » (Embellir) ou « +5 » (fontaine à 950 €) ne fait **rien**. Et ce que la beauté fait vraiment (satisfaction, 2e tasse, note du Guide) ne se voit nulle part.
2. **La proposition** : chaque lieu a **4 paliers** de beauté : **Coquet (25), Charmant (50), Superbe (75), Carte postale (100)**. Chaque palier fait **acheter plus de clients dans ce lieu** : +1, +1, +2, +2 clients sur 100.
3. **Superbe** demande un bâtiment du lieu en **version 2** (bois sculpté), **Carte postale** en **version 3** (réaliste). Les décors seuls s'arrêtent à Charmant. Le « +4 Beauté » de l'apparence devient donc « ouvre le palier Superbe ».
4. **Affichage** : une phrase par lieu, en euros par minute calculés en direct : « Buvette · Superbe · +4 clients sur 100 prennent un chocolat (≈ +6 €/min) ».
5. **Simulé** : rien ne change dans les 10 premières minutes (+0,65 % de recette, mais 5 moments « palier » avant 10:00) ; sur 10 h, la beauté soignée rapporte **+3,9 %** de recette en plus de ce qu'elle donne déjà ; foncer sur la beauté ne rapporte rien de plus ; ignorer la beauté n'est jamais puni (96,5 %).
6. **Aucun argent direct, aucun multiplicateur** : ce sont des achats de clients en plus, avec la même règle que les petits endroits (D11). La Fête les double comme le reste (×2, jamais ×3).

## 1. Ce qui ne va pas aujourd'hui (relevé du 2026-12-09)
| Constat | Chiffre |
|---|---|
| Un lieu plein en quelques minutes | Buvette : banc + luge + transat = 70 à 8:45 ; pied des pistes : 100 dès le mât (6:40). GDD §10.10 : 3 lieux à 100 à 18:16. |
| Plafond 100 par lieu | Après 100, l'apparence (+4 par version, 565 € puis 5 650 €), Embellir (+3, 12 500 €) et les décors du village (+5) ne changent rien. |
| Beauté du village non branchée | Fontaine, sapin, kiosque, éclairage, bar de glace : « +5 Beauté » écrit, effet nul (EconomyVillage, « non branché au lot 1 »). |
| Effets réels mais invisibles | Satisfaction (beauté de la station / 10, +10 au plus) ; 2e tasse à la buvette (40 % × beauté / 100) ; 20 points sur 100 de la note du Guide. Aucun ne s'affiche à côté du chiffre de beauté. |
| Ce que disent les amis du créateur | « On ne comprend pas à quoi sert la beauté (+4 beauté). » (DEC-073 point 7) |

## 2. Règle proposée

```
Piliers : Construction (décorer, faire évoluer ses bâtiments) et Gestion (choisir où embellir).
Objectif joueur : « Je rends ce coin magnifique, et je vois les clients y dépenser plus. »
Déblocage : dès le 1er décor (Réveil). Paliers 3 et 4 : dès qu'une version 2 / 3 existe (après le carnet, 12:41).
```

### 2.1 Les 4 paliers d'un lieu (**à valider par Mathis** : c'est une règle nouvelle)
| Palier | Beauté du lieu | Condition en plus | Clients en plus qui achètent dans le lieu | Moment visible |
|---|---|---|---|---|
| ★ **Coquet** | 25 | — | +1 sur 100 | bannière « Coquet ! », son, étincelles sur le lieu |
| ★★ **Charmant** | 50 | — | +1 sur 100 (total +2) | bannière, son, 2 figurants s'arrêtent |
| ★★★ **Superbe** | 75 | **un bâtiment du lieu en version 2** | +2 sur 100 (total +4) | bannière, son, guirlande qui s'allume sur le bâtiment |
| ★★★★ **Carte postale** | 100 | **un bâtiment du lieu en version 3** | +2 sur 100 (total +6) | vue de 2 s sur le lieu (passable), cadre « carte postale », son |

- La beauté du lieu se calcule **comme aujourd'hui** (GDD §10.3 : décors, familles, couleur, apparence +4 par version, plafond 100). Seuls les paliers sont nouveaux.
- **« Bâtiment du lieu »** : tout objet de la liste « Apparence » des catégories `Object` et `Fixture` (guichet, panneau, téléski, buvette, garage, point photo, casiers, luge des enfants, vin chaud, télésiège) rattaché au lieu (même règle que les décors : le lieu le plus proche à 30 m au plus). Les genres de décor (sapins, bancs…) ne comptent pas. **Village** : un commerce au niveau 2 (Superbe) ou 3 (Carte postale) (`VILLAGE_NIVEAUX.md`).
- Un palier gagné **n'est jamais perdu** tant que la beauté et le bâtiment restent : démolir un décor qui fait repasser sous le seuil retire le palier (affiché « Charmant (il manque 3 points pour Superbe) »), sans autre punition.

### 2.2 Ce que chaque lieu fait acheter (unités du jeu)
| Lieu | Achat « en plus » | Prix | Ce qu'on voit |
|---|---|---|---|
| **Pied des pistes** | +N clients sur 100 achètent **dans chaque petit endroit construit** (luge, point photo, casiers, vin chaud) | prix du petit endroit | un figurant fait le détour par le stand ; « +1,00 € » au-dessus |
| **Location** | +N clients **déjà équipés** sur 100 louent quand même des **skis de test** | prix de la location du moment | un skieur ressort avec des skis neufs à étiquette |
| **Buvette** | +N clients sur 100 prennent **un chocolat à l'encaissement** (comme la compétence « part de la buvette ») | prix du chocolat | tasse fumante dans la main d'un client de la file |
| **Village** | +N clients sur 100 font **un achat de plus au village**, dans les commerces construits **à tour de rôle** | prix du commerce servi | un client sort d'une vitrine avec un paquet |

- N = 1, 2, 4 ou 6 selon le palier (§2.1). **Même règle que les petits endroits** : un compteur par lieu ajoute N / 100 à chaque client encaissé, une vente quand il atteint 1 (déterministe, pas de tirage). Les ventes s'ajoutent au paiement du client (raison `Customer`, même XP par client qu'aujourd'hui : aucune).
- Station fermée ou aucun client : rien. Fête : ×2 comme toutes les dépenses des skieurs (jamais ×3). Coup de feu : même règle `max(Fête, Coup de feu)`.
- **Le chocolat de la buvette** : la 2e tasse existante (selon la beauté, 40 % au plus) est **gardée telle quelle** et s'ajoute ; elle est affichée dans la même phrase (§3).

### 2.3 Ce qui ne change pas
- Satisfaction (terme Beauté 0 à +10), réputation, étoiles (88 et 95 demandent une station soignée), note du Guide des Neiges (20 points sur 100), 2e tasse, rattachement des décors, plafond 100 par lieu, prix des décors, de l'apparence et d'Embellir.
- **Le village** : ses « +5 » (fontaine, sapin, kiosque, éclairage, bar de glace), les « +3 » d'Embellir et les « +5 » des niveaux de commerce (`VILLAGE_NIVEAUX.md`) **s'additionnent enfin dans la beauté du lieu « Village »** (aujourd'hui écrits mais non branchés). C'est un branchement, pas une valeur nouvelle.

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

## 4. Simulation (exécutée localement le 2026-12-09)
**Commande** : `py -I -X utf8 tools/validation/economy_beauty_sim.py` → « TOUS LES CONTRÔLES PASSENT » (12 contrôles). Lecture seule ; réutilise le modèle de station le plus complet (Config actuelle + contenu V1, `economy_v1_content_sim.py`, via `economy_village_levels_sim.py`) et la courbe v4 avant 25 min. Trajectoires de beauté **écrites** (hypothèses) pour 4 profils : « ignore » (ni décor ni apparence), « décor seul » (jamais de version 2 ou 3), « central » (Réveil, décor après le carnet, apparences au rythme de PALIERS_VISUELS), « pressé » (tout dans la beauté).

**Quand arrivent les paliers (central)** : pied des pistes Coquet et Charmant 2:18, Superbe 26:00, Carte postale 1 h 21 ; location Coquet 1:08, Charmant 14:12, Superbe 17:00, Carte postale 50:00 ; buvette Coquet et Charmant 5:38, Superbe 24:00, Carte postale 1 h 10 ; village Coquet 1 h 05, Charmant 1 h 24, Superbe 3 h 38, Carte postale 8 h 02.

**10 premières minutes** (central) : 5 moments « palier » avant 10:00 ; recette des paliers +3,00 € sur 464,16 € (**+0,65 %**) ; 2e tasse existante +7,23 € (1,6 %). Pas de raccourci : les décors du Réveil sont liés à la voie Chantier, le « pressé » a exactement les mêmes paliers que le central avant le carnet.

**Recette en plus grâce aux paliers** (en % de la recette possible du modèle) :
| Profil | 25 min | 1 h | 2 h | 4 h | 6 h | 8 h | 10 h | Cumul 25 min - 10 h |
|---|---|---|---|---|---|---|---|---|
| ignore | 0,0 % | 0,0 % | 0,0 % | 0,1 % | 0,1 % | 0,3 % | 0,6 % | **+0,2 %** |
| décor seul | 1,4 % | 1,2 % | 1,6 % | 1,6 % | 1,6 % | 1,6 % | 2,0 % | **+1,7 %** |
| **central** | 2,2 % | 2,8 % | 4,2 % | 3,9 % | 3,8 % | 3,7 % | 4,1 % | **+3,9 %** |
| pressé | 2,8 % | 3,9 % | 4,2 % | 3,9 % | 3,8 % | 3,7 % | 4,1 % | **+3,9 %** |

- **Ni inutile** : +3,9 % sur 10 h pour une station soignée (en plus de la 2e tasse : 55 €/min à 2 h, 194 €/min à 10 h, et de la satisfaction). Les versions comptent : +2,2 points entre « central » et « décor seul ».
- **Ni dominante** : ≤ +10 % ; le « pressé » ne gagne rien de plus sur 10 h (+0,01 point) ; ignorer la beauté garde 96,5 % de la recette ; le pic « recette possible / courbe » passe de 1,24 à 1,28 (contrôle : +0,05 au plus).
- **Achats qui ouvrent un palier** (central, prix / gain au moment de l'achat) : guichet v2 25 € → 25 min ; buvette v2 50 € → 32 min ; téléski v2 60 € → 26 min ; guichet v3 250 € → 100 min ; téléski v3 600 € → 141 min ; buvette v3 500 € → **179 min** (contrôle : ≤ 180, la version 3 reste d'abord un achat de look ; marge faible).
- Essais écartés (même date) : +2, +2, +3, +3 par palier et +1 par commerce du village → +7,7 % sur 10 h et pic 1,32 (trop fort) ; +1 partout → versions 3 rentables en 3 h à 6 h (inutiles).
- **Limites honnêtes** : pas un miroir du serveur ; le rattachement des décors du Réveil aux lieux est estimé d'après `ValleyTemplate.Spots` (à relever en Play : `MET_Debug`, beauté par lieu) ; les achats en plus ne sont pas limités par les files ; note, étoiles et Guide non resimulés (inchangés) ; avec les niveaux du village (`VILLAGE_NIVEAUX.md`), le pic monte vers 1,29.

## 5. Critères d'acceptation (testables)
- [ ] Beauté 24 → aucun palier ; 25 → Coquet ; 50 → Charmant ; 75 sans bâtiment version 2 dans le lieu → Charmant ; 75 avec → Superbe ; 100 sans version 3 → Superbe ; 100 avec → Carte postale (test unitaire des règles pures).
- [ ] Sur 100 clients encaissés, avec la buvette Superbe (4 points) : exactement 4 chocolats « en plus », au prix du chocolat, journal `Customer` ; à Coquet : 1 ; sans buvette : 0.
- [ ] Pied des pistes Charmant (2 points), luge à 30 % : sur 100 clients, 32 achats à la luge (au lieu de 30) ; part bornée à 100.
- [ ] Location Carte postale (6 points) : sur 100 clients dont 50 déjà équipés, 3 skis de test au prix de la location ; les clients qui louent déjà ne comptent pas.
- [ ] Village Superbe (4 points) avec 4 commerces : sur 100 clients, 4 achats en plus, un par commerce à tour de rôle.
- [ ] Station fermée : aucune vente ; Fête : ces ventes × 2, jamais × 3.
- [ ] Démolir le bâtiment version 3 d'un lieu à 100 : le lieu passe à Superbe dans la seconde ; rien d'autre ne change ; reconnexion : mêmes paliers (rien de sauvegardé en plus).
- [ ] Chaque jauge de lieu affiche le palier, l'effet en clients sur 100 et un montant en €/min ; chaque plaque d'apparence dit le palier qu'elle ouvre ou « Look seulement ».
- [ ] La beauté n'est jamais envoyée par le client ; une requête forgée ne change aucun palier (revue QA).
- [ ] `economy_beauty_sim.py` passe après tout changement de valeur.

## 6. À valider par Mathis
1. **Les 4 paliers par lieu et leur effet** (« un beau lieu fait acheter plus ») : nouvelle règle. *Recommandé : oui.*
2. **Superbe et Carte postale demandent une version 2 / 3 d'un bâtiment du lieu** : donne enfin un sens au « +4 Beauté » de l'apparence, mais un lieu ne peut plus être « au maximum » avec des décors seuls. *Recommandé : oui.*
3. **Noms des paliers** : Coquet, Charmant, Superbe, Carte postale (ou étoiles seules ★ à ★★★★). *Recommandé : les noms, avec les étoiles à côté.*
4. **Plus tard** : école, hôtel et bar d'altitude deviennent des lieux de beauté quand ils auront des niveaux (rien au lancement). *Recommandé : plus tard.*

## 7. Ce que ça demande aux autres (après l'accord de Mathis)
- **Lead Luau** : règles pures (palier d'un lieu, version du bâtiment du lieu, points par lieu) dans `BeautyRules` ; ventes « en plus » au même encaissement que `SmallSpotSales` / `TreeExtras` (4 compteurs, un par lieu, mémoire de session) ; brancher les « +5 » du village, les « +3 » d'Embellir et les « +5 » des niveaux de commerce dans le lieu Village ; attributs répliqués par lieu (palier, points, € des 5 dernières minutes) ; Config `Economy.Beauty.Tiers = { 25, 50, 75, 100 }`, `TierPoints = { 1, 1, 2, 2 }`, `TierVersion = { nil, nil, 2, 3 }`, `TierCap = 6` (valeurs : game-economy-designer). Tests unitaires des critères du §5.
- **UI/UX** : jauges de lieu avec la phrase du §3, aperçu de pose et plaques d'apparence avec le palier visé, bannière de palier, cadre « carte postale ».
- **Art** : petit habillage de palier réutilisable (kit DEC-084) : guirlande lumineuse, cadre « carte postale », étincelles ; un figurant « paquet à la main » et « skis neufs à étiquette » (variantes des figurants existants).
- **QA** : critères du §5 ; relevé en Play de la beauté de chaque lieu à 10 et 25 min pour recaler les trajectoires de la simulation.
