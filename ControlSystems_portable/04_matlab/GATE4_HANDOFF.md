# Gate 4 handoff (3-DOF, z0 = 26 mm)
Magnet 47.12 g (20 mm dia x 20 mm), Jt 2.749e-6 kg m2, I0 1.293 A per coil. Gains in gains.h.
Bench checks (plan section 8): 1) coil R, L, current step, thermal rise, forced-air fan, thermal cutoff. 2) Force on a scale at z=26 mm: FEM gives 0.3575 N per A with all four coils (target within 10 percent raw; 0.4623 N needed to lift the magnet). 3) Hall map with and without the magnet. 4) Heave-only, then 3-DOF with guide.
Not validated: Hall sensor model, lateral/yaw, friction of the guide, derivative filtering of Hall data, observer.
Tilt gain margin is only 6.4 dB: lower the tilt gains first if the loop buzzes.
