function maglev_fieldview(src, libfile)
% Live / replay field-line viewer: FEM field library (Maxwell) superposed with the live coil currents and magnet pose.
if nargin<1 || isempty(src), src='live'; end
if nargin<2, libfile=fullfile(fileparts(fileparts(mfilename('fullpath'))),'06_simscape','field_library.mat'); end
S=load(libfile); lib=S.lib; mdl='maglev_demo'; Z0=26e-3; I0=1.293;
F=buildInterp(lib);
xs=(-60:3:60)*1e-3; zs=(-40:3:70)*1e-3; [XX,ZZ]=meshgrid(xs,zs); n=numel(XX); Xmm=XX*1e3; Zmm=ZZ*1e3;
P{1}=[XX(:) zeros(n,1) ZZ(:)]; P{2}=[zeros(n,1) XX(:) ZZ(:)];
f=figure('Name','Maglev field view','NumberTitle','off','Color','w','Position',[20 40 1500 800]); colormap(f,turbo);
pos={[0.04 0.52 0.30 0.42],[0.04 0.05 0.30 0.42]}; ttl={'Field in X-Z plane (y = 0)','Field in Y-Z plane (x = 0)'}; cc={[20 -20],[20 -20]};
ax=gobjects(1,2); im=gobjects(1,2); ln=gobjects(1,2); mg=gobjects(1,2); cp=gobjects(2,4);
for p=1:2
  ax(p)=axes(f,'Position',pos{p}); hold(ax(p),'on'); im(p)=imagesc(ax(p),xs*1e3,zs*1e3,zeros(numel(zs),numel(xs))); set(ax(p),'YDir','normal'); axis(ax(p),'equal'); xlim(ax(p),[-60 60]); ylim(ax(p),[-40 70]);
  clim(ax(p),[-1 2]); title(ax(p),ttl{p}); xlabel(ax(p),'mm'); ylabel(ax(p),'z [mm]'); patch(ax(p),[-40 40 40 -40],[-32 -32 -26 -26],[0.5 0.5 0.5]);
  q=0; for c=cc{p}, for s=[-1 1], q=q+1; a=c+s*[3 12.5]; cp(p,q)=patch(ax(p),[a(1) a(2) a(2) a(1)],[-25 -25 0 0],[0.8 0.8 0.8],'FaceAlpha',0.9,'EdgeColor','k'); end, end
  mg(p)=patch(ax(p),[-10 10 10 -10],[16 16 36 36],[0.2 0.2 0.8],'FaceAlpha',0.9,'EdgeColor','k','LineWidth',1.2); ln(p)=line(ax(p),NaN,NaN,'Color','w','LineWidth',0.9);
end
cb=colorbar(ax(1),'Position',[0.345 0.55 0.01 0.36]); cb.Label.String='log10 |B| [mT]';
ax3=axes(f,'Position',[0.40 0.06 0.34 0.88]); hold(ax3,'on'); axis(ax3,'equal'); view(ax3,38,20); grid(ax3,'on'); xlim(ax3,[-60 60]); ylim(ax3,[-60 60]); zlim(ax3,[-35 60]); xlabel(ax3,'x'); ylabel(ax3,'y'); zlabel(ax3,'z [mm]');
boxv=[-40 -40 -32;40 -40 -32;40 40 -32;-40 40 -32;-40 -40 -26;40 -40 -26;40 40 -26;-40 40 -26]; patch(ax3,'Vertices',boxv,'Faces',[1 2 3 4;5 6 7 8;1 2 6 5;2 3 7 6;3 4 8 7;4 1 5 8],'FaceColor',[0.55 0.55 0.55],'FaceAlpha',0.6);
cpos=[20 0;0 20;-20 0;0 -20]; ch=gobjects(4,3); th=linspace(0,2*pi,41);
for k=1:4
  xc=cpos(k,1)+12.5*cos(th); yc=cpos(k,2)+12.5*sin(th); ch(k,1)=surf(ax3,[xc;xc],[yc;yc],[zeros(1,41);-25*ones(1,41)],'EdgeColor','none','FaceColor',[0.8 0.8 0.8]);
  ch(k,2)=patch(ax3,xc,yc,zeros(1,41),[0.8 0.8 0.8]); ch(k,3)=text(ax3,cpos(k,1)*1.5,cpos(k,2)*1.5,8,'','FontSize',9,'FontWeight','bold','HorizontalAlignment','center');
