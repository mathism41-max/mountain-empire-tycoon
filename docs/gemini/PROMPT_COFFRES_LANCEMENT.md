# Prompt Gemini : coffres du lancement (2026-12-10)

Studio Director, à la demande du créateur. À copier tel quel dans Gemini (tout ce qui est sous la ligne). Le retour de Gemini est relu par le studio avant tout usage, comme les fois précédentes (`docs/gemini/RELECTURE_V2.md`).

**Ce qui n'est PAS demandé à Gemini, et pourquoi** : le système de coffres est déjà programmé (tirage, pitié, éclats, Limited numérotés, 115 objets et leurs noms). Les prix et les chances sont calculés par nos simulateurs, que Gemini ne peut pas lancer. Le code de l'argent et de la sauvegarde reste écrit par le studio. Gemini prend ce qui se délègue bien : la recherche sur les règles de Roblox, les textes vus par le joueur, les idées de mise en scène et les scénarios de test.

---

Tu aides le studio du jeu Roblox **Mountain Empire Tycoon** : un tycoon de station de ski alpine, style réaliste stylisé, hiver permanent, jouable sur PS5 (manette d'abord), téléphone et PC. Le joueur relance la station abandonnée de **Steve**, l'ancien exploitant (ne l'appelle jamais Émile). Sortie le **26 décembre 2026**. Les coffres sortent au lancement.

## Ce qui existe déjà (ne pas le refaire)
- 4 coffres achetés avec l'argent du jeu (€ du jeu, jamais avec des Robux) : **coffre en pin**, **coffre alpin**, **coffre du sommet**, **coffre de l'aurore**. On les gagne aussi gratuitement : quêtes du jour et de la semaine, cadeau du jour.
- **7 raretés**, avec leur couleur : Commun (vert), Rare (bleu), Épique (violet), Légendaire (or), Mythique (rouge brillant), Divine (arc-en-ciel doré), Limitée (noir caméléon brillant).
- **115 objets** : décors à poser, effets, gadgets. **Aucun vêtement.** Les hautes raretés ne sont jamais du mobilier banal.
- **Limited** : très rares (1 sur 6 000 à 1 sur 50 000 par objet), **sans stock ni quantité limitée**, avec un numéro de série affiché (n° 1, 2, 3… sans maximum).
- **Pitié** : un objet de haute rareté est garanti après un certain nombre d'ouvertures sans en avoir eu.
- **Doublons** : ils se changent en **éclats**, et les éclats permettent de choisir un objet.
- Les **chances par rareté** sont affichées dans le jeu avant chaque ouverture.
- Des produits Robux (pack de bienvenue) peuvent donner des € du jeu. Le jeu appelle donc `PolicyService:GetPolicyInfoForPlayerAsync` (`ArePaidRandomItemsRestricted`) : dans les pays concernés, les coffres ne s'achètent pas, ils se gagnent seulement.

## Ce que je te demande (4 parties)

### Partie 1 : les règles de Roblox sur les objets aléatoires (recherche, sources obligatoires)
À partir des pages officielles de Roblox (create.roblox.com/docs, Roblox Community Standards, Terms of Use, annonces du DevForum de 2025-2026) :
1. Un coffre acheté avec une monnaie du jeu, elle-même obtenable avec des Robux, compte-t-il comme un « paid random item » pour Roblox ? Que faut-il exactement : chances affichées, PolicyService, âge, pays ?
2. Le questionnaire de maturité et de contenu (« Maturity & Compliance ») : quelles questions concernent les objets aléatoires payants, et quelles réponses donner pour notre cas ? Écris un brouillon des réponses.
3. Les règles sur les moins de 13 ans et les moins de 16 ans qui s'appliquent à notre cas en décembre 2026.
4. Ce qui ferait refuser le jeu ou le retirer des recommandations : faux minuteur, pression à l'achat, chances cachées, etc.
Pour chaque affirmation, donne **le lien exact de la source et sa date**. Si tu n'es pas sûr, écris « non vérifié ». N'invente aucune règle.

### Partie 2 : les textes vus par le joueur (FR et EN)
Ton chaleureux et simple, comme le carnet de Steve. Phrases courtes, **au plus 60 caractères par ligne** (lisible sur une télé à 3 m), sans jargon. Écris :
- l'écran des chances, avec un tableau à remplir : `{rareté} : {chance} %` ;
- l'explication de la pitié en une ou deux phrases ;
- l'explication des doublons et des éclats ;
- le message d'un Limited numéroté (« Tu as le n° {numéro} ! ») ;
- le message des pays où l'achat est limité, honnête et sans culpabiliser (« Ici, les coffres se gagnent avec les quêtes et les cadeaux. ») ;
- une courte description de chaque coffre (pin, alpin, sommet, aurore), sans promesse fausse.
Rends un tableau : `clé | FR | EN`.

### Partie 3 : la mise en scène de l'ouverture, une par rareté (7 idées)
Pour chaque rareté : ce qu'on voit, ce qu'on entend et la durée. Contraintes :
- **3 secondes au plus**, et toujours passable avec un bouton ;
- **aucun flash rapide** (épilepsie) ;
- une version « Réduire les mouvements » sans secousse ;
- faisable dans Roblox avec des moyens simples : TweenService, ParticleEmitter, Beam, lumières, sons, caméra ;
- le style de la rareté et sa couleur ;
- une montée en intensité du Commun à la Divine. La Limitée a sa propre ambiance, avec son numéro de série.
Pas de katana ni d'arme. Ne copie aucun autre jeu.

### Partie 4 : 30 scénarios de test du point de vue d'un joueur
Des cas concrets pour vérifier que les coffres sont justes et agréables. Exemples : ouvrir 20 coffres de suite ; se déconnecter pendant l'ouverture ; obtenir un doublon d'un Limited ; un joueur d'un pays où l'achat est limité ; manette seule ; téléphone petit écran ; deux joueurs qui ouvrent en même temps ; quête qui donne un coffre au changement de jour.
Format : `n° | situation | ce qui doit se passer`.

## Format de ta réponse
- **Un seul fichier texte Markdown** (pas de PDF : les blocs sont coupés en bas de page), avec les parties 1 à 4 dans l'ordre et des tableaux Markdown.
- Pas de code Luau : ce n'est pas demandé.
- En tête du fichier, une liste « Ce dont je ne suis pas sûr ».
