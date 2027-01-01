# Laporan baris "mepet" (tanpa sisa ruang)

Dibuat oleh `tools/laporan-slot.py` dari `translations/*.csv`.

Arti istilah:

| Istilah | Arti |
|---|---|
| pelanggaran | `len(Translation) > len(Original.rstrip())` — **0** berarti aman dipatch |
| mepet tanpa sisa | terjemahan **pas** sepanjang aslinya; muat, tapi tidak bisa ditambah 1 karakter pun |
| slot-nominal | `SlotLen` (jarak offset) lebih kecil dari panjang string **aslinya** — angka itu bukan batas nyata, jadi bukan risiko |

## Ringkasan

| Metrik | Jumlah |
|---|---|
| Baris unik (semua CSV, didedupe) | 19791 |
| Mepet tanpa sisa | **2080** |
| Slot-nominal (bukan batas nyata) | 220 |

## Sebaran per entry

| Entry | Baris mepet |
|---|---|
| `1450` | 681 |
| `10` | 248 |
| `35` | 84 |
| `SLUS` | 53 |
| `79` | 34 |
| `81` | 33 |
| `120` | 29 |
| `65` | 26 |
| `68` | 26 |
| `83` | 25 |
| `116` | 23 |
| `119` | 23 |
| `70` | 23 |
| `94` | 22 |
| `74` | 21 |
| `88` | 21 |
| `93` | 21 |
| `101` | 20 |
| `118` | 20 |
| `121` | 20 |
| `126` | 20 |
| `73` | 19 |
| `76` | 19 |
| `89` | 19 |
| `103` | 18 |
| `115` | 18 |
| `125` | 18 |
| `69` | 18 |
| `80` | 18 |
| `87` | 18 |
| `96` | 18 |
| `75` | 17 |
| `77` | 17 |
| `90` | 17 |
| `102` | 16 |
| `117` | 16 |
| `100` | 15 |
| `67` | 15 |
| `78` | 15 |
| `84` | 15 |
| `92` | 15 |
| `95` | 15 |
| `97` | 15 |
| `105` | 14 |
| `127` | 14 |
| `106` | 13 |
| `71` | 13 |
| `86` | 13 |
| `91` | 13 |
| `123` | 12 |
| `85` | 12 |
| `104` | 11 |
| `107` | 11 |
| `124` | 11 |
| `66` | 11 |
| `108` | 10 |
| `112` | 10 |
| `72` | 9 |
| `82` | 9 |
| `99` | 9 |
| `122` | 8 |
| `98` | 8 |
| `109` | 7 |
| `1461` | 5 |
| `36` | 5 |
| `1460` | 3 |
| `110` | 1 |
| `111` | 1 |
| `113` | 1 |
| `114` | 1 |
| `1459` | 1 |

## Contoh terpanjang (30)

