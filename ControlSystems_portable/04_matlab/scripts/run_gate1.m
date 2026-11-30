%% RUN_GATE1_PREFUSION_FINAL
% MagLev: corrected analytical pre-Fusion screening and candidate geometry search.
%
% PURPOSE
%   1) Check the intended restoring vertical / unstable lateral stiffness signs.
%   2) Check equilibrium force/current, scaled controllability, ideal-pose
%      observability, timing screen, and discrete LQR stability.
%   3) Run small-offset nonlinear recovery with a first-order coil-current lag,
%      a one-controller-sample command delay, a simple sensor/state filter,
%      non-negative current saturation, and a 30% peak-current reserve.
%   4) Write a separate candidate JSON for Fusion concept CAD if the analytical
%      screen passes. The input parameters.json is never overwritten.
%
% IMPORTANT LIMITATIONS
%   - The plant is a point-dipole approximation, not a finite-coil Maxwell model.
%   - The recovery controller uses filtered ideal position/angle AND velocity;
%     this is NOT Hall-sensor/observer validation.
%   - tauI and tauF below are assumed screening values, not measured hardware data.
%   - A pass permits a Fusion 360 CAD CONCEPT. It does not freeze geometry or
%     validate hardware. Re-run after coil dimensions/source-centre offset are known.
%
% Expected toolbox: Control System Toolbox (ctrb, obsv, ss, c2d, dlqr).

clear; clc; close all;

%% 1. Locate parameters.json and output folder
scriptFullPath = mfilename('fullpath');
if ~isempty(scriptFullPath)
    scriptDir = fileparts(scriptFullPath);
    projectRootGuess = fileparts(scriptDir); % script is expected in 04_matlab
    configGuess = fullfile(projectRootGuess, '01_config', 'parameters.json');
else
    configGuess = '';
end

if ~isempty(configGuess) && isfile(configGuess)
    configPath = configGuess;
else
    configPath = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))),'01_config','parameters.json');
end
assert(isfile(configPath), 'Could not find parameters.json. Put this script in 04_matlab or edit configPath.');

P = jsondecode(fileread(configPath));
requiredSections = {'physics','geometry','magnet','coils','control'};
for k = 1:numel(requiredSections)
    assert(isfield(P, requiredSections{k}), 'Missing JSON section: %s', requiredSections{k});
end

projectRoot = fileparts(fileparts(configPath));
outDir = fullfile(projectRoot, '04_matlab', 'reports');
if ~isfolder(outDir), mkdir(outDir); end

%% 2. Read and validate parameters
mu0 = P.physics.mu0_H_m;
g = P.physics.gravity_m_s2;
a = P.geometry.array_radius_m;
zInput = P.geometry.nominal_height_m;
Rm = P.geometry.magnet_radius_m;
hm = P.geometry.magnet_height_m;
Rc = P.geometry.coil_effective_radius_m;
Br = P.magnet.remanence_T;
rho = P.magnet.density_kg_m3;
Nturns = P.coils.turns_per_coil;
Imax = P.coils.screening_current_limit_A;
Ts = P.control.sample_time_s;

% The present parameters.json does not contain this geometric offset. A value
% of zero means the point-dipole sources are assumed to lie in the coil-top plane.
% Replace it after the coil winding height and magnetic centre are defined in CAD.
if isfield(P.geometry, 'coil_effective_center_below_top_m')
    sourceOffset = P.geometry.coil_effective_center_below_top_m;
else
    sourceOffset = 0.0;
    warning(['geometry.coil_effective_center_below_top_m is absent. Using 0 m: ', ...
        'the point-dipole centres are provisionally placed in the coil-top plane.']);
end

numericInputs = [mu0,g,a,zInput,Rm,hm,Rc,Br,rho,Nturns,Imax,Ts];
assert(all(isfinite(numericInputs)) && all(numericInputs > 0), ...
    'Required physical parameters must be finite and positive.');
