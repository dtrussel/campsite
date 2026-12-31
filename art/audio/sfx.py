"""One-shot sound effects (feature 016). Run: tools/build_audio.sh

Each effect is written as game/assets/audio/sfx/<id>_<n>.ogg; the
AudioManager picks a random variant. The ids match Fx.burst kinds where
a burst already exists (hit, wood, stone, ...), so those play for free.
Tone: warm, toy-like and never harsh; the players are young kids.
"""
import numpy as np

from dsp import (RATE, bandpass, bell, brown, env_adsr, env_perc, fade, highpass, knock, lowpass, midi_hz, noise, owl,
                 pad, place, pluck, reverb, rng, sine, soft_clip, soft_tone, sweep, t_axis, write)


def silence(seconds):
    return np.zeros(int(seconds * RATE))


def hit(v):
    """Leo's stick connecting: a padded thwack."""
    d = 0.22
    r = rng(100 + v)
    thump = sine(sweep(190 + 20 * v, 55, d), d) * env_perc(d, 0.001, 0.045)
    snap = bandpass(noise(d, 10 + v), 1800 + 300 * v, 1.5) * env_perc(d, 0.0005, 0.018)
    body = knock(420 + r.uniform(-40, 40), d, seed=20 + v, q=4.0)
    return soft_clip(thump * 1.2 + snap * 1.4 + body * 0.5, 1.5)


def wood(v):
    """Chop: axe-ish knock plus a splintery tick."""
    d = 0.35
    a = knock(520 + 60 * v, d, seed=30 + v, q=5.0)
    split = highpass(noise(d, 40 + v), 2500) * env_perc(d, 0.001, 0.03) * 0.5
    x = a + split
    x = place(x, knock(700 + 40 * v, 0.2, seed=50 + v) * 0.35, 0.07)
    return reverb(x, 0.12, 0.6)


def stone(v):
    """Pick on rock: a bright clink with inharmonic partials."""
    d = 0.45
    t = t_axis(d)
    base = 1900 + 230 * v
    x = np.zeros(len(t))
    for ratio, amp, life in ((1.0, 1.0, 0.09), (1.73, 0.6, 0.06), (2.61, 0.4, 0.04), (3.9, 0.25, 0.03)):
        x += amp * np.sin(2 * np.pi * base * ratio * t) * np.exp(-t / life)
    click = bandpass(noise(d, 60 + v), 4000, 1.0) * env_perc(d, 0.0003, 0.006)
    thud = sine(sweep(160, 70, d), d) * env_perc(d, 0.001, 0.03)
    return reverb(x * 0.5 + click + thud * 0.8, 0.15, 0.7)


def rustle(seconds, seed, center=3500.0):
    n = noise(seconds, seed)
    wobble = 0.5 + 0.5 * np.abs(np.sin(2 * np.pi * rng(seed).uniform(9, 14) * t_axis(seconds)))
    return bandpass(n, center, 1.2) * wobble * env_adsr(seconds, 0.03, seconds * 0.6)


def berries(v):
    """Leafy rustle and a juicy little pop."""
    x = rustle(0.3, 70 + v)
    pop = sine(sweep(500 + 80 * v, 1300, 0.07, 0.5), 0.07) * env_perc(0.07, 0.001, 0.02)
    return place(x * 0.7, pop, 0.12 + 0.03 * v)


def leaves(v):
    """A soft armful of leaves: two rustles, no pop."""
    out = rustle(0.35, 75 + v, 2800)
    return place(out, rustle(0.25, 77 + v, 4200) * 0.6, 0.1)


def resin(v):
    """Knock on a pine plus a sticky gloop."""
    d = 0.4
    x = knock(460 + 40 * v, 0.25, seed=80 + v) * 0.7
    f = sweep(420, 170, 0.22, 0.6) * (1 + 0.08 * np.sin(2 * np.pi * 28 * t_axis(0.22)))
    gloop = lowpass(sine(f, 0.22), 1200) * env_adsr(0.22, 0.01, 0.1)
    out = np.zeros(int(d * RATE))
    place(out, x, 0.0)
    place(out, gloop * 0.8, 0.09)
    return reverb(out, 0.12, 0.5)


