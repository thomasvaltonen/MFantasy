# Kykyjärjestelmä: ehdotus (10.12.2026, keskustelu kesken, ei toteuteta ennen käyttäjän pyyntöä)

Pohja: `docs/core/ideas.md` (goblinin kykyjärjestelmä ja sparraus 10.12.). Sama sisältö annettiin käyttäjälle chatissa englanniksi.

## Säännöt
4 yhteistä taitopaikkaa; enintään yksi pako (Burrow / Void Step / Cloak); aistikyky ei vie paikkaa; hexit yksi paikka, muunnelma valitaan levossa. Fyysiset staminalla, yliluonnolliset manalla. Jokaisella kyvyllä näkyvä ennakko (vähintään 0,8 s) ja vastakeino, myös vihollisella. Suuret ja vahvemmat eivät hallittavissa. Kyvyt eivät muuta ulkoasua.

## Hankinta
Neljä reittiä: taistelu, syöminen, käytös, löytö. Eteneminen näkyy; kyvyn väistäminen tai vastaaminen antaa enemmän kuin pelkkä kaato (ei jauhamista). Ensimmäinen näkeminen antaa vihjeen reitistä.

## Kyvyt (cd s / hinta)
| Kyky | Lähde / reitti | Vihollisen versio ja vastakeino | Hinta |
|---|---|---|---|
| Maapiikit | sammalgolem / taistelu | maa halkeilee, astu sivuun; piikit jäävät esteeksi 4 s | 14 / 20 st |
| Venom Spit | myrkylliset / syöminen | pää nousee, väistö | 8 / 12 st |
| Life Absorber | epäkuolleet / taistelu | lanka näkyy, katkaise iskulla; vaatii veren | 25 / 15 mp, paikallaan |
| Terrifying Scream | luolan pedot / taistelu | sisäänhengitys, raskas isku keskeyttää | 22 / 14 mp |
| Burrow | syöpäläiset / syöminen | multakumpu liikkuu, tömäytys | 25 / 20 st |
| Void Step | tyhjyys / löytö | väreily kohteessa | 10 / 12 mp |
| Cloak | varjo-olennot / taistelu | ilma väreilee, ääni paljastaa | 28 / 15 mp |
| Hex (madness, confusion, fear) | mielenhallitsijat / taistelu | silmät hehkuvat, näköyhteys poikki | 24 / 18 mp |
| Doppelganger | löytö | kaksonen ei jätä jälkiä | 30 / 20 mp |
| Void Trap | löytö | vääristymä näkyy maassa | 20 / 16 mp |
| Predator's Sight | käytös: väijytykset | ei; punainen usva, kyykyssä paikallaan 2 s | ei paikkaa |
Uudet ideat: Web Line (ansalanka), Play Dead, Bait Mark (saalistaja kohdistuu merkittyyn), Stone Stillness, Ceiling Cling, Mimic Call.
Soul Devourer: ehdotus pudottaa (päällekkäin Life Absorberin kanssa).

## Evoluutiohaarat
Mikään kyky ei ole lukittu muodon taakse. Haara antaa mieltymyksen: -25 % hinta ja yksi lisäpiirre. Voima: piikit, huuto. Hiipiminen: Cloak, Sight, Burrow. Sieni/myrkky: Venom, hexit. Suomu: Life Absorber, Burrow. Ruokailija: syömisreitit etenevät nopeammin.

## Rakennusjärjestys
1) hankintaputki + maapiikit + Venom Spit (aloitusalue), 2) Life Absorber, Sight, Scream, 3) paot, 4) hexit ja löydettävät, uudet olentotyypit.

## Sparraus 10.12.2026: haarojen sopivuus (käyttäjän linja; ohittaa aiemman -25 % -ehdotuksen)

