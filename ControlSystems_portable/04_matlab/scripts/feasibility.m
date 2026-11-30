
%% MagLev Digital Twin - Preliminary Feasibility
% Dipole approximation only.
% All input values are preliminary assumptions.
% Not a validated electromagnetic or hardware model.

clear; clc; close all;

%% 1. Load configuration
projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
configFile = fullfile(projectRoot, ...
    '01_config', 'parameters.json');

assert(isfile(configFile), ...
    'Missing 01_config/parameters.json');

P = jsondecode(fileread(configFile));

mu0 = P.physics.mu0_H_m;
g = P.physics.gravity_m_s2;

a = P.geometry.array_radius_m;
z0 = P.geometry.nominal_height_m;
Rm = P.geometry.magnet_radius_m;
hm = P.geometry.magnet_height_m;
Rc = P.geometry.coil_effective_radius_m;

Br = P.magnet.remanence_T;
rho = P.magnet.density_kg_m3;
N = P.coils.turns_per_coil;
Imax = P.coils.screening_current_limit_A;

%% 2. Calculate magnet mass and magnetic moments
Vmag = pi * Rm^2 * hm;
M = rho * Vmag;
weight = M * g;

% Uniformly magnetized permanent magnet approximation
mMag = Br * Vmag / mu0;

% Effective coil dipole moment per ampere
mCoilPerAmp = N * pi * Rc^2;

fprintf('\nMAGNET\n');
fprintf('Volume       : %.6e m^3\n', Vmag);
fprintf('Estimated mass: %.6f kg\n', M);
fprintf('Weight       : %.6f N\n', weight);
fprintf('Magnet moment: %.6f A*m^2\n', mMag);
fprintf('Coil moment/A: %.6f A*m^2/A\n' , mCoilPerAmp);

%% 3. Define four coil centres
% Coil order: +X, +Y, -X, -Y.
coilPos = [
     a,  0, 0
     0,  a, 0
    -a,  0, 0
     0, -a, 0
];

%% 4. Solve for the equal-current vertical equilibrium
% Each coil moment is assumed to point along -Z
% for positive current. Confirm the physical sign in Maxwell.

forceAtLimit = totalForce( ...
    [0; 0; z0], Imax, coilPos, ...
    mMag, mCoilPerAmp, mu0);

fprintf('\nEQUILIBRIUM SCREEN\n');
fprintf('Fz at screening current limit: %.6f N\n', ...
    forceAtLimit(3));

if forceAtLimit(3) < weight
    fprintf(['FAIL: insufficient upward force at the ', ...
        'assumed current limit.\n']);
    fprintf(['Change the preliminary design or model, ', ...
        'then repeat the analysis.\n']);

    Ieq = NaN;
    return;
end

forceResidual = @(I) totalForce( ...
    [0; 0; z0], I, coilPos, ...
    mMag, mCoilPerAmp, mu0);
    
verticalResidual = @(I) verticalForce( ...
    I, z0, coilPos, mMag, mCoilPerAmp, mu0) - weight;

Ieq = fzero(verticalResidual, [0, Imax]);

Feq = totalForce([0; 0; z0], Ieq, ...
    coilPos, mMag, mCoilPerAmp, mu0);

fprintf('Equal coil current: %.6f A\n', Ieq);
fprintf('Current utilisation: %.2f %%\n', ...
    100 * Ieq / Imax);
fprintf('Force residual Z   : %.6e N\n', ...
    Feq(3) - weight);

if Ieq <= 0.5 * Imax
    fprintf('PASS: equilibrium uses at most 50%% of the limit.\n');
else
    fprintf(['CAUTION: equilibrium exceeds 50%% of the ', ...
        'screening current limit.\n']);
end

%% 5. Evaluate the local translational force Jacobian
% q = [x; y; z], with the currents fixed at equilibrium.
% This is a local stiffness-related derivative, not yet
% the complete dynamic state-space model.

q0 = [0; 0; z0];
dq = 1e-5; % 0.01 mm perturbation

Kq = zeros(3,3);

for j = 1:3
    e = zeros(3,1);
    e(j) = dq;

    Fplus = totalForce(q0 + e, Ieq, ...
        coilPos, mMag, mCoilPerAmp, mu0);

    Fminus = totalForce(q0 - e, Ieq, ...
        coilPos, mMag, mCoilPerAmp, mu0);

    Kq(:,j) = (Fplus - Fminus) / (2*dq);
end

fprintf('\nLOCAL FORCE JACOBIAN dF/dq (N/m)\n');
disp(Kq);

%% 6. Build the 6-state translation-only linear model
% State = [x y z vx vy vz]'.
% The model omits rotation, current dynamics, sensor dynamics,
% delays and the controller.

A = [zeros(3), eye(3);
     Kq / M,   zeros(3)];

poles = eig(A);

fprintf('TRANSLATIONAL OPEN-LOOP EIGENVALUES\n');
disp(poles);

if any(real(poles) > 1e-6)
    fprintf(['CAUTION: unstable translational mode(s) ', ...
        'appear in this local model.\n']);
else
    fprintf(['No positive-real-part translational pole ', ...
        'detected in this local approximation.\n']);
end

%% 7. Save preliminary results
results.mass_kg = M;
results.weight_N = weight;
results.magnet_moment_Am2 = mMag;
results.coil_moment_per_A = mCoilPerAmp;
results.equilibrium_current_A = Ieq;
results.current_limit_A = Imax;
results.force_at_limit_N = forceAtLimit;
results.force_jacobian_N_per_m = Kq;
results.translation_poles = poles;
results.status = 'preliminary_dipole_model';

outFile = fullfile(projectRoot, ...
    '04_matlab', 'reports', ...
    'feasibility_results.mat');

save(outFile, 'results', 'P');
fprintf('\nSaved results to:\n%s\n', outFile);

%% Local function: sum the dipole-dipole forces
function Ftotal = totalForce(q, currents, ...
    coilPos, mMag, mCoilPerAmp, mu0)

    Ftotal = zeros(3,1);
    mPermanent = [0; 0; mMag];

    for k = 1:4
        % Vector from coil centre to magnet centre
        r = q(:) - coilPos(k,:).';

        distance = norm(r);
        if distance < 1e-9
            error('Magnet and coil dipoles overlap.');
        end

        rhat = r / distance;

        % Coil moment points along -Z by convention
        mCoil = [0; 0; ...
            -mCoilPerAmp * currents];

        % Dipole-dipole force on the permanent magnet
        bracket = ...
            mCoil * dot(mPermanent, rhat) + ...
            mPermanent * dot(mCoil, rhat) + ...
            dot(mCoil, mPermanent) * rhat - ...
            5 * rhat * dot(mCoil, rhat) * ...
            dot(mPermanent, rhat);

        Fk = 3 * mu0 / ...
            (4*pi*distance^4) * bracket;

        Ftotal = Ftotal + Fk;
    end
end

function Fz = verticalForce(I, z0, coilPos, ...
    mMag, mCoilPerAmp, mu0)

    F = totalForce([0; 0; z0], I, ...
        coilPos, mMag, mCoilPerAmp, mu0);

    Fz = F(3);
end
