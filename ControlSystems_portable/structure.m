projectRoot = fileparts(mfilename('C:\Users\neel\Desktop\ControlSystems_portable'));

folders = {
    '01_config'
    '02_cad'
    '02_cad\parts'
    '03_maxwell'
    '03_maxwell\raw'
    '04_matlab'
    '04_matlab\scripts'
    '04_matlab\models'
    '04_matlab\reports'
    '05_simulink'
    '05_simulink\results'
    '06_multibody'
    '06_multibody\videos'
    '07_firmware'
    '08_hardware'
    '08_hardware\bench_logs'
    '08_hardware\telemetry'
    '08_hardware\calibration'
};

if ~exist(projectRoot, 'dir')
    mkdir(projectRoot);
end

for k = 1:numel(folders)
    folderPath = fullfile(projectRoot, folders{k});
    if ~exist(folderPath, 'dir')
        mkdir(folderPath);
    end
end

cd(projectRoot);
disp(pwd);
