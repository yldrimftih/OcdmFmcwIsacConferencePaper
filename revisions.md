# Revizyon Notları — OCDM-FMCW ISAC Konferans Makalesi

Gönderilen sürüm: v1.12.0 (commit `d534d8d`, 2026-06-10)

---

## Hakem 1

### Yorum 1.1 — Katkı iddiası ve eksik atıflar (OCDM-FMCW eşdeğerliği)

**Hakemin yorumu:**

> The article claims to be the first in utilising the so-called OCDM-FMCW approach in which the OCDM modulator structure is exploited to generate FMCW signal suited for radar sensing. However, from my own knowledge, there have already existed several papers that show this 'equivalence' between waveforms (and AFDM, see following comment), some even explicitly including the "OCDM-FMCW" naming [R1-R4]. These reference have not been cited and should be carefully integrated into the article, clearly highlighting the differences (if any) to these. Note that this comment does not undermine the technical content, but the contribution claims.

**Hakemin önerdiği kaynaklar:**

- **[R1]** Z. Xie, J. Hu, W. Chen, Y. Xiao, J. Xiang and X. Lai, "An Improved OCDM-FMCW ISAC Waveform With a Cyclically Shifted Dedicated Sensing Subcarrier Index," in *IEEE Wireless Communications Letters*, vol. 15, pp. 2204–2208, 2026.
- **[R2]** Z. Ban, J. Tang, Q. Xie and Y. Li, "OCDM-Based FMCW Waveform Design for FSO Integrated Sensing and Communications," in *Journal of Lightwave Technology*, vol. 43, no. 18, pp. 8718–8728, 15 Sept. 2025.
- **[R3]** J. Zhu et al., "ISAC With Affine Frequency Division Multiplexing: An FMCW-Based Signal Processing Perspective," in *IEEE Transactions on Wireless Communications*, vol. 25, pp. 19725–19739, 2026.
- **[R4]** A. A. Boudjelal, R. Y. Bir, and H. Arslan, "Redefining orthogonal co-existence: A mother waveform framework for DFT-based waveforms," *arXiv preprint arXiv:2503.12676*, 2025.

**Kaynakların okunmuş hali (2026-09-20, `Refs/R1.pdf`, `Refs/R3.pdf`, `Refs/R4.pdf`):**

| | Ne yapıyor | Bizimle örtüşen | Bizden farkı |
|---|---|---|---|
| **R1** (Xie vd., WCL 2026) | OCDM sembolünün **içine** gömülü "dedicated sensing subcarrier" (DSS) + koruma bantları; analog dechirp + LPF + 2D-FFT ile algılama; CP'nin yol açtığı semboller arası frekans süreksizliğini gidermek için DSS indeksini her sembolde bir CP kadar döndürüyor (CSDSSI); veri destekli yan lob girişimi iptali (DASIC); TLS-ESPRIT ile RMSE | OCDM'den FMCW üretme fikri, "OCDM-FMCW" adı, yüksek mobilite vurgusu | Onlarda chirp veriyle **aynı sembolde**; koruma bandı ve yan lob iptali gerekiyor. Bizde ayrı FMCW bloğu var (TDM). Kanal kestiriminden hiç söz etmiyorlar. |
| **R3** (Zhu vd., TWC 2026) | c1 = K/(2N_p), c2 = 0 ile AFDM alt taşıyıcısı = Nyquist örneklenmiş periyodik FMCW; tek sembol içinde K chirp periyodu ile algılama; TF ve DD-DAFT alanında eşleşik filtre | FMCW eşdeğerliği (bizim durumumuz K = 1) | Tek sembollü algılama, DD alanında bağlaşım telafisi. TDM'yi açıkça eleştiriyor. |
| **R4** (Boudjelal vd., arXiv 2025) | SC-IFDM'i "mother waveform" ilan edip OFDM/OCDM/OTFS/AFDM **ve FMCW**'yi tek çatıdan üretiyor; birlikte var olma ve kaynak tahsisi | "DFT tabanlı dalga biçiminden FMCW üretme" genel çerçevesi | Genel çerçeve makalesi; belirli bir ISAC çerçeve tasarımı ve değerlendirmesi değil. |

> **R1'in [9] numaralı kaynağı asıl öncül:** Z. Wan vd., "Orthogonal chirp division multiplexing waveform design for 6G mmWave UAV integrated sensing and communication," IWCMC 2024, pp. 622–627. R1 bu çalışmayı "hereafter referred to as OCDM-FMCW" diye anıyor. Üstelik **UAV ISAC** senaryosu, yani bizim senaryomuzla aynı. Hakem listesinde yok ama mutlaka atıflanmalı; cevapta "ayrıca öncül çalışma [Wan] da eklendi" demek lehimize olur.
>
> **R1'in [8]'i zaten bizde var:** Bouziane, Zegrar, Arslan (OFDM-FMCW, WCL 2025) = `ofdm_fmcw`.
>
> **R2 (FSO) kararı:** İçeriğine girmeye gerek yok, optik kanal için. Ancak hakem listeye koyduğu için **tek bir yan cümleyle atıflanmalı** (ör. "…and also in free-space optical ISAC [R2]"). Atlanırsa hakem "listemdeki R2 nerede?" diye geri dönebilir; maliyeti bir satır.

**BibTeX taslakları** (`references.bib`'e eklenecek; künyeler hakemin verdiği şekliyle, DOI'ler eklenmeli):

```bibtex
@ARTICLE{xie2026improved_ocdm_fmcw,
  author={Xie, Z. and Hu, J. and Chen, W. and Xiao, Y. and Xiang, J. and Lai, X.},
  journal={IEEE Wireless Commun. Lett.},
  title={An Improved {OCDM-FMCW} {ISAC} Waveform With a Cyclically Shifted Dedicated Sensing Subcarrier Index},
  year={2026},
  volume={15},
  pages={2204--2208}}

@ARTICLE{ban2025ocdm_fmcw_fso,
  author={Ban, Z. and Tang, J. and Xie, Q. and Li, Y.},
  journal={J. Lightw. Technol.},
  title={{OCDM}-Based {FMCW} Waveform Design for {FSO} Integrated Sensing and Communications},
  year={2025},
  volume={43},
  number={18},
  pages={8718--8728},
  month=sep}

@ARTICLE{zhu2026afdm_fmcw,
  author={Zhu, J. and others},
  journal={IEEE Trans. Wireless Commun.},
  title={{ISAC} With Affine Frequency Division Multiplexing: An {FMCW}-Based Signal Processing Perspective},
  year={2026},
  volume={25},
  pages={19725--19739}}

@ARTICLE{boudjelal2025mother,
  author={Boudjelal, A. A. and Bir, R. Y. and Arslan, H.},
  title={Redefining Orthogonal Co-Existence: A Mother Waveform Framework for {DFT}-Based Waveforms},
  journal={arXiv preprint arXiv:2503.12676},
  year={2025}}
```

**Değerlendirme:**

- Makalede "first", "to the best of our knowledge", "for the first time" gibi bir ifade **yok**. Geçen "first" kelimeleri yalnızca sıralama için kullanılmış.
- Ancak üç yerde "novel" ifadesi var ve FMCW üretimi OCDM'e özgü bir mekanizma gibi ("natively") sunulmuş. Kaynakçada OCDM tabanlı radar/ISAC çalışması da yok. Hakemin bunu "ilk" iddiası olarak okuması bu yüzden anlaşılır.
- Hakemin itirazı içerik olarak haklı. Bölüm II-C'deki türetim (tek Fresnel indeksi aktif edilince IDFnT'nin LFM chirp üretmesi) OCDM'in bilinen bir özelliği. Bu yüzden katkı olarak sunulamaz.
- Teknik içeriğe değil, yalnızca katkı sunumuna ve atıflara yönelik bir yorum. Metin değişikliğiyle kapatılabilir.
- **Cevap stratejisi:** "Biz ilk olduğumuzu söylemedik" diye savunmaya geçmemek. Teşekkür edip netleştirmek, ifadeleri yumuşatmak, literatürü eklemek ve farkları açıkça yazmak.

**Artık iddia EDİLEMEYECEK olan** (R1, R3, R4 okundu):

- OCDM'in tek alt-chirp'inin FMCW'ye eşdeğer olması ve bundan algılama sinyali üretilmesi. Bu, Wan vd. (IWCMC 2024) ile başlayıp R1'de geliştirilen, R3'te AFDM için genelleştirilen, R4'te ortak çatıya oturtulan bilinen bir sonuç.
- "OCDM-FMCW" adının kendisi.
- OCDM'in FMCW ile yüksek mobilitede ISAC için kullanılması fikri (R1 tam olarak bunu yapıyor).
- Bölüm II-C'deki türetimin katkı olarak sunulması.

**Geriye kalan gerçek farklar** (güçlüden zayıfa):

1. **FMCW bloğunun iletişim için kanal kestirimi pilotu olarak da kullanılması.** R1 kanal kestiriminden hiç söz etmiyor (standart OCDM işleme ve ZF/MMSE varsayıyor); R3'te pilot yalnızca algılama için. Bizde FMCW bloğu LS + DFT yumuşatma ile N_F → N ızgarasına taşınıp veri bloğunun eşitlemesinde kullanılıyor. **En savunulabilir madde budur.** (Not: R3'ün [30] numaralı kaynağı bistatik ortamda "sensing-aided channel estimation" için preamble tabanlı çerçeveden söz ediyor; iddia "ilk" değil, "bu çerçevede" diye kurulmalı.)
2. **TDM ayrımı (ayrı FMCW bloğu) ve sonuçları.** R1'de chirp veriyle aynı sembolde olduğu için koruma bandı, yan lob sızıntısı ve DASIC gerekiyor; ayrıca CP kaynaklı semboller arası frekans süreksizliği bir sorun (CSDSSI bunu çözüyor). Bizim ayrı bloğumuzda veri sızıntısı yok, koruma bandı gerekmiyor; buna karşılık zaman kaybı var. Ayrıca bizim alıcımız blok bazlı dijital işleme (FFT + LS + çerçeveler arası Doppler FFT) yaptığı için R1'in süreksizlik sorunu doğmuyor; bedeli sürekli analog dechirp alımından vazgeçmek.
3. **Değerlendirme kapsamı:** eko girişimi altında uplink BER ve Jakes mobilitede BER'in OFDM ile karşılaştırılması; menzil-Doppler-açı RMSE ve AF analizi. R1 TLS-ESPRIT ile RMSE + BER veriyor, dolayısıyla bu madde tek başına zayıf; ancak eko senaryosu R1'de yok.

> TDM, avantaj olarak değil bilinçli ödünleşim olarak sunulmalı: R3 TDM'yi "zaman kaynağını harcayan, gecikme ekleyen" yaklaşım olarak eleştiriyor, Hakem 2 de süperpozisyonu (Tagliaferri) soruyor. Ayrıntı: Yorum 1.3 ve 2.1, karar K2.

**Makalede yapılacak değişiklikler:**

