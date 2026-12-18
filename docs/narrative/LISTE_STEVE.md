# Liste de tous les « Steve »

Faite par `tools/validation/liste_steve.py` (lecture seule). Statut : **généré**. Rien n'est changé dans le jeu.

## Résumé

| Quoi | Combien |
|---|---|
| Textes à relire dans le code (phrases, français et anglais, plus quelques messages internes) | 249 dans 30 fichiers |
| Dont phrases qui citent Marcel **et** Steve : à réécrire, jamais à remplacer | 17 |
| Noms internes du code (à garder) | 110 |
| Commentaires du code (sans effet pour le joueur) | 738 |
| Documents qui en parlent | 173 |

Non vus par cette liste : un nom dessiné dans une image ou un modèle 3D, et les textes posés directement dans la place Studio.

## 1. Textes à relire, fichier par fichier

### src/client/Cinematic/HeritageScene.luau (14)

| Ligne | Texte |
|---|---|
| 425 | [Heritage] plan 3 : Steve PAS assis : pas un rig R15 ({fit.source}) |
| 431 | [Heritage] plan 3 : Steve {if sitting then "assis" else "PAS assis"} sur le banc ({fit.source}) :  |
| 1012 | clé de Steve (Story/MET_Story_SteveKey) absente : clés à cliquet en pièces simples |
| 1021 | Émile jeune |
| 1053 | Steve jeune : animation Blender, monté de {string.format("%.2f", rise)} stud |
| 1056 | Steve jeune : pieds {string.format("%.2f", -rise)} stud SOUS le marchepied (BoltOffset à revoir) |
| 1062 | Steve jeune : paume à {string.format("%.2f", err)} stud du point de prise de la clé |
| 1117 | Émile âgé (banc) |
| 1194 | Émile âgé (levier) |
| 1207 | Émile âgé au levier : paume à {string.format("%.2f", err)} stud de la poignée |
| 1597 | plan 1 : plan large fixe depuis l'aval (kit, skieurs, Émile jeune) |
| 1620 | , avant de Steve pris sur l'axe tête -> boulon (racine retournée) |
| 1628 | plan 2 : caméra calculée sur Steve, {boltLine} |
| 1889 | [Heritage] plan 2 : caméra recalée sur la pose animée de Steve, {line} |

### src/client/Controllers/SkiFeelController.luau (1)

| Ligne | Texte |
|---|---|
| 372 | [SkiFeel] Traînée de Steve : {built} |

### src/client/UI/PackCelebration.luau (1)

| Ligne | Texte |
|---|---|
| 106 | Steve |

### src/client/UI/Strings.luau (184)

