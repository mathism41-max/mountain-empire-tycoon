# Niveaux des commerces du village : café, restaurant, 3 boutiques (plan Ultra U2)

Propriétaire : game-economy-designer · Relecteurs : lead-luau-developer (Config, sauvegarde, plaques), art-blender-artist (kits et modèles), ui-ux (plaques, fiches) · Dernière mise à jour : 2026-12-09 · Statut : **v0.1.1, validée par le créateur (DEC-087)**, codée (statut *généré*, rien n'est vérifié en jeu). v0.1.1 (2026-12-09, relecture QA M2) : §1.4 corrigé (le palier Superbe du village demande aussi 75 de beauté) ; valeurs des 12 plaques inchangées.

Cadre : D11 (argent payé par les clients), DEC-043 (rythme rapide et constant), DEC-060 (grands bâtiments en étapes, chaque étape rapporte), DEC-066 (école et hôtel niv. 2 : même logique), DEC-068 / DEC-070 (village regroupé, Embellir), DEC-084 (kits réutilisables, priorité au village), `VILLAGE.md` (25 plaques, commerces « part × prix »), `CONTENU_V1.md` §3.6 (agrandissements de l'école et de l'hôtel), `BEAUTE_QUI_RAPPORTE.md` (beauté du village).
Simulation : `py -I -X utf8 tools/validation/economy_village_levels_sim.py` → **« TOUS LES CONTRÔLES PASSENT » (11 contrôles), exécutée localement le 2026-12-09.**

---

## 0. En bref
1. Les 5 commerces du village (café, restaurant, boutiques souvenirs, sport, fromages) gagnent **un niveau 2 et un niveau 3** : **12 plaques, 53 500 €** au total.
2. **Même logique que l'école et l'hôtel** : chaque niveau s'ouvre au **N-ième client** et après le niveau d'avant ; une plaque par niveau (2 étapes pour le niveau 3 du café et du restaurant) ; chaque étape rapporte dès son achat.
3. **Effet** : la part des clients qui achètent et le prix montent (« part × prix », même règle que les petits endroits). Les 5 commerces passent de **2,90 € à 7,12 € par client encaissé**. Chaque plaque donne aussi **+5 de beauté au village**.
4. **Quand** (joueur central) : terrasse chauffée du café à **3 h 37**, puis 11 plaques de **7 h 04 à 8 h 54**, juste quand les améliorations sont finies (6 h 29) et que la station retombe sous la courbe (0,89 à 10 h → **1,03** avec les niveaux).
5. **Rentabilité** : 35 à 76 min (moyenne 44 min au niveau 2, 59 min au niveau 3). Coût : 3,7 % des recettes de la fenêtre.
6. **Art** : aucun bâtiment neuf ; des pièces de kit (terrasse, véranda, module d'étage, auvent et vitrine, enseigne lumineuse, intérieurs) posées sur les modèles existants (§5).

## 1. Règles
1. **Déblocage** : la plaque d'un niveau apparaît devant le commerce quand le N-ième client est accueilli **et** que le niveau d'avant du même commerce est fini (2e étape comprise). Avant : plaque grise « 45 000 clients ».
2. **Étapes** : le niveau 3 du café et du restaurant se fait en 2 étapes (DEC-060) ; la 1re étape donne **la moitié** du gain du niveau (règle 4 du village : chaque étape rapporte). Échafaudage entre les deux.
3. **Effet** : la part et le prix du niveau **remplacent** ceux d'avant. Vente déterministe à l'encaissement (même compteur que les commerces du village, `VillageShopSales`), Fête × 2, station fermée : rien. Aucun revenu par seconde, aucun multiplicateur (D11).
4. **Beauté** : +5 au lieu « Village » par plaque. Le palier **Superbe** du village demande **75 de beauté et un commerce au niveau 2** ; **Carte postale**, **100 de beauté et un commerce au niveau 3** (`BEAUTE_QUI_RAPPORTE.md` §2.1 et §2.6). Le village fini vaut 50 (10 plaques à +5) : Superbe arrive au 5e niveau acheté (central **7 h 34**), Carte postale au 10e (**8 h 29**), au plus tard au 12e. (v0.1 disait « le 1er commerce au niveau 2 ouvre Superbe » : faux sans la beauté, relecture QA M2.)
5. **Comme le reste du village** : ni démolition ni remboursement ; déplacer un grand bâtiment reste gratuit (le niveau suit) ; XP d'un « niveau de bâtiment » (30 % du niveau en cours, ARBRE §1.2, une fois par niveau).
6. **Plaque** : même dalle que le village (8 × 8), nom, prix, effet en clair : « Café : terrasse chauffée · 1 500 € · 30 clients sur 100 · 2,50 € ».

## 2. Les 12 plaques (valeurs proposées)
| N° | Commerce | Niveau · étape | Plaque | Prix | Ouvre au | Effet à la fin (part × prix) | Ce qu'on voit à l'achat (≤ 10 s) |
|---|---|---|---|---|---|---|---|
| 1 | Café du village | 2 | Terrasse chauffée | **1 500 €** | 15 000e client | 30 % × 2,50 € (avant 25 % × 2,00 €) | la terrasse s'élargit en un glissement de planches, 2 braseros s'allument, des clients s'attablent sous des plaids |
| 2 | Boutique (souvenirs) | 2 | Vitrine et auvent | **4 000 €** | 45 000e client | 30 % × 3,00 € (avant 25 % × 2,00 €) | l'auvent rayé se déroule, la vitrine s'agrandit et s'éclaire |
| 3 | Boutique (sport) | 2 | Vitrine et auvent | **3 500 €** | 45 000e client | 25 % × 3,50 € (avant 20 % × 2,50 €) | auvent, skis neufs alignés dehors sur un râtelier |
| 4 | Boutique (fromages) | 2 | Vitrine et auvent | **3 500 €** | 45 000e client | 25 % × 3,50 € (avant 20 % × 2,50 €) | auvent, étal de meules et de bocaux devant la porte |
| 5 | Restaurant | 2 | Salle à l'étage | **6 000 €** | 50 000e client | 25 % × 6,00 € (avant 20 % × 4,50 €, voir note) | l'étage descend en place dans une bouffée de neige, fenêtres qui s'allument, une 2e fumée de cheminée |
| 6 | Café du village | 3 · 1/2 | Véranda vitrée | **3 500 €** | 55 000e client | moitié du gain | la véranda se monte panneau par panneau, buée sur les vitres |
| 7 | Café du village | 3 · 2/2 | Salon de thé et poêle | **5 000 €** | (après l'étape 1) | 40 % × 3,50 € | poêle en fonte allumé, banquettes, enseigne « Salon de thé » (vierge, DEC-050) ; cinématique de palier 6 s « Le café du village » |
| 8 | Boutique (souvenirs) | 3 | Étage et enseigne lumineuse | **5 500 €** | 60 000e client | 35 % × 3,50 € | l'étage se pose, l'enseigne lumineuse s'allume lettre par lettre |
| 9 | Boutique (sport) | 3 | Étage et atelier de fartage | **5 500 €** | 60 000e client | 30 % × 4,00 € | étage, atelier vitré avec un établi, un vendeur farte une paire de skis |
| 10 | Boutique (fromages) | 3 | Étage et cave d'affinage | **5 500 €** | 60 000e client | 30 % × 4,00 € | étage, soupirail éclairé, tonneaux et meules à l'entrée de la cave |
| 11 | Restaurant | 3 · 1/2 | Terrasse panoramique | **4 000 €** | 65 000e client | moitié du gain | terrasse en bois sur pilotis qui se déploie vers la vallée, guirlandes |
| 12 | Restaurant | 3 · 2/2 | Cheminée et table du chef | **6 000 €** | (après l'étape 1) | 30 % × 7,00 € | grande cheminée de pierre, table du chef éclairée ; cinématique de palier 6 s « La table du village » |

**Total : 53 500 €.** Note sur le restaurant : la 2e étape du niveau 1 (`VILLAGE.md` n° 18, terrasse et cheminée) donne aujourd'hui 20 % × 4,50 € (0,90 €) ; le niveau 2 passe à 25 % × 6,00 € (1,50 €). Le niveau 3 reprend l'idée « terrasse » en plus grand (panoramique, à l'étage) ; l'Art réutilise les pièces de la terrasse du niveau 1.

Dépense par client encaissé : café 0,50 → 0,75 → 1,40 € ; restaurant 0,90 → 1,50 → 2,10 € ; souvenirs 0,50 → 0,90 → 1,23 € ; sport et fromages 0,50 → 0,88 → 1,20 € ; **les 5 : 2,90 → 7,12 €** (× 2,46 ; la patinoire ne change pas).

## 3. Simulation (exécutée localement le 2026-12-09)
**Commande** : `py -I -X utf8 tools/validation/economy_village_levels_sim.py` → « TOUS LES CONTRÔLES PASSENT » (11 contrôles). Modèle de station `economy_v1_content_sim.py` (Config actuelle + contenu V1, recette possible = clients servis × dépense, comparée à la courbe centrale) ; porte-monnaie séparé de 15 % des recettes dès le 1er déblocage, la plaque la moins chère d'abord.

**Achats (central)** :
| Heure | Plaque | Prix | Gain | Rentable en |
|---|---|---|---|---|
| 3 h 37 | Café : terrasse chauffée | 1 500 € | +32 €/min | 46 min |
| 7 h 04 | Sport / Fromages : vitrine et auvent | 3 500 € chacune | +83 €/min chacune | 42 min |
| 7 h 04 | Souvenirs : vitrine et auvent | 4 000 € | +89 €/min | 45 min |
| 7 h 33 | Restaurant : salle à l'étage | 6 000 € | +134 €/min | 45 min |
| 8 h 01 | Café : véranda vitrée / salon de thé | 3 500 € / 5 000 € | +72 / +145 €/min | 48 / 35 min |
| 8 h 28 | Souvenirs, sport, fromages : étage | 5 500 € chacune | +72 €/min chacune | 76 min |
| 8 h 54 | Restaurant : terrasse panoramique / table du chef | 4 000 € / 6 000 € | +67 / +134 €/min | 60 / 45 min |

**Recette possible / courbe centrale** (sans → avec les niveaux) : 4 h 1,13 → 1,14 ; 6 h 1,23 → 1,24 ; 7 h 1,14 → 1,16 ; 8 h 1,09 → 1,16 ; 9 h 0,98 → 1,13 ; **10 h 0,89 → 1,03**. Pic 1,24 → 1,25 (contrôle : +0,03 au plus) : les niveaux **comblent le creux de fin de partie** sans gonfler le milieu.

**Rythme** : après les améliorations (6 h 29), 13 plaques (village et V1) avec au plus **30 min** entre deux (contrôle ≤ 45). Retard imposé aux améliorations : 0,4 min (seule la terrasse du café tombe avant 6 h 29).
**Autres profils** : prudent 1re plaque 4 h 30, tout fini 12 h 33 ; rapide 3 h 02 → 6 h 45.

**Essais écartés (même date)** : tous les niveaux 2 entre 3 h 34 et 5 h 29 avec des effets plus forts → pic 1,35 à 6 h (inflation au moment où la station est déjà au-dessus de la courbe) et 95 min sans plaque ; niveau 2 des boutiques à 40 000 clients → pic 1,27.
**Limites honnêtes** : pas un miroir du serveur ; recettes après 25 min = hypothèses de l'arbre et du V1 ; le porte-monnaie de 15 % n'est pas retiré des améliorations (retard estimé à part) ; Fête, primes, arbre (branche Village) et beauté non comptés ; la file de la buvette ne limite pas les commerces.

## 4. Sauvegarde, interface, sécurité
- **12 bits** de plus (un par plaque), comme `ve` d'Embellir (DEC-070) : le Lead choisit le champ ; pire cas de sauvegarde à remesurer (`SaveV8.spec`, budget 24 576 octets, DEC-065).
- Achat sur place uniquement (plaque), validé par le serveur (profil chargé, vallée du joueur, client N atteint, niveau d'avant fini, fonds, « état avant argent » `InsertThenPay`) ; refus sans débit sinon.
- Carte « Village » du menu « Ma station » : « Niveaux 3 / 12 », prochain déblocage « 45 000 clients ».

## 5. Modèles à commander à l'Art (kits réutilisables, DEC-084)
Aucun bâtiment entier à refaire : on ajoute des **pièces de kit** sur `MET_Village_Cafe`, `MET_Village_Resto_1/_2` et `MET_Village_Shop` (3 variantes), sur la grille commune des kits (même échelle, pivot au sol, points d'accroche), palier 1 bois (DEC-077), palette de l'ART_BIBLE, aucune marque.

| Kit (pièces réutilisables) | Pièces | Sert à | Réutilisable ailleurs |
|---|---|---|---|
| **Kit Terrasse** | plancher modulaire 4 × 4, garde-corps bois, pilotis, braseros, tables et chaises de terrasse, plaids, guirlandes | café niv. 2, restaurant niv. 3 (terrasse panoramique) | bar d'altitude, grand chalet, hôtel |
| **Kit Véranda** | poteaux et traverses bois, panneaux vitrés (buée en texture), toit vitré enneigé | café niv. 3 | hôtel niv. 2 (salon), chalets d'hôtes |
| **Module d'étage chalet** | étage bois à poser sur un rez (largeur 20 et 24), balcon, 2 types de fenêtres, toit enneigé | 3 boutiques niv. 3, restaurant niv. 2 | futurs lotissements du village (DEC-068), auberge |
| **Kit Auvent et vitrine** | auvent rayé (3 couleurs de la palette), vitrine agrandie, râtelier à skis, étal (meules, bocaux), présentoir de souvenirs | 3 boutiques niv. 2 | toutes les futures boutiques |
| **Enseignes vierges** | enseigne bois, enseigne lumineuse (lettres posées par le jeu), lanterne d'enseigne | boutiques niv. 3, salon de thé | tout le village (DEC-050 : texte posé par le jeu) |
| **Intérieurs visibles** | poêle en fonte, banquettes, établi de fartage, tonneaux et meules, grande cheminée de pierre, table du chef | café niv. 3, sport niv. 3, fromages niv. 3, restaurant niv. 3 | chalet de Steve, cabane, refuges |
| **Échafaudage** | reprendre `MET_Village_Scaffold` | étapes 1/2 des niveaux 3 | déjà existant |

Ressources gratuites d'abord pour les petits objets (DEC-083 : Creator Store, Kenney, Poly Haven, Quaternius ; licence commerciale vérifiée, scripts supprimés, recoloration). Budget de polygones : à fixer par l'Art avec la règle PS5 du village (le tableau de `VILLAGE.md` §9 donne 2 500 à 5 500 triangles par bâtiment).

## 6. Critères d'acceptation (testables)
- [ ] Avant le 15 000e client, la plaque « Café : terrasse chauffée » est grise ; une requête forgée est refusée sans débit.
- [ ] Après l'achat, sur 100 clients encaissés : 30 achats au café à 2,50 € (au lieu de 25 à 2,00 €), journal `Customer` ; station fermée : 0.
- [ ] Niveau 3 du café : après l'étape 1 seule, part et prix à mi-chemin du gain (dépense moyenne 1,075 € par client) ; après l'étape 2 : 40 % × 3,50 €.
- [ ] Le niveau 3 d'un commerce n'apparaît pas avant la fin de son niveau 2, même après le N-ième client.
- [ ] Chaque plaque ajoute 5 à la beauté du village, une seule fois ; reconnexion : niveaux, beauté et parts identiques.
- [ ] Déplacer un grand bâtiment garde son niveau ; aucune plaque ne se rembourse.
- [ ] `economy_village_levels_sim.py` passe après tout changement de prix ou d'effet.

## 7. À valider par Mathis
1. **Les 5 commerces** (café, restaurant et les 3 boutiques) ont chacun 2 niveaux de plus. *Recommandé : oui.* Les autres bâtiments du village (gare, chalets d'hôtes, auberge, patinoire, igloos) n'ont pas de niveau ici.
2. **Le moment** : la terrasse chauffée du café tôt (3 h 37), le reste en fin de partie (7 h – 9 h), pour combler le creux après les améliorations. Plus tôt, la station dépasse trop la courbe (essai écarté). *Recommandé : oui.*
3. **Noms des plaques** (à relire par la narration).

## 8. Ce que ça demande aux autres
- **Lead Luau** : 12 plaques dans `Config/EconomyVillage` (valeurs du §2, à recopier par le game-economy-designer une fois la structure posée), déblocage « N-ième client + niveau d'avant », effet part × prix qui remplace le niveau d'avant, 1re étape à mi-gain, +5 de beauté au lieu Village, bits de sauvegarde, tests des critères du §6.
- **Art** : kits du §5, d'abord le Kit Terrasse (café niv. 2, le 1er visible) ; une fiche d'import par kit.
- **UI/UX** : plaques et fiche « Village » (niveaux, prochain déblocage).
- **QA** : critères du §6, mesure de la sauvegarde.
