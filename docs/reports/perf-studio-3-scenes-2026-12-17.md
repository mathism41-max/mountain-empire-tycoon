# Perfs dans Studio, 3 scènes du budget (17/12/2026, soir)

Statut : **exécuté localement** dans Studio (place MET_Sandbox). Ce n'est pas une mesure PS5 ni téléphone.

## Conditions
- Code : commit local `e770053f`. Interrupteur HandsOnStart **éteint** (ancien début) pour les 3 scènes.
- Profils d'essai neufs, store `_DEV` (trial_126). Le vrai profil de Mathis n'a pas été touché.
- Les 4 maquettes du soir étaient rangées dans ServerStorage (hors du Workspace).
- **Limite 1** : Play simple (serveur et joueur dans le même Studio). Les outils MCP ne lancent pas le mode « serveur + 1 joueur ». La mémoire totale compte donc Studio + serveur + client.
- **Limite 2** : les images restent bloquées vers 24 par seconde (41,7 ms, écart très faible) dans les 3 scènes. Ça ressemble au bridage de Studio quand sa fenêtre n'est pas au premier plan, pas à une limite du jeu. Ce temps d'image n'est pas exploitable.
- **Limite 3** : triangles et appels de dessin ne se lisent pas par script. À relever à la main (Affichage, Stats, Rendu, ou Ctrl+Maj+F2).
- Mesure : 20 s pour A et B, 12 s pour C (pas 60 s : limite de durée d'un appel). Script de mesure en lecture seule (RenderStepped, Stats, comptage).

## Résultats

| | A. Arrivée, profil neuf | B. Fin de partie, vue du haut | C. Ouverture de coffre |
|---|---|---|---|
| Images | 24/s, moy. 41,7 ms, pire 45,9 | 23/s, moy. 43,1 ms, pire 64,1 | 24/s, moy. 41,7 ms, pire 45,1 |
| Heartbeat | 0,67 ms | 1,88 ms | 0,94 ms |
| Mémoire totale (Studio entier) | 3 149 Mo | 3 393 Mo | 3 262 Mo |
| LuaHeap (tous les VM) | 962 Mo | 987 Mo | 945 Mo |
| GraphicsTexture | 111 Mo | 118 Mo | 130 Mo |
| BaseParts / Instances (mémoire) | 115 / 145 Mo | 137 / 149 Mo | 138 / 149 Mo |
| InstanceCount (Stats) | 97 336 | 109 329 | 103 283 |
| Pièces (Primitives) | 13 011 | 17 206 | 16 723 |
| Pièces en mouvement | 18 | 544 | 49 |
| Workspace (descendants / BasePart) | 8 996 / 6 284 | 20 867 / 10 479 | 14 823 / 9 996 |
| MET_Map (descendants) | 8 478 | 14 018 | 14 018 |
| StationInstances (vallée 1, serveur) | 421 | **4 690** | 4 690 |

- Réglages lus sur le serveur : StreamingEnabled true, StreamingTargetRadius **3 072**, StreamingMinRadius 64, IntegrityMode PauseOutsideLoadedArea, StreamOutBehavior Opportunistic.
- Scène B préparée par commandes Debug sur le profil d'essai : VillageBuyAll 25, VillageLots 6, VillageLevels 12, RenownOn, Level 30, PadsUntil (arrêté à SecondCounter faute d'argent). La téléportation en haut de piste a été annulée par le jeu : vue prise par la caméra, le personnage restant sur la place.
- Scène C : coffre ouvert par `ChestOpen Alpine` (serveur) puis scène d'ouverture lancée côté client (`MET_DebugArena = "Legendary"`, capture « 1 sur 50 »).

## Ce que ça dit déjà
1. **Station de fin de partie à 4 690 objets, plafond 2 000** (budget). Plus du double, avant même la refonte de la vallée. C'est le chiffre le plus net de la soirée.
2. Pièces en mouvement : 544 en fin de partie, pour un plafond de 60 hors skieurs. Il faut compter ce qui bouge (skieurs, sièges, fumées) avant de conclure.
3. Rayon de chargement 3 072 confirmé.
4. À refaire à la main par Mathis ou dans une session Studio au premier plan : temps d'image réel, triangles, appels de dessin, MicroProfiler (part des scripts).
