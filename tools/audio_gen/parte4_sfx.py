#!/usr/bin/env python3
"""SFX, ambientes e loops da parte 4 (Antigo Mercado / Irmãs Amanita, paladar e olfato).

Uso: python3 parte4_sfx.py <pasta_sfx> <pasta_ambience> <pasta_loops> <pasta_tmp>
Avisos (tell_*) com clímax em 1,36 s (o jogo alinha o clímax ao golpe). Fungadas doce/azeda são a
pista sonora honesta dos frutos (a mesma regra da fumaça visual).
"""
import os, sys
import numpy as np
import sfx_pack_v1 as v1
from engine import SR, Loop, lp, hp, bp, glass, thump, tok, choir_note, sine_pad, mtof, harp, pluck, kalimba, to_ogg, save_loop_wav
from sfx_ata import T, N, mix, place, save, build_curve, CLIMAX
from ambience import events, periodic_mod, stereo_bed, render_to


def stone_step(i):
    r = np.random.default_rng(60 + i)
    d = 0.14
    click = bp(r.standard_normal(int(d * SR)), 1500, 6000) * v1.env(d, 0.001, 0.025)
    return mix(click * 0.7, thump(150, 90, 0.1, 0.02, 0.5) * 0.6)


def sniff(sweet):
    d = 0.55
    t = T(d)
    puff = sum(bp(N(0.12), 1200, 5000) * v1.env(0.12, 0.02, 0.06) for _ in range(1))
    parts = [(puff, 0.0, 0.5), (puff, 0.16, 0.6)]
    if sweet:
        parts.append((glass(float(mtof(84)), 0.5, atk=0.01, tau=0.25), 0.3, 0.25))
    else:
        f = 300 * (1 - 0.3 * t / d)
        sour = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(2 * np.pi * np.cumsum(f * 1.07) / SR) * v1.env(d, 0.02, 0.2)
        parts.append((sour, 0.25, 0.3))
    return place(d + 0.2, parts)


def tell_generic(midis, vowel, d=1.5, extra=None, seed=0):
    c = CLIMAX["tell"]
    y = sum(choir_note(float(mtof(m)), d, vowel, atk=0.05, rel=0.1, seed=seed + k) for k, m in enumerate(midis)) / len(midis)
    y = y[:int(d * SR)] * build_curve(d, c, 1.8, 0.05)
    parts = [(y, 0, 0.8)]
    if extra is not None:
        parts += extra(c)
    return place(d + 0.3, parts)


def tell_bote():
    # Curto e seco: um sibilo que cresce rápido (o corpo quase não avisa; o som sim).
    def extra(c):
        hiss = hp(N(0.5), 3000) * np.linspace(0, 1, int(0.5 * SR)) ** 3
        return [(hiss, c - 0.5, 0.5), (thump(120, 50, 0.3, 0.06, 1.0), c, 0.9)]
    return tell_generic([62, 63], "u", extra=extra, seed=11)


def tell_isca():
    def extra(c):
        return [(glass(float(mtof(m)), 0.6, atk=0.003, tau=0.3), c - 0.6 + k * 0.2, 0.12) for k, m in enumerate((79, 82, 86))] + [(thump(180, 80, 0.25, 0.05, 1.0), c, 0.9)]
    return tell_generic([57, 58], "o", extra=extra, seed=21)


def tell_verrugas():
    def extra(c):
        return [(tok(500 + k * 90, 0.6, seed=k), c - 0.9 + k * 0.3, 0.3 + 0.15 * k) for k in range(3)] + [(thump(160, 70, 0.2, 0.04, 0.8), c, 0.7)]
    return tell_generic([64, 67], "a", extra=extra, seed=31)


def tell_nuvem():
    def extra(c):
        breath = lp(N(1.4), 900) * build_curve(1.4, c, 1.6, 0.05)[:int(1.4 * SR)]
        return [(breath, 0, 0.6)]
    return tell_generic([60, 66], "a", extra=extra, seed=41)


def tell_oferta():
    def extra(c):
        return [(harp(float(mtof(m)), 1.0, vel=0.7, seed=m), c - 0.45 + k * 0.15, 0.35) for k, m in enumerate((69, 72, 76))]
    return tell_generic([65, 69], "o", extra=extra, seed=51)


def bote_golpe():
    swish = bp(N(0.35), 800, 5000) * np.sin(np.pi * np.clip(T(0.35) / 0.35, 0, 1)) ** 2
    return mix(swish, thump(110, 45, 0.4, 0.1, 0.8))


