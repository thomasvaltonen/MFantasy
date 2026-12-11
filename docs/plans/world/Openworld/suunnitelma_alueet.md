# Ulkomaailman alueet tuotantotasolle (11.12.2026, käyttäjän pyyntö)

Käyttäjä: "Work on the outside world. Make it production level stuff. Develop the distinct areas. Work independently for 20 hours."

Pohja: `suunnitelma_kartta.txt`, `suunnitelma_kartan_toteutus.md`, `docs/core/story.md`, `docs/core/pelin_suunta.md`. Maantiede ja reitit pysyvät (`data/openworld.json`); tämä työ tekee jokaisesta alueesta oman paikkansa.

## Lähtötaso (kuvat `debug/openworld/*before_*`)
Kaikilla alueilla sama vihreä maa ja sama ruohotupsu; kaupunki paljas ruskea kiekko ja pienet talot hajallaan; satama niitty; Sunken Hollows tasainen hiekkaympyrä; rauniot tiilipinoja; pellot ruskeita raitoja; rämeen vesi ruutukuvioinen.

## Periaatteet
- Jokaisella alueella oma **maa** (2 sävyä, polun sävy), **kasvillisuus** (yksi hallitseva puulaji metsää kohti, käyttäjä 4.12.), **ilma** (sumu, valon sävy), **ääni**, **maamerkki**, **asukkaat** ja **oma tarina**, joka kytkeytyy muihin.
- Sopii luontevasti: ei koriste-efektejä ilman syytä; kitit kokonaisuuksina.
- Puhuvat vain kommunikoivat lajit. Ei tehtävämerkkejä eikä ilmoitustaulua.
- Kaikki dataan (`data/openworld.json`, `dialogue.json`, `quests.json`).

## Alueet
| Alue | Maa ja kasvit | Ilma ja ääni | Rakennettu | Tarinalanka |
|---|---|---|---|---|
| Frost-Spire Peaks | lumi, harmaa kivi, kapeat männyt | kylmä kirkas, tuuli | vartiokivet, jäätynyt kiipeilijä | kuka kiipesi ennen sinua |
| Abyssal Cavern | musta basaltti, ei kasveja, luut | tumma, matala jylinä | suuri halkeama, portaat, soihdut | lämpö alhaalta (näytöksen IV siemen) |
| Great Forest (Weaver's Woods) | tumma sammalmaa, vanhat tammet tiheässä, kaatuneet rungot, sienet, saniaiset | vihreä hämärä, linnut / yöllä pöllöt | hämähäkinverkot, kotelot, hylätty hiilimiilu | kutojan ruokakomero |
| Blood-Tooth Camp | tallattu punaruskea maa, kannot, luut | savu, rummut, tuli | paalutus, teltat, häkit, nahkatelineet, toteemit | vanki häkissä; kenelle leiri kerää väkeä |
| Still Mere | viileä sinivihreä, koivut, kaislat | tyyni, vesi, sammakot | uponnut pyhäkkö, laituri, soutuvene | kolme lamppua |
| Old Stones | nummi (ruskeanvioletti kanerva), kivet | tuuli | kehä, alttarikivi, hautakummut | eriväriseksi maalattu hahmo (ennustus) |
| Broken Crags | harmaa soramaa, käppyräpuut | kova tuuli, korpit | sortunut rajalinnake | linnakkeen päällikön kertomus |
| Lost Cave | sama kivimaa, pimeä suu | hiljaisuus | luola, uhrikivet | aave ja unohdettu uhri |
| Howling Mine | okra ja kuona, kuolleet puut | ulvonta aukosta | nostotorni, kiskot, vaunut, kuonakasat | viimeinen rivi nimiä |
| Sunken Hollows | vaalea möyhitty savi, kuopat, luut | kärpäset, tihku | kaivetut kummut, kolot | rottien pesä ja pellot |
| Oakhaven Fields | kultainen vilja, aidat | lintuja, tuulimylly | pellot, aumat, variksenpelätin, riihi | viljavarkaat |
| Valeria | mukulakivi | väen häly, kello | muuri, porttitorni, kadut, tori, linna | kapteenin selvitys kalliosta ja kaivoksesta |
| Satama | hiekka, kivilaituri | aallot, lokit | laiturit, varastot, veneet, verkot, nosturi | valot merellä yöllä |
| Whispering Fen | tumma muta, kuolleet puut, kaislat | sumu, sammakot, kuiskaus | lankkusilta, uponneet paalut, paalutalo | kuiskaavat lyhdyt |

## Työjärjestys
1. Biomijärjestelmä: alueen oma maa, polku ja kasvillisuus (`openworld.json` `biomes` + `zones`), kaukomaisema samoin, vesi ja vuorten rinteet siistiksi.
2. Ilma ja ääni alueittain.
3. Rakennettu: yhteinen kivimuuraus raunioille, sitten alue kerrallaan; kuvat jokaisesta.
4. Elämä: asukkaat, eläimet, löydöt, tehtävät, keskustelut.
5. Viimeistely: suorituskyky, kävelytestit, testit, vienti.

## Hyväksymisehdot
Jokainen alue tunnistaa kuvasta ilman nimeä; reitit käveltävissä; rakennusaika enintään nykyinen + 1 s; ruutuaika p99 ei yli 25 ms (720p).

## Tila 11.12.2026
Vaiheet 1–5 tehty. Toteutunut sisältö poikkeaa taulukosta: Lost Cavelle ei tehty omaa tarinaa (aave on jo paikalla), Sunken Hollows kytkeytyy peltoihin Tenantin tehtävällä. Hyväksymisehdot: reitit käveltävissä (headless, molempiin suuntiin), rakennusaika noin +1 s, ruutuaika sama kuin ennen työtä samassa kuormassa mitattuna (25 ms:n ehtoa ei voitu todentaa).
