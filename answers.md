# Answers

## Hakem 1, Yorum 1.1

> We thank the reviewer for these references. We agree that generating an FMCW waveform within the OCDM framework is not new and we did not intend to claim it; the misleading wording has been removed, and Section II-C now presents it as a known property, citing [R1]–[R4]. Our contribution is the frame design: the FMCW block serves both as the radar waveform, accumulated over consecutive frames, and as the pilot used to equalize the OCDM payload, so the communication link carries no pilot overhead of its own. We do not claim time division itself to be new; it is what makes this dual use possible, since a chirp in its own block requires neither the guard bands and sidelobe cancellation nor the cyclic index shifting needed when the chirp shares the symbol with data [R1]. Its cost, the time overhead of the dedicated block, is now stated explicitly.


## Hakem 1, Yorum 1.2 — OTFS ve AFDM

> We thank the reviewer for this suggestion. Section I now acknowledges both waveforms: OTFS, which multiplexes symbols in the delay-Doppler domain [otfs_hadani], [17] and attains full diversity at the cost of two-dimensional equalization and frame-level processing, and AFDM, which contains OFDM and OCDM as special cases and whose robustness rests on designing the chirp parameters c1 and c2 [6], [R3]. We study OCDM because it is the special case in which these parameters are fixed rather than designed: nothing has to be matched to the channel, the receiver keeps the one-tap equalization of OFDM, and each subchirp sweeps the whole bandwidth exactly once, which is precisely the FMCW waveform used for sensing.

Eklenecek kaynak:

```bibtex
@INPROCEEDINGS{otfs_hadani,
  author={Hadani, Ronny and Rakib, Shlomo and Tsatsanis, Michail and Monk, Anton and Goldsmith, Andrea J. and Molisch, Andreas F. and Calderbank, Robert},
  booktitle={Proc. IEEE Wireless Commun. Netw. Conf. (WCNC)},
  title={Orthogonal Time Frequency Space Modulation},
  year={2017},
  pages={1--6},
  doi={10.1109/WCNC.2017.7925924}}
```


## Hakem 1, Yorum 1.3 — R3 ile ilişki

> We thank the reviewer for this observation; the relation is direct. The FMCW block of the proposed frame is the K = 1 case of the AFDM-FMCW equivalence established in [R3]; since the radar index m_r = 0 is used, the c2-dependent phase vanishes and the two chirps coincide. The dedicated block also corresponds to the full-pilot configuration of [R3], the difference being that Doppler is obtained across consecutive frames rather than from the chirp periods within a single symbol, at the cost of the time overhead that [R3] attributes to time-division designs.


## Hakem 1, Yorum 1.4 — Kanal kestirimi

> We thank the reviewer for this remark. Section II-D now refers to [X], where the estimator used here is described: the least-squares estimate obtained from the known pilot spectrum is transformed to the delay domain, truncated beyond the channel delay spread, and zero-padded before being transformed back, which also maps it from the N_F-point grid of the FMCW block onto the N-point grid of the payload. Since the procedure is standard, we keep the description in words and refer to [X] for the corresponding equations.

Makalede denklem yazılmayacak, yalnızca atıf verilecek.

```bibtex
@ARTICLE{1033876,
  author={Coleri, S. and Ergen, M. and Puri, A. and Bahai, A.},
  journal={IEEE Transactions on Broadcasting}, 
  title={Channel estimation techniques based on pilot arrangement in {OFDM} systems}, 
  year={2002},
  volume={48},
  number={3},
  pages={223-229},
  doi={10.1109/TBC.2002.804034}}
```


## Hakem 1, Yorum 1.5 — Denklem (10) düzeltmesi

Cevap yazılmayacak; yalnızca denklem düzeltilecek.

Mevcut:

```latex
\hat{\mathbf{u}} = \mathbf{F}_N^{-1} \boldsymbol{\Theta}_2 \mathbf{F}_N \boldsymbol{\Theta}_1 \hat{\mathbf{t}}_{\text{Payload}}
```

Yeni:

```latex
\hat{\mathbf{u}} = \boldsymbol{\Theta}_2 \mathbf{F}_N \boldsymbol{\Theta}_1 \mathbf{F}_N^{-1} \hat{\mathbf{t}}_{\text{Payload}}
```

Gerekçe: (9)'dan çıkan $\hat{\mathbf{t}}_{\text{Payload}}$ frekans alanındadır; DFnT ise zaman alanındaki vektöre uygulanır. Bu sıralama MATLAB alıcısıyla da birebir uyuşuyor. Fig. 2'de IFFT bloğu MMSE ile $\boldsymbol{\Theta}_1$ arasına alınacak.


## Hakem 1, Yorum 1.6 — Senaryo C

> The two scenarios were kept separate in order to isolate the individual impairments, so that the degradation caused by the sensing echo can be distinguished from the one caused by Doppler spread. A combined scenario is indeed straightforward within the same model, but it could not be included because of the page limit of the conference format; this is now stated in Section III.


## Hakem 1, Yorum 1.7 — LTV kanal

> The proposed receiver assumes the channel to be quasi-static over one frame. Under this assumption, the estimate obtained from the FMCW block remains valid for the subsequent payload, and one-tap frequency-domain equalization is sufficient. For the numerology considered here (f_c = 3.5 GHz, Δf ≈ 39 kHz), the channel stays underspread even at 500 km/h, with τ_max·f_d ≈ 2×10⁻³. At this velocity, the inter-carrier interference due to the time variation within a block remains below −22 dB, whereas the channel aging between the FMCW block and the payload reaches about −15 dB and thus constitutes the dominant error. Section II-D now states this assumption together with these figures.


## Hakem 2, Yorum 2.1 — TDM ve süperpozisyon

Not: Aşağıdaki [R1], Hakem 2'nin kendi raporundaki numaralandırmayla Tagliaferri vd. (IEEE TWC, 2024).

> We thank the reviewer for this recommendation. [R1] has been added to Section I, and the choice of a time-division frame is now motivated in Section II-A. Superimposing the sensing and communication waveforms couples the two functions through a power split and calls for interference cancellation at the receiver, and it therefore increases the design complexity. The proposed frame keeps the two functions separate in time, so no cancellation is required, and the FMCW block additionally serves as the channel-estimation pilot of the payload. The cost of this choice is the time overhead of the dedicated block, and this is now stated explicitly.

Eklenecek kaynak:

```bibtex
@ARTICLE{tagliaferri_dual_domain,
  author={Tagliaferri, Dario and Mizmizi, Marouan and Mura, Silvia and Linsalata, Francesco and Scazzoli, Davide and Badini, Damiano and Magarini, Maurizio and Spagnolini, Umberto},
  journal={IEEE Trans. Wireless Commun.},
  title={Integrated Sensing and Communication System via Dual-Domain Waveform Superposition},
  year={2024},
  volume={23},
  number={5},
  pages={4284--4299},
  doi={10.1109/TWC.2023.3316888}}
```


## Hakem 2, Yorum 2.2 — Fig. 3: 16-QAM, düşük hız, OFDM'in hıza duyarsızlığı, renkler

### (a) 16-QAM in Fig. 3(a)

> We thank the reviewer for this observation. The gain of OCDM over OFDM is a diversity gain, and a diversity gain changes the slope of the BER curve rather than shifting it. In an uncoded system with a fixed constellation, each OFDM symbol occupies a single subcarrier and is lost whenever that subcarrier falls into a deep fade, so the diversity order remains one however many resolvable paths the channel provides, whereas OCDM spreads every symbol over the whole bandwidth and therefore collects the multipath diversity. To verify that this is a property of the waveforms rather than of the echo or of the channel estimator, we simulated both waveforms over the static channel of Table I with perfect channel state information and MMSE frequency-domain equalization. The measured slopes differ accordingly: the BER of OFDM falls by about a factor of three per 5 dB, that is, inversely with SNR, whereas that of OCDM falls far more steeply. The corresponding OCDM-to-OFDM BER ratio is 21 and 1.5 x 10^3 for QPSK at 15 and 20 dB, and 0.9, 2.1, 15 and 187 for 16-QAM at 15, 20, 25 and 30 dB. Since 16-QAM requires about 6 dB more SNR than QPSK to reach the same BER, at a common SNR it operates in the region of its own curve where the two slopes have not yet separated. Compared at equal BER rather than at equal SNR, the advantage is of the same order for both constellations, differing by at most a factor of three. The 16-QAM advantage is therefore not absent; it appears at higher SNR, which is consistent with Fig. 3(a), where the two 16-QAM curves begin to separate towards the right-hand edge.

