
%% Inspect the current MagLev model inputs and script
projectRoot = fileparts(fileparts(mfilename('fullpath')));

fprintf('\n===== PARAMETERS.JSON =====\n');
configFile = fullfile(projectRoot, '01_config', 'parameters.json');

if isfile(configFile)
    P_check = jsondecode(fileread(configFile));
    disp(P_check);
else
    fprintf('Not found: %s\n', configFile);
end

fprintf('\n===== FEASIBILITY SCRIPT =====\n');
feasibilityFile = fullfile(projectRoot, ...
    '04_matlab', 'scripts', 'feasibility.m');

if isfile(feasibilityFile)
    type(feasibilityFile);
else
    fprintf('Not found at expected path: %s\n', feasibilityFile);
    fprintf('Locate feasibility.m with:\n');
    dir(fullfile(projectRoot, '**', 'feasibility.m'));
end

fprintf('\n===== MODEL FILES =====\n');
dir(fullfile(projectRoot, '**', '*dipole*'));
