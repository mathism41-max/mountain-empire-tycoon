# Relecture du travail de Gemini (séries 1 à 4, tâches 1 à 38)

Relu le 08/12/2026 par Claude, sans rien intégrer au jeu ni toucher au dépôt. Sources : les 4 PDF du projet, comparés par recherche ciblée à GDD.md, CONTENU_V1.md, ARBRE_COMPETENCES_XP.md, NARRATIVE_BIBLE.md et ETUDE_TYCOONS_ROBLOX.md.

## En bref

- **Les idées et les tableaux sont bons** : quêtes, VIP, 30 animations, storyboards RP, sons, textes FR/EN, plan de tests PS5. Beaucoup est réutilisable presque tel quel.
- **Le code n'est pas utilisable en l'état, pour une raison simple** : l'export PDF a **coupé chaque bloc de code en bas de page**. CoffreService ne contient que ses types (aucune fonction), QueteService s'arrête au milieu de `tirerTroisQuetes`, TweenUtils s'arrête dans `Pop`, et la plupart des autres modules perdent leur fin (EnvieService, CourseService, BoutiqueJourService, PrestigeService, VisiteService, FauneService, la migration de SauvegardeMigration, CountUp dans TweenUtils corrigé). Il faut redemander le code **en fichiers texte, pas en PDF** (prompt prêt plus bas).
- **L'économie de Gemini n'est pas calée sur la vraie courbe** du jeu (montants trop gros au début, Poudreuse ×3 interdite, argent de départ faux, monnaie en nombres à virgule alors que le jeu compte en centimes entiers).
- **La sauvegarde proposée ne doit pas être branchée** : elle crée une deuxième base de données à côté de celle du jeu, sans verrou de session. Elle risquerait d'effacer ou de dupliquer les progrès des joueurs.
- **L'histoire du chapitre 8 contredit la bible narrative** (voir partie 3).

---

## 1. Verdict par tâche

Légende : **Garder** = utilisable presque tel quel · **Adapter** = bonne base, chiffres ou noms à corriger · **Refaire** = à redemander ou à réécrire.

