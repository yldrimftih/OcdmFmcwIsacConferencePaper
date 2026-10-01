%% Diagnostic 3: what sets the ~15 dB SINR ceiling of the OCDM receiver?
% Ablation at SNR = 30 dB. Same frame, several receiver/channel variants.

clear; close all; clc;
M = 16; k = 4; SNR_dB = 30; num_frames = 400;

N=512; cp_len=128; FMCWLength=256; CPFMCWLen=64;
Bandwidth=20e6; ZC_ROOT=25; c0=3e8;
PathDelays=[0,200,500,1200]*1e-9; PathPow=[0,-4,-8,-12];
channel_taps=ceil(max(PathDelays)*Bandwidth)+1;
tap_idx = round(PathDelays*Bandwidth)+1;

rng(22);
ch=comm.RayleighChannel('SampleRate',Bandwidth,'PathDelays',PathDelays, ...
   'AveragePathGains',PathPow,'MaximumDopplerShift',0,'PathGainsOutputPort',true);

TR=[30,80,150,300]; RCS=[-10,-5,-20,-15]; ESR=-22;
Ar=10*log10(10.^(RCS/10)./TR.^4); Ar=Ar-10*log10(sum(10.^(Ar/10)));
av=10.^((Ar+ESR)/20); P_echo=sum(av.^2); Dv=round(2*TR*Bandwidth/c0);

pf=zeros(FMCWLength,1); pf(1)=sqrt(FMCWLength);
fmcw_t=idfnt(pf,FMCWLength); fmcw_f=fft(fmcw_t);
zc=generate_zadoff_chu(N,ZC_ROOT);
GP=64; GL=128; SS=64; CIR_PRE=16;
SNRl=10^(SNR_dB/10);

names={'as-is','echo OFF','noise OFF','sync forced 0','clean-CSI (same win)','ideal CSI (aligned)'};
nv=numel(names);
sinr=nan(num_frames,nv); ber=nan(num_frames,nv); off=nan(num_frames,1);

for fr=1:num_frames
 try
  reset(ch);
  bits=randi([0 1],N*k,1);
  s=qammod(bi2de(reshape(bits,k,[])','left-msb'),M,'UnitAveragePower',true);
  u=idfnt(s,N);
  fcp=[fmcw_t(end-CPFMCWLen+1:end);fmcw_t]; dcp=[u(end-cp_len+1:end);u];
  tx=[zc;fcp;dcp]; nf=length(tx); tx=[zeros(GP,1);tx;zeros(GL,1)];
  [txf,pg]=ch(tx);

  fl=length(tx); bl=N+cp_len; nb=ceil((fl+max(Dv)+2*bl)/bl);
  bsr=zeros(nb*bl,1);
  for b=1:nb
    bb=randi([0 1],N*k,1);
    bp=idfnt(qammod(bi2de(reshape(bb,k,[])','left-msb'),M,'UnitAveragePower',true),N);
    bsr((b-1)*bl+1:b*bl)=[bp(end-cp_len+1:end);bp];
  end
  echo=zeros(size(txf)); ob=randi([1,bl])+max(Dv);
  for t=1:4, echo=echo+av(t)*exp(1j*2*pi*rand)*bsr(ob-Dv(t)+(0:fl-1)); end

  sp=mean(abs(txf(GP+1:GP+nf)).^2); sg=sqrt(sp/SNRl/2);
  nz=sg*(randn(size(txf))+1j*randn(size(txf)));

  % --- six received signals ---
  RX={txf+echo+nz, txf+nz, txf+echo, txf+echo+nz, txf+echo+nz, txf+echo+nz};
  CLEAN = txf;                       % noise- and echo-free, same realization

  for v=1:nv
    rx=RX{v};
    if v==4
        si=GP+1;
    else
        [ac,lg]=xcorr(rx,zc); am=abs(ac); [mx,I]=max(am); lo=max(1,I-SS);
        f1=find(am(lo:I)>=0.5*mx,1,'first'); si=max(1,lg(lo+f1-1)+1);
    end
    if si<1 || (si+nf-length(zc))>length(rx), continue; end
    if v==1, off(fr)=si-(GP+1); end

    p=si+length(zc);
    rfw = p+CPFMCWLen : p+CPFMCWLen+FMCWLength-1;
    p2=p+length(fcp);
    rd=rx(p2+cp_len : p2+cp_len+N-1);

    if v==6
        d=si-(GP+1);                                  % window offset vs. transmitter
        ht=zeros(N,1);
        ti=mod(tap_idx-1-d,N)+1;
        for t=1:4, ht(ti(t))=ht(ti(t))+pg(1,t); end
        He=fft(ht);
    else
        if v==5, src=CLEAN; else, src=rx; end
        hi=ifft(fft(src(rfw))./fmcw_f);
        hg=zeros(N,1); cl=min([length(hi),N,channel_taps+10]);
        hg(1:cl)=hi(1:cl); hg(end-CIR_PRE+1:end)=hi(end-CIR_PRE+1:end);
        He=fft(hg);
    end

    W=conj(He)./(abs(He).^2+1/SNRl+P_echo);
    sh=dfnt(ifft(fft(rd).*W),N);
    a=(s'*sh)/(s'*s); r=sh-a*s;
    sinr(fr,v)=10*log10(abs(a)^2/mean(abs(r).^2));
    rs=qamdemod(sh,M,'UnitAveragePower',true); rb=de2bi(rs,k,'left-msb')';
    ber(fr,v)=sum(bits~=rb(:))/(N*k);
  end
 catch
  continue;
 end
end

fprintf('=== 16-QAM, SNR %d dB, %d frames ===\n', SNR_dB, sum(~isnan(ber(:,1))));
for v=1:nv
  o=~isnan(sinr(:,v));
  fprintf('%-24s  SINR mean %5.1f dB  median %5.1f dB   BER %.3e\n', ...
      names{v}, mean(sinr(o,v)), median(sinr(o,v)), mean(ber(o,v)));
end
fprintf('\nsync offset distribution (as-is):\n');
uo=unique(off(~isnan(off)));
for i=1:numel(uo)
  m=off==uo(i);
  fprintf('  offset %+3d : %5.1f %% of frames | SINR %5.1f dB | BER %.3e\n', ...
      uo(i), 100*mean(off(~isnan(off))==uo(i)), mean(sinr(m,1),'omitnan'), mean(ber(m,1),'omitnan'));
end

function zc=generate_zadoff_chu(N,u)
    n=(0:N-1).';
    if mod(N,2)==0, zc=exp(-1j*pi*u*(n.^2)/N); else, zc=exp(-1j*pi*u*n.*(n+1)/N); end
end
function o=dfnt(x,N),  o=(fft(x.*th1(N))/sqrt(N)).*th2(N); end
function o=idfnt(x,N), o=(ifft(x.*conj(th2(N)))*sqrt(N)).*conj(th1(N)); end
function v=th1(N)
    m=(0:N-1).';
    if mod(N,2)==0, v=exp(-1j*pi/4)*exp(1j*pi/N*m.^2);
    else, v=exp(-1j*pi/4)*exp(1j*pi/(4*N))*exp(1j*pi/N*(m.^2+m)); end
end
function v=th2(N)
    n=(0:N-1).';
    if mod(N,2)==0, v=exp(1j*pi/N*n.^2); else, v=exp(1j*pi/N*(n.^2-n)); end
end
