# Käyttäjän tehtävälista (TEHTAVAT.md)

Tähän tiedostoon kirjoitat uudet tehtävät, ideat ja korjaustoiveet. Agentti lukee tämän tiedoston sessioiden alussa ja aina kun työvaihe päättyy (ks. CLAUDE.md kohta 1, "Käyttäjän tehtävälista").

**Näin lisäät tehtävän:** kirjoita yksi rivi tai lyhyt kappale kohdan **Uudet** alle. Merkitse tarvittaessa alkuun:
- `[KIIRE]` agentti tekee tämän heti kuluvan työvaiheen jälkeen
- `[ENNEN X]` tee ennen tiettyä työvaihetta (kirjoita X)
- ilman merkintää tehtävä menee jonoon työjärjestyksen (CLAUDE.md kohta 9) mukaan
- `[KYSY]` agentti kysyy sinulta tarkennuksen ennen aloitusta

Kirjoita tehtävä omin sanoin; spoilerisääntö koskee agentin raportteja, ei sinun merkintöjäsi. Agentti ei muokkaa kohtaa **Uudet** muuten kuin siirtämällä tehdyn tehtävän kohtaan **Tehty**.

---

## Uudet

[KYSY] **Mekanismit (25.11., käyttäjän lista).** (1) Goblinin pitää olla heikompi (jokainen tappo on ihme, opportunismin tärkeys), eikä goblin saa pystyä tappamaan kaikkia ekassa paikassa ennen siirtymistä seuraavaan alueeseen: heikoimmat saa yllättämällä ja sitten siirrytään eteenpäin (muita alueita ei heikennetä). (2) Ensimmäinen tarkkailu vie kaikki MP. [TEHTY 25.11.] (3) Kuolemasta joutuu kokonaan alkuun (paitsi että syntyy eri kohtaan luolaa). [ristiriidassa päätöslokin 18.11. kanssa: kysytty] (4) Pelaajalle varustepaikat: kädet, torso, pää, amuletti, kaksi sormusta, vyö, saappaat, ase. (5) Hyökkäyksen visualisointi vain, kun isku tekisi yli 5 % vahinkoa. [TEHTY 25.11.] (6) Kartta vain kerää tietoa eikä kartoita kaikkia alueita valmiiksi.

[ENNEN F8-bugit] **Alueiden laajennus: noin 3 kertaa enemmän huoneita (22.11.).** Korvaa työjärjestyksen kohdan "luolan tasojen suurentaminen" (15 % suurempi kammio) tällä; tehdään siinä kohdassa, eli alueiden r2–r6 työn jälkeen ja ennen F8-bugeja. Tee ensin aloitusalueelle; muille alueille vasta kun käyttäjä on pelannut sen ja hyväksynyt.

**Tavoite:** alueella noin 3 kertaa nykyistä enemmän kammioita, tiloja ja käytäviä (ei isompia huoneita, vaan enemmän huoneita). Vihollismäärä ei kasva samassa suhteessa, joten viholliset eivät kuhise vieri vieressä.

**Perustelu (käyttäjä):** (1) viholliset eivät saa olla vieri vieressä; (1.1) ekosysteemissä vierekkäiset lajit olisivat jatkuvassa kitkassa, joten reviirit tarvitsevat välimatkaa; (2) kahden eri vihollisen (ei samasta pesästä) yhtäaikainen hyökkäys on erityinen tapahtuma, ei arkipäivää (ks. tilannetaju).

**Muutos:**
- Reviirit ja välimatkat realistisesti: pesät ja kulkijat erillään niin, että kohtaamiset ovat tarkoituksellisia, ja reviirien rajoilla näkyy kitkaa (jäljet, raadot, merkinnät).
- Lisätyt tilat eivät saa olla tyhjää kävelyä: niihin löydettävää (jäljet, raadot, kätköt, oikotiet, ympäristön laukaisimet, lepopaikat, historia), luolien muotosääntöjen mukaan vaihtelevaa mittakaavaa.
- Säilytä alueiden omat rakenteet (sokkelo, kuilu ja silta, pylväshalli, ryömintätilat, kerroksellinen r5) ja sovita data uudelleen (pesät, aarrehuoneet, tilat, kätköt, siirtymät).
- Seuraa suorituskykyä ja generointi-/testiaikoja (sarja nyt 19–31 min); jos aika kasvaa selvästi, kerro ja ehdota ratkaisu (esim. välimuisti) ennen kuin jatkat muille alueille.
- Tarkista samalla saumat, kulkuyhteydet, sijoittelu ja proppitarkistus kuten 20.11. suurennuksessa.

