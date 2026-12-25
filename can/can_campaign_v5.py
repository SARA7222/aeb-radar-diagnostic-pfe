"""AEB PFE V5: verification offline du protocole CAN pedagogique.

Aucun acces bus, aucune emission: tout est cree dans des CSV fictifs.
Les replays CAN sont testes independamment du simulateur Simulink.
"""
from __future__ import annotations

import csv
from pathlib import Path
from can_replay_tools import encode, validate_replay, xor7

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'results' / 'can'
EXPECTED = {
    '01_CAN_NOMINAL': set(),
    '02_CAN_CHECKSUM': {'CHECKSUM'},
    '03_CAN_DLC': {'DLC_OR_MISSING'},
    '04_CAN_COUNTER': {'COUNTER'},
    '05_CAN_LOSS_TIMEOUT': {'TIMESTAMP_OR_TIMEOUT', 'COUNTER'},
    '06_CAN_WRONG_ID': {'CAN_ID'},
    '07_CAN_BAD_OBJECT': {'DBC_DECODE'},
    '08_CAN_BAD_TIMESTAMP': {'TIMESTAMP_OR_TIMEOUT'},
    '09_CAN_MULTIPLE': {'CHECKSUM', 'COUNTER', 'DLC_OR_MISSING'},
}


def make_frames(case: str, count: int = 31) -> list[dict[str, str]]:
    rows: list[dict[str, str]] = []
    for i in range(count):
        if case == '05_CAN_LOSS_TIMEOUT' and i == 12:
            continue  # trame effectivement absente: pas de ligne a t=1.2
        t = i * 0.1
        data = bytearray(encode(max(0, 120 - 20 * t), -20, i))
        cid = '0x180'
        dlc = 8
        if (case in ('02_CAN_CHECKSUM', '09_CAN_MULTIPLE')) and i == 12:
            data[-1] ^= 0xFF
        if case == '03_CAN_DLC' and i == 12:
            data = data[:7]
            dlc = 7
        if (case in ('04_CAN_COUNTER', '09_CAN_MULTIPLE')) and i == 15:
            data = bytearray(encode(max(0,120-20*t), -20, (i + 4) % 16))
        if case == '06_CAN_WRONG_ID' and i == 12:
            cid = '0x181'
        if case == '07_CAN_BAD_OBJECT' and i == 12:
            data[4] = 0x63  # mauvais ObjectID, checksum recalcule
            data[-1] = xor7(bytes(data[:7]))
        if case == '08_CAN_BAD_TIMESTAMP' and i == 12:
            t = 1.0  # retour en arriere / sequence non monotone
        if case == '09_CAN_MULTIPLE' and i == 19:
            data = b''
            dlc = 0
        rows.append({'time_s': f'{t:.3f}', 'can_id_hex': cid,
                     'dlc': str(dlc), 'data_hex': bytes(data).hex().upper()})
    return rows


def write_csv(path: Path, rows: list[dict[str, str]]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open('w', newline='', encoding='utf-8') as f:
        writer = csv.DictWriter(f, fieldnames=['time_s','can_id_hex','dlc','data_hex'])
        writer.writeheader()
        writer.writerows(rows)


def run_campaign(output: Path = OUT) -> list[dict[str,str]]:
    output.mkdir(parents=True, exist_ok=True)
    report: list[dict[str,str]] = []
    for case, expected in EXPECTED.items():
        raw = output / f'{case}_raw.csv'
        validated = output / f'{case}_validated.csv'
        write_csv(raw, make_frames(case))
        counts = validate_replay(raw, validated)
        observed = set()
        with validated.open(newline='',encoding='utf-8') as f:
            rows = list(csv.DictReader(f))
        for r in rows:
            if r['reason'] != 'OK':
                observed.update(r['reason'].split(';'))
        detected = expected <= observed
        unexpected = observed - expected
        # Extra errors can arise from recovery if decoder rejects one frame.
        # They are surfaced, not hidden in the report.
        passed = detected and (not unexpected) and (not observed if not expected else True)
        report.append({
            'Scenario': case,
            'Statut': 'PASS_DIAGNOSTIC' if passed else 'FAIL_DIAGNOSTIC',
            'ErreursAttendues': ';'.join(sorted(expected)) or 'AUCUNE',
            'ErreursObservees': ';'.join(sorted(observed)) or 'AUCUNE',
            'Trames': str(len(rows)),
            'TramesInvalides': str(sum(r['valid'] == '0' for r in rows)),
            'Rapport': validated.name,
        })
    dest = output / 'CAN_RAPPORT_V5.csv'
    with dest.open('w',newline='',encoding='utf-8') as f:
        w=csv.DictWriter(f,fieldnames=list(report[0]));w.writeheader();w.writerows(report)
    print('=== V5 CAN offline : 9 scenarios ===')
    for r in report:
        print(f"{r['Scenario']:27} {r['Statut']:19} "
              f"observed={r['ErreursObservees']}")
    print('Rapport:',dest)
    return report


if __name__=='__main__':
    if any(r['Statut'].startswith('FAIL') for r in run_campaign()):
        raise SystemExit(1)
