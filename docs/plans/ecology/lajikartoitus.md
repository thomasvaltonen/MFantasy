# Lajikartoitus: tarinallistaminen, elinympäristöt ja käyttö pelissä

**Agentille. Käyttäjä ei ole lukenut tätä eikä halua tietää sisältöä.** Älä koskaan toista tämän dokumentin sisältöä käyttäjälle raporteissa, kysymyksissä tai muuten. Raportoi vain rakenteesta ("lajit uudistettu kartoituksen mukaan", "X tarkistamatta pelissä").

Tämä on ylätason suunnitelma, ei toteutusmääräys. Sinä suunnittelet yksityiskohdat (arvot, geometria, käytös, reitit) ja päätät, mitä toteutetaan ja missä järjestyksessä. Jos jokin tässä on ristiriidassa `docs/core/decisions.md`:n kanssa, päätösloki voittaa. Kirjaa poikkeamat sinne.

Lähtötilanne (19.11.2026): `data/monsters.json` (13 merkintää), `data/ecology.json`, `data/factions.json`, `data/lore.md`, `data/regions.json`.

---

## 1. Ohjaavat periaatteet (käyttäjän linjaukset)

1. **Ei pelimäisiä rakenteita, joilla ei ole perustetta maailman sisällä.** Tämä on kaiken testi.
2. **Pesän rakenne on lajille räätälöity.** Muoto syntyy saalistustavasta, kehosta ja sosiaalisesta rakenteesta. Esineitä vain, jos laji itse valmistaisi tai tarvitsisi niitä. Ei "asumisen merkkejä" koristeeksi (vrt. goblinien sängyt, jotka olivat out of place).
3. **Ei tasoskaalausta.** Lajin arvot ovat kiinteät kaikkialla. Vaikeus jakautuu ekologisesti. Aloitusalueella saa olla liian vahvoja olentoja, kun ne (a) tunnistaa ennen kontaktia, (b) voi kiertää ja (c) niiden takana on syy palata.
4. **Ei aluepomoja.** Kaksi kokoluokkaa tavallisten yläpuolella: **jättiläiset** (2–3 koko luolassa, loppukaaren tavoite) ja **suuret** (jonkin verran, välipomojen haastavuus, mutta elävät maailmassa normaalisti). Jakauma ei ole "yksi per alue".
5. **Jättiläisillä on koti, ei pomoluola.** Päivärytmi ja perustellut reitit. Ainakin yksi ensikohtaaminen, jossa jättiläinen kulkee pelaajan ohi ja pelaaja piiloutuu. Kohtaus syntyy olennon rytmistä.
6. **Sävy: selviytyminen, vahvistuminen, seikkailu. Ei kauhu.** Vaara on kunnioitettavaa, ei groteskia.
7. **Dialogi vain harvoilla älykkäillä lajeilla**, joilla on selvä syy kommunikoida (5.10).

## 2. Rakenteelliset ongelmat nykyisessä lajistossa

**2.1 Aluepaletti.** Nykyinen lajisto on rakennettu alue kerrallaan samalla kaavalla: jokaisella alueella on "oma goblin", "oma hämähäkki" ja "oma golemi", jotka eroavat lähinnä värin ja HP:n osalta (r1 Luolaelukka + Vikkelä raapija, r2 Hiillosgoblin + Kuonahämähäkki, r3 Kristalligoblin + Hämäräkehrääjä). Tämä on juuri sitä pelimäisyyttä, jota käyttäjä ei halua, ja se on sama ongelma kuin `power`-kerroin eri muodossa. Korjaus: laji on olemassa siksi, että sillä on paikka ekologiassa tai yhteisössä. Variantti on perusteltu vain, jos ympäristö muuttaa sen *käytöstä*, ei pelkkää väriä. Lajien levinneisyysalueet menevät päällekkäin alueiden yli.

**2.2 Rooli-id:t ja nimet.** `test_enemy`, `skirmisher` ja `brute` ovat pelirooleja, eivät lajeja. Nimeä id:t lajien mukaan (vaatii migraation testeihin ja tallennuksiin) tai pidä id:t ja korjaa vain nimet. Päätä sinä.

