---
paths:
  - "src/**/*.luau"
  - "tests/**/*.luau"
---
# Code Luau
- Applique la skill `roblox-luau-standards` et, pour tout code réseau/achat/sauvegarde, `roblox-security-review`.
- `--!strict` en tête de chaque fichier, avec le propriétaire du module en commentaire.
- Le serveur est l'autorité. Le client n'envoie que des intentions.
- N'écris pas dans un module dont tu n'es pas propriétaire (`.claude/rules/file-ownership.md`).
