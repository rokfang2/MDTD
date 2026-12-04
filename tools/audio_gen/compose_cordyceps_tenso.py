#!/usr/bin/env python3
"""Combate TENSO: Cordyceps, o Hospedeiro (ré frígio com trítono, 100 BPM, 32 compassos = 76,8 s, loop).

python3 compose_cordyceps_tenso.py saida.wav            -> fase I (faixa base)
python3 compose_cordyceps_tenso.py saida.wav --fase2    -> camada da fase II (mesmo comprimento; toca sincronizada por cima)

Como cria tensão (sem risers):
- batimento cardíaco grave (lub-dub) o tempo todo, que dobra de densidade na fase II;
- drone e clusters dissonantes (2ª menor ré/mi bemol, trítono ré/lá bemol, acorde diminuído);
- baixo em colcheias que "tropeça" na 2ª menor e no trítono;
- motivo cromático curto e esparso (ré - mi bemol - ré - lá bemol), com silêncios longos;
- o loop termina em A7(b9): a volta ao ré do compasso 1 nunca resolve por completo.

Legibilidade (ata 4.1): fica concentrada em graves e médios, SEM risers, swells invertidos ou rolos de cliques,
que poderiam ser confundidos com os avisos de ataque (tell_*, faixa de 1-5 kHz).
"""
import sys
import numpy as np
from engine import *

OUT = sys.argv[1]
FASE2 = "--fase2" in sys.argv
BPM = 100.0
BEAT = 60.0 / BPM
BAR = 4 * BEAT
S16 = BEAT / 4
S8 = BEAT / 2
N = int(round(32 * BAR * SR))
lo = Loop(N, seed=71 if not FASE2 else 72)
L = lo.L


def T(bar, beat=1.0):
    return ((bar - 1) * 4 + (beat - 1)) * BEAT


# acordes como clusters (MIDI): a tensão vem das 2ªs menores e do trítono
CD = {
    "Dc": [50, 51, 57, 62],      # ré, mi bemol, lá, ré
    "Tr": [50, 56, 62, 63],      # ré, lá bemol (trítono), ré, mi bemol
    "Bb": [46, 53, 58, 62],      # si bemol maior, sombrio (bVI)
    "Cd": [48, 51, 54, 57],      # dó diminuto (dó, mi bemol, sol bemol, lá)
    "Eb": [51, 55, 58, 63],      # mi bemol maior (bII frígio)
    "A7": [45, 49, 52, 55, 58],  # lá 7(b9): dominante sem resolução
}
ROOT = {"Dc": 38, "Tr": 38, "Bb": 34, "Cd": 36, "Eb": 39, "A7": 45}
PROG = ["Dc", "Dc", "Tr", "Dc",      # A: espreita
        "Dc", "Bb", "Cd", "Tr",      # B: pulso
        "Eb", "Tr", "Cd", "Eb",      # C: pico
        "Dc", "Bb", "Cd", "A7"]      # D: recuo sem resolver

# motivo cromático esparso: (compasso, [(tempo, midi, duração em tempos)])
MEL = {
    11: [(1, 62, 1), (2, 63, 1.5), (3.5, 62, 0.5)], 12: [(1, 68, 3)],
    15: [(1, 58, 1), (2, 62, 1.5), (3.5, 60, 0.5)], 16: [(1, 63, 3)],
    19: [(1, 63, 1), (2, 62, 1), (3, 61, 1), (4, 62, 1)], 20: [(1, 68, 2), (3, 67, 2)],
    21: [(1, 63, 1), (2, 62, 1), (3, 61, 1), (4, 60, 1)], 22: [(1, 68, 3)],
    27: [(1, 62, 2), (3, 63, 2)], 28: [(1, 62, 4)],
    31: [(1, 60, 2), (3, 61, 2)], 32: [(1, 68, 4)],
}

