---
name: npc-simulation-design
description: "Conception de la simulation de visiteurs et d'employés : besoins, satisfaction, mémoire, files d'attente, niveaux de détail de simulation. À utiliser pour concevoir ou coder VisitorService/EmployeeService."
---
# Simulation de PNJ (visiteurs et employés)

## Modèle de visiteur (données, pas d'instance)
```luau
type Visitor = {
  id: number, archetype: string, -- "Débutant", "Freerider", "Famille", "Luxe"...
  needs: { faim: number, fatigue: number, froid: number, plaisir: number }, -- 0..100
  satisfaction: number, money: number, skill: number,
  memory: { [string]: number },  -- lieuId -> souvenir (-1..1)
  state: string, targetId: string?,
}
```
- Les visiteurs sont des **données** simulées côté serveur ; la représentation visuelle est un détail de rendu.

## Niveaux de détail (LOD de simulation)
| Niveau | Condition | Coût |
|---|---|---|
| L0 abstrait | loin de tout joueur | tick 1 Hz, déplacement par graphe, pas d'instance |
| L1 proxy | visible de loin | modèle léger sans Humanoid, CFrame interpolé côté client |
| L2 complet | proche d'un joueur | Humanoid/animations, interactions |

## Décision (utilité)
Score de chaque activité = besoin dominant × attractivité du lieu × souvenir × 1/(distance + attente). Choisir le max avec une part d'aléatoire pondérée.

## Files d'attente
File = liste ordonnée côté serveur ; temps d'attente estimé publié pour Mountain Pulse ; abandon si attente > patience de l'archétype.

## Mémoire
Après chaque activité : `memory[lieu] = lerp(memory[lieu], résultat, 0.3)`. Influence le retour, les avis et les « visiteurs récurrents » du Narrative Designer.

## Vérification
Mesurer le temps serveur par tick pour 100, 300, 1000 visiteurs et le consigner.
