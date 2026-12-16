#!/usr/bin/env python3
"""FRONTLINE audio rebuild.

Takes the existing CC0 base samples and produces production weapon sounds:
  * keeps the original transient (the real "crack"),
  * adds a synthesized sub-bass thump for weight,
  * convolves with a hand-built outdoor impulse response (early reflections +
    exponentially decaying noise tail) for space,
  * produces a decorrelated stereo image,
  * soft-limits and normalizes for a consistent loudness,
  * writes 3 randomized variants per weapon so repeated shots do not sound
    like a loop.

Run from the repository root:
    python3 tools/audio/rebuild_sfx.py

Requires numpy.
"""

from __future__ import annotations

import os
import wave

import numpy as np

SR = 44100

BASE_DIR = "assets/audio"
SOURCE_DIR = os.path.join(BASE_DIR, "source")
WEAPON_DIR = os.path.join(BASE_DIR, "weapons")

# weapon id -> (source file, tail seconds, sub-bass Hz, sub-bass gain, variants)
WEAPONS = {
    "ak47": ("ak47.wav", 0.55, 62.0, 0.30, 3),
    "mp40": ("mp40.wav", 0.42, 78.0, 0.24, 3),
    "mosin": ("mosin.wav", 0.80, 50.0, 0.38, 3),
    "m1911": ("m1911.wav", 0.35, 92.0, 0.22, 3),
    "shotgun": ("shotgun.wav", 0.65, 55.0, 0.36, 3),
    "ppsh41": ("ppsh41.wav", 0.38, 86.0, 0.20, 3),
    "kar98k": ("kar98k.wav", 0.90, 46.0, 0.40, 3),
    "panzerfaust": ("panzerfaust.wav", 1.20, 38.0, 0.45, 3),
}


def read_wav(path: str) -> tuple[np.ndarray, int]:
    with wave.open(path, "rb") as w:
        sr = w.getframerate()
        channels = w.getnchannels()
        width = w.getsampwidth()
        raw = w.readframes(w.getnframes())
    if width != 2:
        raise ValueError(f"{path}: only 16-bit PCM is supported")
    data = np.frombuffer(raw, dtype="<i2").astype(np.float64) / 32768.0
    if channels > 1:
        data = data.reshape(-1, channels).mean(axis=1)
    return data, sr


def write_wav(path: str, signal: np.ndarray, sr: int = SR) -> None:
    signal = np.clip(signal, -1.0, 1.0)
    pcm = (signal * 32767.0).astype("<i2")
    if pcm.ndim == 1:
        pcm = np.stack([pcm, pcm], axis=1)
    with wave.open(path, "wb") as w:
        w.setnchannels(pcm.shape[1])
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(pcm.tobytes())


def resample(signal: np.ndarray, src_sr: int, dst_sr: int = SR) -> np.ndarray:
    if src_sr == dst_sr:
        return signal
    duration = len(signal) / src_sr
    src_t = np.linspace(0.0, duration, len(signal), endpoint=False)
    dst_t = np.linspace(0.0, duration, int(duration * dst_sr), endpoint=False)
    return np.interp(dst_t, src_t, signal)


def fft_convolve(a: np.ndarray, b: np.ndarray) -> np.ndarray:
    n = 1 << int(np.ceil(np.log2(len(a) + len(b) - 1)))
    fa = np.fft.rfft(a, n)
    fb = np.fft.rfft(b, n)
    return np.fft.irfft(fa * fb, n)[: len(a) + len(b) - 1]


def make_ir(seconds: float, rng: np.random.Generator) -> np.ndarray:
    """Outdoor IR: a few early reflections plus a diffuse decaying tail."""
    length = int(seconds * SR)
    t = np.arange(length) / SR
    decay = np.exp(-t * (5.5 / max(seconds, 0.05)))
    noise = rng.normal(0.0, 1.0, length) * decay

    # One-pole low-pass so the tail is dark, like distance does to a gunshot.
    alpha = 0.35
    tail = np.empty_like(noise)
    acc = 0.0
    for i, value in enumerate(noise):
        acc += alpha * (value - acc)
        tail[i] = acc

    ir = np.zeros(length)
    early = [(0.011, 0.42), (0.019, 0.30), (0.031, 0.22), (0.047, 0.14), (0.071, 0.09)]
    for delay, gain in early:
        idx = int(delay * SR)
        if idx < length:
            ir[idx] += gain * rng.uniform(0.8, 1.2)
    ir += tail / (np.max(np.abs(tail)) + 1e-9) * 0.9
    ir[0] += 1.0
    return ir


