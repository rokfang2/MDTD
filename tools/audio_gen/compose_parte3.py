#!/usr/bin/env python3
"""Trilhas da parte 3 (Campos de Cultivo / Claviceps). Loops com emenda perfeita (síntese circular).

python3 compose_parte3.py saida.wav campos            -> exploração (lá dórico, 84 BPM, 16 compassos)
python3 compose_parte3.py saida.wav campos_perigo     -> camada de perigo da trilha (mesmo comprimento)
python3 compose_parte3.py saida.wav claviceps         -> combate (coro em clusters, 96 BPM, 24 compassos)
python3 compose_parte3.py saida.wav claviceps_fase2   -> camada da fase II (mesmo comprimento)
python3 compose_parte3.py saida.wav claviceps_calma   -> falsa calma: cantiga em dó maior, 72 BPM, 8 compassos

Legibilidade (ata 4.1 e docs/AGENTS.md): nada de risers, swells invertidos ou rolos de cliques; o combate fica
em graves e médios para os avisos (tell_*) se destacarem. A "falsa calma" é calma de propósito: o aviso real
continua no bus Telegraph e o pulso visual marca o golpe.
"""
import sys
import numpy as np
from engine import *

OUT = sys.argv[1]
MODE = sys.argv[2] if len(sys.argv) > 2 else "campos"


def bars_loop(bpm, bars, seed):
    beat = 60.0 / bpm
    n = int(round(bars * 4 * beat * SR))
    return Loop(n, seed=seed), beat


def campos(perigo=False):
    lo, beat = bars_loop(84.0, 16, 301)
    bar = 4 * beat
    # Lá dórico: Am - G - D/F# - Am | C - G - Dm - E (cadência pastoral que volta ao Am)
    prog = [([57, 60, 64, 69], 45), ([55, 59, 62, 67], 43), ([54, 57, 62, 66], 42), ([57, 60, 64, 69], 45),
            ([55, 60, 64, 67], 48), ([55, 59, 62, 67], 43), ([53, 57, 62, 65], 38), ([52, 56, 59, 64], 40)] * 2
    chords = [(i * bar, (i + 1) * bar, p, r) for i, (p, r) in enumerate(prog)]
    if perigo:
        spec = danger_layer(lo, beat, chords, seed=311)
        mix = lo.render(spec)
        return mix, -23.0
    for i, (pad, root) in enumerate(prog):
        t0 = i * bar
        for k, m in enumerate(pad):
            lo.put("pad", pad_note(float(mtof(m)), bar * 1.05, atk=0.9, rel=1.4, bright=0.22, seed=i * 7 + k), t0,
                   pan=(-0.5, -0.15, 0.15, 0.5)[k], gain=0.07)
        lo.put("sub", sub(float(mtof(root)), bar * 0.95, atk=0.4, rel=0.8, drive=1.2), t0, gain=0.10)
        # Harpa em colcheias: ondulação do centeio.
        arp = [pad[0], pad[2], pad[3], pad[2] + 12, pad[3], pad[2], pad[1] + 12, pad[2]]
        for j, m in enumerate(arp):
            lo.put("harp", harp(float(mtof(m)), 2.0, vel=0.85 if j % 2 == 0 else 0.6, seed=i * 11 + j), t0 + j * beat / 2,
                   pan=0.3 if j % 2 else -0.3, gain=0.09)
    # Flauta (pad brilhante e curto) com frase dórica nos compassos ímpares da segunda metade.
    melody = {9: [(1, 76, 1.5), (2.5, 74, 0.5), (3, 72, 1)], 10: [(1, 71, 2), (3, 74, 2)],
              11: [(1, 78, 1.5), (2.5, 76, 0.5), (3, 74, 2)], 12: [(1, 76, 4)],
              13: [(1, 72, 1), (2, 74, 1), (3, 76, 2)], 14: [(1, 74, 1.5), (2.5, 71, 1.5)],
              15: [(1, 69, 1), (2, 72, 1), (3, 74, 2)], 16: [(1, 68, 2), (3, 71, 2)]}
    for b, notes in melody.items():
        for bt, m, d in notes:
            t = ((b - 1) * 4 + bt - 1) * beat
            lo.put("lead", pad_note(float(mtof(m)), d * beat * 0.92, atk=0.06, rel=0.4, cents=(-5, 0, 5), bright=0.34,
                                    seed=int(t * 10)), t, pan=0.1, gain=0.11)
    spec = {"pad": dict(rev=(2.6, 5000, 0.30)), "sub": dict(), "harp": dict(rev=(2.2, 7000, 0.28)),
            "lead": dict(rev=(2.4, 6000, 0.32), delay=(0.75 * beat, 0.25, 0.2))}
    return lo.render(spec), -20.0


