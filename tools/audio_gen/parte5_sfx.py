#!/usr/bin/env python3
"""SFX, ambientes e loops da parte 5 (O Centro / Amanita, sinestesia).

Uso: python3 parte5_sfx.py <pasta_sfx> <pasta_ambience> <pasta_loops> <pasta_tmp>
Avisos com clímax em 1,36 s. O eco de input tem som próprio (eco_repete), separado dos avisos.
"""
import os, sys
import numpy as np
import sfx_pack_v1 as v1
from engine import SR, Loop, lp, hp, bp, glass, thump, tok, choir_note, sine_pad, mtof, harp, kalimba, to_ogg, save_loop_wav
from sfx_ata import T, N, mix, place, save, build_curve, CLIMAX
from ambience import events, periodic_mod, stereo_bed, render_to


def micelio_step(i):
    r = np.random.default_rng(80 + i)
    d = 0.16
    soft = lp(r.standard_normal(int(d * SR)), 900) * v1.env(d, 0.005, 0.05)
    return mix(soft, glass(float(r.uniform(1800, 2600)), 0.15, atk=0.002, tau=0.04) * 0.15)


def tell(midis, vowel, extra, seed):
    d, c = 1.5, CLIMAX["tell"]
    y = sum(choir_note(float(mtof(m)), d, vowel, atk=0.05, rel=0.1, seed=seed + k) for k, m in enumerate(midis)) / len(midis)
    y = y[:int(d * SR)] * build_curve(d, c, 1.8, 0.05)
    return place(d + 0.3, [(y, 0, 0.75)] + extra(c))


def tell_anel():
    return tell([53, 60], "o", lambda c: [(thump(80, 36, 0.5, 0.12, 1.0), c, 1.0)], 11)


def tell_esporos():
    return tell([65, 68], "u", lambda c: [(glass(float(mtof(m)), 0.5, atk=0.003, tau=0.2), c - 0.5 + k * 0.17, 0.15) for k, m in enumerate((84, 87, 91))] + [(thump(160, 90, 0.2, 0.04, 0.9), c, 0.8)], 21)


def tell_pintas():
    def extra(c):
        parts, k = [], 0.1
        while k < c:
            parts.append((tok(900 + 200 * (k / c), 0.5, seed=int(k * 100)), k, 0.15 + 0.4 * k / c))
            k += 0.2 * (1.1 - k / c) + 0.03
        return parts + [(thump(140, 70, 0.25, 0.05, 0.8), c, 0.8)]
    return tell([60, 67], "a", extra, 31)


def tell_raiz():
    return tell([48, 55], "o", lambda c: [(lp(N(0.8), 500) * np.linspace(0, 1, int(0.8 * SR)) ** 2, c - 0.8, 0.5), (thump(70, 30, 0.6, 0.15, 1.0), c, 1.0)], 41)


def anel_onda():
    return mix(thump(75, 34, 0.7, 0.18, 1.0), glass(float(mtof(77)), 0.8, atk=0.002, tau=0.3) * 0.25)


def esporos_soltos():
    return place(0.8, [(glass(float(mtof(m)), 0.6, atk=0.003, tau=0.25), k * 0.08, 0.4) for k, m in enumerate((79, 84, 86, 91))])


def pintas_caem():
    return place(0.8, [(tok(700 + 60 * k, 0.7, seed=k), k * 0.07, 0.5) for k in range(6)])


def raiz_irrompe():
    return mix(thump(60, 28, 0.7, 0.2, 1.0), v1.crackles(0.4, 900, f_range=(500, 2500), decay=0.1) * 0.6)


def amanita_canto():
    y = sum(choir_note(float(mtof(m)), 3.0, "a", atk=0.6, rel=1.2, seed=m) for m in (41, 53, 56, 60, 65)) / 5
    box = place(3.0, [(kalimba(float(mtof(m)) * 2 ** (0.18 / 12), 1.6, vel=0.6, seed=m), 0.5 + k * 0.3, 0.3) for k, m in enumerate((77, 80, 84, 89))])
    return mix(y, box)


def amanita_dor():
    t = T(0.5)
    f = 400 * (1 - 0.3 * t / 0.5)
    return lp(np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.5 * np.sin(2 * np.pi * np.cumsum(f * 1.5) / SR), 2400) * v1.env(0.5, 0.01, 0.2)


def amanita_fala():
    return place(1.2, [(glass(float(mtof(m)), 1.0, atk=0.01, tau=0.5), k * 0.12, 0.3) for k, m in enumerate((72, 76))])


