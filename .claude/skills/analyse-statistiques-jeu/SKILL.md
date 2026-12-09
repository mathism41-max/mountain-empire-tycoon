---
name: analyse-statistiques-jeu
description: Lecture et analyse des statistiques de Mountain Empire Tycoon après le lancement (Creator Analytics Roblox : engagement, rétention J1/J7/J30, entonnoir des 10 premières minutes, économie, monétisation, performance, événements personnalisés) et propositions de réajustements chiffrées. À utiliser pour un bilan de chiffres, une baisse de rétention ou de revenus, un entonnoir qui perd des joueurs, un déséquilibre économique observé, ou pour auditer les événements analytics du code.
---

# Analyse des statistiques du jeu

Règle d'or : **on observe, on explique, on propose ; on ne change rien sans le « oui » du créateur.** Toute proposition chiffrée passe ensuite par l'agent économie (simulateurs `tools/validation/economy*.py`) ou l'agent concerné.

## 1. Sources de données (par ordre de fiabilité)
1. **Tableaux de bord Roblox intégrés** (Creator Hub > Analytics), déjà collectés, ne jamais les ré-instrumenter :
   Engagement (DAU, nouveaux joueurs, CCU, temps de session, rétention de 1re session à 5 et 10 min), Rétention (J1, J7, J30, cohortes), Monétisation (Robux, conversion, ARPPU, ARPDAU), produits et passes, Acquisition (sources : accueil, recherche, classements, pubs, taux de jeu qualifié), Performance (plantages, FPS, mémoire), Rapport d'erreurs.
2. **Événements du jeu** (AnalyticsService, serveur seulement) : économie (`LogEconomyEvent`), entonnoir d'accueil (`LogOnboardingFunnelStepEvent`), autres entonnoirs (`LogFunnelStepEvent`), personnalisés (`LogCustomEvent`).
3. **API Open Cloud « Analytics Query » (bêta, vue le 2026-12-09)** : `https://apis.roblox.com/analytics-query-api/v1/universes/{UniverseId}/metrics` (DAU, revenus, rétention, par plateforme, pays, âge ; requêtes longues = opérations à interroger). Clé avec la permission `universe.analytics:read`, créée par le créateur, gardée dans une variable d'environnement (jamais dans un fichier ni un journal). Revérifier la doc (https://create.roblox.com/docs/cloud/guides/analytics) avant usage : l'API change.
4. **Exports fournis par le créateur** (CSV, captures d'écran des tableaux) déposés dans `docs/analytics/donnees/`. Claude n'a pas d'accès direct au compte : sans export ou API vérifiée, il n'invente aucun chiffre.
5. **Journaux serveur** (anomalies `[Economy]`, `[Offline]`, etc.) et simulateurs : servent à comparer le réel au prévu.

Limites Roblox à respecter (par place, à revérifier avec la skill Roblox `rbx-instrument-analytics` avant toute instrumentation) : 10 monnaies, 10 entonnoirs (dont 1 pour l'accueil), 100 noms d'événements personnalisés, 3 champs personnalisés par événement, 8 000 combinaisons de valeurs, débit global 120 + 20 × CCU requêtes/min (au-delà, perte silencieuse : regrouper les événements fréquents), données gardées 90 jours, graphiques visibles ~24 h après le 1er événement.

## 2. Méthode d'un bilan
1. **Contexte** : date, version publiée, changements récents (`docs/Decisions.md`), événements (mise en avant, pub, vacances). Pas de conclusion sur moins de ~7 jours ou quelques centaines de joueurs : le dire.
2. **Santé** dans cet ordre : performance et erreurs → rétention de 1re session (5/10 min) → entonnoir d'accueil étape par étape → J1/J7/J30 → temps de session → économie → monétisation → acquisition.
3. **Comparer à la cible** : cibles du GDD et d'`ARGENT_QUI_ACCELERE.md` (attente entre achats, revenu par minute aux repères, fin du contenu ~29 h) ; repères du genre (à citer avec leur source et leur date, jamais de mémoire).
4. **Trouver la cause** : une baisse se localise (quelle étape, quelle plateforme : PS5/console, PC, mobile ; nouveaux ou anciens joueurs ; quelle version) avant d'être expliquée. Distinguer corrélation et cause ; proposer un test (A/B via ConfigService si disponible, voir `rbx-configs-experimentation`).
5. **Proposer** au plus 3 réajustements classés par gain attendu / risque / coût, chacun avec : chiffre observé, cible, changement précis (fichier ou valeur), agent qui le fera, comment on mesurera l'effet et dans combien de jours.

## 3. Économie observée
- Comparer les flux réels (sources et puits par `transactionType`) à la courbe B du simulateur ; signaler toute stratégie dominante, tout solde proche de 2^53 / MaxCents, toute anomalie `largeCredit` / `earnRate` répétée.
- D11 reste absolue : jamais proposer de vendre un multiplicateur d'argent ; DEC-093 : boosts seulement gagnés. Toute idée de monétisation est une décision du créateur.

## 4. Audit de l'instrumentation
Lister les événements présents dans `src/` (recherche `AnalyticsService`), ce qui manque pour répondre aux questions du bilan, et un plan d'événements compatible avec les limites (§1). Le code est écrit par le Lead Luau, jamais par l'analyste. Ne pas dupliquer un tableau intégré. Aucune donnée personnelle dans les champs (pas de nom, pas de texte libre).

## 5. Rapport
`docs/reports/stats-<date>.md` : résumé en 5 lignes pour le créateur (en français simple), tableau des chiffres avec source et période, causes probables avec niveau de confiance, propositions (§2.5), données manquantes. Statut honnête : « chiffres lus dans <source> le <date> » ou « estimation ».

## 6. Lien avec l'agent « vitrine du jeu » (demande du créateur, 2026-12-09)
L'agent qui fera, le moment venu, les miniatures, l'icône, les vidéos, le titre et la description du jeu travaille à partir des chiffres de l'analyste. Les sous-agents ne se parlent pas directement : le Studio Director enchaîne analyste → vitrine → analyste. Le lien passe par un fichier :
- **`docs/analytics/VITRINE.md`** (écrit par l'analyste à chaque bilan) : impressions et taux de clic de la page du jeu, taux de jeu qualifié (Acquisition), sources des nouveaux joueurs, rétention de 1re session à 5 et 10 min (une miniature qui promet autre chose que le jeu fait cliquer puis partir), résultats des tests de miniatures si Roblox en propose (vérifier l'outil disponible dans le Creator Hub avant d'en parler), par plateforme. Pour chaque élément de la vitrine : garder / changer / tester, avec la raison chiffrée.
- L'agent vitrine lit ce fichier avant toute nouvelle miniature, vidéo ou description, et note ce qu'il a changé et à quelle date dans `docs/analytics/VITRINE_CHANGEMENTS.md`, pour que l'analyste mesure l'effet 7 jours après.
- Rien n'est publié sur la page du jeu sans le « oui » du créateur.
