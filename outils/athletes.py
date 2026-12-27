# Fabrique les athlètes (corps MakeHuman CC0 + tenue, chaussures et cheveux maison) au format GLB.
import json, gzip, struct, io, sys, os
import numpy as np
from scipy.sparse import coo_matrix
from scipy.ndimage import gaussian_filter, zoom
from PIL import Image
D = '/home/claude/src/mpfb2/src/mpfb/data/'
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
V0, VT, FQ, FT, FG = [], [], [], [], []
g = ''
for l in open(D + '3dobjs/base.obj'):
    p = l.split()
    if not p: continue
    if p[0] == 'v': V0.append([float(x) for x in p[1:4]])
    elif p[0] == 'vt': VT.append([float(x) for x in p[1:3]])
    elif p[0] == 'g': g = p[1]
    elif p[0] == 'f':
        a = [q.split('/') for q in p[1:]]
        FQ.append([int(q[0]) - 1 for q in a]); FT.append([int(q[1]) - 1 for q in a]); FG.append(g)
V0 = np.array(V0); VT = np.array(VT)
body = [i for i, x in enumerate(FG) if x == 'body']
tri_v = np.array([[FQ[i][a], FQ[i][b], FQ[i][c]] for i in body for a, b, c in ((0, 1, 2), (0, 2, 3)) if len(FQ[i]) == 4 or c < 3])
tri_t = np.array([[FT[i][a], FT[i][b], FT[i][c]] for i in body for a, b, c in ((0, 1, 2), (0, 2, 3)) if len(FQ[i]) == 4 or c < 3])
groups = json.load(open(D + 'mesh_metadata/basemesh_vertex_groups.json'))
rig = json.load(open(D + 'rigs/standard/rig.game_engine.json'))
weights = json.load(open(D + 'rigs/standard/weights.game_engine.json'))['weights']
names = []
def order(n):
    if n in names: return
    if rig[n]['parent']: order(rig[n]['parent'])
    names.append(n)
for n in rig: order(n)
W = np.zeros((len(V0), len(names)))
for n, l in weights.items():
    if n in names:
        for i, w in l: W[i, names.index(n)] = w
NB = 13380
masks = {k: np.asarray(Image.open(D + f'textures/mpfb_{k}.jpg').convert('L').resize((1024, 1024), Image.LANCZOS)) / 255. for k in ('face', 'lips', 'eyelids', 'ears', 'fingernails')}

def target(name):
    d = np.zeros_like(V0)
    for l in gzip.open(D + 'targets/' + name + '.target.gz', 'rt'):
        p = l.split()
        if len(p) == 4 and p[0] != '#': d[int(p[0])] = [float(x) for x in p[1:]]
    return d
def group_verts(n): return np.concatenate([np.arange(a, b + 1) for a, b in groups[n]])
def normals(P, T):
    n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); N = np.zeros_like(P)
    for k in range(3): np.add.at(N, T[:, k], n)
    return N / (np.linalg.norm(N, axis=1, keepdims=True) + 1e-12)
def laplace(P, T, it, keep=None, lam=.5):
    e = np.vstack([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]); e = np.vstack([e, e[:, ::-1]])
    A = coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(len(P),) * 2).tocsr(); A.data[:] = 1
    deg = np.maximum(1, np.asarray(A.sum(1)).ravel()); P = P.copy()
    for _ in range(it):
        Q = A @ P / deg[:, None]; m = lam if keep is None else lam * (1 - keep)[:, None]; P = P + (Q - P) * m
    return P
