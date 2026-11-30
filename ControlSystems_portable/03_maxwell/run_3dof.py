
import os,time,csv,json,traceback
import numpy as np
from ansys.aedt.core import Maxwell3d
B=r"C:\My Files\Control Systems\03_maxwell"
def log(*a):
    open(B+r"\3dof_run.log","a").write(time.strftime("%H:%M:%S ")+" ".join(map(str,a))+"\n")
poses=[(z,0,0) for z in (18,22,26,30,34)]+[(26,4,0),(26,-4,0),(26,0,4),(26,0,-4),
 (22,3,3),(30,-3,3),(22,-3,-3),(30,3,-3),(26,4,4),(18,0,4)]
m=Maxwell3d(project="gate3_maxwell",design="Maxwell3DDesign1",new_desktop=False)
s=m.setups[0]; s.props["MaximumPasses"]=6; s.props["MinimumPasses"]=2; s.props["PercentError"]=0.5; s.update()
def rd(e):
    sd=m.post.get_solution_data(expressions=e,setup_sweep_name="Setup1 : LastAdaptive")
    return float(sd.get_expression_data(e)[1][0])
rows=[]
for k,(z,rx,ry) in enumerate(poses,1):
    try:
        m["px"]="0mm"; m["py"]="0mm"; m["pz"]=f"{z}mm"; m["rx"]=f"{rx}deg"; m["ry"]=f"{ry}deg"
        for c in (1,2,3,4): m[f"I{c}"]="1A" if c==1 else "0A"
        t0=time.time(); ok=m.analyze_setup("Setup1")
        if not ok: raise RuntimeError("solve failed")
        d=dict(case=k,z_mm=z,rx_deg=rx,ry_deg=ry)
        for e,n in [("ForceMagnet.Force_x","Fx_N"),("ForceMagnet.Force_y","Fy_N"),("ForceMagnet.Force_z","Fz_N"),("TorqueX.Torque","Tx_Nm"),("TorqueY.Torque","Ty_Nm")]:
            d[n]=rd(e)
        d["sec"]=round(time.time()-t0,1); rows.append(d); log("ok",d)
        try: m.cleanup_solution(variations="All",entire_solution=True,field=True,mesh=True)
        except Exception: pass
    except Exception:
        log("FAIL",k,traceback.format_exc()[-300:])
with open(B+r"\wrench_3dof.csv","w",newline="") as f:
    w=csv.DictWriter(f,fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
# quadratic fit per output, inputs (z-26 in m, rx, ry in rad)
X=np.array([[(r["z_mm"]-26)/1000,np.radians(r["rx_deg"]),np.radians(r["ry_deg"])] for r in rows])
def feats(X): 
    z,a,b=X.T; return np.c_[np.ones(len(X)),z,a,b,z*z,a*a,b*b,z*a,z*b,a*b]
fit={"terms":["1","z","rx","ry","z2","rx2","ry2","z*rx","z*ry","rx*ry"],"z0_mm":26}
for n in ("Fz_N","Tx_Nm","Ty_Nm","Fx_N","Fy_N"):
    y=np.array([r[n] for r in rows]); c=np.linalg.lstsq(feats(X),y,rcond=None)[0]
    fit[n+"_coil1_per_A"]=c.tolist(); fit[n+"_rmse"]=float(np.sqrt(np.mean((feats(X)@c-y)**2)))
M=np.pi*0.01**2*0.01*7500
fit["assumed_mass_kg"]=M; fit["I0_A_all_coils_equal"]=M*9.81/(4*fit["Fz_N_coil1_per_A"][0])
fit["kz_N_per_m_at_I0"]=4*fit["Fz_N_coil1_per_A"][1]*fit["I0_A_all_coils_equal"]
json.dump(fit,open(B+r"\fit_3dof.json","w"),indent=1)
open(B+r"\DONE_3dof.flag","w").write("ok"); log("DONE")
