#!/usr/bin/env python3
"""Trilhas da parte 5 (O Centro / Amanita). Loops com emenda perfeita.

python3 compose_parte5.py saida.wav centro         -> exploração (lídio etéreo, 70 BPM, 12 compassos)
python3 compose_parte5.py saida.wav centro_perigo  -> camada de perigo (mesmo comprimento)
python3 compose_parte5.py saida.wav amanita        -> combate final (coro + caixa de música desafinada, 100 BPM, 24 compassos)
python3 compose_parte5.py saida.wav amanita_fase   -> camada das fases II/III (mesmo comprimento)
python3 compose_parte5.py saida.wav final_bom      -> final bom (maior, harpa e coro, 76 BPM, 8 compassos)
python3 compose_parte5.py saida.wav final_ruim     -> final ruim (menor, pads secos, 60 BPM, 8 compassos)

Legibilidade (docs/AGENTS.md): sem risers nem rolos de cliques no combate.
"""
import sys
from engine import *

OUT = sys.argv[1]
MODE = sys.argv[2] if len(sys.argv) > 2 else "centro"


def bars_loop(bpm, bars, seed):
    beat = 60.0 / bpm
    return Loop(int(round(bars * 4 * beat * SR)), seed=seed), beat


def centro(perigo=False):
    lo, beat = bars_loop(70.0, 12, 501)
    bar = 4 * beat
    prog = [([53, 57, 60, 64, 67], 41), ([55, 59, 62, 66], 43), ([52, 55, 59, 64], 40), ([53, 57, 60, 65], 41)] * 3
    chords = [(i * bar, (i + 1) * bar, p[:4], r) for i, (p, r) in enumerate(prog)]
    if perigo:
        return lo.render(danger_layer(lo, beat, chords, seed=511)), -23.0
    for i, (pad, root) in enumerate(prog):
        t0 = i * bar
        for k, m in enumerate(pad):
            lo.put("pad", sine_pad(float(mtof(m)), bar * 1.08, atk=1.2, rel=1.8, seed=i * 7 + k), t0, pan=(-0.6, -0.3, 0, 0.3, 0.6)[k % 5], gain=0.06)
        lo.put("sub", sub(float(mtof(root)), bar, atk=0.8, rel=1.2, drive=1.1), t0, gain=0.08)
        for j in range(4):
            m = pad[(j * 2 + i) % len(pad)] + 12
            lo.put("glass", glass(float(mtof(m)), 2.4, atk=0.004, tau=0.9, vel=0.6), t0 + j * beat + (0.5 * beat if j % 2 else 0), pan=0.3 if j % 2 else -0.3, gain=0.06)
    lo.put("choir", choir_note(float(mtof(65)), lo.L * 0.95, "u", atk=4.0, rel=4.0, seed=3), 0.0, gain=0.03)
    spec = {"pad": dict(rev=(3.2, 6000, 0.38)), "sub": dict(), "glass": dict(rev=(3.0, 8000, 0.42), delay=(0.75 * beat, 0.3, 0.25)), "choir": dict(rev=(3.4, 4000, 0.5))}
    return lo.render(spec), -21.0