assert(isfinite(sourceOffset) && sourceOffset >= 0, ...
    'coil_effective_center_below_top_m must be finite and non-negative.');

% Screening-only actuator/sensor assumptions. Replace with measured values later.
tauI = 1.0e-3;  % assumed first-order coil/current-driver time constant [s]
tauF = 1.0e-4;  % assumed sampled state/sensor filter time constant [s]
Td = 1.5*Ts + tauI + tauF;
currentReserveFactor = 1.30;  % peak requested current must be <= Imax / 1.30

Vmag = pi*Rm^2*hm;
M = rho*Vmag;
weight = M*g;
magnetMoment = Br*Vmag/mu0;
coilMomentPerAmp = Nturns*pi*Rc^2;
Jt = M*(3*Rm^2 + hm^2)/12; % solid cylinder, symmetry axis along z
Mq = diag([M M M Jt Jt]);

fprintf('\n=== MAGLEV PRE-FUSION ANALYTICAL SCREEN ===\n');
fprintf('Input config: %s\n', configPath);
fprintf('Model: four point-dipole coils; source centres are %.3f mm below coil-top plane\n', 1e3*sourceOffset);
fprintf('Magnet mass %.8g kg | weight %.8g N | transverse inertia %.8g kg*m^2\n', M, weight, Jt);
fprintf('Magnet moment %.7g A*m^2 | coil moment/A %.7g A*m^2/A\n', magnetMoment, coilMomentPerAmp);
fprintf('Input nominal height %.3f mm | array radius %.3f mm\n', 1e3*zInput, 1e3*a);
fprintf('Ts %.7g s | assumed tauI %.7g s | assumed tauF %.7g s | screening Td %.7g s\n', Ts, tauI, tauF, Td);
fprintf('Current limit %.4g A | reserve factor %.2f (peak demand <= %.4g A)\n', Imax, currentReserveFactor, Imax/currentReserveFactor);

%% 3. Candidate-height search
% For the current four-coil point-dipole layout, z/a=1.5 is on the wrong
% vertical-stiffness branch. These are search seeds, not a universal design law.
% Heights are measured from the coil-top plane; point sources are offset down by
% sourceOffset. The finite-coil Maxwell solution must later replace this model.
zCandidates = [zInput, ...
    max(zInput, 1.75*a - sourceOffset), ...
    max(zInput, 1.85*a - sourceOffset), ...
    max(zInput, 2.00*a - sourceOffset), ...
    zInput + 0.005, zInput + 0.010];
zCandidates = unique(sort(zCandidates));

% Coil ordering: +x, +y, -x, -y. Three effective channels are vertical,
% x differential, and y differential; the fourth combination is redundant.
Talloc = [1 1 0; 1 0 1; 1 -1 0; 1 0 -1];

% State scales: x,y,z in 1 mm units; angles in 1 degree units; velocity scales
% are 0.1 m/s and 1 rad/s. These make the controllability/LQR screening better scaled.
stateScaleValues = [1e-3; 1e-3; 1e-3; deg2rad(1); deg2rad(1); 0.1; 0.1; 0.1; 1; 1];
Sx = diag(stateScaleValues);
uScale = 0.25*Imax;

% Output columns for each geometry candidate.
candidateRows = zeros(0,19);
selectedFound = false;
selectedZ = NaN;
selectedI0 = NaN;
selectedRweight = NaN;
selectedK = [];
selectedKq = [];
selectedKi = [];
selectedA = [];
selectedB3 = [];
selectedPoles = [];
selectedPmax = NaN;
selectedPmaxTd = NaN;
selectedRankCo = NaN;
selectedRankOb = NaN;
selectedSymmetryError = NaN;
selectedTraceError = NaN;
selectedFmax = NaN;
selectedEqResidual = NaN;
selectedRecovery = struct([]);
selectedClosedLoopPoles = [];
selectedP = P;

