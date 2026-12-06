#!/usr/bin/env python3
"""Render the original BANANA RNG soundtrack and cues using NumPy and FFmpeg."""

import argparse
from dataclasses import dataclass
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile

import numpy as np


RATE = 44_100
TAU = np.pi * 2
ROOT = Path(__file__).resolve().parents[1]

MAJOR = (0, 2, 4, 5, 7, 9, 11)
MINOR = (0, 2, 3, 5, 7, 8, 10)
DORIAN = (0, 2, 3, 5, 7, 9, 10)
LYDIAN = (0, 2, 4, 6, 7, 9, 11)
PHRYGIAN = (0, 1, 3, 5, 7, 8, 10)
ALTERED = (0, 1, 3, 4, 6, 8, 10)


@dataclass(frozen=True)
class Score:
    title: str
    bpm: int
    root: int
    mode: tuple
    harmony: tuple
    motif: tuple
    voice: str
    weather: str
    pulse: int = 0


BIOMES = {
    "Grassland": Score("The Lantern Orchard", 88, 50, MAJOR, (0, 5, 3, 4), (0, 2, 4, 2, 5, 4, 1), "seed", "breeze"),
    "Desert": Score("Dunes of Amber Peel", 75, 50, PHRYGIAN, (0, 1, 5, 4), (0, 1, 4, 3, 1, 0, -1), "reed", "breeze", 1),
    "Snowfield": Score("Rime at the Orchard Gates", 68, 51, LYDIAN, (0, 3, 5, 4), (4, 6, 7, 2, 4, 0, 2), "glass", "flakes"),
    "Volcanic": Score("The Ferrous Fruit", 100, 44, MINOR, (0, 5, 1, 0), (0, 0, 3, 4, 7, 5, 1), "ember", "coal", 2),
    "Ocean": Score("Under the Crescent Pier", 80, 47, DORIAN, (0, 3, 5, 1), (0, 4, 5, 8, 7, 5, 2), "pipe", "tide"),
    "Forest": Score("Golden Canopy", 90, 48, DORIAN, (0, 3, 1, 4), (0, 2, 3, 7, 6, 4, 2), "seed", "rain", 1),
    "Corrupted": Score("The Orchard Takes Root Below", 64, 42, ALTERED, (0, 3, 6, 1), (0, 1, 4, 6, 8, 1, 4), "glass", "coal"),
    "Celestial": Score("The Sixth Moon of the Peel", 71, 52, LYDIAN, (0, 4, 1, 5), (2, 4, 6, 9, 11, 7, 4), "choir", "flakes"),
    "Void": Score("An Orbit With No Centre", 62, 39, ALTERED, (0, 1, 4, 6), (0, 4, 1, 8, 7, 4, 1), "reed", "void"),
}

EVENTS = {
    "BloodMoon": Score("Bloodseed Procession", 96, 46, PHRYGIAN, (0, 4, 1, 0), (0, 2, 4, 5, 4, 7, 6), "reed", "coal", 2),
    "MeteorShower": Score("Comets Over Gold", 114, 51, LYDIAN, (0, 3, 4, 1), (0, 4, 7, 11, 9, 5, 4), "glass", "flakes", 1),
    "SolarEclipse": Score("When the Crown Goes Dark", 72, 42, MINOR, (0, 2, 5, 4), (4, 9, 8, 12, 11, 8, 4), "choir", "void"),
    "VoidStorm": Score("Weight of the Broken Branch", 103, 40, ALTERED, (0, 1, 4, 0), (0, 1, 4, 7, 6, 1, 4), "ember", "rain", 2),
    "GoldenHour": Score("An Hour of Ripening", 94, 51, MAJOR, (0, 3, 4, 5), (0, 2, 4, 5, 7, 6, 4), "seed", "breeze", 1),
    "AncientPortal": Score("The First Waygate", 86, 45, DORIAN, (0, 4, 1, 6), (0, 1, 4, 8, 9, 7, 5), "pipe", "void", 1),
}

