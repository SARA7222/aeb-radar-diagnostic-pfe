# Vérifications réalisées sur les fichiers V6

- Le ZIP contient une source V5 `.slx` en secours, et un constructeur MATLAB qui préfère automatiquement la V5 locale corrigée, sans modifier l'original.
- `BUILD_AEB_V6.m` crée un nouveau modèle sous le nom `AEB_PFE_V6_SIL.slx`, répare les entrées de `Radar_Jump_Hold` si nécessaire, puis installe un sous-système **Radar_Health_Monitor**. La logique AEB/TTC d'origine reste identique.
- Dix-huit tests Python (dont quatre sur les diagnostics CAN) indépendants vérifient la logique de référence radar, les cas sans faux positifs et la présence des fichiers/blocs/scripts attendus. Ils ne compilent pas un modèle Simulink.
- La campagne CAN hors ligne Python comporte neuf cas diagnostiques, indépendants de MATLAB et du freinage physique.
- Le générateur `.m` et la campagne SIL V6 n'ont **pas été exécutés dans MATLAB dans cet environnement** ; leurs 26 simulations restent à compiler et à tester sur le PC utilisateur.
- Les exigences et les limites du détecteur sont dans `EXIGENCES_V6.csv`. Le diagnostic ne permet pas, à lui seul, d'éviter les collisions constatées précédemment.