**2.3 Siluetti.** Kolme hämähäkkiä jakaa saman mallin värimuutoksin, ja golemit ovat sävytettyjä UAL-humanoideja. Saman ryhmittymän lajien pitää erota toisistaan kauempaa katsottuna koon, asennon, liikkeen ja äänen perusteella, ei pelkästään värin. Tämä on myös ehdon (a), tunnistettavuuden, edellytys.

**2.4 Pomot aluekohtaisina vartijoina.** `regions.json` → `guardian` antaa jokaiselle alueelle (r1–r3) pomon. Poistetaan kohdan 1.4 mukaisesti. Ensin pitää selvittää, mitä vartijoista riippuu.

**2.5 Perusteettomat sijainnit.** Esimerkkejä: Kivinen vartija ja Hiillosgoblin ovat ulkomaailmassa (r6) ilman syytä, ja Kuilun vartija on Kristallisyvyydessä. Johda jokaisen lajin sijainti uudelleen tämän kartoituksen ekologiasta.

## 3. Kokoluokat

| Luokka | Lajit (ehdotus) | Määrä maailmassa |
|---|---|---|
| Jättiläiset | Kuilun vartija, Hehkuva leski | 2 (kolmas vain, jos sille syntyy aito rooli, ks. 4.5) |
| Suuret | Ensimmäinen vartija, Kiviset vartijat, Magmajärkäle, Siipikäärme (luolassa), Heimon päällikkö, Örkit (osin) | Muutamia per laji, epätasaisesti |
| Tavalliset | Pikkugoblinit, Hiillosgoblinit, Kristalligoblinit, Raapijat, Kehrääjät, Kuonahämähäkit, Möhkäleet | Ekologian mukaan |

Möhkäle on tavallinen laji, mutta se on aloitusalueella liian vahva. Se on hyvä ensimmäinen "kierrä ja palaa myöhemmin" -olento.

---

## 4. Ryhmittymät ja lajit

Lore (`data/lore.md`) säilyy rungoksi: Kivisukuiset kaivoivat luolan, Kekäleen heimo pakeni ylhäältä ja toi tulen pimeään, Verkkojen väki metsästää heimoa siksi, ja Syvyyden vartija on viimeinen vanhoista.

### 4.1 Kekäleen heimo (goblinit): yksi heimo, kastit, ei aluevärejä

**Ydin:** goblinit ovat yksin heikkoja ja siksi heimokansaa. Heimo on luolan suurin yhteisö, ja sen voima on määrässä, tulessa ja työkaluissa. Nykyiset kolme goblinilajia ovat saman heimon kasteja, joilla on eri tehtävät. Ne eivät ole kolme aluelajia.

| Kasti | Nykyinen merkintä | Rooli heimossa | Missä |
|---|---|---|---|
| Pikkugoblinit | `test_enemy` (Luolaelukka) | Valtaosa heimosta. Keräilijät, raadonsyöjät, kantajat, vahdit. Yksin pelokkaita, joukolla rohkeita, ja ensimmäisenä hälyttämässä. | Kaikkialla heimon reviirillä; keräilyretkillä kauempana |
| Hiillosgoblinit | `ember_goblin` | Tulenvartijat. Heimon koko identiteetti ("toi tulen pimeään"). Kantavat ja ylläpitävät hiillosta ja hakevat lämpöä ja polttoainetta. Kestävät tulta. | Pääleirin tulisijan ympärillä; etuvartioleiri lämpimissä kuiluissa |
| Kristalligoblinit | `crystal_goblin` | Kaivajat. Louhivat kristallia ja mineraalia, ja kuori on kasvanut iholle työstä. Tuovat heimolle työkalut ja vaihtokaupan Kivisukuisten kanssa (suhde "kauppa"). | Kaivosleiri kristallisyvyydessä |
| Örkit (uusi) | – | Soturit ja vartijat. Isompia ja vähälukuisia. Vartioivat leirin solmukohtia ja johtavat ryöstöretkiä (`presence.raid`). | Pääleirin portit, ryöstöretket |
| Päällikkö (uusi, suuri) | – | Sotapäällikkö omassa teltassaan leirin korkeimmalla kohdalla. Heimon johtaja ja **kommunikoiva avainhahmo** (5.10). | Pääleirin sydän |