Käyttäjä: loitsut (hexes) toimivat selvästi paremmin taikahaaralla; näkymättömyys, kaksoisolento, tyhjiöaskel ja tyhjiöansa varjohaaralla; maapiikit ja pelottava/sotapäällikön karjaisu voimahaaralla. Uusista ideoista kuolleen esittäminen ja kiipeysväijytys kiinnostavat.
Kaksi mekanismia: (1) oma haara oppii paljon nopeammin, muilla kestää 3–5 kertaa kauemmin; (2) luonteva sopivuus (esim. loitsut kuluttavat paljon manaa).

Agentin ehdotus toteutustavaksi (ei vielä vahvistettu):
- Oppiminen: oma haara 1x (noin 4 kohtaamista), aloitusmuoto 2x, muut 4x. Edistyminen säilyy osuutena evoluutiossa; opittu taito ei katoa.
- Taika: korkea manahinta. Huom: mp 20 + 3/taso kaikilla (balance.json), joten pelkkä hinta menettää merkityksensä korkeilla tasoilla; kesto skaalautuu magic-arvolla.
- Voima: stamina palautuu nopeasti (10/s), joten hinta ei rajaa; vahinko skaalautuu attackilla, karjaisu tehoaa vain pelaajaa heikompiin.
- Varjo: pakotaidot ja ansa avaavat väijytysiskun.
- Kiipeysväijytys varjohaaralle (iso liiketyö, luolan katto epäsäännöllinen); kuolleen esittäminen kaikille käytöksellä opittavana (halpa).
- Puussa taika- ja varjohaara yhtyvät 3. tasolta (goblin_wraith, goblin_umbra): ehdotus pitää näin, myöhäinen muoto on kummankin suosikki.

### Jako (käyttäjä 10.12.2026)
- Kaikki: myrkkysylky, kuolleen esittäminen.
- Taika: loitsut, elämän imeminen.
- Varjo: näkymättömyys, kaksoisolento, tyhjiöaskel, tyhjiöansa, kiipeysväijytys, saalistajan näkö.
- Voima: maapiikit, karjaisu, kaivautuminen, saalistajan näkö.
- Suomuhaara ehkä poistetaan (käyttäjä: lajin vaihtuminen sopii huonosti tarinaan; ei vielä toteutettu). Vaikuttaa neljään muotoon (goblin_scaled, crested, drakeblood, ancient); muille ei jää umpikujaa (orc -> warchief, warlord -> titan). Vanhat tallennukset vaativat siirtymän, mallit assets/_unused:iin.

### Kolme perusreittiä (käyttäjä 10.12.2026; ei vielä toteutettu)
- Taika, varjo ja voima ovat ainoat perusreitit, kullakin omat alahaarat. Varjolinjalta ei saa helposti vaihtaa takaisin voimalinjalle.
- Taikataitoihin kuuluvat perustaidot tulipallo ja tuliseinä.
- Seuraukset (agentin arvio): delver ja scaled pois perusreiteistä (orc jää voiman, slinger varjon alle); goblin_stone yhdistää nyt kaikki kolme ja johtaa warlordiin tai wraithiin (muoto säilyttää lähtölinjan); taikalinjalta puuttuvat omat 3. ja 4. tason muodot (nyt yhtyy varjoon: wraith, umbra), tarvitaan 2 uutta muotoa ja mallia; muotoja 22 -> 19.
- Ehdotus: taikareitin 1. taso yleiseksi taikuriksi, alahaarat tuli ja sieni/loitsut. Tulipallo heti taikamuodon saadessa, tuliseinä opittava.