def boundary(T, n):
    e = np.sort(np.vstack([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), 1); u, c = np.unique(e, axis=0, return_counts=True)
    b = np.zeros(n, bool); b[u[c == 1].ravel()] = True; return b

class GLB:
    def __init__(s): s.bin = bytearray(); s.views = []; s.acc = []; s.j = dict(asset=dict(version='2.0', generator='athletes.py'), materials=[], images=[], textures=[], samplers=[dict(magFilter=9729, minFilter=9987)])
    def view(s, b, tgt=None):
        while len(s.bin) % 4: s.bin.append(0)
        v = dict(buffer=0, byteOffset=len(s.bin), byteLength=len(b)); s.bin += b
        if tgt: v['target'] = tgt
        s.views.append(v); return len(s.views) - 1
    def arr(s, a, ct, ty, tgt=None, mm=False):
        a = np.ascontiguousarray(a); d = dict(bufferView=s.view(a.tobytes(), tgt), componentType=ct, count=len(a), type=ty)
        if mm: d['min'] = a.min(0).tolist(); d['max'] = a.max(0).tolist()
        s.acc.append(d); return len(s.acc) - 1
    def tex(s, im):
        b = io.BytesIO(); im.save(b, 'JPEG', quality=90); s.j['images'].append(dict(bufferView=s.view(b.getvalue()), mimeType='image/jpeg'))
        s.j['textures'].append(dict(source=len(s.j['images']) - 1, sampler=0)); return len(s.j['textures']) - 1
    def mat(s, name, rough, tex=None, color=(1, 1, 1, 1), double=False):
        p = dict(roughnessFactor=rough, metallicFactor=0, baseColorFactor=list(color))
        if tex is not None: p['baseColorTexture'] = dict(index=tex)
        s.j['materials'].append(dict(name=name, pbrMetallicRoughness=p, doubleSided=double)); return len(s.j['materials']) - 1

def finish(fn, B, prims, J, height):
    # ---- squelette : repos sans rotation, l'animation est calculée dans le jeu
    nodes = [dict(name=n, translation=[float(x) for x in (J[n] - (J[rig[n]['parent']] if rig[n]['parent'] else 0))], children=[names.index(c) for c in names if rig[c]['parent'] == n]) for n in names]
    for n in nodes:
        if not n['children']: del n['children']
    ib = np.array([np.eye(4, dtype='f4') for _ in names]); ib[:, :3, 3] = [-J[n] for n in names]
    sk = dict(joints=list(range(len(names))), skeleton=0, inverseBindMatrices=B.arr(ib.transpose(0, 2, 1).reshape(-1, 16).astype('f4'), 5126, 'MAT4'))
    nodes.append(dict(name='Corps', mesh=0, skin=0))
    B.j.update(nodes=nodes, meshes=[dict(name='Corps', primitives=prims)], skins=[sk], scenes=[dict(nodes=[0, len(nodes) - 1])], scene=0, bufferViews=B.views, accessors=B.acc, buffers=[dict(byteLength=len(B.bin))])
    js = json.dumps(B.j).encode(); js += b' ' * (-len(js) % 4); B.bin += b'\0' * (-len(B.bin) % 4)
    open(f'{OUT}/{fn}.glb', 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(B.bin)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(B.bin), b'BIN\0') + B.bin)
    print(fn, 'taille %.2f m' % height, 'triangles', sum(B.acc[p['indices']]['count'] for p in prims) // 3, 'bras', round(float(np.linalg.norm(J['lowerarm_r'] - J['upperarm_r'])), 3), round(float(np.linalg.norm(J['hand_r'] - J['lowerarm_r'])), 3), 'jambe', round(float(np.linalg.norm(J['calf_r'] - J['thigh_r'])), 3), round(float(np.linalg.norm(J['foot_r'] - J['calf_r'])), 3))

def make(fn, mix, skin, hair, eye, female=False, beard=0., pony=False, bald=False, only=None):
    V = V0.copy()
    for n, w in mix.items(): V += target(n) * w
    V /= 10.; floor = V[:NB, 1].min(); V[:, 1] -= floor
    J = {n: V[group_verts(rig[n]['head']['cube_name'])].mean(0) if rig[n]['head'].get('strategy') == 'CUBE' else None for n in names}
    for n in names:
        h = rig[n]['head']
        if J[n] is None:
            if 'cube_name' in h and h['cube_name'] in groups: J[n] = V[group_verts(h['cube_name'])].mean(0)
            else: J[n] = V[h.get('vertex_indices', [0])].mean(0) if h.get('vertex_indices') else np.zeros(3)
    P = V[:NB]; N = normals(P, tri_v); w = W[:NB]
    dom = np.array(names)[w.argmax(1)]
    height = P[:, 1].max()
    B = GLB(); prims = []
    def emit(Pv, Nv, UV, idx, wt, mat, col=None):
        o = np.argsort(-wt, 1)[:, :4]; ww = np.take_along_axis(wt, o, 1); ww = ww / np.maximum(1e-9, ww.sum(1, keepdims=True))
        at = dict(POSITION=B.arr(Pv.astype('f4'), 5126, 'VEC3', 34962, True), NORMAL=B.arr(Nv.astype('f4'), 5126, 'VEC3', 34962), TEXCOORD_0=B.arr(UV.astype('f4'), 5126, 'VEC2', 34962), JOINTS_0=B.arr(o.astype('u2'), 5123, 'VEC4', 34962), WEIGHTS_0=B.arr(ww.astype('f4'), 5126, 'VEC4', 34962))
        if col is not None: at['COLOR_0'] = B.arr(np.c_[np.clip(col, 0, 1), np.ones(len(col))].astype('f4'), 5126, 'VEC4', 34962)
        prims.append(dict(attributes=at, indices=B.arr(idx.astype('u4').ravel(), 5125, 'SCALAR', 34963), material=mat))
    # ---- régions du corps
    def along(a, b):
        d = J[b] - J[a]; return ((P - J[a]) @ d) / (d @ d)
    hipy = J['pelvis'][1] - .02; neck = J['neck_01']
    is_ = lambda *k: np.isin(dom, k)
    torso = is_('pelvis', 'spine_01', 'spine_02', 'spine_03', 'clavicle_l', 'clavicle_r')
    arm = {s: is_('upperarm_' + s) for s in 'lr'}; ta = {s: along('upperarm_' + s, 'lowerarm_' + s) for s in 'lr'}
    leg = {s: is_('thigh_' + s) for s in 'lr'}; tl = {s: along('thigh_' + s, 'calf_' + s) for s in 'lr'}
    nr = np.hypot(P[:, 0], P[:, 2] - neck[2]); nk = P[:, 1] - neck[1]
    throat = (nk > -.012) & (nr < .085) | is_('neck_01') & (nk > .012) | is_('head')
    hem = hipy - .005
    warm = {q: w[:, [names.index(k + q) for k in ('upperarm_', 'lowerarm_', 'hand_', 'thumb_01_', 'thumb_02_', 'thumb_03_', 'index_01_', 'index_02_', 'index_03_', 'middle_01_', 'middle_02_', 'middle_03_', 'ring_01_', 'ring_02_', 'ring_03_', 'pinky_01_', 'pinky_02_', 'pinky_03_')]].sum(1) for q in 'lr'}
    wleg = {q: w[:, [names.index(k + q) for k in ('thigh_', 'calf_', 'foot_')]].sum(1) for q in 'lr'}
    sleeve = np.minimum(*[np.where(warm[q] > .4, (.6 - ta[q]) * .3, .2) for q in 'lr'])
    col = np.maximum((np.hypot(P[:, 0] / .078, (P[:, 2] - neck[2] - .012) / .074) - 1) * .07, (neck[1] - .035 - P[:, 1]))
    f_shirt = np.minimum(np.minimum(P[:, 1] - hem, sleeve), np.where(is_('head'), -.1, col))
    waist = hipy + .045
    legf = np.where(P[:, 0] > 0, (.62 - tl['l']) * .45, (.62 - tl['r']) * .45)
    f_short = np.where(np.maximum(warm['l'], warm['r']) > .3, -.2, np.minimum(waist - P[:, 1], legf))
    low = np.maximum(warm['l'], warm['r']) < .3
    f_sock = np.where(low, np.minimum(.19 - P[:, 1], P[:, 1] - .05), -1); f_shoe = np.where(low, .082 - P[:, 1], -1)
    hidden = (f_shirt > .012) | (f_short > .016) | (f_shoe > .012) | (f_sock > .012)
    # ---- cheveux : zone du crâne
    E_ = {s: V[group_verts(f'helper-{s}-eye')] for s in 'lr'}; eyec = {s: E_[s].mean(0) for s in 'lr'}; ey = eyec['l'][1]; ez = eyec['l'][2]; er = np.ptp(E_['l'][:, 1]) / 2
    hc = J['head']; rel = P - np.array([0, ey, ez]); top = P[:, 1].max() - ey
    back = np.clip(-rel[:, 2] / .14, 0, 1)
    line = np.interp(-rel[:, 2], [-.05, .0, .035, .06, .085, .11, .2], [.068, .06, .036, .028, .01, -.03, -.052]) + .008 * np.abs(P[:, 0]) / .07
    head = is_('head', 'neck_01'); ear = np.zeros(NB, bool)
    uvv = np.zeros((NB, 2)); uvv[tri_v.ravel()] = VT[tri_t.ravel()]
    ear = masks['ears'][np.clip(((1 - uvv[:, 1]) * 1023).astype(int), 0, 1023), np.clip((uvv[:, 0] * 1023).astype(int), 0, 1023)] > .3
    earv = masks['ears'][np.clip(((1 - uvv[:, 1]) * 1023).astype(int), 0, 1023), np.clip((uvv[:, 0] * 1023).astype(int), 0, 1023)]
    f_hair = np.where(head, np.minimum(rel[:, 1] - line, (.25 - earv) * .05), -1)
    # ---- texture de peau
    S = 1024; pos = np.zeros((S, S, 3)); nor = np.zeros((S, S, 3)); hit = np.zeros((S, S), bool)
    uv = VT[tri_t] * [S, -S] + [0, S]
    for t in range(len(tri_v)):
        a, b, c = uv[t]; x0, y0 = np.floor(uv[t].min(0)).astype(int) - 1; x1, y1 = np.ceil(uv[t].max(0)).astype(int) + 1
        x0, y0 = max(0, x0), max(0, y0); x1, y1 = min(S - 1, x1), min(S - 1, y1)
        if x1 < x0 or y1 < y0: continue
        X, Y = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5)
        de = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(de) < 1e-9: continue
        l0 = ((b[1] - c[1]) * (X - c[0]) + (c[0] - b[0]) * (Y - c[1])) / de; l1 = ((c[1] - a[1]) * (X - c[0]) + (a[0] - c[0]) * (Y - c[1])) / de; l2 = 1 - l0 - l1
        m = (l0 > -.15) & (l1 > -.15) & (l2 > -.15)
        i = tri_v[t]; q = l0[..., None] * P[i[0]] + l1[..., None] * P[i[1]] + l2[..., None] * P[i[2]]; n = l0[..., None] * N[i[0]] + l1[..., None] * N[i[1]] + l2[..., None] * N[i[2]]
        sl = (slice(y0, y1 + 1), slice(x0, x1 + 1)); pos[sl][m] = q[m]; nor[sl][m] = n[m]; hit[sl] |= m
    rng = np.random.default_rng(3); no = lambda s: gaussian_filter(rng.standard_normal((S, S)), s) * s * 3.5
    skin = np.array(skin); im = np.ones((S, S, 3)) * skin; im *= (1 + .018 * no(18) + .012 * no(3) + .012 * no(1))[..., None]
    mixc = lambda m, c: im * (1 - m[..., None]) + np.array(c) * m[..., None]
    r = pos - np.array([0, ey, ez]); ax = np.abs(r[..., 0]); face = masks['face']
    blob = lambda x, y, z, s: np.exp(-(((ax - x) / s) ** 2 + ((r[..., 1] - y) / s) ** 2 + ((r[..., 2] - z) / (s * 1.4)) ** 2))
    red = skin * [1.08, .74, .7]; im = mixc(.38 * face * blob(.045, -.035, .0, .022), red); im = mixc(.3 * blob(0, -.035, .04, .014), red); im = mixc(.45 * masks['ears'], red)
    lip = skin * ([.98, .56, .56] if female else [.88, .62, .6]); im = mixc(masks['lips'] * .85, lip)
    if beard: im = mixc(np.clip(beard * face * np.clip((-.045 - r[..., 1]) / .02, 0, 1) * (1 - masks['lips']) * (.8 + .3 * no(1.0)), 0, .8), np.array(hair) * .6 + skin * .25)
    im = mixc(np.clip(masks['eyelids'], 0, 1) * .35, skin * [.72, .56, .52])
    exx = eyec['l'][0]; bx = (ax - exx * 1.04) / .026; arc = .0205 + .0035 * (1 - bx ** 2) - .002 * bx; th = (.0036 if female else .0052) * np.clip(1.15 - .55 * np.clip(bx, 0, 2) ** 2, .2, 1.2)
    brow = np.exp(-((r[..., 1] - arc) / th) ** 2 * 1.3) * np.clip((1.05 - np.abs(bx)) * 5, 0, 1) * (r[..., 2] > -.03) * face; im = mixc(np.clip(brow * (1.1 + .22 * no(.7)), 0, .93), np.array(hair) * .6)
    lash = np.exp(-((np.hypot(ax - exx, r[..., 1]) - er * .72) / .0016) ** 2) * (r[..., 1] > -.001) * masks['eyelids']; im = mixc(np.clip(lash * (1.2 if female else .7), 0, .9), np.array([.05, .04, .04]))
    under = np.clip(-nor[..., 1], 0, 1) * .16; im *= (1 - under)[..., None]
    if not bald: # base sombre sous les cheveux
        ln = np.interp(-r[..., 2], [-.05, .0, .035, .06, .085, .11, .2], [.068, .06, .036, .028, .01, -.03, -.052]); hm = np.clip((r[..., 1] - ln) / .006 + .5, 0, 1) * (r[..., 1] > -.06) * (1 - np.clip(masks['ears'] * 3, 0, 1)) * (np.hypot(pos[..., 0], r[..., 2] + .06) < .16); im = mixc(hm * .92, np.array(hair) * .75)
    im = mixc(masks['fingernails'] * .4, skin * [1.1, .95, .92])
    im[~hit] = skin
    skin_im = Image.fromarray((np.clip(im, 0, 1) * 255).astype('u1')); skin_t = B.tex(skin_im)
    # ---- corps visible
    keepf = ~hidden[tri_v].all(1)
    if only: hw = w[:, [i for i, x in enumerate(names) if x.endswith('_' + only) and x.split('_')[0] in ('hand', 'thumb', 'index', 'middle', 'ring', 'pinky')]].sum(1); keepf = ((hw > .4) | (along('lowerarm_' + only, 'hand_' + only) > .74) & is_('lowerarm_' + only))[tri_v].all(1)
    key = np.stack([tri_v[keepf].ravel(), tri_t[keepf].ravel()], 1); u, inv = np.unique(key, axis=0, return_inverse=True)
    emit(P[u[:, 0]], N[u[:, 0]], VT[u[:, 1]] * [1, -1] + [0, 1], inv.reshape(-1, 3), w[u[:, 0]], B.mat('peau', .55, skin_t))
    if only:  # main du joueur, avec un poignet éponge
        a, b = J['lowerarm_' + only], J['hand_' + only]; d = (b - a) / np.linalg.norm(b - a); c = a + (b - a) * .8; m = np.abs((P - c) @ d) < .03; m &= is_('lowerarm_' + only); q = P[m] - c; q = q - np.outer(q @ d, d); cen = c + (q.min(0) + q.max(0)) / 2
        x = np.cross(d, [0, 0, 1.]); x /= np.linalg.norm(x); y = np.cross(d, x); rx = np.abs(q @ x).max() + .005; ry = np.abs(q @ y).max() + .005; Q, T = [], []; k = 28; pr = [(-.036, .8), (-.036, 1.02), (-.03, 1.12), (-.015, 1.16), (0, 1.17), (.015, 1.16), (.03, 1.12), (.036, 1.02), (.036, .8)]
        for i, (h, f) in enumerate(pr):
            for t in np.arange(k) / k * 2 * np.pi: Q.append(cen + d * h + x * np.cos(t) * rx * f + y * np.sin(t) * ry * f)
            if i:
                for t in range(k): u, v = (i - 1) * k + t, (i - 1) * k + (t + 1) % k; T += [[u, v, u + k], [v, v + k, u + k]]
        Q = np.array(Q); T = np.array(T); n = normals(Q, T)
        if ((Q - cen) * n).sum(1).mean() < 0: T = T[:, ::-1]; n = -n
        ww = np.zeros((len(Q), len(names))); ww[:, names.index('lowerarm_' + only)] = 1; emit(Q, n, Q[:, :2], T, ww, B.mat('eponge', .95, None, (.95, .95, .95, 1)))
        return finish(fn, B, prims, J, height)
    # ---- vêtements : peau lissée, décollée, évasée au bord
    def clip(F):  # coupe les triangles pile sur la ligne F = 0
        T, A, Bi, K = [], list(range(NB)), list(range(NB)), [0.] * NB; memo = {}
        def cut(a, b):
            k = (min(a, b), max(a, b))
            if k not in memo: memo[k] = len(A); a, b = k; A.append(a); Bi.append(b); K.append(F[a] / (F[a] - F[b]))
            return memo[k]
        pos_ = F > 0; c = pos_[tri_v].sum(1); T += tri_v[c == 3].tolist()
        for t in tri_v[(c > 0) & (c < 3)]:
            poly = []
            for q in range(3):
                a, b = t[q], t[(q + 1) % 3]
                if pos_[a]: poly.append(a)
                if pos_[a] != pos_[b]: poly.append(cut(a, b))
            T += [[poly[0], poly[q], poly[q + 1]] for q in range(1, len(poly) - 1)]
        return np.array(T), np.array(A), np.array(Bi), np.array(K)[:, None]
    def garment(F, smooth, off, name, rough, uvf, colf=None, flat=False):
        T, ia, ib_, k = clip(F); L = lambda X: X[ia] * (1 - k) + X[ib_] * k
        used = np.unique(T); mp = -np.ones(len(ia), int); mp[used] = np.arange(len(used)); T = mp[T]; P0 = L(P)[used]; w0 = L(w)[used]; us = np.where(k[used, 0] > .5, ib_[used], ia[used])
        Q = P0.copy(); bd = boundary(T, len(Q)); Q = laplace(Q, T, smooth, bd * .8); n = laplace(normals(Q, T), T, 4); n /= np.linalg.norm(n, axis=1, keepdims=True)
        o = off(Q, us); Q = Q + n * o[:, None]
        if flat: Q[:, 1] = np.maximum(Q[:, 1], 0.0); Q[:, 1] = np.where(Q[:, 1] < .014, 0, Q[:, 1])
        Q = laplace(Q, T, 2, bd * 1.)
        # repli du bord vers l'intérieur : donne une épaisseur au tissu
        n = normals(Q, T); ww = laplace(w0, T, 6)
        e = np.vstack([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]); se = np.sort(e, 1); _, ix, c = np.unique(se, axis=0, return_index=True, return_counts=True); be = e[ix[c == 1]]
        bi = np.unique(be); mb = -np.ones(len(Q), int); mb[bi] = np.arange(len(bi)) + len(Q)
        inner = P0[bi] * .75 + Q[bi] * .25; T2 = np.vstack([T, np.c_[be[:, 1], be[:, 0], mb[be[:, 0]]], np.c_[be[:, 1], mb[be[:, 0]], mb[be[:, 1]]]])
        Q = np.vstack([Q, inner]); n = np.vstack([n, -n[bi]]); ww = np.vstack([ww, ww[bi]])
        U, T3, sel = uvf(Q, n, T2); emit(Q[sel], n[sel], U, T3, ww[sel], B.mat(name, rough), colf(Q[sel]) if colf else None)
    def planar(Q, n, T):  # moitié gauche = devant, moitié droite = dos
        fz = n[T].mean(1)[:, 2] > 0; side = np.repeat(fz, 3); k = np.stack([T.ravel(), side], 1); u, inv = np.unique(k, axis=0, return_inverse=True)
        q = Q[u[:, 0]]; x = q[:, 0] / 1.15; U = np.stack([np.where(u[:, 1] == 1, .25 + x * .5, .75 - x * .5), np.clip((neck[1] + .06 - q[:, 1]) / .75, 0, 1)], 1)
        return U, inv.reshape(-1, 3), u[:, 0]
    plain = lambda Q, n, T: (np.stack([Q[:, 0], Q[:, 1]], 1), T, np.arange(len(Q)))
    def o_shirt(Q, us):
        o = np.full(len(us), .011); lo = np.clip((hipy + .24 - Q[:, 1]) / .24, 0, 1); o += lo * .024
        for s in 'lr': o = np.where(arm[s][us], .012 + np.clip(ta[s][us], 0, .6) * .026, o)
        return o * (.85 if female else 1)
    def o_short(Q, us): return .004 + np.clip((waist - .1 - Q[:, 1]) / .05, 0, 1) * .009 + np.clip((waist - .14 - Q[:, 1]) / .22, 0, 1) * .02
    garment(f_short, 14, o_short, 'short', .8, plain)
    garment(f_shirt, 60, o_shirt, 'maillot', .75, planar)
    garment(f_sock, 3, lambda Q, u: np.full(len(u), .0035), 'chaussettes', .9, plain)
    # chaussures : enveloppe lissée du pied, tranche par tranche, avec semelle plate
    from scipy.spatial import ConvexHull
    Q, U, T, ww = [], [], [], []; K = 24
    for sd in (1, -1):
        ft = low & (P[:, 1] < .1) & (P[:, 0] * sd > 0); F_ = P[ft]; fw = w[ft]; z0, z1 = F_[:, 2].min() - .008, F_[:, 2].max() + .012; o = len(Q); ns = 26; rings = []
        for a in range(ns):
            z = z0 + (z1 - z0) * (.5 - .5 * np.cos(np.pi * a / (ns - 1))); m = np.abs(F_[:, 2] - z) < .022; pts = F_[m][:, :2]
            hv = pts[ConvexHull(pts).vertices]; cx = (hv[:, 0].min() + hv[:, 0].max()) / 2; cy = max(.02, hv[:, 1].max() * .45); end = min(1, min(z - z0, z1 - z) / .03); sc = np.sqrt(max(0, 1 - (1 - end) ** 2)) * .97 + .03; ring = []
            for q in range(K):
                t = q / K * 2 * np.pi; d = np.array([np.cos(t), np.sin(t)]); r_ = 1e9
                for x, y in zip(hv, np.roll(hv, -1, 0)):
                    M = np.array([d, x - y]).T; dt = np.linalg.det(M)
                    if abs(dt) > 1e-12:
                        u_, v_ = np.linalg.solve(M, x - [cx, cy])
                        if u_ > 0 and -1e-6 <= v_ <= 1 + 1e-6: r_ = min(r_, u_)
                r_ = (r_ if r_ < 1 else .03) + .007; ring.append([cx + d[0] * r_ * (.35 + .65 * sc), cy + d[1] * r_ * (sc if d[1] > 0 else 1), z])
            rings.append(ring)
        R = np.array(rings)
        for _ in range(3): R[1:-1] = R[1:-1] * .5 + (R[:-2] + R[2:]) * .25; R = R * .6 + (np.roll(R, 1, 1) + np.roll(R, -1, 1)) * .2
        R[..., 1] = np.where(R[..., 1] < .016, 0, R[..., 1])
        for a in range(ns):
            for q in range(K):
                p = R[a, q]; Q.append(p); U.append([.1 if p[1] < .02 else (.5 if .3 < a / ns < .62 and p[1] > .03 and q % 4 < 2 and p[1] < .075 else .9), .5]); ww.append(fw[np.argmin(((F_ - p) ** 2).sum(1))])
        for a in range(ns - 1):
            for q in range(K): x, y = o + a * K + q, o + a * K + (q + 1) % K; T += [[x, y, x + K], [y, y + K, x + K]]
        for a, rv in ((0, False), (ns - 1, True)):
            c = len(Q); Q.append(R[a].mean(0)); U.append([.9, .5]); ww.append(ww[o + a * K])
            for q in range(K): x, y = o + a * K + q, o + a * K + (q + 1) % K; T.append([c, x, y] if rv else [c, y, x])
    Q = np.array(Q); T = np.array(T); n = normals(Q, T); c0 = np.where(Q[:, :1] > 0, Q[Q[:, 0] > 0].mean(0), Q[Q[:, 0] < 0].mean(0))
    if ((Q - c0) * n).sum(1).mean() < 0: T = T[:, ::-1]; n = -n
    emit(Q, n, np.array(U), T, laplace(np.array(ww), T, 4), B.mat('chaussures', .45))
    if not bald:
        rr = np.random.default_rng(5); phase = rr.random(3) * 9
        def o_hair(Q, us):
            d = np.clip((rel[us, 1] - line[us]) / .03, 0, 1); a = np.arctan2(Q[:, 0], Q[:, 2] - hc[2])
            return .002 + d * ((.011 if female else .015) + .005 * np.sin(a * 11 + phase[0] + Q[:, 1] * 60) * (0.4 if female else 1) + (.010 * np.clip(rel[us, 1] / top, 0, 1) if not female else 0))
        garment(f_hair, 1, o_hair, 'cheveux', .6, plain, lambda Q: np.array(hair) * (1 + .28 * np.sin(np.arctan2(Q[:, 0], Q[:, 2] - hc[2]) * 46 + Q[:, 1] * 90))[:, None])
    if pony:
        a = np.array([0, ey + .055, hc[2] - .115]); pts = [a, a + [0, .012, -.045], a + [0, -.03, -.085], a + [0, -.11, -.1], a + [0, -.19, -.085], a + [0, -.25, -.07]]; rad = [.017, .026, .032, .03, .022, .003]
        Q, T = [], []; k = 14
        for i, (p, q) in enumerate(zip(pts, rad)):
            for m in range(k): t = m / k * 2 * np.pi; Q.append(p + q * np.array([np.cos(t) * (1 + .1 * np.sin(5 * t)), np.sin(t) * (.35 if i > 2 else .8), np.sin(t) * (.9 if i > 2 else .5)]))
            if i:
                for m in range(k): x, y = (i - 1) * k + m, (i - 1) * k + (m + 1) % k; T += [[x, y, x + k], [y, y + k, x + k]]
        Q = np.array(Q); T = np.array(T); n = normals(Q, T)
        if ((Q - Q.mean(0)) * n).sum(1).mean() < 0: T = T[:, ::-1]; n = -n
        ww = np.zeros((len(Q), len(names))); ww[:, names.index('head')] = 1
        emit(Q, n, Q[:, :2], T, ww, B.mat('queue', .6, None, double=True), np.array(hair) * (1 + .25 * np.sin(np.arange(len(Q)) * 2.4))[:, None])
    # ---- yeux
    e = np.zeros((128, 128, 3)); yy, xx = np.mgrid[0:128, 0:128]; d = np.hypot(xx - 63.5, yy - 63.5) / 64; an = np.arctan2(yy - 63.5, xx - 63.5)
    e[:] = [.93, .91, .89]; e *= (1 - .25 * np.clip(d - .6, 0, 1))[..., None]; ir = np.array(eye) * (1 + .3 * np.sin(an * 23) * np.cos(an * 7))[..., None]; e = np.where((d < .47)[..., None], ir * (1 - .55 * np.clip((d - .36) / .11, 0, 1))[..., None], e); e = np.where((d < .19)[..., None], .02, e); e = np.where((np.hypot(xx - 74, yy - 50) < 6)[..., None], 1, e)
    et = B.tex(Image.fromarray((np.clip(e, 0, 1) * 255).astype('u1'))); em = B.mat('yeux', .12, et)
    Q, U, T = [], [], []
    for s in 'lr':
        c = E_[s]; ctr = (c.min(0) + c.max(0)) / 2; R = np.ptp(c[:, 0]) / 2; o = len(Q)
        for i in range(9):
            for m in range(17):
                a, b = i / 8 * np.pi * .55, m / 16 * 2 * np.pi; Q.append(ctr + R * np.array([np.sin(a) * np.cos(b), np.sin(a) * np.sin(b), np.cos(a)])); U.append([.5 + np.sin(a) * np.cos(b) * .5, .5 - np.sin(a) * np.sin(b) * .5])
                if i < 8 and m < 16: x = o + i * 17 + m; T += [[x, x + 17, x + 18], [x, x + 18, x + 1]]
    Q = np.array(Q); T = np.array(T); n = np.vstack([(lambda q: (q - q[0] + np.array([0, 0, 1e-9 + np.ptp(q[:, 0]) / 2])))(x) for x in (Q[:153], Q[153:])]); n /= np.linalg.norm(n, axis=1, keepdims=True)
    ww = np.zeros((len(Q), len(names))); ww[:, names.index('head')] = 1
    emit(Q, n, np.array(U), T, ww, em)
    finish(fn, B, prims, J, height)

