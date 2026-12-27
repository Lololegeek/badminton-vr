# Calcule la prise de raquette de chaque main : manche posé sur la vraie peau de la paume, doigts enroulés autour.
import json, struct, sys, glob, os
import numpy as np
R = .0145; ANGLE = 1.2; D = sys.argv[1]; out = {}
def load(p):
    b = open(p, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); B = b[28 + n:]
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; t = {5126: 'f4', 5123: 'u2', 5125: 'u4'}[a['componentType']]; k = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
        return np.frombuffer(B, t, a['count'] * k, v['byteOffset']).reshape(-1, k)
    names = [x['name'] for x in j['nodes'][:-1]]; par = {c: i for i, x in enumerate(j['nodes']) for c in x.get('children', [])}; J = {}
    for i, x in enumerate(j['nodes'][:-1]): J[x['name']] = np.array(x['translation']) + (J[names[par[i]]] if i in par else 0)
    pr = next(q for q in j['meshes'][0]['primitives'] if j['materials'][q['material']]['name'] == 'peau')['attributes']
    P = acc(pr['POSITION']).astype(float); jo = acc(pr['JOINTS_0']); w = acc(pr['WEIGHTS_0']); return J, P, np.array(names)[jo[np.arange(len(jo)), w.argmax(1)]]
u = lambda v: v / np.linalg.norm(v, axis=-1, keepdims=True)
def rot(ax, a): # rotations (N,3,3) autour d'un axe
    a = np.atleast_1d(a); K = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]]); return np.eye(3) + np.sin(a)[:, None, None] * K + (1 - np.cos(a))[:, None, None] * (K @ K)
def quat(m):
    w = np.sqrt(max(1e-12, 1 + np.trace(m))) / 2; return [(m[2, 1] - m[1, 2]) / (4 * w), (m[0, 2] - m[2, 0]) / (4 * w), (m[1, 0] - m[0, 1]) / (4 * w), w]
