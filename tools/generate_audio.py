"""Original game PCM audio, reproducible using Python's standard library."""
from array import array
from pathlib import Path
import math
import random
import wave

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / 'game' / 'audio'
RNG = random.Random(1948)

def buffer(seconds):
    return array('f', [0.0]) * int(seconds * RATE)

def note(dst, start, hz, seconds, volume=.2, piano=True):
    offset = int(start * RATE)
    for i in range(min(int(seconds * RATE), len(dst) - offset)):
        t = i / RATE
        envelope = min(1, t / .009) * math.exp(-t * (3.3 if piano else .7)) * max(0, min(1, (seconds - t) / .12))
        signal = math.sin(math.tau * hz * t) + .20 * math.sin(math.tau * hz * 2 * t) * math.exp(-t * 7) + .06 * math.sin(math.tau * hz * 3 * t) * math.exp(-t * 12)
        dst[offset + i] += volume * signal * envelope

def noise(dst, start, seconds, volume, decay=8, cutoff=.3):
    value = 0.
    offset = int(start * RATE)
    for i in range(min(int(seconds * RATE), len(dst) - offset)):
        t = i / RATE
        value += cutoff * (RNG.uniform(-1, 1) - value)
        dst[offset + i] += value * volume * min(1, t * 150) * math.exp(-t * decay) * max(0, min(1, (seconds - t) * 40))

def save(name, data, peak=.72):
    gain = min(1., peak / max(max((abs(x) for x in data), default=0), .0001))
    pcm = array('h', (int(max(-1, min(1, x * gain)) * 32767) for x in data))
    category = 'music' if name == 'theme' else 'ambience' if name == 'station_loop' else 'sfx'
    folder = OUT / category
    folder.mkdir(parents=True, exist_ok=True)
    with wave.open(str(folder / (name + '.wav')), 'wb') as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(pcm.tobytes())

def sequence(name, notes, duration=.1, volume=.23):
    data = buffer(len(notes) * duration + .16)
    for i, hz in enumerate(notes):
        note(data, i * duration, hz, duration + .14, volume)
    save(name, data)

def main():
    OUT.mkdir(parents=True, exist_ok=True)
    effects = {'click': ([660], .04, .12), 'hover': ([880], .025, .04), 'good': ([523.25,659.25,783.99], .075, .17), 'bad': ([246.94,196], .12, .20), 'scale': ([329.63,493.88], .095, .22), 'cash': ([783.99,1046.5,1318.51], .06, .17), 'upgrade': ([392,493.88,587.33,783.99], .1, .20), 'arrive': ([392,523.25,659.25], .14, .20), 'victory': ([392,523.25,659.25,783.99,1046.5], .19, .24), 'defeat': ([392,329.63,293.66], .19, .18), 'open': ([392,523.25], .055, .12), 'close': ([523.25,392], .055, .12)}
    for name, values in effects.items():
        sequence(name, *values)
    for name, amp in [('rotate', .55), ('undo', .35), ('stamp', .75)]:
        data = buffer(.24)
        noise(data, 0, .15, amp, 28, .20)
        note(data, .015, 115 if name == 'stamp' else 180, .16, .12)
        save(name, data)
    paper = buffer(.38)
    noise(paper, 0, .3, .28, 4, .70)
    save('paper', paper)
    transition = buffer(.40)
    noise(transition, 0, .36, .20, 2.5, .22)
    note(transition, .035, 523.25, .28, .09)
    save('transition', transition)
    whistle = buffer(1.1)
    for hz in [523.25,659.25,783.99]:
        note(whistle, .04, hz, .94, .14, piano=False)
    noise(whistle, 0, 1., .12, 1.5, .2)
    save('depart', whistle)
    rail = buffer(1.12)
    for i in range(4):
        noise(rail, i * .28, .16, .38, 20, .13)
        noise(rail, i * .28 + .09, .10, .22, 28, .20)
        note(rail, i * .28, 68, .17, .06)
    save('train_loop', rail)
    beat = .60
    music = buffer(16 * 4 * beat)
    chords = [[130.81,164.81,196], [110,130.81,164.81], [87.31,110,130.81], [98,123.47,146.83]]
    melody = [392,329.63,293.66,261.63,329.63,392,440,392,349.23,329.63,261.63,293.66,392,349.23,293.66,261.63]
    for bar in range(16):
        start = bar * 4 * beat
        chord = chords[bar % 4]
        note(music, start, chord[0] / 2, 2.25, .07, piano=False)
        for step in range(4):
            note(music, start + step * beat, chord[step % 3], 1.7, .13)
        note(music, start + beat * .5, melody[bar], 1.85, .12)
        if bar % 2 == 0:
            note(music, start + beat * 2.5, melody[(bar + 3) % 16], 1.1, .08)
    ambience = buffer(20)
    noise(ambience, 0, 20, .14, .005, .008)
    for start in [2.4,7.1,12.8,17.3]:
        for chirp in range(3):
            note(ambience, start + chirp * .18, 1900 + chirp * 170, .12, .045)
    for data in [ambience, music]:
        for i in range(int(RATE * .08)):
            factor = i / (RATE * .08)
            data[i] *= factor
            data[-i - 1] *= factor
    save('station_loop', ambience, .4)
    save('theme', music, .55)
    print(f'Generated {len(list(OUT.glob("*.wav")))} original audio files')

if __name__ == '__main__':
    main()
