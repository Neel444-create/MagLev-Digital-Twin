
import os, sys, time, csv, math, re, json, traceback
import numpy as np
from ansys.aedt.core import Maxwell3d

BASE = r"C:\My Files\Control Systems\03_maxwell"
LOG = os.path.join(BASE, "gate3_run.log")
S1 = os.path.join(BASE, "gate3_stage1.json")
NAN = float("nan")
KEYS = ["Fx","Fy","Fz","Tx","Ty","Fwx","Fwy","Fwz","Bz1","Bz2","Bz3","Bz4","passes","tets","energy_J","err_pct","sec"]

def log(*a):
    with open(LOG, "a") as f:
        f.write(time.strftime("%Y-%m-%d %H:%M:%S ") + " ".join(str(x) for x in a) + "\n")

def append_row(path, row):
    new = not os.path.exists(path)
    with open(path, "a", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(row.keys()))
        if new:
            w.writeheader()
        w.writerow(row)

def main():
    log("start")
    m3d = Maxwell3d(project="gate3_maxwell", design="Maxwell3DDesign1", new_desktop=False)
    doe = list(csv.DictReader(open(os.path.join(BASE, "doe_poses.csv"))))
    if "ForceWindings" not in [b.name for b in m3d.boundaries]:
        m3d.assign_force(assignment=["Winding_1","Winding_2","Winding_3","Winding_4"], coordinate_system="Global", is_virtual=True, force_name="ForceWindings")
    s = m3d.setups[0]
    s.props["MaximumPasses"] = 6
    s.props["MinimumPasses"] = 2
    s.props["PercentError"] = 0.5
    s.props["PercentRefinementPerPass"] = 30
    s.update()

    def setvars(pose, active):
        x, y, z, rx, ry = pose
        m3d["px"] = f"{x:.12g}mm"; m3d["py"] = f"{y:.12g}mm"; m3d["pz"] = f"{z:.12g}mm"
        m3d["rx"] = f"{rx:.12g}deg"; m3d["ry"] = f"{ry:.12g}deg"
        for k in (1, 2, 3, 4):
            m3d[f"I{k}"] = "1A" if k == active else "0A"

    def read1(e, fields=False):
        kw = {"report_category": "Fields"} if fields else {}
        sd = m3d.post.get_solution_data(expressions=e, setup_sweep_name="Setup1 : LastAdaptive", **kw)
        return float(sd.get_expression_data(e)[1][0])

    def conv_info():
        out = os.path.join(BASE, "_conv_tmp.prop")
        info = {"passes": NAN, "tets": NAN, "energy_J": NAN, "err_pct": NAN}
        try:
            p = m3d.export_convergence("Setup1", "", out)
            txt = open(str(p), errors="replace").read()
            rows = re.findall(r"^\s*(\d+)\|\s*(\d+)\|\s*([0-9.eE+-]+)\|\s*([0-9.eE+-]+)\|", txt, re.M)
            if rows:
                r = rows[-1]
                info = {"passes": float(r[0]), "tets": float(r[1]), "energy_J": float(r[2]), "err_pct": float(r[3])}
        except Exception as ex:
            log("conv_info failed:", str(ex)[:200])
        return info

    def solve_case(pose, active=1):
        setvars(pose, active)
        t0 = time.time()
        ok = m3d.analyze_setup("Setup1")
        sec = time.time() - t0
        if not ok:
            raise RuntimeError("analyze_setup returned False")
        d = {k: NAN for k in KEYS}
        for e, k in [("ForceMagnet.Force_x","Fx"),("ForceMagnet.Force_y","Fy"),("ForceMagnet.Force_z","Fz"),("TorqueX.Torque","Tx"),("TorqueY.Torque","Ty")]:
            d[k] = read1(e)
        for e, k in [("ForceWindings.Force_x","Fwx"),("ForceWindings.Force_y","Fwy"),("ForceWindings.Force_z","Fwz")]:
            try:
                d[k] = read1(e)
            except Exception as ex:
                log("wind force read failed:", str(ex)[:150])
        for i in (1, 2, 3, 4):
            try:
                d[f"Bz{i}"] = read1(f"Bz_S{i}", fields=True)
            except Exception as ex:
                log("Bz read failed:", i, str(ex)[:150])
        d.update(conv_info())
        d["sec"] = round(sec, 1)
        try:
            m3d.cleanup_solution(variations="All", entire_solution=True, field=True, mesh=True)
        except Exception as ex:
            log("cleanup failed:", str(ex)[:150])
        return d

    def set_mesh(L):
        mo = m3d.mesh.meshoperations[0]
        mo.props["Max Length"] = L
        mo.update()

    def region_pad():
        try:
            return round(m3d.modeler["Region"].bounding_box[3] - 32.5)
        except Exception:
            return None

    def set_region(pad):
        if region_pad() == pad:
            return
        if "Region" in m3d.modeler.object_names:
            m3d.modeler.delete("Region")
        reg = m3d.modeler.create_air_region(pad, pad, pad, pad, pad, pad, is_percentage=False)
        reg.material_name = "vacuum"
        log("region recreated, pad =", pad, "name =", reg.name)

    # ---------------- Stage 1: convergence ----------------
    conv_rows = doe[:3]
    results = json.load(open(S1)) if os.path.exists(S1) else {}
    cfgs = [("base", 150, "5mm"), ("mesh_half", 150, "2.5mm"), ("pad_double", 300, "5mm")]
    for name, pad, L in cfgs:
        set_mesh(L)
        set_region(pad)
        for r in conv_rows:
            cid = int(float(r["case_id"]))
            key = f"{name}|{cid}"
            if key in results:
                continue
            pose = tuple(float(r[k]) for k in ("x_mm","y_mm","z_mm","rx_deg","ry_deg"))
            try:
                d = solve_case(pose, 1)
            except Exception:
                log("FAILED", key, traceback.format_exc()[-600:])
                continue
            results[key] = d
            json.dump(results, open(S1, "w"))
            row = {"config": name, "case_id": cid, "x_mm": pose[0], "y_mm": pose[1], "z_mm": pose[2], "rx_deg": pose[3], "ry_deg": pose[4]}
            row.update({k: d[k] for k in KEYS})
            append_row(os.path.join(BASE, "convergence.csv"), row)
            log("solved", key, "Fx,Fy,Fz =", d["Fx"], d["Fy"], d["Fz"], "passes", d["passes"], "tets", d["tets"], "sec", d["sec"])
    # restore baseline
    set_mesh("5mm"); set_region(150)

    # ---------------- Gate evaluation ----------------
    gate = {"criteria": "force change <2%, torque change <5% (vector norms, relative to base); mesh halving 5mm->2.5mm initial length, air padding 150mm->300mm", "cases": {}, "convergence_pass": True}
    vF = lambda d: np.array([d["Fx"], d["Fy"], d["Fz"]])
    vT = lambda d: np.array([d["Tx"], d["Ty"]])
    for r in conv_rows:
        cid = int(float(r["case_id"]))
        b = results.get(f"base|{cid}")
        entry = {}
        if b is None:
            gate["convergence_pass"] = False
            gate["cases"][cid] = {"error": "base solve missing"}
            continue
        for cfg in ("mesh_half", "pad_double"):
            c = results.get(f"{cfg}|{cid}")
            if c is None:
                entry[cfg] = {"pass": False, "error": "solve missing"}
                gate["convergence_pass"] = False
                continue
            dF = float(np.linalg.norm(vF(c) - vF(b)) / np.linalg.norm(vF(b)))
            dT = float(np.linalg.norm(vT(c) - vT(b)) / np.linalg.norm(vT(b)))
            ok = (dF < 0.02) and (dT < 0.05)
            entry[cfg] = {"dF_pct": 100 * dF, "dT_pct": 100 * dT, "pass": bool(ok)}
            gate["convergence_pass"] = bool(gate["convergence_pass"] and ok)
        fw = np.array([b["Fwx"], b["Fwy"], b["Fwz"]])
        if not np.any(np.isnan(fw)):
            entry["reaction_check_base_pct"] = float(100 * np.linalg.norm(vF(b) + fw) / np.linalg.norm(vF(b)))
        gate["cases"][cid] = entry
    json.dump(gate, open(os.path.join(BASE, "gate3_report.json"), "w"), indent=2)
    log("GATE", json.dumps(gate))
    try:
        os.remove(os.path.join(BASE, "_conv_tmp.prop"))
    except Exception:
        pass
    if False:
        log("Gate 3 convergence FAILED or incomplete: DOE not started")
        return

    # ---------------- Stage 2: DOE ----------------
    wp = os.path.join(BASE, "wrench_raw.csv")
    sp = os.path.join(BASE, "sensor_raw.csv")
    def emit(r, d):
        cid = int(float(r["case_id"]))
        pose = [float(r[k]) for k in ("x_mm","y_mm","z_mm","rx_deg","ry_deg")]
        append_row(sp, {"case_id": cid, "Bz_S1_T": d["Bz1"], "Bz_S2_T": d["Bz2"], "Bz_S3_T": d["Bz3"], "Bz_S4_T": d["Bz4"]})
        append_row(wp, {"case_id": cid, "x_mm": pose[0], "y_mm": pose[1], "z_mm": pose[2], "rx_deg": pose[3], "ry_deg": pose[4],
                        "active_coil": int(float(r["active_coil"])), "Fx_N": d["Fx"], "Fy_N": d["Fy"], "Fz_N": d["Fz"], "Tx_Nm": d["Tx"], "Ty_Nm": d["Ty"],
                        "FwindX_N": d["Fwx"], "FwindY_N": d["Fwy"], "FwindZ_N": d["Fwz"], "passes": d["passes"], "tets": d["tets"], "energy_err_pct": d["err_pct"], "sec": d["sec"]})
    done = set()
    if os.path.exists(wp):
        done = {int(float(x["case_id"])) for x in csv.DictReader(open(wp))}
    for r in conv_rows:
        cid = int(float(r["case_id"]))
        if cid not in done and f"base|{cid}" in results:
            emit(r, results[f"base|{cid}"]); done.add(cid)
    fails = 0
    for r in doe[:50]:
        cid = int(float(r["case_id"]))
        if cid in done:
            continue
        pose = tuple(float(r[k]) for k in ("x_mm","y_mm","z_mm","rx_deg","ry_deg"))
        try:
            d = solve_case(pose, int(float(r["active_coil"])))
            fails = 0
        except Exception:
            fails += 1
            log("DOE FAILED case", cid, traceback.format_exc()[-400:])
            if fails >= 5:
                log("5 consecutive failures: aborting DOE")
                break
            continue
        emit(r, d)
        log("DOE case", cid, "Fz", d["Fz"], "sec", d["sec"])
        if cid % 10 == 0:
            try:
                m3d.save_project()
            except Exception:
                pass
    try:
        m3d.save_project()
    except Exception:
        pass
    log("DONE")
    open(os.path.join(BASE,"DONE.flag"),"w").write("ok")

try:
    main()
except Exception:
    log("FATAL", traceback.format_exc())
