# Améliorations dévoilées du menu Améliorer (DEC-166)

Propriétaire : ui-ux. Statut : `généré` (2026-12-12), pas encore vu en Play.
Code : `src/client/UI/UpgradeRevealRules.luau` (règle pure), `src/client/UI/UpgradePanel.luau` (fiche).
Test : `tests/unit/UpgradeReveal166.spec.luau`.

## Règle
- Une amélioration = une pastille (un achat). File de l'objet : ses pastilles pas encore achetées, de la moins chère à la plus chère ; une ligne garde toujours son ordre (prix égaux : ordre de la Config).
- **Visibles** : les 3 premières de la file. La ligne conseillée par le serveur (attribut `HintLine`, arche du nouveau début) passe en tête, pour que l'invite et la fiche disent la même chose.
- **Carte « ? »** : la suivante. Un cadre (pas un bouton) : ni prix, ni nom, jamais sous le focus de la manette.
- **Cachées** : toutes les autres.
- Chaque achat retire une pastille de la file : l'ex-carte « ? » devient visible, la suivante devient « ? ».

## Lignes de la fiche
| État | Affichage | Focus |
|---|---|---|
| Open | pastilles achetées + pastilles visibles, bouton de prix (et « Tout acheter ») | oui |
| Waiting (commencée, suite pas visible) | pastilles achetées, bouton « ? » ; clic : « Achète d'abord une amélioration déjà visible. » | non |
| Done | toutes les pastilles, « ✔ » | oui (comme avant) |
| Hidden (jamais commencée, rien de visible) | absente | non |

Les lignes listées sont serrées vers le haut, la carte « ? » vient dessous, puis le Coup de feu (guichet) ou l'aide de la dameuse. Les pastilles de la flèche verte (`AffordableCount`) ne comptent que les lignes Open.

## Animation (motion-design, « Carnet d'Émile »)
La ligne qui reçoit la pastille dévoilée se retourne : une couverture de papier marquée « ? » se replie vers son centre (0,05 s d'attente, 0,25 s Quad In). Réduire les mouvements (Roblox ou Confort) : simple fondu de 0,15 s. Aucune animation à l'ouverture ni en changeant d'objet (L1 / R1). Pas de son en plus : l'achat a déjà le sien. Si le bouton choisi passe en « ? », le focus va sur la ligne dévoilée, sinon sur le 1er bouton.

## Limites connues
- Affichage seulement : le serveur accepte toujours toute pastille valide.
- « Tout acheter ×n » achète d'affilée les pastilles payables de SA ligne, y compris celles encore cachées (règle du serveur, `UpgradeService.BuyAll`). Elles deviennent alors visibles puisqu'achetées. Proposition au Lead : un plafond facultatif `max` dans `StepBuyAll` si le créateur veut que « Tout acheter » s'arrête à la carte « ? ».
- **Point connu, à trancher par le créateur (noté le 2026-12-12)** : « Tout acheter » peut acheter des pastilles encore cachées (au-delà de la carte « ? »). Rien n'est changé en attendant sa décision ; si le créateur veut qu'il s'arrête à la carte « ? », voir la proposition de plafond `max` ci-dessus.
- Le niveau du bâtiment (« Niveau 2 : x / 12 ») reste affiché tel quel.
