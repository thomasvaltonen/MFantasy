# Goblin-evoluutiopeli – suunnitelma (CLAUDE.md)

Päivitetty 15.11.2026. Lähde: suunnitelmadokumentti https://claude.ai/artifact/KWDTA8omWTYCHLbSBsk8zk

## Ohje Claude Code -agentille

Tämä dokumentti on pelin arkkitehtuuri- ja suunnitteluohje. Toteutat pelin tämän pohjalta. Käyttäjä on pelaaja ja live-testaaja, ei sisällön suunnittelija.

**Spoilerisääntö (tärkein sääntö):** käyttäjä ei halua tietää pelin sisältöä etukäteen. Kirjoita kaikki evoluutiot, taidot, viholliset, esineet ja salaisuudet itse datatiedostoihin kohdan "Sisällön suunnittelusäännöt" mukaan.

- Älä näytä, listaa tai tiivistä sisältöä käyttäjälle chatissa, commit-viesteissä tai README:ssä.
- Raportoi muutokset järjestelmätasolla, esim. "lisätty 2. evoluutiotason haarat (3 kpl)". Älä kerro, mitä ne ovat.
- Jos tarvitset käyttäjältä sisältöpäätöksen, muotoile kysymys niin, ettei se paljasta mitään ("tuntuiko alkuvaihe liian hitaalta?"). Älä kysy "haluatko tulielementin goblinille?".
- Pidä sisältö `data/`-kansiossa. Käyttäjä ei avaa sitä.

**Työtapa:** toteuta yksi vaihe kerrallaan (kohta "Vaiheistus"). Jokaisen vaiheen lopussa pelin on oltava pelattava. Testaa itse ennen kuin pyydät käyttäjää pelaamaan. Kun suunnitelma ja käyttäjän palaute ovat ristiriidassa, palaute voittaa pelituntuman osalta ja suunnitelma arkkitehtuurin osalta.

**Suunnanmuutos 15.11.2026:** peli tehdään Godot 4:llä reaaliaikaisena 3D-pelinä, ei selaimen ruudukkopelinä. Repossa oleva Vite- ja TypeScript-prototyyppi on käyttökelvoton pohjaksi. Siirrä se kansioon `_old_web_prototype/` ja aloita Godot-projekti repon juureen. Data- ja ehtokieliajattelun voi kopioida sieltä. Vanha suunnitelmatiedosto `CLAUDE.md.md` on vanhentunut, siirrä sekin samaan kansioon.

## Visio ja ydinsilmukka

Pelaaja herää maailman heikoimpana goblinina 3D-luolastossa ja kasvaa selviytymisen, toiston ja evoluutiovalintojen kautta joksikin aivan muuksi. Pelin tunne on "heikko mutta ovela": alussa lähes kaikki voi tappaa pelaajan, ja jokainen uusi taito tuntuu ansaitulta.

Inspiraationa toimivat isekai-hirviötarinoiden pelillistetyt mekaniikat: näkyvät statit, ruudulle ilmestyvät järjestelmäviestit, taitojen kehittyminen tekemisen kautta ja haarautuva evoluutio. Kaikki nimet, hahmot ja taidot ovat omia. Mitään olemassa olevasta teoksesta ei kopioida.

**Ydinsilmukka (yksi kierros on noin 10–20 min):**

1. Tutki luolaston kerrosta reaaliajassa kolmannen persoonan kuvakulmasta.
2. Taistele, väistä, hiiviskele, syö ja kerää. Jokainen teko kerryttää osaamista johonkin taitoon.
3. Saa kokemusta, nouse tasolle ja käytä taitopisteitä.
4. Kun taso on täynnä, valitse evoluutio. Pelaajalle näytetään vain ne haarat, joiden ehdot täyttyvät.
5. Laskeudu syvemmälle, jossa viholliset ovat vahvempia ja salaisuuksia on enemmän.

**Pelin muoto:** semirealistinen 3D-toimintaroolipeli, jossa on roguelite-rakenne. Kuolema päättää kierroksen. Pieni osa edistyksestä jää talteen, jotta uusi yritys tuntuu järkevältä. Yhden täyden läpipeluun tavoitepituus on 1,5–3 h.

**Visuaalinen tyyli:** tumma, tunnelmallinen luola, jossa valaistus tekee työn (soihdut, hehkuvat sienet, pimeä ja varjot). Mallit ovat semirealistisia tai tyyliteltyjä valmiita assetteja. Yhtenäinen tyyli on tärkeämpi kuin realistisuus: älä sekoita eri tyylien assetteja.