def isca_planta():
    return place(0.6, [(thump(200, 120, 0.15, 0.03, 0.6), 0, 0.6), (thump(200, 120, 0.15, 0.03, 0.6), 0.18, 0.5),
                       (glass(float(mtof(88)), 0.4, atk=0.003, tau=0.15), 0.05, 0.2)])


def verrugas_lanca():
    return place(0.7, [(tok(700 + 80 * k, 0.8, seed=k), k * 0.06, 0.6) for k in range(5)])


def nuvem_sopro():
    return lp(N(1.2), 1200) * v1.env(1.2, 0.15, 0.7)


def oferta_cai():
    return place(0.7, [(thump(260, 160, 0.12, 0.03, 0.5), 0, 0.6), (thump(240, 150, 0.12, 0.03, 0.5), 0.12, 0.6)])


def fruta_real():
    arp = [(kalimba(float(mtof(m)), 1.0, vel=0.8, seed=m), 0.06 * k, 0.5) for k, m in enumerate((72, 76, 79, 84))]
    return place(1.2, arp)


def fruta_falsa():
    pop = thump(300, 90, 0.2, 0.04, 1.0)
    fizz = bp(N(0.6), 800, 4000) * v1.env(0.6, 0.005, 0.25)
    t = T(0.5)
    sour = np.sin(2 * np.pi * np.cumsum(420 * (1 - 0.5 * t / 0.5)) / SR) * v1.env(0.5, 0.01, 0.2)
    return mix(pop, fizz * 0.5, sour * 0.3)


def fome_vazia():
    t = T(0.3)
    return np.sin(2 * np.pi * np.cumsum(180 * (1 - 0.3 * t / 0.3)) / SR) * v1.env(0.3, 0.01, 0.12) * 0.8


def fome_saciada():
    return place(0.6, [(glass(float(mtof(m)), 0.5, atk=0.003, tau=0.2), 0.05 * k, 0.4) for k, m in enumerate((76, 83))])


def coroa_ativa():
    thorns = [(tok(900 + 120 * k, 0.6, seed=10 + k), 0.04 * k, 0.4) for k in range(6)]
    pad = sine_pad(float(mtof(64)), 1.2, atk=0.05, rel=0.8, seed=3)
    return place(1.4, thorns + [(pad, 0, 0.3)])


def coroa_reflete():
    return mix(thump(140, 60, 0.4, 0.08, 1.0), bp(N(0.3), 2000, 8000) * v1.env(0.3, 0.001, 0.08) * 0.7,
               glass(float(mtof(91)), 0.6, atk=0.002, tau=0.2) * 0.3)


def irmas_rugido():
    a = sum(choir_note(float(mtof(m)), 2.2, "u", atk=0.2, rel=0.8, seed=m) for m in (38, 50, 51)) / 3
    b = sum(choir_note(float(mtof(m)), 2.2, "a", atk=0.4, rel=0.8, seed=m + 1) for m in (45, 57, 58)) / 3
    return place(2.8, [(a, 0, 0.8), (b, 0.3, 0.7)])


def dor(f0):
    t = T(0.4)
    y = np.sin(2 * np.pi * np.cumsum(f0 * (1 - 0.35 * t / 0.4)) / SR) + 0.5 * np.sin(2 * np.pi * np.cumsum(f0 * 1.05 * (1 - 0.35 * t / 0.4)) / SR)
    return lp(y, 2600) * v1.env(0.4, 0.01, 0.15)


def bencao_coroa():
    d = 4.6
    pad = sum(sine_pad(float(mtof(m)), 2.6, atk=0.6, rel=1.6, seed=m) for m in (52, 59, 64, 68, 71)) / 5
    arp = [(harp(float(mtof(m)), 2.6, vel=0.8, seed=m), 0.35 + 0.13 * k, 0.5) for k, m in enumerate((64, 68, 71, 76, 80))]
    ch = choir_note(float(mtof(68)), 2.0, "o", atk=0.5, rel=1.6, seed=29)
    return v1.reverb(place(d, [(pad, 0, 0.9), (ch, 0.2, 0.6)] + arp), 1.8, 0.4)


