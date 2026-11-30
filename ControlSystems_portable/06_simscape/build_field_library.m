function build_field_library(libdir, outfile)
% Builds field_library.mat from the Maxwell .fld exports (B on a Cartesian grid).
if nargin<1, libdir=fullfile(fileparts(fileparts(mfilename('fullpath'))),'03_maxwell','library'); end
if nargin<2, outfile=fullfile(fileparts(fileparts(mfilename('fullpath'))),'06_simscape','field_library.mat'); end
zlmm=[20 23 26 29 32]; lib=struct(); lib.zl=zlmm*1e-3; lib.source='Ansys Maxwell 3D FEM (magnetostatic), superposition';
[x,y,z,Bc]=readfld(fullfile(libdir,'coil1.fld')); lib.x=x; lib.y=y; lib.z=z; lib.Bc1=Bc;
for k=1:5
  [~,~,~,B0]=readfld(fullfile(libdir,sprintf('mag_z%d_ry0.fld',zlmm(k)))); [~,~,~,B3]=readfld(fullfile(libdir,sprintf('mag_z%d_ry3.fld',zlmm(k))));
  lib.Bm0{k}=B0; lib.Dy{k}=(B3-B0)/deg2rad(3);
end
save(outfile,'lib'); fprintf('saved %s (grid %dx%dx%d)\n',outfile,numel(x),numel(y),numel(z));
end
function [x,y,z,B]=readfld(fn)
txt=splitlines(fileread(fn)); D=zeros(numel(txt),6); n=0;
for i=1:numel(txt)
  v=sscanf(txt{i},'%f'); if numel(v)==6, n=n+1; D(n,:)=v'; end
end
D=D(1:n,:); if max(abs(D(:,1)))>1, D(:,1:3)=D(:,1:3)*1e-3; end
x=unique(round(D(:,1),6)); y=unique(round(D(:,2),6)); z=unique(round(D(:,3),6));
ix=round(interp1(x,1:numel(x),round(D(:,1),6))); iy=round(interp1(y,1:numel(y),round(D(:,2),6))); iz=round(interp1(z,1:numel(z),round(D(:,3),6)));
B=zeros(numel(x),numel(y),numel(z),3); idx=sub2ind(size(B(:,:,:,1)),ix,iy,iz); N=numel(x)*numel(y)*numel(z);
for c=1:3, T=zeros(numel(x),numel(y),numel(z)); T(idx)=D(:,3+c); B(:,:,:,c)=T; end
end
