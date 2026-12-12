# Kestomallin raportti (tools/reports/playtime_model.py)

| region | act | content min | critical min | +deaths min | route | explore | finds | nests | enc | dialog | quests |
|---|---|---|---|---|---|---|---|---|---|---|---|
| r1 | I | 68 | 51 | 34 | 3 | 34 | 8 | 8 | 9 | 0 | 0 |
| r2 | I | 65 | 42 | 32 | 3 | 35 | 7 | 4 | 11 | 0 | 0 |
| r3 | I | 65 | 45 | 32 | 2 | 34 | 6 | 8 | 8 | 0 | 0 |
| r4 | I | 51 | 0 | 26 | 3 | 25 | 9 | 4 | 6 | 0 | 0 |
| r5 | I | 58 | 0 | 0 | 3 | 24 | 7 | 4 | 14 | 2 | 0 |
| r6 | II | 273 | 150 | 136 | 21 | 0 | 8 | 4 | 9 | 36 | 175 |

act I: raw 5.1 h (critical 2.3), calibrated 1.7 h (critical 0.8) / target 6.0 h
act II: raw 4.5 h (critical 2.5), calibrated 1.5 h (critical 0.8) / target 6.0 h
act III: raw 0.0 h (critical 0.0), calibrated 0.0 h (critical 0.0) / target 5.5 h
act IV: raw 0.0 h (critical 0.0), calibrated 0.0 h (critical 0.0) / target 2.5 h
TOTAL: raw 9.7 h, calibrated 3.2 h (critical 1.6 h) / target 20.0 h
Calibration: observed r1 crossing (repeat player, median) 11.3 min, factor 0.33.
Deaths per played hour (user log): {'r1': 11.0, 'r2': 4.7, 'r3': 6.9, 'r4': 3.8, 'r6': 11.4}
Death replay time is not counted in hours (replaying is not content); tune difficulty with the death rate instead.
