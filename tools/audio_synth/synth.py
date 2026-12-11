"""Placeholder sounds for Slumscape's first sound pass (docs/plans/sound.md).

Every sound is synthesised here from seeded noise and tones, so nothing is downloaded and a rerun gives
the same files. 22.05 kHz mono 16-bit, band-limited for the 2003 texture. Loops are filtered in the
frequency domain over their whole length, which makes them wrap without a click.

    python tools/audio_synth/synth.py          # writes game/assets/audio/*.wav
"""
import os
import sys
import wave

import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "assets", "audio")
rng = np.random.default_rng(2003)


def t(sec):
    return np.arange(int(sec * SR)) / SR


def band(x, lo, hi, soft=0.15):
    """Circular band-pass: smooth edges, so loops stay seamless."""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    lo_g = 1.0 / (1.0 + (lo / np.maximum(f, 1e-3)) ** (2 / soft * 0.15)) if lo > 0 else 1.0
    hi_g = 1.0 / (1.0 + (f / hi) ** (2 / soft * 0.15))
    return np.fft.irfft(np.fft.rfft(x) * lo_g * hi_g, len(x))


def tilt(x, power):
    """1/f^power colour (1 pink, 2 brown), circular."""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1.0 / np.maximum(f, 20.0) ** (power / 2)
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))


def noise(sec):
    return rng.standard_normal(int(sec * SR))


def env(n, attack, decay):
    tt = np.arange(n) / SR
    a = np.clip(tt / max(attack, 1e-4), 0, 1)
    return a * np.exp(-np.maximum(tt - attack, 0) / decay)


def norm(x, peak=0.7):
    m = np.max(np.abs(x))
    return x * (peak / m) if m > 0 else x


def pad(x, sec):
    n = int(sec * SR)
    return np.concatenate([x, np.zeros(max(0, n - len(x)))])[:n]


def reverb(x, sec, wet):
    """Convolve with a decaying noise tail: distance and city canyons."""
    ir = noise(sec) * np.exp(-t(sec) / (sec / 5))
    ir = band(ir, 150, 4000)
    n = len(x) + len(ir)
    y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)
    y = norm(y, np.max(np.abs(x)) + 1e-9)
    return np.concatenate([x, np.zeros(len(ir))]) * (1 - wet) + y * wet


def tone(freqs, dur, decays, amps=None):
    tt = t(dur)
    amps = amps or [1.0] * len(freqs)
    return sum(a * np.sin(2 * np.pi * fr * tt + rng.uniform(0, 6.28)) * np.exp(-tt / d) for fr, d, a in zip(freqs, decays, amps))


def fade(x, inn, out):
    n = len(x)
    e = np.ones(n)
    i, o = int(inn * SR), int(out * SR)
    if i:
        e[:i] = np.linspace(0, 1, i)
    if o:
        e[-o:] *= np.linspace(1, 0, o)
    return x * e


def unit(x):
    return x / (np.std(x) + 1e-12)


def write(name, x, peak=0.7, loop=False):
    x = np.clip(norm(x, peak), -1, 1)
    if not loop:
        x = fade(x, 0.0, 0.012) # no click at the end of a one-shot
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def clicks(sec, per_s, lo, hi, dec=0.004, loop=True):
    """Random short ticks (drops, gravel), placed circularly so a loop wraps."""
    n = int(sec * SR)
    y = np.zeros(n)
    k = int(per_s * sec)
    ln = int(dec * 8 * SR)
    shape = np.exp(-np.arange(ln) / (dec * SR))
    for _ in range(k):
        p = rng.integers(0, n)
        g = rng.uniform(0.2, 1.0) ** 2
        burst = rng.standard_normal(ln) * shape * g
        idx = (p + np.arange(ln)) % n if loop else np.clip(p + np.arange(ln), 0, n - 1)
        y[idx] += burst
    return band(y, lo, hi)


# --- footsteps: 4 variants per surface ---------------------------------------------------------