**Pesän rakenne, pääleiri:** laaja, kerroksellinen asuinalue, jossa hierarkia näkyy tilan jäsennyksessä. Ulkokehällä on pikkugoblinien ahdas, sekava majoitus (lajin itse tekemää: kangasta, luuta, romua) ja vahtipaikat. Keskellä on tulenvartijoiden tulisija, joka valaisee leirin, ja leirin valo on ainoa lämmin valo laajalla alueella. Örkkien vartiopaikat ovat sisääntulojen kapeikoissa. Päällikön teltta on korotetulla kielekkeellä, josta näkee koko leirin. Leirissä on paljon yksilöitä kerralla, mikä tuntuu suurelta yhteisöltä eikä kolmen vihollisen ryhmältä.

**Etuvartiot:** kaivosleiri (kristalli) ja lämpöleiri (hiillos) ovat pieniä, työhön keskittyneitä ja vähemmän vartioituja. Niillä on syy olla siellä missä ovat (malmi tai lämpö), ja reitit kulkevat pääleiriin, jolloin kantajat liikkuvat niitä pitkin (`presence.feeding`).

**Suhde pelaajaan (ehdotus, sovita pääjuoneen 5.10):** pelaaja on goblin, mutta heräsi yksin. Luontevin selitys on, että hän on heimon hylkäämä tai menettämä, esimerkiksi tuhoutuneen etuvartion ainoa eloonjäänyt, jonka Verkkojen väki ryösti (lore: "edellisten goblinien jäänteet"). Heimolle heikko yksinäinen goblin on alussa arvoton tai epäilyttävä, ei liittolainen. Kun pelaaja vahvistuu, päällikön suhtautuminen muuttuu, ja kun pelaajan muoto erkanee goblinista, `form_affinity` heikkenee. Tästä syntyy kaari: hylätty palaa heimon luo voimakkaana, ja valinta on hänen (liittolainen, kilpailija, uhka). Pääleiri kannattaa sijoittaa lähelle aloitusta: se on alussa liian vaarallinen (ehdot a–c), mutta heimon läsnäolo tuntuu heti.

**Syöminen:** sienet ovat heimon ruokaa. Goblinin syöminen on tabu: suuri maineseuraus heimon keskuudessa ja mahdollisesti oma evoluutiohaaransa (synkempi suunta). Ei pakollinen, mutta merkityksellinen valinta.

**Mallit:** örkit tarvitsevat isomman humanoidin. UAL-humanoidi on skaalattavissa, tai sen voi generoida TRELLIS:llä ja riggata tuontiputkella. Päällikkö tarvitsee erottuvan siluetin, kuten koristeet, aseen tai kantolaitteen. Pikkugoblinit voivat olla pienempiä kuin pelaajan nykyinen goblin, jotta pelaajan heikkous tuntuu silti suhteellisena.

### 4.2 Verkkojen väki (hämähäkit): elämänvaiheet ja erikoistuminen, ei aluevärejä

**Ydin:** pimeän vanhat asukkaat. Kaikki polveutuvat Leskestä. Ne metsästävät heimoa, koska heimon tuli valloittaa niiden pimeyttä. Tämä selittää sodan (`relations: sota`) ja sen, miksi hämähäkit asuvat heimon reviirin reunoilla.

