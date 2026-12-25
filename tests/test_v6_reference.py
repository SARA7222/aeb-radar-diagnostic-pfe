"""Unites Python et controles statiques de l'instrumentation V6.

Ce ne sont PAS des validations de MATLAB ou du vehicule reel.
"""
import re
import sys
from pathlib import Path

HERE=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(HERE/'tests'))
from reference_radar_health_v6 import RadarHealthReference, trace


def test_radar_fige_zero_detecte():
    readings=[120-2*i for i in range(20)]+[0]*60
    results=trace(readings,20)
    assert any(stuck for _, stuck in results[24:])
    assert results[-1] == (True,True)


def test_radar_fige_60_detecte():
    readings=[120-2*i for i in range(20)]+[60]*60
    results=trace(readings,20)
    assert results[-1] == (True,True)


def test_radar_normal_sans_alarme():
    results=trace([120-2*i for i in range(100)],20)
    assert not any(stuck for _,stuck in results)


def test_initial_measure_stable_pas_faux_stuck():
    results=trace([120,118,116,114,112,110],20)
    assert not any(stuck for _,stuck in results)


def test_radar_stable_mais_aucun_rapprochement():
    results=trace([120]*100,0)
    assert not any(health for health,stuck in results)


def test_radar_stable_meme_vitesse():
    results=trace([120]*100,0)
    assert not any(stuck for _,stuck in results)


def test_panne_courte_deux_echantillons_pas_persistent():
    results=trace([120,118,116,0,0,110,108,106],20)
    assert not any(stuck for _,stuck in results)


def test_jump_signal_visible_meme_sans_stuck():
    m=RadarHealthReference(120)
    health,stuck=m.step(20,20,True)
    assert health and not stuck


def test_reprise_apres_panne():
    readings=[120-2*i for i in range(10)]+[0]*10+[80,78,76,74,72]
    r=trace(readings,20)
    assert any(stuck for _,stuck in r[14:20])
    assert r[-1]==(False,False)


def test_seuil_closing_threshold_strict():
    m=RadarHealthReference(40)
    r=[m.step(40,2.0) for _ in range(8)]
    assert not any(s for _,s in r)


def test_builder_has_protected_v5_and_compilation():
    s=(HERE/'BUILD_AEB_V6.m').read_text()
    assert 'save_system(old,out)' in s
    assert 'set_param(mdl,\'SimulationCommand\',\'update\')' in s
    assert 'source V5' not in s.lower() or 'Radar_Jump_Hold' in s
    assert "[mdl '/Fault_Mask']" in s
    # Le masque de defaut ne se branche pas sur le moniteur lui-meme.
    assert "connect(mdl,[mdl '/Fault_Mask'],1,sub" not in s


def test_builder_contains_critical_blocks_and_port_repair():
    s=(HERE/'BUILD_AEB_V6.m').read_text()
    for token in ['Radar_Health_Monitor','Three_Consecutive_Samples',
                  'Radar_Temporal_Gate',"sprintf('/Radar_Jump_Memory_%d',k-1)"]:
        assert token in s
    assert 'for k=3:5' in s


def test_campaign_has_26_scenarios_and_danger_labels():
    s=(HERE/'matlab'/'run_sil_AEB_V6.m').read_text()
    names=re.findall(r"\bsc\('([^']+)'",s)
    assert len(names)==26
    assert len(set(names))==26
    for name in ['18_PANNE_PROLONGEE','21_RADAR_ZERO_FIGE_6S',
                 '22_RADAR_60M_FIGE_6S','24_VITESSES_EGALES',
                 '26_ZERO_FIGE_SANS_CLOTURE']:
        assert name in names
    assert 'DANGER_AVEC_DIAGNOSTIC' in s
    assert "'LIMITE_OBSERVABILITE'" in s
    for nm in ['radar_stuck_persistent','radar_health_fault',
               'sensor_available','fault_injected']:
        assert nm in s


def test_files_and_baseline_zip_valid():
    import zipfile
    p=HERE/'base_v5'/'AEB_PFE_V5_SIL.slx'
    assert p.exists()
    with zipfile.ZipFile(p) as z:
        assert 'simulink/systems/system_root.xml' in z.namelist()
    for p in ['START_HERE_V6.m','AFFICHER_COURBES_V6.m',
              'VERIFIER_MODELE_V6.m','VALIDATION_CAN_V6.m',
              'docs/EXIGENCES_V6.csv']:
        assert (HERE/p).is_file()


def test_validation_can_v6_lance_la_campagne_v6():
    s=(HERE/'VALIDATION_CAN_V6.m').read_text()
    assert 'can_campaign_v6.py' in s and 'can_campaign_v5.py' not in s