def dust(v):
    """Torch pushed into the ground: soft earthy thud."""
    d = 0.35
    x = lowpass(noise(d, 90 + v), 600) * env_perc(d, 0.004, 0.06) * 2.5
    thump = sine(sweep(120, 50, d), d) * env_perc(d, 0.002, 0.05)
    return x + thump


def heal(v):
    """Warm two-note rise."""
    notes = [(76, 0.0), (83, 0.09)] if v == 0 else [(74, 0.0), (81, 0.09)]
    out = silence(0.9)
    for n, at in notes:
        place(out, soft_tone(midi_hz(n), 0.6, 0.01, 0.4, (1.0, 0.3, 0.1)) * env_perc(0.6, 0.01, 0.25), at)
    return reverb(out, 0.3, 1.2)


def level_up(v):
    """Rising bell arpeggio with a shimmer on top."""
    out = silence(1.8)
    for i, n in enumerate((72, 76, 79, 84)):
        place(out, bell(midi_hz(n), 1.2) * (0.8 + 0.1 * i), i * 0.08)
    shimmer = highpass(noise(1.0, 120), 6000) * env_adsr(1.0, 0.25, 0.7) * 0.08
    place(out, shimmer, 0.25)
    place(out, bell(midi_hz(88), 1.0, 0.6) * 0.5, 0.34)
    return reverb(out, 0.35, 1.8)


def sparkle(v):
    """Tiny XP chime."""
    out = silence(0.6)
    base = (91, 88)[v % 2]
    place(out, bell(midi_hz(base), 0.4, 0.5) * 0.7, 0.0)
    place(out, bell(midi_hz(base + 5), 0.4, 0.5) * 0.5, 0.06)
    return reverb(out, 0.25, 0.9)


def shadow_spawn(v):
    """Dark whoosh rising out of the ground, with a low growl."""
    d = 1.1
    t = t_axis(d)
    n = noise(d, 130 + v)
    cutoff = 200 + 1400 * (t / d) ** 1.5
    whoosh = lowpass(n, cutoff) * np.sin(np.pi * t / d) ** 2 * 2.0
    growl = (sine(62 + 4 * v + 3 * np.sin(2 * np.pi * 7 * t), d) + 0.5 * sine(93 + 5 * v, d))
    growl = soft_clip(growl * 1.5, 2.0) * env_adsr(d, 0.4, 0.4) * 0.35
    return reverb(whoosh + growl, 0.3, 1.4, damp=2000)


def shadow_death(v):
    """Cartoon 'poof' and a falling squeak; silly more than scary."""
    d = 0.6
    poof = lowpass(noise(d, 140 + v), sweep(3000, 300, d)) * env_perc(d, 0.003, 0.09) * 2.2
    squeak = sine(sweep(950 + 90 * v, 180, 0.35, 0.8), 0.35) * env_adsr(0.35, 0.005, 0.15) * 0.45
    out = poof
    place(out, squeak, 0.03)
    return reverb(out, 0.2, 0.8)


def build(v):
    """A building breaking: splintering planks."""
    out = silence(0.9)
    r = rng(150 + v)
    for i in range(5):
        place(out, knock(r.uniform(300, 700), 0.25, seed=160 + 10 * v + i) * r.uniform(0.5, 1.0), i * r.uniform(0.04, 0.08))
    crunch = bandpass(noise(0.5, 170 + v), 1400, 0.8) * env_perc(0.5, 0.002, 0.1)
    place(out, crunch, 0.0)
    return reverb(out, 0.18, 0.8)


def place_sfx(v):
    """Building placed: two solid thunks and a little settle."""
    out = silence(0.6)
    place(out, knock(260 + 20 * v, 0.3, seed=180 + v, q=3.0) * 1.2, 0.0)
    place(out, knock(340 + 20 * v, 0.25, seed=190 + v, q=4.0) * 0.7, 0.11)
    place(out, dust(v) * 0.5, 0.0)
    return reverb(out, 0.15, 0.7)


