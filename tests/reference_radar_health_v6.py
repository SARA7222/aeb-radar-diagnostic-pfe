"""Reference Python NON MATLAB du diagnostic V6.

Valide l'idee de la regle temporelle, pas la compilation Simulink.
Aucune interface vers un frein reel.
"""
from __future__ import annotations

from dataclasses import dataclass


@dataclass
class RadarHealthReference:
    prev_measure: float
    consecutive: int = 0
    max_step_m: float = 0.25
    min_closing_mps: float = 2.0
    required_samples: int = 3

    def step(self, measure: float, closing_speed: float, jump_hold: bool = False) -> tuple[bool, bool]:
        stable_while_closing = abs(measure - self.prev_measure) <= self.max_step_m and closing_speed > self.min_closing_mps
        self.consecutive = self.consecutive + 1 if stable_while_closing else 0
        self.prev_measure = measure
        stuck = self.consecutive >= self.required_samples
        return stuck or jump_hold, stuck


def trace(values: list[float], closure: float, previous: float = 120.0) -> list[tuple[bool, bool]]:
    model = RadarHealthReference(previous)
    return [model.step(d, closure) for d in values]