| Laji | Nykyinen | Rooli | Pesä ja muoto |
|---|---|---|---|
| Raapijat | `skirmisher` (Vikkelä raapija) | Nuoret, pesästä levittäytyvät yksilöt. Heikkoja, kärsimättömiä ja raadonsyöjiä. Pakenevat ja palaavat (nykyinen appraise sopii tähän). Siksi niitä on laajalla ja ne ovat ensimmäinen hämähäkki, jonka pelaaja kohtaa. | Ei omaa pesää. Väliaikaiset piilot halkeamissa ja katonrajassa, liikkuvat aikuisten reviirien välillä |
| Kehrääjät | `gloom_spider` (Hämäräkehrääjä) | Aikuiset verkonkutojat. Kärsivällisiä väijyjiä pimeässä. | **Käyttäjän esimerkki:** tiukka rako, josta aukeaa isompi, seittiä täynnä oleva tila. Seitit on viritetty sinne, mistä saalis kulkee (kulkureitin poikki, kattoon). Saalis säilötään koteloihin seinillä, ei käytävän keskelle. Pesän tunnistaa jo raossa: seittirihmat, ilmavirta, äänen vaimeneminen. |
| Kuonahämähäkit | `slag_spider` | Lämpöön sopeutunut linja, joka metsästää tulenvartijoita näiden lämmön ja valon perässä. **Eri käytös kuin kehrääjillä:** ei kudo verkkoja vaan väijyy lämpimistä halkeamista ja kuiluista ja tulee ylös lämmön lähteen luo. | Halkeamaverkosto lämpimässä kalliossa. Ei yhtä keskusta, vaan monta suuaukkoa (nykyinen `fissures` on lähellä). Saalistus tapahtuu lämpöleirin ympäristössä. |
| Hehkuva leski | `boss_widow` | **Jättiläinen.** Kaikkien emo. Tämä on ensisijainen ohikulkukohtauksen ehdokas (ks. 5). | Ks. 4.2.1 |

#### 4.2.1 Hehkuva leski (jättiläinen)

- **Koti:** syvällä Verkkojen väen ytimessä oleva haudontatila. Valtava pystysuora tila, jossa leski liikkuu katossa ja seinillä eikä lattialla. Koti on muotoutunut sen kokoon: käytävät sen ympärillä ovat korkeita ja leveitä, koska se on kulkenut niitä vuosisatoja. Pienemmät hämähäkit karttavat ydintä, paitsi kun ne tuovat saalista.
- **Rytmi:** aktiivinen öisin (kuten muut hämähäkit). Liikkuu harvoin kodin ulkopuolelle, mutta tietyillä kerroilla se kulkee kiinteää reittiä esimerkiksi juomapaikalle tai ruokkimaan uutta haudontaa toisaalla.
- **Hehku:** nimi ja malli antavat luonnollisen tunnistettavuuden. Sen valo näkyy kaukaa pimeässä ennen kuin olento itse näkyy, joten pelaaja huomaa sen aina ennen kuin leski huomaa pelaajan, jos pelaaja on tarkkaavainen.
- **Ensimmäinen näytös:** läsnäolo ilman taistelua (5.12): raapijat pakenevat tiettyyn suuntaan, ja hehkua näkyy kaukana. Ohikulkukohtaus.
- **Kolmas näytös:** kaadettavissa vasta vahvana. Kotiin pääsee reittejä, jotka vaativat evoluution mahdollistamaa liikkumista.
- **Ei aluepomo r2:ssa.** Siirrä se ekologisesti oikeaan paikkaan.

**Syöminen (suunta):** hämähäkit antavat kiipeilyyn, myrkynsietoon, pimeänäköön ja seittiin liittyviä suuntia. Leski on hyvin harvinainen ja merkittävä evoluutioehto.

### 4.3 Kivisukuiset (golemit): kuoleva, ikivanha kansa

**Ydin:** luolan ensimmäiset kaivajat. Ne vartioivat saleja, joiden syy on unohtunut. **Ne eivät lisäänny** (`birth_per_hour: 0`), mikä on kantava tarinapiirre: jokainen kuollut Kivisukuinen on poissa lopullisesti. Kansa on vähenevä, kärsivällinen eikä ilkeä, ja se puolustaa vain paikkojaan. Ne syövät mineraalia eivätkä ole ravintoa (ei ruumista). Ne ovat esteitä ja ikivanhoja olentoja, eivät saalista.

