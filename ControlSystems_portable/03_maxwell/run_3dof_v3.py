
import os,time,csv,json,traceback
import numpy as np
from ansys.aedt.core import Maxwell3d
B=r"C:\My Files\Control Systems\03_maxwell"
def log(*a): open(B+r"\3dof_v2.log","a").write(time.strftime("%H:%M:%S ")+" ".join(map(str,a))+"\n")
# (tag,z,rx,ry,[I1..I4])
P=[("h%d"%z,z,0,0,[1,1,1,1]) for z in (18,22,26,30,34)]+[
 ("tilt_rx",26,3,0,[1,1,1,1]),("tilt_ry",26,0,3,[1,1,1,1]),
 ("diff_x",26,0,0,[1,0,-1,0]),("diff_y",26,0,0,[0,1,0,-1])]
m=Maxwell3d(project="gate3_maxwell",design="Maxwell3DDesign1",new_desktop=False)
s=m.setups[0]; s.props["MaximumPasses"]=8; s.props["MinimumPasses"]=3; s.props["PercentError"]=0.1; s.update()
def rd(e):
    sd=m.post.get_solution_data(expressions=e,setup_sweep_name="Setup1 : LastAdaptive")
    return float(sd.get_expression_data(e)[1][0])
R={}
for _l in open(B+r"\3dof_v2.log").read().splitlines():
    if " ok " in _l[:14]:
        _d=eval(_l[_l.index("{"):]); R[_d["tag"]]=_d
for tag,z,rx,ry,I in P:
    if tag in R: continue
    try:
        m["px"]="0mm"; m["py"]="0mm"; m["pz"]=f"{z}mm"; m["rx"]=f"{rx}deg"; m["ry"]=f"{ry}deg"
        for c in range(4): m[f"I{c+1}"]=f"{I[c]}A"
        t0=time.time()
        if not m.analyze_setup("Setup1"): raise RuntimeError("solve failed")
        d=dict(tag=tag,z_mm=z,rx_deg=rx,ry_deg=ry,I=str(I))
        for e,n in [("ForceMagnet.Force_x","Fx"),("ForceMagnet.Force_y","Fy"),("ForceMagnet.Force_z","Fz"),("TorqueX.Torque","Tx"),("TorqueY.Torque","Ty")]: d[n]=rd(e)
        d["sec"]=round(time.time()-t0,1); R[tag]=d; log("ok",d)
        pass
    except Exception: log("FAIL",tag,traceback.format_exc()[-300:])
with open(B+r"\wrench_3dof_v2.csv","w",newline="") as f:
    w=csv.DictWriter(f,fieldnames=list(next(iter(R.values())).keys())); w.writeheader(); w.writerows(R.values())
h=[R[k] for k in R if k.startswith("h")]
z=np.array([r["z_mm"] for r in h])/1000; Fz=np.array([r["Fz"] for r in h])
c=np.polyfit(z,Fz,2); z0=0.026
M=np.pi*0.01**2*0.01*7500; Jt=M*(3*0.01**2+0.01**2)/12; g=9.81
F0=np.polyval(c,z0); I0=M*g/F0; dF=np.polyval(np.polyder(c),z0)
out={"note":"Fz_per_A is for all 4 coils at 1A; torque/force linear in current","M_kg":M,"Jt_kgm2":Jt,"z0_m":z0,
 "Fz_poly_per_A_coeffs_z_m":c.tolist(),"Fz_fit_rmse_N":float(np.sqrt(np.mean((np.polyval(c,z)-Fz)**2))),
 "I0_A":float(I0),"ki_z_N_per_A":float(F0),"kz_N_per_m":float(I0*dF)}
b=R.get("h26")
if b and "tilt_rx" in R: out["ktheta_x_Nm_per_rad_at_I0"]=float(I0*(R["tilt_rx"]["Tx"]-b["Tx"])/np.radians(3))
if b and "tilt_ry" in R: out["ktheta_y_Nm_per_rad_at_I0"]=float(I0*(R["tilt_ry"]["Ty"]-b["Ty"])/np.radians(3))
if "diff_x" in R: out["kt_y_Nm_per_A_from_coils13"]=R["diff_x"]["Ty"]
if "diff_y" in R: out["kt_x_Nm_per_A_from_coils24"]=R["diff_y"]["Tx"]
out["sanity_lateral_Fx_Fy_at_nominal_N"]=[b["Fx"],b["Fy"]] if b else None
json.dump(out,open(B+r"\fit_3dof_v2.json","w"),indent=1)
open(B+r"\DONE_3dof_v2.flag","w").write("ok"); log("DONE")
