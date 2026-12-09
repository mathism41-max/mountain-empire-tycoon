# Achats satisfaisants : côté interface (DEC-095, U1 à U11)

Statut : **généré** le 2026-12-09 (ui-ux). Source : `docs/design/ACHATS_SATISFAISANTS.md` §7 (L1 à L10, serveur) et §8 (U1 à U11, interface). Code : `src/client/UI/PurchaseJoyRules.luau` (règles pures : formats, tic, étoiles, paliers, lecture des événements), `src/client/UI/PurchaseJoy.luau` (affichage), branché dans `UI/Refonte` (le premier à lire chaque `ProgressEvent`). Tests : `tests/unit/PurchaseJoy.spec.luau` (écrits, **pas exécutés** : Studio). `stylua --check`, `rojo build` et `check_top_locals` passent. **Rien ne s'affiche tant que le serveur n'envoie pas les événements L2 à L9** : aujourd'hui aucun n'existe ; `PurchaseJoy.OnProgress` renvoie `false` pour tout autre événement, l'ancien circuit continue.

## 1. État de chaque demande

| | Demande | Interface | Attend |
|---|---|---|---|
| U1 | achat de niveau 1 : tic qui monte d'un demi-ton (6 au plus en 5 s, puis retour), vibration Small, « +37,9 M €/min » qui vole jusqu'à l'argent | **fait** (`TicStep`, `Pitch`, vol depuis `worldPosition` ou le centre) ; le pop 8 % de la carte reste dans la carte qui achète | L1, L2 (`gainCentsPerMin`, `worldPosition`) |
| U2 | compteur à 4 chiffres pendant 2 s puis format court, arrondi vers le bas | **fait** : pastille sous l'argent (`MoneyPrecise`, puis disparaît). **Pas de compteur permanent de recette** dans le HUD aujourd'hui : à décider (proposition au créateur) | champ `incomeCentsPerMin` (recette théorique après achat) dans L2/L3 |
| U3 | étoile de ligne : texte « ★ 12 · Téléski · +x €/min », arpège, vibration Upgrade | **fait** (message de niveau 2) ; l'étoile dessinée sur l'enseigne est un effet du monde | L3 (`star`, `stars`) ; enseigne : Art + Lead |
| U4 | grand palier : bandeau « Téléski · grand palier 3 : enseigne sculptée », son Star | **bandeau fait** (8 décors nommés, `GrandDecor`) ; la caméra qui se tourne vers le bâtiment est un contrôleur | L3 (`grand`) ; caméra : Lead |
| U5 | gain sous l'objet qui sort de la neige | **fait** : texte du monde au-dessus de `worldPosition` (Coin auto) | L2 (`worldPosition`) |
| U6 | gros moment : bandeau 3 à 6 s, fanfare, « Clients ×1,5 », « Refuge de la forêt · 3 / 7 », styles ; file avec 3 s d'écart, attend la fin d'une cinématique et d'un déblocage de rareté | **fait** | L5 à L8, L10 |
| U6 bis | morceaux de chalet mis en avant (« ! », première place) | **à faire** : les morceaux s'achètent par les plaques (PadGuide), pas dans le catalogue de construction ; noms des plaques corrigés (« Refuge : murs », QA M2) | liste des morceaux ouverts : attribut du serveur ou `AfterChaletState` |
| U7 | carte de ligne sans fin : part de la recette, étoiles, prochaine étoile, prochain grand palier | **règles prêtes** (`NextStarIn`, `NextGrandAt`, textes `Joy.NextStar`, `Joy.NextGrand`, `Joy.LineShare`) ; **aucune carte de ligne sans fin n'existe encore** | L3, L4 (`lineCentsPerMin`, phases dans la Config) |
| U8 | « Acheter tout » : un seul retour « 12 niveaux · +410 M €/min · 2 ★ » | **fait** (`BuyAll`) | L3 avec `levels` |
| U9 | jalon d'achats « 500e achat ! Coffre Sommet offert », sans compte à rebours | **fait** (`Milestone`) ; test : aucun texte « plus que n » | L9 |
| U10 | « Poser maintenant » après un objet de décor | **fait dans `RarityReveal`** (`canPlace` + `onPlace`) | lot coffres G3 (Lead) |
| U11 | groupe de 3 à 5 skieurs qui arrive | rien côté interface | VisitorController (Lead) |

## 2. Contrat proposé au Lead (à fixer dans `src/shared/Types/Refonte`)

Champs lus par `PurchaseJoyRules.Clean` (tout ce qui manque est ignoré, jamais inventé) :
- `kind` : `"Bought" | "EndlessLevel" | "RenownTier" | "ChaletPiece" | "ChaletStyle" | "Exception" | "EndlessPartOpened" | "PurchaseMilestone"`.
- Montants en **centimes entiers** : `gainCentsPerMin`, `incomeCentsPerMin` (ajout ui-ux pour U2), `lineCentsPerMin`.
- `moment` (1 à 3) décidé par le serveur ; à défaut, le client le déduit du `kind` (grand palier 3, étoile 2, sinon 1).
- Niveaux : `line`, `level`, `levels`, `star`, `stars`, `grand`, et si possible `starPhase` / `grandPhase` de la ligne (sinon la Config L4).
- Chalets : `chalet` **en nombre 1 à 3** (comme L6), `piece`, `count`, `total`, `opened` ; styles : `side`, `style`, `owned`, `total`. Attention : la Remote `ChaletStyle` existante parle en `"Refuge" | "Lake"` et `"Ext" | "Int"` ; l'événement L7 peut garder les nombres du §7, l'interface les lit.
- Autres : `tier`, `name`, `clientsMult`, `n`, `part`, `parts`, `chest`, `worldPosition` (Vector3).

## 3. Cas à vérifier en Play (après branchement serveur)

1. Acheter 8 niveaux en 5 s : le tic monte 6 fois puis repart du bas ; « +x €/min » vole jusqu'à l'argent ; la pastille à 4 chiffres reste 2 s.
2. Étoile : message « ★ » ; grand palier : bandeau carnet 3 à 6 s, jamais pendant une cinématique ni un déblocage de rareté ; deux gros moments d'affilée : 3 s d'écart.
3. « Acheter tout » : un seul retour.
4. Nombres énormes (au-delà de 1 Bn €/min) : jamais « inf », jamais « 1e+15 ».
5. Réduire les mouvements : pas de vol de texte, le chiffre apparaît directement.