def amb_mercado(n):
    lo = Loop(n, seed=451)
    t, L = lo.t(), lo.L
    stereo_bed(lo, "bed", lambda p: lo.pnoise(200, 1500) * periodic_mod(t, L, [(3, 0.4, p), (8, 0.2, 2 * p)]), 0.03)
    # Placas rangendo e sininhos de porta, longe.
    events(lo, "life", lambda r: glass(float(mtof(r.choice([84, 88, 91]))), 1.6, atk=0.003, tau=0.6), 5.0, 0.03, jitter=0.5)
    events(lo, "life", lambda r: tok(float(r.uniform(250, 400)), 0.5, seed=int(r.integers(1_000_000))), 3.2, 0.025, start=1.1, jitter=0.6)
    return lo, {"bed": dict(rev=(1.8, 5000, 0.12)), "life": dict(rev=(2.4, 7000, 0.3))}, -28.0


def amb_porao(n):
    lo = Loop(n, seed=452)
    t, L = lo.t(), lo.L
    stereo_bed(lo, "bed", lambda p: lo.pnoise(80, 500) * periodic_mod(t, L, [(2, 0.3, p)]), 0.03)
    events(lo, "drip", lambda r: glass(float(r.uniform(1400, 2200)), 0.5, atk=0.001, tau=0.08), 1.7, 0.05, jitter=0.6)
    return lo, {"bed": dict(rev=(2.6, 3000, 0.25)), "drip": dict(rev=(2.8, 5000, 0.45))}, -28.0


def memoria_moeda(n):
    lo = Loop(n, seed=461)
    events(lo, "a", lambda r: glass(float(r.uniform(2400, 3200)), 0.8, atk=0.001, tau=0.25), 1.3, 0.04, pan=(-0.2, 0.2), jitter=0.4)
    return lo, {"a": dict(rev=(2.2, 8000, 0.4))}


def memoria_pano(n):
    lo = Loop(n, seed=462)
    t, L = lo.t(), lo.L
    lo.put("a", lo.pnoise(400, 2500) * periodic_mod(t, L, [(4, 0.6, 0.0)]), 0.0, gain=0.05)
    events(lo, "a", lambda r: bp(r.standard_normal(int(0.15 * SR)), 600, 3000) * v1.env(0.15, 0.01, 0.08), 1.5, 0.05, jitter=0.5)
    return lo, {"a": dict(rev=(1.6, 5000, 0.25))}


def build(sfx, amb_dir, loop_dir, tmp):
    for i in range(3):
        save(sfx, "passo_pedra_%02d" % (i + 1), stone_step(i), 0.7)
    save(sfx, "fungada_doce", sniff(True), 0.6)
    save(sfx, "fungada_azeda", sniff(False), 0.6)
    for name, fn in (("tell_bote", tell_bote), ("tell_isca", tell_isca), ("tell_verrugas", tell_verrugas),
                     ("tell_nuvem", tell_nuvem), ("tell_oferta", tell_oferta)):
        save(sfx, name, fn(), 0.85, trim=False)
    for name, fn, pk in (("bote_golpe", bote_golpe, 0.9), ("isca_planta", isca_planta, 0.8), ("verrugas_lanca", verrugas_lanca, 0.8),
                         ("nuvem_sopro", nuvem_sopro, 0.7), ("oferta_cai", oferta_cai, 0.8), ("fruta_real", fruta_real, 0.7),
                         ("fruta_falsa", fruta_falsa, 0.85), ("fome_vazia", fome_vazia, 0.6), ("fome_saciada", fome_saciada, 0.6),
                         ("coroa_ativa", coroa_ativa, 0.7), ("coroa_reflete", coroa_reflete, 0.9), ("irmas_rugido", irmas_rugido, 0.85),
                         ("phalloides_dor", lambda: dor(480), 0.7), ("pantherina_dor", lambda: dor(620), 0.7),
                         ("irmas_dor", lambda: dor(540), 0.7), ("bencao_coroa", bencao_coroa, 0.8)):
        save(sfx, name, fn(), pk)
    for name, fn in (("amb_mercado", amb_mercado), ("amb_porao", amb_porao)):
        lo, spec, lufs = fn(int(48 * SR))
        w = os.path.join(tmp, name + ".wav")
        render_to(lo, spec, w, lufs=lufs)
        to_ogg(w, os.path.join(amb_dir, name + ".ogg"), quality=4)
    for name, fn, secs in (("memoria_moeda", memoria_moeda, 6.0), ("memoria_pano", memoria_pano, 6.0)):
        lo, spec = fn(int(secs * SR))
        m = lo.render(spec).mean(axis=0)
        m = m / (np.max(np.abs(m)) + 1e-9) * 0.5
        save_loop_wav(m, os.path.join(loop_dir, name + ".wav"))


if __name__ == "__main__":
    for folder in sys.argv[1:5]:
        os.makedirs(folder, exist_ok=True)
    build(*sys.argv[1:5])