**Ei tavoitteena v1:ssä:** moninpeli, oma 3D-mallinnus, ääninnät, tarina dialogeineen ja avoin maailma.

## Pelijärjestelmät

Pelin sydän on kolme toisiinsa kytkettyä etenemisjärjestelmää: taso, taidot ja evoluutio. Kaikki muu palvelee niitä.

### Statit

HP, MP (taitojen käyttöön), Stamina (juoksu, hyökkäykset, väistäminen), Nälkä (laskee ajan kuluessa ja pakottaa liikkumaan ja syömään), Hyökkäys, Puolustus, Nopeus ja Taikavoima. Evoluutio muuttaa perusarvoja ja kasvuarvoja tasoa kohden.

### Taso ja kokemus

- Kokemusta saa vihollisista ja ensimmäisistä löydöistä (uusi alue, uusi esine, uusi vihollistyyppi arvioitu).
- Jokaisella evoluutiomuodolla on oma tasokatto, esim. 10, 20, 30. Taso nollautuu evoluutiossa, mutta statit säilyvät ja kasvavat.
- Tasonnousu antaa taitopisteitä sekä palauttaa osan HP:stä ja Staminasta.

### Taidot ja osaaminen (järjestelmän tärkein osa)

- Jokaisella taidolla on taso, esim. 1–10. Taidon tasoa nostaa osaaminen, jota kertyy tekemällä asiaa.
- Taitoja voi avata kolmella tavalla: (a) toistamalla tekoa, jolloin piilotettu laskuri täyttyy ja taito ilmestyy, (b) ostamalla taitopisteillä listasta, joka laajenee pelin edetessä, ja (c) evoluution, esineen tai tapahtuman kautta.
- Taidot voivat yhdistyä tai kehittyä korkeammiksi taidoiksi, kun ehdot täyttyvät, esim. kaksi taitoa tasolla 10.
- Taitoja on kolmea tyyppiä: aktiivisia (maksavat MP:tä tai Staminaa), passiivisia (aina päällä) ja vastustuksia (kasvavat, kun pelaaja kärsii kyseistä vahinkoa).
- Osa taidoista on "huonoja" tai outoja, esim. kivunsietoa kasvattava passiivi, joka kehittyy vain ottamalla vahinkoa. Nämä tekevät pelistä kiinnostavan.

### Järjestelmäviestit

Erillinen viestiloki ruudun reunassa. Viestit ovat lyhyitä ja muodollisia, esim. `[Osaaminen saavutti rajan. Taito X nousi tasolle 3.]`. Uuden taidon tai evoluution avautuminen saa korostetun viestin ja pienen tauon. Tämä on pelin tunnelman kannalta tärkeämpi kuin grafiikka.

### Evoluutio

- Kun taso on katossa, pelaaja voi kehittyä. Valintaruudussa näkyvät ne seuraavat muodot, joiden ehdot täyttyvät.
- Ehdot voivat perustua statteihin, taitoihin, tekoihin (esim. vihollisia tapettu piiloutumalla, syöty tiettyä asiaa) tai valintoihin.
- Haaroja on useita, ja ne johtavat selvästi erilaisiin pelityyleihin. Osa haaroista on piilossa, kunnes Arviointi-taito on tarpeeksi korkea, tai kunnes niiden ehdot täyttyvät.
- Pelaaja voi lykätä evoluutiota, jolloin kokemus kertyy talteen. Tämä mahdollistaa ehtojen täyttämisen kalliimpaan haaraan.
- Evoluutio muuttaa ulkonäköä, stattien kasvua ja tasokattoa. Se antaa myös 1–2 lajitaitoa.

### Arviointi

Aloitustaito, jolla voi tutkia vihollisia, esineitä ja itseään. Taso 1 näyttää pelkän nimen, korkeammat tasot paljastavat statit, taidot, heikkoudet ja lopulta piilotetut evoluutiohaarat. Arviointi kehittyy käyttämällä sitä. Näin tieto itsessään on palkinto.

### Taistelu ja liikkuminen