### Alahaarat (10.12.2026; taian tuli/sieni käyttäjän hyväksymä, voima ja varjo agentin luonnos)
- Rakenne: 1. evoluutio valitsee reitin, 2. alahaaran. Oppiminen: oma haara 1x, sisarhaara 2x, muut reitit 4x.
- Voima / maa (crusher -> warlord): maapiikit, kaivautuminen, uusi idea kiven liikkumattomuus. Kestävä, hallitsee tilaa; hidas.
- Voima / sota (orc -> warchief): karjaisu, uusi idea heitto (pienempi vihollinen). Aggressiivinen, pelko ja syöminen; heikko pakenemaan.
- Varjo / metsästäjä (assassin -> stalker): näkymättömyys, kiipeysväijytys, saalistajan näkö (näkö myös voimalla). Yksi valtava isku; heikko huomattuna.
- Varjo / tyhjiö (slinger -> wraith): tyhjiöaskel, tyhjiöansa, kaksoisolento. Harhautus, vaatii manaa. slinger sopii teemaan huonosti (heittäjä): nimi/malli tarkistettava.
- Taika / tuli: tulipallo, tuliseinä, elämän imeminen sieni-haaralle; Taika / sieni: loitsut, elämän imeminen.
- Muotomäärä korjattu: taialta puuttuu 4 muotoa (2. taso tuli, kaksi 3. tason muotoa, 4. taso), yhteensä 21 muotoa (aiempi arvio 19 oli väärä). Voima ja varjo eivät tarvitse uusia.
- Voima / sota täydennys (käyttäjä 10.12.): verenhimo ja pelko (heikentää pienempiä vihollisia). Agentin ehdotus: verenhimo aktiivinen (n. 10 s nopeammat ja kovemmat iskut, tapot pidentävät, ei hiivintää eikä pakoa, jälkeen uupumus); opitaan kaadoista lyhyen ajan sisällä. Pelko passiivinen ilman paikkaa (pienemmät lähellä lyövät heikommin ja epäröivät; vahvistuu verenhimon aikana); karjaisu on se hetkellinen pakoon ajava.

### Tulielementin kutsuminen (käyttäjän idea 10.12.2026; ei toteutettu)
Tulivelho saa kyvyn kutsua tulielementtejä taisteltuaan tarpeeksi nuoria golemeja vastaan.
Agentin ehdotus: huom. seuraajat poistettiin pysyvästi 16.11. (seuraaminen ei toiminut), joten elementti ei seuraa vaan puolustaa kutsupaikkaansa noin 15 s; yksi kerrallaan, kaadettavissa; mana 35, jäähy 40 s; oppiminen noin 6 nuorta golemia (taikareitti 1x). Malli: assets/_source/could_use/lava_elemental_owner (animaatio mukana, tuomatta). Nuoria golemeja ei ole aloitusalueella.

**Päätös (käyttäjä 10.12.2026, ohittaa ehdotuksen "puolustaa paikkaa"):** tulielementti seuraa pelaajaa (vanha seuraajapoisto 16.11. ei koske kutsuttuja: peli oli aivan erilainen ja oman kutsun kuuluu seurata). Sillä on kohdistus (osoita vihollista, elementti hyökkää) ja se vetää itseensä pelaajaan kiinnittyneet viholliset.
Toteutushuomiot: kohdistus samalla taitonäppäimellä kun elementti on ulkona; jos jää jälkeen tai jumiin, ilmestyy pelaajan viereen; olentojen välinen taistelu (`Enemy._start_war`) on pohjana; jättiläiset eivät vaihda kohdetta.

### Sienivelho (käyttäjä 10.12.2026; ei vielä toteutettu)
- Myrkkysylky siirtyy yksinomaan sienivelhon taidoksi (nyt kaikille). Kun tulihaaraa ei vielä ole, tämä tarkoittaa koko taikalinjaa (`learn.routes: ["magic"]` + yksinoikeus, muut ja aloitusmuoto 0x). Jo opitut säilyvät.
- Uusi "juuri"-taito sienivelholle: pysäyttää viholliset. Agentin ehdotus: ympyrä tähtäyskohtaan (r 2.5), 3 s paikallaan (voi yhä lyödä ulottuvilta), isoilla puolet, jättiläiset immuuneja; mana 18, jäähy 18 s; oppiminen hohtosieniä syömällä.