def amanita(fase=False):
    lo, beat = bars_loop(100.0, 24, 531 if not fase else 532)
    bar = 4 * beat
    prog = [([53, 56, 60], 41), ([52, 55, 59], 40), ([49, 53, 56], 37), ([51, 54, 58], 39)] * 6
    for i, (pad, root) in enumerate(prog):
        t0 = i * bar
        if not fase:
            lo.put("sub", sub(float(mtof(root)), bar * 0.98, atk=0.25, rel=0.6, drive=1.8), t0, gain=0.12)
            for step in (0, 6, 8, 12):
                lo.put("drum", taiko(float(mtof(root + 12)), 0.85 if step in (0, 8) else 0.5, seed=i * 13 + step, dur=0.55), t0 + step * beat / 4, gain=0.2)
            for k, m in enumerate(pad):
                lo.put("choir", choir_note(float(mtof(m + 12)), bar * 1.02, "o" if k % 2 else "a", atk=0.6, rel=0.9, seed=i * 5 + k), t0, pan=(-0.5, 0, 0.5)[k], gain=0.07)
            # Caixa de música levemente desafinada: o sonho.
            for j, step in enumerate((0, 3, 6, 10)):
                m = pad[j % 3] + 24
                lo.put("box", kalimba(float(mtof(m)) * 2 ** (0.18 / 12), 1.4, vel=0.6, seed=i * 17 + j), t0 + step * beat / 4, pan=0.2, gain=0.07)
        else:
            for step in (0, 2, 4, 8, 10, 14):
                lo.put("drum", taiko(float(mtof(root + 12)), 0.7 if step % 8 == 0 else 0.45, seed=i * 19 + step, dur=0.4), t0 + step * beat / 4, pan=0.2 if step % 4 else -0.2, gain=0.18)
            lo.put("snare", snare(0.55, seed=i), t0 + 2 * beat, gain=0.08)
            lo.put("choir", choir_note(float(mtof(pad[1] + 25)), bar * 0.9, "e", atk=0.4, rel=0.8, seed=900 + i), t0 + 0.5 * beat, pan=-0.4, gain=0.05)
    if not fase:
        spec = {"sub": dict(), "drum": dict(rev=(1.4, 4000, 0.14)), "choir": dict(rev=(3.0, 4500, 0.4)), "box": dict(rev=(2.6, 8000, 0.35))}
        return lo.render(spec), -20.0
    spec = {"drum": dict(rev=(1.2, 4000, 0.12)), "snare": dict(rev=(1.0, 6000, 0.1)), "choir": dict(rev=(3.0, 4000, 0.45))}
    return lo.render(spec), -22.0


def final(good):
    lo, beat = bars_loop(76.0 if good else 60.0, 8, 551 if good else 552)
    bar = 4 * beat
    prog = ([([60, 64, 67, 72], 48), ([57, 60, 64, 69], 45), ([53, 57, 60, 65], 41), ([55, 59, 62, 67], 43)] * 2 if good else
            [([57, 60, 64], 45), ([53, 57, 60], 41), ([52, 55, 59], 40), ([50, 53, 57], 38)] * 2)
    for i, (pad, root) in enumerate(prog):
        t0 = i * bar
        for k, m in enumerate(pad):
            lo.put("pad", sine_pad(float(mtof(m)), bar * 1.05, atk=1.0, rel=1.6, seed=i * 3 + k), t0, pan=(-0.4, -0.1, 0.1, 0.4)[k % 4], gain=0.07)
        if good:
            for j, m in enumerate([pad[0] + 12, pad[1] + 12, pad[2] + 12, pad[3] + 12]):
                lo.put("harp", harp(float(mtof(m)), 2.4, vel=0.7, seed=i * 9 + j), t0 + j * beat, pan=0.2, gain=0.09)
            lo.put("choir", choir_note(float(mtof(pad[2] + 12)), bar, "o", atk=1.0, rel=1.2, seed=i), t0, gain=0.04)
        else:
            lo.put("bell", glass(float(mtof(pad[0] + 12)), 3.0, atk=0.004, tau=1.2, vel=0.5), t0, gain=0.06)
    spec = {"pad": dict(rev=(3.0, 6000, 0.35)), "harp": dict(rev=(2.6, 8000, 0.35)), "choir": dict(rev=(3.0, 4000, 0.45)), "bell": dict(rev=(3.2, 5000, 0.5))}
    return lo.render(spec), -21.0


MODES = {"centro": lambda: centro(), "centro_perigo": lambda: centro(True), "amanita": lambda: amanita(),
         "amanita_fase": lambda: amanita(True), "final_bom": lambda: final(True), "final_ruim": lambda: final(False)}
if MODE not in MODES:
    raise SystemExit("modo desconhecido: " + MODE)
mix, lufs = MODES[MODE]()
y = master(mix, OUT + ".tmp.wav", target_lufs=lufs)
save_wav(y, OUT)
check_loop(OUT, MODE)
