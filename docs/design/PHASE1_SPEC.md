> **EN PAUSE depuis le 2026-12-06 (DEC-008)** : document gardé tel quel, plus mis à jour. Les décisions D1 à D8 de `docs/Decisions.md` priment sur son contenu.

# Spécification fonctionnelle — Phase 1 : parcelles, données joueur, économie de base

Propriétaire : game-designer · Dernière mise à jour : 2026-12-06 · Statut : **v0.1 — proposée, à valider par le Studio Director**
Références : `docs/GDD.md`, `docs/Decisions.md` (DEC-006 : euro €, hiver permanent), `docs/ROADMAP.md`.
Hors périmètre : construction libre (phase 2), pistes et remontées jouables (phase 3), visiteurs (phase 4), employés (phase 5).

Les valeurs chiffrées marquées « indicatif » sont des fourchettes. Les valeurs finales sont fixées par l'economy-designer dans `docs/ECONOMY_DESIGN.md`. Tout calcul d'argent est fait par le serveur.

---

## 1. Parcelles
Piliers : Construction (socle), Multijoueur/social (voisinage visible).
Objectif joueur : arriver directement chez soi, sur « sa » station, et voir les stations des autres joueurs à côté.
Déblocage : immédiat, à l'arrivée.

Règles :
- **6 parcelles par serveur**, taille maximale du serveur = 6 joueurs. Il y a donc toujours une parcelle libre pour un joueur qui rejoint.
- À l'arrivée, le serveur attribue la première parcelle libre (ordre fixe 1 à 6). Le joueur n'a rien à choisir.
- Une fois les données chargées, la station héritée est reconstruite selon l'état sauvegardé, puis le joueur apparaît sur le point d'apparition de sa parcelle (devant le guichet).
- À chaque réapparition (mort, chute), le joueur réapparaît sur sa parcelle.
- Au départ : sauvegarde finale, puis la parcelle est vidée (retour à l'état neutre : terrain enneigé vide) et redevient libre.
- La parcelle porte le nom du joueur (panneau d'entrée) pour être identifiable par les voisins.
- Phase 1 : un joueur ne peut rien modifier sur la parcelle d'un autre. Les visites et la coopération sont en phase 8.

États d'une parcelle : `Libre` → `Réservée` (joueur arrivé, données en chargement) → `Occupée` (station affichée) → `Libération` (sauvegarde + nettoyage) → `Libre`.

Contenu initial — la station héritée (presque abandonnée) : descriptions fonctionnelles, sans modèle final (l'Art Director et le 3D Artist en décident).

| Élément | Description d'état « abandonné » | Rôle en phase 1 |
|---|---|---|
| Guichet des forfaits | Cabane en bois, volet cloué, enseigne effacée | Point d'apparition ; premier élément à réparer (tutoriel) |
| Buvette d'altitude | Petit chalet, vitres givrées, cheminée éteinte | Source de revenu |
| Cabane de location | Râteliers vides, porte qui bat au vent | Source de revenu |
| Vieux téléski | Pylônes penchés, câble au sol, gare fermée | Source de revenu et décor ; **non utilisable** avant la phase 3 |
| Parking enneigé | Neige non déblayée, panneau tombé | Multiplicateur léger de revenu |
| Panneau d'entrée de la station | Bois fendu, nom illisible | Cosmétique ; affiche le nom du joueur une fois réparé |

## 2. Données joueur
Piliers : tous (socle technique).
Objectif joueur : retrouver sa progression intacte à chaque connexion.

Données sauvegardées en phase 1 :

| Champ | Contenu |
|---|---|
| `schemaVersion` | Entier, version du schéma (départ : 1) ; permet les migrations |
| `euros` | Solde actuel (entier, ≥ 0) |
| `stations.heritage.elements` | Pour chaque élément du tableau §1 : niveau d'état (0, 1 ou 2) |
| `stats.totalEarned` | Total des euros gagnés depuis la création |
| `stats.totalSpent` | Total des euros dépensés |
| `stats.playTimeSeconds` | Temps de jeu cumulé |
| `stats.sessionCount` | Nombre de sessions |
| `createdAt` | Horodatage de création du profil (serveur, UTC) |
| `lastSavedAt` | Horodatage de la dernière sauvegarde (sert au calcul hors ligne) |
| `lastLogoutAt` | Horodatage de la dernière déconnexion propre |
| `tutorial.step` | Étape atteinte du tutoriel de phase 1 |

Règles :
- Nouveau joueur : profil par défaut (solde de départ indicatif 100–300 €, tous les éléments au niveau 0, `tutorial.step = 0`).
- Sauvegarde automatique périodique (indicatif : toutes les 60–120 s), à chaque achat, au départ du joueur et à la fermeture du serveur.
- Un profil ouvert sur un serveur est verrouillé : un autre serveur ne peut pas l'écraser (détail technique : lead-luau-developer).
- **Si le chargement échoue** : nouvelles tentatives automatiques (indicatif : 3 essais sur ~10 s) avec un message « Chargement de ta station… ». En cas d'échec final, le joueur est renvoyé avec un message clair (« Tes données n'ont pas pu être chargées, elles sont intactes. Réessaie dans un instant. »). **Aucune sauvegarde n'est jamais écrite pour un profil qui n'a pas été chargé**, pour ne pas écraser une vraie progression par un profil vide.
- Un `schemaVersion` inconnu (plus récent) est traité comme un échec de chargement.

## 3. Économie de base
Piliers : Gestion (principal), Construction (remise en état visible).
Objectif joueur : voir sa station revivre élément par élément et son revenu augmenter.

Boucle de phase 1 : revenu passif → achat d'une remise en état → l'élément change visiblement d'aspect → revenu passif plus élevé → achat suivant.

Règles :
- Chaque élément a 3 niveaux : **0 Abandonné**, **1 Remis en état**, **2 Rénové**. Pas de retour en arrière.
- Revenu passif = somme des revenus des éléments, multiplié par le bonus du parking. Versé par le serveur à intervalle régulier (indicatif : toutes les 1–5 s, affiché en €/min).
- Un revenu de base minimal existe même tout à 0 (la station « vivote ») pour qu'aucun joueur ne soit bloqué.
- Pour acheter : le joueur s'approche de l'élément et utilise une invite d'interaction (ProximityPrompt) qui indique le coût et l'effet. Pas d'achat dans un menu seul (anti-pattern).
- Achat refusé si solde insuffisant, avec indication du montant manquant et du temps estimé pour l'obtenir.
- L'ordre d'achat est libre (aucun prérequis entre éléments), sauf le guichet niveau 1 imposé par le tutoriel.

Effets qualitatifs et fourchettes indicatives :

| Élément | Niv. 1 : coût / effet | Niv. 2 : coût / effet |
|---|---|---|
| Revenu de base (rien de réparé) | — | ~5–15 €/min |
| Guichet | 50–150 € ; + revenu modéré, débloque l'affichage du revenu | 400–800 € ; + revenu modéré |
| Buvette | 150–400 € ; + revenu moyen | 1 000–2 500 € ; + revenu fort |
| Cabane de location | 300–700 € ; + revenu moyen | 2 000–4 000 € ; + revenu fort |
| Vieux téléski | 800–1 500 € ; + revenu fort (gare rouverte, décor animé si possible) | 4 000–8 000 € ; + revenu très fort |
| Parking | 200–500 € ; multiplicateur ×1,05–1,10 | 1 500–3 000 € ; ×1,15–1,25 |
| Panneau d'entrée | 20–80 € ; cosmétique (nom du joueur) | — (un seul niveau) |

Cible de rythme (indicatif) : tous les éléments au niveau 2 en 45–90 min de jeu actif. L'economy-designer valide ou corrige.

## 4. Revenus hors ligne
Décision : **oui**, avec plafond.
- Au retour, le serveur calcule : `durée = maintenant − lastSavedAt`, plafonnée (indicatif : 2–8 h), × revenu/min au moment du départ × taux hors ligne (indicatif : 25–50 %).
- Durée négative ou incohérente (horloge) : gain hors ligne = 0.
- Gain versé une seule fois, affiché dans un message de bienvenue (« Pendant ton absence, ta station a rapporté X € »).
- Pas d'accélération payante en Robux en phase 1.

## 5. Ce que voit le joueur (HUD minimal)
- Solde en euros, format `12 450 €` (espace pour les milliers, symbole après), mis à jour à chaque versement.
- Revenu actuel en `€/min`.
- Retour visuel bref à l'achat (texte flottant « −150 € », élément qui change d'aspect).
- Message de chargement, message de bienvenue hors ligne, message d'erreur de chargement.
- Une indication du prochain objectif du tutoriel (une ligne).
Le design final de l'interface revient à l'ui-ux-designer (`docs/ui/`), dans le style de l'Art Bible §15.

## 6. Tutoriel de phase 1 (minimal)
1. « Bienvenue dans ta station héritée » → flèche vers le guichet. 2. Réparer le guichet (le solde de départ suffit). 3. « Ton revenu augmente » (le HUD €/min s'illumine). 4. « Remets la buvette en état ». Fin. Étape sauvegardée ; tutoriel non rejoué pour un joueur existant.

## 7. Cas limites
- Le joueur part pendant le chargement : la parcelle est libérée, rien n'est sauvegardé.
- Le joueur part juste après un achat : l'achat est sauvegardé (sauvegarde à l'achat + au départ).
- Double clic ou deux requêtes d'achat simultanées : un seul achat appliqué.
- Requête client forgée (élément inexistant, niveau déjà acquis, coût falsifié) : refusée, le coût vient du serveur.
- Fermeture du serveur : sauvegarde de tous les joueurs présents avant l'arrêt.
- Le même joueur rejoint un autre serveur alors que l'ancien sauvegarde encore : le verrou impose d'attendre la fin de la sauvegarde (pas de perte ni de duplication d'euros).

## 7 bis. Interactions, Config et anti-frustration
- Interactions : parcelles ↔ données (reconstruction de la station au chargement) ; économie ↔ données (solde, niveaux) ; économie ↔ HUD ; tutoriel ↔ économie (étapes validées par les achats).
- Config (à créer par le lead-luau-developer, valeurs par l'economy-designer) : nombre de parcelles, liste des éléments, coûts et revenus par niveau, multiplicateurs du parking, revenu de base, intervalle de versement, intervalle de sauvegarde, plafond et taux hors ligne, solde de départ.
- Anti-frustration : revenu de base jamais nul ; temps estimé affiché quand le solde manque ; aucune attente sans action possible (toujours un élément abordable dans les 2–3 min, indicatif) ; aucune progression liée aux Robux.

## 8. Critères d'acceptation (testables par le QA)
1. Un joueur qui rejoint un serveur non plein reçoit une parcelle libre et apparaît dessus en moins de 5 s (hors latence réseau anormale).
2. Avec 6 joueurs, chacun a une parcelle distincte ; aucune parcelle n'est attribuée deux fois.
3. Quand un joueur part, sa parcelle est vide et marquée libre en moins de 10 s ; un nouveau joueur peut la recevoir.
4. Un nouveau joueur voit la station héritée avec les 6 éléments au niveau 0 et le solde de départ.
5. Après réapparition, le joueur est sur sa propre parcelle.
6. Le HUD affiche le solde au format `X XXX €` et le revenu en `€/min` ; le solde augmente sans action du joueur.
7. Acheter un niveau avec un solde suffisant débite exactement le coût configuré, change l'aspect de l'élément et augmente le revenu affiché.
8. Acheter avec un solde insuffisant ne débite rien et affiche le montant manquant.
9. Deux requêtes d'achat envoyées en même temps n'appliquent qu'un seul achat.
10. Une requête d'achat forgée (élément inconnu, niveau déjà possédé, niveau > 2) est refusée sans changement du solde.
11. Après déconnexion puis reconnexion, solde (± revenu hors ligne), niveaux des éléments et étape du tutoriel sont identiques.
12. Après une absence de durée D, le gain hors ligne vaut `min(D, plafond) × revenu/min × taux` (tolérance 1 €) et n'est versé qu'une fois.
13. Si le chargement des données est simulé en échec, le joueur reçoit le message d'erreur et le profil stocké n'est pas modifié.
14. Le profil sauvegardé contient `schemaVersion`, `createdAt`, `lastSavedAt` et les champs du §2.
15. À la fermeture du serveur, les données de tous les joueurs présents sont sauvegardées.
16. Le vieux téléski ne transporte aucun joueur en phase 1, à tous les niveaux.

## 9. Hypothèses prises (à confirmer par le Studio Director, non bloquantes)
- H1 : 6 parcelles et 6 joueurs max par serveur.
- H2 : 3 niveaux par élément (0, 1, 2) ; 6 éléments hérités.
- H3 : en cas d'échec de chargement, renvoi du joueur plutôt que jeu non sauvegardé.
- H4 : revenus hors ligne activés, plafonnés et à taux réduit.
- H5 : une seule station par joueur en phase 1 (champ `stations.heritage` prévu pour en ajouter d'autres plus tard).

## 10. Questions ouvertes pour le propriétaire
Aucune bloquante pour la phase 1.