SCHED = []
for k, name in enumerate(PROG):
    b0 = 1 + 2 * k
    t0, dur = T(b0), 2 * BAR
    pad = CD[name]
    root = ROOT[name]
    sec = "ABCD"[k // 4]
    SCHED.append((name, t0, t0 + dur, pad + [root]))
    if not FASE2:
        # cama de clusters (escura, vibrato lento e desafinada: soa como cordas graves incomodas)
        for j, m in enumerate(pad):
            for side, pan in ((0, -0.5), (1, 0.5)):
                lo.put("pad", pad_note(float(mtof(m)), dur + 0.2, atk=0.9, rel=1.4, cents=(-14, 0, 13), bright=0.17,
                                       seed=40 * k + 5 * j + side), t0 - 0.05, pan=pan, gain={"A": 0.040, "B": 0.070, "C": 0.090, "D": 0.065}[sec])
        lo.put("sub", sub(float(mtof(root)), dur, atk=0.15, rel=0.8, drive=2.2), t0, gain=0.045 if sec == "A" else 0.075)
        # tremolo de cordas (muito grave) nos trechos de pico: inquietação sem agudos
        if sec in "CD":
            n_tr = int((dur + 1.0) * SR)
            tt = np.arange(n_tr) / SR
            for j, m in enumerate(pad[:3]):
                v = pad_note(float(mtof(m - 12 + 12)), dur, atk=0.4, rel=0.9, cents=(-10, 0, 9), bright=0.10, seed=900 + k * 3 + j)
                v = v[:n_tr] if len(v) >= n_tr else np.pad(v, (0, n_tr - len(v)))
                v = v * (0.62 + 0.38 * np.sin(2 * np.pi * 8.0 * tt[: len(v)]))
                lo.put("trem", v, t0, pan=(-0.4, 0.0, 0.4)[j], gain=0.060 if sec == "C" else 0.042)
        for bb in (b0, b0 + 1):
            tb = T(bb)
            # batimento: lub-dub a cada compasso; no pico, um segundo par no tempo 3
            beats = [1.0, 3.0] if sec == "C" else [1.0]
            for bt in beats:
                lo.put("heart", thump(125, 52, 0.55, 0.16, 1.0), tb + (bt - 1) * BEAT, gain=0.34 if bt == 1.0 else 0.26)
                lo.put("heart", thump(112, 48, 0.45, 0.13, 1.0), tb + (bt - 1) * BEAT + 0.30, gain=0.22 if bt == 1.0 else 0.17)
            # baixo: espreita em A (notas longas), colcheias que tropeçam de B em diante
            if sec == "A":
                for bt, st in ((1.0, 0), (3.0, 1 if bb % 2 == 0 else 0)):
                    lo.put("bass", pluck(float(mtof(root + 12 + st)), 1.6, tau=0.9, harm=5, click=0.04, vel=0.9),
                           tb + (bt - 1) * BEAT, gain=0.20)
            else:
                seq = [0, 0, 1, 0, 0, 0, 6, 1] if sec != "D" else [0, 0, 0, 1, 0, 0, 0, 6]
                for i, st in enumerate(seq):
                    lo.put("bass", pluck(float(mtof(root + 12 + st)), 0.40, tau=0.18, harm=6, click=0.06, vel=1.0 if i % 4 == 0 else 0.7),
                           tb + i * S8, gain=0.20)
            # percussão rara e pesada (nada de chimbal ou shaker: o silêncio é parte da tensão)
            if sec == "C":
                lo.put("drums", taiko(float(mtof(root)), 0.95, seed=bb * 5), tb, gain=0.30)
                if bb % 2 == 0:
                    lo.put("drums", taiko(float(mtof(root + 7)), 0.8, seed=bb * 7 + 1), tb + 3.5 * BEAT, pan=0.2, gain=0.22)
            elif sec in "BD" and bb % 4 == 0:
                lo.put("drums", taiko(float(mtof(root)), 0.85, seed=bb * 3), tb + 3.0 * BEAT, pan=-0.15, gain=0.22)
        # coro grave em "o" nos pontos mais densos (vogal escura, sem brilho)
        if sec in "CD":
            for j, m in enumerate(pad[:3]):
                lo.put("choir", choir_note(float(mtof(m)), dur - 0.2, "o", atk=0.9, rel=1.2, seed=k * 3 + j),
                       t0, pan=(-0.4, 0.0, 0.4)[j], gain=0.085)
    else:
        # camada da fase II: coração dobra, pulso de semicolcheias no grave e rugido dissonante
        for bb in (b0, b0 + 1):
            tb = T(bb)
            for bt in (1.0, 2.0, 3.0, 4.0):
                lo.put("heart", thump(118, 50, 0.40, 0.12, 1.0), tb + (bt - 1) * BEAT + (0.30 if bt in (2.0, 4.0) else 0.0), gain=0.26)
            for st in range(16):
                accent = 1.0 if st % 4 == 0 else (0.7 if st % 2 == 0 else 0.45)
                lo.put("pulse", pluck(float(mtof(root + (1 if st in (6, 14) else 0))), 0.16, tau=0.07, harm=4, click=0.02, vel=accent),
                       tb + st * S16, pan=(-0.2 if st % 2 else 0.2), gain=0.15)
            for st in (3, 6, 10, 13):
                lo.put("drums", taiko(float(mtof(root + 12)), 0.8, seed=bb * 17 + st), tb + st * S16, pan=0.25, gain=0.24)
            lo.put("drums", thump(58, 30, 1.0, 0.3), tb, gain=0.30)
        # rugido: ré + mi bemol em "a" (2ª menor), largo e baixo
        for j, m in enumerate((root + 12, root + 13, root + 19)):
            lo.put("choir", choir_note(float(mtof(m)), dur, "a", atk=0.7, rel=1.2, seed=90 + k * 3 + j),
                   t0, pan=(-0.5, 0.0, 0.5)[j], gain=0.10)

if not FASE2:
    for b, notes in MEL.items():
        for beat, m, d in notes:
            t = T(b, beat)
            f = float(mtof(m))
            lo.put("lead", pad_note(f, d * BEAT * 0.95, atk=0.09, rel=0.5, cents=(-9, 0, 9), bright=0.26, seed=int(t * 13)),
                   t, pan=-0.1, gain=0.15)
    spec = {
        "pad": dict(rev=(2.4, 4000, 0.26)), "sub": dict(), "bass": dict(rev=(0.8, 3000, 0.06)),
        "drums": dict(rev=(1.6, 4500, 0.16)), "heart": dict(rev=(0.9, 2500, 0.08)),
        "trem": dict(rev=(2.2, 3500, 0.2)), "choir": dict(rev=(2.8, 4000, 0.42)),
        "lead": dict(rev=(2.2, 4500, 0.30), delay=(0.75 * BEAT, 0.28, 0.22)),
    }
    target = -20.0
else:
    spec = {"heart": dict(rev=(0.9, 2500, 0.08)), "pulse": dict(rev=(0.7, 3000, 0.08)),
            "drums": dict(rev=(1.4, 4500, 0.14)), "choir": dict(rev=(2.8, 4000, 0.45))}
    target = -22.0

mix = lo.render(spec)
for name, buf in lo.stems.items():
    print(f"  stem {name:6s} rms {20 * np.log10(np.sqrt((buf.astype(float) ** 2).mean()) + 1e-9):6.1f} dB")
y = master(mix, OUT + ".tmp.wav", target_lufs=target)
save_wav(y, OUT)
check_loop(OUT, "cordyceps tenso" + (" fase2" if FASE2 else ""))
if not FASE2:
    chord_check(OUT, SCHED)