end
loc=cell(1,4); hh=gobjects(1,4); thc=th; r=10; zc=[0 10;-10 0]; col=[0.2 0.3 0.9;0.9 0.2 0.2];
for h=1:2
  X=r*cos(thc); Y=r*sin(thc); loc{h}.side=cat(3,[X;X],[Y;Y],[zc(h,1)*ones(1,41);zc(h,2)*ones(1,41)]); hh(h)=surf(ax3,loc{h}.side(:,:,1),loc{h}.side(:,:,2),loc{h}.side(:,:,3),'EdgeColor','none','FaceColor',col(h,:));
end
capz=[10 -10]; capc=[0.2 0.3 0.9;0.9 0.2 0.2]; cph=gobjects(1,2); capv=cell(1,2);
for h=1:2, capv{h}=[r*cos(thc(:)) r*sin(thc(:)) capz(h)*ones(41,1)]; cph(h)=patch(ax3,'Vertices',capv{h},'Faces',1:41,'FaceColor',capc(h,:),'EdgeColor','none'); end
sens=[14.142 14.142 -1;-14.142 14.142 -1;-14.142 -14.142 -1;14.142 -14.142 -1]; plot3(ax3,sens(:,1),sens(:,2),sens(:,3),'ko','MarkerFaceColor','y','MarkerSize',7);
l3a=line(ax3,NaN,NaN,NaN,'Color',[0.1 0.1 0.1],'LineWidth',0.8); l3b=line(ax3,NaN,NaN,NaN,'Color',[0.1 0.4 0.1],'LineWidth',0.8); ttl3=title(ax3,'');
pp={[0.79 0.77 0.19 0.17],[0.79 0.54 0.19 0.17],[0.79 0.31 0.19 0.17],[0.79 0.08 0.19 0.17]}; for q=1:4, axg(q)=axes(f,'Position',pp{q}); hold(axg(q),'on'); grid(axg(q),'on'); end
h4=plot(axg(1),NaN,NaN,'b','LineWidth',1.3); h4r=plot(axg(1),NaN,NaN,'k--','LineWidth',1.1); ylabel(axg(1),'height [mm]'); legend(axg(1),'z','reference','Location','northwest'); ylim(axg(1),[-4 4]);
h5a=plot(axg(2),NaN,NaN,'r','LineWidth',1.3); h5b=plot(axg(2),NaN,NaN,'g','LineWidth',1.3); ylabel(axg(2),'tilt [deg]'); legend(axg(2),'ry','rx','Location','northwest'); ylim(axg(2),[-4 4]);
cl=lines(4); for q=1:4, hI(q)=plot(axg(3),NaN,NaN,'Color',cl(q,:),'LineWidth',1.2); hH(q)=plot(axg(4),NaN,NaN,'Color',cl(q,:),'LineWidth',1.2); end; plot(axg(3),[0 1e4],[I0 I0],'k:'); ylabel(axg(3),'coil currents [A]'); legend(axg(3),'C1','C2','C3','C4','Location','northwest'); ylim(axg(3),[0 3]); ylabel(axg(4),'Hall readings [mT]'); xlabel(axg(4),'sim time [s]');
nb=300; tb=nan(nb,1); zb=tb; rb=tb; ryb=tb; rxb=tb; ib=nan(nb,4); hb=nan(nb,4); t0=tic; lastx=zeros(1,6); lasti=I0*ones(1,4); lasth=nan(1,4); lastref=0; lastdt=0;
tm=timer('ExecutionMode','fixedSpacing','Period',0.4,'BusyMode','drop','TimerFcn',@(~,~) tick(),'ErrorFcn',@(~,e) disp(e.Data.message));
f.CloseRequestFcn=@(h,~) stopAll(h); f.UserData=struct('timer',tm,'tick',@tick); start(tm);
  function tick()
    simt=NaN;
    if ischar(src)
      v=getappdata(0,'maglev_live'); if numel(v)==16, lastx=v(2:7); lasti=v(8:11); lasth=v(12:15); lastref=v(16); simt=v(1); end
    else
      tt=mod(toc(t0),src.t(end)); [tu,iu]=unique(src.t); lastx=interp1(tu,src.x(iu,:),tt); lasti=interp1(tu,src.i(iu,:),tt); lasth=nan(1,4); lastref=0; simt=tt;
    end
    if isnan(simt), return; end
    try, tc=tic; render(lastx,lasti,simt); lastdt=toc(tc); setappdata(0,'maglev_view_n',getappdata(0,'maglev_view_n')+1); catch ME, setappdata(0,'maglev_view_err',[ME.message ' @ ' ME.stack(1).name ':' num2str(ME.stack(1).line)]); end
  end
  function render(x,Iv,simt)
    zabs=Z0+x(1); ry=x(3); rx=x(5); Rx=[1 0 0;0 cos(rx) -sin(rx);0 sin(rx) cos(rx)]; Ry=[cos(ry) 0 sin(ry);0 1 0;-sin(ry) 0 cos(ry)]; Rm=Ry*Rx;
    for p=1:2
      B=fieldAt(F,lib,P{p},zabs,ry,rx,Iv); if p==1, U=B(:,1); else, U=B(:,2); end; W=B(:,3);
      im(p).CData=reshape(log10(max(sqrt(sum(B.^2,2))*1e3,1e-3)),size(XX));
      zcm=zabs*1e3; ang=linspace(0,2*pi,13); ang(end)=[]; sd2=[13*cos(ang') zcm+13*sin(ang')*1.3; (-40:20:40)' 62*ones(5,1); -26 5; -20 5; -14 5; 14 5; 20 5; 26 5];
      [lx,ly]=streams(Xmm,Zmm,reshape(U,size(XX)),reshape(W,size(XX)),sd2); set(ln(p),'XData',lx,'YData',ly);
      if p==1, a=ry; cx=[-10 10 10 -10]; cz=[-10 -10 10 10]; mx=cx*cos(a)+cz*sin(a); mz=-cx*sin(a)+cz*cos(a); else, a=rx; cy=[-10 10 10 -10]; cz=[-10 -10 10 10]; mx=cy*cos(a)-cz*sin(a); mz=cy*sin(a)+cz*cos(a); end
      set(mg(p),'XData',mx,'YData',zcm+mz);
      if p==1, set(l3a,'XData',lx,'YData',zeros(size(lx)),'ZData',ly); else, set(l3b,'XData',zeros(size(lx)),'YData',lx,'ZData',ly); end
    end
    kk=[1 3;2 4]; for p=1:2, q=0; for c=kk(p,:), for s=1:2, q=q+1; set(cp(p,q),'FaceColor',coilColor(Iv(c))); end, end, end
    for k=1:4, set(ch(k,1),'FaceColor',coilColor(Iv(k))); set(ch(k,2),'FaceColor',coilColor(Iv(k))); set(ch(k,3),'String',sprintf('%.2f A',Iv(k))); end
    for h=1:2
      V=[loc{h}.side(1,:,1) loc{h}.side(2,:,1);loc{h}.side(1,:,2) loc{h}.side(2,:,2);loc{h}.side(1,:,3) loc{h}.side(2,:,3)]; V=Rm*V; V(3,:)=V(3,:)+zabs*1e3;
      set(hh(h),'XData',reshape(V(1,:),2,41),'YData',reshape(V(2,:),2,41),'ZData',reshape(V(3,:),2,41));
      Vc=(Rm*capv{h}.').'; Vc(:,3)=Vc(:,3)+zabs*1e3; set(cph(h),'Vertices',Vc);
    end
    tb=[tb(2:end);simt]; zb=[zb(2:end);1e3*x(1)]; rb=[rb(2:end);1e3*lastref]; ryb=[ryb(2:end);rad2deg(ry)]; rxb=[rxb(2:end);rad2deg(rx)]; ib=[ib(2:end,:);Iv(:).']; hb=[hb(2:end,:);lasth(:).'];
set(h4,'XData',tb,'YData',zb); set(h4r,'XData',tb,'YData',rb); set(h5a,'XData',tb,'YData',ryb); set(h5b,'XData',tb,'YData',rxb); for q=1:4, set(hI(q),'XData',tb,'YData',ib(:,q)); set(hH(q),'XData',tb,'YData',hb(:,q)); end
for q=1:4, xlim(axg(q),[max(0,simt-6) max(simt,1)]); end
if any(isfinite(hb(:))), ylim(axg(4),[min(hb(:))-1 max(hb(:))+1]); end
set(ttl3,'String',sprintf('3D: z = %+.2f mm, ry = %+.2f deg, rx = %+.2f deg   [%s]',1e3*x(1),rad2deg(ry),rad2deg(rx),lib.source),'FontSize',9);
drawnow limitrate;
  end
end
function stopAll(h)
ud=h.UserData; if isstruct(ud) && isfield(ud,'timer'), try, stop(ud.timer); delete(ud.timer); catch, end, end
delete(h);
end
function c=coilColor(I)
s=min(max(I/2.5,0),1); c=(1-s)*[0.85 0.85 0.85]+s*[0.95 0.35 0.1];
end
function [xo,yo]=streams(X,Z,U,W,seeds)
s1=stream2(X,Z,U,W,seeds(:,1),seeds(:,2),[0.6 2000]); s2=stream2(X,Z,-U,-W,seeds(:,1),seeds(:,2),[0.6 2000]); s=[s1 s2]; xo=[]; yo=[];
for i=1:numel(s), v=s{i}; if size(v,1)>1, xo=[xo;v(:,1);NaN]; yo=[yo;v(:,2);NaN]; end, end
end
function F=buildInterp(lib)
g={lib.x,lib.y,lib.z}; for c=1:3, F.c1{c}=griddedInterpolant(g,lib.Bc1(:,:,:,c),'linear','nearest'); end
for k=1:numel(lib.zl), for c=1:3, F.m0{k}{c}=griddedInterpolant(g,lib.Bm0{k}(:,:,:,c),'linear','nearest'); F.dy{k}{c}=griddedInterpolant(g,lib.Dy{k}(:,:,:,c),'linear','nearest'); end, end
end
function B=fieldAt(F,lib,P,zabs,ry,rx,I)
zl=lib.zl; zq=min(max(zabs,zl(1)),zl(end)); k=find(zl<=zq,1,'last'); if k==numel(zl), k=numel(zl)-1; end
w=(zq-zl(k))/(zl(k+1)-zl(k)); Pr=[P(:,2) -P(:,1) P(:,3)]; B0=zeros(size(P)); Dy=B0; Dyr=B0;
for c=1:3, B0(:,c)=(1-w)*F.m0{k}{c}(P)+w*F.m0{k+1}{c}(P); Dy(:,c)=(1-w)*F.dy{k}{c}(P)+w*F.dy{k+1}{c}(P); Dyr(:,c)=(1-w)*F.dy{k}{c}(Pr)+w*F.dy{k+1}{c}(Pr); end
Dx=-[-Dyr(:,2) Dyr(:,1) Dyr(:,3)]; B=B0+ry*Dy+rx*Dx;
for kc=1:4
  if I(kc)==0, continue; end
  ang=(kc-1)*pi/2; ca=cos(ang); sa=sin(ang); Pk=[ca*P(:,1)+sa*P(:,2), -sa*P(:,1)+ca*P(:,2), P(:,3)]; Bk=[F.c1{1}(Pk) F.c1{2}(Pk) F.c1{3}(Pk)];
  B=B+I(kc)*[ca*Bk(:,1)-sa*Bk(:,2), sa*Bk(:,1)+ca*Bk(:,2), Bk(:,3)];
end
end