| Entry | Index | Panjang | Asli | Terjemahan |
|---|---|---|---|---|
| `1450` | 1178 | 325 | Meanwhile in Jin, word of Sun Hao's atrocities had reached the ears of the Emperor Sima Yan, and he saw this as an opportunity to eliminate Wu and achieve total conquest. Sima Yan placed Du Yu in charge of the Jin Army and ordered an invasion by both land and water. The Jin Army slowly advanced on the Wu capital of Jian Ye. | Sementara di Jin, kabar kekejaman Sun Hao mencapai telinga Kaisar Sima Yan, dan ia lihat ini sebagai kesempatan menghilangkan Wu dan mencapai penaklukan total. Sima Yan tempatkan Du Yu bertanggung jawab atas Tentara Jin dan memerintahkan invasi oleh kedua tanah dan air. Tentara Jin perlahan-lahan maju di ibukota Wu Jian Ye. |
| `1461` | 112 | 291 | Sun Jian put an end to Dong Zhuo. However, as soon as the battle was over, the governors immediately began to plot against each other, shamelessly competing for the throne. Sun Jian came up with a plan and encouraged rumors that he possessed one of the proofs of imperium, the Imperial Seal. | Sun Jian mengakhiri kekuasaan Dong Zhuo. Namun, begitu pertempuran berakhir, para gubernur segera mulai bersekongkol saling, bersaing tanpa malu-malu untuk merebut takhta. Sun Jian menyusun rencana dan menyebarkan rumor bahwa ia memiliki salah satu bukti kekuasaan, yaitu Meterai Kekaisaran. |
| `1461` | 7 | 286 | Meanwhile, Liu Bei, who had been staying in Jing Province, fled with his loyal followers toward Jiang Ling in order to escape the clutches of Cao Cao. Fearing that Liu Bei would establish a power base, Cao Cao immediately organized a force to hunt down Liu Bei and set out on his trail.  | Sementara itu, Liu Bei, berada di Provinsi Jing, melarikan diri bersama para pengikut setianya menuju Jiang Ling untuk menghindari cengkeraman Cao Cao. Karena takut Liu Bei akan membangun markas kekuasaan, Cao Cao segera mengerahkan pasukan untuk memburu Liu Bei dan menyusuri jejaknya. |
| `1461` | 17 | 286 | Meanwhile, Liu Bei, who had been staying in Jing Province, fled with his loyal followers toward Jiang Ling in order to escape the clutches of Cao Cao. Fearing that Liu Bei would establish a power base, Cao Cao immediately organized a force to hunt down Liu Bei and set out on his trail.  | Sementara itu, Liu Bei, berada di Provinsi Jing, melarikan diri bersama para pengikut setianya menuju Jiang Ling untuk menghindari cengkeraman Cao Cao. Karena takut Liu Bei akan membangun markas kekuasaan, Cao Cao segera mengerahkan pasukan untuk memburu Liu Bei dan menyusuri jejaknya. |
| `1461` | 193 | 286 | Following this, Dong Zhuo's servant Guo Si and his men overran Chang An. Though he should be hailed as the hero who brought down Dong Zhuo, Lu Bu was chased from the capital he had helped save. After wandering for a time, he eventually came to Xia Pi, which was watched over by Liu Bei.  | Setelah itu, Guo Si, pelayan Dong Zhuo, dan anak buahnya menyerbu Chang An. Meskipun seharusnya ia dipuji sebagai pahlawan menjatuhkan Dong Zhuo, Lu Bu diusir dari ibu kota ia bantu selamatkan. Setelah mengembara selama beberapa waktu, akhirnya dia tiba di Xia Pi, diawasi oleh Liu Bei. |
| `1450` | 854 | 247 | R, who had become Prime Minister of Shu and chief advisor to Liu Chan, arranged to renew peaceful relations with Wu, and requested to begin a campaign south. His aim was to quell the uprisings in Nan Zhong, and eliminate any threats from the rear. | R, jadi Perdana Menteri Shu dan penasihat kepala Liu Chan, diatur untuk memperbarui hubungan damai dengan Wu, dan meminta untuk mulai kampanye selatan. Tujuannya untuk memadamkan pemberontakan di Nan Zhong, dan menghilangkan ancaman dari belakang. |
| `1450` | 5311 | 242 | R use a chain strategy in which his ships were linked from bow to stern, ostensibly to minimize rocking and the seasickness associated with it. However, the real motive was to make the coming fire attack against the fleet even more effective. | R pakai strategi rantai di mana kapalnya dihubungkan dari busur ke buritan, pura-pura untuk meminimalkan goyang dan mabuk laut terkait dengan itu. Namun, motif sebenarnya untuk membuat serangan api datang terhadap armada bahkan lebih efektif. |
| `1461` | 53 | 236 | Under the circumstances, Cao Cao had to be mindful of Sun Quan, master of Wu, who had built a strong foundation at Jiang Dong. Seizing a powerful naval force at Jing Province, Cao Cao advanced towards Chi Bi, intent on bringing down Wu. | Dalam situasi seperti itu, Cao Cao harus waspada terhadap Sun Quan, penguasa Wu, membangun fondasi kuat di Jiang Dong. Setelah merebut pasukan angkatan laut kuat di Provinsi Jing, Cao Cao maju menuju Chi Bi dengan maksud menaklukkan Wu. |
| `1450` | 1091 | 223 | R feigned an illness and withdrew from public life, and his two sons soon followed suit. This was, of course, a ploy by the Sima family to display weakness, so that Cao Shuang would be lulled into a false sense of security. | R pura-pura sakit dan mengundurkan diri dari kehidupan publik, dan kedua anaknya segera mengikutinya. Ini adalah, tentu saja, taktik oleh keluarga Sima menampilkan kelemahan, sehingga Cao Shuang tertarik ke rasa aman palsu. |
| `1450` | 1972 | 223 | R's third son. During the fall of Jing, he suffered major wounds and fled to Bao Jia Zhuang to recover. During the Southern Campaign, he returned to Shu and led their attack, managing to capture Meng Huo during the process. | Anak ketiga R. Selama kejatuhan Jing, ia menderita luka besar dan melarikan diri ke Bao Jia Zhuang pulih. Selama Kampanye Selatan, dia kembali ke Shu dan memimpin serangan mereka, tangkap Meng Huo selama proses berlangsung. |
| `1450` | 4237 | 220 | R by saying that while she was plain to look at, her intelligence made her a good match for him, although one theory holds that the rumors of her plainness were spread as a ruse, and that she was in fact quite beautiful. | R kata bahwa sementara dia jelas melihat, kecerdasannya membuatnya cocok baik baginya, meskipun satu teori memegang bahwa rumor tentang kecerobohannya menyebar sebagai tipu muslihat, dan bahwa dia sebenarnya cukup indah. |
| `1450` | 3398 | 199 | An officer of Wei. As giant as a bear, it was said that his face was black and his eyes were yellow. He fought with enormous strength and wielded a sixty-pound pole axe and a shooting star. He gained  | Seorang perwira Wei. Seperti raksasa sebagai beruang, dikatakan bahwa wajahnya hitam dan matanya kuning. Dia berjuang dengan kekuatan besar dan memegang kapak ringan dan bintang jatuh. Dia memperoleh |
| `1450` | 4708 | 190 | R's counsel, abandoning himself to wine and women. When he finally came to his senses, he prohibited drinking in the castle, but lost his men's trust. He was captured after being betrayed by  | Pengacara R, meninggalkan dirinya di anggur dan wanita. Ketika ia akhirnya sadar, ia dilarang minum di kastel, tapi kehilangan kepercayaan anak buahnya. Dia ditangkap setelah dikhianati oleh |
| `1450` | 1105 | 186 | R was made a high ranking cavalry general. Together, they held complete authority over Wei. The Emperor Cao Fang soon grew fearful of the brothers, and plotted to remove them from power. | R jend kavaleri tingkat tinggi. Bersama-sama, mereka memegang kekuasaan penuh atas Wei. Kaisar Cao Fang cepat tumbuh takut saudara-saudara, dan berencana menghapus mereka dari kekuasaan. |
| `1450` | 1843 | 179 | R's rear flank while stationed at Gong An, but surrendered when invaded by the Wu Army. He attempted to rejoin Shu at Yi Ling, but was denied and executed for causing the death of  | Sayap belakang R saat ditempatkan di Gong An, tapi menyerah saat diserang pasukan Wu. Dia mencoba bergabung Shu di Yi Ling, tapi ditolak dan dieksekusi karena menyebabkan kematian |
| `1450` | 5354 | 173 | R's forces to the stronghold by making it appear undefended and then launched a deadly attack from archers hidden in the drained moat. And after the Shu victory at Jie Ting,  | Pasukan R ke benteng membuatnya muncul tanpa pertahanan dan lalu meluncurkan serangan mematikan dari pemanah tersembunyi di parit kering. Dan setelah menang Shu di Jie Ting, |
| `1450` | 3050 | 169 | A Yellow Turban officer. After the Yellow Turban Rebellion, he became the leader of a group of bandits. He tried to steal Red Hare, but after finding that it belonged to  | Seorang perwira Serban Kuning. Setelah pemberontakan Serban Kuning, dia jadi pemimpin sekelompok bandit. Dia mencoba mencuri Red Hare, tapi setelah menemukan bahwa milik |
| `1450` | 5780 | 163 | A people who inhabited an area from the Mongolian steppes to northern China. Their lineage is unclear, but they may be a blend of Mongolic and Turkic peoples. Modu  | Sebuah orang dihuni daerah dari steppes Mongolia ke Cina utara. Garis keturunan mereka tak jelas, tapi mereka mungkin campuran dari orang Mongolik dan Turkic. Modu |
| `1450` | 2810 | 145 | A Wu officer. Already an accomplished warrior, he devoted himself to learning and became a paradigm of wisdom and valor after being admonished by  | Seorang perwira Wu. Sudah pejuang dicapai, ia mengabdikan diri belajar dan jadi paradigma kebijaksanaan dan keberanian setelah diperingatkan oleh |
| `1450` | 2151 | 140 | A Yellow Turban rebel. After the Yellow Turban Rebellion, he led a group of surviving followers and captured Ru Nan. After being captured by  | Pemberontak Serban Kuning. Setelah Pemberontakan Serban Kuning, dia memimpin kelompok pengikut selamat dan tangkap Ru Nan. Setelah ditangkap |
| `1450` | 4673 | 136 | R died of illness, but the Yellow Turbans continued their attacks across the land and thus became a major cause of the Later Han's fall. | R meninggal karena penyakit, tapi Serban Kuning melanjutkan serangan mereka seluruh negeri maka jadi penyebab utama kejatuhan Akhir Han. |
| `1450` | 895 | 133 | Finally, Meng Huo enlisted the aid of troops who wore armor made of rattan that was said to deflect swords and arrows alike. However,  | Akhirnya, Meng Huo meminta bantuan pasukan memakai baju besi terbuat dari ular dikatakan buat menangkis pedang dan panah sama. Namun, |
| `1450` | 1701 | 128 | R forces that attacked and protected Xian. Later, he received a jeweled leather belt from Emperor Xian with a message to execute  | Pasukan R serang dan melindungi Xian. Kemudian, ia menerima sabuk kulit permata dari Kaisar Xian dengan pesan untuk mengeksekusi |
| `1450` | 3291 | 125 | R when trying to flee. Historically, is said to have been modeled after the last Yellow Turban leader at Wan Castle, Sun Xia. | R ketika mencoba kabur. Secara historis, dikatakan dimodelkan setelah pemimpin Serban Kuning terakhir di Kastel Wan, Sun Xia. |
| `1450` | 5659 | 123 | R. This resulted in a crushing defeat to the Wei forces. Many officers petitioned for his life to be spared, but it is said  | R. Ini menghasilkan kekalahan menghancurkan bagi pasukan Wei. Banyak perwira memohon agar hidupnya diampuni, tapi dikatakan |
| `1450` | 3744 | 121 | R attacked Wu, he took a group of troops and built a phony castle, which deceived the Wei forces, allowing him to escape. | R serang Wu, ia ambil sekelompok pasukan dan membangun kastel palsu, menipu pasukan Wei, memungkinkan dia melarikan diri. |
| `10` | 1659 | 119 | If you can stand shoulder to shoulder with the Tiger of Jiang Dong, you are indeed a soldier of uncommon quality.@01659 | Jika kau bisa berdiri bahu-membahu dengan Harimau Jiang Dong, kau memang prajurit dengan kualitas yang tak biasa.@01659 |
| `1450` | 653 | 118 | R lost all hope of victory and ultimately surrendered. In 214 AD, the territories of Shu all fell under the control of  | R kehilangan semua harapan kemenangan dan akhirnya menyerah. Pada 214 Masehi, wilayah Shu semua jatuh di bawah kendali |
| `1450` | 1149 | 115 | R ultimately fell on his youngest son Sun Liang. Still only a child, Sun Liang was placed under the guardianship of  | R akhirnya jatuh pada putra bungsunya Sun Liang. Masih hanya seorang anak, Sun Liang ditempatkan di bawah perwalian |
| `1450` | 1968 | 116 | R took Shu, he and his father protected Jing. Captured by Wu at Mai Castle, he suffered the same fate as his father. | R membawa Shu, dia dan ayahnya melindungi Jing. Ditangkap oleh Wu di Kastel Mai, ia alami nasib sama seperti ayahnya |