def craft(v):
    """Whittle-whittle-ding: two quick knocks and a happy chime."""
    out = silence(1.2)
    place(out, knock(820, 0.12, seed=200) * 0.6, 0.0)
    place(out, knock(900, 0.12, seed=201) * 0.6, 0.11)
    place(out, bell(midi_hz(84 + (2 if v else 0)), 0.9, 0.7) * 0.9, 0.24)
    place(out, bell(midi_hz(91 + (2 if v else 0)), 0.7, 0.5) * 0.4, 0.3)
    return reverb(out, 0.25, 1.0)


def ui_click(v):
    """Soft wooden tick for buttons."""
    d = 0.08
    return knock(1200 + 150 * v, d, seed=210 + v, q=8.0) * 0.8 + sine(1800, d) * env_perc(d, 0.0005, 0.008) * 0.3


def player_hurt(v):
    """Leo gets bonked: a padded thump and a short 'oof'-ish dip."""
    d = 0.3
    thump = sine(sweep(140, 55, d), d) * env_perc(d, 0.001, 0.05) * 1.3
    f = sweep(330 + 25 * v, 210, 0.18, 0.7)
    voice = sine(f, 0.18) + 0.5 * sine(f * 2, 0.18) + 0.3 * sine(f * 3, 0.18)
    voice = lowpass(voice, 1100) * env_adsr(0.18, 0.01, 0.08) * 0.55
    out = thump
    place(out, voice, 0.02)
    return soft_clip(out, 1.3)


def sibling_hurt(v):
    """Nela gets bonked: lighter thump, a higher little 'eep'."""
    d = 0.28
    thump = sine(sweep(170, 70, d), d) * env_perc(d, 0.001, 0.04)
    f = sweep(520 + 30 * v, 360, 0.16, 0.7)
    voice = sine(f, 0.16) + 0.4 * sine(f * 2, 0.16) + 0.2 * sine(f * 3, 0.16)
    voice = lowpass(voice, 1600) * env_adsr(0.16, 0.01, 0.07) * 0.5
    out = thump
    place(out, voice, 0.02)
    return soft_clip(out, 1.3)


def structure_hit(v):
    """An imp clawing a fence or post: a dull knock and a scratch."""
    d = 0.3
    x = knock(300 + 40 * v, 0.22, seed=240 + v, q=3.0)
    scratch = bandpass(noise(0.12, 250 + v), 2600, 2.0) * env_adsr(0.12, 0.005, 0.08) * 0.5
    out = np.zeros(int(d * RATE))
    place(out, x, 0.0)
    place(out, scratch, 0.03)
    return out


def task(v):
    """Nela says 'OK!': a friendly two-note pluck."""
    out = silence(0.8)
    a, b = ((72, 79), (74, 79), (76, 81))[v % 3]
    place(out, pluck(midi_hz(a), 0.5, 0.6, 400 + v) * 0.8, 0.0)
    place(out, pluck(midi_hz(b), 0.6, 0.6, 410 + v) * 0.8, 0.09)
    return reverb(out, 0.2, 0.8)


def repair(v):
    """A hammer tap on wood: a bright knock with a short metal ring."""
    d = 0.5
    t = t_axis(d)
    ring = sum(a * np.sin(2 * np.pi * f * t) for f, a in ((2300 + 120 * v, 0.5), (3900 + 150 * v, 0.25))) * np.exp(-t / 0.05)
    out = knock(620 + 40 * v, 0.25, seed=420 + v, q=5.0) * 0.9
    out = np.concatenate([out, np.zeros(len(t) - len(out))])
    return reverb(out + ring * 0.35, 0.15, 0.6)


def clay(v):
    """Digging clay: a wet squelch and a soft plop."""
    d = 0.4
    t = t_axis(d)
    squelch = lowpass(noise(d, 430 + v), 700 + 500 * np.sin(np.pi * t / d)) * env_adsr(d, 0.02, 0.2) * 1.8
    plop = sine(sweep(260 + 30 * v, 120, 0.12, 0.6), 0.12) * env_perc(0.12, 0.002, 0.03)
    out = squelch
    place(out, plop * 0.8, 0.18)
    return out


