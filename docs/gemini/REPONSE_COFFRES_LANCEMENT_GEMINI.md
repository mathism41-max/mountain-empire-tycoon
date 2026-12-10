# Réponse de Gemini « coffres du lancement » (2026-12-10, collée par le créateur)

Recopie des parties utiles (textes, mises en scène, tests). La partie 1 de Gemini (règles de Roblox, toute « non vérifié ») est remplacée par la vérification du Studio : `docs/gemini/RELECTURE_COFFRES_LANCEMENT.md` §1. Lire cette relecture avant d'utiliser ce fichier.

## Partie 2 : textes (FR | EN), à retoucher selon la relecture §2
| clé | FR | EN |
|---|---|---|
| ui_odds_title | Contenu et chances du coffre | Crate contents and odds |
| ui_odds_intro | Voici tes chances exactes / avant d'ouvrir ce coffre. | Here are your exact odds / before you open this crate. |
| ui_odds_row | {rareté} : {chance} % | {rarity}: {chance}% |
| ui_odds_limited_note | Les objets Limités sont rares. / Chacun porte un numéro unique. | Limited items are very rare. / Each one has a unique number. |
| ui_pity_info | Pas de chance depuis un moment ? / Après plusieurs essais, une / trouvaille majeure est garantie. | Unlucky for a while? / After enough opens, a major / discovery is guaranteed. |
| ui_duplicates_shards | Tu as déjà cet objet ? / Il se transforme en éclats. / Échange-les contre l'objet / de ton choix dans l'atelier. | Already own this item? / It turns into bright shards. / Trade them for any item / you want in the workshop. |
| ui_limited_serial | Incroyable trouvaille ! / Tu as le n° {numéro} ! | Incredible discovery! / You got #{number}! |
| ui_restricted_region | Ici, les coffres se gagnent / avec les quêtes et les cadeaux. | Here, crates are earned / through quests and daily gifts. |
| crate_pine_desc | Un vieux coffre en bois de pin. / Idéal pour débuter et décorer / les abords de la station. | A sturdy pinewood crate. / Great for starting out and / decorating the base slopes. |
| crate_alpine_desc | Récupéré près des hautes pistes. / Renferme des décors alpins / et quelques gadgets malins. | Found near the upper trails. / Holds crisp alpine decor / and handy mountain gadgets. |
| crate_summit_desc | Gardé tout en haut des crêtes. / Offre de meilleures chances / pour les pièces les plus rares. | Kept high on the icy ridges. / Offers stronger odds for / the rarest mountain pieces. |
| crate_aurora_desc | Forgé sous les lueurs polaires. / Notre meilleur coffre pour / viser les trésors d'exception. | Forged beneath polar lights. / Our finest crate for chasing / extraordinary treasures. |
| btn_open_crate | Ouvrir le coffre | Open crate |
| btn_view_odds | Voir les chances | View odds |
| btn_skip_anim | Passer | Skip |

## Partie 3 : mises en scène par rareté (3 s au plus, Passer dès la 1re image, pas de flash, variante « Réduire les mouvements »)
| Rareté | Durée | Ce qu'on voit | Ce qu'on entend | Réduire les mouvements |
|---|---|---|---|---|
| Commun | 1,0 s | Couvercle qui s'entrouvre (Tween), lueur verte douce (PointLight), quelques aiguilles de pin et flocons qui montent lentement, objet sur un petit socle givré | Déclic de loquet en bois, tintement de clochette de chalet | Couvercle en fondu, lumière qui monte, objet sans mouvement vertical |
| Rare | 1,4 s | Givre bleu qui court sur les ferrures (Beam), brume glacée au sol, cristaux en spirale lente, caméra qui avance un peu (FOV 70 → 66) | Craquement de glace, accord cristallin de deux notes montantes | Caméra fixe, lueur et cristaux fixes en fondu |
| Épique | 1,8 s | Jointures violettes (PointLight + Beam), deux rubans d'énergie qui s'enroulent calmement, étincelles en apesanteur | Souffle d'air froid, carillon grave de trois notes | Pas de rotation : halo uniforme qui s'intensifie |
| Légendaire | 2,2 s | Coffre qui s'élève un peu, rayons de soleil dorés dans la brume, paillettes d'or, couronne de lumière (SpotLight) | Corne alpine lointaine, accord de cordes | Coffre au sol, rayons en fondu sur 1,2 s |
| Mythique | 2,6 s | Cercle de neige fondue rouge braise (Decal + PointLight), braises lentes vers le ciel (Drag élevé), pilier de lumière rubis, objet qui descend dans un halo | Grondement de neige tassée, gong de montagne, chœur chaud | Caméra fixe, cercle et pilier en fondu, pas de braises rapides |
| Divine | 3,0 s | Aurore boréale dorée et irisée au-dessus du coffre (Beams en ColorSequence), pluie lente d'étoiles dorées, lumière de l'or au pastel | Cloches de cristal et harpe alpine, sans saturation | Voiles d'aurore immobiles qui changent lentement de teinte, pas de particules |
| Limitée | 3,0 s | Décor un peu assombri (0,6 s), monolithe d'obsidienne aux reflets vert-violet-bleu, plaque gravée avec le n° {numéro} en relief lumineux, poussière stellaire sombre | Demi-seconde de silence, horlogerie de précision, timbre profond | Pas d'assombrissement brusque, objet et plaque en fondu |

