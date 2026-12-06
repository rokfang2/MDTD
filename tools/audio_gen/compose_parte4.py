#!/usr/bin/env python3
"""Trilhas da parte 4 (Antigo Mercado / Irmãs Amanita). Loops com emenda perfeita.

python3 compose_parte4.py saida.wav mercado         -> exploração (ré frígio dominante, 90 BPM, 16 compassos)
python3 compose_parte4.py saida.wav mercado_perigo  -> camada de perigo (mesmo comprimento)
python3 compose_parte4.py saida.wav irmas           -> combate (dueto de vozes, 108 BPM, 24 compassos)
python3 compose_parte4.py saida.wav irmas_fase2     -> camada da fase II (mesmo comprimento)

Legibilidade (docs/AGENTS.md): sem risers nem rolos de cliques; o combate fica em graves e médios.
"""
import sys
from engine import *

OUT = sys.argv[1]
MODE = sys.argv[2] if len(sys.argv) > 2 else "mercado"


def bars_loop(bpm, bars, seed):
    beat = 60.0 / bpm
    return Loop(int(round(bars * 4 * beat * SR)), seed=seed), beat


def mercado(perigo=False):
    lo, beat = bars_loop(90.0, 16, 401)
    bar = 4 * beat
    # Ré frígio dominante (cor de bazar): D - Eb - D - Cm | Bb - Eb - D - D
    prog = [([50, 54, 57, 62], 38), ([51, 55, 58, 63], 39), ([50, 54, 57, 62], 38), ([48, 51, 55, 60], 36),
            ([46, 50, 53, 58], 34), ([51, 55, 58, 63], 39), ([50, 54, 57, 62], 38), ([50, 54, 57, 62], 38)] * 2
    chords = [(i * bar, (i + 1) * bar, p, r) for i, (p, r) in enumerate(prog)]
    if perigo:
        return lo.render(danger_layer(lo, beat, chords, seed=411)), -23.0
    scale = [62, 63, 66, 67, 69, 70, 72, 74]
    for i, (pad, root) in enumerate(prog):
        t0 = i * bar
        for k, m in enumerate(pad):
            lo.put("pad", pad_note(float(mtof(m)), bar * 1.04, atk=0.8, rel=1.3, bright=0.18, seed=i * 7 + k), t0,
                   pan=(-0.5, -0.15, 0.15, 0.5)[k], gain=0.06)
        lo.put("sub", sub(float(mtof(root)), bar * 0.9, atk=0.3, rel=0.7, drive=1.3), t0, gain=0.09)
        # Alaúde dedilhado (pluck) em figura de bazar: 3+3+2.
        for j, step in enumerate((0, 3, 6, 8, 11, 14)):
            m = pad[j % 4] + (12 if j in (2, 5) else 0)
            lo.put("oud", pluck(float(mtof(m)), 1.4, tau=0.5, harm=9, click=0.18, vel=0.9 if j % 3 == 0 else 0.6, seed=i * 13 + j),
                   t0 + step * beat / 4, pan=0.25, gain=0.10)
        # Pandeiro de moldura suave nos tempos 1 e 3.
        for step in (0, 8):
            lo.put("frame", tok(180.0, 0.7, seed=i * 3 + step), t0 + step * beat / 4, pan=-0.2, gain=0.08)
    # Kalimba com a melodia (segunda metade): o "vendedor" chamando.
    rng = np.random.default_rng(9)
    for b in range(8, 16):
        for k in range(3):
            m = int(scale[int(rng.integers(0, len(scale)))])
            lo.put("kal", kalimba(float(mtof(m)), 1.8, vel=0.7, seed=b * 5 + k), (b * 4 + k * 1.5) * beat, pan=-0.1, gain=0.09)
    spec = {"pad": dict(rev=(2.4, 5000, 0.28)), "sub": dict(), "oud": dict(rev=(1.8, 6000, 0.22)),
            "frame": dict(rev=(1.2, 5000, 0.12)), "kal": dict(rev=(2.4, 7000, 0.30), delay=(0.75 * beat, 0.25, 0.2))}
    return lo.render(spec), -20.0