| Laji | Nykyinen | Rooli | Koti ja muoto |
|---|---|---|---|
| Möhkäleet | `brute` | Työläiset ja kaivajat. Syövät kiveä ja malmisuonia. Liikkuvat hitaasti suonia pitkin eivätkä hyökkää, ellei niitä häiritä. **Osa luolan käytävistä on syntynyt niiden syömänä:** oikoteitä ja ahtaita, pyöreäseinäisiä tunneleita, jotka tunnistaa muodosta. | Ei pesää perinteisessä mielessä. Ne lepäävät itse kovertamissaan syvennyksissä malmisuonen äärellä. Nykyinen `bones`-tyyli (luut, nukkuva) ei sovi kiveä syövälle lajille, joten korvaa se. |
| Magmajärkäleet | `magma_golem` | Suuri. Lämmön kansaa, joka seuraa magmasuonia hitaasti. | Ei pysyvää pesää (nykyinen data on oikein). Kulkee lämpösuonten vyöhykettä, ja sen reitti on luettavissa kalliosta (hehkuvat sulaneet jäljet). |
| Kiviset vartijat | `stone_golem` | Suuri. Seisovat vanhojen salien ja kapeiden käytävien suulla (lore) liikkumatta kuin kivi, kunnes joku tulee liian lähelle (`dormant`). | Vartiopaikka, jonka ympärille on kertynyt irtokiveä ja pölyä, koska se ei ole liikkunut vuosiin. Se vartioi jotain todellista: vanhan kaivostoiminnan saleja, kuten aarrehuoneita (`lore.md` → tiili- ja puuhuoneet), ja vanhoja oikoteitä. |
| Ensimmäinen vartija | `boss_golem` | **Suuri, ei pomo.** Käyttäjä ei pidä nykyisestä miljööstä. Suunnittele uudelleen: Kivisukuisten vanhin, joka vartioi kansansa vanhinta paikkaa. | Ks. alla |

**Ensimmäinen vartija, uusi suunta:** ei areenaa. Se on seissyt paikallaan niin kauan, että se on osittain kasvanut kiinni kallioon. Ensimmäisellä kohtaamisella pelaaja ei välttämättä edes tunnista sitä olennoksi (tunnistettavuuden ehto täyttyy hienovaraisesti: Arviointi, hidas hengitys, pöly, muiden lajien kiertoreitti). Se vartioi jotain, mikä on syy palata myöhemmin, esimerkiksi suljettua yhteyttä syvemmälle, Kivisukuisten alkuperää tai loren avainta. Sen ohi pääsee toista reittiä, joten se ei tuki etenemistä. Se ei jahtaa koko alueen halki (nykyinen `chase_time: 999` ja `fov_deg: 360` ovat pomoarvoja, poista ne).

**Liitto Syvyyden vartijan kanssa (lore):** Kivisukuiset suojelevat sitä, "eikä kukaan muista, kumpi palvelee ketä". Tämä on hyvä kolmannen näytöksen tarinasolmu, jota ei kannata ratkaista liian selvästi.

**Syöminen (suunta):** golemeja ei voi syödä, mutta niiden pudottama mineraali voi ohjata kohti kivi- tai kuoriominaisuuksia.

### 4.4 Syvyyden vartija ja sen suku

| Laji | Nykyinen | Rooli |
|---|---|---|
| Kuilun vartija | `boss_dragon` (hydra-malli) | **Jättiläinen.** Vanhin. Pelin suurin olento. |
| Siipikäärmeet | `wyvern` | Suuri luolassa, tavallisempi ulkomaailmassa. Vartijan vähäisempää sukua. |

#### 4.4.1 Kuilun vartija (jättiläinen)

- **Koti:** luolaston syvin kohta, valtava kuilu. Ryhmittymän tavoite on "kerätä": kuilun pohjalla on aarre, joka on kertynyt sinne vuosisatojen aikana. Se koostuu asioista, jotka ovat pudonneet tai kulkeutuneet ylhäältä, myös ulkomaailmasta, ja sopii loreen ("ulkomaailman valo näkyy raoista"). Aarre ei ole arkku, vaan kuilun pohjan geologinen kerrostuma.
- **Koko rajaa liikkumista:** se mahtuu vain suurimpiin kuiluihin ja saleihin, joten sen reitit ovat harvat ja kiinteät. Se ei voi tulla käytävään, mikä tekee siitä ennustettavan mutta ylivoimaisen.
- **Ensimmäinen näytös:** vain läsnäolo. Kaukaiset äänet ja tärinät kulkevat käytäviä pitkin, muut lajit pakenevat, ja pelaaja voi kerran nähdä sen kaukaa kielekkeeltä kuilun yli. Ei koskaan taistelua.
- **Kolmas näytös:** pelin loppukaaren huipennus.
- **Ei puhu** (5.10).
- Siirrä se pois Kristallisyvyyden aluevartijan paikalta omaan, syvimpään kotiinsa.