| # | Tâche | Verdict | Pourquoi |
|---|---|---|---|
| 1 | BOUTIQUE_RARETES (8 raretés, 20 objets, 4 coffres, pity, album) | Adapter | Bonne structure et beaux noms. Mais certains objets n'ont pas de mécanique dans le jeu (parapente, motoneige perso, snowboard, pêche). Prix et récompenses d'album à recaler (album complet = 500 000 €, soit 2 fois le grand chalet). Pity Mythique sur le coffre en Pin (75 × 500 € = 37 500 €) alors que la boutique vend un Mythique 180 000 €. |
| 2 | CoffreService.lua + tests | Refaire | Code coupé : seuls les types sont présents. Les tests sont lisibles et utiles comme cahier des charges. |
| 3 | QUETES (40 + 20) | Adapter | Très bonne liste. Récompenses trop fortes au début (250 € quand les premiers achats coûtent quelques dizaines d'euros). Retirer les quêtes liées à des activités absentes (snowboard, parapente, motoneige perso). |
| 4 | QueteService.lua + tests | Refaire | Code coupé au milieu. Le calcul du lundi UTC est juste, les tests sont bons. |
| 5 | CLIENTS_VIP (15) | Adapter | Excellents personnages et répliques. Renommer « Inspecteur Marcel Sécurité » (Marcel est le gardien de l'histoire). Gains ×2,2 à ×6 à baisser ou à borner avec le reste. Demandes « Fixations » et « Perche » à relier aux vrais bâtiments. |
| 6 | ANIMATIONS_RP_GUICHET | Garder | Storyboard clair (4 temps, 3 vitesses, option pour passer). C'est exactement l'animation RP validée pour le lancement. |
| 7 | ANIMATIONS_SATISFAISANTES (30) | Garder | À rapprocher de la liste des 30 animations déjà validée par Mathis le 08/12 ; ajouter seulement ce qui manque. |
| 8 | TweenUtils.lua | Refaire (court) | La version corrigée de la série 4 est saine sur le principe, mais elle est coupée elle aussi. Attention : `Pop` impose `UIScale.Scale = 1` et peut casser une mise à l'échelle déjà faite par l'interface. |
| 9 | COMPAGNONS (12) | Adapter | Bien. À garder pour plus tard (MàJ 5-6), pas pour le lancement. Fusion avec la catégorie « animal » de la boutique déjà décidée par Gemini en série 4 : bonne idée. |
| 10 | CompagnonService.lua | Refaire | Coupé. La partie « suivi physique client » est absente. |
| 11 | BULLES_ENVIES + EnvieService | Adapter | Bonne idée (icônes sans texte). Plusieurs bâtiments demandés n'existent pas (Belvédère, Observatoire, Espace détente, chalet chocolat). Les bulles expirées ne sont jamais nettoyées. |
| 12 | CODES_PROMO + CodeService | Adapter | Code complet et correct. Mais les montants cassent le début de partie (10 000 € dès l'arrivée). Format du profil différent (`boolean` ici, `number` dans SAUVEGARDE). |
| 13 | CLASSEMENTS + ClassementService | Adapter | Lecture mondiale OK, mais l'écriture dans l'OrderedDataStore n'est pas codée, et ce stockage exige des nombres entiers. |
| 14 | COURSES_SKI + CourseService | Adapter | Logique propre. Le jeu V1 a 3 pistes, pas 4 couleurs. Les portes doivent être détectées par le serveur, pas annoncées par le client. |
| 15 | METEO + MeteoService | Adapter | Joli. Retirer la Poudreuse ×3 (la Fête reste ×2, jamais ×3). La Tempête ferme une piste noire qui n'existe pas encore. |
| 16 | EVENEMENTS_SERVEUR (7) | Adapter | Bonne philosophie « sans perdant ». La Grande Fête ×2,5 est interdite (×2 maximum). À garder pour après le lancement. |
| 17 | SONS (60) | Garder | Liste et mots-clés pour la bibliothèque gratuite Roblox, conformes au choix de Mathis (doux et chaleureux). |
| 18 | LANCEMENT | Adapter | Descriptions FR/EN et storyboard du trailer utiles. À corriger : « skis propulsés » et compagnon ne seront pas dans le lancement. Code promo du groupe à recalibrer. |
| 19 | PRINCIPES_MAP | Garder | Les règles de distances (45 studs entre plaques) servent directement la refonte de la map voulue par Mathis. |
| 20 | ANIMATIONS_RP (24) | Garder pour plus tard | 24 storyboards bien faits, pour les mises à jour (seul le guichet est au lancement). |
| 21 | BOUTIQUE_DU_JOUR + service | Adapter | Générateur du jour identique sur tous les serveurs : bonne idée. Code coupé. Prix à recaler. |
| 22 | PRESTIGE + service | Plus tard | Pas prévu avant la MàJ 6. Bonne sécurité (confirmation en 2 étapes, copie de secours). Remettre à 250 € contredit l'argent de départ réel. |
| 23 | PASS_SAISON (50 paliers) | Plus tard | Correct, mais beaucoup d'objets donnés pour des activités absentes. À revoir au moment des événements saisonniers. |
| 24 | VISITES + service | Plus tard | Bonne idée sociale (MàJ 6). Code en partie coupé. |
| 25 | MINI_JEUX (3) | Plus tard | Boules de neige et slalom intéressants ; la pêche ajoute un lac et 20 poissons hors du plan. |
| 26 | EVENEMENTS_SURPRISES (15) | Adapter, plus tard | Très bonnes idées pour « Vie de station » (MàJ 5). |
| 27 | ANIMAUX_SAUVAGES + FauneService | Plus tard | La faille (position envoyée par le client) a été corrigée par Gemini en série 4. |
| 28 | DIALOGUES_PNJ (170) | Adapter | Bonnes répliques courtes. Retirer « Marcel… vérifié les câbles » s'il contredit son rôle ; vérifier le ton avec la bible. Seuls des exemples sont donnés, pas les 170. |
| 29 | GRANDE_MONTAGNE | Refaire (histoire) | Le chapitre 8 inventé (« Caverne de Glace », roue hydraulique, Fête ×3) contredit la bible. Le contenu bâtiments est une bonne base pour la MàJ 3. |
| 30 | SOMMET_IMMENSE + budget technique | Adapter | Le budget PS5 (Streaming, nombre de pièces) est utile. Contenu pour la MàJ 4. |
| 31 | TEXTES_INTERFACE FR/EN | Adapter | Utile. Retirer `NOTIF_POUDREUSE` ×3, vérifier les clés face aux textes déjà dans le jeu. |
| 32 | AUTO_RELECTURE | Garder | Bonne autocritique (plafond des bonus, fuite mémoire, faille faune, profil unique). |
| 33 | ECONOMIE_GLOBALE (plafond ×4) | Adapter | Le principe des familles de bonus et du plafond est excellent. Les chiffres (×3 Poudreuse, 1 170 000 € en 6 h) ne sont pas ceux du jeu. Les envies (+60 %) et les VIP ne sont pas dans le calcul. |
| 34 | SAUVEGARDE (profil v4) | Refaire | Ne pas brancher : 2e base de données, pas de verrou de session, euros à virgule, migration coupée. Garder seulement la liste des champs à ajouter. |
| 35 | RESEAU (28 Remotes + RateLimiter) | Garder / Adapter | RateLimiter complet et correct. La liste des Remotes est une bonne check-list, mais les noms doivent suivre les Remotes existants du jeu. |
| 36 | PLAN_INTEGRATION + FeatureFlags | Adapter | 7 lots bien découpés. FeatureFlags trivial et utile. Le lot 1 doit s'appuyer sur la sauvegarde existante, pas en créer une. |
| 37 | TESTS_QA (PS5) | Garder | Checklist manette et 6 cas pièges très utiles pour nos tests. |
| 38 | PROMPTS_IMAGES (7 planches) | Garder (si besoin) | Prompts propres. Seules les planches 3 (coffres) et 4 (skis) servent au lancement. |

---

## 2. Bugs et risques du code Luau

**Bloquant**
1. **Code coupé par le PDF** dans presque tous les modules (voir « En bref »). Aucun service ne peut être collé tel quel.
2. **Sauvegarde parallèle** (`GetDataStore("MountainEmpireTycoon_Prod_v1")`, clé `Joueur_<UserId>`) : le jeu a déjà sa sauvegarde et un verrou entre serveurs (`SessionRelease`). Deux sauvegardes = progrès perdus ou dupliqués. Pas de `UpdateAsync`, pas de verrou de session, `BindToClose` cité mais pas codé.
3. **Monnaie en nombres à virgule** (`euros: number` avec `+=`). Le jeu compte en **centimes entiers** (ex. `MaxOfflineRefCents`). Mélanger les deux crée des erreurs d'arrondi et casse l'OrderedDataStore (entiers seulement).

**Confiance au client**
4. Courses : le client annonce lui-même chaque porte (`ValiderPorteSlalom`). Avec un simple contrôle de distance, un tricheur peut se téléporter. Mieux : zones de porte détectées côté serveur.
5. Faune : la version de la série 3 acceptait la position envoyée par le client ; **corrigé** en série 4 (lecture du `HumanoidRootPart` côté serveur). Utiliser seulement la version corrigée.
6. Les fonctions de service modifient directement `etat.euros` : il faut qu'elles passent par le service d'argent existant du jeu (une seule porte d'entrée pour l'argent, avec ses journaux et garde-fous).

**Fuites et petits bugs**
7. `EnvieService` : les envies expirées restent dans la table si le client n'est jamais servi (fuite lente).
8. `RateLimiter` : l'état de chaque joueur reste en mémoire si on oublie `NettoyerJoueur` au `PlayerRemoving`. Préférer `os.clock()` ou `time()` de façon cohérente partout (ici c'est bien `os.clock()`).
9. `TweenUtils.Pop` : remet `UIScale.Scale` à 1 à la fin, ce qui écrase une échelle déjà utilisée par l'interface PS5.
10. `ClassementService` : la mise à jour mondiale n'écrit jamais (`SetAsync`/`UpdateAsync` absents) ; les valeurs doivent être arrondies en entiers.
11. Codes promo : `codesUtilises` est un `boolean` dans CodeService mais un `number` dans le profil v4 (incohérence entre séries).
12. État global de module (`MeteoService`, `EnvieService`, `CourseService`) : acceptable sur serveur, mais à initialiser une seule fois et à tester avec 4 à 6 joueurs.

**Pas d'API inventée repérée** dans ce qui est lisible : `TweenService`, `UIScale`, `Destroying`, `OrderedDataStore`, `StreamingEnabled`, `TextBox:CaptureFocus()` existent bien. Le style `--!strict` et les annotations de type sont corrects.

---

## 3. Incohérences avec le vrai jeu

| Sujet | Gemini | Le vrai jeu |
|---|---|---|
| Multiplicateurs | Poudreuse ×3, Grande Fête ×2,5, Fête ×3 au chapitre 8 | Fête ×2 « jamais ×3 » (ARBRE_COMPETENCES), Coup de feu ×1,5 |
| Argent de départ | 250 € | Le solde de départ couvre au moins piste + téléski (GDD : ≤ 1 000 €) ; à reprendre de la Config réelle |
| Échelle des prix | Coffres 500 € à 50 000 €, quêtes 250 € dès le début, codes jusqu'à 10 000 €, album 500 000 €, Prestige 250 000 € à 5 M€ | Premiers achats de quelques dizaines d'euros toutes les ~22 s ; ≈ 2 300 €/min à 3 h ; école 7 500 €, hôtel 15 500 €, grand chalet 255 000 € au total |
| Monnaie | Nombres à virgule | Centimes entiers |
| Chapitre 8 | « Caverne de Glace », roue hydraulique, carnet secret de la Lueur | Chapitre 8 : Marcel allume la Lueur depuis 30 ans ; ch. 9 : Grotte de Cristal et le père Darmont ; ch. 10 : grotte ouverte et protégée |
| Marcel | Un VIP « Inspecteur Marcel Sécurité » | Marcel = le gardien, personnage clé de l'histoire (l'inspecteur est un autre personnage) |
| Contenu | 4 pistes de couleur, piste noire, parapente, motoneige perso, snowboard, lac de pêche, observatoire | V1 : 3 pistes, téléski, télésiège, village, école, bar, hôtel, cabane, chalet ; télécabine après la V1 |
| Lancement | Compagnons, skis propulsés dans la description et le trailer | Lancement = V1 + MàJ 1 (boutique, coffres, 8 raretés) + MàJ 2 (quêtes, VIP, classements, courses) + animations + RP guichet |
| Robux | Rien de payant : **conforme** | Boosts gratuits seulement pour l'instant ; coffres en Robux plus tard avec chances affichées (les chances sont déjà affichées dans les tableaux : bien) |

Points conformes : monnaie €, pas de revenu passif par seconde, 3 paliers visuels, Léa la caissière, partie d'environ 6 h, hiver permanent, priorité manette PS5, rien de payant en Robux.

---

## 4. Ce qui est prêt vendredi, et dans quel ordre

Rien n'est à « coller » directement. Voici ce qui peut entrer, dans cet ordre, une fois le code complet récupéré (prompt de la partie 5) :

1. **RateLimiter.lua** (complet et correct) et **FeatureFlags.lua** : branchés sur les Remotes existants, flags éteints par défaut.
2. **TweenUtils** (version corrigée, une fois complète) + les **30 animations satisfaisantes** (fusionnées avec la liste validée du 08/12) + **SONS.md** pour choisir les sons gratuits.
3. **Animation RP du guichet** (storyboard tâche 6), avec l'option pour la passer.
4. **Boutique, coffres et 8 raretés** (MàJ 1) : après recalage des prix sur la vraie courbe, et en stockant les nouveaux champs **dans la sauvegarde existante**.
5. **Quêtes, VIP, classements, courses** (MàJ 2) : quêtes et VIP d'abord (simples), puis classements, puis courses sur les 3 vraies pistes.
6. **TESTS_QA.md** sert de check-list pour le test PS5 de chaque lot.

À garder pour après le lancement : compagnons, envies, météo, événements, mini-jeux, faune, prestige, pass, visites, grande montagne, sommet.

---

## 5. Prochain prompt pour Gemini (prêt à coller)

```
Tu as fait un excellent travail sur Mountain Empire Tycoon (séries 1 à 4). Merci ! Voici les corrections avant l'intégration.

PROBLÈME PRINCIPAL : l'export PDF a coupé tous les blocs de code en bas de page. Je ne peux pas les utiliser.
FORMAT DE RENDU OBLIGATOIRE : pas de PDF. Donne chaque fichier dans un bloc de code séparé, complet du début à la fin, avec son nom en titre (ex. « ### CoffreService.lua »). Si la réponse est trop longue, arrête-toi à la fin d'un fichier et écris « SUITE AU PROCHAIN MESSAGE » ; je répondrai « continue ». Ne résume jamais un fichier et n'écris jamais « … reste inchangé ».

RÈGLES DU VRAI JEU À RESPECTER (elles priment sur tes documents) :
1. L'argent est stocké en CENTIMES ENTIERS (integer). Aucun nombre à virgule pour l'argent. Les modules ne modifient jamais l'argent eux-mêmes : ils renvoient un montant, et le serveur appelle une fonction fournie en paramètre, par ex. crediter(player, centimes, source) et debiter(player, centimes, source) -> boolean.
2. Pas de nouvelle base de données. Ne crée aucun DataStore. Chaque module expose CreerEtatInitial() et MigrerEtat(ancien) et travaille sur une sous-table que le jeu range dans sa sauvegarde existante (qui a déjà un verrou de session).
3. Multiplicateurs autorisés : Fête ×2 (jamais plus), Coup de feu ×1,5. Supprime la Poudreuse ×3, la Grande Fête ×2,5 et toute Fête ×3. Garde ton plafond global des bonus (famille permanents ≤ +75 %, événements = on prend le plus grand, total ≤ ×4) et ajoute-y les VIP et les envies.
4. Échelle de prix réelle : premiers achats de quelques dizaines d'euros toutes les ~22 s ; environ 2 300 €/min de revenu à 3 h de jeu ; école de ski 7 500 €, hôtel 15 500 €, grand chalet 255 000 € au total en 11 morceaux ; partie complète ~6 h. Recalcule coffres, pity, boutique du jour, album, quêtes et codes promo pour qu'aucune récompense ne dépasse ~10 minutes de revenu du moment. Donne les prix en fonction du temps de jeu (tableau 10 min / 1 h / 3 h / 6 h).
5. Pas de revenu passif par seconde. Rien de payant en Robux pour l'instant ; les tables de chances restent affichées.
6. Contenu du lancement seulement : 3 pistes (pas de piste noire ni de couleurs), téléski, télésiège, guichet, location, buvette, café, restaurant, école de ski, bar d'altitude, hôtel, cabane, village, grand chalet, Léa la caissière. Pas de parapente, motoneige perso, snowboard, lac de pêche ni observatoire au lancement : retire ces objets et quêtes, ou marque-les « MàJ future ».
7. Histoire : n'invente rien sur les chapitres 8 à 10 (déjà écrits : ch. 8 Marcel allume la Lueur depuis trente ans ; ch. 9 la Grotte de Cristal et le père Darmont). Marcel est le gardien : renomme le VIP « Inspecteur Marcel Sécurité » (ex. « Inspecteur Gérard Sécurité »).
8. Sécurité : le client n'envoie que des intentions. Les portes de slalom et les lignes d'arrivée sont détectées par le serveur (zones), jamais annoncées par le client. Toute position est lue côté serveur.

TÂCHES (dans cet ordre, code complet + tests en fin de fichier) :
A. TweenUtils.lua (version corrigée de la série 4, complète). Pop ne doit pas écraser une échelle UIScale existante : il anime un UIScale dédié nommé « PopScale ».
B. RateLimiter.lua : garde ta version, ajoute le nettoyage automatique au PlayerRemoving via une fonction Brancher(Players).
C. ECONOMIE_BOUTIQUE_V2.md : raretés, 4 coffres, pity, coffre gratuit quotidien, fusion 3→1, boutique du jour, album, recalculés selon la règle 4 (tableau des prix par moment de jeu).
D. CoffreService.lua complet (règles 1 et 2), avec un verrou par joueur pendant l'ouverture et le tirage résolu avant toute réponse au client.
E. BoutiqueJourService.lua complet.
F. QUETES_V2.md (sans activités absentes, récompenses recalées) puis QueteService.lua complet.
G. CLIENTS_VIP_V2.md : mêmes 15 personnages (Marcel renommé), gains bornés par le plafond global, demandes reliées aux vrais bâtiments de la règle 6.
H. ClassementService.lua complet : écriture et lecture OrderedDataStore (valeurs entières, au plus 1 écriture par joueur toutes les 60 s, retries avec pcall).
I. CourseService.lua complet pour 3 pistes, portes détectées côté serveur.
J. Une liste « QUESTIONS POUR LE STUDIO » : tout ce que tu as dû supposer faute d'information.
```

---

*Rapport rangé dans les fichiers du projet. Prochaine étape : Mathis colle le prompt à Gemini et dépose les réponses (en texte, pas en PDF) dans le projet ; l'intégration se fera vendredi dans le fil du studio.*