| Yer | Şu an | Öneri |
|---|---|---|
| `main.tex:57` (özet) | "proposes a **novel** waveform design combining OCDM with FMCW" | "…and investigates a hybrid waveform design that combines OCDM with FMCW…" |
| `main.tex:78` (giriş) | "we propose a **novel** hybrid waveform combining OCDM with FMCW" | "Building on the known equivalence between OCDM subchirps and FMCW waveforms [R1–R4], we investigate a hybrid OCDM-FMCW frame structure…" |
| `main.tex:80` (katkılar) | "Third, a **novel** OCDM-FMCW frame structure…" | "Third, a TDM-based OCDM-FMCW frame in which the FMCW block serves both as the sensing waveform and as the channel-estimation pilot for the OCDM payload is presented." (farklar R1–R4'e göre netleşecek) |
| `main.tex:140` (Bölüm II-C) | "…is **natively** generated within the OCDM framework…" | "As shown in [R1–R4], an FMCW waveform can be generated within the OCDM framework by…" |
| Giriş (yeni paragraf) | OCDM tabanlı radar/ISAC literatürü yok | OCDM–FMCW eşdeğerliği, R1–R4, AFDM-ISAC çalışmaları, ardından tek cümleyle bu çalışmanın farkı |

- **Sayfa sınırı:** Makale şu an tam 6 sayfa. Yeni paragraf için yer açmak gerekebilir. Aday yerler: Bölüm II-B'deki OCDM tekrarı ve Bölüm III'teki uzun parametre tanımları.

**Cevap mektubu taslağı:**

> **Response:** We thank the reviewer for this valuable comment and for pointing out these references. We agree that the equivalence between a single OCDM subchirp and a discrete-time FMCW waveform is well established, and that the term "OCDM-FMCW" has been used in [R1–R4]. It was not our intention to claim priority on this equivalence; however, we acknowledge that the word "novel" in the abstract and introduction may have suggested so. In the revised manuscript, we have (i) removed the novelty claims regarding the OCDM-based FMCW generation, which is now presented in Section II-C as a known property with appropriate citations, (ii) added a paragraph to Section I reviewing [R1–R4] — together with the earlier work of Wan *et al.* [W], in which the OCDM-FMCW concept was originally introduced, and with related AFDM-based ISAC works — and (iii) restated our contributions accordingly. Specifically, our design differs from [R1], [W] in that the FMCW chirp occupies a dedicated block rather than a dedicated subcarrier index within the data-bearing symbol: consequently, no guard bands and no data-aided sidelobe cancellation are required, and the CP-induced inter-symbol frequency discontinuity addressed in [R1] does not arise, since each block is processed independently in the digital domain; the price is the time-resource overhead of the dedicated block, which we now state explicitly. Moreover, in the proposed frame the FMCW block is reused as the channel-estimation pilot of the OCDM payload, which, to our knowledge, is not considered in [R1], [R3], [W]. Finally, with respect to [R3], our FMCW block corresponds to the K = 1 case of the AFDM-FMCW equivalence, as now discussed in Section II-C.

**Açık işler:**

- [x] R1–R4'ün tam künyelerini hakem raporundan al
- [x] R1, R3, R4'ü oku; farkları çıkar (R2 okunmadı: FSO, içeriğine girilmeyecek, yalnızca atıflanacak)
- [ ] Wan vd. (IWCMC 2024) künyesini bul ve `references.bib`'e ekle — OCDM-FMCW'nin öncül çalışması
- [ ] R1–R4 için DOI'leri bul, BibTeX'i tamamla (R1: 10.1109/LWC.2026.3672740; R3'ün tam yazar listesi: Zhu, Tang, Yi, Yin, Ni, Liu, Wei, Arslan)
- [ ] Cevap mektubundaki [difference 1–3] alanlarını doğrulanmış içerikle doldur
- [ ] Girişe OCDM-radar/ISAC ve AFDM literatür paragrafını ekle (Yorum 1.2 ile birlikte kurgulanacak)
- [ ] `main.tex:57, 78, 80, 140` ifadelerini güncelle
- [ ] `references.bib`'e R1–R4 ve AFDM kaynaklarını ekle
- [ ] Sayfa sınırını kontrol et; gerekirse yer aç

---

### Yorum 1.2 — OTFS ve AFDM'in girişte anılmaması

**Hakemin yorumu:**

> The introduction well explains the need for alternative waveforms other than OFDM, and suggests OCDM as a close alternative with good performance and closeness to OFDM. However, given this narrative, it is unclear why other alternative such as OTFS and AFDM (especially given that AFDM is also a chirp-based waveform, a directly generalisation which has OCDM as a subcase) is not mentioned. At least, while the scoping of the article with OCDM can be understood as a special case study, the other waveforms should be acknowledged, with key differences and comparisons highlighted in the introduction with appropriate references. Then, the reasoning for choosing OCDM should close the discussion.

**Değerlendirme:**

- Hakem haklı. Girişte OFDM'in zayıflıklarından doğrudan OCDM'e geçiliyor; OTFS ve AFDM hiç anılmıyor.
- İlginç bir detay: kaynakçada zaten bir OTFS-ISAC makalesi (`about_jakes_model`, Marchese vd.) ve bir AFDM-ISAC makalesi (`ofdm_drawbacks`, Yin vd. "From OFDM to AFDM") var. Ama ikisi de başka amaçlarla atıflanmış: biri Jakes modeli, diğeri OFDM'in ICI'ı için. Hakem bunu fark etmiş olabilir.
- İstenen: simülasyon değil, **girişte metin**. Yani (i) OTFS ve AFDM'i tanıt, (ii) temel farkları ve karşılaştırmayı kaynaklarla ver, (iii) OCDM'i neden seçtiğini gerekçelendirerek paragrafı kapat.
- Yorum 1.1 ile birlikte **tek bir literatür paragrafı** olarak kurgulanmalı: OFDM → OTFS → AFDM (OCDM özel durumu) → OCDM/AFDM-FMCW çalışmaları [R1–R4] → bu çalışmanın farkı ve OCDM gerekçesi.

**Dalga biçimlerinin temel farkları** (paragrafın iskeleti; kaynaklarla doğrulanacak):

| | OFDM | OTFS | AFDM | OCDM |
|---|---|---|---|---|
| Modülasyon alanı | Zaman-frekans (alt taşıyıcı) | Gecikme-Doppler (ISFFT + Heisenberg) | Affine Fourier (DAFT, chirp parametreleri c1, c2) | Fresnel (DFnT) |
| Çift seçici kanalda çeşitleme | Yok (ICI) | Tam çeşitleme | c1 maksimum Doppler'e göre ayarlanınca tam çeşitleme | Genelde tam değil (c1 sabit) |
| Alıcı karmaşıklığı | Düşük (tek-tap FDE) | Yüksek (2D DD eşitleme, MP/iteratif) | Orta | Düşük (FFT + faz çarpımı, tek-tap FDE) |
| Gecikme/çerçeve | Sembol bazlı | Çerçeve bazlı (M×N), gecikmesi yüksek | Sembol bazlı | Sembol bazlı |
| Pilot yükü | Comb/blok pilot | Koruma bölgeli gömülü pilot | Gömülü chirp pilot + koruma | Blok pilot |
| OFDM ile uyum | — | OFDM üstüne ön-kodlama olarak | OFDM (c1=c2=0) ve OCDM özel durumları | IDFnT = faz × IFFT × faz |
| Radar/FMCW ile ilişki | — | DD alanı radar parametreleriyle doğal eşleşir | Chirp tabanlı; FMCW işleme mümkün [R3] | Tek alt-chirp = tam bantlı tek LFM taraması (FMCW) |

**OCDM'i seçme gerekçesi** (paragrafı kapatacak argümanlar):

1. **Uygulama kolaylığı:** OCDM, IFFT ve iki köşegen faz çarpımıyla gerçekleşir. CP'li blok yapısı ve tek-tap FDE korunur, yani OFDM alıcı-vericilerine en az değişiklikle eklenir. OTFS'nin 2D gecikme-Doppler işleme ve çerçeve gecikmesine göre çok daha basit.
2. **FMCW'nin doğrudan elde edilmesi:** OCDM'in sabit chirp oranı (c1 = 1/(2N)) sayesinde her alt-chirp, bir sembol süresince tüm bandı tek kez tarayan standart bir FMCW chirp'idir. AFDM'de c1 kanalın Doppler yayılımına göre ayarlandığından alt-chirp'ler bandı birden fazla kez sarabilir ve klasik FMCW işlemesi doğrudan uygulanamayabilir. (Bu nokta R3 okunarak doğrulanmalı.)
3. **Kapsam:** OCDM, AFDM'in özel bir durumu olduğundan önerilen çerçeve yapısı doğrudan AFDM'e genişletilebilir. Bu, gelecek çalışma olarak belirtilecek.

> ⚠️ **Dikkat:** Gerekçe "OCDM, Doppler'e AFDM/OTFS'den daha dayanıklı" üzerine **kurulmamalı**. AFDM literatürü (Bemani vd.) OCDM'in çift seçici kanalda genelde tam çeşitleme elde edemediğini gösteriyor. Kendi Fig. 3(b)'miz de OCDM'in yüksek hızda (~300–450 km/s üstü) bozulduğunu gösteriyor. Bu yüzden özet, giriş ve sonuçtaki "superior Doppler resilience" ifadeleri "OFDM'e kıyasla" diye sınırlandırılmalı. Başlıktaki "High-Mobility" vurgusu da bu çerçevede gözden geçirilmeli.

**Yazarın OCDM gerekçeleri ve değerlendirmesi:**

Yazarın savunması:

1. OCDM, AFDM'in özel bir hali. AFDM yoğunlukla PLS çalışmalarında kullanılıyor; özellikle c2'nin sağladığı serbestlik (DoF) buna olanak tanıyor. Bu sebeple sabit bir dalga biçimi kullanıldı.
2. OTFS, OCDM'den daha karmaşık. OCDM ise OFDM'e yalnızca chirp fazı eklenerek oluşturulabiliyor.

*Gerekçe 1 — bu haliyle zayıf, yeniden kurulmalı:*

- **Olgu olarak tartışmaya açık:** AFDM'in asıl motivasyonu, c1'i maksimum Doppler'e göre ayarlayarak çift seçici kanalda tam çeşitleme elde etmek (Bemani vd.). AFDM-ISAC literatürü de geniş; hakemin kendisi R3'ü verdi. "AFDM çoğunlukla PLS'de kullanılıyor" demek itiraza açık.
- **Yanlış parametre:** c2, zaman alanındaki chirp eğimini ve Doppler performansını değiştirmez; PLS ve indeks modülasyonu çalışmalarının kullandığı serbestlik budur. Hakemin asıl sorusu "yüksek mobiliteye odaklanıyorsan neden c1'i ayarlanabilen AFDM değil de c1'i sabit olan OCDM?" c2 üzerinden kurulan argüman buna cevap vermiyor.
- **Mantık bağı zayıf:** "AFDM PLS'de kullanılıyor → sabit dalga biçimi kullandım" arasındaki bağ zayıf.
- **Altındaki fikir güçlü:** Sabit ve kanaldan bağımsız bir dalga biçimi istemek iyi bir argüman, yalnızca doğru parametre (c1) üzerinden kurulmalı:
  - AFDM'de c1'in maksimum Doppler'e göre ayarlanması Doppler bilgisi ya da geri besleme gerektirir. Üstelik chirp eğimini, dolayısıyla algılama dalga biçimini değiştirir. Monostatik algılamada hedefler farklı hızlarda olduğundan, iletişim kanalına göre ayarlanmış bir c1'in radar açısından anlamı da yok.
  - OCDM'de c1 = 1/(2N) olduğu için her alt-chirp bandı tam olarak **bir kez** tarar, yani standart bir FMCW chirp'idir. AFDM'de c1 büyüdükçe alt-chirp bandı bir sembol içinde birden fazla kez sarar (R3'te teyit edilecek).
  - c2'nin ek serbestliğinin literatürde ağırlıkla PLS ve indeks modülasyonu için kullanıldığı, ana argüman olarak değil destekleyici bir yan not olarak, kaynaklarla verilebilir ("beyond the scope of this work").
- **Önerilen kurgu:** OCDM, AFDM'in c1 = c2 = 1/(2N) ile sabitlenmiş özel hali. Bu sayede kanaldan bağımsız, ayar gerektirmeyen ve her alt-chirp'i standart bir FMCW olan bir dalga biçimi elde ediliyor.

*Gerekçe 2 — doğru ve standart, iki inceltmeyle:*

- **Karmaşıklığı alıcı tarafında vurgula:** OTFS de ISFFT/SFFT ön-son işlemiyle OFDM modemi üzerine kurulabiliyor; bu yüzden "OFDM ile uyumlu olmak" tek başına OCDM'e özgü değil. Asıl fark alıcıda: OTFS gecikme-Doppler alanında koruma bölgeli pilot, 2 boyutlu eşitleme (MP/LMMSE) ve çerçeve düzeyinde gecikme gerektirir. OCDM ise blok başına O(N log N) karmaşıklıkta, tek-tap FDE ile çalışır.
- **"Sadece chirp fazı" AFDM için de geçerli:** DAFT = Λc2·F·Λc1 de OFDM'e iki faz çarpımı eklemekten ibaret. Bu argüman OCDM'i yalnızca OTFS'ye karşı ayırır; AFDM'e karşı ayrım Gerekçe 1'deki "sabit c1 + tek taramalı FMCW" argümanından gelmeli.

*Genel çerçeve:* İki gerekçe birlikte bir **ödünleşim (trade-off)** olarak sunulmalı. OTFS ve AFDM, daha yüksek karmaşıklık veya kanala uyarlama pahasına mobilitede daha iyi performans verir. OCDM düşük karmaşıklık, sabit dalga biçimi ve doğrudan elde edilen FMCW sunar. "OCDM mobilitede daha iyi" gibi bir iddia hem literatürle hem Fig. 3(b) ile çelişir; savunmada hiçbir şekilde ima edilmemeli.

**Giriş paragrafı taslağı** (Yorum 1.1 ile birleşik; `[...]` atıflar doğrulanacak):

> To overcome these limitations, several alternative waveforms have been investigated for high-mobility ISAC. Orthogonal time frequency space (OTFS) modulation multiplexes information in the delay-Doppler domain, achieving full time-frequency diversity in doubly dispersive channels and a natural match to radar parameters [Hadani, Gaudio], at the cost of two-dimensional delay-Doppler equalization, frame-level latency and guard-band pilot overhead [Raviteja]. Affine frequency division multiplexing (AFDM) employs chirp subcarriers generated by the discrete affine Fourier transform, whose chirp parameter can be tuned to the maximum Doppler shift of the channel to attain full diversity, and includes both OFDM and OCDM as special cases [Bemani, Rou]. Owing to their chirp-based structure, the equivalence of OCDM and AFDM subchirps to FMCW waveforms has recently been exploited for ISAC [R1–R4]. In this work, we focus on OCDM as a special case of AFDM for two reasons: first, it retains the FFT-based, CP-aided block processing and one-tap equalization of OFDM, requiring minimal modifications to existing transceivers; second, its fixed chirp rate makes each subchirp a single full-band linear frequency sweep, i.e., a standard FMCW chirp, so that the sensing waveform can be generated by the same modulator without channel-dependent parameter tuning. Unlike [R1–R4], [**difference — Yorum 1.1'den**].

**Cevap mektubu taslağı:**

> **Response:** We thank the reviewer for this constructive suggestion. We agree that OTFS and AFDM are important alternatives for high-mobility ISAC and should be acknowledged. In the revised manuscript, Section I now (i) introduces OTFS, which multiplexes information in the delay-Doppler domain and achieves full diversity in doubly dispersive channels at the cost of higher receiver complexity, frame-level latency and pilot guard overhead; (ii) introduces AFDM as a chirp-based generalization that includes both OFDM and OCDM as special cases and achieves full diversity by tuning its chirp parameter to the channel's maximum Doppler; and (iii) concludes with our motivation for adopting OCDM as a special case study, namely its OFDM-compatible, low-complexity block processing and the fact that its fixed chirp rate makes each subchirp a standard full-band FMCW chirp. Since OCDM is a special case of AFDM, extending the proposed frame structure to AFDM is identified as future work in the revised Conclusion. We have also revised the claims on Doppler resilience to state that they are relative to OFDM.

**Aday kaynaklar** (hepsi künye ve içerik olarak doğrulanacak):

- R. Hadani et al., "Orthogonal time frequency space modulation," *IEEE WCNC*, 2017.
- L. Gaudio, M. Kobayashi, G. Caire, G. Colavolpe, "On the effectiveness of OTFS for joint radar parameter estimation and communication," *IEEE Trans. Wireless Commun.*, 2020.
- P. Raviteja, K. T. Phan, Y. Hong, "Embedded pilot-aided channel estimation for OTFS in delay–Doppler channels," *IEEE Trans. Veh. Technol.*, 2019.
- A. Bemani, N. Ksairi, M. Kountouris, "Affine frequency division multiplexing for next generation wireless communications," *IEEE Trans. Wireless Commun.*, 2023.
- A. Bemani, N. Ksairi, M. Kountouris, "Integrated sensing and communications with affine frequency division multiplexing," *IEEE Wireless Commun. Lett.*, 2024.
- H. S. Rou et al., "From orthogonal time–frequency space to affine frequency-division multiplexing: A comparative study of next-generation waveforms for integrated sensing and communications in doubly dispersive channels," *IEEE Signal Process. Mag.*, 2024.
- Kaynakçada zaten var: `ofdm_drawbacks` (Yin vd., OFDM→AFDM ISAC) ve `about_jakes_model` (Marchese vd., OTFS ISAC). Bunlar bu paragrafta da atıflanabilir.

**Açık işler:**

- [ ] Aday kaynakların künyelerini ve içeriklerini doğrula; BibTeX'e ekle
- [ ] R3'ü oku: AFDM alt-chirp'lerinin FMCW olarak nasıl işlendiğini kontrol et (gerekçe 2'nin doğruluğu buna bağlı)
- [ ] Birleşik literatür paragrafını girişe ekle (Yorum 1.1 + 1.2)
- [ ] "Superior Doppler resilience" ifadelerini "relative to OFDM" diye sınırla (özet `main.tex:59`, sonuç `main.tex:385`, Bölüm IV-A-2 `main.tex:262`)
- [ ] Sonuç bölümüne AFDM'e genişletmeyi gelecek çalışma olarak ekle
- [ ] Sayfa bütçesi: birleşik paragraf yaklaşık 12–15 satır tutar; yer açılacak yerleri belirle

---

### Yorum 1.3 — R3 (AFDM-FMCW) bulgularıyla ilişki

**Hakemin yorumu:**

> Linking to the above, [R3] listed above includes "AFDM-FMCW", and since it is known that OCDM is a special subcase (as is OFDM) of the AFDM which has parametrisable chirps, instead of fixed chirps of OCDM - I wonder if there are any relations to the findings that paper. If so, the authors should acknowledge.

**R3 hakkında bilinenler** (arXiv 2511.12308v1 üzerinden okundu; yayımlanmış TWC sürümüyle karşılaştırılıp teyit edilmeli):

- Yazarlar: J. Zhu, Y. Tang, C. Yi, H. Yin, Y. Ni, F. Liu, Z. Wei, H. Arslan. (Yin ve Liu, kaynakçamızdaki `ofdm_drawbacks` makalesinin de yazarları.)
- **Ana sonuç:** c1 = K/(2N) = 1/(2N_p) ve c2 = 0 seçilince AFDM'in 0. alt taşıyıcısı, N_p örnekte bandı tam **bir kez** tarayan ve sembol içinde K kez tekrarlanan, Nyquist örneklenmiş bir FMCW chirp dizisine dönüşüyor.
- **Algılama yapısı:** Tek AFDM sembolü içinde yapılıyor. N_p × K matrisi hızlı zaman × yavaş zaman olarak kullanılıyor, yani Doppler bilgisi aynı sembolün içindeki K chirp periyodundan geliyor. Pilot yükü (PO) 0 (tamamen veri), 0.5 ve 1 (tek pilot alt taşıyıcı, geri kalanı koruma) olarak inceleniyor.
- **TDM eleştirisi:** Girişte açıkça "time-division approaches inevitably waste temporal resources and introduce additional latency" deniyor.
- **İki algoritma:** TF alanında eşleşik filtre (TFMF, O(N log N)) ve DD-DAFT alanında eşleşik filtre (DDMF, O(N²)). TFMF, gecikme-Doppler bağlaşımını telafi etmediği için yüksek Doppler'de bozuluyor; DDMF bağlaşımı telafi ediyor ve Doppler'den etkilenmiyor.
- **Menzil-Doppler bağlaşımı:** Belirsizlik fonksiyonu analizinde "a large Doppler shift can induce an apparent delay offset, a fundamental characteristic of chirp-based radar signals" deniyor.
- **OCDM hakkında:** Girişte AFDM'in yüksek mobilitede "surpassing competing schemes such as OCDM" olduğu söyleniyor. Fig. 6'da OCDM c1 = c2 = 1/(2N) ile tanımlı. Doppler'in olmadığı ve K = 1 olan durumda OCDM, OFDM ve AFDM aynı performansı veriyor. OCDM, DDMF altında kötü sonuç veriyor, çünkü DDMF c2 = 0'ın getirdiği faz eşleşmesine dayanıyor.
- **Parametreler:** 79 GHz, 15 kHz alt taşıyıcı aralığı, N = 512, K = 8, N_p = 64.

**Bizim çalışmamızla ilişkiler:**

1. **Bizim FMCW bloğumuz, R3'ün K = 1 özel durumu.** Kodda `radar_idx = 1` yani m_r = 0. Bu durumda Θ2(0,0) = 1 olduğundan c2'nin hiçbir etkisi kalmıyor ve t_FMCW(q) = e^{jπ/4} e^{−jπq²/N_F} oluyor. Bu, c1 = 1/(2N_F) ile AFDM'in 0. alt taşıyıcısının ta kendisi: bandı bir kez tarayan tek bir FMCW chirp'i. Yani Bölüm II-C'deki türetim, R3'ün eşdeğerlik sonucunun K = 1 özel durumu. Bu açıkça belirtilmeli.
2. **Bizim TDM FMCW bloğumuz, R3'ün PO = 1 durumuna karşılık geliyor.** Tek pilot alt taşıyıcı aktif, geri kalan her şey sıfır: saf FMCW sembolü. Fark şu: R3 Doppler'i tek sembol içindeki K periyottan alırken, biz K = 1 kullanıp Doppler'i çerçeveler arası (N_f = 256) yavaş zaman işlemesiyle alıyoruz. Ayrıca aynı bloğu OCDM verisi için kanal kestiriminde de kullanıyoruz.
3. **TDM ödünleşimi.** R3 tek sembollü yapıyla TDM'nin zaman kaybını ve gecikmesini ortadan kaldırıyor. Bizim çerçevemizde veri verimi yaklaşık %35 (1472 örneğin 512'si). Bu, R3'e kıyasla bir sınırlama olarak dürüstçe kabul edilmeli. Karşılığında elde edilenler: algılama ile iletişim arasında karşılıklı girişim yok, alıcı basit (tek-tap FDE), FMCW bloğu kanal kestirimi için de kullanılıyor.
4. **Menzil-Doppler bağlaşımı bizim "thumbtack" iddiamızı doğrudan ilgilendiriyor.** Makalede OCDM-FMCW için "near-ideal, thumbtack-shaped AF" deniyor. Oysa (i) AF figürleri sadece sıfır-Doppler ve sıfır-gecikme kesitleri, (ii) Doppler kesiti dalga biçiminden bağımsız (sadece çerçeve dizisinin toplamı), (iii) algılama simülasyonu blok içi Doppler'i modellemiyor (`PlotRMSE.m:177-191`, sadece çerçeveler arası faz var). R3'ün bulgusuna göre chirp'lerde Doppler görünür bir gecikme kaymasına yol açar. Bizim parametrelerimizde bu kayma ≈ f_d/Δf bin:
   - Δf = 20 MHz / 256 = 78.125 kHz, menzil bini = c/(2B) = 7.5 m
   - v = 35 m/s (simülasyondaki en yüksek hız): f_d ≈ 817 Hz, yaklaşık 0.010 bin, **≈ 0.08 m**
   - v = 500 km/s: f_d ≈ 3.24 kHz, yaklaşık 0.041 bin, **≈ 0.31 m**
   - Raporlanan menzil RMSE tabanları 0.09–0.42 m. Yüksek hızda bağlaşım kayması aynı mertebede olduğu için "ihmal edilebilir" denemez. "Thumbtack" ifadesi kaldırılmalı veya bağlaşım kabul edilip büyüklüğü verilmeli; mümkünse simülasyona blok içi Doppler eklenmeli.
5. **Mobilite iddiası.** R3, AFDM'in yüksek mobilitede OCDM'den üstün olduğunu belirtiyor. Bu, Yorum 1.2'deki uyarıyı destekliyor: Doppler dayanıklılığı iddiaları yalnızca OFDM'e göre yapılmalı.

**Makalede yapılacak değişiklikler:**

- Bölüm II-C: FMCW üretiminin R3'teki AFDM-FMCW eşdeğerliğinin (c1 = 1/(2N_F), K = 1) özel durumu olduğunu, m_r = 0 için c2'nin etkisiz kaldığını bir-iki cümleyle belirt.
- Giriş (birleşik literatür paragrafı): R3'ün tek sembollü AFDM-FMCW algılamasını ve TDM eleştirisini an; bizim tasarımımızı PO = 1, K = 1 durumuna karşılık gelen TDM tabanlı bir alternatif olarak konumlandır.
- Bölüm IV-B-4 (AF analizi): "near-ideal, thumbtack-shaped" ifadesini kaldır veya yumuşat; menzil-Doppler bağlaşımını R3'e atıfla kabul et ve parametrelerimizdeki büyüklüğünü ver.
- Sonuç: R3 tipi tek sembollü algılamanın (K > 1) çerçevemize uyarlanmasını gelecek çalışma olarak ekle.

**Cevap mektubu taslağı:**

> **Response:** We thank the reviewer for this insightful comment. There is indeed a direct relation. [R3] shows that, by setting c1 = K/(2N) and c2 = 0, the zeroth AFDM subcarrier becomes a Nyquist-sampled FMCW chirp that sweeps the bandwidth once every N/K samples. The FMCW block in our design is precisely the K = 1 instance of this equivalence: since the radar index m_r = 0 is used, the c2-dependent phase vanishes and the generated chirp coincides with the zeroth AFDM subcarrier with c1 = 1/(2N_F). Moreover, our dedicated FMCW block corresponds to the full-pilot configuration considered in [R3]. The main differences are that [R3] performs sensing within a single AFDM symbol, extracting Doppler from K chirp periods and allowing data-aided sensing, whereas we adopt a time-division frame in which Doppler is obtained across frames and the FMCW block is additionally reused for channel estimation of the OCDM payload. We acknowledge, as noted in [R3], that the time-division approach incurs additional time-resource overhead. Furthermore, following [R3], we now acknowledge the inherent range-Doppler coupling of chirp waveforms and quantify it for our parameters; accordingly, we have revised the description of the ambiguity function in Section IV-B. These relations are now explicitly stated in Sections I, II-C and IV-B of the revised manuscript.

**Açık işler:**

- [ ] R3'ün yayımlanmış TWC sürümünü oku; arXiv v1'den alınan alıntı ve sonuçları teyit et
- [ ] Bölüm II-C'ye R3 ile K = 1 eşdeğerliğini ekle
- [ ] AF bölümündeki "thumbtack" iddiasını düzelt; bağlaşım büyüklüğünü ekle
- [ ] (Önerilir) Algılama simülasyonuna blok içi Doppler ekle ve RMSE'yi yeniden üret
- [ ] Sonuç bölümüne tek sembollü (K > 1) algılamayı gelecek çalışma olarak ekle

---

### Yorum 1.4 — FMCW pilotuyla kanal kestirimi için açık denklem

**Hakemin yorumu:**

> In Subsection II-D, the authors mention within eq. (9) the channel estimation to happen with the FMCW pilot block and describe this approach is words. An explicit equation or reference on this channel estimation (of \hat{\mathbf{h}}) approach would be appreciated.

**Değerlendirme:**

- Haklı ve kolay bir yorum. Şu an `main.tex:172`'de kestirim tek cümleyle anlatılıyor ("LS estimation from the FMCW pilot block, followed by DFT-based smoothing…"). Denklem ve kaynak eklemek yeterli.
- Kodda yapılan işlem (`OcdmPaperBasedDfntBlockTypeFmcw.m:140-158`), dört adım:
  1. CP'si çıkarılmış FMCW bloğunun N_F noktalı FFT'si
  2. Bilinen chirp spektrumuna eleman eleman bölme (LS)
  3. IFFT ile dürtü yanıtına geçip ilk L_h tap'i tutma ve N'e sıfır doldurma (L_h = min(N_F, N, 25 + 10) = 35 ≤ N_CP^F = 64)
  4. N noktalı FFT ile iletişim ızgarasına geçme
- **Destekleyici bir özellik:** FMCW chirp'inin spektrumu sabit genlikli. Sayısal olarak doğrulandı: N_F = 256 için |P(k)| = √N_F = 16, her k için. Yani LS bölmesi hiçbir alt taşıyıcıda gürültüyü büyütmüyor. Bu, FMCW'yi pilot olarak kullanmanın somut bir avantajı ve makalede tek cümleyle belirtilebilir.

> ⚠️ **Önemli tutarsızlık:** Fig. 3'teki OCDM BER sonuçları **FMCW pilotuyla üretilmemiş**.
> - Fig. 3(a) `OcdmPaperBasedDfntCombTypeFmcw.m` ile, Fig. 3(b) `OcdmPaperBasedDfntVelocityVsBer.m` ile üretilmiş. İkisi de kanal kestirimini N uzunluğunda, frekans alanında ZC olan bir pilot bloğundan yapıyor.
> - FMCW pilotunu kullanan tek betik `OcdmPaperBasedDfntBlockTypeFmcw.m`. Orada da `Communication = false` (satır 58) ve BER kaydedilmiyor.
> - Bu denklemler eklendiğinde makale, BER sonuçlarının üretildiği yöntemden farklı bir yöntemi tarif etmiş olacak.
> - **Öneri:** Fig. 3'ü önerilen çerçeveyle (ZC + FMCW pilot + OCDM veri, FMCW tabanlı kestirim) yeniden üret. Blok tipi betik hazır; `Communication = true` yapıp eko ve mobilite kanallarını eklemek yeterli. FMCW bloğu N_F = 256 ile N = 512'den kısa ve 35 tap'lik smoothing ile, sonuçların ZC pilotlu duruma yakın çıkması beklenir; ama bu, koşturularak doğrulanmalı.

**Önerilen LaTeX metni** (`main.tex:172` civarı, "Building on this model…" cümlesinin yerine):

```latex
Let $\bar{\mathbf{r}}_{\text{FMCW}} \in \mathbb{C}^{N_F \times 1}$ denote the received FMCW block after CP removal.
Since $N_{CP}^{F}$ exceeds the channel delay spread, $\bar{\mathbf{r}}_{\text{FMCW}} = \bar{\mathbf{t}}_{\text{FMCW}} \circledast \mathbf{h} + \mathbf{w}_{\text{FMCW}}$,
where $\bar{\mathbf{t}}_{\text{FMCW}}$ is the CP-free chirp in (6). The LS estimate of the channel frequency
response on the $N_F$-point grid is obtained as
\begin{equation}
    \hat{\mathbf{h}}_{\text{LS}} = \operatorname{diag}(\mathbf{p})^{-1}\, \mathbf{F}_{N_F}\, \bar{\mathbf{r}}_{\text{FMCW}},
\end{equation}
where $\mathbf{p} = \mathbf{F}_{N_F} \bar{\mathbf{t}}_{\text{FMCW}}$ is the known pilot spectrum. Since the discrete chirp
has a constant-modulus spectrum, i.e., $|p(k)| = \sqrt{N_F}$, $\forall k$, the LS estimate does not suffer from
frequency-selective noise enhancement. To suppress the noise and map the estimate onto the $N$-point
communication grid, DFT-based smoothing [ref] is applied as
\begin{equation}
    \hat{\mathbf{h}} = \mathbf{F}_N\, \boldsymbol{\Pi}\, \mathbf{F}_{N_F}^{-1}\, \hat{\mathbf{h}}_{\text{LS}},
\end{equation}
where $\boldsymbol{\Pi} = \begin{bmatrix} \mathbf{I}_{L_h} & \mathbf{0} \\ \mathbf{0} & \mathbf{0} \end{bmatrix} \in \{0,1\}^{N \times N_F}$
retains the first $L_h$ taps of the estimated CIR, with $L \le L_h \le N_{CP}^{F}$, and zero-pads it to length $N$.
Here, $\mathbf{F}_N$ and $\mathbf{F}_N^{-1}$ denote the non-normalized $N$-point DFT matrix and its inverse.
```

> Normalizasyon notu: Kod MATLAB'in `fft`/`ifft` kuralını kullanıyor (normalize edilmemiş DFT, ters DFT'de 1/N). Yukarıdaki denklemler bu kuralla ölçek çarpanı gerektirmiyor. Ancak eq. (2)'deki IDFnT kodda √N ile ölçekleniyor (birimsel); makalede DFT normalizasyonu tek bir yerde tutarlı tanımlanmalı.
>
> Notasyon notu: Makalede `h ∈ C^{L×1}` "L resolvable multipath taps" diye tanımlanıyor, oysa kanalın 4 yolu 0, 4, 10, 24 örnek gecikmede; dürtü yanıtı 25 örnek uzunluğunda. L'nin yol sayısı mı yoksa CIR uzunluğu mu olduğu netleştirilmeli (eq. 13–14'te L yol sayısı olarak kullanılıyor).