- Reaaliaikainen kolmannen persoonan toiminta. Ohjataan näppäimistöllä ja hiirellä (WASD, hiiri kääntää kameraa), ja myöhemmin myös ohjaimella.
- Toiminnot: kevyt ja raskas hyökkäys, väistö (maksaa Staminaa), hiipiminen, taitojen pikanäppäimet (1–4), lukitus kohteeseen ja Arviointi (katso kohteeseen ja paina näppäintä).
- Osumat ovat painavan tuntuisia: lyhyt hitstop, kameran tärähdys, horjahdusanimaatio ja selkeä vihollisen hyökkäyksen ennakkovaroitus (telegraph). Tämä on tärkeämpää kuin realistinen fysiikka.
- Hiiviskely on oikea vaihtoehto: viholliset huomaavat pelaajan näön, äänen ja valon perusteella, ja selustahyökkäys huomaamattomana tekee moninkertaisen vahingon. Heikko pelaaja voittaa vahvemman ympäristöä hyödyntämällä (pimeä, kapeat käytävät, ansat, vihollisten keskinäiset suhteet).
- Vihollisilla on tila-automaatti (vaeltaa, epäilee, jahtaa, hyökkää, pakenee) ja navigointi NavigationAgent3D:llä.

### Maailma ja kuolema

- Luolasto koostuu kerroksista, jotka kootaan proseduraalisesti valmiista modulaarisista huone- ja käytäväpaloista (Kenney- tai Quaternius-tyyppiset dungeon-kitit). Jokaisella syvyysalueella on oma teemansa, valaistuksensa ja vihollistaulukkonsa. V1:ssä on 3 aluetta, 2–3 kerrosta kussakin, ja jokaisen alueen lopussa on käsin rakennettu pomoareena.
- Kuoleman jälkeen pelaaja säilyttää "muistoja": kerran avatut evoluutiohaarat näkyvät valintaruudussa harmaana, ja pieni osa taitojen osaamisesta jää talteen. Valtaosa etenemisestä nollautuu.

## Sisällön suunnittelusäännöt

Agentti keksii kaiken sisällön itse näiden reunaehtojen mukaan. Tavoitteena on, että pelaaja yllättyy, mutta jälkikäteen yllätys tuntuu reilulta.

**Evoluutiopuu**

- Lähtömuoto on heikko goblin. V1:ssä on 4 evoluutiotasoa ja yhteensä 6–8 muotoa. Muotoja on vähemmän kuin 2D:ssä, koska jokainen tarvitsee 3D-ulkoasun.
- Joka tasolla on 2–3 haaraa. Vähintään yksi haara koko puussa on piilotettu ja vaatii epätavallisen pelityylin.
- Haarat edustavat selvästi eri arkkityyppejä (esim. lihasvoima, oveluus ja varjot, taika, outo tai mutatoitunut). Arkkityypit ovat vain esimerkkejä. Agentti saa keksiä omansa.
- **Ulkoasu:** suunnittele evoluutiot sen mukaan, mitä assetteja on oikeasti saatavilla. Varhaiset muodot voivat käyttää samaa riggattua mallia, jonka kokoa, mittasuhteita, väriä, materiaalia ja kiinnitettyjä lisäosia muutetaan (sarvet, panssari, hehku, partikkelit). Myöhäisemmät muodot voivat vaihtaa kokonaan eri malliin. Jokaisen evoluution on näytettävä pelaajalle selvästi erilaiselta.
- Goblin-teemaa saa venyttää: myöhäisten muotojen ei tarvitse olla goblineita.

**Taidot**

- V1:ssä on noin 30–40 taitoa, joista noin kolmasosa on piilotettuja.
- Jokaiselle taidolle on määritelty selkeä vaikutus. Taidon on tunnuttava pelaajan kädessä heti, ei vain luvuissa.
- Toistolla avautuvat taidot palkitsevat pelaajan omaa tekemistä. Ehtojen on oltava sellaisia, että utelias pelaaja voi löytää ne vahingossa.

**Viholliset ja maailma**

- Jokaisella alueella on 3–4 vihollistyyppiä (rajana on assettien saatavuus), joiden käytös on erilaista. Vain osa vihollisista on aggressiivisia.
- Joka alueella on vähintään yksi asia, joka on aluksi aivan liian vahva ja jota pitää välttellä.
- Pieniä salaisuuksia: piilotettuja huoneita, harvinaisia vihollisia ja esineitä, jotka avaavat taitoja tai evoluutioehtoja.

**Tasapainotus**

- Ensimmäisen evoluution pitäisi tapahtua noin 8–12 minuutin pelaamisen jälkeen.
- Kaikki arvot ovat datassa, ja niille on keskitetty `balance.json`, jotta säätäminen palautteen perusteella on nopeaa.
- Älä tee yhtään haaraa ylivoimaisesti parhaaksi. Pelaajan on voitettava peli usealla eri reitillä.

## Tekninen arkkitehtuuri

Peli tehdään Godot 4:n uusimmalla vakaalla versiolla. Käytössä on tavallinen (ei .NET) versio, kielenä GDScript ja Forward+-renderöinti. Godot valittiin, koska sen kohtaus- ja resurssitiedostot (`.tscn`, `.tres`) ovat tekstiä, joten agentti voi rakentaa ja muokata kohtauksia suoraan ilman editoria.