| Ligne | Texte |
|---|---|
| 744 | L'arbre de Steve |
| 788 | Steve's tree |
| 829 | Il y a trente ans, Steve a fermé sa station. |
| 832 | Steve t'a confié sa station. |
| 839 | Une lettre de Steve : « Suis la Lueur bleue. » |
| 848 | Le carnet de Steve : choisis ton plan ! |
| 860 | Marcel : Tout le village est réveillé… comme au temps de Steve ! |
| 867 | Il y a 30 ans, Steve faisait vivre cette station. |
| 889 | Thirty years ago, Steve closed his resort. |
| 892 | Steve left his resort to you. |
| 899 | A letter from Steve: “Follow the blue Glow.” |
| 905 | Steve's notebook: choose your plan! |
| 914 | Marcel: The whole village is awake… just like in Steve's day! |
| 918 | Thirty years ago, Steve kept this resort alive. |
| 1278 | Firmin : Oh ! Tu y avais déjà pensé ? Steve aussi devinait tout. |
| 1285 | Steve |
| 1305 | Il y a trente ans, en pleine tempête, grand-père Steve a fermé sa station en une seule nuit. Ce soir-là, une lueur bleue s'est allumée au sommet. |
| 1324 | Une enveloppe de Steve t'attend à la fin de cette mission. |
| 1329 | Souvenirs de Steve |
| 1331 | Aucun souvenir pour l'instant : chaque mission réussie cache une enveloppe de Steve. |
| 1332 | D'autres souvenirs de Steve t'attendent plus loin dans l'histoire. |
| 1333 | Trouvailles de Steve |
| 1354 | — Grand-père Steve |
| 1356 | Une lettre de Steve : « Suis la Lueur bleue. Ne laisse personne l'atteindre avant toi. » |
| 1392 | Pour la suite : achète le carnet de Steve |
| 1394 | Les sièges de Steve |
| 1397 | Le vieux télésiège de Steve dort dans le deuxième couloir. Marcel propose de reprendre son idée : pose un télésiège neuf avec le marteau (Triangle, onglet Bâtir), puis remets-le en état section par section dans son menu d'améliorations. |
| 1400 | Marcel : Le vieux télésiège de Steve… Trente ans qu'il dort, mais ses pylônes tiennent encore debout. |
| 1405 | Marcel : Tiens, une enveloppe de Steve, coincée dans la gare du bas. |
| 1465 | Pour la suite : répare la section 2 du télésiège de Steve |
| 1468 | Répare la section 3 du télésiège de Steve |
| 1469 | Il ne manque plus que le haut de la ligne. Après, les vieux sièges de Steve pourront repartir. |
| 1472 | Marcel : Le dernier tronçon, tout en haut. Après ça, les sièges de Steve pourront repartir. |
| 1482 | Sous le siège qui pendait au câble, une boîte en fer : une photo de Steve avec un homme en costume, prise la veille de la fermeture, et un deuxième morceau de carte. Marcel connaît la date… mais pas le nom de l'homme. Ou il ne veut pas le dire. |
| 1485 | Dans la boîte : une photo de Steve avec un homme en costume… et un morceau de carte. |
| 1494 | La pierre de Steve |
| 1497 | Au-dessus de la gare du haut, un sentier menait à un replat. Steve y avait posé une pierre, avec un flocon gravé. Le même flocon que sur ta carte. |
| 1498 | Sur la pierre de Steve, un flocon à six branches est gravé. Le même que sur ta carte. |
| 1505 | Ta station a sa deuxième piste. Steve donnait un nom à chacune : la Douce, la Sapinière, le Rouge-Gorge. |
| 1508 | Marcel : Une deuxième piste ! Du temps de Steve, la verte s'appelait « la Douce » et la bleue « la Sapinière ». |
| 1522 | Augustin Vallier, l'inspecteur du Guide des Neiges, était l'ami de Steve. Il garde une page de son journal, et il la donnera quand ta station aura 2 flocons du Guide. |
| 1524 | Marcel : Le monsieur au carnet rouge ? C'est l'inspecteur du Guide des Neiges. Un vieil ami de Steve. |
| 1526 | L'inspecteur : Steve m'a confié une page de son journal. « Pour celui qui rouvrira ma station. » |
| 1536 | Deux flocons ! L'inspecteur t'a remis une page de Steve, avec quatre couleurs de pistes. Lui ne l'a jamais comprise. |
| 1541 | L'inspecteur : Deux flocons. Steve serait fier. Voici sa page, comme promis. |
| 1548 | Devine le code de la boîte de Steve : des indices vont arriver |
| 1549 | Une boîte de Steve dort « au chaud, sous le poêle ». Elle s'ouvre avec quatre couleurs de pistes. |
| 1552 | La page de Steve : « Ma boîte dort au chaud, sous le poêle. » |
| 1569 | Marcel : Du temps de Steve, les enfants du village apprenaient ici. Une école de ski, ce serait bien. |
| 1577 | Une troisième piste part de la gare du haut du télésiège de Steve. |
| 1579 | Marcel : Une piste qui part de la gare du haut ! Steve en aurait été fier. |
| 1604 | Retrouve la pierre de Steve au-dessus de la gare du haut |
| 1606 | Le flocon de la pierre de Steve t'a mené de pierre en pierre. La dernière branche montre un rocher fendu, plus haut. |
| 1608 | Marcel : Six branches, six pierres… Celle de Steve est là-haut, au-dessus de la gare du haut. |
| 1618 | Dans la fente du rocher, Steve avait caché le troisième morceau de carte. Autour, la neige était fouillée, et des traces de motoneige toutes fraîches repartaient vers l'autre versant. Quelqu'un d'autre cherche. |
| 1620 | Dans la fente du rocher, une boîte en fer de Steve. Dedans : un troisième morceau de carte. |
| 1631 | Steve montait du chocolat chaud à la gare du haut. |
| 1632 | Le bar d'altitude sert le chocolat de Steve, tout en haut du vieux télésiège. |
| 1634 | Marcel : Steve montait un thermos de chocolat à la gare du haut, pour les pisteurs. |
| 1637 | Marcel : Un chocolat à la gare du haut ! Les pisteurs de Steve en auraient pleuré de joie. |
| 1696 | Trois manches, trois victoires ! La station de Steve est plus aimée, plus fréquentée et plus joyeuse. Victor a annoncé qu'il viendrait en personne. |
| 1702 | Marcel : Quelle fête ! Steve aurait dansé. Hum… moi aussi, un peu. |
| 1715 | Victor sort une montre de gousset… la même que sur la photo de Steve ! |
| 1743 | Lina, l'ancienne pilote de dameuse de Steve, est revenue avec sa vieille dameuse, Marmotte. C'est elle qui a damé la dernière piste de Steve, la nuit de la fermeture. |
| 1750 | Lina : C'est moi qui ai damé la dernière piste de Steve. La nuit où il a tout fermé. |
| 1757 | Lina garde un papier de Steve. Elle te le donnera si tu organises la plus grande nuit de la montagne. D'abord : des pistes parfaites. |
| 1760 | Lina : La nuit de la fermeture, Steve m'a donné un papier : « Pour celui qui rallumera les nuits. » |
| 1779 | Lina : Voici le papier de Steve. Il disait qu'il mène « là où la montagne garde son cœur ». |
| 1786 | Remets en état le garage de Steve |
| 1787 | Lina rangeait Marmotte dans un vieux garage, du temps de Steve. |
| 1788 | Dans le garage de Steve, là où Lina rangeait Marmotte, ses dessins sont encore sur le mur. |
| 1812 | Steve n'arrivait jamais à choisir. Alors il a dessiné sa station de plusieurs façons. |
| 1838 | Rouvrir la station de Steve |
| 1839 | Rouvre la piste et le téléski de Steve, accueille tes premiers skieurs |
| 1840 | Grand-père Steve t'a laissé sa station, fermée depuis trente ans. Marcel, le gardien, t'attendait. Rouvre la piste et le téléski de Steve, et accueille tes premiers skieurs. |
| 1841 | La cloche du téléski sonne à nouveau. Les skieurs louent leurs skis, et Léa tient le guichet comme sa grand-mère avant elle. Dans le vieux tiroir, une enveloppe de Steve t'attendait. |
| 1845 | Fais revivre la vieille buvette, puis ouvre le carnet de Steve |
| 1846 | Les skieurs ont froid et la file s'allonge. La vieille buvette de Steve pourrait reprendre du service. |
| 1847 | Ta station a gagné sa première étoile. Sous le comptoir de la vieille buvette, une page de Steve parle d'un flocon qui « garde le chemin ». Marcel t'a confié le carnet de plans de Steve : trois façons de dessiner ta station, et sept pages « Plus tard ». Il a l'air d'en savoir plus qu'il ne le dit. |
| 1857 | Les vieux panneaux de Steve |
| 1858 | Restaure les 3 vieux panneaux de piste de Steve |
| 1889 | Steve montait souvent au-dessus de la gare du haut. Il disait que la plus belle vue de la vallée était là-haut. |
| 1892 | Tiens, {player}, un coffre de glace de la remise de Steve. Il est pour toi : voyons ce qu'il cache ! |
| 1901 | Le vieux café de Steve servait le meilleur chocolat de la vallée ! |
| 1915 | There you are, {player}! Step on the pad and Steve's slope opens! |
| 1917 | Steve's old café served the best hot chocolate in the valley! |
| 1919 | Come with me, {player}. I'll show you Steve's station. |
| 1930 | Mille clients ! Steve avait gardé cette page pour ce jour-là. |
| 1931 | Des maisons dans les sapins, des igloos… Steve pensait aux enfants ! |
| 1932 | Tout le monde là-haut ! Steve disait que la vue valait le voyage. |
| 1933 | Holà ! Une vraie rue de village, comme Steve la dessinait. |
| 1934 | Une place pour se retrouver ! Steve aimait tant voir les gens ensemble. |
| 1935 | Ta station la nuit, toute en lumières… Steve en rêvait. |
| 1941 | La cabane de Steve ! Personne ne repartira sans skis. |
| 1943 | Brr ! La vieille buvette de Steve servait le meilleur chocolat de la vallée. |
| 1945 | Le drapeau de Steve flotte de nouveau… Hum. Un flocon dans l'œil. |
| 1946 | La vieille dameuse de Steve ronronne encore ! Elle va lisser ta piste. |
| 1953 | Les vieux panneaux de Steve traînent encore quelque part sous la neige… |
| 1955 | Le vieux télésiège de Steve ? Il dort. On le réveillera un jour. |
| 1956 | Le carnet de Steve ? Dix façons de dessiner une station. Il n'a jamais su choisir ! |
| 1957 | Tout là-haut, sous la neige, il y a le refuge de Steve. Il y montait les nuits de tempête. |
| 1963 | Les vieux sièges empilés, en bas du télésiège de Steve… Il aimait s'y asseoir. |
| 1965 | Steve montait souvent au-dessus de la gare du haut. Il disait que la plus belle vue de la vallée était là-haut. |
| 1971 | Trouvaille de Steve ! |
| 1975 | Trouvailles de Steve : 1 chance sur 2 de contenir de l'argent ; jamais deux missions de suite sans argent. |
| 1992 | Elle était calée au pied de la pierre de Steve. |
| 1998 | Elle était au fond de la boîte de Steve, sous la demi-page. |
| 2010 | Elle était cachée au milieu des lettres de Darmont. Steve, lui, l'avait écrite à la main. |
| 2031 | L'écusson cousu de la station de Steve |
| 2034 | Le sifflet de chef de piste de Steve |
| 2036 | Les moufles rouges de Steve, reprisées au fil blanc |
| 2309 | Bois le chocolat de Steve |
| 2338 | Drink Steve's hot chocolate |
| 2370 | Vieille buvette de Steve |
| 2371 | Clôture de Steve |
| 2372 | Vieux télésiège de Steve |
| 2376 | Portique de Steve |
| 2392 | Dégager la clôture de Steve ? C'est gratuit, mais elle ne reviendra pas. |
| 2395 | Retirer le portique de Steve ? Ta station portera ton nom. |
| 2403 | La clôture de Steve sera dégagée |
| 2408 | Le portique de Steve sera retiré |
| 2409 | Un vestige de Steve sera dégagé |
| 2415 | Ce vestige de Steve ne se dégage pas. |
| 2516 | Steve a rangé {n} décorations (remboursées) |
| 2536 | Carnet de Steve |
| 2576 | Le carnet de Steve est à toi ! |
| 2698 | Garage de Steve |
| 2704 | Carnet de Steve |
| 2825 | Héritage de Steve |
| 2827 | Skis de Steve |
| 2829 | Chien de Steve |
| 2830 | Cabine-œuf de Steve |
| 2859 | serrer le dernier boulon du téléski de Steve |
| 2869 | tighten the last bolt of Steve's T-bar |
| 2973 | « Tout acheter » s'ouvre avec le carnet de Steve. |
| 2993 | Téléski de Steve |
| 2994 | Guichet de Steve |
| 2996 | Buvette de Steve |
| 2998 | Télésiège de Steve |
| 3046 | Savoir-faire de Steve |
| 3149 | le vieux car rouge de Steve et la cloche du guichet |
| 3158 | les plans de Steve affichés |
| 3179 | le carnet de Steve sur le comptoir |
| 3181 | un serveur de Steve avec son plateau |
| 3237 | Le car de Steve est en route : arrivée dans {seconds} s ! |
| 3252 | Le car de Steve est déjà en route. |
| 3261 | Le car de Steve arrive : {count} skieurs ! |
| 3265 | Car de Steve |
| 3293 | Le car de Steve |
| 3307 | Plans de Steve |
| 3312 | Gare chauffée de Steve |
| 3331 | Recettes de Steve |
| 3358 | Uniformes de Steve |
| 3404 | Vitrine de Steve |
| 3450 | Steve a rangé {count} décorations (remboursées) |
| 3513 | Le replat de Steve : ton grand chalet peut naître ici. |
| 3611 | Trouve d'abord le replat de Steve. |
| 4095 | Steve : « Tiens, un chocolat chaud ! Ça donne des jambes. » Vitesse ×2 pendant 5 minutes. |
| 4126 | Pas encore : répare d'abord le télésiège de Steve. |
| 4397 | Construire s'ouvre avec le carnet de Steve : achète d'abord les boutons au sol. |
| 4666 | Lanterne de Steve |
| 4741 | Pin's du télésiège de Steve |
| 5094 | couronne de Steve |
| 5207 | le carnet de Steve |
| 5393 | Nouveau plan de Steve : {plan} |
| 5396 | Nouveau plan de Steve |
| 5408 | Le Pré de Steve |
| 5408 | Le Pré de Steve s'éveille : +{pct} % de visiteurs ! |
| 5418 | Skis de Steve |
| 5426 | Steve's skis |
| 5486 | Répare le téléski de Steve |
| 5492 | Repair Steve's T-bar |
| 5557 | La lettre de Steve |
| 5623 | Steve's letter |
| 5743 | Steve |
| 5751 | Steve |
| 5860 | Carnet de Steve : « Un joli guichet rend les skieurs généreux. » Décore l'accueil ! |
| 5865 | Carnet de Steve : « Piste bien damée, skieurs ravis. » Pense à la dameuse ! |
| 5870 | Steve a laissé des souvenirs près du départ. Approche-toi de ce qui semble étrange… |
| 5943 | Steve left some memories near the start. Take a look at anything strange… |
| 6394 | Ta Fête ×2 t'attend : elle démarrera quand tu ouvriras le carnet de Steve. |
| 6400 | Your Party ×2 is waiting: it starts when you open Steve's notebook. |
| 6563 | Même Steve ne tenait pas la station tout seul ! |
| 6568 | Even Steve didn't run the station all alone! |