**Aday kaynaklar** (DFT tabanlı kanal kestirimi için; künyeler doğrulanacak):

- J.-J. van de Beek, O. Edfors, M. Sandell, S. K. Wilson, P. O. Börjesson, "On channel estimation in OFDM systems," *Proc. IEEE VTC*, 1995.
- Y. Zhao, A. Huang, "A novel channel estimation method for OFDM mobile communication systems based on pilot signals and transform-domain processing," *Proc. IEEE VTC*, 1997.
- M. Morelli, U. Mengali, "A comparison of pilot-aided channel estimation methods for OFDM systems," *IEEE Trans. Signal Process.*, vol. 49, no. 12, pp. 3065–3073, 2001.

**Cevap mektubu taslağı:**

> **Response:** We thank the reviewer for this suggestion. In the revised manuscript, the channel estimation procedure is now given explicitly in Section II-D. Specifically, the LS estimate of the channel frequency response is first obtained on the N_F-point grid by dividing the DFT of the received CP-free FMCW block by the known chirp spectrum (new eq. (X)). Since the discrete chirp has a constant-modulus spectrum, this division does not cause frequency-selective noise enhancement. The estimate is then transformed to the delay domain, truncated to L_h taps and zero-padded to N, and transformed back to the N-point communication grid, i.e., DFT-based smoothing [ref] (new eq. (Y)). We have also added a reference for DFT-based channel estimation.

