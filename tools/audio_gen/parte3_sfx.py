#!/usr/bin/env python3
"""SFX, ambientes e loops posicionais da parte 3 (Campos de Cultivo / Claviceps, chefe da audição).

Uso: python3 parte3_sfx.py <pasta_sfx> <pasta_ambience> <pasta_loops> <pasta_tmp>
Avisos (tell_*) têm o clímax em 1,36 s, como os do Cordyceps: o jogo desloca a reprodução para o clímax
cair no golpe. O Claviceps só mente na DIREÇÃO (posição do som na fase II), nunca no instante.
"""
import os
import sys
import numpy as np

import sfx_pack_v1 as v1
from engine import (SR, Loop, lp, hp, bp, glass, thump, tok, choir_note, sine_pad, mtof, fade_ends, harp,
                    master, save_wav, check_loop, to_ogg, save_loop_wav)
from sfx_ata import T, N, mix, place, save, build_curve, CLIMAX
from ambience import events, periodic_mod, stereo_bed, cricket, bird, render_to

rng = np.random.default_rng(3003)


def straw_step(i):
    """Passo na palha: estalos secos de colmo + leve roçar."""
    r = np.random.default_rng(40 + i)
    d = 0.16
    crunch = v1.crackles(d, 700, tau_range=(0.001, 0.003), f_range=(1800, 6000), decay=0.05)
    brush = bp(r.standard_normal(int(d * SR)), 900, 4000) * v1.env(d, 0.004, 0.04) * 0.4
    body = thump(120, 60, 0.12, 0.03, 0.5)
    return mix(crunch, brush, body * 0.5)


def choir_swell(midis, d, c, vowel="a", seed=0):
    """Coro que cresce até o clímax e corta (sem cauda longa que confunda o próximo aviso)."""
    y = sum(choir_note(float(mtof(m)), d, vowel, atk=0.05, rel=0.1, seed=seed + k) for k, m in enumerate(midis)) / len(midis)
    return y[:int(d * SR)] * build_curve(d, c, 1.7, 0.05)[:len(y[:int(d * SR)])]


def tell_coro():
    d, c = 1.5, CLIMAX["tell"]
    voices = choir_swell([59, 60, 66], d, c, "o", seed=11)
    stomp = thump(90, 40, 0.5, 0.12, 1.0)
    return place(d + 0.4, [(voices, 0, 0.8), (stomp, c, 1.0)])


def coro_eco():
    """Eco falso: frase do coro que cresce até o clímax como um aviso, mas sem o golpe no fim."""
    d, c = 1.5, CLIMAX["tell"]
    voices = choir_swell([62, 63, 69], d, c, "a", seed=17)
    return place(d + 0.4, [(voices, 0, 1.0)])


def tell_chuva():
    d, c = 1.5, CLIMAX["tell"]
    parts = []
    k = 0.1
    while k < c:
        # Grãos secos sacudidos numa peneira, cada vez mais densos.
        parts.append((v1.crackles(0.05, 400, f_range=(1500, 4200), decay=0.02), k, 0.25 + 0.6 * k / c))
        k += 0.16 * (1.1 - k / c) + 0.025
    whistle = np.sin(2 * np.pi * np.cumsum(1800 - 900 * np.clip(T(d) / c, 0, 1)) / SR) * build_curve(d, c, 1.5, 0.03)
    parts.append((whistle, 0, 0.25))
    parts.append((thump(140, 70, 0.25, 0.05, 0.8), c, 0.8))
    return place(d + 0.3, parts)


def tell_ceifa():
    d, c = 1.5, CLIMAX["tell"]
    t = T(d)
    # Lâmina sendo afiada: raspadas que aceleram + uma nota cantada aguda.
    parts = []
    k, gap = 0.1, 0.32
    while k < c - 0.02:
        scrape = bp(N(0.09), 2500, 7000) * v1.env(0.09, 0.01, 0.03)
        parts.append((scrape, k, 0.3 + 0.6 * k / c))
        k += gap
        gap = max(0.06, gap * 0.8)
    sing = choir_note(float(mtof(78)), d, "e", atk=0.05, rel=0.1, seed=21)[:len(t)] * build_curve(d, c, 2.0, 0.04)
    parts.append((sing, 0, 0.35))
    parts.append((v1.sweep(0.18, 5000, 1500) * v1.env(0.18, 0.001, 0.05), c, 0.9))
    return place(d + 0.3, parts)


