# Porte G2 : 5 testeurs, 10 minutes sans aide (protocole)

Propriétaire : qa-engineer · Version 0.2 · 2026-12-07 (mise à jour par le Studio Director à la demande du créateur, à relire par le QA) · Code de référence : branche `prototype-d3`, dernier commit avant le test (le Studio Director le donne)
Cadre : `docs/Audit_2026-12-06.md` (« si 5 testeurs extérieurs ne jouent pas 10 minutes sans aide, on corrige la boucle avant d'ajouter du contenu »), `docs/Decisions.md` DEC-020 et DEC-021, `docs/GDD.md` §4 (session des 10 premières minutes) et §8.
Statut : **non exécuté**. C'est toi (le propriétaire) qui fais passer le test à des proches. Imprime les sections 4 et 5 (une fois par testeur) et la section 7 (une fois).

**Nouveau dans la version 0.2** : le jeu commence par une courte cinématique, puis l'histoire « L'héritage de la montagne » (journal des missions, vestiges de la station d'Émile) ; la dameuse et la location ont leurs nouveaux modèles. Le chronomètre démarre **quand le testeur prend la manette** (cinématique comprise). Le testeur ne reçoit **aucun** raccourci de debug.

**Le but** : savoir si quelqu'un qui n'a jamais vu le jeu comprend tout seul quoi faire, et s'il a envie de continuer. On ne teste pas le testeur : on teste le jeu. Si quelqu'un bloque, c'est le jeu qu'il faut corriger.

---

## 1. Préparation (une fois)

1. [ ] **Choisir 5 testeurs** qui n'ont jamais vu le jeu ni tes captures. Si possible : 2 à la manette PS5, 2 au PC (clavier AZERTY + souris), 1 sur téléphone. Mélanger les âges et les habitudes (au moins 1 personne qui joue peu). Pour un mineur, un adulte responsable est présent et d'accord.
2. [ ] **Ne noter aucun nom** : les testeurs s'appellent T1 à T5. On note seulement l'appareil et une tranche d'âge (moins de 13 ans, 13-17, 18-30, plus de 30).
3. [ ] **Place de test privée MET_Sandbox uniquement**, jamais le vrai jeu. Deux façons de jouer : **(a)** sur ton PC, dans Roblox Studio (Play), avec la manette PS5 branchée au PC, sans rien publier ; **(b)** sur la vraie PS5, le téléphone ou l'application Roblox, seulement quand la place de test est publiée avec la dernière version (le Studio Director le fait avec ton accord et te dit quand c'est prêt). Pour la façon (a), cache la fenêtre Output et la barre de commande pendant que le testeur joue.
4. [ ] **Le testeur joue avec ton compte**, sur ton appareil : la place de test reste privée, rien à partager. (Ouvrir la place aux comptes des testeurs changerait des permissions : à décider avec le Studio Director avant, pas pendant.)
5. [ ] **Sons** : si les sons ne sont pas encore importés (`FeedbackSounds.luau` vide), le test reste possible, mais note-le sur la fiche de synthèse : la sensation de jeu sera moins bonne.
6. [ ] Imprimer 5 grilles (§4) et 1 fiche de synthèse (§6). Prévoir un chronomètre (téléphone) et un stylo.

## 2. Avant CHAQUE testeur (5 minutes)

1. [ ] **Remettre le profil à neuf** : ferme le jeu en ligne s'il est ouvert et attends 1 minute. Dans Studio (place MET_Sandbox) : Play, puis dans la barre de commande (contexte **Server**) : `game.ServerScriptService.MET_Debug:Invoke("ResetProfile")`. Vérifie avec `game.ServerScriptService.MET_Debug:Invoke("Cents")` : il faut lire `18000`. Puis Stop et ferme Studio (le testeur ne doit pas le voir).
2. [ ] Façon (a) : relancer Play dans Studio, passer la main dès que l'image apparaît. Façon (b) : lancer la place de test depuis l'application Roblox (ou la PS5, ou le téléphone) **jusqu'à l'écran de chargement**, puis passer la main. Vérifier que tu es **seul sur le serveur**.
3. [ ] Volume du son réglé à un niveau normal ; manette chargée et vibrations activées sur la console ; téléphone chargé, notifications coupées.
4. [ ] Installer le testeur confortablement. Toi, assis un peu en retrait, pour voir l'écran sans le gêner.

## 3. Ce que tu dis, et ce que tu ne dis pas

**Tu dis seulement, mot pour mot :**
> « C'est un jeu où tu construis une station de ski. Joue comme tu veux pendant 10 minutes. Je ne peux pas t'aider, c'est le jeu qu'on teste, pas toi. Si tu peux, dis à voix haute ce que tu penses et ce que tu cherches. »

**Tu ne dis jamais** (même si c'est dur) :
- quelles touches utiliser, ni « appuie sur… », ni « regarde en bas / en haut de l'écran » ;
- ce qu'il faut construire, dans quel ordre, ni où le poser ;
- ce que veulent dire les bulles, les étoiles, la réputation ou les prix ;
- « c'est normal », « c'est un bug », « ça c'est pas fini » ;
- aucun geste vers l'écran, aucun soupir, aucun « presque ! ».

**Si le testeur te pose une question**, réponds seulement : « Qu'est-ce que tu essaierais ? » ou « Fais comme tu penses. »
**Si le testeur est bloqué plus de 2 minutes** et veut arrêter : tu peux l'aider, mais tu **notes l'heure et l'aide donnée**. À partir de là, ce testeur compte comme « aidé ».
**Si le jeu plante** (déconnexion, écran figé) : note l'heure, relance sans rien expliquer, et continue le chronomètre.

## 4. Grille d'observation (une par testeur)

Testeur : T__ · Appareil : PS5 / PC / téléphone · Âge : ___ · Date : ___ · Sons présents : oui / non

Coche ce que tu vois pendant chaque minute. Écris en quelques mots ce que fait le testeur et ce qu'il dit (ses mots exacts, c'est très précieux).
- **Bloqué** = il ne fait rien d'utile pendant plus de 30 secondes (tourne en rond, ouvre et ferme les menus, demande « je fais quoi ? »).
- **Hésite** = il s'arrête 5 à 30 secondes pour chercher, puis trouve seul.
- **Plaisir** = il sourit, rit, dit « oh ! », « trop bien », regarde ses skieurs avec envie.
- **Souci technique** = avatar coincé dans un objet, objet qui tombe ou disparaît dans la neige, écran figé, message d'erreur.

| Minute | Ce qu'il fait / ce qu'il dit | Bloqué | Hésite | Plaisir | Souci technique |
|---|---|---|---|---|---|
| 0-1 | | [ ] | [ ] | [ ] | [ ] |
| 1-2 | | [ ] | [ ] | [ ] | [ ] |
| 2-3 | | [ ] | [ ] | [ ] | [ ] |
| 3-4 | | [ ] | [ ] | [ ] | [ ] |
| 4-5 | | [ ] | [ ] | [ ] | [ ] |
| 5-6 | | [ ] | [ ] | [ ] | [ ] |
| 6-7 | | [ ] | [ ] | [ ] | [ ] |
| 7-8 | | [ ] | [ ] | [ ] | [ ] |
| 8-9 | | [ ] | [ ] | [ ] | [ ] |
| 9-10 | | [ ] | [ ] | [ ] | [ ] |

**Moments clés** : écris l'heure du chronomètre (ou « — » si ça n'arrive pas).

