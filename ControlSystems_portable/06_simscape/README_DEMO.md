MagLev live demo (maglev_demo.slx, Simscape Multibody)

Run:  addpath('C:\My Files\Control Systems\06_simscape'); demo_panel
Press START. Mechanics Explorer shows the CAD model; four scopes show height, tilt, coil currents and Hall readings.
Panel: push tilt about X or Y, tap down, payload +10%, push strength, Hall noise, height reference, controller (LQR+Kalman or PID), start from an offset.
The run is about 0.5x real time on the test machine (variable-step Multibody solver plus 4 scopes).
Model: 3-DOF bearing joint (z, rx, ry) on the CAD parts; x, y and yaw are locked. Linearised magnetic wrench near z0 = 26 mm.
Loop: dipole Hall model (noise 0.1 mT, 12-bit ADC) -> nonlinear pose inversion -> Kalman filter with disturbance state -> controller -> 1 ms current lag and one-sample delay -> coil currents.
Needs: Simulink, Simscape Multibody, Control System Toolbox (idare was used at design time only). Files in 05_simulink must stay on the path (the model adds it on load).
Assumed, not measured: Hall noise and range, sensor placement, coil resistance and thermal limits, magnetic wrench from 9 Maxwell poses.