### src/server/Services/CompanionService.luau (1)

| Ligne | Texte |
|---|---|
| 62 | Companion <Ptarmigan\|Ermine\|Marmot\|Owl\|Fox\|EmberChamois\|AuroraWolf\|SledDog\|SteveDog\|off> [cible]  (Studio : compagnon montré) |

### src/server/Services/DailyGiftService.luau (2)

| Ligne | Texte |
|---|---|
| 203 | [DailyGift] {player.UserId} : héritage de Steve rattrapé : {table.concat(retro, ", ")} |
| 587 | Daily(joueur?) : état du cadeau du jour, prochain coffre de glace, héritage de Steve, anomalies d'ouverture |

### src/server/Services/DebugService.luau (2)

| Ligne | Texte |
|---|---|
| 553 | Chocolate <now\|reset> [cible]  (chocolat d'Émile : Vitesse x2 de 5 min) |
| 569 | Skis [on = true] [cible]  (don de debug des skis d'Émile, en mémoire ; rejoue la scène) |

### src/server/Services/HeritageCinematic.luau (2)

| Ligne | Texte |
|---|---|
| 168 | [HeritageCinematic] téléski de Steve non restauré avant la cinématique pour {player.UserId} : {why} |
| 260 | [HeritageCinematic] {player.UserId} serre le dernier boulon : téléski de Steve restauré |

### src/server/Services/LiftService.luau (1)

| Ligne | Texte |
|---|---|
| 755 | [Lift] téléski de Steve non restauré pour {player.Name} : {reason} (essai {attempt}) |

### src/server/Services/PadService.luau (1)

| Ligne | Texte |
|---|---|
| 831 | [Pad] {player.UserId} ouvre le carnet d'Émile : construction par emplacements (DEC-048) |

### src/server/Services/SummitService.luau (1)

| Ligne | Texte |
|---|---|
| 776 | [Summit] {player.UserId} découvre le replat d'Émile (vallée {session.index}) |

### src/server/Services/TreehouseService.luau (1)

| Ligne | Texte |
|---|---|
| 264 | [Treehouse] {player.UserId} : chocolat d'Émile (Vitesse x2, {seconds} s, jour {today}) |

### src/shared/Config/Companions.luau (1)

| Ligne | Texte |
|---|---|
| 128 | [Config.Companions] chien de Steve {rarity} -> modèle inconnu {key} |

### src/shared/Config/EconomyProgression.luau (1)

| Ligne | Texte |
|---|---|
| 1816 | [Config.EconomyProgression] car d'Émile |

### src/shared/Config/EconomyRenown.luau (4)

| Ligne | Texte |
|---|---|
| 75 | Vestiges de Steve |
| 969 | Sculpture de glace de Steve |
| 1134 | Tour de l'horloge de Steve |
| 1376 | Musée vivant de Steve |

### src/shared/Config/Heritage.luau (4)

| Ligne | Texte |
|---|---|
| 122 | Vieille buvette de Steve |
| 136 | Clôture de Steve |
| 154 | Portique de Steve |
| 171 | Vieux télésiège de Steve |

### src/shared/Config/HeritageCinematic.luau (4)

| Ligne | Texte |
|---|---|
| 481 | La station de Steve |
| 482 | Steve au boulon |
| 515 | Il y a 30 ans, Steve faisait vivre cette station. |
| 516 | Thirty years ago, Steve kept this resort alive. |

### src/shared/Config/StartKit.luau (1)

| Ligne | Texte |
|---|---|
| 85 | La clé de Steve. |

### src/shared/Config/StationModelPlans/plan_01_Heritage.luau (1)

| Ligne | Texte |
|---|---|
| 88 | Le Pré de Steve |

### src/shared/Config/StationModelPlans/plan_02_BuvetteStreet.luau (1)

| Ligne | Texte |
|---|---|
| 88 | Le Pré de Steve |

### src/shared/Config/StationModelPlans/plan_03_OldStation.luau (1)

| Ligne | Texte |
|---|---|
| 88 | Le Pré de Steve |

### src/shared/Config/StationModelPlans/plan_04_TwoBanks.luau (1)

| Ligne | Texte |
|---|---|
| 88 | Le Pré de Steve |

### src/shared/Config/StationModelPlans/plan_05_FirHamlets.luau (1)

| Ligne | Texte |
|---|---|
| 88 | Le Pré de Steve |

### src/shared/Config/StationModelPlans/plan_06_Perched.luau (1)

| Ligne | Texte |
|---|---|
| 88 | Le Pré de Steve |

### src/shared/Config/StationModelPlans/plan_07_GrandRue.luau (1)

| Ligne | Texte |
|---|---|
| 88 | Le Pré de Steve |

### src/shared/Config/StationModelPlans/plan_08_VillageSquare.luau (1)

| Ligne | Texte |
|---|---|
| 88 | Le Pré de Steve |

### src/shared/Config/StationModelPlans/plan_09_Lights.luau (1)

| Ligne | Texte |
|---|---|
| 88 | Le Pré de Steve |

### src/shared/Config/StationModelPlans/plan_10_WholeValley.luau (1)

| Ligne | Texte |
|---|---|
| 88 | Le Pré de Steve |

### src/shared/Config/SteveLegacy.luau (7)

| Ligne | Texte |
|---|---|
| 164 | [Config.SteveLegacy] identifiant {entry.id} |
| 166 | [Config.SteveLegacy] identifiant en double {entry.id} |
| 169 | [Config.SteveLegacy] objet inconnu {entry.object} |
| 171 | [Config.SteveLegacy] un monument n'a pas de skin de rareté |
| 173 | [Config.SteveLegacy] rareté de {entry.id} |
| 178 | [Config.SteveLegacy] traînée sans skin : {entry.id} |
| 181 | [Config.SteveLegacy] 48 objets au plus (bits sauvegardés) |

### src/shared/Types/Network.luau (6)

| Ligne | Texte |
|---|---|
| 330 | Client -> serveur : réparer un vestige d'Émile de sa vallée (identifiant) |
| 338 | Client -> serveur : dégager un vestige d'Émile de sa vallée (identifiant) |
| 350 | Client -> serveur : dernier boulon du téléski de Steve serré (intention sans argument) |
| 357 | Serveur -> client : mission ouverte ou réussie, trouvaille d'Émile (Types/Story.StoryEvent) |
| 588 | Serveur -> client : skis d'Émile donnés en jeu (scène du chapitre 2), affichage seulement |
| 767 | Client -> serveur : choisir le skin Héritage de Steve porté |

## 2. Noms internes : ne pas changer

- `src/client/Cinematic/HeritageScene.luau` : lignes 992, 1124
- `src/client/Cinematic/Props.luau` : lignes 58
- `src/client/Controllers/StartKitController.luau` : lignes 1048
- `src/client/UI/DailyGift.luau` : lignes 140, 140, 142, 143, 144
- `src/client/UI/DailyGiftRules.luau` : lignes 26, 27, 28, 29
- `src/client/UI/Strings.luau` : lignes 2828, 5934, 5939
- `src/server/Services/LegacyService.luau` : lignes 26, 78, 84, 87, 131
- `src/shared/Config/Cinematics.luau` : lignes 294
- `src/shared/Config/Companions.luau` : lignes 78, 80, 107, 109
- `src/shared/Config/EconomyProgression.luau` : lignes 24, 537, 539, 546, 553, 562, 570, 579, 588, 596, 597, 598, 1861
- `src/shared/Config/StartKit.luau` : lignes 19
- `src/shared/Config/SteveLegacy.luau` : lignes 30, 30, 30, 30, 65, 108, 111, 111, 112, 112, 113, 113, 114, 114, 115, 115, 116, 116, 117, 117, 118, 118, 119, 119, 120, 120, 121, 121, 124, 125, 126, 127, 129, 129, 129, 129, 134, 135, 152, 161, 168, 176, 177, 183
- `src/shared/Utilities/LegacyModels.luau` : lignes 20, 24, 49, 57, 274, 432, 505
- `src/shared/Utilities/LegacyRules.luau` : lignes 9, 13, 24, 62, 178, 189, 242, 272, 287, 315, 325, 326, 327, 328
- `src/shared/Utilities/LegacyTrailFx.luau` : lignes 16, 50, 82
- `src/shared/Utilities/StartKitRules.luau` : lignes 50, 52

## 3. Documents

| Document | Fois |
|---|---|
| docs/narrative/CHAPITRE_01_HERITAGE.md | 99 |
| docs/Decisions.md | 89 |
| docs/NARRATIVE_BIBLE.md | 80 |
| docs/narrative/CINEMATIQUE_OUVERTURE_V2.md | 78 |
| docs/narrative/CINEMATIQUE_HERITAGE.md | 75 |
| docs/reports/import-heritage-steve-2026-12-11.md | 73 |
| docs/TechnicalArchitecture.md | 58 |
| docs/narrative/CARNET_PLANS_EMILE.md | 58 |
| docs/narrative/CHAPITRE_02_PREMIERS_CLIENTS.md | 58 |
| docs/design/CARTE_6_HEURES.md | 57 |
| docs/narrative/CHAPITRE_03_VIEILLE_REMONTEE.md | 45 |
| docs/design/ARBRE_COMPETENCES_XP.md | 44 |
| docs/GDD.md | 42 |
| docs/design/CALENDRIER_CADEAUX.md | 42 |
| docs/narrative/CHAPITRE_04_GUIDE_DES_NEIGES.md | 36 |
| docs/narrative/OBJETS_SECRETS_ET_EASTER_EGGS.md | 36 |
| docs/narrative/CHAPITRE_07_NOUVELLE_VALLEE.md | 33 |
| docs/design/ETUDE_TYCOONS_ROBLOX.md | 31 |
| docs/narrative/CHAPITRE_05_LEGENDE_DU_SOMMET.md | 27 |
| docs/narrative/NOUVEAU_DEBUT_TEXTES.md | 27 |
| docs/design/CONSTRUCTION_ENCADREE.md | 26 |
| docs/reports/import-heritage-cine-2026-12-09.md | 25 |
| docs/ART_BIBLE.md | 24 |
| docs/design/MODELES_STATION.md | 24 |
| docs/design/ARBRE_ATELIER.md | 20 |
| docs/narrative/ETUDE_STEVE_MARCEL.md | 20 |
| docs/ui/MENUS_V2.md | 19 |
| docs/design/CALENDRIER_SEMAINES.md | 18 |
| docs/narrative/CHAPITRES_02_07_RESUME.md | 18 |
| docs/ui/PHASE3_UI_HISTOIRE.md | 18 |
| docs/design/PALIERS_VISUELS.md | 17 |
| docs/narrative/SCENE_CH02_SKIS_D_EMILE.md | 17 |
| docs/reports/point-tuto-scenario-2026-12-09.md | 17 |
| docs/design/GRAND_CHALET.md | 16 |
| docs/narrative/CHAPITRE_06_RIVAL.md | 16 |
| docs/narrative/MOT_DE_FIN_STEVE.md | 16 |
| docs/ui/CONSTRUIRE_MODELES.md | 15 |
| docs/ui/REFONTE_UI.md | 15 |
| docs/design/DEROULE_15_MIN_2026-12-10.md | 14 |
| docs/design/PROFILS_JOUEURS_30MIN.md | 13 |
| docs/Audit_2026-12-06.md | 12 |
| docs/design/ACCUEIL_10_MIN.md | 12 |
| docs/narrative/CINEMATIQUES_VILLAGE.md | 11 |
| docs/reports/import-debut-souvenir-2026-12-09.md | 11 |
| docs/design/COLLECTION_LANCEMENT.md | 10 |
| docs/design/ECONOMIE_BOUTIQUE_V2.md | 10 |
| docs/design/VILLAGE.md | 10 |
| docs/narrative/QUETES_V2.md | 10 |
| docs/ui/PRISE_EN_MAIN_ULTRA.md | 10 |
| docs/narrative/CLIENTS_VIP_V2.md | 9 |
| docs/reports/audit-revenir-acheter-2026-12-11.md | 9 |
| docs/reports/import-icons-barre-objets-2026-12-09.md | 9 |
| docs/design/PLAN_BOUTIQUE.md | 8 |
| docs/reports/point-techniques-debut-2026-12-09.md | 8 |
| docs/reports/point-tuto-ftue-2026-12-09.md | 8 |
| docs/design/ARGENT_QUI_ACCELERE.md | 7 |
| docs/design/CONTENU_V1.md | 7 |
| docs/narrative/NOMS_COFFRES_PROPOSITIONS.md | 7 |
| docs/reports/import-kit-story-2026-12-09.md | 7 |
| docs/reports/plan-personnages-r15-2026-12-10.md | 7 |
| docs/reports/point-art-planches-39-55-2026-12-07.md | 7 |
| docs/design/COFFRES_V7.md | 6 |
| docs/design/TEXTES_5_PREMIERES_MINUTES_2026-12-15.md | 6 |
| docs/narrative/RELECTURE_ANGLAIS_DEBUT.md | 6 |
| docs/reports/art-inventaire-planches-2026-12-09.md | 6 |
| docs/reports/import-plans-station-2026-12-09.md | 6 |
| docs/design/PRIX_REALISTES.md | 5 |
| docs/design/REEQUILIBRAGE_AMELIORATIONS.md | 5 |
| docs/design/STORY_CH2_7_INTEGRATION.md | 5 |
| docs/reports/cinematique-blender-essai-2026-12-09.md | 5 |
| docs/reports/import-arbre-lot2-2026-12-09.md | 5 |
| docs/reports/import-chalet-arbre-2026-12-11.md | 5 |
| docs/reports/vitrine-propositions-2026-12-10.md | 5 |
| docs/ui/STYLE_CARNET_EMILE.md | 5 |
| docs/PLAN_ULTRA.md | 4 |
| docs/design/ACHATS_SATISFAISANTS.md | 4 |
| docs/design/COLLECTION_V8_PROPOSITION.md | 4 |
| docs/design/PHASE4_ALPHA_SPEC.md | 4 |
| docs/narrative/BIBLE_COURTE_MARCEL.md | 4 |
| docs/reports/art-collection-v6-audit-2026-12-09.md | 4 |
| docs/reports/import-textures-rarete-2026-12-11.md | 4 |
| docs/reports/perf-chargement-fable-2026-12-11.md | 4 |
| docs/reports/point-cinematique-heritage-2026-12-09.md | 4 |
| docs/reports/qa-plan-refonte-2026-12-07.md | 4 |
| docs/ui/PARCOURS_5_PROFILS_15MIN.md | 4 |
| docs/ui/SOUS_TITRES_ET_INVITES.md | 4 |
| docs/design/CARTE_15_MIN_NOUVEAUTES.md | 3 |
| docs/design/PASS_SAISON.md | 3 |
| docs/design/SORTIE_ALLEGEE.md | 3 |
| docs/gemini/PROMPT_COFFRES_LANCEMENT.md | 3 |
| docs/reports/anim-r15-pipeline-2026-12-10.md | 3 |
| docs/reports/import-animations-r15-2026-12-10.md | 3 |
| docs/reports/import-arbre-lot1-2026-12-09.md | 3 |
| docs/reports/import-debut-secrets-2026-12-09.md | 3 |
| docs/reports/import-v1-treehouse-2026-12-08.md | 3 |
| docs/reports/inventaire-objets-2026-12-11.md | 3 |
| docs/reports/plan-haut-grand-chalet-2026-12-10.md | 3 |
| docs/reports/plan-vestiges-emile-2026-12-06.md | 3 |
| docs/reports/qa-arbre-v2-lot1-2026-12-09.md | 3 |
| docs/reports/qa-courbe-b-2026-12-09.md | 3 |
| docs/ui/DEMARRAGE.md | 3 |
| docs/ui/LANCEMENT_BOUTIQUE_QUETES.md | 3 |
| docs/ui/PLAN_AIDES_JOUEUR_BLOQUE.md | 3 |
| docs/ui/SONS_BIBLE.md | 3 |
| docs/design/CHIFFRAGE_NOUVEAU_DEBUT.md | 2 |
| docs/design/DAMEUSE_AMELIORABLE.md | 2 |
| docs/reports/import-catalog-commun-2026-12-09.md | 2 |
| docs/reports/import-collection-lot3-2026-12-09.md | 2 |
| docs/reports/import-icons-hud-2026-12-09.md | 2 |
| docs/reports/import-kit-interior-c-2026-12-09.md | 2 |
| docs/reports/import-menus-v2-images-2026-12-09.md | 2 |
| docs/reports/import-quarter-houses-2026-12-09.md | 2 |
| docs/reports/import-skis-emile-2026-12-09.md | 2 |
| docs/reports/import-station-embellir-station-2026-12-08.md | 2 |
| docs/reports/import-v1-beginner-2026-12-08.md | 2 |
| docs/reports/plan-village-agrandi-2026-12-10.md | 2 |
| docs/reports/point-passation-contenu-v1-2026-12-08.md | 2 |
| docs/reports/point-style-cinematique-2026-12-07.md | 2 |
| docs/reports/point-test-createur-2026-12-07.md | 2 |
| docs/reports/qa-2026-12-12-ajouts-11-12.md | 2 |
| docs/reports/qa-arbre-v2-lot1-correctifs-2026-12-09.md | 2 |
| docs/reports/qa-jalon-coffres-plans-preparation-2026-12-09.md | 2 |
| docs/reports/qa-pret-lancement-2026-12-10.md | 2 |
| docs/ui/HUD.md | 2 |
| docs/ETAT_2026-12-15.md | 1 |
| docs/design/NOUVEAU_DEBUT_ECONOMIE.md | 1 |
| docs/design/NOUVEAU_DEBUT_PLAN_PRECIS.md | 1 |
| docs/design/VILLAGE_NIVEAUX.md | 1 |
| docs/gemini/PLAN_INTEGRATION_V2.md | 1 |
| docs/reports/art-catalogue-cosmetiques-2026-12-09.md | 1 |
| docs/reports/import-catalog-rare-2026-12-09.md | 1 |
| docs/reports/import-collection-lot1-2026-12-09.md | 1 |
| docs/reports/import-debut-cle-marcel-2026-12-18.md | 1 |
| docs/reports/import-debut-oiseau-2026-12-09.md | 1 |
| docs/reports/import-debut-reveil-2026-12-09.md | 1 |
| docs/reports/import-glisse-2026-12-09.md | 1 |
| docs/reports/import-heritage-oldstreetlamp-2026-12-09.md | 1 |
| docs/reports/import-icones-carnet-2026-12-10.md | 1 |
| docs/reports/import-kit-chair-2026-12-09.md | 1 |
| docs/reports/import-kit-interior-2026-12-09.md | 1 |
| docs/reports/import-p5-2026-12-07.md | 1 |
| docs/reports/import-p6-2026-12-07.md | 1 |
| docs/reports/import-p7-2026-12-07.md | 1 |
| docs/reports/point-art-priorites-2026-12-07.md | 1 |
| docs/reports/point-audit-externe-2026-12-09.md | 1 |
| docs/reports/point-plan-refonte-2026-12-07.md | 1 |
| docs/reports/point-ui-phase3-branchee-2026-12-06.md | 1 |
| docs/reports/point-vestiges-emile-2026-12-06.md | 1 |
| docs/reports/qa-accueil-2026-12-09.md | 1 |
| docs/reports/qa-arbre-v2-lot1-correctifs2-2026-12-09.md | 1 |
| docs/reports/qa-argent-accueil-2026-12-09.md | 1 |
| docs/reports/qa-correctifs-test-soir-2026-12-08.md | 1 |
| docs/reports/qa-lots-2026-12-09.md | 1 |
| docs/reports/qa-lots-soir-2026-12-10.md | 1 |
| docs/reports/qa-minuit-2026-12-10.md | 1 |
| docs/reports/qa-multijoueur-2026-12-10.md | 1 |
| docs/reports/qa-relecture-retention-rarityfx-2026-12-11.md | 1 |
| docs/reports/qa-soiree-2026-12-10.md | 1 |
| docs/reports/retours-test-amis-2026-12-12.md | 1 |
| docs/reports/security-collection-v6-2026-12-09.md | 1 |
| docs/reports/security-snowball-snowmobile-2026-12-09.md | 1 |
| docs/reports/security-u0a-2026-12-09.md | 1 |
| docs/ui/AMELIORATIONS_DEVOILEES.md | 1 |
| docs/ui/ARBRE_V2_UI.md | 1 |
| docs/ui/BEAUTE_PALIERS_UI.md | 1 |
| docs/ui/DAMEUSE_UI.md | 1 |
| docs/ui/GAME_FEEL.md | 1 |
| docs/ui/GRAND_CHALET_UI.md | 1 |
| docs/ui/NOUVEAU_DEBUT_FLECHE.md | 1 |
| docs/ui/RARITY_REVEAL.md | 1 |
| docs/ui/STYLE_GUIDE.md | 1 |
| docs/ui/VILLAGE_UI.md | 1 |
| docs/ui/maquettes/ouverture-coffre-bande-2026-12-10.md | 1 |
