# Scène du chapitre 2 — « Les skis de Steve »

Propriétaire : narrative-designer · Relecteurs : Studio Director, lead-luau-developer (déclencheur, objet, contrôles), ui-ux (invite, textes), art-blender-artist (skis) · 2026-12-09 · Statut : **généré** (document seulement ; rien n'est codé ni vu en jeu)
Cadre : `docs/NARRATIVE_BIBLE.md` v1.5 (légende **[Audit]** / **[Ajout]** / **[DEC-0xx]**), **DEC-071 point 3** (vitesse ×2 jusqu'aux skis du chapitre 2), **DEC-089 point 3** (skis avant les courses), **DEC-090** (le ×2 à pied hors des pistes reste avec les skis, jusqu'à la motoneige), `docs/design/ECONOMIE_BOUTIQUE_V2.md` §8 (skis gratuits, valeurs de vitesse), DEC-055 (répliques de Marcel sur la ligne du bas tant qu'il n'est pas dans le monde). Fait partie de la mission 2.3 « Les empreintes » (`CHAPITRE_02_PREMIERS_CLIENTS.md` §3).

---

## 1. Résumé

**[DEC-071, DEC-089]** Le joueur reçoit ses skis à la fin du chapitre 2. **[Ajout]** Après la cinématique « Les empreintes », Marcel monte jusqu'au joueur avec une paire de vieux skis sur l'épaule : **les skis de Steve**, qu'il a fartés chaque hiver pendant trente ans. Le joueur les chausse d'une pression et redescend la pente sur ses propres skis. Gratuits, offerts par l'histoire, ils ne se perdent jamais.

**Durée** : ≈ 40 s à 1 min (2 boîtes de dialogue, une pression, une boîte, puis la descente libre).
**Argent** : aucun (objet de l'histoire, gratuit, économie §8). La trouvaille de Steve de la mission 2.3 reste à sa place (sous le vieux banc, en redescendant : la descente à skis y mène naturellement).

---

## 2. Place dans la mission 2.3

Ordre (remplace le bloc « Après la cinématique » de la mission 2.3) :
1. Cinématique « Les empreintes » (jouée, courte, passée ou désactivée).
2. **Scène des skis** (ci-dessous) : boîtes A et B, invite « Chausser », boîte C.
3. Question « Et toi, qu'en penses-tu ? » (facultative), puis message « Fin du chapitre 2 — Les premiers clients. »

**Les skis sont donnés par le serveur à la réussite de 2.3** (critère de l'économie §11) : dès que la boîte B s'affiche, ou dès qu'elle est passée. Chausser est un moment de plaisir, jamais une condition : la mission est réussie même si le joueur ne chausse pas.

---

## 3. La scène

**Mise en place** (fondu de 2 s après la cinématique, lumière du moment) : le joueur est près des empreintes. **Marcel** arrive à pied par la pente, lanterne **éteinte** à la main, une paire de **vieux skis en bois** sur l'épaule. Il s'arrête à 3 m du joueur et plante les skis droits dans la neige, entre eux deux. Marcel est un figurant **local** (vu seulement par ce joueur).

**Boîte A**
> **Marcel** : Des traces qui s'arrêtent net, au milieu de la pente ? Hum. La neige garde bien ses secrets.
> Tu vas plus vite que mes genoux, alors je t'ai monté quelque chose.

**Boîte B**
> **Marcel** : Les skis de Steve. Je les ai fartés chaque hiver… au cas où.
> Sur la neige, tu iras bien plus vite qu'à pied. Allez, chausse !

**Invite** (au-dessus des skis plantés, dès la fin de la boîte B) : **« [Carré] Chausser les skis »**
- **PS5** : **Carré** (même bouton que toutes les actions de proximité : réparer, damer, améliorer). Clavier : **E**. Tactile : bouton « Chausser ». Souris : clic sur le bouton.
- Effet : petit saut du personnage, **« clac, clac »** des deux fixations (deux sons secs, l'un après l'autre), vibration double légère (réglable, DEC-020), une gerbe de neige aux pieds. Message d'une ligne (4 s) : « Tu as reçu les skis de Steve ! »

**Boîte C** (après le chaussage)
> **Marcel** : Ho là ! Tu as la même allure que lui.
> Descends doucement, {joueur}. Moi, je vais faire ma ronde.

Marcel repart vers la forêt (il s'efface derrière les sapins, comme d'habitude, sans qu'on le voie monter). Une aide d'une ligne s'affiche une seule fois (6 s, non bloquante) : **« Pousse le stick vers la pente pour glisser. »** (clavier : « Avance vers la pente pour glisser. » ; tactile : « Pousse le joystick vers la pente pour glisser. »).

*Jeu d'acteur (Marcel, s'il est doublé plus tard)* : bourru et ému à la fois ; « au cas où » dit vite, comme s'il en avait trop dit ; « la même allure que lui » avec un petit rire dans la voix.

---

## 4. Règles des skis pour le joueur (proposition, à coder par le Lead)

- **Sur la neige** (pistes, pentes, front de neige) : les skis se **chaussent tout seuls** après la première fois ; la vitesse est celle de l'économie §8 (plat 36, croisière 55, maximum 70 sur verte et bleue, 80 sur rouge et noire).
- **Hors de la neige** (rues pavées du village, intérieurs, terrasses) : les skis se **déchaussent tout seuls** (skis à l'épaule) et **le ×2 à pied reste disponible jusqu'à la motoneige (DEC-090)**. Aucun bouton à apprendre pour enlever les skis.
- **Montée raide** : on marche skis à l'épaule (économie §8).
- Carré n'est **jamais** pris par les skis après la première fois : il reste aux vestiges, au garage, aux plaques et aux bâtiments (pas de conflit avec `HeritageAction` ni `GroomerStart`).
- Les apparences de skis des coffres (catégorie « skis ») changent seulement l'allure : **même vitesse** que les skis de Steve (économie §2.1). Les skis de Steve restent toujours choisissables (on ne les perd jamais).

---

## 5. Cas particuliers

- **Marcel pas encore dans le monde** (DEC-055) : pas de figurant ; à la fin de la cinématique, les skis sont **déjà plantés dans la neige** à 3 m du joueur (objet local). Les boîtes passent sur la ligne du bas, avec une boîte A modifiée :
  > **Marcel** : Des traces qui s'arrêtent net ? Hum. La neige garde bien ses secrets.
  > Je suis passé pendant que tu regardais. Les skis plantés là, c'est pour toi.

  Boîtes B et C inchangées.
- **Mission 2.3 en « scène » (état du code au 2026-12-08, sans empreintes ni cinématique)** : à la fin de l'attente, si le joueur est sur la neige, les skis apparaissent plantés près de lui (version ci-dessus) ; sinon, boîtes A (version ligne du bas, sans « pendant que tu regardais ») et B, puis message « Tes skis t'attendent : marche sur la neige pour les chausser. » ; la première fois qu'il marche sur la neige, l'invite « [Carré] Chausser les skis » apparaît.
- **Invite ignorée** (le joueur s'en va sans chausser) : après 30 s ou à 20 m des skis, les skis disparaissent (ils sont déjà à lui) ; message « Tes skis se chausseront tout seuls sur la neige. » ; aucun rappel ensuite.
- **Dialogues « journal seulement »** : pas de boîte ; message « Tu as reçu les skis de Steve ! » et l'invite « Chausser » restent (ce sont des actions de jeu) ; les répliques vont au journal.
- **Cinématiques désactivées** : rien ne change pour la scène (ce n'est pas une cinématique).
- **Joueur rapide** (chapitre 3 déjà commencé) : même scène ; elle attend la fin de la cinématique du chapitre 3 et un moment calme (au moins 60 s entre deux cinématiques, la scène n'en est pas une).
- **Sauvegarde où 2.3 est déjà réussie** : skis donnés en silence au chargement, message d'une ligne « Tu as reçu les skis de Steve ! » (pas de scène).
- **Serveur partagé** : chaque joueur voit son propre Marcel et ses propres skis plantés ; les autres joueurs voient seulement un skieur de plus.

---

## 6. Indices (jeu loyal, bible §12)

| Élément | Ce que le joueur voit | Vérité | Règle |
|---|---|---|---|
| « Je les ai fartés chaque hiver… au cas où. » | Marcel a préparé les skis pendant trente ans, sans dire pour qui | Il attendait l'héritier de Steve (chapitre 8, DEC-031) | Vrai ; le mot « promesse » n'est pas dit ; rien sur la Lueur |
| Lanterne **éteinte** à la main | Marcel monte avec sa lanterne, puis part « faire sa ronde » | Indice déjà connu du faux suspect | Il n'allume rien devant le joueur |
| Gravure sous la spatule (voir §7) | « La montagne se monte à pied et se descend en chantant. — É. » | Steve montait à pied (ses raquettes, chapitre 9) | Les raquettes ne sont **jamais** montrées ni nommées |

---

## 7. Les skis de Steve (pour l'Art et l'ui-ux)

- **Allure** : skis anciens en **bois verni** couleur miel, spatules bien relevées, fine bande **rouge signal** sur le dessus (la couleur de l'écharpe de Steve, Art Bible), fixations à câble anciennes en métal ; aucune marque, aucun logo (DEC-050). Bâtons en bois assortis, rondelles en cuir.
- **Gravure** sous la spatule (visible dans l'inventaire, en gros plan) : « La montagne se monte à pied et se descend en chantant. — É. »
- **Nom et description** (inventaire, catégorie « skis ») : « Les skis de Steve » · « Fartés chaque hiver par Marcel. Ils glissent comme au premier jour. »
- C'est l'**apparence de base** des skis : toutes les apparences de coffre en sont des variantes (même vitesse).

---

## 8. Textes et clés (proposition pour l'ui-ux, `Strings.luau`)

| Clé | Texte |
|---|---|
| `Story.Ch02.Skis.Arrive` | (boîte A, 2 lignes, §3) |
| `Story.Ch02.Skis.ArriveFar` | (boîte A sans figurant, 2 lignes, §5) |
| `Story.Ch02.Skis.Gift` | (boîte B, 2 lignes) |
| `Story.Ch02.Skis.Worn` | (boîte C, 2 lignes) |
| `Story.Ch02.Skis.Prompt` | Chausser les skis |
| `Story.Ch02.Skis.Received` | Tu as reçu les skis de Steve ! |
| `Story.Ch02.Skis.Wait` | Tes skis t'attendent : marche sur la neige pour les chausser. |
| `Story.Ch02.Skis.Auto` | Tes skis se chausseront tout seuls sur la neige. |
| `Story.Ch02.Skis.Tip` | Pousse le stick vers la pente pour glisser. (variantes clavier et tactile, §3) |
| `Items.Skis.Emile.Name` / `.Desc` / `.Engraving` | §7 |

Journal de la mission 2.3, *Après* (remplace le texte actuel) : « Les empreintes montaient depuis la forêt… puis s'arrêtaient net, au milieu de la pente, comme si celui qui les faisait s'était envolé. Une ombre est passée entre les sapins. Marcel t'a offert les skis de Steve, puis il est parti faire sa ronde. »

---

## 9. Demandes aux autres agents (via le Studio Director)

- **lead-luau-developer** : skis donnés à la réussite de `Ch02M3` (sauvegarde : 1 drapeau, déjà compté par l'économie §9) ; figurant local Marcel + skis plantés (objet local `Ch02_Skis`, nom neutre) ; invite de proximité `[Carré]` (contexte du type `Heritage`, coupé pendant les cinématiques) ; chaussage et déchaussage automatiques selon le sol (§4) ; ×2 à pied hors neige gardé jusqu'à la motoneige (DEC-090) ; cas du §5.
- **ui-ux** : clés du §8 ; invite « [Carré] Chausser les skis » (glyphe PS5, E, bouton tactile) ; aide d'une ligne une seule fois.
- **art-blender-artist** : skis et bâtons de Steve (§7), version plantée dans la neige et version portée à l'épaule (Marcel, puis le joueur hors neige).
- **game-economy-designer** : aucune valeur nouvelle. Le chapitre 2 compte ≈ 25 min pour le joueur central (`CHAPITRE_02` §1) alors que l'économie §8 compte ≈ 36 à 41 min pour la réussite de 2.3 : à recaler ensemble (l'avance sur les courses n'en devient que plus grande).