#### 4.4.2 Siipikäärmeet

- Pesivät korkeilla kielekkeillä (`roost`) luolan suulla ja ulkomaailman kallioilla. Ne metsästävät luolan ylimpien osien ja pinnan välillä ja saalistavat heimon tulenvartijoita (näkyvä valo). Siksi heimon lämpöleiri on vaarallinen paikka.
- Luolassa ne ovat suuria ja harvinaisia: yksittäinen yksilö korkeassa kuilussa. Lentäminen tekee pakenemisesta vaikeaa, joten vastakeinot ovat matala katto ja kapeat raot (5.4).
- Syöminen (suunta): lento ja korkeus, harvinainen.

### 4.5 Käyttämättömät mallit

- **`dragon` (dragon-2_79b, animaatiot olemassa):** määritelty `models.json`:ssa, mutta mikään laji ei käytä sitä. Älä lisää lajia vain mallin käyttämiseksi. Jos se tulee käyttöön, luontevin rooli on ulkomaailman tai pinnan läheisyyden huippupeto tai kolmas jättiläinen, mutta vain jos sille syntyy aito ekologinen paikka ja se ei vie tilaa kahdelta muulta.
- **`Harpy.fbx`:** ehdokas ulkomaailmaan tai korkeisiin kuiluihin siipikäärmeiden rinnalle. Päätä ekologian perusteella.
- **`knightStanding`:** ihmiset (toinen näytös), ks. 4.6.
- **`demon_statue`:** maamerkki, ei olento (`lore.md`: patsaat ovat vanhempia kuin huoneet).
- Käyttäjä haluaa käyttämättömät olentomallit peliin riggaamalla. Tee se, kun niille on rooli.

### 4.6 Ihmiset (ulkomaailma, toinen näytös)

Ei vielä `monsters.json`:ssa. Ihmiset ovat älykäs, kommunikoiva laji, ja kylä on heidän rakenteensa (`docs/core/systems.md` → ulkomaailma). Heille goblin on tuholainen. Suhtautuminen muuttuu pelaajan muodon mukaan, ja siinä on toisen näytöksen ydin. Heimo "pakeni jotain ylhäältä" (lore), ja se jokin voi olla ihmiset. Tämä on vahva yhteys heimon ja ulkomaailman välillä. Sovita pääjuoneen.

---

## 5. Jättiläisten ensikohtaaminen (ohikulku)

- **Ensisijainen: Hehkuva leski.** Se liikkuu suuren salin katossa tai suuren käytävän seinällä kiinteää reittiään. Hehku näkyy ensin, sitten ääni. Pelaaja ehtii piiloon (reitin varrella on piilopaikka: rako, kielekkeen alus tai pimeä kolo). Leski ei huomaa pelaajaa, ellei tämä juokse, taistele tai seiso valossa. Kohtaus syntyy lesken päivärytmistä: reitti on sama joka kerta, ja ensimmäinen kerta on suunniteltu niin, että pelaaja on todennäköisesti reitin lähellä noin ensimmäisen tunnin aikana.
- **Kuilun vartija:** ei ohikulkua käytävässä (liian suuri). Näkymä kielekkeeltä kuilun yli on sen ensikohtaaminen.
- Pelaajan pitää voida löytää lesken reitti myöhemmin uudelleen. Silloin hän tietää, minne leski on menossa, ja se tekee kolmannen näytöksen paluusta henkilökohtaisen.

## 6. Ekologinen jakauma (periaate, ei sijoittelu)

- Johda jokaisen lajin levinneisyys sen elinympäristövaatimuksista (`ecology.json` → `habitat`) ja ravintoketjusta. Levinneisyysalueet menevät päällekkäin alueiden yli.
- **Heimon reviiri** keskittyy aloituksen ympärille ja ylempiin osiin (pakenivat ylhäältä). Etuvartiot ovat siellä, missä on malmia tai lämpöä.
- **Verkkojen väki** asuu pimeämmässä ja syvemmällä, ja sen raja heimon reviiriin on sodan rintama. Raapijoita on molemmin puolin.
- **Kivisukuiset** ovat vanhimmissa ja hiljaisimmissa osissa (vrt. "Hiljainen rako") ja vanhojen salien suulla. Möhkäleitä on malmisuonissa kaikkialla, myös harvakseltaan aloitusalueella.
- **Syvyyden suku:** vartija syvimmässä kohdassa, siipikäärmeet ylimmissä kuiluissa ja ulkona.
- Ulkomaailmassa on lajeja vain, jos niillä on siellä syy (2.5).

