MAGLEV DIGITAL TWIN — MATLAB PRE-FUSION GATE 1
Based on the provided Rev 3 workflow. Preliminary screening only, not a validated physics model.

INSTALL:
1) Copy run_gate1.m into <projectRoot>\04_matlab\scripts\
2) Confirm parameters.json is at <projectRoot>\01_config\parameters.json
3) Open run_gate1.m and edit configPath if needed. Your current root appears to be:
   C:\My Files\Control Systems
4) Run run_gate1 in MATLAB. Outputs are written to 04_matlab\reports\.

ASSUMPTIONS:
- q=[x;y;z;thetaX;thetaY], SI units, angles radians.
- Coil order +X,+Y,-X,-Y; centres assumed z=0.
- Permanent magnet moment +Z; coil moment per positive amp assumed -Z, as in your existing script.
- Force is dipole-dipole; torque is m cross B. This is only a screening approximation.
- Current-loop and sensor-filter time constants are explicit assumptions in the script.
- Ideal-pose observability is only an upper bound, NOT proof that the Hall sensors can observe the state.
- If model signs, physical polarity, sensor layout or current-driver dynamics are unknown, Gate 1 is NOT passed.
- Maxwell 3D is needed to validate the force/torque map later.
