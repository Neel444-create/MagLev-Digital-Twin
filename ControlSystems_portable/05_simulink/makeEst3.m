function es=makeEst3(S,D,h0,Ts,tauP,I0,qa,sd)
Gd=[Ts^2/2;Ts]; AD=zeros(3,3,3); BD=zeros(3,3); LG=zeros(3,3);
for c=1:3
  Aa=[S.Ad{c} S.Bd{c}; 0 0 1]; Ba=[S.Bd{c};0]; Q=blkdiag(Gd*qa(c)^2*Gd.', sd(c)^2); P=idare(Aa.',[1;0;0],Q,D.Rm(c)); L=P*[1;0;0]/([1 0 0]*P*[1;0;0]+D.Rm(c));
  AD(:,:,c)=Aa; BD(:,c)=Ba; LG(:,c)=L;
end
es=sprintf(['function [xk,xp,dd] = est(h,i)\npersistent s prevp wf vp init py\nif isempty(s), s=zeros(3,3); prevp=zeros(3,1); wf=zeros(3,1); vp=zeros(3,1); init=false; end\n' ...
 'Cinv=%s; Cc=%s; h0=%s;\nAD=zeros(3,3,3); BD=%s; LG=%s;\n'], mat2str(D.Cinv,12), mat2str(D.Cest,12), mat2str(h0,12), mat2str(BD,12), mat2str(LG,12));
for c=1:3, es=[es sprintf('AD(:,:,%d)=%s;\n',c,mat2str(AD(:,:,c),12))]; end
es=[es sprintf(['if isempty(py), py=zeros(3,1); end; hm=h(:)-Cc*i(:); p=py; for kk=1:3, p=p+Cinv*(hm-hall_field([p(1);0;p(2);0;p(3);0],zeros(4,1),false)); end; y=p; py=p;\nif ~init, prevp=y; end\nfor c=1:3\n  pr=AD(:,:,c)*s(c,:).''+BD(:,c)*vp(c);\n  s(c,:)=(pr+LG(:,c)*(y(c)-pr(1))).'';\nend\n' ...
 'aF=exp(-%.9g/%.9g);\nwf=aF*wf+(1-aF)*(y-prevp)/%.9g; prevp=y;\ndi=i(:)-%.9g; vp=[sum(di)/4; (di(1)-di(3))/2; (di(2)-di(4))/2]; init=true;\n' ...
 'xk=[s(1,1);s(1,2);s(2,1);s(2,2);s(3,1);s(3,2)];\nxp=[y(1);wf(1);y(2);wf(2);y(3);wf(3)];\ndd=[s(1,3);s(2,3);s(3,3)];\n'],Ts,tauP,Ts,I0)];
end
