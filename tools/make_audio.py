"""Regenerate original mono effects and menu loop with Python 3, no samples."""
import array
import math
from pathlib import Path
import random
import sys
import wave

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / "art" / "sound"
OUT.mkdir(exist_ok=True)
random.seed(274)
TAU = math.tau


def save(title, signal):
    samples = array.array('h', (int(math.tanh(n)*29000) for n in signal))
    if sys.byteorder == 'big':
        samples.byteswap()
    with wave.open(str(OUT / (title + ".wav")), 'wb') as f:
        f.setparams((1, 2, RATE, 0, "NONE", "none"))
        f.writeframes(samples.tobytes())


def motif(notes, gap=.078, length=.2):
    result = [0.] * int((gap*len(notes)+length)*RATE)
    for i, pitch in enumerate(notes):
        for j in range(int(length*RATE)):
            t = j/RATE
            result[int(i*gap*RATE)+j] += .48 * math.sin(TAU*pitch*t)*min(1,t*400)*(1-t/length)**2
    return result


for name, notes in {
    'ui': [910, 1330], 'buy': [660,990,1320], 'go': [440,880,880],
    'win': [523,659,784,1046,1318], 'loss': [440,392,329,220],
    'hurt': [151,92], 'hit': [1603,1002], 'frag': [660,989,1320,1976],
    'upload': [988,659,988,1318], 'tick': [1020], 'load': [325,530,325],
}.items():
    save(name,motif(notes,.08 if len(notes) > 3 else .038))
for i, pitch in enumerate((530,730,335,245)):
    length = [.24,.18,.32,.54][i]
    result = []
    for j in range(int(RATE*length)):
        t = j/RATE
        phase = pitch*(1-math.exp(-t*24))/24 + t*57
        v = .8*math.sin(TAU*phase)+.37*math.sin(TAU*phase*2.03)
        v += random.uniform(-.75,.75)*math.exp(-t*23)
        result.append(v*(1-t/length)**3)
    save("pulse"+str(i),result)

# 8 bars, 120 bpm. Plucked bell, soft pad, bass, offbeat percussion.
loop = [0.]*(16*RATE)
chords = [(50,57,61,66),(52,59,62,68),(49,56,59,64),(54,61,64,69)]
melody = [78,81,85,83,80,78,76,73,76,80,83,85,90,88,85,81]
for beat in range(32):
    chord = chords[(beat//4)%4]
    for i in range(int(RATE*1.6)):
        t = i/RATE
        def osc(m):
            return math.sin(TAU*t*440*2**((m-69)/12))
        v = .055*sum(osc(x) for x in chord)*math.sin(math.pi*t/1.6)**2
        v += .29*osc(chord[0]-12)*math.exp(-5*t)*min(1,t*60)
        v += .25*osc(melody[(beat//2)%16] if beat%2==0 else chord[beat%4]+12)*min(1,t*100)*math.exp(-4*t)
        if beat%2==0:
            v += .42*math.sin(TAU*(49*t+4*(1-math.exp(-t*36))))*math.exp(-17*t)
        elif t<.12:
            v += random.uniform(-.13,.13)*math.exp(-31*t)
        if .25<t<.32:
            v += random.uniform(-.08,.08)*math.exp(-43*(t-.25))
        loop[(beat*RATE//2+i)%len(loop)] += v
save("breeze",loop)
# Padded shoe contacts with a short filtered scuff.
for variant in range(2):
    contact = []
    low = 0
    for i in range(int(RATE*.155)):
        t = i/RATE
        low = low*.76 + random.uniform(-1,1)*.24
        umph = math.sin(TAU*(93+variant*12)*t)*math.exp(-45*t)
        contact.append(min(1,t*550)*(.53*umph+1.5*low*(1-t/.155)**2))
    save('step'+str(variant), contact)
