# AEB PFE V6 : diagnostic de radar figé (simulation SIL)

Démonstrateur pédagogique. Installation et lancement : voir [README_DEMARRAGE.md](README_DEMARRAGE.md).

```bash
pip install pytest
pytest -q tests                  # logique de référence en Python
python can/can_campaign_v6.py    # 9 tests CAN hors ligne
```

Le modèle Simulink V6 se génère dans MATLAB avec `START_HERE_V6`.

## Limite connue : fausse alarme possible à faible vitesse de rapprochement

Le moniteur compare la variation radar sur 0,1 s à 0,25 m dès que le rapprochement dépasse 2 m/s.
Entre 2 et 2,5 m/s, un radar sain varie de 0,20 à 0,25 m par échantillon : il peut donc être déclaré figé.
Les scénarios actuels ne couvrent pas cette plage. Seuils à revoir puis à valider dans MATLAB.