def step(surface):
    d = 0.35
    n = int(d * SR)
    heel = pad(noise(0.05) * env(int(0.05 * SR), 0.001, 0.012), d)
    toe_at = int(rng.uniform(0.035, 0.06) * SR)
    toe = np.roll(pad(noise(0.05) * env(int(0.05 * SR), 0.002, 0.016), d), toe_at) * 0.6
    x = heel + toe
    if surface == "concrete":
        return band(x, 250, 3500) + band(x, 80, 300) * 0.5
    if surface == "wood":
        return band(x, 150, 1500) + pad(tone([175, 310], 0.12, [0.03, 0.02], [0.5, 0.25]), d)
    if surface == "metal":
        ring = pad(tone([430, 1170, 2410, 3330], 0.3, [0.09, 0.06, 0.04, 0.03], [0.6, 0.4, 0.25, 0.15]), d)
        return band(x, 300, 5000) * 0.7 + ring * 0.5
    if surface == "ladder":
        ring = pad(tone([620, 1580, 2900], 0.25, [0.05, 0.04, 0.03], [0.5, 0.3, 0.15]), d)
        return band(x, 400, 4000) * 0.5 + ring * 0.6
    if surface == "gravel":
        return clicks(d, 220, 900, 6000, 0.002, False) * env(n, 0.005, 0.07) + band(x, 100, 800) * 0.5
    if surface == "carpet":
        return band(x, 80, 700) * 0.6
    if surface == "glass":
        return clicks(d, 160, 1500, 8000, 0.0015, False) * env(n, 0.003, 0.05) + pad(tone(list(rng.uniform(2500, 7000, 4)), 0.2, [0.03] * 4), d) * 0.3
    if surface == "puddle":
        return splash(d, 1.0)
    raise ValueError(surface)


def splash(d, amount):
    n = int(d * SR)
    body = band(noise(d), 400, 4500) * env(n, 0.004, 0.06)
    bub = sum(np.roll(pad(tone([rng.uniform(600, 1600)], 0.05, [0.012]), d), rng.integers(int(0.02 * SR), int(0.12 * SR))) for _ in range(5))
    return body * amount + bub * 0.25 * amount


def swim():
    d = 0.8
    n = int(d * SR)
    return band(noise(d), 200, 1800) * env(n, 0.15, 0.2) + clicks(d, 40, 700, 2500, 0.006, False) * env(n, 0.1, 0.3)


# --- one-shots for interactables ---------------------------------------------------------------

def creak(d, lo, hi):
    """Stick-slip friction: a pulse train whose rate wanders, through a wooden body."""
    n = int(d * SR)
    rate = np.interp(np.arange(n), [0, n * 0.3, n * 0.7, n], [lo, hi, lo * 1.3, hi * 0.8]) * (1 + 0.15 * band(noise(d), 0, 6) / 0.1)
    phase = np.cumsum(rate / SR)
    pulses = (np.diff(np.floor(phase), prepend=0) > 0).astype(float)
    return band(pulses, 350, 2200) * fade(np.ones(n), 0.05, 0.1)


def thump(d, f, dec):
    return pad(tone([f, f * 1.6], dec * 4, [dec, dec * 0.6], [1, 0.4]) + band(noise(dec * 4), 60, 600) * env(int(dec * 4 * SR), 0.001, dec * 0.5), d)


def latch():
    return pad(band(noise(0.02), 1500, 6000) * env(int(0.02 * SR), 0.0005, 0.003), 0.15) + np.roll(pad(band(noise(0.02), 800, 4000) * env(int(0.02 * SR), 0.0005, 0.004), 0.15), int(0.05 * SR)) * 0.6


def slide(d, lo, hi):
    n = int(d * SR)
    scrape = band(noise(d), lo, hi) * (0.6 + 0.4 * np.abs(band(noise(d), 0, 25)) / 0.05)
    return scrape * fade(np.ones(n), 0.06, 0.12)