def mushrooms(v):
    """Picking a mushroom: a soft snap and a little pop."""
    out = rustle(0.25, 440 + v, 3000) * 0.5
    snap_ = bandpass(noise(0.05, 450 + v), 1800, 2.0) * env_perc(0.05, 0.0005, 0.008) * 1.5
    pop = sine(sweep(380 + 60 * v, 900, 0.08, 0.5), 0.08) * env_perc(0.08, 0.001, 0.025)
    place(out, snap_, 0.05)
    place(out, pop * 0.7, 0.08)
    return out


def scrap(v):
    """Rummaging junk: a tinny clank with a rattle."""
    d = 0.6
    t = t_axis(d)
    out = np.zeros(len(t))
    r = rng(460 + v)
    for k in range(3):
        base = r.uniform(900, 1600)
        tone = sum(a * np.sin(2 * np.pi * base * m * t) for m, a in ((1.0, 0.6), (2.3, 0.35), (3.7, 0.2))) * np.exp(-t / 0.06)
        place(out, tone[: int(0.3 * RATE)] * r.uniform(0.4, 0.8), k * r.uniform(0.05, 0.1))
    place(out, knock(400, 0.2, seed=470 + v) * 0.5, 0.0)
    return reverb(out, 0.15, 0.6)


def shard(v):
    """Picking up a Glow Shard: a sparkly rising chime."""
    out = silence(1.2)
    notes = (84, 88, 91, 96) if v == 0 else (86, 89, 93, 98)
    for i, n in enumerate(notes):
        place(out, bell(midi_hz(n), 0.7, 0.8) * (0.6 - 0.08 * i), i * 0.05)
    place(out, highpass(noise(0.6, 480 + v), 7000) * env_adsr(0.6, 0.05, 0.5) * 0.06, 0.05)
    return reverb(out, 0.35, 1.4)


def trap_snap(v):
    """The snap trap closing: a hard wooden clack and a spring twang."""
    d = 0.6
    clack = knock(900 + 80 * v, 0.15, seed=490 + v, q=3.0) * 1.3
    t = t_axis(0.5)
    twang = np.sin(2 * np.pi * (180 + 20 * v) * t + 3 * np.sin(2 * np.pi * 7 * t)) * np.exp(-t / 0.12) * 0.35
    out = np.zeros(int(d * RATE))
    place(out, clack, 0.0)
    place(out, twang, 0.01)
    place(out, sine(sweep(140, 60, 0.2), 0.2) * env_perc(0.2, 0.001, 0.04) * 0.8, 0.0)
    return out


def camp_bell(v):
    """The Camp Bell rung hard: three strokes of a small brass bell, each a
    clapper's tick, a bright strike and a hum that rings on."""
    out = silence(2.6)
    for i, at in enumerate((0.0, 0.3, 0.62)):
        gain = (1.0, 0.8, 0.95)[i]
        place(out, bell(midi_hz(79), 1.9, 1.5) * gain, at)
        place(out, bell(midi_hz(79) * 1.006, 1.6, 0.6) * 0.45 * gain, at)
        place(out, bell(midi_hz(67), 1.7, 0.4) * 0.4 * gain, at)
        place(out, knock(2300, 0.05, seed=880 + i, q=2.5) * 0.35 * gain, at)
    return reverb(out, 0.2, 1.6)


def bramble_spawn(v):
    """A Bramble Beast rising: creaking wood, falling dirt and a deep,
    grumpy groan (big, but more grumbly than scary)."""
    d = 2.0
    t = t_axis(d)
    groan_f = (58 + 6 * v) * (1 + 0.12 * np.sin(np.pi * t / d)) + 3 * np.sin(2 * np.pi * 6 * t)
    groan = sine(groan_f, d) + 0.6 * sine(groan_f * 2.01, d) + 0.3 * sine(groan_f * 3.02, d)
    groan = lowpass(soft_clip(groan * 1.8, 2.0), 700) * env_adsr(d, 0.35, 0.8) * 0.6
    creak = np.zeros(len(t))
    r = rng(500 + v)
    for k in range(5):
        cd = r.uniform(0.15, 0.3)
        f = sweep(r.uniform(300, 500), r.uniform(200, 350), cd)
        c = bandpass(sine(f, cd) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * r.uniform(40, 70) * t_axis(cd)))), 900, 2.0)
        place(creak, c * env_adsr(cd, 0.02, 0.08) * 0.5, r.uniform(0.0, 1.4))
    dirt = lowpass(noise(d, 510 + v), 1200) * env_adsr(d, 0.1, 1.2) * 0.4
    return reverb(groan + creak + dirt, 0.3, 1.6, damp=2200)


