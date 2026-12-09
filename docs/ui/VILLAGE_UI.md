# Interface du village de montagne

Propriétaire : ui-ux · Relecteur : lead-luau-developer · Dernière mise à jour : 2026-12-08 · Statut : **généré** (StyLua, Rojo `default` et `test`, `check_top_locals.py`), non exécuté en Play.
Cadre : docs/design/VILLAGE.md v1.1 (§3.1, §3.2 règles 1, 7 et 9, §3.3, §5.4, §11), DEC-050 (enseignes en noms communs, aucune marque), DEC-062, DEC-063, D6 (manette PS5 d'abord). Architecture : TechnicalArchitecture §8 novovicies (attribut `VillageState`, `ProgressEvent` `VillageOpened` / `VillagePlate`, `ActionResult` `VillageMove`). Corrige le point A3 de `docs/reports/security-village-lot1-2026-12-08.md`.

## 1. Principes
- **On achète sur place** : le menu ne vend rien. Il dit quoi acheter, combien il manque, et propose « Montrer ».
- **Rien avant le 1 000e client** : ni onglet, ni ligne de journal, ni plaque.
- **Une pression par action** : Croix sur « Montrer » (choisi d'office) ou sur un bouton « Déplacer ».
- **Jamais la couleur seule** : chaque état a un mot (« Prête : va sur la plaque ! », « encore 400 € »).
- **Effet en clair** partout (plaque, carte, message), le poste de secours affiche son effet **réel du moment**.

## 2. Plaques au sol (UI/PadGuide, UI/VillageText)
| Élément | Contenu |
|---|---|
| Nom (≤ 18 caractères) | `Strings.PadName("Village_2_A")` → « Gare : quai » (`Strings.Village.Short`) |
| Prix | « 400 € » (gros, comme toutes les plaques) |
| Ligne d'état | l'effet : « +5 % clients », « Vend à 2,00 € », « +5 beauté » ; poste de secours : « +10 s de patience », « +5 s de patience », « Déjà au maximum », « Patience sans limite » (avant la 1re embauche). Remplace « dans 1:20 » et « Prête » ; la barre dorée montre l'épargne. |
| Icône | par bâtiment : 🚪 porte, 🚉 gare, 🏪 boutiques, ☕ café, 🚑 secours, ⛲ fontaine, 🏠 chalets d'hôtes, 🎄 sapin, 🍴 restaurant, ⛸ patinoire, 🏨 auberge, 🎵 kiosque, 💡 lampadaires, ❄ igloos ; repli « Village » 🏠 |

Poste de secours : bonus = min(10, max(0, 80 − patience actuelle du guichet)), lue dans l'attribut `PatienceSeconds` de `Counter_Tickets` (0 = sans limite). Affichage seulement : le serveur calcule le vrai bonus (`CrewRules.RescueBonus`).

## 3. Ma station, onglet « Village » (UI/VillageView)
- Onglet présent dès l'ouverture du village (`VillageRules.IsOpen`), sauté par L1 / R1 avant.
- Titre « Village 7 / 25 » et **25 marches** (Or et coche par plaque achetée) ; à droite : « Ton village : +10 % de clients · 2 commerces ».
- **3 cartes** = les 3 achats ouverts (une seule carte pour une 1re étape à 2 emplacements, marquée « Côté de la rue au choix ») : icône, nom complet, prix, « Étape 2 / 3 », effet (★), « Prête : va sur la plaque ! » ou « encore 400 € », barre d'épargne.
- **« Montrer »** (choisi d'office à la manette) : ferme la fenêtre, guide vers la plaque la moins chère pendant 60 s au plus (empreintes, chevron, flèche au bord de l'écran, `PadGuide.Focus`), jusqu'à 3 m de la plaque, son achat ou sa disparition. Position de repli tirée du gabarit (`ValleyTemplate.Village`) si la plaque n'est pas encore répliquée.
- **« Déplacer un grand bâtiment (gratuit) »** : un bouton par grand bâtiment déjà commencé (gare, patinoire, restaurant, auberge, igloos), qui dit où il ira : « Gare : à droite » (A = à gauche de la rue, B = à droite, en descendant de la station). Remote `VillageMove(building, site)` ; 1 envoi par 10 s (débit du serveur, qui ne répond pas à un envoi rejeté) : une 2e pression trop tôt donne « Un instant : réessaie dans quelques secondes. ». Refus lisibles : « Construis d'abord ce bâtiment. », « Ce bâtiment est déjà de ce côté. », « Seulement dans ta propre vallée. », maintenance, chargement.
- Village complet : « Ton village est complet : il renaît ! ».

## 4. Messages et journal (UI/VillageUi, UI/StoryJournal)
- **Ouverture** (`VillageOpened`) : « 1 000 clients ! Le village se réveille : descends le voir ! » (décision du Studio Director, 2026-12-08), son de palier, pastille « ! » sur Ma station (qui s'ouvre alors sur l'onglet Village). **Cinématique « Le village se réveille » : accroche `PlayMilestone("Open")` du Lead. Le message attend dans la file `Notices` tant qu'une cinématique joue : jamais pendant une autre cinématique.
- **Plaque posée** (`VillagePlate`) : « Gare du village : quai et abri : c'est fait ! Village 2 / 25 · +5 % clients » ; à 25 / 25 : « Village 25 / 25 : tous ses habitants sont revenus ! ».
- **Déplacement** : « Gare : changement de côté fait ! ».
- **Journal** : carte « Village : 7 / 25 », « Prochain achat : Café du village · 750,00 € », « « Montrer » : Ma station, onglet Village. ».

## 5. Cinématiques, Léa et enseignes (docs/narrative/CINEMATIQUES_VILLAGE.md)
- Textes des cinématiques : `Strings.Cinematic.Village.OpenCount` (« 1 000 clients ! »), `OpenMarcel`, `OpenTitle` (« Le village se réveille ! »), `CompleteMarcel`, `CompleteTitle` (« Le village renaît ! ») ; anglais pour le doublage : `Strings.CinematicEnglish.Village.*`. Les deux répliques de Marcel sont gardées (Studio Director).
- Bulles facultatives de Léa (au prochain moment calme, ≥ 20 s après) : `Strings.Village.LeaOpen`, `Strings.Village.LeaComplete` ; anglais : `Strings.VillageEnglish`.
- Enseignes des bâtiments : `Strings.Village.Signs[<plaque>]` (« Gare », « Boutique », « Café », « Secours », « Restaurant », « Patinoire », « Auberge » ; noms communs, DEC-050).
- « Gare du village » dans les noms complets, le journal, les messages et « Déplacer » (C6 : « la gare » désigne la gare de Steve dans l'histoire) ; la plaque garde « Gare : quai » (≤ 18 caractères, posée au pied de la gare).

## 6. Branchements
Aucun contrôleur requis : `UI/Refonte` reçoit déjà toutes les `ActionResult` et tous les `ProgressEvent` (UiController) et envoie `VillageMove` par `send`. `Strings.Village.Order` est une **copie** de l'ordre de `Config/EconomyVillage.Plates` (Strings ne requiert aucun module) : `UI/VillageText` avertit au chargement s'ils divergent  ; contrôlé par `Village.spec` (lot 2 du Lead).

## 7. Limites
- Non vérifié en Play ni sur PS5 : mise en page en pixels de référence 1280 × 720, à contrôler à 3 m.
- Emoji des icônes à contrôler sur la planche `UI/IconSheet` (🚉, 🚑, ⛲, ⛸, 🍴, 🏨, 💡 n'avaient jamais été affichés).
- Cinématiques d'ouverture et de fin : lot suivant (le message d'une ligne reste).
