---
name: adaptations-roblox-realisme
description: Adaptations obligatoires de realistic-style et texture-workflow pour Roblox et pour Mountain Empire Tycoon. À charger dès qu'un asset Blender réaliste, une texture PBR ou un import dans Roblox est en jeu. Prime sur les deux skills Blender en cas de contradiction.
---

# Adaptations Roblox pour le rendu réaliste

Les skills `realistic-style` et `texture-workflow` sont écrits pour les moteurs de jeu en général (souvent Unreal). Pour Mountain Empire Tycoon, les règles ci-dessous priment sur eux. L'Art Bible du projet (`docs/ART_BIBLE.md`) prime sur tout.

## 1. Style : réaliste stylisé premium

- La direction artistique du jeu est « réaliste stylisé premium », pas du photoréalisme pur.
- Matériaux crédibles, proportions lisibles, palette de l'Art Bible (tons froids pour la nature, tons chauds pour le village).
- La règle « MUST NOT mix stylized proportions » de `realistic-style` ne s'applique pas : une légère stylisation des proportions est voulue.
- Le réalisme vient d'abord des matériaux PBR, de l'éclairage et des détails là où le regard se pose (chalets, gares, dameuse), pas d'une géométrie lourde partout.

## 2. Textures PBR au format Roblox

- Roblox utilise des cartes séparées sur un `SurfaceAppearance` : couleur, normales, rugosité, métal, et masque d'émission si besoin.
- Ne pas livrer de texture ORM regroupée (occlusion, rugosité, métal dans une seule image, format Unreal). Exporter chaque carte dans sa propre image.
- L'occlusion ambiante n'a pas de carte dédiée dans Roblox : si elle est utile, l'intégrer très légèrement dans la couleur, et le signaler.
- Convention des normales : vérifier dans la documentation Roblox (PBR textures / SurfaceAppearance) la convention attendue avant le premier export, et la noter dans l'Art Bible.

## 3. Résolution et budgets

- Ne pas viser 2K à 4K par défaut. Vérifier dans la documentation Roblox la résolution maximale réellement affichée avant de produire, et s'y tenir.
- Respecter les budgets de triangles et de mémoire de l'Art Bible (§23) ; la limite de triangles par MeshPart importée est à vérifier au premier import.
- Préférer les atlas et les textures partagées entre objets du kit modulaire.

## 4. Sources de textures réalistes

- Privilégier les textures scannées sous licence libre (Poly Haven, CC0). Noter la source et la licence de chaque texture dans le fichier de l'asset.
- Aucune texture, aucun modèle ni aucune référence copiés d'un autre jeu Roblox.

## 5. Validation dans Roblox, pas seulement dans Blender

Pour chaque asset réaliste, fournir :

1. Une capture dans Studio avec `Lighting.LightingStyle` réglé sur Realistic.
2. Une capture en qualité graphique basse, ou sur l'éclairage Soft, car les appareils modestes basculent automatiquement sur ce mode.
3. Le nombre de triangles et la taille des textures.
4. La vérification d'échelle (1 mètre réel cohérent avec l'échelle du monde retenue dans l'Art Bible).

Un asset qui n'est beau qu'en qualité haute n'est pas validé.

## 6. Règles du projet qui restent valables

- Import des modèles selon DEC-025 : envoi par Open Cloud depuis Studio, aucune clé API dans les fichiers, un seul envoi par objet.
- Aucune suppression ni réécriture massive sans l'accord du créateur.