## Partie 4 : 30 scénarios de test (situation → attendu), résumés
1. Voir les chances avant d'ouvrir → les chances de chaque rareté et la note Limited s'affichent.
2. Ouvrir 1 coffre en pin avec assez d'€ → un seul débit, animation, objet dans l'inventaire.
3. 20 coffres de suite → pas de fuite ni de ralentissement PS5/téléphone, 20 résultats sauvegardés.
4. Passer dès le début → écran final aussitôt, interface libre.
5. « Réduire les mouvements » + Divine puis Limitée → aucun mouvement de caméra ni particule brusque.
6. Coupure pendant l'animation → à la reconnexion, l'objet tiré par le serveur est là (ou le coffre est resté non ouvert sans débit).
7. Coupure au clic avant l'envoi → aucun débit fantôme.
8. Pas de haute rareté jusqu'au seuil de pitié → garantie respectée, compteur remis à zéro.
9. Haute rareté juste avant le seuil → compteur remis à zéro, pas de double déclenchement.
10. Doublon Commun/Rare/Épique → conversion en éclats affichée et créditée.
11. Doublon d'un Limited → nouveau numéro distinct, ou conversion prévue ; jamais d'écrasement du 1er numéro (à trancher par l'économie).
12. Échange d'éclats → objet choisi débloqué, éclats débités exactement.
13. Éclats insuffisants → bouton inactif ou message clair du manque.
14. Limited obtenu → n° lisible, gardé dans l'inventaire et une fois posé.
15. Deux serveurs, même Limited au même instant → deux numéros distincts et consécutifs (UpdateAsync).
16. Compte restreint (ArePaidRandomItemsRestricted) → achat en € masqué ou bloqué, message bienveillant.
17. Compte restreint + quête qui donne un coffre → coffre gratuit donné et ouvrable normalement.
18. Compte restreint + pack Pionnier → € crédités, coffres toujours fermés à l'achat.
19. Manette PS5 seule → sélection visible, ordre logique, toutes les actions au pad.
20. Télé à 3 m → textes, pourcentages et numéros lisibles.
21. Petit téléphone → rien ne déborde, boutons séparés.
22. Deux joueurs ouvrent côte à côte → chacun sa propre ouverture, pas de conflit.
23. Quête finie à la seconde du changement de jour → récompense jamais bloquée.
24. Cadeau du jour avec coffre puis reconnexion → coffre sauvegardé, cadeau marqué réclamé.
25. € insuffisants → message calme, aucune fenêtre d'achat Robux intrusive.
26. Appuis répétés sur Ouvrir → un seul coffre ouvert, un seul débit.
27. Changer de langue → tous les intitulés basculent sans troncature.
28. Objet obtenu puis posé ou activé aussitôt → disponible en construction ou inventaire.
29. Son coupé → la rareté se reconnaît à l'image seule.
30. Coffre gratuit de quête hebdomadaire → même fonctionnement qu'un coffre acheté (chances, pitié, éclats).