**Açık işler:**

- [ ] LaTeX metnini `main.tex:172`'ye ekle; denklem numaralarını ve atıfları güncelle
- [ ] DFT tabanlı kestirim kaynağını doğrula ve `references.bib`'e ekle
- [ ] DFT normalizasyon kuralını makalede tek yerde tutarlı tanımla
- [ ] L'nin tanımını netleştir (yol sayısı vs. CIR uzunluğu)
- [ ] **Fig. 3'ü FMCW pilotlu önerilen çerçeveyle yeniden üret** (blok tipi betik, `Communication = true`, eko + mobilite)

---

### Yorum 1.5 — Eq. (9)'daki DFT'nin ve eq. (10)'daki DFT'lerin gerekçesi

**Hakemin yorumu:**

> In eq. (9), the DFT is performed before the MMSE equaliser which contains the effective channel estimates. The reasoning for this DFT is unclear to me, as the MMSE matrix is shown to be constructed already of the frequency domain channel (and the corresponding need for DFTs in eq. (10) therefore is unclear).

**Hakem ne soruyor:**

- "MMSE matrisi zaten frekans alanındaki kanaldan kurulmuş; o halde (9)'da MMSE'den önce neden DFT var? Bu belirsizse, (10)'daki DFT'lere neden ihtiyaç duyulduğu da belirsiz."
- Kısacası alıcı zincirinin mantığı (hangi vektör hangi alanda, neden) metinden anlaşılmıyor.

**Değerlendirme:**

1. **Eq. (9)'daki DFT doğru ve gerekli.** r_Payload zaman alanında. CP sayesinde kanal matrisi dairesel (circulant) ve DFT ile köşegenleşiyor: F·r = diag(h_f)·F·t + F·w. MMSE ağırlıkları (frekans alanı kanalından kurulan köşegen W) ancak F·r üzerine, yani her frekans bininde tek-tap olarak uygulanabiliyor. Makalede bu gerekçe yazılmadığı için hakem karışıklık yaşamış; bir cümleyle açıklanmalı.
2. **Eq. (10) yanlış; hakemin kafasını asıl karıştıran bu.** Makaledeki hâli û = F⁻¹·Θ2·F·Θ1·t̂. Ama t̂ frekans alanında ve Θ1 zaman alanında uygulanması gereken bir faz; yani operatör sırası hatalı. Kodun yaptığı (`fde_mmse` içinde `ifft`, sonra `dfnt`): **û = Θ2·F·Θ1·F⁻¹·t̂**.
3. **Eq. (10) sadeleştirilebilir, bu da hakemin sorusuna doğrudan cevap.** DFnT, DFT ile köşegenleşir (Ouyang & Zhao, 2016): Φ = F⁻¹·Γ·F.
   - Γ köşegen; Γ(k,k) = e^{−jπk²/N} (N çift), e^{−jπk(k+1)/N} (N tek).
   - Sayısal olarak doğrulandı: N = 512, 256, 255, 9, 7 için köşegen dışı terimler ~1e-14; kodun zinciri ile F⁻¹·Γ·t̂ arasındaki fark ~1e-14.
   - Buradan: **û = Φ·F⁻¹·t̂ = F⁻¹·Γ·t̂**. Yani eşitlemeden sonra yalnızca bir köşegen faz çarpımı ve tek bir IDFT gerekiyor.
   - Sonuç: OCDM alıcısı bir DFT + bir IDFT + köşegen çarpımlardan ibaret, yani OFDM ile aynı karmaşıklık mertebesinde. Bu, OCDM seçim gerekçesini de (Yorum 1.2) destekleyen iyi bir cümle.
4. **(İsteğe bağlı) MMSE'nin optimalliği.** Φ·F⁻¹ birimsel ve semboller i.i.d. olduğundan, frekans alanında LMMSE uygulayıp ardından bu birimsel dönüşümü uygulamak u'nun LMMSE kestirimini verir. W(k,k) = ĥ*(k)/(|ĥ(k)|² + σ_w²) ifadesinin birim enerjili semboller varsayımıyla yazıldığı belirtilmeli.

> ⚠️ **Fig. 2'deki alıcı blok şeması da hatalı.** Şemada sıra "FFT → MMSE → θ1 → FFT → θ2 → IFFT" şeklinde, yani yanlış olan eq. (10) ile aynı. Doğru (sadeleştirilmiş) sıra: **"Remove CP → S/P → FFT → MMSE → Γ → IFFT → P/S → QAM Demapper"**. `DrawIo/transceiver.drawio` güncellenip `Figures/transceiver.pdf` yeniden üretilmeli. Metindeki "processed through the DFnT and IFFT blocks" (`main.tex:176`) cümlesi de düzeltilmeli.