m = 'macrodetails/'
def macro(sex, race, muscle=.55, tall=.35, ideal=.6, extra={}):
    u = f'{m}universal-{sex}-young-'
    d = {u + 'maxmuscle-averageweight': muscle, u + 'averagemuscle-averageweight': 1 - muscle, f'{m}proportions/{sex}-young-averagemuscle-averageweight-idealproportions': ideal * (1 - muscle), f'{m}proportions/{sex}-young-maxmuscle-averageweight-idealproportions': ideal * muscle, f'{m}height/{sex}-young-averagemuscle-averageweight-maxheight': tall}
    for r, x in race.items(): d[f'{m}{r}-{sex}-young'] = x
    d.update(extra); return d
make('homme_a', macro('male', {'caucasian': 1}, .55, .02, extra={'nose/nose-hump-incr': .3, 'head/head-square': .4}), [.80, .60, .49], [.20, .13, .08], [.30, .45, .55], beard=.35)
make('homme_b', macro('male', {'african': 1}, .7, .08, extra={'head/head-oval': .5}), [.36, .23, .16], [.05, .04, .035], [.22, .12, .06], beard=.25)
make('homme_c', macro('male', {'asian': 1}, .5, .2, extra={'head/head-round': .3}), [.78, .59, .44], [.05, .045, .05], [.17, .10, .06])
make('femme_a', macro('female', {'caucasian': 1}, .5, .05), [.86, .66, .55], [.45, .29, .14], [.28, .42, .30], True, pony=True)
make('femme_b', macro('female', {'asian': .7, 'african': .3}, .5, .2), [.68, .48, .35], [.07, .05, .045], [.2, .12, .07], True, pony=True)
for q in 'lr': make('main_' + q, macro('male', {'caucasian': 1}, .4, .02), [.82, .62, .51], [.2, .13, .08], [.3, .4, .5], only=q)