def fala_interrompida():
    t = T(0.6)
    y = np.sin(2 * np.pi * np.cumsum(600 * (1 - 0.6 * t / 0.6)) / SR) * v1.env(0.6, 0.005, 0.3)
    return mix(y, thump(120, 50, 0.4, 0.1, 0.8))


def eco_repete():
    base = glass(float(mtof(81)), 0.6, atk=0.002, tau=0.2)
    return place(0.9, [(base, 0, 0.4), (base, 0.12, 0.25), (base, 0.24, 0.12)])


def oxalis_abre():
    return place(1.4, [(harp(float(mtof(m)), 1.2, vel=0.7, seed=m), k * 0.09, 0.4) for k, m in enumerate((67, 71, 74, 79))])


def bencao_oxalis():
    d = 4.6
    pad = sum(sine_pad(float(mtof(m)), 2.6, atk=0.6, rel=1.6, seed=m) for m in (55, 62, 67, 71, 74)) / 5
    arp = [(harp(float(mtof(m)), 2.6, vel=0.8, seed=m), 0.35 + 0.13 * k, 0.5) for k, m in enumerate((67, 71, 74, 79, 83))]
    return v1.reverb(place(d, [(pad, 0, 0.9)] + arp), 1.8, 0.4)


def amb_centro(n):
    lo = Loop(n, seed=551)
    t, L = lo.t(), lo.L
    stereo_bed(lo, "bed", lambda p: lo.pnoise(60, 400) * periodic_mod(t, L, [(2, 0.4, p)]), 0.03)
    lo.put("hum", lo.drone(55.0, harmonics=((1, 1.0), (2, 0.4), (3, 0.2)), beat_cents=4.0), 0.0, gain=0.02)
    events(lo, "life", lambda r: glass(float(mtof(r.choice([79, 84, 86, 91]))), 2.0, atk=0.004, tau=0.8), 4.0, 0.03, jitter=0.5)
    return lo, {"bed": dict(rev=(2.8, 3000, 0.25)), "hum": dict(rev=(3.0, 2000, 0.3)), "life": dict(rev=(3.0, 7000, 0.45))}, -28.0


def amb_camara(n):
    lo = Loop(n, seed=552)
    t, L = lo.t(), lo.L
    stereo_bed(lo, "bed", lambda p: lo.pnoise(40, 300) * periodic_mod(t, L, [(1, 0.5, p)]), 0.035)
    # Batimento lento: a Rede respira.
    events(lo, "beat", lambda r: thump(55, 30, 0.6, 0.15, 0.8), 2.4, 0.06, jitter=0.0)
    return lo, {"bed": dict(rev=(3.0, 2500, 0.3)), "beat": dict(rev=(2.4, 2000, 0.25))}, -28.0


def build(sfx, amb_dir, loop_dir, tmp):
    for i in range(3):
        save(sfx, "passo_micelio_%02d" % (i + 1), micelio_step(i), 0.7)
    for name, fn in (("tell_anel", tell_anel), ("tell_esporos_sonho", tell_esporos), ("tell_pintas", tell_pintas), ("tell_raiz", tell_raiz)):
        save(sfx, name, fn(), 0.85, trim=False)
    for name, fn, pk in (("anel_onda", anel_onda, 0.9), ("esporos_soltos", esporos_soltos, 0.7), ("pintas_caem", pintas_caem, 0.8),
                         ("raiz_irrompe", raiz_irrompe, 0.9), ("amanita_canto", amanita_canto, 0.85), ("amanita_dor", amanita_dor, 0.7),
                         ("amanita_fala", amanita_fala, 0.5), ("fala_interrompida", fala_interrompida, 0.8), ("eco_repete", eco_repete, 0.6),
                         ("oxalis_abre", oxalis_abre, 0.7), ("bencao_oxalis", bencao_oxalis, 0.8)):
        save(sfx, name, fn(), pk)
    for name, fn in (("amb_centro", amb_centro), ("amb_camara", amb_camara)):
        lo, spec, lufs = fn(int(48 * SR))
        w = os.path.join(tmp, name + ".wav")
        render_to(lo, spec, w, lufs=lufs)
        to_ogg(w, os.path.join(amb_dir, name + ".ogg"), quality=4)


if __name__ == "__main__":
    for folder in sys.argv[1:5]:
        os.makedirs(folder, exist_ok=True)
    build(*sys.argv[1:5])