STYLES = {
    "orbit": ("seed", (0, 4, 7, 12, 16)),
    "bloom": ("pipe", (0, 2, 7, 9, 14)),
    "frost": ("glass", (0, 7, 12, 19, 14)),
    "toxic": ("reed", (0, 1, 6, 10, 13)),
    "flame": ("ember", (0, 7, 10, 12, 17)),
    "thunder": ("ember", (0, 4, 6, 12, 18)),
    "ghost": ("pipe", (0, 3, 7, 14, 15)),
    "cursed": ("reed", (0, 6, 10, 13, 18)),
    "crown": ("glass", (0, 4, 7, 11, 19)),
    "dragon": ("ember", (0, 1, 5, 7, 12)),
    "cosmic": ("glass", (0, 7, 11, 14, 21)),
    "seraph": ("choir", (0, 4, 11, 14, 19)),
    "universe": ("choir", (0, 9, 12, 16, 23)),
    "rift": ("reed", (0, 1, 8, 11, 18)),
    "blade": ("glass", (0, 7, 12, 15, 22)),
    "relic": ("seed", (0, 2, 3, 7, 14)),
    "coral": ("pipe", (0, 5, 9, 12, 19)),
    "storm": ("ember", (0, 2, 6, 7, 17)),
    "comet": ("glass", (0, 7, 14, 19, 24)),
    "monolith": ("reed", (0, 6, 7, 12, 13)),
    "chrysalis": ("pipe", (0, 2, 7, 11, 16)),
    "prism": ("glass", (0, 2, 9, 16, 21)),
    "clockwork": ("seed", (0, 7, 5, 12, 17)),
    "choir": ("choir", (0, 4, 7, 12, 19)),
    "eclipse": ("reed", (0, 3, 8, 11, 17)),
    "garden": ("seed", (0, 3, 5, 7, 14)),
    "mask": ("reed", (0, 2, 5, 11, 14)),
    "swarm": ("pipe", (0, 2, 4, 9, 11)),
    "archive": ("seed", (0, 5, 7, 14, 17)),
    "forge": ("ember", (0, 3, 7, 10, 15)),
    "altar": ("choir", (0, 3, 8, 12, 19)),
}

# Timbres are partial ratio, strength, and exponential damping factor.
# Slightly inharmonic partials model struck wood and glass.
PARTIALS = {
    "seed": ((1, 1, 3.0), (2.011, 0.34, 4.0), (3.02, 0.18, 7), (4.16, 0.09, 10), (6.71, 0.04, 16)),
    "glass": ((1, 1, 1.7), (2.006, 0.32, 2.9), (2.997, 0.14, 4), (4.17, 0.18, 6), (6.38, 0.12, 10)),
    "reed": ((1, 1, 0.9), (2, 0.43, 1.7), (3, 0.38, 2), (4, 0.17, 2.7), (5, 0.09, 3.4)),
    "ember": ((1, 1, 1.0), (2, 0.42, 1.2), (3, 0.36, 1.7), (4, 0.26, 2.9), (5, 0.1, 4.2), (7, 0.06, 7)),
    "choir": ((1, 1, 0.65), (2, 0.13, 1.4), (3, 0.21, 1.55), (4, 0.18, 2), (5, 0.17, 2.4), (7, 0.08, 2.8)),
    "pipe": ((1, 1, 0.8), (2, 0.22, 1.5), (3, 0.1, 2.8), (5, 0.04, 4.8)),
    "haze": ((1, 1, 0.22), (0.998, 0.47, 0.40), (2.003, 0.21, 1.1), (3.006, 0.11, 1.9)),
    "sub": ((1, 1, 1.2), (2, 0.15, 1.9), (3, 0.04, 2.7)),
}


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def degree_note(root, mode, degree):
    octave, pitch = divmod(degree, len(mode))
    return root + mode[pitch] + octave * 12


def ramp(time, span):
    return np.sin(np.minimum(time / max(span, 0.0001), 1) * np.pi / 2) ** 2


def voice(midi, duration, instrument, rng, motion=1.0):
    t = np.arange(round(duration * RATE), dtype=np.float64) / RATE
    attack = {"haze": 0.32, "choir": 0.19, "pipe": 0.10, "reed": 0.08, "ember": 0.065}.get(instrument, 0.004)
    release = min(duration * 0.55, 0.8 if instrument in {"haze", "choir"} else 0.52)
    envelope = ramp(t, min(attack, duration * 0.4)) * ramp(duration - t, release)
    vibrato = 0.041 if instrument in {"glass", "seed", "sub"} else 0.24
    p = TAU * hz(midi) * t + vibrato * motion * np.sin(TAU * rng.uniform(3.1, 5.4) * t)
    wave = np.zeros_like(t)
    for ratio, amp, damping in PARTIALS[instrument]:
        if hz(midi) * ratio >= 19_800:
            continue
        wave += amp * np.sin(p * ratio + rng.uniform(-0.2, 0.2)) * np.exp(-damping * t / max(duration, 0.35))
    return (wave * envelope / 1.52).astype(np.float32)


