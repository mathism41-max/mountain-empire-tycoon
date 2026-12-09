# Clients VIP : les visiteurs légendaires (V2)

Propriétaire : narrative-designer · Relecteurs : game-economy-designer (fréquence, dépenses, récompenses), lead-luau-developer (arrivée, demandes, Album, sauvegarde), ui-ux (bulle, fiche, Album), art-blender-artist (tenues) · 2026-12-09 · Statut : **v1.1, généré** (document seulement ; rien n'est codé ni vérifié en jeu)

**v1.1 (2026-12-09)** : fréquence, durée, dépense, récompenses et chiffres des demandes repris de `docs/design/ECONOMIE_BOUTIQUE_V2.md` §6 ; V08 attend l'école **ouverte** ; V11 renommée (Solène Delaroche) pour ne pas se confondre avec la rareté « Aurore » (DEC-090) ; souvenirs exclusifs proposés (§3 bis).

Remplace `CLIENTS_VIP_V2.md` que Gemini devait livrer (« Encore manquants », `docs/gemini/RELECTURE_V2.md`). La liste d'origine de Gemini (15 VIP, dont « Inspecteur Marcel Sécurité ») n'est pas dans le dépôt : ce casting est **neuf**, écrit à partir de l'audit (idée n° 1 « Visiteurs légendaires » : quatre raretés, conditions, « Album des légendes » ; exemples : une championne de descente, un moniteur de légende, une famille princière fictive, un photographe de montagne) et des demandes de la relecture Gemini (renommer l'inspecteur « Marcel », relier les demandes « Fixations » et « Perche » aux vrais bâtiments).

Cadre : D11 (un VIP est **un client** : il dépense dans la station, rien ne tombe sans station ouverte, rien hors ligne), D1 (jouable seul), bible narrative (ton, §12 secrets), DEC-050 (aucune marque, aucun logo), DEC-058 / DEC-073 (PNJ réalistes, vrais personnages Roblox, vêtements du catalogue gratuits de préférence), GRAND_CHALET §5.1 (suite VIP : un hôte toutes les 40 min).

---

## 1. Ce qu'est un visiteur légendaire

**[Audit]** Des visiteurs rares, inventés pour le jeu, qui viennent seulement dans les stations qui leur plaisent ; quatre raretés (Remarquable, Rare, Épique, Légendaire) ; une fois venus, ils entrent dans l'**Album des légendes** ; ils dépensent plus que les autres et font monter la réputation.

**[Ajout] Déroulé d'une visite** (narratif ; mécanique et valeurs : économie §6, ci-dessous) :
1. **Arrivée** : le visiteur descend du chemin du village (ou du petit train quand la gare existe), une petite **étoile dorée** flotte au-dessus de sa tête (bulle d'émotion de l'audit, idée n° 4). Une ligne s'affiche 4 s : « {Nom} est arrivé·e dans ta station ! » ; sa fiche entre dans l'Album (audit : « une fois venu »).
2. **Demande** : quand le joueur s'approche ({interagir}), une boîte de dialogue de 2 lignes, puis la demande s'inscrit en une ligne dans la carte d'objectif (même place que l'objectif du moment, sans en ajouter une deuxième).
3. **Pendant la visite** (**5 min**) : le visiteur skie, boit un chocolat, se promène ; le serveur vérifie sa demande. Il **dépense comme 5 clients** (recette `Customer`, revenu normal, pas une prime).
4. **Départ** : demande exaucée → réplique de merci, **tampon doré** sur sa page de l'Album, quête `VipSatisfied` (QUETES_V2) ; **la 1re fois seulement**, prime + coffre + souvenir exclusif (§2 bis) ; les fois suivantes, le plaisir de le revoir et la quête, sans prime. Demande pas exaucée → réplique gentille « une autre fois », il a dépensé comme un bon client et **reviendra**. Jamais de colère, jamais de perte d'argent, jamais de note qui baisse.

**Règles d'écriture** : un visiteur parle au joueur avec chaleur, jamais pour le juger ; une seule demande par visite ; demande toujours **réalisable pendant la visite** avec ce que le joueur possède déjà (le serveur ne fait venir un visiteur que si sa demande est possible) ; rien sur les secrets de l'histoire (pas de Lueur expliquée, pas de « grotte », pas de Darmont).