def bramble_death(v):
    """A Bramble Beast collapsing: a big branch crack and a shower of
    leaves."""
    d = 1.5
    crack = np.zeros(int(d * RATE))
    r = rng(520 + v)
    for k in range(6):
        place(crack, knock(r.uniform(250, 600), 0.2, seed=530 + 10 * v + k) * r.uniform(0.5, 1.0), k * r.uniform(0.02, 0.05))
    thud = sine(sweep(90, 40, 0.5), 0.5) * env_perc(0.5, 0.003, 0.12)
    place(crack, thud * 1.2, 0.15)
    leaves = rustle(1.0, 540 + v, 3200) * 0.45
    place(crack, leaves, 0.2)
    sigh = lowpass(sine(sweep(110, 60, 0.8, 1.0), 0.8), 500) * env_adsr(0.8, 0.1, 0.4) * 0.35
    place(crack, sigh, 0.05)
    return reverb(crack, 0.25, 1.2)


def bramble_slam(v):
    """A Bramble Beast's two-fist slam hitting the ground: a deep wooden
    thump, a crunch of splinters and a spray of dirt (feature 026)."""
    d = 0.9
    out = np.zeros(int(d * RATE))
    boom = sine(sweep(75 + 6 * v, 34, 0.5), 0.5) * env_perc(0.5, 0.002, 0.16)
    place(out, soft_clip(boom * 1.6, 1.5) * 0.9, 0.0)
    r = rng(560 + v)
    for k in range(4):
        place(out, knock(r.uniform(180, 420), 0.18, seed=570 + 10 * v + k) * r.uniform(0.4, 0.8), 0.005 + k * r.uniform(0.01, 0.03))
    dirt = lowpass(noise(0.6, 590 + v), 1500) * env_perc(0.6, 0.004, 0.18) * 0.5
    place(out, dirt, 0.01)
    return reverb(out, 0.2, 0.9)


def stone_place(v):
    """A stone wall set down: heavy grinding thunks and a little clay slap."""
    out = silence(0.8)
    for k, f in enumerate((180, 240)):
        thud = sine(sweep(f, f * 0.45, 0.3), 0.3) * env_perc(0.3, 0.002, 0.06)
        grind = bandpass(noise(0.2, 560 + 10 * v + k), 900 + 200 * k, 1.2) * env_perc(0.2, 0.003, 0.05)
        place(out, thud * 1.2, k * 0.13)
        place(out, grind * 0.7, k * 0.13)
    place(out, clay(v % 2)[: int(0.25 * RATE)] * 0.4, 0.3)
    return reverb(out, 0.15, 0.7)


def bandage(v):
    """Wrapping a bandage: a soft cloth swish and a gentle chime."""
    out = silence(1.2)
    for k in range(2):
        place(out, rustle(0.22, 580 + 10 * v + k, 2200) * 0.6, k * 0.18)
    place(out, bell(midi_hz(79 + 2 * v), 0.8, 0.5) * 0.4, 0.42)
    place(out, bell(midi_hz(86 + 2 * v), 0.7, 0.5) * 0.3, 0.5)
    return reverb(out, 0.3, 1.1)


def gremlin_spawn(v):
    """A Mushroom Gremlin pops up: a soft spore puff and a sneaky giggle."""
    out = silence(1.2)
    puff = lowpass(noise(0.4, 600 + v), 1500) * env_perc(0.4, 0.01, 0.08) * 0.8
    place(out, puff, 0.0)
    for k in range(5):
        f0 = 900 + 120 * v + (80 if k % 2 else 0)
        hee = sine(sweep(f0, f0 * 1.35, 0.07, 0.6), 0.07) * env_adsr(0.07, 0.005, 0.03)
        place(out, hee * 0.5, 0.25 + k * 0.09)
    return reverb(out, 0.2, 0.8)


