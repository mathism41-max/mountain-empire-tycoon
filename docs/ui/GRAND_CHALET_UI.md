# Interface du grand chalet du sommet

Propriétaire : ui-ux · Relecteur : lead-luau-developer · Dernière mise à jour : 2026-12-07 · Statut : **généré** (StyLua, Rojo `default` et `test`), non exécuté en Play.
Cadre : docs/design/GRAND_CHALET.md v1.1, DEC-059, DEC-060, D9 (site secret), DEC-048 (simplicité extrême), DEC-061 (sprint). Architecture : TechnicalArchitecture §8 octovicies, lot 2 (accroches de `Controllers/SummitController`).

## 1. Principes
- **Secret jusqu'à la découverte (D9)** : avant, aucune ligne, aucune invite, aucun onglet, aucun guidage. Après : onglet « Chalet » dans Ma station, carte dans le journal, ligne d'objectif au sommet.
- **On achète sur place** (spec §4.1) : le menu ne vend rien. Il dit quoi acheter, combien il manque, et propose « Y aller ».
- **Une pression par action** : Carré / E pour « Redescendre », « Longue-vue », « Lancer la soirée » ; Croix sur « Y aller ».
- **Jamais la couleur seule** : chaque état a un mot (« Prête : va sur la plaque ! », « encore 4 600 € », « Demain »).

## 2. Dans le monde
| Élément | Où | Texte | Action |
|---|---|---|---|
| Plaque d'une étape | Station/Pad_Summit_* (PadGuide) | Nom court qui dit l'avantage (≤ 18 caractères) : « Salon · soirées », prix, état | Marcher dessus (0,5 s) ou Carré |
| Poteau | Signpost, à l'arrivée | « [Carré] Redescendre » | Fondu au noir, retour en bas |
| Longue-vue | Bout de la terrasse | « [Carré] Longue-vue » | Vue de la station ; Rond (ou Croix, Espace) pour quitter ; bouton « Quitter » au toucher et à la souris |
| Salon | Summit.LoungeBox | « [Carré] Lancer la soirée » ; grisée « Demain » si déjà faite, « En cours » pendant la soirée | Intention SummitParty |

Priorité de l'invite : guichet > plaque (si à moins de 6 studs quand une invite du sommet existe) > emplacement > sommet > bâtiment.
Guidage (empreintes, flèche, prochain achat) : jamais vers une plaque du sommet si `SummitController.GuideAllows` est faux.

## 3. Ma station, onglet « Chalet » (après la découverte)
- Titre « Grand chalet 4 / 11 » et **11 marches** (une par étape, Or et coche quand posée).
- Deux cartes : « Gros œuvre » et « Aménagement » (une seule avant les fondations) : nom complet, prix, avantage (★), « encore 4 600 € » ou « Prête : va sur la plaque ! », barre d'épargne.
- Avantages obtenus ; dernier hôte VIP (« il y a 12 min ») avec la suite.
- Boutons : **« Y aller »** (ou « Redescendre » au sommet), choisi d'office à la manette ; **« Déplacer le chalet · gratuit »** dès le 1er bloc.
- Juste après la découverte : pastille « ! » sur l'icône Ma station ; la fenêtre s'ouvre alors directement sur l'onglet Chalet.

## 4. HUD et messages
- **Ligne d'objectif** (haut centre, place de la planche du Réveil, jamais en même temps) : seulement au sommet, jusqu'au chalet achevé. « Grand chalet 4 / 11 » + « Toit enneigé · 9 400 € / 24 000 € » + barre. Dans la vallée, pas de ligne permanente : un message « Grand chalet : Toit enneigé à ta portée ! » une fois par étape et par session.
- **Découverte** : cinématique (SummitController), puis « Le replat de Steve : ton grand chalet peut naître ici. » (4 s), son de palier, pastille sur Ma station.
- **Étape posée** : « Toit enneigé : 6 / 11 ! », puis l'avantage débloqué s'il y en a un (« Longue-vue prête, au bout de la terrasse ! »).
- **Chalet achevé** : après la cinématique, « Ton grand chalet est achevé ! ».
- **Suite VIP** : pièce qui vole vers le solde et « Un hôte VIP loue ta suite : +12,40 € ».
- **Indice de Marcel** : ligne du bas, 4 s (durée selon la longueur, 3 à 5 s) ; gardée tant qu'une cinématique, une fenêtre ou un gel est en cours (au plus 2 min), pour ne jamais tomber derrière un menu.
- **Messages d'une ligne** : largeur automatique (26 px, 760 px, 2 lignes au plus) au lieu d'un cadre fixe de 420 px où les messages longs passaient sous 20 px.

## 5. Trajets « Y aller » / « Redescendre »
Fondu au noir 0,3 s, intention `SummitTravel`, noir jusqu'au déplacement du personnage (le serveur le pose à 0,5 s), puis 0,4 s de retour. Personnage, caméra et construction gelés pendant le noir. Refus : retour immédiat et message (« Un instant : réessaie dans quelques secondes. », « Le chalet se rejoint depuis ta propre vallée. »…). Sans réponse en 4 s : retour à l'image.

## 6. Autres textes relus (2026-12-07)
- `Strings.Actions.Sprint` (« courir ») et `Strings.Touch.Sprint` (« Courir ») ; astuce « Maintiens L3 pour courir » (Maj au clavier, « Courir » au toucher) après 8 s de marche, 2 fois par session au plus, plus jamais après une 1re course.
- Boost Vitesse : « Vitesse ×2 : tu cours plus vite ! » ; aide « Tu cours ×2 » (vraie depuis DEC-061 : 20 → 40).
- Cadeau du jour 1 : « Argent + Vitesse » (jour 6 : « Argent + Fête ») : la carte fait 110 px.
- Plaques d'apparence : nom « Guichet · Bois », et « +4 beauté » dans la ligne d'état quand la plaque est prête.

## 7. Limites
- Non vérifié en Play. Les tailles sont posées en pixels de référence 1280 × 720 (UIScale), à contrôler sur la télévision.
- Icônes « Chalet », « Longue-vue », « Feu » : emoji de repli (🏡, 🔭, 🔥) en attendant les images de l'Art.
