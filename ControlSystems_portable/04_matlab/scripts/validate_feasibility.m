
%% Validate preliminary MagLev feasibility results
clear; clc;

projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
resultsFile = fullfile(projectRoot, ...
    '04_matlab', 'reports', 'feasibility_results.mat');

assert(isfile(resultsFile), ...
    'Results file not found. Check projectRoot.');

S = load(resultsFile, 'results');
R = S.results;

% Basic physical consistency
g = 9.81;
weightCheck = R.mass_kg * g;

% Preliminary model assumes force is proportional to coil current.
% This checks consistency with the same model, not real hardware.
Fz_limit = R.force_at_limit_N(3);
I_eq = R.equilibrium_current_A;
I_limit = R.current_limit_A;

Fz_equilibrium_check = Fz_limit * I_eq / I_limit;
forceResidual = Fz_equilibrium_check - weightCheck;

fprintf('\n=== FEASIBILITY CONSISTENCY CHECK ===\n');
fprintf('Stored weight:              %.6f N\n', R.weight_N);
fprintf('Mass times gravity:         %.6f N\n', weightCheck);
fprintf('Force at current limit:     %.6f N\n', Fz_limit);
fprintf('Equilibrium current:        %.6f A\n', I_eq);
fprintf('Force at equilibrium*      %.6f N\n', ...
    Fz_equilibrium_check);
fprintf('Force residual*             %.6e N\n', forceResidual);
fprintf('Current headroom:           %.2f %%\n', ...
    100*(I_limit-I_eq)/I_limit);

fprintf('\nForce Jacobian (N/m):\n');
disp(R.force_jacobian_N_per_m);

fprintf('Translation-only eigenvalues (1/s):\n');
disp(R.translation_poles);

fprintf('\nModel status: %s\n', R.status);
fprintf('*Equilibrium force is inferred by current scaling.\n');
fprintf(' It is not an independent electromagnetic validation.\n');