def irmas(fase2=False):
    lo, beat = bars_loop(108.0, 24, 431 if not fase2 else 432)
    bar = 4 * beat
    prog = [([50, 51, 57], 38), ([50, 51, 57], 38), ([48, 51, 55], 36), ([46, 50, 53], 34),
            ([50, 54, 57], 38), ([51, 55, 58], 39), ([50, 51, 57], 38), ([45, 49, 52], 33)] * 3
    for i, (pad, root) in enumerate(prog):
        t0 = i * bar
        if not fase2:
            lo.put("sub", sub(float(mtof(root)), bar * 0.98, atk=0.2, rel=0.5, drive=1.9), t0, gain=0.12)
            for step in (0, 6, 8, 14):
                lo.put("drum", taiko(float(mtof(root + 12)), 0.9 if step in (0, 8) else 0.55, seed=i * 11 + step, dur=0.5),
                       t0 + step * beat / 4, gain=0.21)
            # Dueto: Phalloides (voz "u", esquerda) nos ímpares, Pantherina (voz "a", direita) nos pares.
            voice = "u" if i % 2 == 0 else "a"
            pan = -0.55 if i % 2 == 0 else 0.55
            for k, m in enumerate(pad):
                lo.put("choir", choir_note(float(mtof(m + 12)), bar * 1.0, voice, atk=0.5, rel=0.9, seed=i * 5 + k), t0,
                       pan=pan + (k - 1) * 0.1, gain=0.07)
            for j, step in enumerate((0, 3, 6, 10, 12)):
                lo.put("oud", pluck(float(mtof(pad[j % 3] + 12)), 0.9, tau=0.35, harm=9, click=0.2, vel=0.7, seed=i * 17 + j),
                       t0 + step * beat / 4, pan=-pan * 0.5, gain=0.08)
        else:
            for step in (0, 2, 4, 8, 10, 12):
                lo.put("drum", taiko(float(mtof(root + 12)), 0.75 if step % 8 == 0 else 0.5, seed=i * 19 + step, dur=0.4),
                       t0 + step * beat / 4, pan=0.2 if step % 4 else -0.2, gain=0.19)
            lo.put("snare", snare(0.6, seed=i), t0 + 1.5 * beat, pan=0.15, gain=0.09)
            lo.put("snare", snare(0.6, seed=i + 40), t0 + 3 * beat, pan=-0.15, gain=0.09)
            lo.put("choir", choir_note(float(mtof(pad[0] + 25)), bar * 0.9, "e", atk=0.4, rel=0.7, seed=700 + i), t0 + 0.5 * beat, gain=0.05)
    if not fase2:
        spec = {"sub": dict(), "drum": dict(rev=(1.3, 4000, 0.14)), "choir": dict(rev=(2.8, 4500, 0.38)), "oud": dict(rev=(1.6, 6000, 0.2))}
        return lo.render(spec), -20.0
    spec = {"drum": dict(rev=(1.2, 4000, 0.12)), "snare": dict(rev=(1.0, 6000, 0.1)), "choir": dict(rev=(3.0, 4000, 0.45))}
    return lo.render(spec), -22.0


if MODE == "mercado":
    mix, lufs = mercado()
elif MODE == "mercado_perigo":
    mix, lufs = mercado(perigo=True)
elif MODE == "irmas":
    mix, lufs = irmas()
elif MODE == "irmas_fase2":
    mix, lufs = irmas(fase2=True)
else:
    raise SystemExit("modo desconhecido: " + MODE)
y = master(mix, OUT + ".tmp.wav", target_lufs=lufs)
save_wav(y, OUT)
check_loop(OUT, MODE)