def sounds_oneshot():
    out = {}
    for s in ["concrete", "wood", "metal", "ladder", "gravel", "carpet", "glass", "puddle"]:
        for v in range(4):
            out["step_%s_%d" % (s, v)] = (step(s), 0.6)
    for v in range(4):
        out["step_wet_%d" % v] = (splash(0.3, 1.0), 0.5)
        out["swim_%d" % v] = (swim(), 0.5)
    out["land_0"] = (thump(0.5, 65, 0.08) + band(noise(0.5), 300, 3000) * env(int(0.5 * SR), 0.001, 0.03) * 0.5, 0.75)
    out["mantle_0"] = (slide(0.45, 300, 2500) * 0.6 + np.roll(thump(0.45, 90, 0.04), int(0.3 * SR)) * 0.6, 0.6)
    out["door_open_0"] = (np.concatenate([latch(), creak(0.9, 30, 75)]), 0.55)
    out["door_open_1"] = (np.concatenate([latch(), creak(0.7, 40, 95)]), 0.55)
    out["door_close_0"] = (np.concatenate([creak(0.35, 50, 70) * 0.5, thump(0.4, 95, 0.05)]), 0.6)
    out["door_rattle_0"] = (sum(np.roll(pad(latch(), 0.45), int(i * 0.075 * SR)) * (1 - i * 0.12) for i in range(5)), 0.5)
    out["door_unlock_0"] = (np.concatenate([pad(latch(), 0.12), latch() * 0.8]), 0.45)
    kick = thump(1.2, 70, 0.12) + pad(reverb(band(noise(0.15), 200, 3000) * env(int(0.15 * SR), 0.001, 0.03), 0.6, 0.4), 1.2)
    out["door_kick_0"] = (kick, 0.85)
    knock = thump(0.15, 140, 0.025)
    out["door_tap_0"] = (np.concatenate([knock, knock * 0.8]), 0.5)
    shards = sum(np.roll(pad(tone([rng.uniform(2200, 7500)], 0.4, [rng.uniform(0.04, 0.15)]), 1.4), int(rng.uniform(0, 0.5) * SR)) * rng.uniform(0.2, 1) for _ in range(28))
    crash = band(noise(1.4), 800, 9000) * env(int(1.4 * SR), 0.001, 0.08)
    out["glass_break_0"] = (crash + shards * 0.5 + clicks(1.4, 60, 2000, 8000, 0.002, False) * env(int(1.4 * SR), 0.05, 0.35), 0.8)
    out["window_slide_0"] = (slide(0.7, 400, 2500) + pad(thump(0.2, 200, 0.02), 0.7)[::-1] * 0.4, 0.5)
    out["window_tap_0"] = (np.concatenate([pad(tone([2600, 4100], 0.08, [0.02, 0.015]), 0.12)] * 2), 0.4)
    out["drawer_0"] = (np.concatenate([slide(0.35, 250, 1800), thump(0.25, 160, 0.03)]), 0.5)
    out["switch_0"] = (pad(latch(), 0.15), 0.45)
    out["impact_soft_0"] = (thump(0.35, 110, 0.03), 0.55)
    out["impact_soft_1"] = (thump(0.35, 135, 0.025), 0.55)
    out["impact_hard_0"] = (thump(0.5, 85, 0.06) + band(noise(0.5), 600, 5000) * env(int(0.5 * SR), 0.001, 0.02), 0.7)
    out["impact_hard_1"] = (thump(0.5, 100, 0.05) + band(noise(0.5), 600, 5000) * env(int(0.5 * SR), 0.001, 0.025), 0.7)
    rustle = lambda d: band(noise(d), 1500, 7000) * np.abs(band(noise(d), 0, 18)) * fade(np.ones(int(d * SR)), 0.03, 0.08)
    zip_ = lambda d, a, b: band(((np.diff(np.floor(np.cumsum(np.linspace(a, b, int(d * SR)) / SR)), prepend=0)) > 0).astype(float), 1200, 7000)
    out["bag_open_0"] = (np.concatenate([zip_(0.3, 60, 160), rustle(0.3)]), 0.4)
    out["bag_close_0"] = (np.concatenate([rustle(0.2), zip_(0.3, 160, 60)]), 0.4)
    out["item_take_0"] = (rustle(0.25), 0.35)
    return out


# --- ambience loops ----------------------------------------------------------------------------

LOOP = 16.0


def swells(sec, count, depth):
    """Slow loudness swells, whole cycles per loop so they wrap."""
    tt = t(sec)
    m = np.ones(len(tt))
    for _ in range(count):
        k = rng.integers(1, 5)
        m += depth * np.maximum(0, np.sin(2 * np.pi * k * tt / sec + rng.uniform(0, 6.28))) ** 3
    return m


