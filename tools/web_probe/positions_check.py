import json, struct, sys
import numpy as np

d = json.load(open(sys.argv[1]))
asis = json.load(open(sys.argv[2])) if len(sys.argv) > 2 else None
out = d['out']


def half(h):
    return float(np.frombuffer(struct.pack('<H', h), dtype=np.float16)[0])


def halves(u):
    return half(u & 0xffff), half(u >> 16)


scene = None
if asis:
    for dr in asis['draws']:
        dp = dr.get('deep')
        if dp and dr['prog'] in (5, 7) and 'SceneDataBlock' in dp['blocks']:
            scene = dp['blocks']['SceneDataBlock']['vals']
            if dr['prog'] == 7:
                break
P = V = None
if scene:
    for k, v in scene.items():
        if k.endswith('.projection_matrix'):
            P = np.array(v[:16]).reshape(4, 4).T
        if k.endswith('.view_matrix') and 'inv' not in k:
            V = np.array(v[:16]).reshape(4, 4).T
        if k.endswith('main_cam_inv_view_matrix'):
            cam = np.array(v[:16]).reshape(4, 4).T[:3, 3]
    print('P', P, 'V', V, 'cam', cam, sep='\n')

for k in sorted(out, key=lambda x: (int(x.split(':')[1]), int(x.split(':')[0]))):
    f = out[k]
    nV, nOut = f['nV'], f['nOut']
    print('=' * 80)
    print(k, 'nV', nV, 'inst', f['inst'], 'err', f['err'], 'nan', f['nan'], 'zero', f['zero'], 'of', f['points'])
    pos = np.array(f['pos']).reshape(-1, 3)
    cus = np.array(f['custom']).reshape(-1, 4)
    o = np.array(f['out'], dtype=np.float64).reshape(-1, nV, nOut)
    keep = o.shape[0]
    for i in range(min(keep, 2)):
        F = np.array(f['instF'][i * 16:(i + 1) * 16])
        U = f['instU'][i * 16:(i + 1) * 16]
        M = np.eye(4)
        M[:3, :] = F[:12].reshape(3, 4)
        col = halves(U[12]) + halves(U[13])
        cst = halves(U[14]) + halves(U[15])
        print(' inst', i, 'origin', M[:3, 3].round(3), 'x', M[:3, 0].round(3), 'colour', col, 'custom', cst)
        size = np.array(cst[:3])
        for v in range(min(nV, 6)):
            local = pos[v] + cus[v, :3] * size
            world = M @ np.append(local, 1.0)
            line = f'   v{v} pos {pos[v].round(3)} c0 {cus[v].round(3)} world {world[:3].round(2)} got {o[i, v].round(3)}'
            if P is not None:
                clip = P @ V @ world
                line += f' want {clip.round(3)}'
            print(line)
