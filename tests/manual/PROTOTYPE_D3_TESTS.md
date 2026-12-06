# Prototype D3 : checklist du propriétaire (manette PS5, puis clavier) · QA, 2026-12-06, commit 1a1e7b2
Place de test privée MET_Sandbox seulement. Coche [x], note ce qui gêne. Les numéros (C1…C16) renvoient au GDD §8. Durée : ~25 min manette, ~10 min clavier.
**Repartir de zéro** : aucune commande de remise à zéro n'existe (demandée au développeur). Contournement, non essayé par le QA : Paramètres du jeu > Sécurité > décocher « Enable Studio Access to API Services », puis Play. La sortie doit afficher « données en MÉMOIRE » et le solde 180,00 € : rien n'est sauvegardé, ta station `_DEV` reste intacte. Recoche la case avant la partie C.
**A. Manette PS5 seule, partie neuve** (chronomètre lancé à l'apparition)
1. [ ] Arrivée : « 180,00 € » et « Trace ta piste » se lisent sans effort ; location, café, décorations grisés (C1, C12).
2. [ ] Triangle ouvre/ferme Construire, croix gauche/droite change d'élément, Rond quitte ; caméra de construction : stick gauche, zoom L2/R2 (C15).
3. [ ] Piste : Croix pose les points du haut vers le bas, L1 retire le dernier, R1 valide. Prix et couleur visibles en direct ; un point hors couloir ou qui remonte rend l'aperçu ROUGE avec une raison compréhensible (C2).
4. [ ] Piste achetée en moins d'1 min (temps : ___) ; débit = prix affiché (C2, C14).
5. [ ] Téléski : Croix gare du bas puis du haut, L1 reprend la gare du bas ; aperçu rouge si trop court ou hors couloir ; à la pose, ouverture annoncée clairement (C3).
6. [ ] Premier skieur visible en moins de 30 s ; « +5,00 € » flotte à la gare (C3, C5).
7. [ ] Bulle « Pas de skis à louer ! » lisible à la distance normale de caméra, et on comprend quoi faire (C5).
8. [ ] Location puis café (L1/R1 pivotent, Croix pose) ; heure où les 4 éléments sont achetés : ___ (cible 7:16, max 10:00) (C14).
9. [ ] « J'ai froid, un chocolat ? » avant le café et plus après ; « Super piste ! » ou « Trop d'attente… » vues au moins une fois (C5).
10. [ ] Jamais plus de 15 skieurs affichés ; une file au téléski se voit quand elle existe (C8).
11. [ ] Réputation visible ; à 1 étoile : message, +40 €, décoration offerte posée à 0 € (C9, C10).
12. [ ] Croix haut sur le téléski : 150 €, panneau « NIV. 2 » ; nouvel appui : refus compréhensible, solde inchangé (C16).
13. [ ] Carré maintenu sur une décoration : confirmation puis remboursement affiché (0 € si offerte) (C10).
14. [ ] Ressenti des 10 premières minutes : un moment sans rien à faire ou à comprendre ? Où : ___ · Note sur 5 : ___
15. [ ] Aucune touche clavier ni souris pendant toute la partie A ; jamais besoin d'un autre joueur (C15).
**B. Clavier et souris** (même partie)
16. [ ] B ouvre Construire, ←/→ change d'élément, clic gauche ou Entrée pose, X annule, Suppr maintenu démolit, U améliore, ZQSD + R/F caméra ; la lettre affichée pour pivoter correspond bien à ton clavier AZERTY (A / E).
17. [ ] L'aperçu suit la souris ; un clic sur le HUD ne pose rien.
18. [ ] Démolir puis reposer la location : remboursée, pas de 2e prime de 15 € (C7, C10).
19. [ ] Anti-blocage : piste de 150 m, tout dépenser en décorations, démolir la piste, rouvrir sans aide (C11).
20. [ ] Station fermée (piste démolie) 2 min chronométrées : le solde ne bouge pas (C6).
**C. Persistance** (case API recochée, ta station construite)
21. [ ] Noter solde, réputation, étoiles ; quitter 10 min ; revenir : tout identique, rien gagné hors ligne ; piste, gares, bâtiments, niveaux, décorations au même endroit (C6, C7, C13).
**Non vérifiable à l'œil aujourd'hui** : C4 (perches par minute), car les perches sont fixes (greybox). Requêtes forgées de C16 : vérifiées côté serveur par le QA et le Studio Director, ici seulement le refus visible.