**À ne pas confondre** : l'**inspecteur du Guide des Neiges** (Augustin Vallier, chapitre 4, GuideService) n'est **pas** un visiteur légendaire ; aucun visiteur légendaire n'est inspecteur, critique ou noteur. Les habitués (Firmin, Mamie Jo évoquée) restent des personnages de l'histoire.

---

## 2. Quand ils arrivent dans la progression

| Rareté | Première venue possible | Moment (joueur central) | Visiteurs |
|---|---|---|---|
| **Remarquable** | village ouvert (1 000e client) | ≈ 40 min | V01 à V06 |
| **Rare** | 1re note du Guide des Neiges, ou école ouverte (V08) | ≈ 1 h 30 | V07 à V10 |
| **Épique** | hôtel fini (3 flocons, 6 000e client) | ≈ 2 h 42 | V11 à V13 |
| **Légendaire** | hôtel niv. 2 (V14) ; grand chalet fini (V15) | ≈ 5 h 40 à 7 h 30 ; ≈ 6 h 08 | V14, V15 |

**Fréquence (économie §6, reprise des souhaits narratifs)** : à partir du **1 000e client**, une visite toutes les **25 ± 5 min de station ouverte** ; **un seul** visiteur légendaire à la fois dans la vallée ; jamais pendant une cinématique ni pendant les 25 premières minutes ; un visiteur pas encore rencontré passe avant un visiteur déjà venu (l'Album se remplit). La **suite VIP du grand chalet** (GRAND_CHALET §5.1) accueille l'un des visiteurs déjà rencontrés, pour le plaisir de le revoir.

### 2 bis. Récompenses (économie §6 ; 1re demande exaucée de chaque visiteur seulement)

| Rareté | Prime (minutes du revenu de référence) | Coffre | Plus |
|---|---|---|---|
| Remarquable | 1 min | coffre en pin | souvenir exclusif (§3 bis) |
| Rare | 1 min | coffre alpin | souvenir exclusif |
| Épique | 1,5 min | coffre du sommet | souvenir exclusif |
| Légendaire | 2 min | coffre aurore | souvenir exclusif |

**Réputation** : **aucun effet chiffré au lancement** (choix de l'économie : la note du Guide ne doit pas dépendre d'un hasard de visite). L'audit dit pourtant qu'ils « font monter la réputation » : **écart signalé au créateur** (question 6).

---

## 3. Fiches

Format : **Qui** · **Vient si** (condition d'arrivée) · **Demande** (ce que le serveur vérifie) · **Répliques** (2 lignes au plus par boîte) · **Album** (une ligne) · **Allure** (pour l'Art, sans marque) · **Exclamation** (texte, en attendant un son). Mécanique, durée et récompense : §1 et §2 bis. Chiffres {n} : économie §6 (faisables en moins de 60 % de la visite, profil le plus lent).

### Remarquables

**V01 — Papi Gaston et ses trois petits-enfants**
- **Qui** : un grand-père jovial qui emmène Lou, Sacha et Noé à la neige pour la première fois.
- **Vient si** : village ouvert (la buvette de Steve est toujours là).
- **Demande** : « Sers 4 chocolats chauds à ma petite troupe » : 4 chocolats servis pendant la visite (`ChocolateServed`).
- **Arrivée** : « Bonjour ! Les enfants n'ont parlé que de ta montagne dans le train. » / « Ils veulent voir les traces de la bête des neiges… et boire un chocolat ! »
- **Merci** : « Quatre moustaches de chocolat, quatre sourires. » / « On reviendra, c'est promis ! »
- **Une autre fois** : « Les petits ont froid aux doigts. On reviendra au chaud ! »
- **Album** : « Papi Gaston : trois petits-enfants, quatre chocolats, zéro bête des neiges (pour l'instant). »
- **Allure** : grosse veste à carreaux, bonnet à pompon ; trois enfants en combinaisons de couleurs différentes.
- **Exclamation** : « Ha ha ! En avant, la troupe ! »

**V02 — Nina Lafeuille, dessinatrice de carnets de voyage**
- **Qui** : elle parcourt les montagnes et dessine chaque station dans un grand carnet.
- **Vient si** : village ouvert et beauté de la station au palier ★ (BEAUTE_QUI_RAPPORTE).
- **Demande** : « Montre-moi un coin à dessiner » : beauté de la station au palier ★★ pendant la visite.
- **Arrivée** : « Bonjour ! Je dessine les plus jolies stations du monde. » / « La tienne a du potentiel… Tu m'aides à trouver le bon coin ? »
- **Merci** : « Parfait. Ta station aura une page entière. » / « Je te l'enverrai, promis ! »
- **Une autre fois** : « Je reviendrai quand tes sapins auront poussé ! »
- **Album** : « Nina Lafeuille : ta station a sa page dans son carnet. »
- **Allure** : manteau moutarde, écharpe longue, grand carnet et crayon derrière l'oreille.
- **Exclamation** : « Oh ! Ne bouge plus ! »

**V03 — Odile Ferrand, contrôleuse des remontées** *(remplace l'« Inspecteur Marcel Sécurité » de Gemini : Marcel est le gardien de l'histoire)*
- **Qui** : elle visite les remontées de toute la vallée, casque vissé sur la tête, toujours souriante.
- **Vient si** : village ouvert (le téléski existe depuis le Réveil).
- **Demande « Perche »** : « Pas plus de {n} skieurs dans la file du téléski » pendant 2 minutes de suite (longueur de file lue par le serveur) ; **{n} = 6** (temps attendu à mesurer en Play).
- **Arrivée** : « Bonjour ! Odile, contrôleuse des remontées. » / « Ton téléski, je l'aime bien. Voyons s'il tient le rythme ! »
- **Merci** : « Perches à l'heure, skieurs contents. » / « Je dirai partout que ta remontée tourne rond ! »
- **Une autre fois** : « Un peu de monde aujourd'hui. Je repasserai ! »
- **Album** : « Odile Ferrand : son casque, son sifflet, et un téléski qui tourne rond. »
- **Allure** : veste fluo orange unie, casque blanc, gilet à poches, petit sifflet (aucun logo).
- **Exclamation** : un coup de sifflet bref, « Impeccable ! »

**V04 — Marius Calès, ancien réparateur de fixations**
- **Qui** : il a réparé des milliers de skis dans sa petite boutique de la ville ; il ne peut pas s'empêcher de vérifier les fixations des autres.
- **Vient si** : village ouvert (la location existe depuis le Réveil).
- **Demande « Fixations »** : « Loue {n} paires de skis pendant ma visite » (`RentalServed` pendant la visite) ; **{n} = 35** (≈ 1,9 min).
- **Arrivée** : « Clic, clac ! Tu entends ? Le bruit d'une bonne fixation. » / « Montre-moi ta location, je jette un œil. »
- **Merci** : « Toutes bien réglées. Ta location, c'est du sérieux. » / « Je suis le plus heureux des réparateurs ! »
- **Une autre fois** : « Pas assez de skis à vérifier aujourd'hui. Dommage ! »
- **Album** : « Marius Calès : il a vérifié chaque fixation. Deux fois. »
- **Allure** : tablier de cuir, lunettes sur le front, petit tournevis à la poche.
- **Exclamation** : « Clic, clac ! »

**V05 — Bastien Roux, cuisinier de la ville**
- **Qui** : un cuisinier gourmand qui fait le tour des villages de montagne pour goûter leurs spécialités.
- **Vient si** : village ouvert et au moins un commerce de bouche au village (café ou restaurant).
- **Demande** : « Fais vivre le village : {n} clients pendant ma visite » (`VillageSale` pendant la visite) ; **{n} = 20** (≈ 2,1 min).
- **Arrivée** : « Ça sent la crêpe et le feu de bois ici ! » / « Je goûte tout. Ton village est prêt ? »
- **Merci** : « Un village qui vit, c'est le meilleur des plats. » / « Bravo, chef ! »
- **Une autre fois** : « Le village dort encore un peu. Je reviendrai affamé ! »
- **Album** : « Bastien Roux : il a goûté à tout. Il en redemande. »
- **Allure** : veste blanche de cuisinier sous une doudoune ouverte, toque pliée dans la poche.
- **Exclamation** : « Mmmh ! »

**V06 — Rosalie Pelote, tricoteuse de bonnets**
- **Qui** : une dame aux aiguilles toujours en mouvement, qui tricote un bonnet pour chaque station qu'elle aime.
- **Vient si** : village ouvert.
- **Demande** : « Pose {n} décorations pendant ma visite » (`DecorPlaced`, mêmes garde-fous que QUETES_V2 : gardées 2 min) ; **{n} = 2**, à poser dans les 3 premières minutes de la visite (la carte d'objectif le dit : « Pose 2 décorations (vite, avant 3 min) »).
- **Arrivée** : « Bonjour, mon petit ! Je tricote un bonnet pour chaque jolie station. » / « Il manque juste un peu de couleur… »
- **Merci** : « Voilà, c'est douillet comme une maille. » / « Ton bonnet sera rouge et blanc, comme tes pistes ! »
- **Une autre fois** : « Je garde mes aiguilles prêtes. À bientôt ! »
- **Album** : « Rosalie Pelote : un bonnet tricoté rien que pour ta station. »
- **Allure** : manteau long, châle tricoté, pelote rouge et aiguilles dans un panier.
- **Exclamation** : « Tic-tic-tic ! » (les aiguilles)

### Rares

**V07 — Capucine Lenvol, photographe de montagne** *(exemple de l'audit)*
- **Qui** : elle photographie les stations au moment où les lumières s'allument.
- **Vient si** : 1re note du Guide des Neiges ; elle arrive en fin de journée, juste avant la nuit.
- **Demande** : « Allume ta station pour ma photo » : au moins 4 éclairages posés **et** la nuit tombée pendant la visite (`Lights >= 4`, `Night = 1`, grandeurs déjà lues par StoryFacts).
- **Arrivée** : « Chut… La plus belle lumière, c'est celle qui arrive. » / « Tes pistes s'allument, la nuit ? »
- **Merci** : « Clic. Celle-là, je l'encadre. » / « Ta station la nuit, c'est un conte. »
- **Une autre fois** : « Pas assez de lumière ce soir. La prochaine fois ! »
- **Album** : « Capucine Lenvol : une photo de ta station la nuit, accrochée chez elle. »
- **Allure** : parka vert sapin, gros appareil photo sans marque, trépied sur l'épaule.
- **Exclamation** : « Clic ! »
- **Secret** : elle photographie la station, **jamais** le sommet ni la Lueur.

**V08 — Madame Sidonie Lamarre et sa classe de neige**
- **Qui** : une maîtresse d'école qui amène toute sa classe pour une semaine au ski.
- **Vient si** : école de ski **ouverte** (étape 3 posée), comme la quête QJ15.
- **Demande** : « Accueille mes {n} élèves à l'école de ski » (`SchoolPupil` pendant la visite) ; **{n} = 12** (≈ 2,7 min).
- **Arrivée** : « Bonjour ! Les enfants, on dit bonjour ! » / « Ils n'ont jamais skié. Ton école peut les accueillir ? »
- **Merci** : « Ils ont tous fait leur premier chasse-neige ! » / « Ils parlent déjà de revenir. »
- **Une autre fois** : « Le tapis est un peu plein aujourd'hui. On revient vite ! »
- **Album** : « Madame Lamarre : une classe entière, un premier chasse-neige chacun. »
- **Allure** : manteau bleu marine, sifflet de maîtresse, file de petits élèves en bonnets assortis.
- **Exclamation** : « On reste en rang ! »

**V09 — La chorale des Sapins-Blancs**
- **Qui** : six chanteurs en écharpes assorties, menés par leur cheffe, Ophélie Grelot, qui chantent sur les places des villages de montagne.
- **Vient si** : grand sapin illuminé **ou** kiosque construit au village.
- **Demande** : « Viens nous écouter sur la place du village » : le joueur entre dans la zone de la place pendant la visite (position lue par le serveur, jamais annoncée par le client).
- **Arrivée** : « Do, ré, mi… neige ! Bonjour ! » / « Ce soir, on chante sur ta place. Tu viendras ? »
- **Merci** : « Merci d'être venu·e écouter ! » / « Ta place sonne juste. On reviendra chanter. »
- **Une autre fois** : « On a chanté pour les sapins. Ils ont aimé, je crois ! »
- **Album** : « La chorale des Sapins-Blancs : un concert rien que pour toi. »
- **Allure** : six manteaux sombres, écharpes vert et blanc identiques, partitions.
- **Exclamation** : un « Laaa ! » à plusieurs voix.

**V10 — Rémi Godille, moniteur de légende** *(exemple de l'audit)*
- **Qui** : un moniteur très âgé, célèbre dans toutes les vallées pour ses virages parfaits ; il a skié avec Steve quand ils étaient jeunes.
- **Vient si** : 1re note du Guide des Neiges.
- **Demande** : « Prépare-moi une piste bien lisse » : une piste avec la neige à 90 ou plus pendant la visite (`MaxSnow >= 90`).
- **Arrivée** : « Alors c'est toi, le petit-enfant de Steve ? » / « On faisait la course, lui et moi. Il trichait toujours dans les virages ! »
- **Merci** : « Une neige comme ça, on n'en voit pas souvent. » / « Steve serait fier de sa montagne. »
- **Une autre fois** : « Mes vieux genoux attendront une neige plus douce. »
- **Album** : « Rémi Godille : quatre-vingt-un ans, et toujours les plus beaux virages de la vallée. »
- **Allure** : veste rouge d'ancien moniteur sans écusson de marque (emblème de la montagne seulement, DEC-050), bonnet de laine, lunettes rondes.
- **Exclamation** : « Hop, hop, godille ! »
- **Secret** : il parle de Steve jeune et de ski, **jamais** de la fermeture, de la Lueur ni du sommet ; il ne connaît pas les secrets (bible §12).

### Épiques

**V11 — Solène Delaroche, championne de descente** *(exemple de l'audit ; s'appelait « Aurore » en v1.0, renommée pour ne pas se confondre avec la rareté « Aurore », DEC-090)*
- **Qui** : une championne de descente qui s'entraîne dans les stations les mieux préparées.
- **Vient si** : hôtel fini.
- **Demande** : « Une piste du haut, damée au top » : une piste rouge ou noire du haut (étape pistes U3) avec la neige à 95 ou plus pendant la visite ; **avant U3** : la plus longue piste du joueur à 95 ou plus.
- **Arrivée** : « Salut ! On m'a dit que ta neige était rapide. » / « Je vérifie ça tout de suite. »
- **Merci** : « Une neige pareille, c'est rare. » / « Je reviendrai m'entraîner ici, c'est sûr ! »
- **Une autre fois** : « La piste n'est pas encore prête. Je t'attends ! »
- **Album** : « Solène Delaroche : sa meilleure descente de l'hiver, sur ta piste. »
- **Allure** : combinaison de course unie bleu nuit, casque blanc, dossard sans nom de marque.
- **Exclamation** : « C'est parti ! »

**V12 — Docteure Hélène Saugeais, médecin des neiges**
- **Qui** : une médecin de montagne qui veut des stations où personne n'attend dans le froid.
- **Vient si** : hôtel fini et poste de secours du village construit.
- **Demande** : « Personne ne quitte la file du guichet fâché » pendant 5 minutes de suite (départs de la file comptés par VisitorService).
- **Arrivée** : « Bonjour ! Ici, on soigne les engelures… mais je préfère qu'il n'y en ait pas. » / « Tes clients attendent longtemps au guichet ? »
- **Merci** : « Personne n'a eu froid. C'est ça, une bonne station. » / « Je t'envoie mes patients en vacances ! »
- **Une autre fois** : « Un peu d'attente aujourd'hui. Pense à tes caissiers ! »
- **Album** : « Docteure Saugeais : une station où personne n'attend dans le froid. »
- **Allure** : doudoune rouge unie, sac à dos de secours à croix blanche (sans marque), bonnet blanc.
- **Exclamation** : « Tout le monde va bien ? »

**V13 — Le Grand Gustave, magicien des fêtes**
- **Qui** : un magicien de fête foraine en cape étoilée, qui donne un spectacle seulement là où la fête bat son plein.
- **Vient si** : hôtel fini ; il arrive le soir.
- **Demande** : « Lance une Fête pendant mon spectacle » : une Fête en cours pendant la visite (`Party = 1`).
- **Arrivée** : « Mesdames, messieurs… et skieurs ! » / « Mon spectacle n'attend qu'une chose : une Fête ! »
- **Merci** : « Abracadaneige ! Quel public ! » / « Ta station est magique, et ce n'est pas un tour. »
- **Une autre fois** : « Pas de Fête ce soir ? Je garde mon lapin au chaud. »
- **Album** : « Le Grand Gustave : un spectacle sous les guirlandes de ta Fête. »
- **Allure** : cape bleu nuit à étoiles dorées, haut-de-forme, baguette à pompon blanc.
- **Exclamation** : « Abracadaneige ! »

### Légendaires

**V14 — La famille princière de Hautebise** *(exemple de l'audit : famille princière fictive)*
- **Qui** : le prince Aldric, la princesse Maëlle et leur fille Iris, d'une petite principauté de montagne inventée. Très polis, un peu timides, ravis de passer incognito.
- **Vient si** : hôtel niv. 2 et 5 étoiles de réputation.
- **Demande** : « Accueille-nous en personne à l'hôtel » : le joueur entre dans la zone de l'hôtel pendant la visite (position lue par le serveur).
- **Arrivée** : « Bonjour. Nous venons… discrètement. » / « Iris rêve de skier dans une vraie station de montagne. »
- **Merci** : « Iris n'a jamais autant ri. Merci, sincèrement. » / « Hautebise se souviendra de ta montagne. »
- **Une autre fois** : « Nous repasserons, discrètement, bien sûr. »
- **Album** : « La famille de Hautebise : une princesse a appris à skier chez toi. »
- **Allure** : manteaux longs gris perle, petit blason inventé (un bouquetin argenté, sans aucun vrai blason), la petite Iris en combinaison rose.
- **Exclamation** : un « Oh ! » poli, Iris : « Encore ! »

**V15 — Mira Altaïr, aéronaute**
- **Qui** : une voyageuse qui fait le tour des montagnes en montgolfière et ne se pose qu'au sommet des plus belles stations.
- **Vient si** : grand chalet fini ; elle arrive à l'aube.
- **Demande** : « Retrouve-moi au belvédère du grand chalet » : le joueur entre dans la zone du belvédère pendant la visite.
- **Arrivée** : « Bonjour d'en haut ! Je me pose rarement… » / « Mais ta montagne, il fallait la voir de près. »
- **Merci** : « D'ici, ta station ressemble à un jouet en sucre. » / « Je raconterai ta vallée à tous les nuages. »
- **Une autre fois** : « Le vent m'appelle. Je repasserai ! »
- **Album** : « Mira Altaïr : la seule visiteuse arrivée par le ciel. »
- **Allure** : veste d'aviatrice en cuir, écharpe longue, lunettes de vol ; montgolfière rayée crème et rouge (voir question 4).
- **Exclamation** : le souffle du brûleur, « Bonjour d'en haut ! »
- **Secret** : elle regarde la station depuis le belvédère, **jamais** vers la Lueur ni vers un lieu caché.

## 3 bis. Souvenirs exclusifs [Ajout, proposition]

Donnés une seule fois, à la 1re demande exaucée (économie §2.1 : hors coffres et hors boutique, hors des 55 objets). **Aucun effet de jeu** : ils s'exposent dans l'Album (et plus tard au musée de la station). S'ils se posent dans la station, ce sont des **variantes d'un objet gratuit** qui en gardent exactement la beauté (DEC-087). Forme et catégorie : Art et économie.

| Visiteur | Souvenir | Forme proposée |
|---|---|---|
| V01 | Le dessin de Lou, Sacha et Noé : « la bête des neiges » (un très gros lapin) | cadre (Album) |
| V02 | La page du carnet de Nina : ta station à l'aquarelle | cadre (Album) |
| V03 | L'insigne d'Odile « Remontée qui tourne rond » (émail, sans logo) | Album |
| V04 | Le petit tournevis de Marius | Album |
| V05 | La recette de crêpe de Bastien, tachée de beurre | Album |
| V06 | Le bonnet rouge et blanc tricoté pour ta station | tenue (variante d'un bonnet gratuit) |
| V07 | La photo de ta station la nuit, par Capucine | cadre (Album) |
| V08 | Le dessin de la classe : « Notre semaine au ski » | cadre (Album) |
| V09 | La partition « La valse des Sapins-Blancs » | Album |
| V10 | Le dossard n° 2 de Rémi (« Steve avait toujours le 1 ») | Album |
| V11 | Le dossard signé de Solène | Album |
| V12 | La bouillotte de la docteure Saugeais | Album |
| V13 | La carte magique du Grand Gustave (elle change de couleur) | Album |
| V14 | Le petit drapeau au bouquetin argenté de Hautebise | drapeau (variante d'un drapeau gratuit) |
| V15 | La maquette de la montgolfière de Mira | Album |

Aucun souvenir ne montre Steve (son visage est gardé pour les flash-backs, bible §4.2) ni un lieu secret. Le sifflet est déjà un souvenir de Steve (liste des trouvailles, `CHAPITRES_02_07_RESUME.md` §3) : Odile donne donc un insigne.

---

## 4. Textes et clés (pour l'ui-ux)

Par visiteur : `Strings.Vip.<Id>.Name`, `.Title` (ex. « contrôleuse des remontées »), `.Arrive` (liste de 2 lignes), `.Ask` (ligne de la carte d'objectif, `{n}` possible), `.Thanks` (2 lignes), `.NotToday` (1 ligne), `.Album` (1 ligne), `.Souvenir` (nom du souvenir, §3 bis), `.Shout` (exclamation). Communs :

| Clé | Texte |
|---|---|
| `Vip.Arrived` | {nom} est arrivé·e dans ta station ! |
| `Vip.Rarity.Remarkable` / `.Rare` / `.Epic` / `.Legendary` | Remarquable / Rare / Épique / Légendaire |
| `Vip.Album.Title` | Album des légendes |
| `Vip.Album.Unknown` | ??? (pas encore venu) |
| `Vip.Album.Stamp` | Demande exaucée |
| `Vip.Leaving` | {nom} s'en va. |
| `Vip.FirstReward` | Première visite exaucée : {prime}, {coffre} et un souvenir ! |
| `Vip.Souvenir` | Souvenir de {nom} : {souvenir} |

Identifiants neutres `V01` à `V15` (rien ne trahit l'histoire). Écriture inclusive limitée aux seuls textes qui visent le joueur (« venu·e »), comme la bible §1 ; l'ui-ux peut préférer une tournure neutre (« Merci d'être là ! »).

---

## 5. Demandes aux autres agents

- **game-economy-designer** : fait (§6 de `ECONOMIE_BOUTIQUE_V2.md`, repris ici). Reste : mesurer en Play V03 ({n} = 6 pendant 2 min) et confirmer V06 (2 décorations dans les 3 premières minutes).
- **lead-luau-developer** : condition d'arrivée et demande lues côté serveur (grandeurs existantes : `Lights`, `Night`, `Party`, `MaxSnow`, compteurs de QUETES_V2 ; à ajouter : longueur de file du téléski, départs fâchés de la file du guichet, zones « place du village », « hôtel », « belvédère ») ; Album des légendes dans la sauvegarde existante (15 bits « venu » + 15 bits « exaucé », DEC-065) ; un seul visiteur à la fois ; l'hôte de la suite VIP du grand chalet tiré parmi les visiteurs déjà venus.
- **ui-ux** : étoile dorée au-dessus du visiteur, fiche de demande, page d'Album avec tampon doré, clés du §4.
- **art-blender-artist** : 15 tenues d'après les « Allure », vêtements du catalogue Roblox gratuits de préférence (DEC-073, DEC-079), **aucun logo ni nom de marque** (DEC-050) ; accessoires : carnet, sifflet, tournevis, appareil photo, trépied, cape, montgolfière (V15, question 4).

---

## 6. Questions ouvertes pour le créateur

1. **Les « clients VIP » de Gemini et les « visiteurs légendaires » de l'audit sont-ils le même système ?** Recommandation : oui, un seul système, appelé à l'écran **« visiteur légendaire »** avec son **Album des légendes** (mot de l'audit, plus parlant pour les enfants que « VIP ») ; « VIP » reste le nom de travail et celui de la suite du grand chalet.
2. **Premier visiteur à l'ouverture du village (≈ 40 min) ?** Recommandation : oui ; plus tôt, il se mêlerait au Réveil et aux premières primes.
3. **Rémi Godille a connu Steve jeune : d'accord ?** Recommandation : oui ; il parle seulement de ski et de souvenirs heureux, jamais des secrets, ce qui donne de la chaleur sans rien dévoiler.
4. **La montgolfière de Mira (V15) ?** Recommandation : oui, mais après les autres modèles (gros objet, à mesurer sur PS5) ; en attendant, Mira arrive à pied par le sentier du sommet, avec les mêmes répliques sauf « Bonjour d'en haut ! ».
5. **Garder la liste de 15 VIP de Gemini à la place ?** Elle n'est pas dans le dépôt. Recommandation : garder ce casting (cohérent avec la bible et les PNJ existants) et reprendre au cas par cas un nom ou une réplique de Gemini si tu y tiens : il suffit de déposer son texte dans `docs/gemini/`.
6. **Réputation** : l'audit dit que les visiteurs légendaires « font monter la réputation » ; l'économie propose **aucun effet chiffré au lancement** (la note du Guide ne doit pas dépendre d'un hasard de visite). Recommandation : suivre l'économie au lancement (le tampon doré de l'Album suffit), et ajouter plus tard un petit effet visible qui ne touche pas la note du Guide.