def weather(kind, duration, rng):
    length = round(RATE * duration)
    t = np.arange(length) / RATE
    bins = np.fft.rfftfreq(length, 1 / RATE)
    phases = np.exp(1j * rng.uniform(-np.pi, np.pi, size=bins.size))
    # A circular spectrum makes ambience continuous across the loop boundary.
    low, high, level = {
        "breeze": (90, 2_000, 0.014),
        "flakes": (960, 5_400, 0.010),
        "rain": (250, 5_800, 0.017),
        "coal": (68, 850, 0.021),
        "tide": (74, 1_300, 0.026),
        "void": (39, 600, 0.014),
    }[kind]
    shape = (bins / (bins + low)) ** 2 / (1 + (bins / high) ** 2.8)
    signal = np.fft.irfft(phases * shape, n=length)
    signal /= max(float(np.std(signal)), 1e-9)
    phase = TAU * t / duration
    shape = 0.4 + 0.35 * np.sin(phase * (5 if kind == "tide" else 3) + 1) ** 2
    shape += 0.24 * np.sin(phase * 2 - 0.2) ** 2
    return (signal * shape * level).astype(np.float32)


def add(mix, tone, when, width=0.0, volume=1.0, wrap=False):
    start = round(when * RATE)
    gain = np.sqrt(((1 - width) / 2, (1 + width) / 2)) * volume
    if wrap:
        start %= len(mix)
    length = min(len(tone), len(mix) - start)
    if length > 0:
        mix[start:start + length] += tone[:length, None] * gain[None, :]
    if wrap and length < len(tone):
        add(mix, tone[length:], 0, width, volume, wrap)


def with_space(mix, wrap=False, amount=1.0):
    wet = mix.copy()
    for seconds, level in ((0.071, 0.16), (0.121, 0.1), (0.193, 0.09), (0.283, 0.047), (0.463, 0.029)):
        offset = round(seconds * RATE)
        tap = mix[:, ::-1] * (level * amount)
        if wrap:
            wet += np.roll(tap, offset, axis=0)
        else:
            wet[offset:] += tap[:-offset]
    return wet


def make_loop(score, rng):
    beat = 60 / score.bpm
    bar = beat * 4
    duration = bar * 8
    mix = np.zeros((round(duration * RATE), 2), dtype=np.float32)
    for channel in range(2):
        mix[:, channel] = weather(score.weather, duration, rng)
    for bar_index in range(8):
        degree = score.harmony[bar_index % 4]
        at = bar_index * bar
        root = degree_note(score.root, score.mode, degree)
        for i, offset in enumerate((0, 2, 4, 8 if bar_index in {2, 5, 7} else 6)):
            note = degree_note(score.root + (12 if i > 0 else 0), score.mode, degree + offset)
            pad = voice(note + (-0.033 if i % 2 else 0.023), bar * 1.28, "haze", rng)
            add(mix, pad, at - 0.13 + i * 0.11, (i - 1.5) * 0.39, 0.103 - i * 0.012, True)

        add(mix, voice(root - 12, bar * 0.93, "sub", rng), at, 0, 0.19, True)
        if score.pulse:
            for n, time in enumerate((0, 1.5, 3.0) if score.pulse == 1 else (0, 1, 2.5, 3.0)):
                note = root - 12 if n % 2 == 0 else root - 5
                add(mix, drum(0.30 + score.pulse * 0.035, note, rng), at + time * beat, 0, 0.049 + 0.017 * score.pulse, True)

        motif_timing = (0, 1.0, 2.5) if bar_index % 2 else (0.52, 1.51, 2.05, 3.25)
        for i, time in enumerate(motif_timing):
            index = (bar_index * 3 + i) % len(score.motif)
            note = degree_note(score.root + 12, score.mode, score.motif[index])
            duration_note = beat * (1.50 if score.voice in {"choir", "pipe", "reed"} else 1.19)
            tone = voice(note + rng.uniform(-0.028, 0.028), duration_note, score.voice, rng)
            add(mix, tone, at + time * beat, (-1 if i % 2 else 1) * (0.13 + i * 0.12), 0.103 + 0.026 * (i == 0), True)
            if (bar_index + i) % 5 == 2:
                answer = voice(note - 12 if i % 2 else note + 7, beat * 1.48, "seed", rng)
                add(mix, answer, at + (time + 0.75) * beat, -0.52, 0.055, True)
    return with_space(mix, True, 1.25 if score.weather in {"flakes", "void", "tide"} else 0.9)