def claviceps(fase2=False):
    lo, beat = bars_loop(96.0, 24, 331 if not fase2 else 332)
    bar = 4 * beat
    # Si frígio com clusters: o "coro" canta segundas menores sobre um pedal grave.
    prog = [([47, 48, 54, 59], 35), ([47, 48, 54, 59], 35), ([48, 52, 55, 60], 36), ([47, 50, 53, 59], 35),
            ([43, 47, 50, 55], 31), ([45, 48, 52, 57], 33), ([47, 48, 53, 59], 35), ([42, 46, 49, 54], 30)] * 3
    for i, (pad, root) in enumerate(prog):
        t0 = i * bar
        if not fase2:
            for k, m in enumerate(pad):
                lo.put("choir", choir_note(float(mtof(m + 12)), bar * 1.02, "o" if k % 2 else "u", atk=0.7, rel=1.0, seed=i * 5 + k),
                       t0, pan=(-0.6, -0.2, 0.2, 0.6)[k], gain=0.075)
            lo.put("sub", sub(float(mtof(root)), bar * 0.98, atk=0.3, rel=0.6, drive=1.8), t0, gain=0.12)
            # Batida de passo pesado (lub-dub) em semínimas pontuadas: tensão sem rolos.
            for step in (0, 3, 8, 11):
                lo.put("drum", taiko(float(mtof(root + 12)), 0.9 if step in (0, 8) else 0.55, seed=i * 13 + step, dur=0.55),
                       t0 + step * beat / 4, gain=0.22)
        else:
            for step in (0, 2, 6, 8, 10, 14):
                lo.put("drum", taiko(float(mtof(root + 12)), 0.8 if step % 8 == 0 else 0.5, seed=i * 17 + step, dur=0.45),
                       t0 + step * beat / 4, pan=0.2 if step % 4 else -0.2, gain=0.20)
            for k, m in enumerate((pad[1] + 24, pad[3] + 13)):
                lo.put("choir", choir_note(float(mtof(m)), bar * 0.9, "a", atk=0.5, rel=0.8, seed=900 + i * 3 + k), t0 + beat * 0.5,
                       pan=(-0.7, 0.7)[k], gain=0.06)
            lo.put("snare", snare(0.6, seed=i), t0 + 2 * beat, pan=0.15, gain=0.10)
            lo.put("snare", snare(0.6, seed=i + 50), t0 + 3.5 * beat, pan=-0.15, gain=0.08)
    if not fase2:
        motif = {5: [(1, 71, 1), (2, 72, 2)], 6: [(1, 71, 3)], 13: [(1, 74, 1), (2, 72, 1), (3, 71, 2)], 14: [(1, 77, 3)],
                 21: [(1, 71, 1), (2, 72, 1), (3, 77, 2)], 22: [(1, 76, 2), (3, 71, 2)]}
        for b, notes in motif.items():
            for bt, m, d in notes:
                t = ((b - 1) * 4 + bt - 1) * beat
                lo.put("lead", choir_note(float(mtof(m)), d * beat, "a", atk=0.12, rel=0.5, seed=int(t * 7)), t, pan=-0.1, gain=0.12)
        spec = {"choir": dict(rev=(3.0, 4000, 0.40)), "sub": dict(), "drum": dict(rev=(1.4, 4000, 0.14)),
                "lead": dict(rev=(2.8, 4500, 0.38))}
        return lo.render(spec), -20.0
    spec = {"drum": dict(rev=(1.2, 4000, 0.12)), "choir": dict(rev=(3.0, 4000, 0.45)), "snare": dict(rev=(1.0, 6000, 0.10))}
    return lo.render(spec), -22.0


def claviceps_calma():
    lo, beat = bars_loop(72.0, 8, 351)
    bar = 4 * beat
    prog = [([60, 64, 67], 48), ([57, 60, 64], 45), ([53, 57, 60], 41), ([55, 59, 62], 43)] * 2
    for i, (pad, root) in enumerate(prog):
        t0 = i * bar
        for k, m in enumerate(pad):
            lo.put("pad", sine_pad(float(mtof(m)), bar * 1.05, atk=1.0, rel=1.6, seed=i * 3 + k), t0, pan=(-0.4, 0, 0.4)[k], gain=0.07)
        for j, m in enumerate([pad[0] + 12, pad[1] + 12, pad[2] + 12, pad[1] + 12]):
            lo.put("music_box", kalimba(float(mtof(m)), 2.4, vel=0.7, seed=i * 9 + j), t0 + j * beat, pan=0.2, gain=0.10)
        lo.put("sub", sine_pad(float(mtof(root)), bar, atk=0.8, rel=1.2, seed=70 + i), t0, gain=0.05)
    # Uma voz quase inaudível desafina um quarto de tom: a calma não é inteira.
    lo.put("ghost", choir_note(float(mtof(71)) * 2 ** (0.5 / 12), lo.L * 0.9, "u", atk=3.0, rel=3.0, seed=5), 0.0, gain=0.018)
    spec = {"pad": dict(rev=(3.0, 6000, 0.35)), "music_box": dict(rev=(2.6, 8000, 0.35)), "sub": dict(),
            "ghost": dict(rev=(3.0, 4000, 0.5))}
    return lo.render(spec), -21.0


if MODE == "campos":
    mix, lufs = campos()
elif MODE == "campos_perigo":
    mix, lufs = campos(perigo=True)
elif MODE == "claviceps":
    mix, lufs = claviceps()
elif MODE == "claviceps_fase2":
    mix, lufs = claviceps(fase2=True)
elif MODE == "claviceps_calma":
    mix, lufs = claviceps_calma()
else:
    raise SystemExit("modo desconhecido: " + MODE)
y = master(mix, OUT + ".tmp.wav", target_lufs=lufs)
save_wav(y, OUT)
check_loop(OUT, MODE)