Raportoi järjestelmätasolla ilman sisällön nimiä ja kerro, mitä testaan pelissä.


[ENNEN F8-bugit] **Aarrehuoneet harvinaisiksi löydöiksi (22.11.).** Tehdään alueiden laajennuksen yhteydessä (sama kohta työjärjestyksessä).

**Tavoite:** koko luolassa noin 2 aarrehuonetta (nyt 8: r1 2, r2 2, r3 2, r4 1, r5 1), ja jokaisen pitää tuntua oikealta löydöltä, ei reitin varrelta osuvalta huoneelta. Esimerkki käyttäjältä: r5:n toinen kerros (liittyy r5:n yläkerrosten kammioihin, jotka ovat vielä tekemättä).

**Muutos:**
- Sijoitus vaikeasti löydettäviin, tutkimista vaativiin paikkoihin: yläkerrokset, piilotetut sivureitit, kulku joka pitää ensin huomata tai avata (esim. ympäristön laukaisin, ryömintärako, kiipeäminen). Ei pääreitin varrelle.
- Realistinen syy: jokaisella huoneella on oma tarina siitä, miksi se on siellä ja kuka sen rakensi tai kätki; vihjeitä ja jälkiä ympäristössä ennen löytöä (tutkimisen palkinto: tieto ja historia).
- Molemmat huoneet ovat ainutkertaisia ulkoasultaan, vartioinniltaan ja lukitukseltaan (lukitus- ja vartiointijärjestelmä on jo olemassa, `rooms.json` `security`).
- Palkinto vastaa harvinaisuutta (selvästi arvokkaampi kuin muut löydöt).
- Poistettujen aarrehuoneiden tilalle muuta löydettävää (kätköt, irtoesineet, raadot), jotta tutkiminen palkitsee edelleen tasaisin välein.

Raportoi järjestelmätasolla paljastamatta huoneiden paikkoja tai sisältöä, ja kerro, mitä testaan pelissä.


---

## Työn alla

**Aloitusruudun tausta (23.11., käyttäjä).** Tykkäsin vanhasta aloitusruudusta, jossa luolan muodot pyörivät taustalla. Nykyisen taustan voi ottaa kokonaan pois ja laittaa vanhan luolan muotojen pyörimisen taustalle. (Agentti B: tausta vaihdettu kameralennoksi pelin omassa luolassa vinjetilla; odottaa käyttäjän katsomista.)

(agentti siirtää tähän tehtävän, kun aloittaa sen)

---

## Tehty

