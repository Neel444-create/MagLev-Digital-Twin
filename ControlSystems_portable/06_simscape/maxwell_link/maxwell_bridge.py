import os, time, json, traceback
from ansys.aedt.core import Maxwell3d
HERE = os.path.dirname(os.path.abspath(__file__))
PROJ = os.path.abspath(os.path.join(HERE, '..', '..', '03_maxwell', 'gate3_maxwell.aedt'))
def P(n): return os.path.join(HERE, n)
def log(*a):
    with open(P('bridge.log'), 'a') as f: f.write(time.strftime('%H:%M:%S ') + ' '.join(map(str, a)) + '\n')
def jwrite(n, o):
    with open(P(n + '.tmp'), 'w') as f: json.dump(o, f)
    os.replace(P(n + '.tmp'), P(n))
def status(state, **k): jwrite('status.json', dict(state=state, t=time.time(), **k))
for n in ('stop.flag', 'request.json', 'response.json'):
    if os.path.exists(P(n)): os.remove(P(n))
status('starting')
try: m = Maxwell3d(project='gate3_maxwell', design='Maxwell3DDesign1', new_desktop=False)
except Exception: m = Maxwell3d(project=PROJ, design='Maxwell3DDesign1', new_desktop=False)
s = m.setups[0]; s.props['MaximumPasses'] = 8; s.props['MinimumPasses'] = 3; s.props['PercentError'] = 0.3; s.update()
def rd(e):
    sd = m.post.get_solution_data(expressions=e, setup_sweep_name='Setup1 : LastAdaptive')
    return float(sd.get_expression_data(e)[1][0])
EXPR = [('ForceMagnet.Force_x','Fx_N'),('ForceMagnet.Force_y','Fy_N'),('ForceMagnet.Force_z','Fz_N'),('TorqueX.Torque','Tx_Nm'),('TorqueY.Torque','Ty_Nm')]
def solve(pz, rx, ry, I):
    m['px'] = '0mm'; m['py'] = '0mm'; m['pz'] = '%.4fmm' % pz; m['rx'] = '%.4fdeg' % rx; m['ry'] = '%.4fdeg' % ry
    for c in range(4): m['I%d' % (c + 1)] = '%.5fA' % I[c]
    t0 = time.time()
    if not m.analyze_setup('Setup1'): raise RuntimeError('solve failed')
    out = {n: rd(e) for e, n in EXPR}; out['sec'] = round(time.time() - t0, 1); return out
def ensure_plot():
    try:
        m.post.create_fieldplot_cutplane(['Global:XZ'], 'Mag_B', 'Setup1 : LastAdaptive', plot_name='B_live'); log('field plot B_live created')
    except Exception as e: log('field plot skipped:', str(e)[:200])
try:
    status('selftest'); r = solve(26, 0, 0, [1.29299] * 4); log('SELFTEST nominal hover (expect Fz ~ 0.462 N):', r); ensure_plot()
    status('idle', selftest=r)
except Exception: log('SELFTEST FAIL', traceback.format_exc()[-500:]); status('idle')
last = 0
while not os.path.exists(P('stop.flag')):
    if os.path.exists(P('request.json')):
        try:
            with open(P('request.json')) as f: q = json.load(f)
        except Exception: time.sleep(0.2); continue
        os.remove(P('request.json')); status('solving', id=q['id'])
        try: res = dict(id=q['id'], ok=True, **solve(q['pz_mm'], q['rx_deg'], q['ry_deg'], q['I_A']))
        except Exception: res = dict(id=q['id'], ok=False, err=traceback.format_exc()[-400:]); log('FAIL', res['err'])
        jwrite('response.json', res); log('solved', res); status('idle'); last = time.time()
    elif time.time() - last > 2: status('idle'); last = time.time()
    time.sleep(0.25)
status('stopped'); log('bridge stopped')
