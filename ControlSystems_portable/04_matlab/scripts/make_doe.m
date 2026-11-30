%% MAKE_DOE  Latin-hypercube pose sweep for Maxwell (coil 1 active, 1 A).
cfgPath = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))),'01_config','parameters_final.json');
outPath = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))),'03_maxwell','doe_poses.csv');
P = jsondecode(fileread(cfgPath));
z0 = 1e3*P.geometry.nominal_height_m;
n = 400;
lo = [-6 -6 z0-8 -6 -6];
hi = [ 6  6 z0+8  6  6];
rng(1);
u = zeros(n,5);
for j = 1:5
    u(:,j) = ((randperm(n)' - rand(n,1))/n);
end
poses = lo + u.*(hi - lo);
ref = [0 0 z0 0 0; 0 0 z0-8 0 0; 6 6 z0 0 0];
poses = [ref; poses];
m = size(poses,1);
T = array2table([(1:m)', poses, ones(m,1)], 'VariableNames', ...
    {'case_id','x_mm','y_mm','z_mm','rx_deg','ry_deg','active_coil'});
if ~isfolder(fileparts(outPath)), mkdir(fileparts(outPath)); end
writetable(T, outPath);
fprintf('Wrote %d poses to %s\n', m, outPath);