### (b) Düşük hızda OCDM davranışı ve "OFDM statik kanalda optimaldir"

> The reviewer is correct that OFDM is optimal for a static multipath channel in the capacity sense, that is, with water-filling and coding across subcarriers. This optimality does not carry over to the uncoded, fixed-constellation bit error rate reported here, where the relevant quantity is the diversity order. The perfect-CSI results quoted above give a diversity order of one for OFDM and of approximately four, the number of resolvable paths of the channel of Table I, for OCDM. The low-velocity behaviour of Fig. 3(b) therefore reflects a property of the waveform and not an artefact of the simulation setup.
>
> The reviewer's remark nevertheless led us to re-examine the simulation, and we found that the original Fig. 3(b) had not been produced with the parameters listed in Table I, and that the simulation code contained a few errors. We have corrected these and recomputed Fig. 3(b) with both waveforms evaluated at the parameters of Table I and with a substantially larger number of channel realizations. In the recomputed figure, OCDM attains a lower BER than OFDM at every velocity considered, by factors between 31 and 2.1 x 10^3 for QPSK and between 2.6 and 12 for 16-QAM.

### (c) OFDM'in hıza duyarsızlığı

> This behaviour is expected at the subcarrier spacing considered in this work. With the 20 MHz bandwidth and the 512 subcarriers of Table I, the subcarrier spacing is 39.1 kHz, so that the maximum Doppler shift at 500 km/h and 3.5 GHz, approximately 1.6 kHz, corresponds to about 4% of the subcarrier spacing and the resulting inter-carrier interference remains below -22 dB. Doppler therefore does not appreciably destroy subcarrier orthogonality in this configuration, and the degradation of both waveforms over the velocity range is governed by the accuracy of the channel estimate rather than by inter-carrier interference. The stronger degradation that the reviewer expects appears at narrower subcarrier spacings, for instance the 15 kHz numerology referred to in Section I.

### (d) Renkler

> We thank the reviewer for this suggestion, which we have adopted. In the revised Fig. 3 the colour indicates the waveform (blue for OCDM, red for OFDM) and the marker indicates the modulation order (filled circle for QPSK, open square for 16-QAM).


## Hakem 2, Yorum 2.3 — Fig. 4: OFDM menzil kestirimi

> We thank the reviewer for this remark. In a monostatic configuration the base station knows the symbols it has transmitted, and it could in principle use the entire reflected signal, including the data symbols, for range estimation; this is the situation the reviewer refers to, and under that assumption OFDM does indeed achieve excellent ranging performance. In a practical deployment, however, and particularly in a scenario serving a large number of users, the base station does not retain its transmitted data symbols for the interval required by the sensing processing, since doing so would be inefficient. For this reason the sensing processing in this work relies on deterministic signals only, for both waveforms: the pilot subcarriers in the case of OFDM, and the FMCW block in the case of the proposed OCDM-FMCW frame. The comparison in Fig. 4 is therefore carried out under the same assumption for both waveforms.
>
> The range performance of OFDM reported in Fig. 4 follows from the ambiguity properties of its deterministic sensing resource, which are shown in Fig. 5(a): the pilot subcarriers form a comb in frequency, and the resulting periodicity of the sensing waveform gives rise to the range-ambiguity lobes visible in that figure. This is precisely why the ambiguity function analysis was included. The advantage of the proposed frame is accordingly not that OFDM is unable to estimate range, but that its sensing waveform is deterministic and data-independent, has a constant envelope, requires no division by the transmitted data and hence no associated noise enhancement, and simultaneously serves as the channel-estimation pilot of the payload.