S = np.linspace(.12, 1, 8)
for f_ in sorted(glob.glob(D + '/*.glb')):
    name = os.path.basename(f_)[:-4]; J, P, dom = load(f_); s = 'l' if name == 'main_l' else 'r'; at = lambda b: J[b + '_' + s]
    w = at('hand'); f = u(at('middle_01') - w); t = at('index_01') - at('pinky_01'); t = u(t - f * (t @ f)); n = np.cross(t, f) * (1 if s == 'r' else -1); d = f * np.cos(ANGLE) + t * np.sin(ANGLE); side = np.cross(d, n)
    q = (at('middle_01') + at('ring_01')) / 2 + f * .002
    pv = P[(dom == 'hand_' + s) | (dom == 'middle_01_' + s) | (dom == 'ring_01_' + s)] - q; pv = pv[((pv @ d) > -.07) & ((pv @ d) < .06)]; a = pv @ side; m = np.abs(a) < R; m &= (pv @ f) < .012
    need = pv[m] @ n + np.sqrt(R * R - a[m] ** 2); h = np.percentile(need, 88); c = q + n * h
    dist = lambda X: np.linalg.norm((X - c) - ((X - c) @ d)[..., None] * d, axis=-1)
    turns = {}; rep = []
    def rad(b, e, bone):
        v = P[dom == bone + '_' + s]; x = np.clip(((v - b) @ (e - b)) / ((e - b) @ (e - b)), 0, 1); return np.median(np.linalg.norm(v - b - x[:, None] * (e - b), axis=1))
    def bones(x):
        a, b, e = at(x + '_01'), at(x + '_02'), at(x + '_03'); v = P[dom == f'{x}_03_{s}']; k = u(e - b); L = max(.015, ((v - e) @ k).max() - .006); return a, b, e, e + k * L
    for x in ('index', 'middle', 'ring', 'pinky'):
        p = bones(x); r = [rad(p[i], p[i + 1], f'{x}_0{i+1}') for i in range(3)]; ax = u(np.cross(f, n)); A = np.array(np.meshgrid(np.arange(-.45, 1.5, .05), np.arange(0, 1.95, .05), np.arange(0, 1.4, .1), indexing='ij')).reshape(3, -1); best = None
        for sp in np.arange(-.25, .26, .05):
            Z = rot(n, sp)[0]; r1 = Z @ rot(ax, A[0]); r2 = r1 @ rot(ax, A[1]); r3 = r2 @ rot(ax, A[2]); v = [p[i + 1] - p[i] for i in range(3)]
            a1 = p[0] + r1 @ v[0]; a2 = a1 + r2 @ v[1]; a3 = a2 + r3 @ v[2]; cost = 0.
            for i, (b, e) in enumerate(((np.broadcast_to(p[0], a1.shape), a1), (a1, a2), (a2, a3))):
                g = dist(b[:, None] + (e - b)[:, None] * S[None, :, None]) - (R + r[i] - .0012); cost = cost + np.maximum(0, -g).mean(1) * 14 + np.maximum(0, g).mean(1) * (.35, 1., 1.3)[i]
            cost = cost + abs(sp) * .004 + np.abs(A[2] - A[1] * .6) * .002 + np.maximum(0, -A[0]) * .004; k = cost.argmin()
            if best is None or cost[k] < best[0]: best = (cost[k], Z @ rot(ax, A[0, k])[0], rot(ax, A[1, k])[0], rot(ax, A[2, k])[0], A[:, k].round(2).tolist(), round(sp, 2))
        for i in range(3): turns[f'{x}_0{i+1}_{s}'] = quat(best[1 + i])
        rep.append((x, best[4], best[5], round(best[0] * 1000, 1)))
    # pouce : pulpe sur le manche, face aux doigts
    p = bones('thumb'); r = [rad(p[i], p[i + 1], f'thumb_0{i+1}') for i in range(3)]; v = [p[i + 1] - p[i] for i in range(3)]; rng = np.random.default_rng(1); fp = u(f - d * (f @ d))
    along = (at('index_01') - c) @ d + .012; goal = c + d * along + u(n * .8 - fp * .6) * (R + r[2]); X = rng.uniform([-1, -1, -.6, 0, 0], [1, 1, .6, 1, 1.1], (30000, 5)); best = (9,)
    bend = u(np.cross(v[0], goal - p[0]))
    for it in range(12):
        r1 = rot(n, X[:, 0]) @ rot(t, X[:, 1]) @ rot(f, X[:, 2]); r2 = r1 @ rot(bend, X[:, 3]); r3 = r2 @ rot(bend, X[:, 4]); a1 = p[0] + r1 @ v[0]; a2 = a1 + r2 @ v[1]; a3 = a2 + r3 @ v[2]; mid = (a2 + a3) / 2; cost = np.linalg.norm(a2 * .25 + a3 * .75 - goal, axis=1) + np.linalg.norm(X[:, :3], axis=1) * .003 + (X[:, 3] + X[:, 4]) * .0015
        for i, (b, e) in enumerate(((np.broadcast_to(p[0], a1.shape), a1), (a1, a2), (a2, a3))):
            g = dist(b[:, None] + (e - b)[:, None] * S[None, :, None]) - (R + r[i] - .001); cost = cost + np.maximum(0, -g).max(1) * 5 + (np.maximum(0, g).mean(1) * .7 if i == 2 else 0)
        o = cost.argsort()[:300]
        if cost[o[0]] < best[0]: best = (cost[o[0]], r1[o[0]], rot(bend, X[o[0], 3])[0], rot(bend, X[o[0], 4])[0], X[o[0]].round(2).tolist())
        X = np.repeat(X[o], 40, 0) + rng.normal(0, .25 * .7 ** it, (12000, 5)); X = np.clip(X, [-1.1, -1.1, -.7, 0, 0], [1.1, 1.1, .7, 1, 1.1])
    for i in range(3): turns[f'thumb_0{i+1}_{s}'] = quat(best[1 + i])
    out[name] = dict(c=(c - w).tolist(), d=d.tolist(), n=n.tolist(), turns=turns); print(name, 'hauteur', round(h, 4), rep, 'pouce', round(best[0] * 1000, 1), best[4])
V = lambda v: 'Vector3(%s)' % ', '.join('%.5f' % x for x in v)
with open(sys.argv[2], 'w') as o:
    o.write('class_name GripData\n# Généré par outils/grips.py : ne pas modifier à la main.\nconst DATA := {\n')
    for k, g in out.items(): o.write(f'\t"{k}": {{"c": {V(g["c"])}, "d": {V(g["d"])}, "n": {V(g["n"])}, "turns": {{' + ', '.join('"%s": Quaternion(%s)' % (b, ', '.join('%.5f' % x for x in q)) for b, q in g['turns'].items()) + '}},\n')
    o.write('}\n')
