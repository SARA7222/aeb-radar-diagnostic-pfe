# AEB PFE V6 — Diagnostic de radar figé, simulation SIL

## Objectif exact

La V6 **copie le modèle V5 corrigé**, puis ajoute un sous-système `Radar_Health_Monitor` qui détecte une distance radar anormalement stable **malgré une vitesse de rapprochement significative**. Il ne dépend **pas** du signal `Fault_Mask` (vérité d'injection) pour décider si la mesure est défaillante. Ce dernier sert uniquement à noter les essais et est exporté dans les CSV.

**La logique TTC et AEB n'est pas modifiée.** Lorsqu'une panne prolongée entraîne un danger, le rapport conserve explicitement le statut de danger. Cette version est un démonstrateur pédagogique hors véhicule réel, et non une solution de freinage certifiée.

## Installation — exactement dans cet ordre

1. Extraire `AEB_PFE_V6_DIAGNOSTIC_COMPLET.zip` dans un **nouveau** dossier, sans écraser la V5.
2. Ouvrir MATLAB (avec Simulink) et utiliser **Current Folder** pour ouvrir `AEB_PFE_V6_DIAGNOSTIC`.
3. Dans la **Command Window** :

   ```matlab
   START_HERE_V6
   ```

   Au premier lancement, cette commande construit `AEB_PFE_V6_SIL.slx`. Elle cherche prioritairement la **V5 corrigée sur ton ordinateur**, à son emplacement habituel dans `Downloads`. Sinon elle utilise la copie V5 incluse dans `base_v5` et corrige les trois entrées connues de `Radar_Jump_Hold`.

4. Si le message indique **« V6 construite et compilée »**, lancer :

   ```matlab
   VERIFIER_MODELE_V6
   VALIDATION_AEB_V6
   ```

5. Après les simulations, voir les courbes :

   ```matlab
   AFFICHER_COURBES_V6('18_PANNE_PROLONGEE')
   AFFICHER_COURBES_V6('21_RADAR_ZERO_FIGE_6S')
   AFFICHER_COURBES_V6('24_VITESSES_EGALES')
   ```

6. Pour les **9 tests CAN hors ligne** (Python présent dans le PATH) :

   ```matlab
   VALIDATION_CAN_V6
   ```

## Dossiers et fichiers importants

- `BUILD_AEB_V6.m` : construction du nouveau fichier `.slx` depuis la V5 originale.
- `AEB_PFE_V6_SIL.slx` : **généré dans MATLAB lors du premier démarrage**, pas pré-validé dans ce ZIP.
- `VERIFIER_MODELE_V6.m` : vérification des connexions après génération.
- `matlab/run_sil_AEB_V6.m` : 26 scénarios et métriques de diagnostic.
- `results/matlab/SIL_RAPPORT_V6.csv` : bilan généré après simulation MATLAB.
- `results/matlab/21_RADAR_ZERO_FIGE_6S.csv` : signaux temporels d'un scénario important.
- `docs/EXIGENCES_V6.csv` : exigences et limites.
- `can/` : protocole CAN pédagogique XOR et 9 tests **indépendants** de Simulink. Le script V6 est une réédition sans ajout de protocole par rapport à la V5.
- `base_v5/` : secours V5 original, **non corrigé**; le constructeur peut réparer la connexion ancienne.

## Equations et hypothèses de diagnostic

Toutes les 0,1 secondes, le moniteur teste si :

- la variation absolue entre deux distances radar échantillonnées est <= **0,25 m** ;
- la vitesse de rapprochement ego - cible est > **2 m/s** ;
- ces deux conditions sont vraies sur **3 échantillons consécutifs**.

Cette condition produit `Stuck_Persistent`. Le signal `Health_Fault` est `Radar_Jump_Hold OR Stuck_Persistent`. Le radar filtré est déclaré temporellement invalide pendant que ce signal reste à 1, et `sensor_available` est calculé comme **radar_valid AND NOT Health_Fault**. Le signal de vérité `fault_injected` n'entre **pas** dans ce calcul.

**Hypothèse / limite d'observabilité :** si la vitesse relative est nulle, une distance stable est normale ; un capteur figé ne peut pas être identifié par cette seule règle. Les scénarios 24 et 26 vérifient cette distinction. Le seuil et les trois échantillons ne sont **pas des valeurs constructeur**.

## Critères importants

- `DANGER_AVEC_DIAGNOSTIC` : le moniteur a repéré la panne, **mais une collision simulée reste présente** : **ce n'est pas un PASS sûreté**.
- `DANGER_ET_DIAGNOSTIC_ECHEC` : collision et détection insuffisante.
- `PASS_DIAGNOSTIC_PERSISTANT` : critère de détection satisfait en l'absence de collision.
- `LIMITE_OBSERVABILITE` : aucune conclusion sûre possible avec cette mesure seule.
- `ERREUR_MATLAB` : une simulation a échoué ; lire le détail d'erreur dans le CSV.

**Important :** le résultat du scénario 18 V5 utilisé dans l'injection est **−5 mètres**, pas 0. Le scénario 21 V6 ajoute une injection explicite de **0 m** pour examiner un capteur figé à zéro. Les courbes des deux essais ne sont pas interchangeables.

## Vérification honnête

Le ZIP, les scripts et les tests Python peuvent être inspectés hors MATLAB. **La génération du `.slx` V6, sa compilation et ses 26 scénarios nécessitent MATLAB sur ton PC.** Si une erreur de construction apparaît, copier le message MATLAB complet, notamment le bloc et la ligne concernés. Ne pas modifier ni écraser le modèle V5 qui fonctionne déjà.
