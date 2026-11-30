function h = hall_field(x,i,usecoil)
mu0=1.2566370614359173e-6;
m0=6; Z0=0.026; a=0.02; off=0.0125; mcA=0.273331519932;
S=[14.142 14.142 -1; -14.142 14.142 -1; -14.142 -14.142 -1; 14.142 -14.142 -1]*1e-3;
cp=[a 0 -off; 0 a -off; -a 0 -off; 0 -a -off];
p=[0;0;Z0+x(1)]; ry=x(3); rx=x(5); m=m0*[sin(ry)*cos(rx); -sin(rx); cos(ry)*cos(rx)];
h=zeros(4,1);
for k=1:4
  r=S(k,:).'-p; d=norm(r); rh=r/d;
  B=mu0/(4*pi*d^3)*(3*(m.'*rh)*rh-m); b=B(3);
  if usecoil
    for c=1:4
      rc=S(k,:).'-cp(c,:).'; dc=norm(rc); rhc=rc/dc; mc=[0;0;-mcA*i(c)];
      Bc=mu0/(4*pi*dc^3)*(3*(mc.'*rhc)*rhc-mc); b=b+Bc(3);
    end
  end
  h(k)=b*1e3;
end
end
