# Inspection des animaux du Creator Store (DEC-097 point 7), 2026-12-09

Statut : exécuté dans Studio (MET_Sandbox, zone `MET_ImportStaging`), modèles retirés après inspection, place sauvegardé (version 363). Accord du créateur : « oui pour l'art pour le reste » (10:36 UTC).

Recherche (gratuit, Creator Store) : aucun chamois, bouquetin ni marmotte utilisable ; résultats « oiseaux animés » = comptes à noms aléatoires et titres remplis de mots-clés (rejetés sans insertion).

| Modèle | Asset ID | Contenu | Verdict |
|---|---|---|---|
| « [HQ] Animal NPCs » (Roblox_Assetss) | 140244917605086 | 7 animaux en blocs (élan, cerf, renard, coyote, rat, lapin, ours), 23 scripts, animation par Motor6D | **Rejeté : porte dérobée.** `Deer NPC.Torso.Neck.ReadMe` (« All malicious stuff has been removed ») cache `Link.MeshScript` qui, sur un vrai serveur, fait `require(script.Parent.MaxValue)` avec MaxValue = 73613976383779 (code extérieur chargé). Ne jamais réinsérer. |
| « Fox » (Zeriten, 2015) | 270800922 | 31 Parts en blocs, aucun script, aucune animation | Rejeté : statique, style hors Art Bible |
| « Owl » (cube3D) | 74788540250261 | ProceduralModel stylisé en primitives, 3 ModuleScripts de génération, aucune animation | Rejeté : statique, style hors Art Bible |

Conclusion : le Creator Store gratuit n'a pas d'animaux alpins animés de qualité suffisante. Solution de repli prévue par le point 7 : modèles faits par l'Art (planche 163) et animations faites gratuitement, avec l'accord du créateur.