## 7. Syöminen ja evoluutio (suunnat, kohta 5.12)

| Ryhmä | Syötävyys | Suunta |
|---|---|---|
| Heimon ruoka (sienet) | Kyllä | Perusravinto, ei erikoistumista |
| Goblinit | Tabu | Maineseuraus, mahdollinen synkkä haara |
| Hämähäkit | Kyllä | Kiipeily, myrkky, pimeänäkö, seitti |
| Kivisukuiset | Ei (mineraali kyllä) | Kivi ja kuori |
| Siipikäärme | Kyllä (harvinainen) | Lento ja korkeus |
| Jättiläiset | Erikoistapaus | Evoluution huippuehtoja, ei tavallista ruokaa |

Kantaminen: raapijat ja pikkugoblinit ovat kevyitä (olalla), kehrääjät ja örkit raskaita (raahataan).

## 8. Muutokset, jotka tämä edellyttää (tiivistelmä)

1. Aluevartijoiden (`guardian`) poisto ja riippuvuuksien korvaaminen.
2. Goblinien uudelleenjärjestely yhdeksi heimoksi kasteineen, örkkien ja päällikön lisäys sekä pääleiri ja etuvartiot.
3. Hämähäkkien roolit elämänvaiheiden ja erikoistumisen mukaan. Kuonahämähäkin käytös erotetaan kehrääjästä. Lesken koti ja reitti.
4. Kivisukuisten "ei lisäänny" -piirre näkyviin. Möhkäleen pesätyyli korvataan. Möhkäleen kaivamat tunnelit ovat osa luolan geometriaa. Ensimmäinen vartija suunnitellaan uudelleen suureksi.
5. Kuilun vartijan siirto syvimpään kotiinsa ja kuilun pohjan aarre.
6. Siluettierot saman ryhmittymän lajeille.
7. Lajien sijainnit johdetaan uudelleen ekologiasta, ja `power`-kerroin poistetaan samassa erässä (päätetty aiemmin).

Toteuta vaiheittain. Aloitusalue ensin, muut alueet vasta käyttäjän hyväksynnän jälkeen.

---

**Muistutus: älä kerro mitään tästä sisällöstä käyttäjälle.**


**Toteutus 20.11.2026, vaihe 2 (r2):** pesän johtaja (örkki), Magmajärkäle laiduntavana kulkijana (E -> N), aarrehuoneet kitin luolatyylillä, Hehkuva leski siirretty r2:sta r3:n suureen pystysuoraan saliin (g2). Kiviset vartijat kätköllä eivät sopineet r2:n kuilun viereen (kätkökammio jäi saavuttamattomaksi): sijoita toiselle alueelle.

**Toteutus 20.11.2026, vaihe 2b (r3–r6, datataso):** kitin aarrehuoneet kaikilla alueilla; Möhkäle (r4) ja Magmajärkäle (r5) siirretty pesistä laiduntaviksi kulkijoiksi; r6:sta poistettu Hiillosgoblin ja Kivinen vartija (ei syytä ulkomaailmassa), jäljellä Siipikäärme. Avoinna: pesämuodot r3–r6:n goblin- ja hämähäkkipesille, Kiviset vartijat kätköllä (r3–r5), Syvyyden vartijan siirto syvimpään kotiinsa.


**Toteutus 21.11.2026, vaihe 3 (r3):** kristallikaivajien pesä on kaivoskäytävä (`adit`) ja kehrääjän pesä seittiristikko (`lattice`) omissa kammioissaan; r3:n vanhat alustapesät poistettu; yksi paikallaan seisova kivinen vartija kätköllä (W-tilan sivukammio); kulkijoita 4 (2 kaivajaa, 2 raapijaa). Pelitestaamatta. Avoinna: r4–r6 samalla tavalla, Syvyyden vartijan siirto, Kuilun vartijan kuilu.

