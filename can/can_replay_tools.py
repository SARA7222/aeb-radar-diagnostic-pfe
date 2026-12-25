"""AEB PFE - CAN radar replay offline. Python standard library only.

DBC source radar.dbc (project pedagogical): CAN ID 0x180, DLC 8.
Distance uint16 LE * .01 m; relative speed int16 LE *.01 m/s;
ObjectId uint8; ObjectClass bits0..3 of byte5;
WarningLevel bits4..5 byte5; Counter byte6 low nibble;
checksum XOR bytes0..6 at byte7. NOT an OEM safety protocol.

Only produces/validates CSV for a laboratory SIL model. No CAN transmit.
"""
from __future__ import annotations

import argparse
import csv
import math
import struct
from pathlib import Path

CAN_ID = 0x180
DLC = 8
DT = 0.1


def xor7(data: bytes) -> int:
    assert len(data) == 7
    result = 0
    for b in data:
        result ^= b
    return result


def encode(distance_m: float, relative_speed_mps: float, counter: int) -> bytes:
    if not (0 <= distance_m <= 655.35):
        raise ValueError('distance out of DBC range')
    if not (-327.68 <= relative_speed_mps <= 327.67):
        raise ValueError('relative speed out of DBC range')
    dist_i = round(distance_m * 100)
    rel_i = round(relative_speed_mps * 100)
    # ObjectID 1, class 1, warning level 0, counter mod 16
    first7 = struct.pack('<HhBBB', dist_i, rel_i, 1, 1, counter % 16)
    return first7 + bytes([xor7(first7)])


def decode(raw: bytes) -> tuple[float, float, int]:
    if len(raw) != DLC:
        raise ValueError('invalid DLC')
    dist_i, rel_i, obj_id, class_word, counter_byte = struct.unpack('<HhBBB', raw[:7])
    if obj_id != 1 or (class_word & 0x0F) != 1:
        raise ValueError('unrecognized object identification')
    return dist_i / 100, rel_i / 100, counter_byte & 15


def make_demo(path: Path, inject_faults: bool = True) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open('w', newline='', encoding='utf-8') as f:
        w = csv.DictWriter(f, fieldnames=['time_s','can_id_hex','dlc','data_hex'])
        w.writeheader()
        for i in range(101):
            t = round(i * DT, 3)
            # Open-loop reference replay: NOT closed-loop distance after braking.
            d = max(0.0, 120.0 - 20.0*t)
            data = bytearray(encode(d, -20.0, i))
            if inject_faults and i == 30:
                data[-1] ^= 0xFF  # incorrect checksum
            if inject_faults and i == 31:
                data = bytearray()  # dropout
            if inject_faults and i == 32:
                data = bytearray(encode(d, -20, 12))  # counter skip
            w.writerow({'time_s':f'{t:.3f}','can_id_hex':'0x180',
                        'dlc': len(data), 'data_hex':data.hex().upper()})


def validate_replay(input_csv: Path, output_csv: Path, max_gap: float = 0.15) -> dict:
    output_csv.parent.mkdir(parents=True, exist_ok=True)
    counts = {}
    previous_time = None
    previous_counter = None
    previous_d, previous_rv = 120.0, -20.0
    rows = []
    with input_csv.open(newline='', encoding='utf-8') as f:
        for row in csv.DictReader(f):
            t = float(row['time_s'])
            rawhex = row['data_hex'].strip()
            errors = []
            try:
                can_id = int(row['can_id_hex'], 16)
                data = bytes.fromhex(rawhex)
                declared_dlc = int(row['dlc'])
            except (ValueError, KeyError):
                data = b''; declared_dlc = 0; can_id = -1
                errors.append('MALFORMED')
            if can_id != CAN_ID:
                errors.append('CAN_ID')
            if len(data) != DLC or declared_dlc != DLC:
                errors.append('DLC_OR_MISSING')
            if previous_time is not None and not (0 < t-previous_time <= max_gap+1e-6):
                errors.append('TIMESTAMP_OR_TIMEOUT')
            if len(data) == DLC:
                if xor7(data[:7]) != data[7]:
                    errors.append('CHECKSUM')
                try:
                    d, rv, counter = decode(data)
                    if d > 300 or abs(rv) > 100:
                        errors.append('SIGNAL_RANGE')
                    if previous_counter is not None and counter != (previous_counter + 1) % 16:
                        errors.append('COUNTER')
                except ValueError:
                    errors.append('DBC_DECODE')
                    d, rv, counter = previous_d, previous_rv, None
            else:
                d,rv,counter = previous_d,previous_rv,None
            reason = 'OK' if not errors else ';'.join(errors)
            valid = int(not errors)
            if valid:
                previous_d,previous_rv = d,rv
                previous_counter = counter
            else:
                # One-frame resync policy for lab replay: lost counter reference,
                # do not keep incorrectly treating all later frames as valid.
                previous_counter = None
            previous_time=t
            counts[reason]=counts.get(reason,0)+1
            rows.append({'time_s':f'{t:.3f}','distance_m':f'{d:.3f}',
                         'relative_speed_mps':f'{rv:.3f}', 'valid':valid,
                         'reason':reason})
    with output_csv.open('w', newline='', encoding='utf-8') as f:
        w = csv.DictWriter(f,fieldnames=rows[0].keys())
        w.writeheader(); w.writerows(rows)
    return counts


def main() -> None:
    parser=argparse.ArgumentParser()
    parser.add_argument('--input',type=Path,help='existing CAN CSV raw file')
    parser.add_argument('--demo',action='store_true',help='generate example raw frames')
    args=parser.parse_args()
    here=Path(__file__).parent
    inp=args.input or here/'can_raw_demo.csv'
    if args.demo or not inp.exists():
        make_demo(inp,inject_faults=True)
    out=here/'can_validated.csv'
    counts=validate_replay(inp,out)
    print('CAN ID 0x180, DLC=8, XOR pedagogical checksum')
    print('SOURCE',inp,'OUTPUT',out)
    print('VALIDATION',counts)
    print('ATTENTION : relecture CAN open-loop, sans connexion freins ou vehicule.')


if __name__=='__main__':
    main()
