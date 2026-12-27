# Sons de Plein Volant (synthèse) et voix de l'arbitre (SVOX Pico, français).
import numpy as np, subprocess, sys, os
from scipy.signal import butter, sosfilt, fftconvolve
import soundfile as sf
SR = 44100
root = sys.argv[1]; A, B = root + '/sons', root + '/voix'
os.makedirs(A, exist_ok=True); os.makedirs(B, exist_ok=True)
rng = np.random.default_rng(4)
T = lambda d: np.arange(int(d * SR)) / SR
noise = lambda d: rng.standard_normal(int(d * SR)) * .4
env = lambda t, k: np.exp(-t * k)
def f(x, lo=None, hi=None, o=2):
    if lo and hi: return sosfilt(butter(o, [lo, hi], 'band', fs=SR, output='sos'), x)
    return sosfilt(butter(o, lo or hi, 'high' if lo else 'low', fs=SR, output='sos'), x)
def tone(fr, d, k): t = T(d); return np.sin(2 * np.pi * fr * t) * env(t, k)
def seq(p):
    y = np.zeros(max(int(s * SR) + len(x) for s, x in p))
    for s, x in p: i = int(s * SR); y[i:i + len(x)] += x
    return y
ir_t = T(1.5); ir = np.stack([rng.standard_normal(len(ir_t)) * np.exp(-ir_t * 4.2) for _ in range(1)])[0]; ir = f(ir, 250, 5200); ir /= np.sqrt((ir ** 2).sum())
def hall(x, w=.25): y = fftconvolve(np.r_[x, np.zeros(len(ir))], ir)[:len(x) + len(ir)]; y *= w * np.abs(x).max() / (np.abs(y).max() + 1e-9); y[:len(x)] += x; return y
def hit(body, snap, d=.16, cork=1.): # corde tendue + bouchon : claquement sec
    t = T(d); s = f(noise(d), 1800, 9000) * env(t, 190) * snap * 2.2
    s += (np.sin(2 * np.pi * body * t * (1 + .25 * np.exp(-t * 90))) * env(t, 48) + .55 * np.sin(2 * np.pi * body * 2.32 * t) * env(t, 75) + .3 * np.sin(2 * np.pi * body * 3.9 * t) * env(t, 110)) * cork
    return s
def claps(d, n, rise=.15, fall=1.2):
    y = np.zeros(int(d * SR)); N = len(y)
    for _ in range(n):
        c = f(noise(.03), rng.uniform(700, 1300), rng.uniform(2200, 4200)) * env(T(.03), 130); p = rng.uniform(0, d - .04)
        g = min(1, p / rise) * min(1, (d - p) / fall); i = int(p * SR); y[i:i + len(c)] += c * g * rng.uniform(.3, 1)
    return y
def voices(d, n, lo, hi, bend=0):
    y = np.zeros(int(d * SR)); t = T(d)
    for _ in range(n):
        f0 = rng.uniform(lo, hi); ph = np.cumsum(f0 * (1 + bend * np.sin(np.pi * t / d) + .02 * np.sin(2 * np.pi * rng.uniform(3, 6) * t + rng.uniform(0, 6)))) / SR
        s = 2 * (ph % 1) - 1; c = rng.uniform(.8, 1.2); y += (f(s, 420 * c, 700 * c) + .5 * f(s, 1000 * c, 1500 * c)) * np.interp(t, [0, rng.uniform(.05, .25), d * .6, d], [0, 1, .7, 0])
    return y / n ** .5