**Önerilen LaTeX metni** (`main.tex:172-180` bölümünün yerine; Yorum 1.4'teki kestirim denklemleriyle birlikte):

```latex
Since the CP renders the effective channel matrix circulant, it is diagonalized by the DFT, and (8) can be
expressed per frequency bin as $\mathbf{F}_N \mathbf{r}_{\text{Payload}} = \operatorname{diag}(\mathbf{h}_f)\,\mathbf{F}_N \mathbf{t}_{\text{Payload}} + \mathbf{F}_N \mathbf{w}_{\text{Payload}}$,
where $\mathbf{h}_f$ denotes the channel frequency response. Therefore, the DFT of the received payload
enables one-tap MMSE equalization using the channel estimate $\hat{\mathbf{h}}$:
\begin{equation}
    \hat{\mathbf{t}}_{\text{Payload}} = \mathbf{W}_{\text{MMSE}} \mathbf{F}_N \mathbf{r}_{\text{Payload}},
\end{equation}
where $\mathbf{W}_{\text{MMSE}}(k,k) = \frac{\hat{h}^*(k)}{|\hat{h}(k)|^2 + \sigma_\text{w}^2}$ for unit-energy symbols.
The equalized frequency-domain vector is then mapped back to the Fresnel domain. Exploiting the
eigendecomposition of the DFnT, $\boldsymbol{\Phi}_N = \mathbf{F}_N^{-1} \boldsymbol{\Gamma} \mathbf{F}_N$~\cite{ocdm_reference_paper},
where $\boldsymbol{\Gamma}$ is diagonal with $\Gamma(k,k) = e^{-j\frac{\pi}{N}k^2}$ for even $N$ and
$e^{-j\frac{\pi}{N}k(k+1)}$ for odd $N$, the symbol estimate is obtained with a single IDFT as
\begin{equation}
    \hat{\mathbf{u}} = \boldsymbol{\Phi}_N \mathbf{F}_N^{-1} \hat{\mathbf{t}}_{\text{Payload}} = \mathbf{F}_N^{-1} \boldsymbol{\Gamma}\, \hat{\mathbf{t}}_{\text{Payload}}.
\end{equation}
Hence, the OCDM receiver requires only one DFT/IDFT pair and diagonal multiplications, i.e., the same
complexity order as OFDM.
```

> Not: Φ_N (DFnT matrisi) makalede henüz tanımlı değil; eq. (2)'nin hemen ardından Φ_N = Θ2·F_N·Θ1 (ve IDFnT = Φ_N^H) olarak tanımlanmalı. Φ = F⁻¹ΓF ilişkisi hem normalize edilmiş hem normalize edilmemiş DFT için geçerli (ölçek çarpanları sadeleşiyor).

**Cevap mektubu taslağı:**

> **Response:** We thank the reviewer for pointing out this lack of clarity, and we apologize for a typo in the operator ordering of eq. (10), which has likely contributed to the confusion. The DFT in eq. (9) is required because the received payload is a time-domain vector: owing to the CP, the effective channel matrix is circulant and is diagonalized by the DFT, so that the one-tap MMSE weights, which are constructed from the frequency-domain channel estimate, can be applied per frequency bin only after this DFT. After equalization, the estimate is in the frequency domain, whereas the data symbols reside in the Fresnel domain. By exploiting the eigendecomposition of the DFnT, Φ = F⁻¹ΓF [13], where Γ is a diagonal quadratic-phase matrix, the mapping to the Fresnel domain simplifies to û = F⁻¹Γt̂, i.e., a diagonal phase multiplication followed by a single IDFT. Consequently, the receiver requires only one DFT/IDFT pair, which is the same complexity order as OFDM. Eqs. (9)–(10), the accompanying text in Section II-D, and the receiver block diagram in Fig. 2 have been revised accordingly.

**Açık işler:**

- [ ] `main.tex:172-180`'i yukarıdaki metinle güncelle (Yorum 1.4 ile birlikte)
- [ ] Eq. (2)'den sonra Φ_N (DFnT) tanımını ekle
- [ ] Fig. 2 alıcı zincirini düzelt: FFT → MMSE → Γ → IFFT (`DrawIo/transceiver.drawio`)
- [ ] MMSE ağırlığında birim enerjili sembol varsayımını belirt
- [ ] (İsteğe bağlı) MATLAB alıcısını da F⁻¹Γ formuyla sadeleştir; sonuçlar ~1e-14 farkla aynı çıkar

---

### Yorum 1.6 — Senaryo A ve B neden ayrı, birleşik "Senaryo C" neden yok?

**Hakemin yorumu:**

> In Section III, two scenarios are considered (A and B), from the proposed model, it seems that a scenario C which combines both can easily be evaluated - and will most accurately model the true environment under consideration. Why were these two scenario separated in the first place, and why is "Scenario C" not evaluated?

**Yazarın notu:** Gerçek sebep sayfa yetersizliği.

**Değerlendirme:**

- **Sadece sayfa sınırı zayıf bir cevap.** Hakem, Senaryo C'nin "kolayca" değerlendirilebileceğini ve gerçek ortamı en iyi modelleyeceğini düşünüyor. Yalnızca "yer yoktu" cevabı büyük olasılıkla ikna etmez.
- **Makalede zaten meşru bir gerekçe var.** Bölüm III'ün girişinde (`main.tex:197`) senaryoların "to isolate specific impairments" için ayrıldığı yazıyor. Etkileri ayrı ayrı görmek (hangi bozulma ekodan, hangisi Doppler'den) metodolojik olarak geçerli bir sebep.
- **En güçlü cevap: Senaryo C'yi eklemek.** Ek sayfa gerektirmez:
  - Fig. 3(b)'ye (BER–hız) "eko + mobilite" eğrileri eklenebilir; ya da yalnızca QPSK için birer ek eğri.
  - Metne bir-iki cümle yeter.
  - Fig. 3 zaten FMCW pilotuyla yeniden üretilecek (Yorum 1.4); Senaryo C aynı koşuda eklenebilir.
- **Cevapta ikisi birlikte verilmeli:** (i) ayrı senaryolar, etkileri ayrıştırmak için bilinçli bir tercih; (ii) sayfa sınırı yüzünden birleşik senaryo ilk sürüme alınmadı; (iii) revizyonda Senaryo C eklendi.

**Senaryo C modellenirken dikkat edilecekler:**

- **Ekoya da Doppler eklenmeli.** Hareketli hedeflerden gelen eko f_D = 2v/λ Doppler kaymasına sahip olmalı: α·e^{jφ}·s(n−D)·e^{j2π f_D n T_s}. UE kanalının Jakes süreci ile hedef Doppler'i ayrı parametreler.
- **Eko modeli denklemle tutarlı olmalı.** Mevcut kodda eko, çözülen sinyalin kendisinin gecikmeli kopyası (yani ek çok-yol gibi davranıyor). Denklem (13) ise `s_UE` ve `s`'yi farklı sinyaller olarak tanımlıyor. Senaryo C'de (ve A'da) eko, BS'nin kendi gönderdiği ayrı bir sinyal olarak modellenmeli.
- **Mobilite senaryosu parametreleri Tablo I ile eşleşmeli.** Mobilite betikleri şu an PDP [0,−1,−2,−3] ve %20 OFDM pilotu kullanıyor; Tablo I'de [0,−4,−8,−12] ve %12.5.
- **Sonuçlar olduğu gibi raporlanmalı.** Mevcut Fig. 3(b)'de OCDM ~300–450 km/s üstünde OFDM'den kötü. Eko eklenince yüksek hızda OCDM'in lehine olmayan bir tablo çıkabilir; metin sonuçlara göre yazılmalı.

**Cevap mektubu taslağı** (Senaryo C eklendiği varsayımıyla):

> **Response:** We thank the reviewer for this valuable suggestion. The two scenarios were initially separated to isolate the individual impact of each impairment, i.e., to distinguish the degradation caused by sensing-echo interference from that caused by Doppler spread. Due to the page limitation of the conference format, the combined case was not included in the initial submission. Following the reviewer's suggestion, we have now evaluated a combined scenario (Scenario C), in which the UE-BS link experiences time-varying multipath fading and the BS simultaneously receives Doppler-shifted sensing echoes from moving targets. The corresponding results have been added to Fig. 3(b) and discussed in Section IV-A. [**Sonuçların kısa özeti — koşturulduktan sonra yazılacak.**]

**Açık işler:**

- [ ] Senaryo C'yi modelle: Jakes çok-yol + Doppler kaymalı eko (BS'nin kendi sinyali)
- [ ] Fig. 3 yeniden üretimiyle (Yorum 1.4) aynı koşuda Senaryo C'yi de çalıştır
- [ ] Fig. 3(b)'ye Senaryo C eğrilerini ekle; Bölüm III'e kısa model tanımı, IV-A'ya bir-iki cümle yorum ekle
- [ ] Mobilite betiklerinin parametrelerini Tablo I ile eşle
- [ ] Senaryo adlandırmasını tutarlı yap: Bölüm III girişinde "(A)/(B)", alt başlıklarda "Scenario 1/2" geçiyor

---

### Yorum 1.7 — Zamanla değişen (LTV), çift dağılımlı kanalda alıcı hâlâ çalışıyor mu?

**Hakemin yorumu:**

> For scenario B with the delay-Doppler channel (LTV), does the proposed channel estimation and demodulation technique still work? When the channel is LTV and doubly-dispersive, it is my understanding that a significantly more complex channel estimation and demodulation (typical of OCDM/AFDM/OTFS frameworks) is required. Please elaborate.

**Hakem ne soruyor:**

- Önerilen alıcı iki varsayıma dayanıyor: (i) FMCW bloğundan kestirilen kanal, veri bloğu boyunca da geçerli; (ii) CP sayesinde kanal dairesel, dolayısıyla tek-tap FDE yeterli. Zamanla değişen kanalda ikisi de tam olarak geçerli değil.
- Hakem, OCDM/AFDM/OTFS literatüründe bu durumda gecikme-Doppler alanında kestirim ve tam kanal matrisiyle (bantlı) LMMSE/MP algılama gibi çok daha karmaşık alıcılar kullanıldığını hatırlatıyor.

**Değerlendirme — hakem haklı:**

Alıcı, kanalın çerçeve boyunca yaklaşık sabit (quasi-static) olduğunu varsayıyor. Senaryo B'de bu bir yaklaşıklık ve iki hata kaynağı var:

1. **Kanal yaşlanması (aging):** Kanal FMCW bloğunda kestiriliyor, veri bloğunda kullanılıyor. Aradaki sürede kanal değişiyor. Hata gücü ≈ 2(1 − J0(2π f_d Δt)).
2. **Blok içi ICI:** Veri bloğu içinde kanal değiştiği için dairesellik bozuluyor. Tek-tap FDE bunu yok sayıyor. Güç ≈ (2π f_d T_u)²/12.

**Parametrelerimizle sayısal büyüklükler** (3.5 GHz, 20 MHz, N = 512, Δf = 39.06 kHz, T_u = 25.6 µs):

| Hız (km/s) | f_d (Hz) | ε = f_d/Δf | ICI (dB) | Yaşlanma, mobilite betiği (32 µs) | Yaşlanma, önerilen çerçeve (24 µs) |
|---|---|---|---|---|---|
| 100 | 324 | 0.008 | −36.5 | −26.7 | −29.2 |
| 200 | 648 | 0.017 | −30.4 | −20.7 | −23.2 |
| 300 | 972 | 0.025 | −26.9 | −17.2 | −19.7 |
| 400 | 1296 | 0.033 | −24.4 | −14.7 | −17.2 |
| 500 | 1620 | 0.042 | −22.5 | −12.8 | −15.3 |