| Moment | Heure | Repère (GDD §4) |
|---|---|---|
| Cinématique finie ou passée | | — |
| Ouvre le journal des missions (croix gauche) | | — |
| Agit sur un vestige d'Émile (Carré) | | — |
| Ouvre le menu de construction pour la première fois | | — |
| Piste achetée | | 0:50 |
| Station ouverte (téléski posé) | | 1:30 |
| Location construite | | 4:36 |
| Café construit | | 8:24 |
| Première étoile | | 9:49 |
| Amélioration du téléski | | 11:18 (souvent après 10 min) |

**Bilan du testeur** :
- Aide donnée : non / oui (à __:__, laquelle : ___)
- A arrêté avant 10 min : non / oui (à __:__, pourquoi : ___)
- Plus long blocage : ___ secondes, à __:__, sur : ___
- Nombre de minutes avec « Plaisir » : ___ / 10
- Souci technique : aucun / lequel, à quelle heure : ___

## 5. Questions après la partie (5 au plus, dans cet ordre)

Pose-les simplement, sans les expliquer. Écris la réponse avec ses mots.
1. « Raconte-moi en une phrase ce qu'il fallait faire dans ce jeu. »
2. « À quel moment tu ne savais plus quoi faire ? »
3. « Quel moment t'a fait le plus plaisir ? » (si l'histoire n'est pas citée, ne la cite pas)
4. « De 1 à 5, tu as envie de continuer à jouer ? » (1 = pas du tout, 5 = oui, tout de suite)
5. « Qu'est-ce que tu changerais en premier ? »

