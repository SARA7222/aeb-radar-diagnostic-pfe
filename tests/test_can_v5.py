"""Tests pour la campagne de validation CAN pedagogique."""
import csv
import sys
from pathlib import Path

BASE=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(BASE/'can'))
from can_campaign_v5 import EXPECTED, make_frames, run_campaign  # noqa: E402
from can_replay_tools import encode, decode, xor7  # noqa: E402


def test_can_frame_checksum_and_decode():
    raw=encode(54.25,-3.5,7)
    assert len(raw)==8
    assert xor7(raw[:7]) == raw[7]
    assert decode(raw) == (54.25,-3.5,7)


def test_can_counter_wraps():
    assert decode(encode(10,0,15))[2] == 15
    assert decode(encode(10,0,16))[2] == 0


def test_scenario_has_actual_dropped_packet():
    assert len(make_frames('05_CAN_LOSS_TIMEOUT')) == 30
    assert all(r['time_s']!='1.200' for r in make_frames('05_CAN_LOSS_TIMEOUT'))


def test_campaign_expected_diagnostics(tmp_path):
    report=run_campaign(tmp_path)
    assert len(report)==len(EXPECTED)==9
    assert all(r['Statut']=='PASS_DIAGNOSTIC' for r in report),report
    with (tmp_path/'CAN_RAPPORT_V5.csv').open(newline='') as f:
        assert len(list(csv.DictReader(f))) == 9