def loops():
    out = {}
    hum = tilt(noise(LOOP), 2.0)
    out["amb_city_day"] = unit(band(hum, 30, 500)) * swells(LOOP, 5, 1.2) + unit(band(tilt(noise(LOOP), 1), 300, 1800)) * 0.25 * swells(LOOP, 3, 1.5)
    out["amb_city_night"] = unit(band(tilt(noise(LOOP), 2.0), 30, 300)) * swells(LOOP, 2, 0.8) + unit(band(noise(LOOP), 2500, 6000)) * 0.02 + np.sin(2 * np.pi * 60 * t(LOOP)) * 0.05
    lap = unit(band(noise(LOOP), 120, 900)) * swells(LOOP, 6, 2.5)
    out["amb_harbor"] = lap + unit(band(tilt(noise(LOOP), 1.5), 200, 1200)) * 0.4 * swells(LOOP, 2, 1.0)
    out["amb_rain"] = unit(band(tilt(noise(LOOP), 0.8), 600, 7000)) + unit(clicks(LOOP, 500, 1500, 8000, 0.002)) * 0.8
    out["amb_downpour"] = unit(band(tilt(noise(LOOP), 0.6), 300, 8000)) + unit(clicks(LOOP, 1400, 900, 8000, 0.002)) * 0.7 + unit(band(tilt(noise(LOOP), 2), 40, 250)) * 0.6
    out["amb_drizzle"] = unit(band(noise(LOOP), 2500, 8000)) * 0.25 + unit(clicks(LOOP, 90, 1800, 7000, 0.0025)) * 0.6
    out["amb_rain_roof"] = unit(band(tilt(noise(LOOP), 1.2), 80, 1400)) + unit(clicks(LOOP, 700, 150, 1200, 0.006)) * 0.8
    out["amb_gutter"] = unit(band(noise(LOOP), 300, 2500)) * 0.3 * swells(LOOP, 4, 0.6) + 0.1 * sum(np.roll(pad(tone([rng.uniform(500, 1400)], 0.06, [0.015]), LOOP), rng.integers(0, int(LOOP * SR))) for _ in range(140)) * 0.6
    return out


# --- distant one-shots -------------------------------------------------------------------------

def distant():
    out = {}
    d = 9.0
    tt = t(d)
    f = 950 + 380 * np.sin(2 * np.pi * tt / 3.2)
    wail = sum(np.sin(2 * np.pi * np.cumsum(f * h) / SR) / h for h in (1, 2, 3))
    out["far_siren"] = fade(band(reverb(wail, 1.5, 0.6)[: len(tt)], 300, 2000), 2.5, 3.0)
    d = 5.0
    tt = t(d)
    horn = sum(np.sin(2 * np.pi * 98 * h * tt) / h for h in range(1, 9)) * fade(np.ones(len(tt)), 0.4, 1.2)
    horn[int(3.5 * SR):] = 0
    out["ship_horn"] = band(reverb(horn, 2.5, 0.5)[: int(7.5 * SR)], 60, 900)
    d = 14.0
    n = int(d * SR)
    rumble = band(tilt(noise(d), 2), 30, 400) * np.sin(np.pi * np.arange(n) / n) ** 2
    clack = np.zeros(n)
    for c in np.arange(1.0, d - 1.0, 0.9):
        for off in (0.0, 0.13):
            p = int((c + off) * SR)
            clack[p:p + 900] += band(rng.standard_normal(900), 300, 2500) * np.exp(-np.arange(900) / 120)
    out["far_train"] = unit(rumble) + unit(clack) * np.sin(np.pi * np.arange(n) / n) ** 3 * 0.5
    beep = lambda: np.sin(2 * np.pi * 415 * t(0.3)) + np.sin(2 * np.pi * 520 * t(0.3))
    honk = np.concatenate([beep(), np.zeros(int(0.12 * SR)), beep() * 0.9])
    out["far_horn"] = band(reverb(honk, 1.2, 0.6), 250, 1800)
    return out


def main():
    for k, (x, pk) in sounds_oneshot().items():
        write(k, x, pk)
    for k, x in loops().items():
        write(k, x, 0.5, True)
    for k, x in distant().items():
        write(k, x, 0.5)
    print("wrote", len(os.listdir(OUT)), "files to", os.path.abspath(OUT))


if __name__ == "__main__":
    sys.exit(main())
