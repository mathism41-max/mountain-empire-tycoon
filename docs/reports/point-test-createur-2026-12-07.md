# Phase de test du créateur (2026-12-07) : toi seul, manette PS5, environ 25 minutes

Préparé par le Studio Director. But : vérifier tout ce qui est nouveau avant de faire jouer les 5 proches (`tests/manual/PORTE_G2_TESTEURS.md`).

## Combien de temps dure une session ?

- **Session de référence du prototype : 10 minutes.** C'est la « session type des 10 premières minutes » du GDD (§4) et la durée du test des 5 proches (porte G2 : 10 minutes sans aide).
- **Objectif de l'alpha : une 1re session de 25 minutes au moins** (médiane des testeurs, porte G4 de la spécification de la phase 4).
- **Une journée dans le jeu dure 20 minutes** : 15 minutes de jour, puis 5 minutes de nuit (cycle de l'alpha, `Config/EconomyAlpha`).
- Ce test-ci dure environ 25 minutes, parce que tu vérifies plus de choses qu'un nouveau joueur.

## Comment lancer le test (sur ton PC, sans rien publier)

1. Branche la manette PS5 au PC (câble USB ou Bluetooth). Roblox Studio la reconnaît comme manette.
2. Ouvre Roblox Studio, puis la place **MET_Sandbox**. Le code est déjà dans la place : tu n'as pas besoin de Rojo.
3. **Profil neuf** : appuie sur Play (F5). Dans la barre de commande en bas (onglet « Server » au-dessus de la barre), colle :
   `game.ServerScriptService.MET_Debug:Invoke("ResetProfile")`
   puis Stop, puis Play de nouveau. Tu repars de zéro avec 180 €.
4. Clique une fois dans la vue du jeu, puis pose la souris : tout se fait à la manette.
5. Garde la fenêtre **Output** (Affichage → Output) ouverte sur le côté : elle montre les erreurs en rouge.

Jouer sur la vraie PS5 demande de **publier** la place de test sur Roblox et d'activer les consoles. Je ne le fais qu'avec ton accord (voir la question dans le fil).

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
12. [ ] Construire le garage : la nouvelle dameuse rouge est garée dedans, sans traverser le toit ni les murs.
13. [ ] Changer ses couleurs : carrosserie, toit et lame.
14. [ ] Carré près du garage, puis conduire (R2, stick gauche) : elle avance, tourne, et la piste se lisse derrière elle. Rond pour descendre.

### E. Le domaine agrandi, lot 2 (17 à 25 min)
Le 2e lot demande l'objectif « 100 skieurs ». Pour ne pas attendre, colle dans la barre de commande (Server) :
`game.ServerScriptService.MET_Debug:Invoke("CompleteObjective", "Welcome100Skiers")`
15. [ ] Tracer une **2e piste** (d'une autre couleur si possible) : elle est acceptée et des skieurs la prennent.
16. [ ] Le **télésiège** apparaît dans le menu de construction (seulement si l'interface est prête : je te le dirai) ; il se pose dans le couloir à gauche du téléski, avec des sièges de 4.
17. [ ] Le panneau de la station (Croix haut) montre le prix du forfait et le nombre de remontées.
18. [ ] Avec beaucoup de skieurs, le jeu reste fluide (pas de saccades).

### F. Fin
19. [ ] Stop, puis Play : ta station est toujours là (sauvegarde).
20. [ ] Avant de fermer : refais `ResetProfile` (étape 3), pour que les proches partent de zéro.

## Ce qu'il faut me renvoyer

1. Les 20 lignes avec OK, Bof ou Bug, et tes mots (même courts).
2. Une capture d'écran de chaque Bug (touche Impr. écran, ou l'outil Capture de Windows).
3. Les **lignes rouges** de la fenêtre Output, s'il y en a (copier-coller).
4. Tes 3 moments préférés et les 3 moments les plus pénibles.
5. Une note de 1 à 10 : « est-ce que j'ai envie de continuer ? »

Ensuite, on fait passer les 5 proches avec `tests/manual/PORTE_G2_TESTEURS.md`.