def add_sub_boom(length: int, freq: float, gain: float, rng: np.random.Generator) -> np.ndarray:
    t = np.arange(length) / SR
    # Slight downward pitch sweep reads as a bigger explosion.
    sweep = freq * (1.0 + 0.35 * np.exp(-t * 40.0))
    phase = 2.0 * np.pi * np.cumsum(sweep) / SR
    env = np.exp(-t * 26.0) * (1.0 - np.exp(-t * 900.0))
    return np.sin(phase) * env * gain


def soft_limit(signal: np.ndarray, drive: float = 1.6) -> np.ndarray:
    return np.tanh(signal * drive) / np.tanh(drive)


def normalize(signal: np.ndarray, peak: float = 0.89) -> np.ndarray:
    current = float(np.max(np.abs(signal)))
    if current < 1e-9:
        return signal
    return signal / current * peak


def build_weapon(name: str, src: str, tail_s: float, sub_hz: float, sub_gain: float, variants: int) -> list[str]:
    dry, src_sr = read_wav(os.path.join(WEAPON_DIR, src))
    dry = resample(dry, src_sr)
    dry = dry - float(np.mean(dry))
    dry = normalize(dry, 0.95)

    outputs: list[str] = []
    for index in range(variants):
        rng = np.random.default_rng(hash((name, index)) & 0xFFFFFFFF)
        ir_left = make_ir(tail_s, rng)
        ir_right = make_ir(tail_s, rng)

        wet_l = fft_convolve(dry, ir_left)[: len(dry) + int(tail_s * SR)]
        wet_r = fft_convolve(dry, ir_right)[: len(dry) + int(tail_s * SR)]
        wet_l = normalize(wet_l, 1.0)
        wet_r = normalize(wet_r, 1.0)

        length = len(wet_l)
        dry_padded = np.zeros(length)
        dry_padded[: len(dry)] = dry

        boom = add_sub_boom(length, sub_hz, sub_gain, rng)

        # Per-variant micro pitch variation (+-2%) keeps repeated shots alive.
        pitch = rng.uniform(0.98, 1.02)
        variant_dry = np.interp(
            np.arange(int(len(dry_padded) / pitch)) * pitch,
            np.arange(len(dry_padded)),
            dry_padded,
        )
        if len(variant_dry) < length:
            variant_dry = np.pad(variant_dry, (0, length - len(variant_dry)))
        else:
            variant_dry = variant_dry[:length]

        mix = 0.80 * variant_dry + 0.55 * wet_l + boom
        left = soft_limit(normalize(mix, 0.92))

        # Right channel: decorrelated tail + tiny Haas delay on the crack.
        haas = int(0.004 * SR)
        dry_haas = np.concatenate([np.zeros(haas), variant_dry[:-haas]])
        mix_r = 0.78 * dry_haas + 0.55 * wet_r + boom
        right = soft_limit(normalize(mix_r, 0.92))

        stereo = np.stack([left, right], axis=1)
        stereo = normalize(stereo, 0.89)

        out_name = f"{name}_{index + 1:02d}.wav"
        out_path = os.path.join(WEAPON_DIR, out_name)
        write_wav(out_path, stereo)
        outputs.append(out_path)
        print(f"  wrote {out_path} ({len(stereo) / SR:.2f}s)")
    return outputs


