%% Diagnostic 2: per-frame behaviour of the OCDM receiver (assumption-free)
% Measures, for every frame:  alpha (scalar gain), residual power, SINR,
% synchronization offset, per-frame BER. Prints the distribution.

clear; close all; clc;

M_list = [4, 16];  SNR_dB = 30;  num_frames = 600;

N = 512;  cp_len = 128;  FMCWLength = 256;  CPFMCWLen = 64;
Bandwidth = 20e6;  ZC_ROOT = 25;  SpeedOfLight = 3e8;

PathDelays = [0,200,500,1200]*1e-9;  PathPowerProfiles = [0,-4,-8,-12];
channel_taps = ceil(max(PathDelays)*Bandwidth)+1;

rng(22);
ch = comm.RayleighChannel('SampleRate',Bandwidth,'PathDelays',PathDelays, ...
    'AveragePathGains',PathPowerProfiles,'MaximumDopplerShift',0,'PathGainsOutputPort',true);

TargetRanges=[30,80,150,300]; TargetRCSdBsm=[-10,-5,-20,-15]; EchoTotalESR_dB=-22;
A_rel = 10*log10(10.^(TargetRCSdBsm/10)./TargetRanges.^4);
A_rel = A_rel - 10*log10(sum(10.^(A_rel/10)));
alpha_vec = 10.^((A_rel+EchoTotalESR_dB)/20);  P_echo = sum(alpha_vec.^2);
D_vec = round(2*TargetRanges*Bandwidth/SpeedOfLight);

pf = zeros(FMCWLength,1); pf(1)=sqrt(FMCWLength);
fmcw_t = idfnt(pf,FMCWLength);  fmcw_f = fft(fmcw_t);
zc = generate_zadoff_chu(N,ZC_ROOT);
GUARD_PRE=64; GUARD_LEN=128; SYNC_SEARCH=64; CIR_PRE=16;
SNR_linear = 10^(SNR_dB/10);

for mi = 1:2
  M = M_list(mi); k = log2(M);
  berf = nan(num_frames,1); sinrf = nan(num_frames,1);
  offf = nan(num_frames,1); af = nan(num_frames,1);
  for fr = 1:num_frames
   try
    reset(ch);
    bits = randi([0 1], N*k,1);
    s    = qammod(bi2de(reshape(bits,k,[])','left-msb'),M,'UnitAveragePower',true);
    u    = idfnt(s,N);
    fcp=[fmcw_t(end-CPFMCWLen+1:end); fmcw_t];  dcp=[u(end-cp_len+1:end); u];
    tx=[zc;fcp;dcp]; nf=length(tx); tx=[zeros(GUARD_PRE,1);tx;zeros(GUARD_LEN,1)];
    txf = ch(tx);

    frame_len=length(tx); bl=N+cp_len; nb=ceil((frame_len+max(D_vec)+2*bl)/bl);
    bs=zeros(nb*bl,1);
    for b=1:nb
        bb=randi([0 1],N*k,1);
        bp=idfnt(qammod(bi2de(reshape(bb,k,[])','left-msb'),M,'UnitAveragePower',true),N);
        bs((b-1)*bl+1:b*bl)=[bp(end-cp_len+1:end);bp];
    end
    echo=zeros(size(txf)); ob=randi([1,bl])+max(D_vec);
    for t=1:4, echo=echo+alpha_vec(t)*exp(1j*2*pi*rand)*bs(ob-D_vec(t)+(0:frame_len-1)); end

    sp=mean(abs(txf(GUARD_PRE+1:GUARD_PRE+nf)).^2); sn=sqrt(sp/SNR_linear/2);
    rx=txf+echo+sn*(randn(size(txf))+1j*randn(size(txf)));

    [ac,lg]=xcorr(rx,zc); am=abs(ac); [mx,I]=max(am); lo=max(1,I-SYNC_SEARCH);
    fi=find(am(lo:I)>=0.5*mx,1,'first'); si=max(1,lg(lo+fi-1)+1);
    if si<1 || (si+nf-length(zc))>length(rx), continue; end
    offf(fr) = si - (GUARD_PRE+1);

    p=si+length(zc);
    rf=rx(p+CPFMCWLen : p+CPFMCWLen+FMCWLength-1);
    p=p+length(fcp);
    rd=rx(p+cp_len : p+cp_len+N-1);

    hi=ifft(fft(rf)./fmcw_f); hg=zeros(N,1); cl=min([length(hi),N,channel_taps+10]);
    hg(1:cl)=hi(1:cl); hg(end-CIR_PRE+1:end)=hi(end-CIR_PRE+1:end);
    He=fft(hg);

    W=conj(He)./(abs(He).^2+1/SNR_linear+P_echo);
    sh=dfnt(ifft(fft(rd).*W),N);

    a  = (s'*sh)/(s'*s);                 % measured scalar gain
    r  = sh - a*s;                       % everything else
    af(fr) = abs(a);
    sinrf(fr) = 10*log10(abs(a)^2*mean(abs(s).^2)/mean(abs(r).^2));

    rs=qamdemod(sh,M,'UnitAveragePower',true); rb=de2bi(rs,k,'left-msb')';
    berf(fr)=sum(bits~=rb(:))/(N*k);
   catch
    continue;
   end
  end
  ok=~isnan(berf);
  fprintf('===== %d-QAM, SNR %d dB, %d valid frames =====\n', M, SNR_dB, sum(ok));
  fprintf('  overall BER            : %.3e\n', mean(berf(ok)));
  fprintf('  frames with BER = 0    : %.1f %%\n', 100*mean(berf(ok)==0));
  fprintf('  frames with BER > 0.01 : %.1f %%  (they carry %.1f %% of all errors)\n', ...
      100*mean(berf(ok)>0.01), 100*sum(berf(ok&berf>0.01))/sum(berf(ok)));
  q=quantile(berf(ok),[0.5 0.9 0.99 1]);
  fprintf('  per-frame BER  median %.2e | p90 %.2e | p99 %.2e | max %.2e\n', q(1),q(2),q(3),q(4));
  fprintf('  measured gain  alpha   : mean %.4f, min %.4f\n', mean(af(ok)), min(af(ok)));
  fprintf('  measured SINR          : mean %.1f dB | median %.1f dB | p10 %.1f dB | min %.1f dB\n', ...
      mean(sinrf(ok)), median(sinrf(ok)), quantile(sinrf(ok),0.1), min(sinrf(ok)));
  fprintf('  sync offset            : %s\n', mat2str(unique(offf(ok)).'));
  bad = ok & berf>0.01;
  if any(bad)
      fprintf('  BAD frames: SINR mean %.1f dB, alpha mean %.4f, offsets %s\n', ...
          mean(sinrf(bad)), mean(af(bad)), mat2str(unique(offf(bad)).'));
  end
  fprintf('\n');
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