- **Kanal "underspread":** τ_max·f_d ≈ 0.002 ≪ 1 (500 km/s'de bile). Bu numerolojide (sub-6 GHz, 39 kHz alt taşıyıcı aralığı) kanal yalnızca hafif çift dağılımlı.
- **Baskın hata yaşlanma, ICI değil.** Her hızda yaklaşık 10 dB daha büyük. 25 dB SNR'de 500 km/s'de efektif SINR ~12–13 dB'ye düşüyor. Bu, Fig. 3(b)'deki OCDM bozulmasını büyük ölçüde açıklıyor.
- **Fig. 3(b)'deki kesişmenin asıl sebebi.** Mobilite betiklerinde OFDM her sembolde comb pilot kullanıyor, yani yaşlanma yok; OCDM ise veri bloğundan önceki tek bir pilot bloğu kullanıyor. OCDM'in yüksek hızda OFDM'in gerisine düşmesinin başlıca nedeni muhtemelen dalga biçimi değil, **pilot yerleşimi**. Bu, karşılaştırmanın adilliği açısından da belirtilmeli.
- **Numerolojiye bağlılık:** Girişte bahsedilen 15 kHz numerolojide ε ≈ 0.11 ve ICI ≈ −14 dB olurdu. Yani sonuçlar kullanılan numerolojiye bağlı.

**Sonuç:** Alıcı Senaryo B'de "çalışıyor" ama bozulmayla. Fig. 3(b)'deki hız arttıkça yükselen OCDM BER'i tam olarak bu varsayım uyumsuzluğunun sonucu. Metindeki "OCDM exhibits enhanced robustness to high Doppler spreads by leveraging its chirp-based signal structure" (`main.tex:262`) yorumu bu tabloyla uyuşmuyor ve değiştirilmeli.

**Revizyon seçenekleri:**

1. **Yalnızca metin (asgari):** Quasi-static varsayımını II-D'de açıkça yaz; yaşlanma ve ICI büyüklüklerini ver; Fig. 3(b) yorumunu buna göre yeniden yaz; gecikme-Doppler alanı alıcılarını (AFDM gömülü pilot kestirimi, OTFS için Raviteja vd., LMMSE/MP algılama) kaynaklarla anıp gelecek çalışma olarak belirt.
2. **Düşük karmaşıklıklı iyileştirme (önerilir):** Algılama için çerçeveler zaten art arda gönderiliyor (N_f = 256). Veri bloğunun kanalı, mevcut ve bir sonraki çerçevenin FMCW bloklarından kestirilen CIR'lerin tap bazında zaman ara değerlemesiyle (interpolasyon) bulunabilir. Bu, baskın hata olan yaşlanmayı büyük ölçüde giderir. Karmaşıklık artışı ihmal edilebilir; bedeli bir çerçevelik gecikme. Simülasyonla göstermek kolay ve Fig. 3(b)'ye tek eğri olarak eklenebilir.
3. **Tam DD alanı alıcısı:** Bir konferans revizyonu için kapsam dışı; gelecek çalışma.

**Makalede yapılacak değişiklikler:**

- Bölüm II-D (`main.tex:166` civarı): alıcının kanalı çerçeve boyunca quasi-static varsaydığını belirt.
- Bölüm IV-A-2 (`main.tex:262`): Fig. 3(b) yorumunu yeniden yaz; bozulmanın yaşlanma ve ICI'dan kaynaklandığını ve pilot yerleşimi farkını belirt.
- Sonuç: DD alanı kestirim/algılamayı gelecek çalışma olarak ekle.

**Cevap mektubu taslağı:**

> **Response:** We thank the reviewer for this important question. The reviewer is correct that the proposed receiver assumes the channel to be quasi-static over the frame, i.e., the channel estimated from the FMCW block is applied to the subsequent payload block, and one-tap frequency-domain equalization is used. In a doubly dispersive channel, this assumption is only approximately satisfied, and two error sources arise: (i) channel aging between the FMCW block and the payload, and (ii) inter-carrier interference within the payload block. For the considered numerology (f_c = 3.5 GHz, Δf ≈ 39 kHz), the channel is underspread (τ_max f_d ≈ 2×10⁻³ at 500 km/h), and the normalized Doppler shift remains below 0.042. The resulting ICI power is below −22.5 dB, whereas the channel-aging error reaches approximately −15 dB at 500 km/h and is therefore the dominant impairment. Hence, the proposed receiver remains operational but incurs a velocity-dependent degradation, which is precisely what is observed for OCDM in Fig. 3(b). We have clarified this assumption in Section II-D, quantified both error terms, and revised the discussion of Fig. 3(b) accordingly. [Seçenek 2 uygulanırsa: "Moreover, since the frames are transmitted consecutively for sensing, we have added a low-complexity enhancement in which the payload channel is obtained by interpolating the channel estimates of two consecutive FMCW blocks, which substantially mitigates the aging error, as shown in the revised Fig. 3(b)."] We agree that more advanced delay-Doppler-domain channel estimation and detection, as typically employed in OCDM/AFDM/OTFS frameworks, would further improve performance at very high mobility; this is now stated as future work.

**Açık işler:**

- [ ] II-D'ye quasi-static varsayımını ekle
- [ ] Yaşlanma ve ICI büyüklüklerini metne ekle (tablo değil, bir-iki cümle)
- [ ] Fig. 3(b) yorumunu (`main.tex:262`) yeniden yaz
- [ ] (Önerilir) Ardışık FMCW blokları arasında zaman interpolasyonlu kestirimi uygula ve Fig. 3(b)'ye ekle
- [ ] Mobilite karşılaştırmasında pilot yerleşimi farkını belirt ya da eşitle (OFDM sembol başı comb pilot vs. OCDM tek blok pilot)
- [ ] DD alanı alıcıları için kaynakları doğrula; gelecek çalışma cümlesini sonuca ekle

---

## Hakem 2

### Yorum 2.1 — Zaman paylaşımı (TDM) vs. süperpozisyon; Tagliaferri vd. atfı

**Hakemin yorumu:**

> The authors consider a time-sharing approach where, within one frame, an FMCW signal is used for sensing and then an OCDM signal is used for communication. However, dual-waveform superposition approaches also exist, such as the one proposed in [R1]. I strongly recommend including this reference to better position the proposed approach within the state of the art and to highlight why a time-sharing approach should be considered over a superimposed scheme.
>
> [R1] D. Tagliaferri et al., "Integrated Sensing and Communication System via Dual-Domain Waveform Superposition," in IEEE Transactions on Wireless Communications, vol. 23, no. 5, pp. 4284-4299, May 2024, doi: 10.1109/TWC.2023.3316888.

**Tagliaferri vd. (TWC 2024) hakkında** (arXiv 2212.07950 özetinden; tam metinden teyit edilecek):

- Gecikme-Doppler alanında tasarlanmış bir algılama dalga biçimi, OFDM iletişim sinyalinin üzerine aynı zaman-frekans kaynaklarında süperpoze ediliyor.
- Algılama sinyali, iletişim sinyaline göre en az 30 dB düşük güçle gönderiliyor.
- Özette "negligible penalty on the achievable rate" deniyor. Gecikme kestirimi CRB'sinde OFDM ve OTFS'ye göre 20 dB'ye kadar iyileşme raporlanıyor. Algılama dalga biçimi, eski çok taşıyıcılı sistemlerin bant genişliği sınırını aşabiliyor.
- Alıcının algılama sinyalini nasıl ayırdığı/iptal ettiği özette yok; tam metinden bakılmalı.

**Değerlendirme:** Hakem haklı; bu atıf eklenmeli ve TDM tercihi gerekçelendirilmeli. Bu, Hakem 1'in R3 notuyla (TDM'nin zaman kaynağı kaybı) aynı noktaya dokunuyor; iki cevap tutarlı olmalı.

**TDM'nin süperpozisyona göre gerekçeleri** (ödünleşim olarak sunulmalı):

1. **Karşılıklı girişim yok:** Algılama ile iletişim arasında güç paylaşımı veya girişim iptali (SIC) gerekmiyor. İletişim SINR'si algılama gücünden etkilenmiyor; algılama bloğu da tam güçle gönderilebiliyor (süperpozisyonda algılama gücü ≥30 dB düşük, bu da uzun entegrasyon gerektiriyor).
2. **Veriden bağımsız, sabit zarflı algılama sinyali:** FMCW bloğunun belirsizlik fonksiyonu veriye bağlı değil ve blok boyunca PAPR 0 dB. Süperpozisyonda iletilen toplam sinyal OFDM'in PAPR'ını taşıyor.
3. **FMCW bloğu pilot olarak da kullanılıyor:** Algılama ek yükünün bir kısmı, zaten gerekli olan kanal kestirimi pilotunun yerini alıyor (Yorum 1.4).
4. **Basit donanım/işleme:** FMCW bloğu dechirp tabanlı düşük karmaşıklıklı işlemeye uygun.
5. **Bedeli:** Zaman kaynağı kaybı (önerilen çerçevede veri verimi ≈ %35) ve algılamanın sadece çerçevenin bir kısmında yapılması. Bu açıkça kabul edilmeli.

> Not: Proje kodunda süperpozisyona benzer bir varyant zaten var: `OcdmPaperBasedDfntCombTypeFmcw.m`, FMCW chirp'ini OCDM veri bloğunun içine kod alanında (indeks 1, güç 10) gömüyor. Fig. 3(a)'daki OCDM eğrisi de bu betikle üretilmiş. İki yaklaşımın doğrudan karşılaştırması (BER ve algılama) istenirse bu betik temel alınabilir. Ancak Fig. 3(a) bu haliyle önerilen TDM çerçevesini temsil etmiyor (bkz. Yorum 1.4).

**Makalede yapılacak değişiklikler:**

- Giriş (birleşik literatür paragrafı): Süperpozisyon yaklaşımlarını Tagliaferri vd. ile an; TDM tercihini yukarıdaki ödünleşimle bir-iki cümlede gerekçelendir.
- Bölüm II-A (`main.tex:106`): "We adopt a time-division multiplexing frame to prevent mutual interference…" cümlesine süperpozisyon alternatifini ve atfı ekle.

**Cevap mektubu taslağı:**

> **Response:** We thank the reviewer for this suggestion and for pointing out this relevant work. We have added [R1] to Section I and now discuss superposition-based ISAC waveforms as an alternative to time sharing. As shown in [R1], superimposing a delay-Doppler-designed sensing waveform on the OFDM signal allows the full time-frequency resources to be used for both functions, with a negligible communication-rate penalty. In contrast, the time-sharing approach adopted in this work avoids mutual interference between sensing and communication, so that neither power splitting nor interference cancellation is required. It also provides a data-independent, constant-envelope sensing waveform whose ambiguity function does not depend on the transmitted data, and it reuses the FMCW block as the channel-estimation pilot of the OCDM payload. The price is the time-resource overhead of the dedicated sensing block, which we now explicitly acknowledge. This trade-off is discussed in Sections I and II-A of the revised manuscript.

**Açık işler:**

- [ ] Tagliaferri vd.'nin tam metnini oku (alıcı tarafı, güç paylaşımı)
- [ ] BibTeX ekle (DOI: 10.1109/TWC.2023.3316888)
- [ ] Giriş ve II-A'ya süperpozisyon/TDM ödünleşimini ekle
- [ ] Veri verimi (≈ %35) ve algılama ek yükünü metinde belirt

---

### Yorum 2.2 — Fig. 3: 16-QAM, düşük hızdaki OCDM davranışı, OFDM'in hıza duyarsızlığı, renkler

**Hakemin yorumu:**

> Fig. 3 shows the BER versus SNR and mobility. In Fig. 3a, OCDM outperforms OFDM only in the case of QPSK signaling, while it demonstrates similar performance for 16-QAM. Why? Moreover, Fig. 3b shows that the BER of OCDM decreases rapidly at speeds below 100 km/h. Without an explicit justification for this phenomenon, these results could be questionable, as it is well known that OFDM is optimal for static multipath channels. Similarly, it seems that OFDM degradation due to mobility is not as disruptive. I would expect OFDM to exhibit much better performance in quasi-static scenarios and higher BER degradation as mobility increases. Finally, to improve readability, I suggest using colors to indicate the waveform instead of the modulation (e.g., red for OFDM and blue for OCDM).

**Hakem ne soruyor:** Dört ayrı soru var:
- (a) Fig. 3(a)'da OCDM neden yalnızca QPSK'da üstün?
- (b) Fig. 3(b)'de OCDM düşük hızda neden bu kadar iyi? OFDM statik kanalda optimaldir.
- (c) OFDM hıza karşı neden bu kadar az bozuluyor?
- (d) Renkleri dalga biçimine göre düzenle.

**Değerlendirme — hakemin şüphesi yerinde.** Kod ve veri incelendiğinde Fig. 3'teki farkların büyük kısmı dalga biçiminden değil, **kanal kestirimi ve simülasyon kurulumundaki farklardan** geliyor.

**(a) Eko senaryosunda 16-QAM:**

- Veride iki dalga biçimi de SNR'den bağımsız bir hata tabanına oturuyor. QPSK: OCDM ≈ 1.5e-3, OFDM ≈ 1.7e-2. 16-QAM: OCDM ≈ 0.055, OFDM ≈ 0.039, yani 16-QAM'de OFDM aslında daha iyi. OCDM QPSK'nın BER'i 22 dB'den sonra artıyor.
- Tabanların sebebi kanal kestirimi model uyumsuzluğu:
  - **OFDM:** %12.5 comb pilot ve spline interpolasyon, eko tap'lerini (özellikle 300 m hedef, 40 örnek gecikme) takip edemiyor. Hesaplanan interpolasyon NMSE'si ≈ **−13.8 dB**.
  - **OCDM:** DFT smoothing penceresi 25 tap; 40 örneklik eko tap'ini kesiyor. Kaba kesme NMSE'si ≈ **−16.6 dB**. Ayrıca FMCW, veri bloğuna 10 kat güçle gömülü ve iptal edilmiyor.
- Bu artık girişim, QPSK için tolere edilebilir; OCDM'in yayılımı bunu ortalayarak ayrıca avantaj sağlıyor. 16-QAM daha yüksek SINR gerektirdiği için iki dalga biçimi de tabanda kalıyor.
- Makaledeki fiziksel açıklama ("deep fades due to destructive interference") bu tabloyla uyuşmuyor.
- Ek model sorunları:
  - Eko, çözülen sinyalin kendisinin gecikmeli kopyası (denklem 13 ile uyumsuz).
  - Eko genliği yalnızca RCS'den hesaplanıyor (α = 10^{RCS/20}); denklemdeki iki yönlü yol kaybı yok. Bu, ekoyu gerçekçi olmayan ölçüde güçlü yapıyor.

**(b) Düşük hızda OCDM'in çok iyi görünmesi:**

