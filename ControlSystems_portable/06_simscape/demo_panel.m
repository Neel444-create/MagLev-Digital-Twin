function demo_panel()
% Live control panel for the maglev_demo Simscape Multibody model.
mdl = 'maglev_demo'; root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'05_simulink')); addpath(fullfile(root,'02_cad','parts')); load_system(fullfile(root,'06_simscape',[mdl '.slx']));
f = figure('Name','Maglev live demo','NumberTitle','off','MenuBar','none','ToolBar','none','Position',[40 60 350 600],'Tag','maglev_panel');
uicontrol(f,'Style','pushbutton','String','START','Position',[10 555 100 32],'FontWeight','bold','Callback',@(~,~) startSim(mdl,f));
uicontrol(f,'Style','pushbutton','String','PAUSE / RESUME','Position',[120 555 120 32],'Callback',@(~,~) pauseSim(mdl));
uicontrol(f,'Style','pushbutton','String','STOP','Position',[250 555 90 32],'Callback',@(~,~) stopSim(mdl));
uicontrol(f,'Style','checkbox','String','Start from offset (3 mm, tilts 2 deg)','Position',[10 520 330 24],'Tag','offset');
uicontrol(f,'Style','text','String','DISTURBANCES','Position',[10 490 330 20],'FontWeight','bold');
uicontrol(f,'Style','pushbutton','String','Push: tilt about Y','Position',[10 450 160 34],'Callback',@(~,~) bump(mdl,'cntTy'));
uicontrol(f,'Style','pushbutton','String','Push: tilt about X','Position',[180 450 160 34],'Callback',@(~,~) bump(mdl,'cntTx'));
uicontrol(f,'Style','pushbutton','String','Tap down (force)','Position',[10 410 160 34],'Callback',@(~,~) bump(mdl,'cntFz'));
uicontrol(f,'Style','togglebutton','String','Payload +10% ON/OFF','Position',[180 410 160 34],'Tag','payload','Callback',@(h,~) set_param([mdl '/PayC'],'Value',num2str(get(h,'Value'))));
uicontrol(f,'Style','text','String','Push strength (x)','Position',[10 375 150 18],'HorizontalAlignment','left');
uicontrol(f,'Style','slider','Min',0.5,'Max',2,'Value',1,'Position',[160 375 170 18],'Callback',@(h,~) set_param([mdl '/ScaleC'],'Value',num2str(get(h,'Value'))));
uicontrol(f,'Style','text','String','SENSORS / CONTROLLER','Position',[10 335 330 20],'FontWeight','bold');
uicontrol(f,'Style','text','String','Hall noise (x nominal)','Position',[10 305 150 18],'HorizontalAlignment','left');
uicontrol(f,'Style','slider','Min',0,'Max',3,'Value',1,'Position',[160 305 170 18],'Callback',@(h,~) set_param([mdl '/NoiseC'],'Value',num2str(get(h,'Value'))));
uicontrol(f,'Style','text','String','Height reference [mm]','Position',[10 270 150 18],'HorizontalAlignment','left');
uicontrol(f,'Style','slider','Min',-3,'Max',3,'Value',0,'Position',[160 270 170 18],'Callback',@(h,~) set_param([mdl '/RefC'],'Value',num2str(get(h,'Value'))));
uicontrol(f,'Style','text','String','Controller','Position',[10 235 150 18],'HorizontalAlignment','left');
uicontrol(f,'Style','popupmenu','String',{'LQR + Kalman','PID'},'Position',[160 232 170 24],'Callback',@(h,~) set_param([mdl '/ModeC'],'Value',num2str(get(h,'Value'))));
uicontrol(f,'Style','pushbutton','String','SOLVE THIS POSE IN MAXWELL','Position',[10 178 330 36],'FontWeight','bold','BackgroundColor',[1 0.85 0.5],'Callback',@(h,~) maxwell_probe(mdl,h));
uicontrol(f,'Style','text','String',{'Scopes: height, tilt, coil currents, Hall readings.','Mechanics Explorer shows the CAD model.','Disturbances act on the magnet in the physics model.','Sensor noise, current lag and delay are in the loop.'},'Position',[10 60 330 100],'HorizontalAlignment','left');
end
function startSim(mdl,f)
on = get(findobj(f,'Tag','offset'),'Value');
set_param([mdl '/J'],'PzPositionTargetSpecify','off','RyPositionTargetSpecify','off','RxPositionTargetSpecify','off');
if on
  set_param([mdl '/J'],'PzPositionTargetSpecify','on','PzPositionTargetValue','3','PzPositionTargetValueUnits','mm','PzPositionTargetPriority','High');
  set_param([mdl '/J'],'RyPositionTargetSpecify','on','RyPositionTargetValue','2','RyPositionTargetValueUnits','deg','RyPositionTargetPriority','High');
  set_param([mdl '/J'],'RxPositionTargetSpecify','on','RxPositionTargetValue','-2','RxPositionTargetValueUnits','deg','RxPositionTargetPriority','High');
end
for n = {'cntFz','cntTy','cntTx'}, set_param([mdl '/' n{1}],'Value','0'); end
set_param([mdl '/PayC'],'Value','0'); set(findobj(f,'Tag','payload'),'Value',0);
set_param([mdl '/RefC'],'Value','0'); set(findobj(f,'Style','slider','Min',-3),'Value',0);
set_param([mdl '/NoiseC'],'Value','1'); set(findobj(f,'Style','slider','Min',0,'Max',3),'Value',1);
set_param([mdl '/ScaleC'],'Value','1'); set(findobj(f,'Style','slider','Max',2),'Value',1);
set_param([mdl '/ModeC'],'Value','1'); set(findobj(f,'Style','popupmenu'),'Value',1);
set_param(mdl,'SimMechanicsOpenEditorOnUpdate','on','StopTime','inf','EnablePacing','on','PacingRate','1');
set_param(mdl,'SimulationCommand','start');
end
function pauseSim(mdl)
s = get_param(mdl,'SimulationStatus');
if strcmp(s,'running'), set_param(mdl,'SimulationCommand','pause'); elseif strcmp(s,'paused'), set_param(mdl,'SimulationCommand','continue'); end
end
function stopSim(mdl)
set_param(mdl,'SimulationCommand','stop');
end
function bump(mdl,n)
b = [mdl '/' n]; set_param(b,'Value',num2str(str2double(get_param(b,'Value'))+1));
end
