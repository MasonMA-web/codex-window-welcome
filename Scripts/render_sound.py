"""Synthesize the original, offline welcome soundscape (no samples or AI API)."""
from pathlib import Path
import subprocess
import tempfile
import wave
import numpy as np

RATE = 48000
DURATION = 10.5
rng = np.random.default_rng(20261206)
sound = np.zeros((int(RATE * DURATION), 2), dtype=np.float64)

def add(start, signal, gain=1.0, pan=0.0):
    offset = round(start * RATE)
    count = min(len(signal), len(sound) - offset)
    if count <= 0:
        return
    angle = (np.clip(pan, -1, 1) + 1) * np.pi / 4
    sound[offset:offset + count, 0] += signal[:count] * gain * np.cos(angle)
    sound[offset:offset + count, 1] += signal[:count] * gain * np.sin(angle)

def tone(duration, frequency, decay, attack=.006):
    t = np.arange(round(duration * RATE)) / RATE
    envelope = (1 - np.exp(-t / attack)) * np.exp(-t / decay)
    envelope *= np.clip((duration - t) / .035, 0, 1)
    return np.sin(2 * np.pi * frequency * t) * envelope

def airy_sweep(start, duration, gain, low, high, pan=0):
    t = np.arange(round(duration * RATE)) / RATE
    noise = rng.standard_normal(len(t))
    spectrum = np.fft.rfft(noise)
    frequencies = np.fft.rfftfreq(len(noise), 1 / RATE)
    # Gentle midrange air; remove harsh hiss and low sub-bass.
    spectrum *= np.exp(-((frequencies - 1250) / 1100) ** 2)
    noise = np.fft.irfft(spectrum, n=len(t))
    noise /= max(np.std(noise), .001)
    envelope = np.sin(np.pi * t / duration) ** 2
    phase = 2 * np.pi * (low * t + (high - low) * t * t / (2 * duration))
    signal = (.065 * noise + .2 * np.sin(phase)) * envelope
    add(start, signal, gain, pan)

# Soft, slightly varied electronic keystrokes at the existing type-in cadence.
notes = [880, 988, 1175, 988, 1319, 1175, 1047, 1175, 1319, 1480, 1319, 1175, 1568]
for index, frequency in enumerate(notes):
    tap = tone(.11, frequency, .026) + .22 * tone(.11, frequency * 2, .018)
    add(.5 + index * .16, tap, .045, (index / 12 - .5) * .5)

# The text contracts and the ribbon bends into the mark.
airy_sweep(3.95, 1.30, .25, 580, 240, -.25)
airy_sweep(4.85, 1.43, .28, 260, 820, .25)

# A glass-like, restrained confirmation when the terminal mark is complete.
for frequency, gain in [(659.25, .11), (987.77, .065), (1318.51, .04)]:
    add(6.23, tone(1.35, frequency, .33), gain, -.12)

# Outward-moving ripples build into one soft forward sweep, then release.
for start, frequency, gain, pan in [(7.77, 784, .032, -.5), (7.93, 988, .028, -.2), (8.09, 1175, .025, .2), (8.25, 1568, .021, .5)]:
    add(start, tone(.42, frequency, .11), gain, pan)
airy_sweep(8.02, 1.10, .50, 220, 620, 0)
for frequency, gain in [(523.25, .10), (783.99, .052), (1046.50, .028)]:
    add(8.65, tone(.67, frequency, .19), gain, .08)

# Finish before the native overlay ends at 9.36 s, preventing a hard audio cut.
timeline = np.arange(len(sound)) / RATE
sound *= np.clip((9.31 - timeline) / .12, 0, 1)[:, None]
peak = np.max(np.abs(sound))
if peak > 0:
    sound *= .50 / peak
assert np.max(np.abs(sound)) <= .500001
assert np.max(np.abs(sound[int(9.32 * RATE):])) == 0
root = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory(prefix='mason-sound-') as directory:
    wav_path = Path(directory) / 'soundtrack.wav'
    with wave.open(str(wav_path), 'wb') as handle:
        handle.setnchannels(2)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes((sound * 32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', str(wav_path), '-c:a', 'aac', '-b:a', '160k', str(root / 'Resources/soundtrack.m4a')], check=True)
print('Rendered original stereo soundtrack; peak -6 dBFS, silence after 9.31 s')