def tell_grande_coro():
    """Respiração grave e contida (o aviso real da falsa calma): baixa, mas com o clímax exato."""
    d, c = 2.2, 1.8
    t = T(d)
    breath = lp(N(d), 600) * build_curve(d, c, 2.2, 0.05)
    hum = choir_swell([47, 54], d, c, "u", seed=31)
    tick = [(tok(220, 0.6, seed=k), c - (2 - k) * (c / 3.0) + 0.0, 0.25 + 0.2 * k) for k in range(2)]
    return place(d + 0.3, [(breath, 0, 0.6), (hum, 0, 0.7), (thump(70, 32, 0.6, 0.2, 1.0), c, 1.0)] + tick)


def coro_onda():
    return mix(thump(80, 36, 0.6, 0.15, 1.0), lp(N(0.5), 400) * v1.env(0.5, 0.003, 0.12) * 0.6)


def esporao_chuva():
    parts = [(v1.crackles(0.08, 500, f_range=(900, 3200), decay=0.03), k * 0.07, 0.8) for k in range(5)]
    return place(0.7, parts)


def ceifa_corte():
    swish = bp(N(0.4), 1200, 6500) * np.sin(np.pi * np.clip(T(0.4) / 0.4, 0, 1)) ** 2
    ring = glass(float(mtof(90)), 0.8, atk=0.002, tau=0.25)
    return mix(swish, ring * 0.3)


def claviceps_pouso():
    return mix(thump(70, 30, 0.8, 0.2, 1.0), v1.crackles(0.3, 900, f_range=(800, 3000), decay=0.08) * 0.6)


def grande_coro_explode():
    burst = sum(choir_note(float(mtof(m)), 0.9, "a", atk=0.005, rel=0.4, seed=40 + m) for m in (47, 48, 54, 59, 60)) / 5
    return mix(burst * v1.env(len(burst) / SR, 0.002, 0.3), thump(60, 28, 1.0, 0.3, 1.0), lp(N(0.8), 900) * v1.env(0.8, 0.002, 0.2) * 0.5)


def claviceps_rugido():
    y = sum(choir_note(float(mtof(m)), 2.4, "o", atk=0.25, rel=0.8, seed=60 + m) for m in (35, 47, 48, 54)) / 4
    return mix(y, thump(55, 28, 1.2, 0.4, 0.7))


def claviceps_dor():
    t = T(0.45)
    f = 520 * (1 - 0.35 * t / 0.45)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.6 * np.sin(2 * np.pi * np.cumsum(f * 1.06) / SR)
    return lp(y, 2500) * v1.env(0.45, 0.01, 0.15)


def esporao_impacto():
    return mix(v1.crackles(0.12, 900, f_range=(1000, 4000), decay=0.04), thump(160, 80, 0.15, 0.04, 0.6))


def lavanda_revela():
    arp = [(glass(float(mtof(m)), 1.6, atk=0.003, tau=0.6), 0.07 * k, 0.5) for k, m in enumerate((74, 79, 83, 86, 91))]
    air = hp(N(1.4), 5000) * v1.env(1.4, 0.15, 0.4) * 0.12
    return v1.reverb(place(1.8, arp + [(air, 0, 1.0)]), 1.2, 0.35)


def bencao_lavanda():
    d = 4.6
    pad = sum(sine_pad(float(mtof(m)), 2.6, atk=0.6, rel=1.6, seed=m) for m in (57, 62, 66, 69, 74)) / 5
    arp = [(harp(float(mtof(m)), 2.6, vel=0.8, seed=m), 0.35 + 0.13 * k, 0.5) for k, m in enumerate((69, 74, 78, 81, 86))]
    ch = choir_note(float(mtof(66)), 2.0, "o", atk=0.5, rel=1.6, seed=19)
    return v1.reverb(place(d, [(pad, 0, 0.9), (ch, 0.2, 0.6)] + arp), 1.8, 0.4)


# ------------------------------------------------------------------ ambientes e loops (circulares)
def amb_campo(n):
    lo = Loop(n, seed=401)
    t, L = lo.t(), lo.L
    # Vento no centeio: ruído médio com rajadas lentas; grilos de fim de tarde.
    stereo_bed(lo, "bed", lambda p: lo.pnoise(250, 1800) * periodic_mod(t, L, [(4, 0.45, p), (9, 0.2, 2 * p)]), 0.032)
    stereo_bed(lo, "bed", lambda p: lo.pnoise(3000, 8000) * (0.25 + 0.2 * np.sin(2 * np.pi * 6 * t / L + p)), 0.010)
    events(lo, "life", lambda r: cricket(float(r.uniform(3900, 4600)), int(r.integers(2, 5)), int(r.integers(1_000_000))), 0.8, 0.045, jitter=0.3)
    events(lo, "life", lambda r: bird(r, float(r.uniform(2200, 3200))), 7.0, 0.035, start=2.3, jitter=0.5)
    return lo, {"bed": dict(rev=(1.6, 6000, 0.06)), "life": dict(rev=(2.4, 8000, 0.25))}, -28.0