**Godot-ohjelman polku:** `C:\Users\thoma\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe` (Godot 4.7.2, asennettu wingetillä; GUT 9.6.1 kansiossa `addons/gut`). Testit: `godot --headless --path . -s addons/gut/gut_cmdln.gd -gexit`.

**Periaatteet**

- Pelilogiikka on erotettu esityksestä. Taidot, osaaminen, evoluutio ja ehdot ovat tavallisia GDScript-luokkia, jotka eivät riipu solmuista tai kohtauksista. Näin ne voi testata ilman pelin käynnistämistä.
- Kaikki sisältö on dataa. Taidot, evoluutiot, viholliset, esineet ja alueet ovat JSON-tiedostoja kansiossa `data/`, ja ne validoidaan latauksessa. Koodissa ei ole yhtään taidon tai evoluution nimeä. Evoluution data viittaa ulkoasuresurssiin (malli, materiaali, lisäosat, skaala).
- Tapahtumaväylä: autoload-singleton `Events`, jonka signaaleja ovat esim. `attacked`, `sneak_attack`, `ate` ja `took_damage(type)`. Osaamisjärjestelmä ja evoluutioehdot kuuntelevat niitä. Uuden toistolla avautuvan taidon lisääminen vaatii vain datarivin.
- Ehtokieli: evoluutioiden ja taitojen ehdot kirjoitetaan datassa pienellä JSON-ehtokielellä, esim. `{"all": [{"stat": "speed", "gte": 40}, {"counter": "kills_while_hidden", "gte": 15}]}`.
- Pelitila on serialisoitavissa (tallennus `user://`-kansioon), ja satunnaisuus perustuu siemenlukuun (seed), jotta bugit voi toistaa.
- Hahmot ovat CharacterBody3D-solmuja. Animaatiot ajetaan AnimationTreellä, ja Mixamon animaatiot retargetoidaan Godotin humanoidiluurankoon.

**Tiedostorakenne**

```
project.godot
autoload/        Events, GameState, DataDB
core/            logiikka ilman solmuja (testattava)
  skills.gd, mastery.gd, evolution.gd, conditions.gd,
  stats.gd, rng.gd, meta.gd, save.gd
data/            SISÄLTÖ – spoilereita, käyttäjä ei lue
  skills.json, evolutions.json, monsters.json,
  items.json, zones.json, balance.json
actors/          player/, enemies/ (kohtaukset + skriptit, AI)
world/           dungeon_generator.gd, room-palat, pomoareenat
ui/              hud, järjestelmäviestiloki, evoluutioruutu, taitovalikko
assets/          ladatut mallit, animaatiot, tekstuurit + CREDITS.md
debug/           kehittäjätyökalut (F9)
tests/           GUT-yksikkötestit core/-logiikalle
```

**Assetit:** käytä vain ilmaisia ja kaupalliseen käyttöön sallittuja lähteitä (Quaternius, Kenney, Poly Haven, Mixamo). Kirjaa jokaisen assetin lähde ja lisenssi tiedostoon `assets/CREDITS.md`. Jos lataus vaatii selainta tai kirjautumista (esim. Mixamo), pyydä käyttäjää lataamaan tarkka tiedosto ja kerro, mihin kansioon se tallennetaan. Kun tarvitset assetteja, kerro niistä vain tekninen kuvaus, esim. "humanoidi-idle- ja juoksuanimaatio", spoilaamatta mihin niitä käytetään.

**Testaus ja ajaminen:** Godot-ohjelman polku kirjataan tähän tiedostoon, kun se on asennettu. Agentti ajaa `godot --headless --path . --import` sekä GUT-testit komentoriviltä jokaisen muutoksen jälkeen, eikä luovuta versiota testattavaksi, jos lokissa on virheitä. Tasapainotusta varten tehdään "bottiajo": skripti, joka simuloi core-logiikalla satoja taisteluja ja etenemisiä ilman grafiikkaa ja raportoi ajan ensimmäiseen evoluutioon sekä haarojen jakauman.

**Agentin rajoitus:** agentti ei näe pelin ikkunaa. Kameran tuntuma, animaatiot, valaistus ja hauskuus varmistetaan vain käyttäjän live-testauksella. Kerro aina, mitä et ole pystynyt tarkistamaan itse.

## Vaiheistus

Peli rakennetaan kuudessa vaiheessa. Jokainen vaihe päättyy pelattavaan versioon, jonka käyttäjä testaa ennen seuraavaa vaihetta.

