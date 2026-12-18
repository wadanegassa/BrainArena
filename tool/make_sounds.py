"""Synthesises the sound effects in assets/audio. Run from the project root."""
import math, struct, wave

RATE = 44100


def note(freq, length, decay, gain=0.5, overtone=0.25, start=0.0):
    return (freq, length, decay, gain, overtone, start)


def render(name, notes):
    total = max(n[5] + n[1] for n in notes)
    out = [0.0] * int(total * RATE)
    for freq, length, decay, gain, overtone, start in notes:
        offset = int(start * RATE)
        count = min(int(length * RATE), len(out) - offset)
        for i in range(count):
            t = i / RATE
            fade = min(1, i / 60) * min(1, (count - i) / 400)
            # A struck wooden bar: fundamental plus a fast-dying fourth partial.
            body = math.sin(2 * math.pi * freq * t) * math.exp(-t * decay)
            knock = math.sin(2 * math.pi * freq * 3.93 * t) * math.exp(-t * decay * 4)
            out[offset + i] += gain * fade * (body + overtone * knock)
    with wave.open(f"assets/audio/{name}.wav", "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(
            struct.pack("<h", int(max(-1, min(1, s)) * 32000)) for s in out))


render("tap", [note(880, 0.07, 60, 0.28, 0.5)])
render("bounce", [note(392, 0.14, 34, 0.5, 0.6)])
render("right", [note(659.3, 0.16, 22, 0.4), note(987.8, 0.3, 14, 0.4, start=0.07)])
render("wrong", [note(196, 0.2, 18, 0.5, 0.1), note(155.6, 0.32, 13, 0.5, 0.1, 0.1)])
render("win", [note(f, 0.6, 7, 0.32, start=i * 0.09)
               for i, f in enumerate((523.3, 659.3, 784, 1046.5))])
render("level", [note(f, 0.8, 5, 0.26, start=i * 0.11)
                 for i, f in enumerate((392, 523.3, 659.3, 784, 1174.7))])