- 26.11.2026 **Pelottavuus (näytös I, kohta a):** merkitty tehdyksi käyttäjän päätöksellä; toteutettu osittain (heikko alku, vihjeäänet, reviirivaroitus, iskun ennakko), pelitestaamatta.
- 26.11.2026 **Alueiden r2–r5 työ aloitusalueen mallilla (osa):** r2 10 kammiota (+5), r3 ja r4 kumpikin 8 (+2), uudet kulkijat, pesien yöreitit kaikilla alueilla; aarrehuoneita koko luolassa 2 (muiden alueiden huoneet muutettu piilotetuiksi kätköiksi), r5:n huoneelle vihjejäljet, ahdas rako ja vartija. Tekemättä: r5:n uudet kammiot (torni), r6:n oma osuus.
- 26.11.2026 **Kiviheimon ohijuoksu estetty:** reviirin laukaisuetäisyys kasvaa pelaajan nopeuden mukana, välitön valppaus reviirin sisällä, pitkä ennakoiva syöksy ja heimon varoitusketju (kaikki kivisukuiset); uusi testi. Pelitestaamatta: tuntuma.
- 26.11.2026 **Siirtymäaukot luonnollisiksi:** ei porttia eikä kehystä, kallioon leikkautuva epäsäännöllinen musta rako; kolme tyyliä (kolo, tunnelin pää, matala rako).
- 26.11.2026 **Dialogijärjestelmä:** data (`data/dialogue.json`), ehdot ja vaikutukset, noir-dialogi-ikkuna (valinnat 1–9, Esc), E-laukaisin; 3 puhuvaa hahmoa ja ensimmäisen ulospääsyn kohtaus; testit. Pelitestaamatta: ikkunan ulkoasu ja tuntuma.
- 26.11.2026 **Ulkoalue:** reitinseuraaja (kärryt ja kulkijat tiellä, väistävät pelaajaa) ja 1 km metsäreitin suorituskykyprototyyppi ja luokka (`ForestRoute`, noin 107 fps); metsä ei vielä alueena (suunnitelma `docs/forest_proto.md`).
- 26.11.2026 **Bugiraportit:** 7 raporttia merkitty "Korjattu, tarkistamatta pelissä" (HP-luvut, nimenmuutokset, siirtymäaukko, kitin esineet, ?-näppäin).
- 25.11.2026 **Taistelun muutokset, kohta 3 (hyökkäys takaa-ajossa):** vihollinen lataa iskun jo syöksyetäisyydeltä liikkeessä, tähtää pelaajan ennakoituun paikkaan, syöksy on pidempi ja osuma hidastaa pelaajaa; lajikohtainen säätö datassa. Tarkistamatta pelissä: osumatuntuma ja ajoitukset.
- 25.11.2026 **Aarrehuoneet harvinaisiksi (aloitusalue):** vihjejäljet, arvokkaampi palkinto ja fyysinen piilotus (ahdas rako, johon mahtuu vain pieni muoto). Muut alueet odottavat hyväksyntää.

- 25.11.2026 **Luolan rakennettu ympäristö: vain kivi** (kaikki luolan rekvisiitta kivisiksi vastineiksi: pylväät, kivenpalat ja työ- ja tulipaikka; tutkittavat tekstit päivitetty; aarrehuoneet ovat jo kivisiä). Tarkistamatta pelissä: sopivuus ilmeeseen; nahkasuojat ja olkivuoteet jäivät (eivät puuta).
- 23.11.2026 **Ei irrallisia patsaita:** irralliset patsaat poistettu kaikilta alueilta, patsaskoodi säilyy kokonaisuuksia varten.

- 24.11.2026 **Vihollisten pakeneminen, tilannetaju ja uudelleenasutus** (commitit 9ab2d85, 74c9c08 ja uudelleenasutuksen commit): pako kulkee navigointireittiä päämäärään ja nurkassa taistelee, toverin kuolema ja pesän tuho leviävät aistien kautta säteellä lajikohtaisin reaktioin, tyhjennettyyn alueeseen palaa asukkaita siirtymän kautta (ainutkertaiset eivät). Tarkistamatta pelissä: tuntuma ja tasapaino; vihollisten väistäminen toisiaan ja yhteinen ärsykejärjestelmä laajemmin (haju, ääni) jäävät jatkoon.
- 24.11.2026 **Aloitusalueen laajennus, vaiheet 2–4** (commitit 2036302, vaihe 3 ja e6c5162): 24 kammiota ja tilaa, 2 uutta kulkijaa, 2 kätköä, rauniokokonaisuus. Muut alueet vasta hyväksynnän jälkeen.

- 21.11.2026 **Taistelun muutokset, kohdat 1 ja 2** (commit e24f7a9): kevyt isku yhteen kohteeseen, raskas enintään kolmeen kapeassa kaaressa (sivukohteet 1/3 vahinkoa, ei keskeytystä); sitkeys: immuniteetti keskeytyksen jälkeen, koko ratkaisee, jatkuva hakkaaminen laukaisee lajikohtaisen reaktion; luvut `balance.json` ja `survival.json` (`poise`); testi `test_poise`. Tarkistamatta pelissä: osumatuntuma ja ajoitukset.