Rweights = [1 2 5 10 20 50 100];
steps = [1e-5; 1e-5; 1e-5; 1e-4; 1e-4];
stiffnessTolerance = 1e-3; % N/m or equivalent generalized derivative screening tolerance

for c = 1:numel(zCandidates)
    zCand = zCandidates(c);
    q0 = [0; 0; zCand; 0; 0];
    FmaxWrench = wrenchDipole(q0, Imax*ones(4,1), P, sourceOffset);
    FmaxZ = FmaxWrench(3);

    % Candidate defaults ensure invalid-capacity rows can still be logged.
    I0 = NaN; Kq = NaN(6,5); Ki = NaN(6,4); A = NaN(10); B3 = NaN(10,3);
    poles = NaN(10,1); pmax = NaN; pmaxTd = NaN;
    rankCo = 0; rankObIdeal = 0; symmetryError = Inf; traceError = Inf;
    signsPass = false; forcePass = false; currentPass = false;
    equilibriumResidual = NaN; equilibriumResidualPass = false;
    controllabilityPass = false; idealObservabilityPass = false; delayPass = false;
    stiffnessSymmetryPass = false; tracePass = false; baseLinearPass = false;
    anyLqrStable = false; recoveryPass = false; rUsed = NaN; peakRequested = NaN;
    rec = struct([]); K = []; zcl = [];

    if isfinite(FmaxZ) && FmaxZ > weight
        % Wrench is linear in coil current in this dipole model, so this is the
        % exact equal-current equilibrium for the model (no nonlinear root solve needed).
        I0 = Imax*weight/FmaxZ;
        i0 = I0*ones(4,1);
        W0 = wrenchDipole(q0, i0, P, sourceOffset);
        equilibriumResidual = norm(W0(1:5) - [0;0;weight;0;0]);
        equilibriumResidualPass = equilibriumResidual <= 1e-3*weight;

        % Central-difference wrench derivatives.
        for j = 1:5
            e = zeros(5,1); e(j) = steps(j);
            Kq(:,j) = (wrenchDipole(q0+e,i0,P,sourceOffset) - ...
                       wrenchDipole(q0-e,i0,P,sourceOffset))/(2*steps(j));
        end
        for j = 1:4
            e = zeros(4,1); e(j) = 1e-4;
            Ki(:,j) = (wrenchDipole(q0,i0+e,P,sourceOffset) - ...
                       wrenchDipole(q0,i0-e,P,sourceOffset))/(2e-4);
        end

        A = [zeros(5), eye(5); Mq\Kq(1:5,:), zeros(5)];
        B4 = [zeros(5,4); Mq\Ki(1:5,:)];
        B3 = B4*Talloc;
        As = Sx\A*Sx;
        Bs = (Sx\B3)*uScale;

        Ctrb = ctrb(As,Bs);
        sCo = svd(Ctrb);
        tolCo = max(size(Ctrb))*eps(max(sCo));
        rankCo = sum(sCo > tolCo);

        CsIdeal = [eye(5), zeros(5,5)]*Sx;
        Oideal = obsv(As,CsIdeal);
        sOb = svd(Oideal);
        tolOb = max(size(Oideal))*eps(max(sOb));
        rankObIdeal = sum(sOb > tolOb);

        poles = eig(A);
        pmax = max(real(poles));
        if pmax <= 0
            pmax = max(abs(poles));
        end
        pmaxTd = pmax*Td;

        Kgen = Kq(1:5,:);
        symmetryError = norm(Kgen-Kgen.','fro')/max(norm(Kgen,'fro'),eps);
        translationalDiag = diag(Kq(1:3,1:3));
        traceError = abs(sum(translationalDiag))/max(max(abs(translationalDiag)),eps);

        % Intended repulsive levitator signature: vertical restoring (Kzz<0),
        % lateral destabilizing (Kxx,Kyy>0). Do not force signs artificially.
        signsPass = Kq(1,1) > stiffnessTolerance && ...
                    Kq(2,2) > stiffnessTolerance && ...
                    Kq(3,3) < -stiffnessTolerance;
        forcePass = FmaxZ >= 2*weight; % equivalent to I0 <= 0.5*Imax
        currentPass = I0 <= 0.5*Imax;
        controllabilityPass = rankCo == 10;
        idealObservabilityPass = rankObIdeal == 10;
        delayPass = pmaxTd <= 0.15;
        stiffnessSymmetryPass = symmetryError <= 0.05;
        tracePass = traceError <= 0.05;
        baseLinearPass = signsPass && forcePass && currentPass && ...
            controllabilityPass && idealObservabilityPass && delayPass && ...
            stiffnessSymmetryPass && tracePass && equilibriumResidualPass;

        % Try progressively more conservative normalized LQR input penalties.
        % The first R weight that passes all offset cases and the explicit 30%
        % current reserve is selected. Sensor/observer performance is NOT assessed.
        if baseLinearPass
            sysd = c2d(ss(As,Bs,eye(10),zeros(10,3)), Ts, 'zoh');
            for rw = Rweights
                Q = eye(10);
                R = rw*eye(3);
                try
                    [Ktry,~,zclTry] = dlqr(sysd.A,sysd.B,Q,R);
                    lqrStableTry = all(abs(zclTry) < 1);
                catch
                    lqrStableTry = false;
                    Ktry = [];
                    zclTry = [];
                end
                if ~lqrStableTry
                    continue;
                end
                anyLqrStable = true;
                recTry = simulateOffsets(P, sourceOffset, q0, I0, Imax, M, Jt, g, ...
                    Ktry, Talloc, Sx, uScale, Ts, tauI, tauF, stateScaleValues);
                reqThis = max([recTry.peak_requested_current_A]);
                recThisPass = all([recTry.settled]) && reqThis <= Imax/currentReserveFactor;
                rUsed = rw;
                peakRequested = reqThis;
                rec = recTry;
                K = Ktry;
                zcl = zclTry;
                if recThisPass
                    recoveryPass = true;
                    break;
                end
            end
        end
    end

    linearPass = baseLinearPass && anyLqrStable;
    screenPass = linearPass && recoveryPass;

    candidateRows(end+1,:) = [zCand, FmaxZ, I0, Kq(1,1), Kq(2,2), Kq(3,3), ...
        pmax, pmaxTd, rankCo, rankObIdeal, symmetryError, traceError, ...
        equilibriumResidual, double(equilibriumResidualPass), double(linearPass), ...
        rUsed, peakRequested, double(recoveryPass), double(screenPass)]; %#ok<AGROW>

    fprintf('\nCandidate z0 = %.3f mm\n', 1e3*zCand);
    fprintf('  Fz at Imax %.6g N | I0 %.6g A | Kxx %.6g | Kyy %.6g | Kzz %.6g N/m\n', ...
        FmaxZ, I0, Kq(1,1), Kq(2,2), Kq(3,3));
    fprintf('  equilibrium residual %.4g N (pass: %s)\n', equilibriumResidual, yesno(equilibriumResidualPass));
    fprintf('  pmax*Td %.6g | controllability %d/10 | ideal observability %d/10\n', ...
        pmaxTd, rankCo, rankObIdeal);
    fprintf('  intended stiffness signs: %s | linear screen: %s\n', yesno(signsPass), yesno(linearPass));
    if anyLqrStable
        fprintf('  selected/last LQR R factor %.4g | peak requested current %.6g A | recovery with margin: %s\n', ...
            rUsed, peakRequested, yesno(recoveryPass));
    end

    if screenPass
        selectedFound = true;
        selectedZ = zCand;
        selectedI0 = I0;
        selectedRweight = rUsed;
        selectedK = K;
        selectedKq = Kq;
        selectedKi = Ki;
        selectedA = A;
        selectedB3 = B3;
        selectedPoles = poles;
        selectedPmax = pmax;
        selectedPmaxTd = pmaxTd;
        selectedRankCo = rankCo;
        selectedRankOb = rankObIdeal;
        selectedSymmetryError = symmetryError;
        selectedTraceError = traceError;
        selectedFmax = FmaxZ;
        selectedEqResidual = equilibriumResidual;
        selectedRecovery = rec;
        selectedClosedLoopPoles = zcl;
        selectedP = P;
        break; % lowest-height candidate that passes all analytical checks
    end
end

%% 4. Save candidate table and outputs
candidateNames = {'nominal_height_m','Fz_at_Imax_N','equilibrium_current_A', ...
    'Kxx_N_per_m','Kyy_N_per_m','Kzz_N_per_m','pmax_1_per_s','pmax_Td', ...
    'controllability_rank','ideal_pose_observability_rank','wrench_jacobian_symmetry_error', ...
    'translational_trace_error','equilibrium_residual_N','equilibrium_residual_pass', ...
    'linear_screen_pass','lqr_R_factor','peak_requested_current_A', ...
    'nonlinear_recovery_pass','prefusion_screen_pass'};
candidateTable = array2table(candidateRows,'VariableNames',candidateNames);
writetable(candidateTable, fullfile(outDir,'prefusion_geometry_candidates.csv'));

if selectedFound
    recoveryTable = struct2table(selectedRecovery);
    writetable(recoveryTable, fullfile(outDir,'recovery_screen_with_lag_delay.csv'));

    % Save a SEPARATE candidate config; never overwrite the supplied parameters.json.
    Pcand = selectedP;
    Pcand.geometry.nominal_height_m = selectedZ;
    Pcand.geometry.coil_effective_center_below_top_m = sourceOffset;
    Pcand.status = 'preliminary_analytical_candidate_for_fusion_not_hardware_validated';
    candidateConfigPath = fullfile(outDir,'parameters_fusion_candidate.json');
    fid = fopen(candidateConfigPath,'w');
    assert(fid >= 0, 'Could not write candidate configuration: %s', candidateConfigPath);
    fprintf(fid,'%s\n',jsonencode(Pcand,'PrettyPrint',true));
    fclose(fid);

    % Compact text report for reproducibility.
    reportPath = fullfile(outDir,'GATE1_PREFUSION_REPORT.txt');
    fid = fopen(reportPath,'w');
    assert(fid >= 0, 'Could not write report: %s', reportPath);
    fprintf(fid,'MAGLEV PRE-FUSION ANALYTICAL SCREEN\n');
    fprintf(fid,'Input configuration: %s\n',configPath);
    fprintf(fid,'Status: ANALYTICAL SCREEN PASSED FOR CAD CONCEPT ONLY\n');
    fprintf(fid,'NOT hardware validated; do not freeze geometry before Maxwell comparison.\n');
    fprintf(fid,'Selected nominal height: %.9g m\n',selectedZ);
    fprintf(fid,'Array radius: %.9g m\n',a);
    fprintf(fid,'Source centre below coil-top plane: %.9g m (verify after CAD winding geometry is defined)\n',sourceOffset);
    fprintf(fid,'Magnet mass: %.9g kg; weight: %.9g N\n',M,weight);
    fprintf(fid,'Force at Imax: %.9g N; equilibrium current: %.9g A/coil\n',selectedFmax,selectedI0);
    fprintf(fid,'Kxx %.9g N/m; Kyy %.9g N/m; Kzz %.9g N/m\n',selectedKq(1,1),selectedKq(2,2),selectedKq(3,3));
    fprintf(fid,'pmax %.9g 1/s; pmax*Td %.9g\n',selectedPmax,selectedPmaxTd);
    fprintf(fid,'Controllability rank %d/10; ideal-pose observability rank %d/10\n',selectedRankCo,selectedRankOb);
    fprintf(fid,'Equilibrium residual %.9g N\n',selectedEqResidual);
    fprintf(fid,'Wrench-Jacobian symmetry relative error %.9g; translational trace relative error %.9g\n',selectedSymmetryError,selectedTraceError);
    fprintf(fid,'LQR R factor %.9g; max closed-loop pole magnitude %.9g\n',selectedRweight,max(abs(selectedClosedLoopPoles)));
    fprintf(fid,'Peak requested current %.9g A; reserve limit %.9g A\n',max([selectedRecovery.peak_requested_current_A]),Imax/currentReserveFactor);
    fprintf(fid,'Nonlinear cases settled: %d/%d\n',sum([selectedRecovery.settled]),numel(selectedRecovery));
    fprintf(fid,'Recovery includes assumed current lag, one-sample command delay, and a simple state filter.\n');
    fprintf(fid,'It uses ideal pose/rate feedback and does not validate Hall sensors, FEM force, or hardware.\n');
    fprintf(fid,'Candidate config: %s\n',candidateConfigPath);
    fclose(fid);

    save(fullfile(outDir,'gate1_prefusion_results.mat'), ...
        'P','Pcand','candidateTable','selectedZ','selectedI0','selectedRweight', ...
        'selectedK','selectedKq','selectedKi','selectedA','selectedB3', ...
        'selectedPoles','selectedPmax','selectedPmaxTd','selectedEqResidual','selectedRecovery', ...
        'selectedClosedLoopPoles','sourceOffset','tauI','tauF','Td');

    fprintf('\n=============================================================\n');
    fprintf('PREFUSION ANALYTICAL SCREEN PASSED FOR CAD CONCEPT.\n');
    fprintf('Selected candidate: array radius %.3f mm, nominal height %.3f mm\n', 1e3*a, 1e3*selectedZ);
    fprintf('Equilibrium current %.4f A/coil | Fz(Imax) %.4f N\n', selectedI0, selectedFmax);
    fprintf('Kxx %.4f, Kyy %.4f, Kzz %.4f N/m\n', selectedKq(1,1),selectedKq(2,2),selectedKq(3,3));
    fprintf('pmax*Td %.4f | LQR R factor %.4g | max closed-loop pole magnitude %.6f\n', ...
        selectedPmaxTd,selectedRweight,max(abs(selectedClosedLoopPoles)));
    fprintf('Peak requested current %.4f A (reserve limit %.4f A)\n', ...
        max([selectedRecovery.peak_requested_current_A]),Imax/currentReserveFactor);
    fprintf('Recovery cases settled: %d/%d\n',sum([selectedRecovery.settled]),numel(selectedRecovery));
    fprintf('Candidate config saved: %s\n',candidateConfigPath);
    fprintf('NEXT: use this height as a Fusion 360 CAD CONCEPT, define real coil winding height,\n');
    fprintf('update source-centre offset, then validate force/stiffness in Ansys Maxwell.\n');
    fprintf('Do NOT describe the model as hardware-validated or freeze CAD yet.\n');
    fprintf('Outputs saved in: %s\n',outDir);
    fprintf('=============================================================\n');
else
    reportPath = fullfile(outDir,'GATE1_PREFUSION_REPORT.txt');
    fid = fopen(reportPath,'w');
    if fid >= 0
        fprintf(fid,'MAGLEV PRE-FUSION ANALYTICAL SCREEN\n');
        fprintf(fid,'Status: NO CANDIDATE PASSED. Do not advance to dimension-frozen CAD.\n');
        fprintf(fid,'Input configuration: %s\n',configPath);
        fprintf(fid,'Review prefusion_geometry_candidates.csv for failed checks.\n');
        fclose(fid);
    end
    fprintf('\nNO CANDIDATE PASSED THE PREFUSION ANALYTICAL SCREEN.\n');
    fprintf('Review %s\n', fullfile(outDir,'prefusion_geometry_candidates.csv'));
    fprintf('Do not freeze CAD. Adjust physical geometry/controller assumptions and rerun.\n');
end

%% Local functions
function W = wrenchDipole(q, currents, P, sourceOffset)
% Six-component wrench on the permanent magnet from four point-dipole coils.
% q = [x;y;z;thetaX;thetaY]; global +Z is upward; positive current gives
% coil moment in -Z, while the permanent magnet moment is nominally +Z.
    mu0 = P.physics.mu0_H_m;
    a = P.geometry.array_radius_m;
    Rm = P.geometry.magnet_radius_m;
    hm = P.geometry.magnet_height_m;
    Rc = P.geometry.coil_effective_radius_m;
    Br = P.magnet.remanence_T;
    Nturns = P.coils.turns_per_coil;
    V = pi*Rm^2*hm;
    m0 = Br*V/mu0;
    mcA = Nturns*pi*Rc^2;
    sourceZ = -sourceOffset;
    pos = [a 0 sourceZ; 0 a sourceZ; -a 0 sourceZ; 0 -a sourceZ];

    tx = q(4); ty = q(5);
    m = m0*[sin(ty)*cos(tx); -sin(tx); cos(ty)*cos(tx)];
    p = q(1:3);
    W = zeros(6,1);
    for kk = 1:4
        r = p - pos(kk,:)';
        d = norm(r);
        if d < 1e-9
            error('A coil point dipole coincides with the magnet centre.');
        end
        rh = r/d;
        mc = [0; 0; -mcA*currents(kk)];
        mcDotR = dot(mc,rh);
        mDotR = dot(m,rh);
        mcDotM = dot(mc,m);
        % Point dipole-dipole force, with r directed source -> permanent magnet.
        bracket = mc*mDotR + m*mcDotR + mcDotM*rh - 5*rh*mcDotR*mDotR;
        F = 3*mu0/(4*pi*d^4)*bracket;
        B = mu0/(4*pi*d^3)*(3*mcDotR*rh - mc);
        tau = cross(m,B);
        W = W + [F; tau];
    end
end

function rec = simulateOffsets(P, sourceOffset, qEq, Ieq, Imax, M, Jt, g, ...
        K, Talloc, Sx, uScale, Ts, tauI, tauF, stateScaleValues)
% Nonlinear screening with ideal pose/rate feedback, a sampled state filter,
% one-sample command delay, current saturation, and first-order current dynamics.
% This is intentionally not a Hall sensor/observer model.
    Mq = diag([M M M Jt Jt]);
    dtMax = 5e-5;
    nSub = max(1,ceil(Ts/dtMax));
    dt = Ts/nSub;
    Tsim = 0.75;
    nSteps = ceil(Tsim/dt);
    alphaF = exp(-Ts/max(tauF,eps));

    offsets = [ 5e-3 0 0 0 0; -5e-3 0 0 0 0; ...
                 0 5e-3 0 0 0; 0 -5e-3 0 0 0; ...
                 0 0 5e-3 0 0; 0 0 -5e-3 0 0; ...
                 0 0 0 deg2rad(3) 0; 0 0 0 -deg2rad(3) 0; ...
                 0 0 0 0 deg2rad(3); 0 0 0 0 -deg2rad(3)];

    template = struct('case_id',0,'settled',false, ...
        'peak_requested_current_A',NaN,'peak_actual_current_A',NaN, ...
        'final_scaled_error',NaN,'final_scaled_velocity',NaN, ...
        'max_position_m',NaN,'max_angle_deg',NaN,'note','');
    rec = repmat(template,size(offsets,1),1);
    iEq = Ieq*ones(4,1);
    qScale = stateScaleValues(:);

    for kk = 1:size(offsets,1)
        q = qEq + offsets(kk,:)';
        v = zeros(5,1);
        iActual = iEq;
        iCommand = iEq;       % command currently applied to current-loop model
        pendingCommand = iEq; % one controller-sample computation delay
        xFilter = [q-qEq; v];
        peakReq = Ieq;
        peakActual = Ieq;
        maxPos = max(abs(q(1:3)-qEq(1:3)));
        maxAngle = max(abs(q(4:5)));
        valid = true;

        for jj = 1:nSteps
            % Controller runs at Ts; the plant integration uses dt <= 50 us.
            if mod(jj-1,nSub) == 0
                xTrue = [q-qEq; v];
                xFilter = alphaF*xFilter + (1-alphaF)*xTrue;
                xScaled = Sx\xFilter;
                uNorm = -K*xScaled;
                du = uScale*uNorm;
                rawCommand = iEq + Talloc*du;
                peakReq = max(peakReq,max(rawCommand));
                newCommand = min(max(rawCommand,0),Imax);
                iCommand = pendingCommand;
                pendingCommand = newCommand;
            end

            % Exact first-order current response over each RK4 substep.
            if tauI > 0
                i1 = iActual;
                i2 = iCommand + (iActual-iCommand)*exp(-0.5*dt/tauI);
                i3 = i2;
                i4 = iCommand + (iActual-iCommand)*exp(-dt/tauI);
            else
                i1 = iCommand; i2 = iCommand; i3 = iCommand; i4 = iCommand;
            end

            a1 = acceleration(q, i1, P, sourceOffset, Mq, M, g);
            k1q = v; k1v = a1;
            a2 = acceleration(q+0.5*dt*k1q, i2, P, sourceOffset, Mq, M, g);
            k2q = v+0.5*dt*k1v; k2v = a2;
            a3 = acceleration(q+0.5*dt*k2q, i3, P, sourceOffset, Mq, M, g);
            k3q = v+0.5*dt*k2v; k3v = a3;
            a4 = acceleration(q+dt*k3q, i4, P, sourceOffset, Mq, M, g);
            k4q = v+dt*k3v; k4v = a4;

            q = q + dt/6*(k1q+2*k2q+2*k3q+k4q);
            v = v + dt/6*(k1v+2*k2v+2*k3v+k4v);
            iActual = i4;
            peakActual = max(peakActual,max(iActual));
            maxPos = max(maxPos,max(abs(q(1:3)-qEq(1:3))));
            maxAngle = max(maxAngle,max(abs(q(4:5))));

            if any(~isfinite(q)) || any(~isfinite(v)) || ...
                    any(abs(q(1:3)-qEq(1:3)) > 0.05) || ...
                    any(abs(q(4:5)) > deg2rad(30))
                valid = false;
                break;
            end
        end

        finalError = norm((q-qEq)./qScale(1:5));
        finalScaledVelocity = norm(v./qScale(6:10));
        settled = valid && finalError < 2 && finalScaledVelocity < 0.2 && ...
            peakActual <= Imax + 1e-9;

        rec(kk).case_id = kk;
        rec(kk).settled = settled;
        rec(kk).peak_requested_current_A = peakReq;
        rec(kk).peak_actual_current_A = peakActual;
        rec(kk).final_scaled_error = finalError;
        rec(kk).final_scaled_velocity = finalScaledVelocity;
        rec(kk).max_position_m = maxPos;
        rec(kk).max_angle_deg = rad2deg(maxAngle);
        if settled
            rec(kk).note = 'Screening recovery only; ideal pose/rate feedback';
        else
            rec(kk).note = 'Failed settlement or exceeded model envelope';
        end
    end
end

function acc = acceleration(q, currents, P, sourceOffset, Mq, M, g)
    W = wrenchDipole(q,currents,P,sourceOffset);
    acc = Mq\(W(1:5) + [0;0;-M*g;0;0]);
end

function s = yesno(value)
    if value
        s = 'YES';
    else
        s = 'NO';
    end
end