## 6. Critères de réussite (proposés par le QA, à valider par toi avant le premier testeur)

**Règle de la porte (audit)** : la porte G2 est franchie si **les 5 testeurs jouent les 10 minutes sans aucune aide et sans abandonner**. Un seul testeur aidé ou qui abandonne = porte **non franchie** : on corrige la boucle, puis on refait passer **de nouveaux** testeurs.

**Signaux à surveiller** (ils ne bloquent pas la porte seuls, mais 2 signaux rouges ou plus = on corrige avant d'ajouter du contenu) :

| Signal | Vert | Rouge |
|---|---|---|
| Station ouverte en moins de 3 min | 4 ou 5 testeurs | 3 ou moins |
| Location construite avant 6 min | 4 ou 5 testeurs | 3 ou moins |
| Piste + téléski + location + café en 10 min (GDD critère 14) | 3 testeurs ou plus | 2 ou moins |
| Plus long blocage | moins de 60 s pour 4 testeurs ou plus | 60 s ou plus chez 2 testeurs ou plus |
| Question 1 : explique le but (construire, attirer des skieurs, gagner de l'argent) | 4 ou 5 testeurs | 3 ou moins |
| Question 4 : envie de continuer à 4 ou 5 | 3 testeurs ou plus | 2 ou moins |
| Minutes avec « Plaisir » | au moins 3 sur 10, en moyenne | moins de 2 en moyenne |
| Souci technique (avatar coincé, objet qui tombe ou traverse la neige) | aucun | un seul suffit : bug à corriger (critère 19) |

## 7. Fiche de synthèse (à remplir après le 5e testeur, puis à donner au Studio Director)

Version testée (commit ou date de publication) : ___ · Sons présents : oui / non · Dates des tests : ___

| | T1 | T2 | T3 | T4 | T5 |
|---|---|---|---|---|---|
| Appareil | | | | | |
| Tranche d'âge | | | | | |
| 10 min sans aide (oui / non) | | | | | |
| Abandon (heure ou —) | | | | | |
| Station ouverte à | | | | | |
| Location à | | | | | |
| Café à | | | | | |
| 1re étoile à | | | | | |
| Plus long blocage (s) et où | | | | | |
| Minutes « Plaisir » / 10 | | | | | |
| Envie de continuer (1-5) | | | | | |
| Souci technique | | | | | |

**Résultat** : porte G2 [ ] franchie · [ ] non franchie (raison : ___)
Signaux rouges : ___ sur 8

**Les 3 endroits où les testeurs ont le plus bloqué** (avec leurs mots) :
1.
2.
3.

**Les 3 meilleurs moments cités** :
1.
2.
3.

**Ce que les testeurs changeraient en premier** (réponses à la question 5, regroupées) :

**Remarque libre du propriétaire** :
