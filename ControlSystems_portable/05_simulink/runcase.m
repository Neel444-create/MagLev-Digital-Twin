function r=runcase(mdl,mode,ns,M,Is)
in=Simulink.SimulationInput(mdl);
vars={'ctrl_mode',mode;'noise_scale',ns;'x0z',[3e-3;0];'x0y',[deg2rad(2);0];'x0x',[-deg2rad(2);0];'zref_amp',2e-3;'dz_amp',0.1*M*9.81;'push_amp',2e-3};
for v=1:size(vars,1), in=setVariable(in,vars{v,1},vars{v,2}); end
o=sim(in); X=o.get('xlog'); I=o.get('ilog'); Cm=o.get('clog'); t=o.get('tout'); ez=X(:,1)-2e-3*(t>=0.3); wk=t>0.5&t<0.6; wl=t>1.6;
oob=find(abs(X(:,1)-2e-3)>1e-4 & t>0.3,1,'last'); tset=0; if ~isempty(oob), tset=t(min(oob+1,numel(t)))-0.3; end
tc=linspace(0,2,size(Cm,1)).';
r=struct('z_rms_um',1e6*rms(ez(wk)),'tilt_rms_deg',rad2deg(rms([X(wk,3);X(wk,5)])),'settle_ms',1e3*tset,'payload_um',1e6*max(abs(ez(t>0.6&t<0.9))),'push_deg',rad2deg(max(abs([X(t>1&t<1.3,3);X(t>1&t<1.3,5)]))), ...
 'peakI',max(I(:)),'minI',min(I(:)),'sat',mean(Cm(:)<=1e-9|Cm(:)>=Is-1e-9),'cmdnoise',mean(std(Cm(tc>1.6,:))),'finalz_um',1e6*mean(ez(wl)),'div',any(abs(X(:,1))>0.02));
end
