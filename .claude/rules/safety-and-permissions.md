# Sécurité des opérations (Partie 9 du prompt maître)

## Autorisé sans demander
Lecture de fichiers, analyse de code, documentation, création de scripts, tests locaux sans conséquence, corrections réversibles, création de branches Git.

## Demander l'accord du propriétaire avant
- Suppression importante, modification destructive, réécriture massive.
- Modification de secrets.
- Modification de données de production (DataStores de production, place publié).
- Publication Roblox, mise en ligne d'une version.
- Dépenses, achats, création de produits Robux / gamepass.
- Modification de permissions externes (groupe Roblox, collaborateurs, clés Open Cloud).
- Modification du place ouvert dans Roblox Studio via MCP (insertion, suppression, exécution de Luau qui modifie le DataModel).

## Toujours
- Aucun mot de passe ni clé API dans les fichiers du projet ni dans les logs. Les clés Open Cloud restent dans les variables d'environnement ou le gestionnaire de l'utilisateur.
- Environnement de test séparé de la production (DataStores suffixés `_DEV`, place de test distinct).
- Aucun contenu copié d'autres jeux (scripts, modèles, cartes, interfaces, sons).