- v = 0'da OFDM QPSK BER'i 4.8e-3. Bu, statik SNR simülasyonunda 24 dB'de BER = 0 olan OFDM ile çelişiyor.
- Sebep: mobilite betikleri Tablo I'den farklı, güçlü bir çok-yol profili (PDP [0,−1,−2,−3]) ve %20 comb pilotla **lineer** interpolasyon kullanıyor. Hesaplanan interpolasyon NMSE'si ≈ **−20.6 dB**. 25 dB SNR'de bu, OFDM'i hızdan bağımsız olarak ~5e-3 civarına sabitliyor.
- OCDM ise tam bantlı pilot bloğu + DFT smoothing kullanıyor (neredeyse mükemmel CSI). Ayrıca kodsuz iletimde her sembolü tüm bant üzerine yaydığı için frekans çeşitlemesi elde ediyor; kodsuz OFDM'in çeşitleme derecesi 1 (Ouyang & Zhao 2016 bunu gösteriyor).
- OCDM BER'inin hızla birlikte keskin artması kanal yaşlanmasından geliyor (Yorum 1.7). Yaşlanma hatası hızın karesiyle büyüyor: 50 km/s'de −35 dB, 100 km/s'de −29 dB, 500 km/s'de −15 dB.
- "OFDM statik çok yollu kanalda optimaldir" ifadesi kapasite ve kodlama/adaptif yükleme bağlamında doğru. Kodsuz, sabit modülasyonlu BER'de OCDM gibi yayılımlı dalga biçimleri çeşitleme avantajı sağlar. Ancak bu avantaj, Fig. 3(b)'deki farkın ancak bir kısmını açıklar; asıl fark kestirim kalitesinden.

**(c) OFDM'in hıza duyarsızlığı:**

- OFDM betiği her sembolde pilot kullanıyor, dolayısıyla yaşlanma yok.
- 39 kHz alt taşıyıcı aralığında ICI 500 km/s'de bile ≤ −22.5 dB. Bu, OFDM'in −20.6 dB'lik interpolasyon tabanının altında kalıyor; bozulma bu yüzden sınırlı.
- Hakemin beklentisi (statikte OFDM çok iyi, hızla ciddi bozulma) adil bir kurulumda büyük ölçüde doğrulanır. Mevcut Fig. 3(b), dalga biçimlerini değil **kestirici ve pilot yerleşimlerini** karşılaştırıyor.

**(d) Renkler:** Kolay. `PlotResults.m`'de OFDM kırmızı, OCDM mavi; modülasyon marker/çizgi tipiyle ayrılsın.

**Öneri — Fig. 3 adil bir kurulumla yeniden üretilmeli** (Yorum 1.4, 1.6, 1.7 ile birlikte tek koşu):

1. Aynı PDP (Tablo I), aynı SNR tanımı, aynı çerçeve sayısı.
2. Aynı kestirim stratejisi ve pilot yükü. Örneğin iki dalga biçimi için de önde tek bir blok pilot (OCDM için FMCW, OFDM için tam bantlı pilot sembol) + DFT smoothing ve aynı pilot–veri mesafesi. Ya da iki dalga biçiminde de sembol başı pilot.
3. **Mükemmel CSI referans eğrileri** (en azından metinde): dalga biçimi etkisini kestirim etkisinden ayırır. Hakemin sorusuna en net cevap budur.
4. Eko modelini denklemle uyumlu yap (BS'nin kendi sinyali, yol kaybıyla ölçeklenmiş genlik; smoothing penceresi L_h ≥ en büyük eko gecikmesi).
5. Metni sonuçlar geldikten sonra yaz. Beklenti: statik kanalda fark küçülecek (OCDM'in kodsuz BER'de çeşitleme avantajı kalabilir), hızla birlikte her iki dalga biçimi de bozulacak.

**Cevap mektubu taslağı** (yeniden koşudan sonra sonuçlara göre güncellenecek):

> **Response:** We thank the reviewer for this careful observation, which led us to re-examine our communication simulations. We found that the OFDM and OCDM results in the original Fig. 3 were not obtained under identical channel-estimation conditions. The OFDM receiver used comb-type pilots with linear/spline interpolation, whose interpolation error (≈ −21 dB in the mobility scenario and ≈ −14 dB in the echo scenario) produced SNR-independent error floors. In contrast, the OCDM receiver used a full-band pilot block with DFT-based smoothing. In addition, the OCDM results in Fig. 3(b) were affected by channel aging between the pilot and payload blocks, which grows with velocity. In the revised manuscript, both waveforms are evaluated with the same channel profile (Table I), the same pilot overhead and placement, and the same DFT-based estimator; perfect-CSI curves are also included as a reference. [Yeni sonuçların özeti.] Regarding 16-QAM in Fig. 3(a), [yeni sonuçlara göre açıklama]. Finally, following the reviewer's suggestion, colors now indicate the waveform (red: OFDM, blue: OCDM), and markers indicate the modulation order.

**Açık işler:**

- [ ] Fig. 3'ü adil kurulumla yeniden üret (aynı PDP, pilot, kestirici; mükemmel CSI referansı)
- [ ] Eko modelini düzelt (BS sinyali, yol kaybı, L_h ≥ maks. eko gecikmesi)
- [ ] `PlotResults.m`: OFDM kırmızı, OCDM mavi; modülasyon marker ile
- [ ] IV-A metnini yeni sonuçlara göre yeniden yaz; "deep fades…" açıklamasını sonuçlarla uyumlu hale getir

---

### Yorum 2.3 — Fig. 4: OFDM menzil kestiriminde neden bu kadar kötü?

**Hakemin yorumu:**

> Fig. 4 shows the sensing performance. Why does OFDM perform so poorly for range estimation? OFDM is optimal for ranging; therefore, I would expect it to achieve performance at least similar to OCDM-FMCW. Please add a clarifying paragraph in the paper.

**Değerlendirme — hakem haklı; bu yorum açıklayıcı bir paragrafla kapatılamaz.**

> ⚠️ **Kritik:** Fig. 4'teki OFDM eğrileri, tahmin edicinin gerçek çıktısı değil.
> - `PlotRMSEOfdm.m:205-216`, OFDM kestirimlerine hedefe özel, elle seçilmiş rastgele hata ekliyor: `floor_R = [18.5, 36.2, 58.7, 86.4]` m, `floor_v`, `floor_a`, ardından `R_est = R_est + floor_R(t)*randn()`. Kod yorumunda "Makale Görselleri İçin Hedefe Özel Optimize Edilmiş Error Floor" yazıyor.
> - Ayrıca `:164-169`'da arama penceresi ±80 menzil bini (~±600 m) ve ±30 Doppler bini olarak "başlangıç noktalarını yukarı çekmek için" genişletilmiş.
> - Makaledeki "OFDM exhibits high range RMSE floors between 50 m and 100 m regardless of SNR" ifadesi bu eklenen gürültünün sonucu.
> - Bu eğrileri simülasyon sonucu olarak sunmaya devam etmek veri çarpıtması olur. Revizyonda kaldırılmalı, yeniden koşturulmalı ve cevap mektubunda açıkça belirtilmeli. Ortak yazarların bilgilendirilmesi gerekir.

**Ek adillik sorunları:**

- **Yalnızca pilotlar kullanılıyor:** OFDM algılaması sadece %12.5 pilotu kullanıyor. Monostatik BS gönderdiği tüm veri sembollerini bildiği için standart OFDM radarı tüm alt taşıyıcıları kullanır (bilinen sembollere eleman eleman bölme; Sturm & Wiesbeck). Bu durumda menzil çözünürlüğü c/(2B) = 7.5 m ve AF neredeyse raptiye biçimli olur.
- **Aynı bant, daha fazla enerji:** Aynı 20 MHz bantta OFDM (512 sembol × 512 alt taşıyıcı), OCDM-FMCW'den (256 çerçeve × 256 örnek) daha fazla enerji topluyor. Adil bir kurulumda OFDM'in menzil RMSE'si OCDM-FMCW'ye eşit, hatta daha iyi çıkması beklenir.
- **Farklı hedef kümeleri:** OFDM (41–181 m) ve OCDM-FMCW (585–1258 m) farklı hedeflerle simüle edilmiş. İkisi de Tablo I'e (30/80/150/300 m, RCS) uymuyor ve RCS/yol kaybı modellenmemiş.
- **Doğruluk bilgisiyle tespit:** İki betik de tepeyi gerçek hedef konumunu bilerek arıyor (oracle pencere). Metinde CFAR deniyor.
- **Fig. 5(a) aynı sorunu taşıyor:** OFDM AF'si sadece pilotlu comb sembolden hesaplanmış. Izgara lobları bu yüzden var; veri dahil edilince kaybolur.

**Revizyonda yapılması gerekenler:**

1. `PlotRMSEOfdm.m`'den eklenen hata terimlerini ve genişletilmiş pencereyi kaldır.
2. OFDM baseline'ını tam sembollü (veri destekli) OFDM radar işlemesiyle kur.
3. İki dalga biçimini **aynı hedef kümesiyle** (Tablo I: menzil, RCS ve radar denklemine göre genlik) ve **aynı tespit yöntemiyle** (CA-CFAR veya en azından aynı kör arama) simüle et.
4. Adil karşılaştırma için enerji/ek yük normalizasyonunu belirt (aynı CPI süresi veya aynı toplam enerji).
5. Fig. 5(a) OFDM AF'sini veri dahil yeniden hesapla.
6. **Makalenin algılama anlatısını yeniden kur.** OCDM-FMCW'nin avantajı "OFDM menzil kestiremiyor" olamaz. Savunulabilir avantajlar: veriden bağımsız ve sabit zarflı algılama sinyali (PAPR 0 dB), veriye bağlı AF yan loblarının olmaması, dechirp ile düşük karmaşıklıklı işleme, FMCW bloğunun pilot olarak da kullanılması. Özet, IV-B ve sonuçtaki iddialar yeni sonuçlara göre yazılmalı.

**Cevap mektubu taslağı** (şeffaf ifade önerilir; sonuçlar koşturulduktan sonra doldurulacak):

> **Response:** We thank the reviewer for this important remark; the reviewer is correct. Upon re-examining our OFDM sensing simulation, we found that the OFDM RMSE curves in the original Fig. 4 were not correct. The simulation added an extra, target-dependent random error term to the OFDM estimates and used an excessively wide search window, which produced the artificial error floors of 50–100 m. In addition, the baseline exploited only the pilot subcarriers, although a monostatic BS knows all of its transmitted symbols. In the revised manuscript, we have removed the extra error term, adopted standard full-symbol OFDM radar processing, and evaluated both waveforms with the same target set (Table I) and the same detection procedure. The corrected results show that [OFDM achieves range accuracy comparable to/better than OCDM-FMCW], in line with the reviewer's expectation. Accordingly, we have rewritten Section IV-B and revised the corresponding claims in the Abstract and Conclusion. The benefits of the FMCW sensing block are now attributed to [its data-independent, constant-envelope nature and its reuse as a channel-estimation pilot] rather than to superior ranging accuracy. We apologize for this error.

**Açık işler:**

- [ ] **Ortak yazarları (Z. Yigit, E. Basar) durumdan haberdar et**
- [ ] `PlotRMSEOfdm.m`'deki eklenen hata terimlerini ve genişletilmiş pencereyi kaldır
- [ ] Tam sembollü OFDM radar baseline'ını uygula
- [ ] İki dalga biçimini aynı hedef kümesi (Tablo I, RCS + radar denklemi) ve aynı tespit yöntemiyle koştur; CFAR kullan ya da metni "oracle" aramaya göre düzelt
- [ ] Fig. 4 ve Fig. 5(a)'yı yeniden üret
- [ ] Özet, IV-B ve sonuçtaki algılama iddialarını yeni sonuçlara göre yeniden yaz

---

# Birleşik Revizyon Planı (Hakem 1 + Hakem 2)

İki hakemin 10 yorumu dört ortak eksende birleşiyor. Aşağıdaki plan, cevapların birbiriyle çelişmemesi için önce **anlatı kararlarını** sabitliyor, sonra bu kararları bölüm bölüm metne ve **tek bir simülasyon kampanyasına** indiriyor.

## 0. Yorum → eksen haritası

| Eksen | İlgili yorumlar |
|---|---|
| **E1. Katkı iddiası ve literatür** | 1.1, 1.2, 1.3, 2.1 |
| **E2. Alıcı formülasyonu ve varsayımlar** | 1.4, 1.5, 1.7 |
| **E3. İletişim simülasyonlarının adilliği** | 1.6, 1.7, 2.2 |
| **E4. Algılama simülasyonlarının doğruluğu ve adilliği** | 1.3 (AF/bağlaşım), 2.3 |

## 1. Önce sabitlenecek dört anlatı kararı

Bu kararlar tüm cevaplarda ve metinde birebir aynı şekilde kullanılmalı. Çakışma riski en çok buradan doğuyor.

**K1 — Katkı: "yeni dalga biçimi" değil, "çerçeve tasarımı + değerlendirme".**
OCDM'in tek alt-chirp'inin FMCW'ye eşdeğerliği bilinen bir sonuç (R1–R4; özellikle R3'ün K = 1 durumu). Katkı şu üç maddeye indiriliyor: (i) ZC + FMCW + OCDM'den oluşan TDM çerçeve ve FMCW bloğunun aynı anda kanal kestirimi pilotu olarak kullanılması, (ii) eko girişimi ve mobilite senaryolarında OFDM ile **adil** karşılaştırma, (iii) çerçevenin algılama başarımının menzil-Doppler-açı RMSE ve AF ile değerlendirilmesi.
→ Yorum 1.1, 1.2, 1.3, 2.1 cevaplarının hepsi bu tanımı tekrarlar.

