fprintf('\n===== MAGLEV FEASIBILITY REPORT =====\n');

fprintf('Estimated magnet mass: %.6f kg\n', ...
    results.mass_kg);

fprintf('Magnet weight: %.6f N\n', ...
    results.weight_N);

fprintf('Upward force at current limit: %.6f N\n', ...
    results.force_at_limit_N(3));

fprintf('Equilibrium current: %.6f A\n', ...
    results.equilibrium_current_A);

fprintf('Screening current limit: %.6f A\n', ...
    results.current_limit_A);

fprintf('\nForce Jacobian dF/dq (N/m):\n');
disp(results.force_jacobian_N_per_m);

fprintf('Translation-only eigenvalues (1/s):\n');
disp(results.translation_poles);

fprintf('Model status: %s\n', results.status);