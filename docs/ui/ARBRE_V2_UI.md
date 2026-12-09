# Interface de l'arbre v2, lot 1 (Accueil, Remontées, Services, Pistes)

Propriétaire : ui-ux. Relecture : lead-luau-developer. Date : 2026-12-09.
Références : `docs/design/ARBRE_COMPETENCES_XP.md` v2 §2.3, §2.3 bis, §3.7, §7.1 ; DEC-074, DEC-076, DEC-080.
Statut : **généré** (StyLua et `rojo build` passés ; ni importé ni vérifié en jeu).

## 1. Textes
- 64 compétences du lot 1 recalées sur `Config/EconomyProgression` v2 (`Strings.Refonte.Tree.Skills`). Contrôle
  automatique : `tests/unit/ArbreV2Ui.spec` (chiffres de la Config présents dans chaque effet, anciens textes v1 absents).
- « Tu verras : … » pour les 64 (`Tree.Visible`), d'après `Config/SkillVisuals`.
- Game changers (SB) : « Avant / Après » (`Tree.GameChangers`).

## 2. Fiche d'une compétence (`UI/SkillTreeView`, règles pures `UI/SkillSheetRules`)
Ordre : nom ; branche · rang (« 3 · ◆ Palier », « ★ Signature · Niv. 10 », « ★ Game changer · Niv. 40 ») ;
« Tu verras » ; lignes avant → après ; prochain palier ; sommet ; coût ; condition ; Débloquer.
- Avant → après en unités du jeu, le % en petit : arrivées (skieurs/min, attribut `ArrivalsPerMinute`), navette
  (« 3 skieurs toutes les 7,1 min »), patience au guichet (s), guichet (clients/min si Léa est embauchée), caissiers
  (1 → 1,3), attente au téléski (`LiftWaitTBar`), durée d'une panne (100 % → 50 %), passages en « Damée », vitesse de
  la dameuse (m/s). Sans valeur vivante : pourcentages (jamais de chiffre inventé). Totaux plafonnés comme le serveur.
- « Prochain palier : encore N achats » ; sur un palier non acquis : « C'est un palier ».
- « Au bout de la branche : <game changer> · niv. N » dès l'ouverture de la branche.

## 3. Moments forts (`UI/TreeMoments`)
- Palier ◆ ou signature : bannière Carnet (« Palier ! », « Signature ! », « Game changer ! » + nom · branche), son
  propre à la branche (sons existants distingués par la hauteur, à remplacer par des sons dédiés), vue sur l'objet.
- Vue : Ma station cachée (pas fermée), caméra vers l'objet le plus proche (`Station/Skills`, attribut `SkillId`),
  puis retour. Durée selon Paramètres > Cinématiques : complètes 2 s, courtes 1 s, désactivées : bannière seule.
  Passable : Croix, Rond, Carré, Espace, Entrée, clic, toucher (pastille « Passer »). Mouvements réduits : coupe franche.
  Jamais pendant une cinématique. Objet absent après 1,5 s : bannière seule.
- Petit achat : repère clignotant (anneau de laiton + flèche) au-dessus de l'objet, tant que Ma station est ouverte
  puis 8 s.
- « Game changer disponible ! » : au passage du niveau du sommet si les 14 maillons sont acquis, ou à l'achat du
  maillon 14 si le niveau est déjà atteint.

## 4. Signatures B (`UI/SignatureUi`)
- Médaillons Carnet dans la colonne droite, sous les boosts : cloche (ACC_SB) et levier (REM_SB), cachés tant que la
  signature n'est pas acquise. Anneau de 20 grains : recharge de la cloche, repos du levier, temps restant de l'Heure de
  pointe. Étiquettes : « PRÊTE », « EN ROUTE 0:10 », « 7:42 », « CAR 7 », « POINTE 0:47 », « MARCEL 0:20 », « REPOS 1:00 ».
- Près de l'objet (9 studs) : invite « [Carré] Sonner la cloche / Tirer le levier » (ordre : Servir > Bouton > Emplacement
  > Signature > Sommet > Améliorer). Toucher le médaillon = même geste. Envoi : `SignatureUse("Bell" | "Lever")`.
- Refus (local puis serveur) : un texte par raison (NotLoaded, NotOwner, Locked, Unavailable, Busy, NotReady,
  regroupement du car).
- Toasts : car en route, Heure de pointe lancée, « Marcel a tiré le levier », fin de l'Heure de pointe, « Nocturne ! »
  (front montant de `NightSkiing`), cartes « Group » par véhicule (navette, car du week-end, car de Steve).
- Files partagées (REM_SA) : petit cartouche « Files : téléski 12 s · télésiège 30 s » si un télésiège existe.

## 5. À vérifier en jeu (Studio Director)
Fiche ACC_03 avec et sans station ouverte ; achat d'un palier (bannière, son, vue 2 s, Passer à la manette) ; achat
d'un petit maillon (repère) ; réglage Cinématiques « désactivées » ; cloche et levier (états, refus, Marcel) ; nocturne.