0. **Ympäristö.** Vanha prototyyppi siirretään sivuun, Godot asennetaan (winget tai käyttäjän lataama), projekti luodaan, GUT asennetaan ja headless-ajo ja testit toimivat. *Valmis, kun:* tyhjä projekti aukeaa ja testit menevät läpi.
1. **Liikkuva goblin.** Yksi testihuone luolapaloista, valaistus, pelaajahahmo riggatulla mallilla, juoksu- ja idle-animaatio, kolmannen persoonan kamera, hyökkäys, väistö, HP ja Stamina, yksi vihollistyyppi, jolla on yksinkertainen tekoäly, kuolema ja uusi yritys. *Valmis, kun:* liikkuminen ja yksi taistelu tuntuvat hyviltä käyttäjän mielestä. Tähän vaiheeseen kannattaa käyttää aikaa, koska kaikki muu rakentuu sen päälle.
2. **Taso ja taidot.** Kokemus, tasot, taitopisteet, tapahtumaväylä, osaaminen, toistolla avautuvat taidot, Arviointi, järjestelmäviestit ja HUD. Taitoja on noin 10, ja mukana on hiiviskely. *Valmis, kun:* pelaaja huomaa saaneensa taidon tekemällä jotain.
3. **Ensimmäinen evoluutio.** Ehtokieli, evoluutioruutu, kaksi ensimmäistä evoluutiotasoa ulkoasumuutoksineen, Nälkä, syöminen, esineet sekä tallennus ja lataus. *Valmis, kun:* kaksi eri pelityyliä johtavat näkyvästi eri muotoihin.
4. **Maailma.** Proseduraalinen kerrosgeneraattori, 3 aluetta, pomoareenat, salaisuudet, roguelite-meta ja bottiajo tasapainotukseen. *Valmis, kun:* läpipeluu on mahdollinen.
5. **Viimeistely ja syvyys.** Loput evoluutiot, taitojen yhdistyminen, piilotetut haarat, tasapainotus palautteen perusteella, äänitehosteet (ilmaiset CC0-äänet), valikot ja asetukset sekä Windows-.exe-käännös. *Valmis, kun:* käyttäjä haluaa pelata uudelleen kokeillakseen toista reittiä.

Aika-arvio agentin kanssa: vaiheet 0–1 vievät 2–4 iltaa, vaiheet 2–3 noin viikon iltoja, ja vaiheet 4–5 useita viikkoja. Vaihe 1 kestää todennäköisesti suunniteltua kauemmin, koska 3D-tuntuman säätäminen vaatii monta testikierrosta.

## Live-testauksen prosessi

Käyttäjä antaa palautteen tunteina, ja agentti kääntää sen muutoksiksi. Käyttäjän ei tarvitse ehdottaa ratkaisuja.

**Agentti jokaisen vaiheen lopussa**

- Kerro, mitä järjestelmää testataan ja kuinka kauan siihen menee, esim. "pelaa 2–3 kierrosta, katso kehittyykö hahmo sinusta järkevään tahtiin". Älä kerro, mitä pelistä löytyy.
- Kirjaa peli automaattisesti `playtest-log.json`-tiedostoon: kesto, kuolinsyy, taso, evoluutiopolku, avatut taidot ja seed. Käyttäjän ei tarvitse muistaa yksityiskohtia.

**Käyttäjä palautteessa** (riittää muutama lause)

- Missä kohtaa oli tylsintä tai turhauttavinta?
- Mikä oli paras hetki?
- Tuntuiko kuolema reilulta vai halvalta?
- Halusitko jatkaa pelaamista? Miksi tai miksi et?
- Bugit: mitä tapahtui, ja seed, jos pelin oma bugiraportti (F8) ei toimi.

**Agentti palautteen jälkeen**

- Muotoile palautteesta 1–3 konkreettista muutosta. Kerro ne käyttäjälle spoilaamatta, esim. "alkuvaihetta helpotettu, ensimmäinen taito avautuu aiemmin".
- Tasapainomuutokset tehdään `balance.json`-tiedostoon. Tarkista bottiajolla, ettei muutos rikkonut muuta.
- Jos palaute koskee mekaniikkaa (esim. "hiiviskely tuntuu turhalta"), korjaa järjestelmä. Pelkät numerot eivät riitä.

**Debug-tila (F9)** on tarkoitettu vain agentille ja bugien toistamiseen. Sillä voi hypätä kerrokseen, antaa kokemusta tai ladata seedin. Debug-tila ei näytä evoluutiopuuta, jotta käyttäjä ei näe sitä vahingossa.