**K2 — TDM: üstünlük değil, bilinçli ödünleşim.**
Tek bir gerekçe seti kullanılacak: girişim ve güç paylaşımı yok, SIC gerekmiyor, algılama sinyali veriden bağımsız ve sabit zarflı, FMCW bloğu pilot görevi de görüyor; bedeli zaman kaynağı (veri verimi ≈ %35).
→ R3'ün TDM eleştirisine (1.3) ve Tagliaferri karşılaştırmasına (2.1) **aynı** cümlelerle cevap verilir. "TDM daha iyidir" denmez.

**K3 — Doppler iddiaları yalnızca OFDM'e göre ve adil kestirim altında.**
AFDM/OTFS'nin çift dağılımlı kanalda daha iyi olduğu kabul edilir (1.2). Alıcının quasi-static varsayımı ve bunun yol açtığı yaşlanma/ICI açıkça yazılır (1.7). Fig. 3(b) yorumu, yeniden koşulan adil sonuçlara göre yazılır (2.2).
→ Özet ve sonuçtaki "superior Doppler resilience" ifadeleri kaldırılır.

**K4 — Algılamada OFDM'e üstünlük iddiası kaldırılır.**
Düzeltilmiş baseline ile OFDM'in menzil başarımının OCDM-FMCW ile en az eşit çıkması bekleniyor (2.3). FMCW bloğunun savunulabilir avantajları: veriden bağımsız ve sabit zarflı algılama sinyali, veriye bağlı AF yan loblarının olmaması, dechirp ile düşük karmaşıklıklı işleme, pilotun çifte kullanımı. "Thumbtack" iddiası kaldırılır; chirp'in menzil-Doppler bağlaşımı kabul edilir (1.3).

> **Ön koşul:** K4 ve Yorum 2.3, `PlotRMSEOfdm.m`'deki enjekte edilmiş hata tabanlarının kaldırılmasını gerektiriyor. Bu, metin revizyonundan önce ortak yazarlarla paylaşılmalı; cevap mektubunda da açıkça belirtilmeli.

> **Başlık kararı:** Sonuçlar K3 ve K4'e göre yeniden yazıldığında "High-Mobility" vurgusu zayıflayabilir. İki seçenek: (a) başlığı koru, iddiaları OFDM'e göre sınırla; (b) başlığı çerçeve tasarımına odakla (ör. *"OCDM-FMCW: A Time-Division Dual-Functional Frame Design for ISAC"*). Karar, yeni Fig. 3 sonuçları geldikten sonra verilmeli.

## 2. Tek simülasyon kampanyası

Tüm sayısal yorumlar (1.4, 1.6, 1.7, 2.2, 2.3) **tek bir yeniden koşuyla** kapatılmalı. Aksi halde figürler arası tutarsızlık doğar.

**S0 — Ortak altyapı (önce bu yapılmalı).**
Tek bir parametre dosyası (Tablo I ile birebir): f_c = 3.5 GHz, B = 20 MHz, N = 512, N_F = 256, CP 1/4, PDP [0, −4, −8, −12] @ [0, 200, 500, 1200] ns, ULA 8 eleman. Ortak modüller: kanal üreteci, eko üreteci, hedef üreteci, SNR tanımı, kestirim, tespit. Her iki dalga biçimi de bu modülleri kullanmalı.

**S1 — İletişim (Fig. 3).**
- Dalga biçimleri: önerilen OCDM-FMCW çerçevesi (FMCW pilotlu; `OcdmPaperBasedDfntBlockTypeFmcw.m`, `Communication = true`) ve OFDM.
- **Aynı pilot yükü, aynı yerleşim, aynı kestirici** (DFT tabanlı yumuşatma). Ek olarak **mükemmel CSI** referans eğrileri.
- Senaryolar: A (eko), B (mobilite), C (eko + mobilite, Yorum 1.6). Eko, denklem (13) ile uyumlu olarak BS'nin kendi sinyali; genlik radar denklemiyle; L_h ≥ en büyük eko gecikmesi.
- (Önerilir) Yaşlanma azaltıcı varyant: ardışık iki FMCW bloğu arasında CIR interpolasyonu (Yorum 1.7).
- Renkler dalga biçimine göre (OFDM kırmızı, OCDM mavi), modülasyon marker ile (Yorum 2.2d).

**S2 — Algılama (Fig. 4).**
- `PlotRMSEOfdm.m`'deki enjekte hata terimleri ve ±80/±30'luk pencere kaldırılır.
- OFDM baseline'ı tam sembollü (veri destekli) radar işlemesiyle kurulur.
- Her iki dalga biçimi **aynı hedef kümesiyle** (Tablo I: 30/80/150/300 m + RCS, genlikler radar denklemiyle) ve **aynı tespitle** (CA-CFAR) koşulur.
- Blok içi Doppler modellenir (menzil-Doppler bağlaşımı görünür olsun, Yorum 1.3).
- Adillik normalizasyonu metinde belirtilir (aynı CPI ve/veya aynı toplam enerji).

**S3 — Belirsizlik fonksiyonu (Fig. 5).**
- OFDM AF'si veri dahil edilerek yeniden hesaplanır (yalnızca pilotlu comb değil).
- OCDM-FMCW için yalnızca sıfır kesitler değil, en azından bağlaşımı gösteren bir 2D kesit ya da bağlaşım büyüklüğünün metinde verilmesi.

**S4 — Tablo I** gerçekte koşulan parametrelerle birebir eşitlenir (pilot oranı, hedefler, CPI, çerçeve sayısı).

## 3. Bölüm bölüm metin değişiklikleri

| Bölüm | Değişiklik | Kaynak yorum |
|---|---|---|
| Başlık | (Opsiyonel) yeniden değerlendir | K3, K4 |
| Özet | "novel" kaldır; Doppler iddiasını OFDM'e göre sınırla; algılama iddiasını yeniden yaz | 1.1, 1.2, 2.2, 2.3 |
| Giriş — yeni literatür paragrafı | OTFS → AFDM (OCDM özel durumu) → OCDM/AFDM-FMCW [R1–R4] → süperpozisyon [Tagliaferri] → OCDM gerekçesi (sabit c1, tek taramalı FMCW, düşük karmaşıklık) | 1.1, 1.2, 1.3, 2.1 |
| Giriş — katkılar | K1'e göre yeniden yaz | 1.1 |
| II-A | TDM'yi ödünleşim olarak gerekçelendir; ek yükü (≈ %35 verim) yaz; [R3] ve [Tagliaferri] atfı | 1.3, 2.1 |
| II-C | FMCW üretimi bilinen özellik; R3'ün K = 1 durumu; m_r = 0 için c2 etkisiz | 1.1, 1.3 |
| II-D | LS + DFT yumuşatma denklemleri; sabit genlikli spektrum notu; (9)'daki DFT'nin gerekçesi; Φ = F⁻¹ΓF ile (10)'un sadeleştirilmesi; quasi-static varsayımı + yaşlanma/ICI büyüklükleri | 1.4, 1.5, 1.7 |
| Fig. 2 | Alıcı zinciri: FFT → MMSE → Γ → IFFT | 1.5 |
| II-E | CFAR mi oracle mı, gerçekte yapılanı yaz | 2.3 |
| III | Senaryo adlandırmasını tutarlı yap; Senaryo C ekle; eko modelini denklem (13) ile uyumlu kur | 1.6, 2.2 |
| IV-A | Yeni sonuçlara göre yeniden yaz: taban kaynakları, 16-QAM davranışı, düşük hız davranışı, pilot yerleşimi farkı | 2.2, 1.7 |
| IV-B | Yeni sonuçlara göre yeniden yaz; OFDM üstünlük iddiasını kaldır; AF bölümünde "thumbtack" yerine bağlaşım tartışması | 2.3, 1.3 |
| Tablo I | Koşulan parametrelerle eşitle | 2.2, 2.3 |
| Sonuç | İddiaları K1–K4'e göre yaz; gelecek çalışma: AFDM'e genişletme, DD alanı alıcısı, tek sembollü (K > 1) algılama, PAPR | 1.2, 1.3, 1.7 |

## 4. Sayfa bütçesi

Tahmini eklemeler ≈ 45–50 satır (yaklaşık 1 sütundan biraz fazla):

| Ekleme | Tahmin |
|---|---|
| Giriş literatür paragrafı | 14 satır |
| II-A TDM gerekçesi | 3 satır |
| II-C R3 ilişkisi | 3 satır |
| II-D denklemler + varsayım | 12 satır |
| III Senaryo C | 5 satır |
| IV yeni yorumlar | 8 satır |
| Sonuç | 3 satır |

Yer açma adayları:

- **II-B'deki OCDM tekrarı:** (3) ve (4) numaralı faz dizisi denklemleri tek satıra indirilip [13]'e atıf verilebilir → ~8 satır.
- **(12) RMSE tanımı:** Standart; tek cümleye indirilebilir → ~4 satır.
- **II-C'deki (6) denklemi:** `resizebox` ile sıkıştırılmış uzun denklem; sonucu tek satırda verilebilir → ~4 satır.
- **III'teki parametre tanımları:** Tablo I ile örtüşen tanımlar kısaltılabilir → ~5 satır.
- **Fig. 5:** Üç alt figürden ikiye inilebilir (OFDM + önerilen); comb/block karşılaştırması metne indirilebilir → ~10 satır.
- **Fig. 1:** Yükseklik %15 azaltılabilir → ~4 satır.

→ Toplam kazanç ≈ 35 satır. Kalan fark, IV-A/IV-B'deki tekrarlı cümleler sadeleştirilerek kapatılabilir. Konferansın sayfa sınırı teyit edilmeli.

## 5. İş sırası

1. **Ortak yazarlarla anlatı kararlarını (K1–K4) ve `PlotRMSEOfdm.m` sorununu konuş.** Diğer her şey bunlara bağlı.
2. **S0 ortak altyapıyı kur.** Tek parametre dosyası, ortak modüller.
3. **S1 ve S2'yi koştur.** Önce küçük Monte Carlo ile doğrula, sonra tam koşu.
4. **S3 ve figürleri üret.** Renk düzeni dahil.
5. **Metni yaz.** Önce sonuç bölümleri (IV-A, IV-B), sonra giriş ve özet; iddialar sonuçlara göre şekillensin.
6. **Cevap mektubunu yaz.** Bölüm 6'daki tutarlılık kontrolünü uygula.
7. **Kaynakları doğrula.** R1–R4, Tagliaferri, OTFS/AFDM kaynakları, DFT tabanlı kestirim kaynağı; DOI'ler ve künyeler.

## 6. Cevap mektubu tutarlılık kontrolü

Aşağıdaki çiftler aynı gerekçeyi kullanmalı; farklı cümleler kurulursa hakemler çelişki görür (ikisi de birbirinin raporunu görebilir):

| Çift | Ortak gerekçe |
|---|---|
| 1.3 ↔ 2.1 | TDM = ödünleşim (K2). Hiçbirinde "TDM üstündür" denmez. |
| 1.1 ↔ 1.3 | FMCW üretimi bilinen özellik; katkı çerçeve + değerlendirme (K1). |
| 1.2 ↔ 2.2 | Doppler iddiaları yalnızca OFDM'e göre; AFDM/OTFS daha iyi (K3). |
| 1.3 ↔ 2.3 | AF bölümü: bağlaşım kabul edilir, OFDM AF'si veriyle hesaplanır (K4). |
| 1.4 ↔ 1.5 ↔ 1.7 | II-D tek seferde yeniden yazılır; denklemler, DFT gerekçesi ve quasi-static varsayımı aynı akışta. |
| 1.6 ↔ 2.2 | Senaryo C, Fig. 3'ün adil yeniden koşusunun parçası olarak eklenir. |

## 7. Riskler

- **Algılama sonucu tersine dönebilir.** Düzeltilmiş baseline ile OFDM menzilde daha iyi çıkabilir. Bu durumda katkı çerçeve tasarımı ve iletişim tarafına kayar; başlık ve özet buna göre yazılmalı.
- **Senaryo C yüksek hızda OCDM'in aleyhine çıkabilir.** Sonuçlar olduğu gibi raporlanmalı; K3 zaten bunu karşılıyor.
- **Adil kurulumda Fig. 3'teki fark küçülebilir.** Kalan fark muhtemelen kodsuz iletimdeki frekans çeşitlemesinden gelir; bu da [13] ile desteklenebilir.
- **Sayfa sınırı.** Bölüm 4'teki kısaltmalar yetmezse Fig. 5 tamamen metne indirilebilir.
- **Zaman.** Kritik yol S0–S2; simülasyonların yeniden koşulması en uzun iş.