t = T
S = {
 'touche': hall(hit(760, .25, .1), .1), 'frappe': hall(hit(620, .7), .22), 'smash': hall(hit(430, 1.5, .2) + tone(170, .2, 45) * .7, .4),
 'cadre': hall(seq([(0, tone(1850, .12, 60) + .7 * tone(2900, .12, 80) + f(noise(.12), 2500) * env(T(.12), 160)), (.004, hit(520, .3, .1, .4))]), .2),
 'filet': f(noise(.35), 300, 2600) * env(T(.35), 16) + tone(120, .35, 22) * .4,
 'sol': hall(tone(880, .06, 110) + f(noise(.06), 1200, 5000) * env(T(.06), 150) * .5, .15),
 'vent': f(noise(.26), 500, 2600) * np.sin(np.pi * T(.26) / .26) ** 2,
 'pas': f(noise(.1), None, 420) * env(T(.1), 45) * 2 + f(noise(.1), 900, 3000) * env(T(.1), 90) * .25,
 'clic': seq([(0, f(noise(.03), 1800) * env(T(.03), 160)), (.04, tone(900, .05, 90) * .6)]),
 'lanceur': seq([(0, f(noise(.12), 200, 1600) * env(T(.12), 30) * 1.5), (.02, tone(150, .12, 35))]),
 'bien': seq([(0, tone(988, .3, 9)), (.09, tone(1319, .45, 7))]),
 'applaudissements': hall(claps(2.6, 900), .5), 'ovation': hall(claps(4.6, 2600) + .55 * np.interp(T(4.6), [0, .3, 2.2, 4.6], [0, 1, .7, 0]) * voices(4.6, 34, 180, 420, .12)[:int(4.6 * SR)], .5),
 'oh': hall(voices(1.3, 34, 120, 260, -.12), .5),
}
for i, (a, b) in enumerate([(2300, 2900), (1900, 2500), (2600, 2200)]):
    d = .16 + .03 * i; tt = T(d); S[f'crisse{i + 1}'] = hall((np.sign(np.sin(2 * np.pi * np.cumsum(np.linspace(a, b, len(tt)) * (1 + .02 * np.sin(2 * np.pi * 90 * tt))) / SR)) * .3 + f(noise(d), 2000, 5000) * .4) * np.sin(np.pi * tt / d) ** .7, .2)
d = 9.; bed = sum(f(noise(d), 180 * k, 420 * k) * (1 + .5 * np.interp(T(d), np.linspace(0, d, 40), rng.random(40))) for k in (1, 2, 3.1)) + .12 * claps(d, 24, .01, .01); n = int(.8 * SR); w = np.linspace(0, 1, n); y = bed[:-n].copy(); y[:n] = y[:n] * w + bed[-n:] * (1 - w); S['public'] = y
def save(p, x, pk=.88, q=4):
    x = np.asarray(x, float); x = x / (np.abs(x).max() + 1e-9) * pk
    if 'public' not in p: m = min(300, len(x) // 4); x[-m:] *= np.linspace(1, 0, m)
    sf.write('/tmp/x.wav', x.astype('f4'), SR); subprocess.run(['ffmpeg', '-nostdin', '-y', '-loglevel', 'error', '-i', '/tmp/x.wav', '-c:a', 'libvorbis', '-q:a', str(q), p], check=True)
for k, x in S.items(): save(f'{A}/{k}.ogg', x)
W = {f'n{i}': str(i) if i else 'zéro' for i in range(31)}
W.update(partout='partout.', debut='Début du match. Jouez !', dehors='Dehors.', faute='Faute.', changement='Changement de service.', jeu='Set !', volant_jeu='Volant de set.', volant_match='Volant de match.', match_gagne='Jeu, set et match. Victoire !', match_perdu='Jeu, set et match. Fin de la rencontre.')
for k, s in W.items():
    subprocess.run(['pico2wave', '-l', 'fr-FR', '-w', '/tmp/v.wav', f'<pitch level="84"><speed level="96">{s}</speed></pitch>'], check=True)
    x, r = sf.read('/tmp/v.wav'); nz = np.where(np.abs(x) > .01)[0]; x = x[max(0, nz[0] - 160):nz[-1] + 900]
    x = np.interp(np.arange(0, len(x), r / SR), np.arange(len(x)), x); x = f(x, 220, 6500); x = np.tanh(x / np.abs(x).max() * 1.6)
    y = hall(x, .3); save(f'{B}/{k}.ogg', y[:len(x) + int(.22 * SR)])
print(len(S), 'sons', len(W), 'mots')
