# Fiche d'import : icônes du HUD, priorité 1 (2026-12-09)

Propriétaire : art-blender-artist · Demande : retour des testeurs DEC-073 point 7 (emoji et étoile de repli à la place des icônes) · Style : **« Carnet d'Émile »** (DEC-076, planche `assets/references/objets/101_interface-carnet-emile_CHOISIE.jpg`).

**Statut : généré + exécuté localement (Blender 5.3 headless).** Rien n'est importé dans Studio, rien n'est vérifié en jeu.

## 1. Fichiers (`assets/textures/ui/icons/`)
Toutes les images : PNG 512 × 512, RGBA, fond transparent (coins à alpha 0, contrôlé), sans texte, sans médaillon.

| Clé de `Icons.luau` | Fichier | Dessin |
|---|---|---|
| Gift | `MET_Icon_Gift.png` | paquet rouge brique, ruban et nœud de laiton |
| Journal | `MET_Icon_Journal.png` | livre ouvert vert sapin, pages crème lignées, coche verte, signet |
| Station | `MET_Icon_Station.png` | sapin enneigé à trois étages, étoile de laiton |
| Settings | `MET_Icon_Settings.png` | engrenage de laiton à 8 dents, anneau central |
| Build | `MET_Icon_Build.png` | marteau, tête d'acier, manche de bois |
| Party | `MET_Icon_Party.png` | cornet de fête laiton et rouge, confettis, serpentin |
| Speed | `MET_Icon_Speed.png` | botte de cuir à revers crème, trois traits de vitesse |
| Coin | `MET_Icon_Coin.png` | **pièce de laiton gravée d'un sapin**, grènetis (volontairement différente de la pièce dorée de la planche 101) |
| Skier | `MET_Icon_Skier.png` | buste de skieur : casque crème, masque à verre de laiton, veste bleu-gris |
| Flake | `MET_Icon_Flake.png` | flocon à 6 branches, blanc glacé |
| Lock | `MET_Icon_Lock.png` | cadenas de laiton, anse d'acier, trou de serrure à l'encre |
| Star | `MET_Icon_Star.png` | étoile de laiton doré à facettes |
| Notebook | `MET_Icon_Notebook.png` | carnet d'Émile fermé, cuir brun, cordon rouge, montagne crème |
| Lantern | `MET_Icon_Lantern.png` | lanterne de fer brun, verre chaud allumé, flamme |
| Banknote (**nouvelle icône de l'argent**, décision du créateur du 2026-12-09) | `MET_Icon_Banknote.png` | **billet vert** : liasse de 3 billets en éventail, billet de devant à cadre en relief, ovale crème avec la montagne enneigée de la station, 4 rosaces et 2 bandes claires. **Aucun dessin de vraie monnaie** : ni chiffre, ni symbole € ou $, ni portrait, ni drapeau, ni texte. Marge libre 21 px sur 512. `MET_Icon_Coin.png` est gardée telle quelle (non régénérée) |
| (en plus) | `MET_Icon_Medallion.png` | **médaillon vide** : bord à l'encre, cuir brun surpiqué crème, 4 rivets, filet de laiton brossé, disque de papier crème (diamètre utile 340 px sur 512, soit 66 %) |
| (contrôle) | `_planche.png` | planche de contrôle, **à ne pas importer** |

## 2. Planche de contrôle
`assets/textures/ui/icons/_planche.png` (1 488 × 648, régénérée le 2026-12-09 avec le billet), 15 colonnes dans l'ordre du tableau (le billet en dernier), 7 bandes de haut en bas :
1. dans le médaillon, médaillon à 90 px, icône à 56 % du médaillon (≈ 50 px) ;
2. dans le médaillon, médaillon à 45 px (icône ≈ 25 px) ;
3. et 4. sur papier crème `#F1E6CC`, à 72 px puis 36 px ;
5. et 6. sur Nuit `#1B2A4E`, à 72 px puis 36 px ;
7. sur Givre `#C9D6EA`, à 72 px.
Réduction par moyenne de surface (proche de ce que fait le moteur), pas d'agrandissement.

## 3. Procédé et style (reproductible)
- Script : `tools/blender/render_hud_icons.py`. Commande : `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --factory-startup --python tools/blender/render_hud_icons.py -- <racine du dépôt> [Clé …]` (sans clé : les 15 icônes, le médaillon et la planche, environ 40 s ; avec `Banknote` seulement : le billet et la planche, sortie du 2026-12-09 : `ICON Banknote -> …MET_Icon_Banknote.png | 512x512 | triangles scene 5556 | marge libre 21 px`, `SHEET …_planche.png | 1488x648 | ordre : …, Lantern, Banknote`, `DONE`).
- Chaque pictogramme est un petit modèle 3D construit par le script (bmesh, arêtes arrondies), rendu en EEVEE avec une caméra orthographique, puis traité « gravure à l'encre » : aplats à 3 tons (ombre, moyen, lumière), reflet brossé net sur le laiton et l'acier, hachures diagonales à l'encre dans les ombres, traits intérieurs d'encre (passes ID et normales), contour brun foncé `#3B2416` de 13 px à 512 (≈ 1 px à 36 px, 2 px à 72 px).
- Teintes naturelles : cuir `#6B4128` / `#8E5B34`, laiton `#C9A04E`, or `#E3B54F`, crème `#F1E6CC`, sapin `#56744A`, rouge brique `#A8402F`, bleu-gris `#52708F`.
- Production originale : aucune image externe, aucune police, aucun générateur, rien de copié de la planche ni d'un autre jeu (la planche sert seulement de référence de style).

## 4. Ce qu'il reste à faire pour l'import
1. **Studio Director** : envoyer les 15 icônes (dont `MET_Icon_Banknote.png`) (et `MET_Icon_Medallion.png` si l'ui-ux le retient) par Open Cloud depuis Studio (DEC-025), un seul envoi par image, aucune clé API dans les fichiers. Ne pas envoyer `_planche.png`. Noter chaque `rbxassetid` obtenu.
2. **ui-ux** : renseigner le champ `image` de chaque clé dans `src/client/UI/Icons.luau` (`image = "rbxassetid://…"`) ; aucun écran à modifier. Le médaillon, s'il est utilisé, est une `ImageLabel` sous l'icône ; taille conseillée de l'icône : **55 à 60 % du médaillon** (au-delà, le contour touche le filet de laiton).
3. **Vérifier dans Studio puis sur PS5** (`UI/IconSheet`) : lecture à 36 px, rendu sur les panneaux de la nouvelle interface, qualité graphique haute et basse. Roblox peut réduire l'image en dessous de 512 : c'est prévu (contour pensé pour 36 px).
4. Les autres clés de `Icons.luau` (Clock, Check, Warning, Marcel, genres d'objets…) gardent leur emoji : lot suivant si besoin, avec le même script.

## 5. Limites connues
- **Party** et **Speed** perdent leurs petits détails à 36 px (confettis, traits) ; la silhouette reste lisible. **Journal** : les lignes des pages deviennent une texture à 36 px.
- Les hachures ne sont visibles qu'à partir de ≈ 72 px ; en dessous, elles assombrissent seulement les ombres (voulu).
- **Banknote** : le billet est plus large que haut, il paraît un peu plus petit que les icônes rondes dans le médaillon ; à 36 px on lit une liasse verte, l'ovale et la montagne deviennent une tache claire (voulu). À envoyer par Open Cloud comme les autres ; l'ui-ux branche la clé de l'argent sur cette image (la pièce `Coin` reste disponible).
- Le style suit la planche 101 à l'œil ; il n'a pas été vu dans le jeu. Rien n'est validé par le créateur.