def amb_moinho(n):
    lo = Loop(n, seed=402)
    t, L = lo.t(), lo.L
    stereo_bed(lo, "bed", lambda p: lo.pnoise(120, 700) * periodic_mod(t, L, [(3, 0.3, p)]), 0.03)
    # Madeira do moinho parado rangendo ao vento; poeira de farinha caindo.
    for k in range(int(L / 4.0)):
        tt = 1.0 + k * 4.0 + float(lo.rng.uniform(-0.6, 0.6))
        dur = float(lo.rng.uniform(0.5, 0.9))
        tm = np.arange(int(dur * SR)) / SR
        f = 210 * (150 / 210) ** (tm / dur)
        saw = 2 * ((np.cumsum(f) / SR) % 1) - 1
        creak = lp(saw, 1300) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 70 * tm))) * np.sin(np.pi * tm / dur) ** 1.5
        lo.put("wood", creak, tt, pan=float(lo.rng.uniform(-0.5, 0.5)), gain=0.05)
    stereo_bed(lo, "dust", lambda p: lo.pnoise(4000, 9000) * 0.3, 0.008)
    return lo, {"bed": dict(rev=(2.2, 4000, 0.15)), "wood": dict(rev=(2.6, 4000, 0.35)), "dust": dict()}, -28.0


def memoria_sino(n):
    lo = Loop(n, seed=411)
    events(lo, "a", lambda r: glass(float(mtof(r.choice([79, 83, 86]))), 2.4, atk=0.002, tau=0.9), 2.6, 0.04, pan=(-0.2, 0.2), jitter=0.3)
    events(lo, "a", lambda r: tok(float(r.uniform(700, 900)), 0.4, seed=int(r.integers(1_000_000))), 2.6, 0.02, pan=(-0.2, 0.2), start=1.3, jitter=0.3)
    return lo, {"a": dict(rev=(2.6, 7000, 0.45))}


def memoria_palha(n):
    lo = Loop(n, seed=412)
    events(lo, "a", lambda r: v1.crackles(0.12, 300, f_range=(1500, 5000), decay=0.05), 0.6, 0.05, pan=(-0.2, 0.2), jitter=0.6)
    lo.put("a", lo.drone(110.0, harmonics=((1, 1.0), (2, 0.3)), beat_cents=6.0), 0.0, gain=0.012)
    return lo, {"a": dict(rev=(1.8, 5000, 0.30))}


def build(sfx, amb_dir, loop_dir, tmp):
    for i in range(3):
        save(sfx, "passo_palha_%02d" % (i + 1), straw_step(i), 0.7)
    save(sfx, "tell_coro", tell_coro(), 0.85, trim=False)
    save(sfx, "tell_chuva", tell_chuva(), 0.85, trim=False)
    save(sfx, "coro_eco", coro_eco(), 0.8, trim=False)
    save(sfx, "tell_ceifa", tell_ceifa(), 0.85, trim=False)
    save(sfx, "tell_grande_coro", tell_grande_coro(), 0.8, trim=False)
    save(sfx, "coro_onda", coro_onda(), 0.9)
    save(sfx, "esporao_chuva", esporao_chuva(), 0.8)
    save(sfx, "ceifa_corte", ceifa_corte(), 0.85)
    save(sfx, "claviceps_pouso", claviceps_pouso(), 0.9)
    save(sfx, "grande_coro_explode", grande_coro_explode(), 0.9)
    save(sfx, "claviceps_rugido", claviceps_rugido(), 0.85)
    save(sfx, "claviceps_dor", claviceps_dor(), 0.7)
    save(sfx, "esporao_impacto", esporao_impacto(), 0.8)
    save(sfx, "lavanda_revela", lavanda_revela(), 0.7)
    save(sfx, "bencao_lavanda", bencao_lavanda(), 0.8)
    for name, fn in (("amb_campo", amb_campo), ("amb_moinho", amb_moinho)):
        lo, spec, lufs = fn(int(48 * SR))
        w = os.path.join(tmp, name + ".wav")
        render_to(lo, spec, w, lufs=lufs)
        to_ogg(w, os.path.join(amb_dir, name + ".ogg"), quality=4)
    for name, fn, secs in (("memoria_sino", memoria_sino, 8.0), ("memoria_palha", memoria_palha, 6.0)):
        lo, spec = fn(int(secs * SR))
        m = lo.render(spec).mean(axis=0)
        m = m / (np.max(np.abs(m)) + 1e-9) * 0.5
        save_loop_wav(m, os.path.join(loop_dir, name + ".wav"))
        print(f"[{name}] {secs:.3f}s loop WAV com smpl")


if __name__ == "__main__":
    for folder in sys.argv[1:5]:
        os.makedirs(folder, exist_ok=True)
    build(*sys.argv[1:5])