def gremlin_steal(v):
    """Yoink! A slide-whistle swoop up and a jingle of loot."""
    d = 0.9
    out = silence(d)
    swoop = sine(sweep(500, 1500 + 200 * v, 0.3, 0.8), 0.3) * env_adsr(0.3, 0.01, 0.08) * 0.6
    place(out, swoop, 0.0)
    for k in range(4):
        place(out, bell(midi_hz(88 + (k % 2) * 3 + v), 0.35, 0.8) * 0.25, 0.28 + k * 0.05)
    return reverb(out, 0.2, 0.7)


def gremlin_death(v):
    """Caught: a soft spore pop and a surprised squeak."""
    d = 0.8
    pop = lowpass(noise(d, 620 + v), sweep(2500, 300, d)) * env_perc(d, 0.002, 0.06) * 1.8
    squeak = sine(sweep(1300 + 100 * v, 500, 0.2, 0.6), 0.2) * env_adsr(0.2, 0.005, 0.08) * 0.45
    out = pop
    place(out, squeak, 0.02)
    return reverb(out, 0.2, 0.7)


def camp_hit(v):
    """Imp hitting the campfire: a thud and a spray of sparks."""
    d = 0.6
    thud = sine(sweep(110, 50, d), d) * env_perc(d, 0.002, 0.07)
    out = thud + lowpass(noise(d, 220 + v), 900) * env_perc(d, 0.002, 0.05)
    r = rng(230 + v)
    for _ in range(9):
        c = highpass(noise(0.02, int(r.integers(1e6))), 3000) * env_perc(0.02, 0.0002, 0.003)
        place(out, c * r.uniform(0.3, 0.8), r.uniform(0.02, 0.4))
    return out


def sunset(v):
    """The night warning: an owl calls twice over a low swell."""
    out = silence(3.2)
    place(out, owl(0.45, 395) * 0.9, 0.2)
    place(out, owl(0.8, 370), 0.85)
    swell = (sine(midi_hz(50), 3.0) + 0.5 * sine(midi_hz(57), 3.0)) * env_adsr(3.0, 1.2, 1.4) * 0.25
    place(out, swell, 0.0)
    return reverb(out, 0.4, 2.4, damp=2500)


def push_warning(v):
    """A push is coming: two soft drum beats, then a short hoot of a
    call that rises out of the woods."""
    out = silence(2.0)
    for at, level in ((0.0, 1.0), (0.28, 0.8)):
        drum = sine(sweep(130, 62, 0.4), 0.4) * env_perc(0.4, 0.002, 0.11)
        place(out, (drum + knock(210, 0.4, seed=240) * 0.3) * level, at)
    d = 0.95
    t = t_axis(d)
    f = sweep(230, 345, d, 0.6) * (1 + 0.012 * np.sin(2 * np.pi * 6.0 * t))
    call = sine(f, d) + 0.45 * sine(f * 2, d) + 0.15 * sine(f * 3, d)
    place(out, lowpass(call, 1100) * env_adsr(d, 0.12, 0.4) * 0.5, 0.55)
    return reverb(out, 0.3, 1.6, damp=2500)


def stinger(notes, chord, seconds, seed):
    out = silence(seconds + 2.0)
    step = 0.16
    for i, n in enumerate(notes):
        place(out, pluck(midi_hz(n), 1.2, 0.6, seed + i) * 0.8, i * step)
        place(out, bell(midi_hz(n + 12), 0.8, 0.4) * 0.25, i * step)
    at = len(notes) * step
    place(out, pad([midi_hz(n) for n in chord], seconds - at + 0.5, 0.05, 1.2), at)
    for n in chord:
        place(out, pluck(midi_hz(n), 2.0, 0.5, seed + n) * 0.5, at)
    return reverb(out, 0.3, 2.0)


def win(v):
    return stinger([67, 71, 74, 79], [55, 67, 71, 74, 79], 2.8, 300)


def lose(v):
    return stinger([69, 65, 62, 57], [50, 62, 65, 69], 2.8, 310)

