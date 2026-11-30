function run_live_demo()
root=fileparts(fileparts(mfilename('fullpath'))); addpath(fullfile(root,'06_simscape')); addpath(fullfile(root,'05_simulink')); addpath(fullfile(root,'02_cad','parts'));
t=timerfindall; if ~isempty(t), stop(t); delete(t); end; close all force; setappdata(0,'maglev_live',[]);
sc=get(0,'ScreenSize'); pw=360; ph=min(600,sc(4)-120);
demo_panel; fp=findobj('Tag','maglev_panel'); fp.Units='pixels'; fp.Position=[sc(3)-pw-10 sc(4)-ph-80 pw ph];
maglev_fieldview(); fv=findobj('Name','Maglev field view'); fv.Units='pixels'; fv.Position=[10 50 sc(3)-pw-40 sc(4)-120];
figure(fp); drawnow;
end
