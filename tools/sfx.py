"""Synthesizes the Night City UI sounds into theme/sfx (mono 44.1k WAV)."""
import os
import wave
import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "theme", "sfx")
os.makedirs(OUT, exist_ok=True)


def t(sec):
    return np.arange(int(SR * sec)) / SR


def env(x, attack=0.004, decay=20.0):
    return np.minimum(1, x / attack) * np.exp(-x * decay)


def write(name, sig, gain=0.5):
    sig = sig / max(1e-6, np.abs(sig).max()) * gain
    data = (np.clip(sig, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def crush(sig, levels=20):
    return np.round(sig * levels) / levels


# Workspace switch: a short downward digital chirp.
x = t(0.07)
f = np.linspace(2400, 1300, x.size)
write("blip.wav", crush(np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * 0.5 * env(x, 0.002, 45)), 0.35)

# Notification: two rising tones, the second brighter.
x1, x2 = t(0.09), t(0.16)
a = np.sin(2 * np.pi * 1046 * x1) * env(x1, 0.003, 30)
b = (np.sin(2 * np.pi * 1568 * x2) + 0.3 * np.sin(2 * np.pi * 3136 * x2)) * env(x2, 0.003, 18)
write("ping.wav", crush(np.concatenate([a, np.zeros(int(SR * 0.02)), b]), 28), 0.45)

# Scanner: filtered noise sweep with a rising tone under it, ~0.9s.
x = t(0.9)
rng = np.random.default_rng(1)
noise = rng.standard_normal(x.size)
k = np.exp(-np.linspace(0, 6, 200))
noise = np.convolve(noise, k / k.sum(), mode="same")
f = np.linspace(300, 2200, x.size)
tone = np.sin(2 * np.pi * np.cumsum(f) / SR)
shape = np.sin(np.pi * x / 0.9) ** 0.6
write("scan.wav", (noise * 0.6 + tone * 0.35) * shape, 0.4)

# Menu open / confirm: a tight click with a tonal tail.
x = t(0.05)
write("click.wav", crush(np.sin(2 * np.pi * 1800 * x) * env(x, 0.001, 70), 16), 0.3)
print("ok")
