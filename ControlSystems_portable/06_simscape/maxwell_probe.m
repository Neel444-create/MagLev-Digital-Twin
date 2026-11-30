function maxwell_probe(mdl, btn)
% Freeze the live Simscape pose + coil currents, solve that exact state in Ansys Maxwell, show the FEM wrench.
d = fullfile(fileparts(mfilename('fullpath')), 'maxwell_link'); Wt = 0.462285359; Z0 = 26;
st = rj(fullfile(d, 'status.json')); now_s = posixtime(datetime('now', 'TimeZone', 'UTC'));
if isempty(st) || now_s - st.t > 25
    msgbox({'Maxwell bridge is not running.', 'Start maxwell_link\maxwell_bridge.py (needs AEDT + PyAEDT), then try again.'}, 'Maxwell', 'warn'); return; end
if ~strcmp(st.state, 'idle'), msgbox(['Maxwell bridge is ' st.state '. Try again shortly.'], 'Maxwell'); return; end
v = getappdata(0, 'maglev_live');
if numel(v) ~= 16, msgbox('Press START first, then solve.', 'Maxwell'); return; end
wasRunning = strcmp(get_param(mdl, 'SimulationStatus'), 'running');
if wasRunning, set_param(mdl, 'SimulationCommand', 'pause'); end
cl = onCleanup(@() restore(mdl, wasRunning, btn));
x = v(2:7); I = v(8:11);
req = struct('id', sprintf('%.0f', now_s * 1000), 'pz_mm', Z0 + x(1) * 1e3, 'rx_deg', rad2deg(x(5)), 'ry_deg', rad2deg(x(3)), 'I_A', I(:)');
fid = fopen(fullfile(d, 'request.tmp'), 'w'); fwrite(fid, jsonencode(req)); fclose(fid); movefile(fullfile(d, 'request.tmp'), fullfile(d, 'request.json'), 'f');
t0 = tic; resp = [];
while toc(t0) < 300
    if ishandle(btn), set(btn, 'String', sprintf('Maxwell solving... %d s', round(toc(t0)))); end, drawnow;
    f = fullfile(d, 'response.json');
    if isfile(f), r = rj(f); if ~isempty(r) && strcmp(r.id, req.id), resp = r; delete(f); break; end, end
    pause(0.5);
end
if isempty(resp), msgbox('Maxwell did not answer within 5 min (see maxwell_link\bridge.log).', 'Maxwell', 'warn'); return; end
if ~resp.ok, msgbox(['Maxwell solve failed: ' resp.err], 'Maxwell', 'error'); return; end
f = findobj('Tag', 'maglev_maxwell'); sc = get(0, 'ScreenSize');
if isempty(f), f = figure('Name', 'Maxwell FEM result', 'NumberTitle', 'off', 'MenuBar', 'none', 'ToolBar', 'none', 'Tag', 'maglev_maxwell', 'Position', [sc(3) - 820 sc(4) - 430 440 320], 'Color', 'w'); end
clf(f); L = {
  sprintf('FROZEN SIMSCAPE STATE'), sprintf('  height offset %+.2f mm   ry %+.2f deg   rx %+.2f deg', x(1) * 1e3, rad2deg(x(3)), rad2deg(x(5))), ...
  sprintf('  coil currents [A]  %.3f  %.3f  %.3f  %.3f', I), '', ...
  sprintf('ANSYS MAXWELL 3D  (FEM magnetostatic, %.0f s solve)', resp.sec), ...
  sprintf('  Fz %+.4f N    Fx %+.4f N    Fy %+.4f N', resp.Fz_N, resp.Fx_N, resp.Fy_N), ...
  sprintf('  Tx %+.5f N.m    Ty %+.5f N.m', resp.Tx_Nm, resp.Ty_Nm), '', ...
  sprintf('Magnet weight  %.4f N', Wt), sprintf('Net vertical force Fz - W = %+.4f N  (%+.1f %% of weight)', resp.Fz_N - Wt, 100 * (resp.Fz_N - Wt) / Wt), ...
  'Hover equilibrium means net force near zero.', '', 'Field plot is updated in the Maxwell window.'};
uicontrol(f, 'Style', 'text', 'String', L, 'Units', 'normalized', 'Position', [0.03 0.03 0.94 0.94], 'HorizontalAlignment', 'left', 'FontName', 'Consolas', 'FontSize', 10, 'BackgroundColor', 'w');
end
function restore(mdl, wasRunning, btn)
if ishandle(btn), set(btn, 'String', 'SOLVE THIS POSE IN MAXWELL'); end
if wasRunning && strcmp(get_param(mdl, 'SimulationStatus'), 'paused'), set_param(mdl, 'SimulationCommand', 'continue'); end
end
function r = rj(f)
r = [];
try, r = jsondecode(fileread(f)); catch, end
end

