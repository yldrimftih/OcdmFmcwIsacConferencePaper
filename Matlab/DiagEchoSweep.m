%% Diagnostic 4: the QPSK/16-QAM gap vs. the echo level, with the two real
%% receiver defects fixed (earliest-path sync, correct N0/Es in the MMSE).
clear; close all; clc;
SNR_dB=30; num_frames=500; ESR_list=[-22,-26,-30,-34];
N=512; cp_len=128; FMCWLength=256; CPFMCWLen=64;
Bandwidth=20e6; ZC_ROOT=25; c0=3e8;
PathDelays=[0,200,500,1200]*1e-9; PathPow=[0,-4,-8,-12];
channel_taps=ceil(max(PathDelays)*Bandwidth)+1;
TR=[30,80,150,300]; RCS=[-10,-5,-20,-15];
Ar=10*log10(10.^(RCS/10)./TR.^4); Ar=Ar-10*log10(sum(10.^(Ar/10)));
Dv=round(2*TR*Bandwidth/c0);
pf=zeros(FMCWLength,1); pf(1)=sqrt(FMCWLength);
fmcw_t=idfnt(pf,FMCWLength); fmcw_f=fft(fmcw_t);
zc=generate_zadoff_chu(N,ZC_ROOT);
GP=64; GL=128; SS=64; CIR_PRE=16; SNRl=10^(SNR_dB/10);

fprintf('SNR = %d dB, %d frames/point\n', SNR_dB, num_frames);
fprintf('%8s | %-28s | %-28s | %s\n','ESR','QPSK  BER / SINR','16-QAM BER / SINR','gap');
for ei=1:numel(ESR_list)
  av=10.^((Ar+ESR_list(ei))/20); P_echo=sum(av.^2);
  B=zeros(1,2); S=zeros(1,2); offc=zeros(1,3);
  for mi=1:2
    M=[4 16]; M=M(mi); k=log2(M);
    rng(22);
    ch=comm.RayleighChannel('SampleRate',Bandwidth,'PathDelays',PathDelays, ...
       'AveragePathGains',PathPow,'MaximumDopplerShift',0,'PathGainsOutputPort',false);
    e=0; t=0; sacc=0; nok=0;
    for fr=1:num_frames
     try
      reset(ch);
      bits=randi([0 1],N*k,1);
      s=qammod(bi2de(reshape(bits,k,[])','left-msb'),M,'UnitAveragePower',true);
      u=idfnt(s,N);
      fcp=[fmcw_t(end-CPFMCWLen+1:end);fmcw_t]; dcp=[u(end-cp_len+1:end);u];
      tx=[zc;fcp;dcp]; nf=length(tx); tx=[zeros(GP,1);tx;zeros(GL,1)];
      txf=ch(tx);
      fl=length(tx); bl=N+cp_len; nb=ceil((fl+max(Dv)+2*bl)/bl);
      bsr=zeros(nb*bl,1);
      for b=1:nb
        bb=randi([0 1],N*k,1);
        bp=idfnt(qammod(bi2de(reshape(bb,k,[])','left-msb'),M,'UnitAveragePower',true),N);
        bsr((b-1)*bl+1:b*bl)=[bp(end-cp_len+1:end);bp];
      end
      echo=zeros(size(txf)); ob=randi([1,bl])+max(Dv);
      for q=1:4, echo=echo+av(q)*exp(1j*2*pi*rand)*bsr(ob-Dv(q)+(0:fl-1)); end
      sp=mean(abs(txf(GP+1:GP+nf)).^2); sg=sqrt(sp/SNRl/2);
      rx=txf+echo+sg*(randn(size(txf))+1j*randn(size(txf)));
      % FIX 1: earliest-path threshold lowered 0.5 -> 0.25
      [ac,lg]=xcorr(rx,zc); am=abs(ac); [mx,I]=max(am); lo=max(1,I-SS);
      f1=find(am(lo:I)>=0.25*mx,1,'first'); si=max(1,lg(lo+f1-1)+1);
      if si<1 || (si+nf-length(zc))>length(rx), continue; end
      d=si-(GP+1); if d==0, offc(1)=offc(1)+1; elseif d>0, offc(2)=offc(2)+1; else, offc(3)=offc(3)+1; end
      p=si+length(zc);
      rf=rx(p+CPFMCWLen : p+CPFMCWLen+FMCWLength-1);
      p=p+length(fcp);
      rd=rx(p+cp_len : p+cp_len+N-1);
      hi=ifft(fft(rf)./fmcw_f); hg=zeros(N,1); cl=min([length(hi),N,channel_taps+10]);
      hg(1:cl)=hi(1:cl); hg(end-CIR_PRE+1:end)=hi(end-CIR_PRE+1:end);
      He=fft(hg);
      % FIX 2: N0/Es = sigma_n^2 + P_echo  (sigma_n^2 = sig_power/SNR, not 1/SNR)
      W=conj(He)./(abs(He).^2 + sp/SNRl + P_echo);
      sh=dfnt(ifft(fft(rd).*W),N);
      a=(s'*sh)/(s'*s); sh=sh/a;                   % FIX 3: MMSE bias removal
      sacc=sacc+10*log10(abs(a)^2/mean(abs(sh*a-a*s).^2)); nok=nok+1;
      rs=qamdemod(sh,M,'UnitAveragePower',true); rb=de2bi(rs,k,'left-msb')';
      e=e+sum(bits~=rb(:)); t=t+N*k;
     catch
      continue;
     end
    end
    B(mi)=e/t; S(mi)=sacc/nok;
  end
  fprintf('%5d dB | %9.3e / %5.1f dB          | %9.3e / %5.1f dB          | %5.0fx\n', ...
     ESR_list(ei), B(1), S(1), B(2), S(2), B(2)/B(1));
  if ei==1
    n=sum(offc); fprintf('          sync after fix: on-time %.1f%%, late %.1f%%, early %.1f%%\n', ...
       100*offc(1)/n, 100*offc(2)/n, 100*offc(3)/n);
  end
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