def drum(duration, midi, rng):
    t = np.arange(round(duration * RATE)) / RATE
    base = hz(midi)
    sweep = base * t + 1.25 * (1 - np.exp(-t * 40))
    tone = np.sin(TAU * sweep) * np.exp(-t * 21)
    transient = rng.normal(0, 0.10, len(t)) * np.exp(-t * 92)
    return ((tone + transient) * ramp(t, 0.006) * ramp(duration - t, 0.047)).astype(np.float32)


def wash(duration, direction, point, rng):
    t = np.arange(round(duration * RATE)) / RATE
    pos = t / duration
    wave = np.sin(TAU * (point * t + direction * 38 * t * pos))
    wave += 0.34 * np.sin(TAU * (point * 2.008 * t + direction * 115 * t * pos))
    wave *= np.sin(np.pi * pos) ** (2.7 if direction > 0 else 1.7)
    hiss = weather("flakes" if direction > 0 else "coal", duration, rng)
    return (wave * 0.48 + hiss * 4 * np.sin(np.pi * pos) ** 2).astype(np.float32)


def make_aura(aura, rng):
    rank = aura["rank"]
    seed = aura["seed"]
    name = aura["id"]
    instrument, steps = STYLES[aura["style"]]
    root = 49 + seed % 13
    length = 0.58 + 0.23 * rank
    if name == "the_last_banana":
        length = 4.18
    mix = np.zeros((round(length * RATE), 2), dtype=np.float32)
    gap = 0.064 + 0.012 * rank
    count = min(5, 2 + (rank + 1) // 2)
    if seed % 5 == 0:
        steps = tuple(reversed(steps))
    if seed % 7 == 0 and count > 3:
        steps = (steps[0], steps[2], steps[1], steps[4], steps[3])
    accent = "glass" if instrument not in {"glass", "seed"} else "pipe"
    for index, offset in enumerate(steps[:count]):
        delay = index * gap * rng.uniform(0.92, 1.10)
        note = root + offset + (seed % 17 - 8) * 0.013
        length_note = 0.22 + 0.08 * rank + (0.16 if index == count - 1 else 0)
        tone = voice(note, length_note, instrument, rng, 0.7 + 0.4 * (seed % 3))
        pan = ((-1) ** index) * (0.14 + 0.055 * rank)
        add(mix, tone, delay, pan, 0.37 - 0.019 * index)
        if rank >= 3 and index in (0, count - 1):
            add(mix, voice(note + 12, length_note * 0.76, accent, rng), delay + 0.017, -pan, 0.11)

    if rank >= 5:
        impact_time = gap * max(1, count - 2)
        add(mix, drum(0.51, root - 24, rng), impact_time, 0, 0.53 + 0.025 * rank)
        add(mix, wash(0.42 + rank * 0.046, 1, hz(root - 19), rng), 0.012, 0.63, 0.12 + 0.012 * rank)
        add(mix, voice(root - 12, length * 0.68, "haze", rng), impact_time, -0.56, 0.12)
    if rank >= 8:
        start = gap * (count - 1) + 0.15
        for index, offset in enumerate((0, steps[1], steps[2], 12)):
            part = voice(root + offset, length * 0.71, "choir", rng)
            add(mix, part, start + index * 0.052, -0.75 + 0.5 * index, 0.16)
        add(mix, wash(0.82 + rank * 0.051, -1, hz(root - 23), rng), start, -0.51, 0.17)
    if name == "the_last_banana":
        # A collapse, a breath of silence, and one returning seed note.
        bridge = round(1.61 * RATE)
        fold = np.ones(len(mix), dtype=np.float32)
        fold[bridge:bridge + round(0.20 * RATE)] = np.linspace(1, 0.08, round(0.20 * RATE))
        fold[bridge + round(0.20 * RATE):] = 0.08
        mix *= fold[:, None]
        for offset, delay, pan in ((0, 2.07, 0), (7, 2.31, -0.54), (12, 2.67, 0.53), (16, 2.91, 0.20)):
            add(mix, voice(57 + offset, 1.20, "glass", rng), delay, pan, 0.25)
        add(mix, voice(45, 1.48, "choir", rng), 2.04, 0, 0.21)

    spaced = with_space(mix, False, 0.62 if rank < 4 else 1.18)
    finish = min(len(spaced), round(RATE * 0.19))
    spaced[-finish:] *= np.linspace(1, 0, finish, dtype=np.float32)[:, None] ** 1.7
    return spaced


def ui_sound(name, rng):
    span = {"click": 0.19, "windup": 0.48, "milestone": 1.83}[name]
    mix = np.zeros((round(RATE * span), 2), dtype=np.float32)
    if name == "click":
        add(mix, voice(87, 0.087, "seed", rng), 0, 0.06, 0.38)
        add(mix, drum(0.10, 59, rng), 0, -0.16, 0.08)
    elif name == "windup":
        for i, note in enumerate((57, 62, 69, 75, 79)):
            add(mix, voice(note, 0.17, "seed", rng), 0.035 * i + 0.008 * i ** 2, (i - 2) * 0.22, 0.14 + 0.04 * i)
        add(mix, wash(0.42, 1, 119, rng), 0, 0, 0.13)
    else:
        for i, note in enumerate((55, 62, 67, 71, 74)):
            add(mix, voice(note, 0.81, "glass", rng), i * 0.125, (i - 2) * 0.26, 0.25)
        add(mix, voice(55, 1.28, "choir", rng), 0.38, 0, 0.26)
    tail = round(0.05 * RATE)
    result = with_space(mix)
    result[-tail:] *= np.linspace(1, 0, tail, dtype=np.float32)[:, None]
    return result


def seed_for(value):
    return int.from_bytes(hashlib.sha256(value.encode()).digest()[:8], "big")


def read_catalog(luau):
    source = (ROOT / "src/Shared/AuraCatalog.luau").read_text()
    preamble = 'local Color3 = {fromRGB = function() return {} end}\nlocal function catalog()\n'
    epilogue = """
end
for _, aura in ipairs(catalog().list) do
    print(aura.id .. "\\t" .. aura.style .. "\\t" .. aura.seed .. "\\t" .. aura.rank)
end
"""
    with tempfile.TemporaryDirectory() as tmp:
        script = Path(tmp) / "audio_catalog.luau"
        script.write_text(preamble + source + epilogue)
        lines = subprocess.check_output([luau, str(script)], text=True).splitlines()
    catalog = []
    for line in lines:
        key, style, seed, rank = line.split("\t")
        catalog.append({"id": key, "style": style, "seed": int(seed), "rank": int(rank)})
    return catalog


def write_ogg(file, mix, quality, title, ceiling):
    limit = float(np.max(np.abs(mix)))
    if limit <= 0.01:
        raise ValueError(f"Silent track {title}")
    mix *= min(ceiling / limit, 2.3)
    file.parent.mkdir(parents=True, exist_ok=True)
    call = [
        "ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-f", "f32le",
        "-ar", str(RATE), "-ac", "2", "-i", "-", "-c:a", "libvorbis",
        "-q:a", str(quality), "-metadata", "album=BANANA RNG",
        "-metadata", f"title={title}", str(file),
    ]
    subprocess.run(call, input=mix.astype("<f4", copy=False).tobytes(), check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--luau", default="luau", help="Path to the standalone Luau runtime")
    parser.add_argument("--output", type=Path, default=ROOT / "audio")
    args = parser.parse_args()
    output = args.output
    manifest = {section: {} for section in ("biomes", "events", "auras", "ui")}
    for section, scores in (("biomes", BIOMES), ("events", EVENTS)):
        for key, score in scores.items():
            relpath = f"{section}/{key}.ogg"
            mix = make_loop(score, np.random.default_rng(seed_for(key)))
            write_ogg(output / relpath, mix, 4, score.title, 0.62)
            manifest[section][key] = {"file": relpath, "title": score.title, "duration": round(len(mix) / RATE, 4), "loop": True}

    for aura in read_catalog(args.luau):
        key = aura["id"]
        title = key.replace("_", " ").title()
        relpath = f"auras/{key}.ogg"
        mix = make_aura(aura, np.random.default_rng(aura["seed"]))
        write_ogg(output / relpath, mix, 4, title, 0.84)
        manifest["auras"][key] = {"file": relpath, "title": title, "duration": round(len(mix) / RATE, 4), "style": aura["style"], "rank": aura["rank"]}

    for key in ("click", "windup", "milestone"):
        relpath = f"ui/{key}.ogg"
        mix = ui_sound(key, np.random.default_rng(seed_for(key)))
        write_ogg(output / relpath, mix, 4, key.title(), 0.62)
        manifest["ui"][key] = {"file": relpath, "title": key.title(), "duration": round(len(mix) / RATE, 4)}

    (output / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print("Rendered " + ", ".join(f"{len(entries)} {section}" for section, entries in manifest.items()))


if __name__ == "__main__":
    main()