def moon_eater_rise(v):
    """The Moon-Eater rising out of the ground (feature 038): a very deep,
    slow, sad groan swelling up, earth rumbling and a far moan on top."""
    d = 3.2
    t = t_axis(d)
    f = (38 + 3 * v) * (1 + 0.25 * np.sin(np.pi * t / d)) + 2 * np.sin(2 * np.pi * 4 * t)
    groan = sine(f, d) + 0.7 * sine(f * 2.0, d) + 0.35 * sine(f * 3.01, d)
    groan = lowpass(soft_clip(groan * 1.6, 1.8), 600) * env_adsr(d, 0.8, 1.2) * 0.7
    rumble = lowpass(brown(d, 700 + v), 160) * env_adsr(d, 0.4, 1.4) * 1.2
    moan = sine(sweep(220, 160, d, 1.0) + 4 * np.sin(2 * np.pi * 5 * t), d) * env_adsr(d, 1.2, 1.4) * 0.12
    return reverb(groan + rumble + moan, 0.35, 2.6, damp=1800)


def moon_eater_stomp(v):
    """Its two fists hitting the ground: a huge boom, a crunch of earth
    and a low ring like a dropped bell."""
    d = 1.6
    out = silence(d)
    boom = sine(sweep(60 + 4 * v, 26, 0.9), 0.9) * env_perc(0.9, 0.003, 0.3)
    place(out, soft_clip(boom * 2.0, 1.6) * 1.0, 0.0)
    dirt = lowpass(noise(0.8, 720 + v), 1200) * env_perc(0.8, 0.004, 0.22) * 0.6
    place(out, dirt, 0.01)
    r = rng(730 + v)
    for k in range(3):
        place(out, knock(r.uniform(120, 260), 0.25, seed=740 + 10 * v + k) * 0.5, 0.01 + k * 0.03)
    place(out, lowpass(bell(midi_hz(36), 1.4, 0.3), 500) * 0.3, 0.02)
    return reverb(out, 0.3, 1.6, damp=1800)


def moon_eater_sweep(v):
    """A great arm swinging through the air: a deep whoosh, then a thump."""
    d = 1.0
    out = silence(d)
    whoosh = lowpass(highpass(noise(0.5, 760 + v), 180), sweep(300, 1100, 0.5, 1.0)) * env_adsr(0.5, 0.25, 0.2) * 1.6
    place(out, whoosh, 0.0)
    thud = sine(sweep(90, 40, 0.4), 0.4) * env_perc(0.4, 0.003, 0.12)
    place(out, thud * 0.9, 0.42)
    return reverb(out, 0.25, 1.1)


def moon_eater_summon(v):
    """It calls the lost things: a long, lonely, falling howl over a
    rising swirl of wind."""
    d = 2.4
    t = t_axis(d)
    f = sweep(260 + 20 * v, 150, d, 0.7) * (1 + 0.01 * np.sin(2 * np.pi * 5.5 * t))
    howl = (sine(f, d) + 0.5 * sine(f * 2, d) + 0.2 * sine(f * 3, d))
    howl = bandpass(howl, 700, 0.8) * 0.6 + lowpass(howl, 500) * 0.5
    howl = howl * env_adsr(d, 0.4, 1.0) * 0.5
    swirl = lowpass(highpass(noise(d, 780 + v), 250), sweep(400, 1800, d, 1.0)) * env_adsr(d, 1.0, 0.8) * 0.5
    return reverb(howl + swirl, 0.4, 2.4, damp=2500)


def moon_eater_sigh(v):
    """The end: one long, deep sigh as it lets the moon go, and the
    moonlight streaming up as a rising shimmer of bells."""
    d = 4.0
    out = silence(d)
    sigh = lowpass(brown(2.2, 800 + v), sweep(900, 250, 2.2, 1.0)) * env_adsr(2.2, 0.5, 1.5) * 1.1
    hum = sine(sweep(110, 70, 2.2, 1.0), 2.2) * env_adsr(2.2, 0.4, 1.4) * 0.25
    place(out, sigh + hum, 0.0)
    for k, n in enumerate([72, 76, 79, 84, 88, 91]):
        place(out, bell(midi_hz(n), 1.6, 0.6) * 0.18, 1.2 + k * 0.22)
    place(out, pad([midi_hz(n) for n in (60, 64, 67, 72)], 2.4, 0.8, 1.2) * 0.12, 1.2)
    return reverb(out, 0.4, 2.8)


