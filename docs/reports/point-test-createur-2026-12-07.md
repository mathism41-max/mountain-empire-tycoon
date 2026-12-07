# Phase de test du créateur (2026-12-07) : toi seul, manette PS5, environ 25 minutes

Préparé par le Studio Director. But : vérifier tout ce qui est nouveau avant de faire jouer les 5 proches (`tests/manual/PORTE_G2_TESTEURS.md`).

## Combien de temps dure une session ?

- **Session de référence du prototype : 10 minutes.** C'est la « session type des 10 premières minutes » du GDD (§4) et la durée du test des 5 proches (porte G2 : 10 minutes sans aide).
- **Objectif de l'alpha : une 1re session de 25 minutes au moins** (médiane des testeurs, porte G4 de la spécification de la phase 4).
- **Une journée dans le jeu dure 20 minutes** : 15 minutes de jour, puis 5 minutes de nuit (cycle de l'alpha, `Config/EconomyAlpha`).
- Ce test-ci dure environ 25 minutes, parce que tu vérifies plus de choses qu'un nouveau joueur.

## Comment lancer le test sur la PS5

**Une seule fois** (tu peux le faire tout de suite) : dans Studio, Accueil → Paramètres du jeu → Informations de base → Appareils jouables : coche **Console**, puis Enregistrer.

**À mon signal** (quand le bug d'interface est corrigé) :
1. Dans Studio (place MET_Sandbox) : **Fichier → Publier sur Roblox** (Alt + P). La place reste privée : seul ton compte peut y jouer.
2. **Profil neuf** : toujours dans Studio, appuie sur Play (F5). Dans la barre de commande en bas (contexte « Server »), colle :
   `game.ServerScriptService.MET_Debug:Invoke("ResetProfile")`
   puis Stop. Studio et la place publiée utilisent la même sauvegarde de test : ton profil est à zéro (180 €) aussi sur la PS5.
3. Sur le site Roblox ou dans l'application, ajoute **MET_Sandbox** à tes favoris (si ce n'est pas déjà fait).
4. Sur la PS5 : ouvre Roblox, va dans tes **Favoris**, lance MET_Sandbox, et joue à la manette.

Les commandes de test (barre de commande) ne marchent que dans Studio. Pour la partie E, il y a une étape dans Studio entre deux parties sur la PS5 (expliquée plus bas).

Si tu préfères tester sur ton PC : Play dans Studio, avec la manette branchée en USB ou en Bluetooth. Garde la fenêtre Output ouverte (Affichage → Output) : elle montre les erreurs en rouge.

## Les touches (rappel)

| Action | Manette PS5 |
|---|---|
| Ouvrir ou fermer la construction | Triangle |
| Poser, valider | Croix |
| Annuler | Rond |
| Tourner l'objet | L1 / R1 |
| Choisir un autre objet | Croix directionnelle gauche / droite |
| Améliorer (en construction) | Croix directionnelle haut |
| Changer les couleurs (en construction) | Clic du stick droit (R3) |
| Démolir (en construction) | Carré maintenu |
| Panneau de la station (hors construction) | Croix directionnelle haut |
| Journal des missions | Croix directionnelle gauche |
| Paramètres | Croix directionnelle bas |
| Conduire la dameuse (près du garage) | Carré, puis R2 pour avancer, Rond pour descendre |
| Agir sur un vestige d'Émile | Carré |

## Le parcours (coche et note au fur et à mesure)

Pour chaque ligne : **OK**, **Bof** (ça marche mais c'est gênant) ou **Bug** (ça ne marche pas), avec quelques mots.

### A. Arrivée et histoire (0 à 5 min)
1. [ ] La cinématique d'arrivée se lance, se lit bien, et Croix ou Rond la passe.
2. [ ] Tu comprends ce que tu dois faire en premier (objectif affiché en haut).
3. [ ] Croix gauche ouvre le **journal** : la mission en cours et les objectifs sont lisibles, Rond le ferme.
4. [ ] Devant un vestige d'Émile (vieille gare, buvette, panneaux…), l'invite Carré apparaît, et l'action marche (réparer ou dégager).

### B. La montagne (5 min)
5. [ ] Le terrain est beau et lisible : front de neige, pente de la piste, forêt, vallées voisines.
6. [ ] Aucun endroit où l'avatar reste coincé, tombe dans le vide ou traverse le sol.

### C. Construire la station (5 à 12 min)
7. [ ] Tracer la piste, poser le téléski, ouvrir la station : les skieurs arrivent.
8. [ ] Construire la **location** : c'est la nouvelle petite cabane en bois, avec le mot « Location » sur l'enseigne.
9. [ ] Changer ses couleurs (R3) : seules la porte, les encadrements et les bords du toit changent, les murs restent en bois.
10. [ ] L'améliorer au **niveau 2** (Croix haut) : le chalet en pierre avec le guichet apparaît, avec « Location » sur les deux enseignes.
11. [ ] Construire le café, puis regarder les skieurs quelques secondes : ils vont bien à la location et au café.

### D. La dameuse (12 à 17 min)
12. [ ] Construire le garage (il se débloque à 2 étoiles ; s'il est encore verrouillé, passe à la partie E et reviens-y à la fin) : la nouvelle dameuse rouge est garée dedans, sans traverser le toit ni les murs.
13. [ ] Changer ses couleurs : carrosserie, toit et lame.
14. [ ] Carré près du garage, puis conduire (R2, stick gauche) : elle avance, tourne, et la piste se lisse derrière elle. Rond pour descendre.

### E. Le domaine agrandi, lot 2 (17 à 25 min)
Le 2e lot demande l'objectif « 100 skieurs ». Pour ne pas attendre :
- **Quitte le jeu sur la PS5** et attends 1 minute.
- Dans Studio : Play, puis colle dans la barre de commande (Server) `game.ServerScriptService.MET_Debug:Invoke("CompleteObjective", "Welcome100Skiers")`, puis Stop.
- Relance le jeu sur la PS5 : ta station est là, et l'objectif est réussi.
15. [ ] Tracer une **2e piste** (d'une autre couleur si possible) : elle est acceptée et des skieurs la prennent.
16. [ ] Le **télésiège** apparaît dans le menu de construction (1 200 €) ; il se pose dans le 2e couloir, tout à gauche de la vallée, au bas et en haut de ta 2e piste (trace cette piste près du bord gauche pour que les deux se relient), avec des sièges de 4.
17. [ ] Le panneau de la station (Croix haut) montre le prix du forfait et le nombre de remontées.
18. [ ] Avec beaucoup de skieurs, le jeu reste fluide (pas de saccades).

### F. Fin
19. [ ] Quitte le jeu puis relance-le : ta station est toujours là (sauvegarde).
20. [ ] Avant de fermer : refais le profil neuf (étape 2, dans Studio, après avoir quitté le jeu sur la PS5), pour que les proches partent de zéro.

## Ce qu'il faut me renvoyer

1. Les 20 lignes avec OK, Bof ou Bug, et tes mots (même courts).
2. Une capture d'écran de chaque Bug (touche Impr. écran, ou l'outil Capture de Windows).
3. Si tu as joué sur le PC : les **lignes rouges** de la fenêtre Output, s'il y en a (copier-coller). Sur la PS5, note juste l'heure du problème : je retrouverai les erreurs.
4. Tes 3 moments préférés et les 3 moments les plus pénibles.
5. Une note de 1 à 10 : « est-ce que j'ai envie de continuer ? »

Ensuite, on fait passer les 5 proches avec `tests/manual/PORTE_G2_TESTEURS.md`.