def build_explosion() -> None:
    # Pristine 0.85 s CC0 source, never overwritten, so reruns are idempotent.
    source = os.path.join(SOURCE_DIR, "explosion_raw.wav")
    dry, src_sr = read_wav(source)
    dry = resample(dry, src_sr)
    dry = normalize(dry - float(np.mean(dry)), 0.95)

    rng = np.random.default_rng(20261216)
    tail_s = 2.4
    ir_left = make_ir(tail_s, rng)
    ir_right = make_ir(tail_s, rng)
    wet_l = normalize(fft_convolve(dry, ir_left)[: len(dry) + int(tail_s * SR)], 1.0)
    wet_r = normalize(fft_convolve(dry, ir_right)[: len(dry) + int(tail_s * SR)], 1.0)

    length = len(wet_l)
    dry_pad = np.zeros(length)
    dry_pad[: len(dry)] = dry
    boom = add_sub_boom(length, 34.0, 0.55, rng)

    left = normalize(soft_limit(0.75 * dry_pad + 0.9 * wet_l + boom), 0.94)
    right = normalize(soft_limit(0.72 * dry_pad + 0.9 * wet_r + boom), 0.94)
    stereo = normalize(np.stack([left, right], axis=1), 0.95)
    write_wav(os.path.join(BASE_DIR, "explosion.wav"), stereo)
    print(f"  wrote {BASE_DIR}/explosion.wav ({len(stereo) / SR:.2f}s)")


def _lowpass(signal: np.ndarray, alpha: float) -> np.ndarray:
    out = np.empty_like(signal)
    acc = 0.0
    for i, value in enumerate(signal):
        acc += alpha * (value - acc)
        out[i] = acc
    return out


def build_distant_artillery() -> None:
    """Distant front-line artillery: mostly low rumble and a very long tail."""
    duration = 3.4
    length = int(duration * SR)
    t = np.arange(length) / SR

    for index in range(3):
        rng = np.random.default_rng(7000 + index)
        noise = rng.normal(0.0, 1.0, length)

        # Slow attack: the wave has travelled kilometers before reaching us.
        attack = 1.0 - np.exp(-t * 55.0)
        body_env = np.exp(-t * 1.1) * attack
        body = _lowpass(noise, 0.012) * body_env * 3.2

        # Sub-bass pressure wave.
        sweep = 34.0 * (1.0 + 0.5 * np.exp(-t * 6.0))
        phase = 2.0 * np.pi * np.cumsum(sweep) / SR
        sub = np.sin(phase) * np.exp(-t * 1.4) * 0.55

        # Diffuse rumble tail, decorrelated per channel.
        ir_l = make_ir(2.6, rng)
        ir_r = make_ir(2.6, rng)
        tail_l = normalize(fft_convolve(body + sub, ir_l)[:length], 1.0)
        tail_r = normalize(fft_convolve(body + sub, ir_r)[:length], 1.0)

        left = normalize(soft_limit(0.55 * body + 0.8 * tail_l + sub, 1.1), 0.80)
        right = normalize(soft_limit(0.53 * body + 0.8 * tail_r + sub, 1.1), 0.80)
        stereo = normalize(np.stack([left, right], axis=1), 0.80)

        path = os.path.join(BASE_DIR, f"artillery_{index + 1:02d}.wav")
        write_wav(path, stereo)
        print(f"  wrote {path} ({len(stereo) / SR:.2f}s)")


def build_bullet_whiz() -> None:
    """Supersonic crack plus a short descending whistle."""
    duration = 0.24
    length = int(duration * SR)
    t = np.arange(length) / SR
    rng = np.random.default_rng(90210)

    noise = rng.normal(0.0, 1.0, length)
    crack = noise * np.exp(-t * 90.0)

    # Narrow band-pass implemented as difference of two one-pole filters,
    # swept downwards so it "zips" past the ear.
    whistle = np.zeros(length)
    low = 0.0
    high = 0.0
    for i in range(length):
        cutoff = 4200.0 * np.exp(-t[i] * 6.0) + 700.0
        alpha_hi = min(0.95, 2.0 * np.pi * cutoff / SR)
        alpha_lo = alpha_hi * 0.25
        high += alpha_hi * (noise[i] - high)
        low += alpha_lo * (noise[i] - low)
        whistle[i] = high - low

    envelope = np.exp(-((t - 0.045) ** 2) / (2.0 * 0.045 ** 2))
    signal = normalize(0.9 * crack + 0.7 * whistle * envelope, 0.9)

    # Tiny stereo spread: the crack arrives slightly earlier on the left.
    haas = int(0.0009 * SR)
    right = np.concatenate([np.zeros(haas), signal[:-haas]])
    stereo = normalize(np.stack([signal, 0.95 * right], axis=1), 0.9)
    path = os.path.join(BASE_DIR, "bullet_whiz.wav")
    write_wav(path, stereo)
    print(f"  wrote {path} ({len(stereo) / SR:.2f}s)")