def babble(v, base, seed):
    """A bark chirp (feature 037): 3-4 sung syllables with vowel-ish
    formants, like a toy voice saying a short line."""
    r = rng(seed + v)
    count = 3 + (v % 2)
    out = silence(0.12 * count + 0.25)
    at = 0.0
    for i in range(count):
        d = r.uniform(0.07, 0.11)
        f0 = base * r.uniform(0.92, 1.18) * (1.08 if i == count - 1 and v % 3 == 0 else 1.0)
        f = sweep(f0, f0 * r.uniform(0.85, 1.12), d, 0.7)
        tone = sine(f, d) + 0.6 * sine(f * 2, d) + 0.35 * sine(f * 3, d) + 0.2 * sine(f * 4, d)
        vowel = bandpass(tone, r.choice([700.0, 1100.0, 1700.0, 2300.0]), 1.4) * 0.7 + lowpass(tone, 1200) * 0.5
        place(out, vowel * env_adsr(d, 0.008, d * 0.5) * 0.6, at)
        at += d + r.uniform(0.015, 0.04)
    return reverb(out, 0.12, 0.5)


def chirp_leo(v):
    """Leo babbles a bark: lower and bouncy."""
    return babble(v, 290.0, 600)


def chirp_nela(v):
    """Nela babbles a bark: higher and quick."""
    return babble(v, 440.0, 640)



SOUNDS = {
    "hit": (hit, 3),
    "wood": (wood, 3),
    "stone": (stone, 3),
    "berries": (berries, 3),
    "leaves": (leaves, 2),
    "resin": (resin, 2),
    "dust": (dust, 2),
    "heal": (heal, 2),
    "level_up": (level_up, 1),
    "sparkle": (sparkle, 2),
    "shadow_spawn": (shadow_spawn, 3),
    "shadow_death": (shadow_death, 3),
    "build": (build, 2),
    "place": (place_sfx, 2),
    "craft": (craft, 2),
    "ui_click": (ui_click, 2),
    "player_hurt": (player_hurt, 3),
    "camp_hit": (camp_hit, 2),
    "sibling_hurt": (sibling_hurt, 3),
    "structure_hit": (structure_hit, 3),
    "task": (task, 3),
    "repair": (repair, 3),
    "clay": (clay, 2),
    "mushrooms": (mushrooms, 2),
    "scrap": (scrap, 3),
    "shard": (shard, 2),
    "trap_snap": (trap_snap, 2),
    "camp_bell": (camp_bell, 1),
    "bramble_spawn": (bramble_spawn, 2),
    "bramble_death": (bramble_death, 2),
    "bramble_slam": (bramble_slam, 2),
    "stone_place": (stone_place, 2),
    "gremlin_spawn": (gremlin_spawn, 2),
    "gremlin_steal": (gremlin_steal, 2),
    "gremlin_death": (gremlin_death, 2),
    "bandage": (bandage, 2),
    "sunset": (sunset, 1),
    "push_warning": (push_warning, 1),
    "win": (win, 1),
    "lose": (lose, 1),
    "moon_eater_rise": (moon_eater_rise, 1),
    "moon_eater_stomp": (moon_eater_stomp, 2),
    "moon_eater_sweep": (moon_eater_sweep, 2),
    "moon_eater_summon": (moon_eater_summon, 1),
    "moon_eater_sigh": (moon_eater_sigh, 1),
    "chirp_leo": (chirp_leo, 4),
    "chirp_nela": (chirp_nela, 4),
}


def main(only=None):
    for name, (fn, variants) in SOUNDS.items():
        if only and name not in only:
            continue
        for v in range(variants):
            write("sfx/%s_%d.ogg" % (name, v + 1), fade(fn(v), 0.0, 0.01), peak_db=-3.0)


if __name__ == "__main__":
    import sys
    main(sys.argv[1:])