def build_drone_buzz() -> None:
    """Small quadcopter motor buzz: detuned blade-pass harmonics plus air noise."""
    duration = 1.2
    length = int(duration * SR)
    t = np.arange(length) / SR
    rng = np.random.default_rng(424242)
    out = np.zeros(length)
    # Four rotors, slightly detuned so the beat never sounds like a pure tone.
    for index, base in enumerate((176.0, 181.5, 186.0, 192.0)):
        phase = 2.0 * np.pi * base * t + rng.uniform(0, 2.0 * np.pi)
        harmonic = np.sin(phase) * 0.30 + np.sin(phase * 2.0) * 0.20 + np.sin(phase * 3.0) * 0.10
        flutter = 0.82 + 0.18 * np.sin(2.0 * np.pi * (18.0 + index * 2.3) * t)
        out += harmonic * flutter
    noise = rng.normal(0.0, 1.0, length)
    # Soft low-pass for the rotor wash.
    wash = np.empty_like(noise)
    acc = 0.0
    for i, value in enumerate(noise):
        acc += 0.08 * (value - acc)
        wash[i] = acc
    out = out * 0.20 + wash * 0.55
    # Fade ends slightly so the 1.2 s loop stitches without a click.
    fade = int(0.02 * SR)
    out[:fade] *= np.linspace(0.0, 1.0, fade)
    out[-fade:] *= np.linspace(1.0, 0.0, fade)
    mono = normalize(soft_limit(out, 1.0), 0.72)
    left = mono
    right = normalize(soft_limit(out * 0.94 + np.roll(out, 37) * 0.06, 1.0), 0.72)
    stereo = normalize(np.stack([left, right], axis=1), 0.72)
    path = os.path.join(BASE_DIR, "drone_buzz.wav")
    write_wav(path, stereo)
    print(f"  wrote {path} ({len(stereo) / SR:.2f}s)")


def build_smoke_hiss() -> None:
    """Smoke canister: sharp pop, then a sizzling filtered hiss with slow decay."""
    duration = 1.6
    length = int(duration * SR)
    t = np.arange(length) / SR
    rng = np.random.default_rng(8080)
    noise = rng.normal(0.0, 1.0, length)
    # High-passed noise (difference of one-pole filters) for the "ssss" hiss.
    low = _lowpass(noise, 0.10)
    mid = _lowpass(noise, 0.35)
    hiss = (noise - low) * 0.5 + (mid - low) * 0.6
    attack = 1.0 - np.exp(-t * 28.0)
    env = attack * (0.35 + 0.65 * np.exp(-t * 1.6))
    # Crackle: sparse pops during first 0.5 s.
    crackle = np.zeros(length)
    pop_count = 46
    for _ in range(pop_count):
        idx = int(rng.uniform(0.02, 0.55) * SR)
        if idx < length - 200:
            pop = rng.uniform(0.3, 1.0)
            decay = np.exp(-np.arange(200) / 18.0)
            crackle[idx : idx + 200] += rng.normal(0.0, 1.0, 200) * decay * pop
    pop_at_start = np.exp(-t * 60.0) * rng.normal(0.0, 1.0, length) * 0.9
    mono = normalize(soft_limit((hiss + crackle * 0.8) * env + pop_at_start, 1.0), 0.70)
    fade = int(0.05 * SR)
    mono[-fade:] *= np.linspace(1.0, 0.0, fade)
    write_wav(os.path.join(BASE_DIR, "smoke_hiss.wav"), mono)


def main() -> None:
    print("Rebuilding weapon sounds")
    for name, (src, tail_s, sub_hz, sub_gain, variants) in WEAPONS.items():
        print(f"{name}:")
        build_weapon(name, src, tail_s, sub_hz, sub_gain, variants)
    print("Rebuilding explosion")
    build_explosion()
    print("Rebuilding ambience")
    build_distant_artillery()
    build_bullet_whiz()
    print("Rebuilding drone buzz")
    build_drone_buzz()
    print("Rebuilding smoke hiss")
    build_smoke_hiss()
    print("Done")


if __name__ == "__main__":
    main()
