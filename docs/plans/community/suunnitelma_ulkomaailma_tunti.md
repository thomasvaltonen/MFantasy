# Pitkän aikavälin suunnitelma: ulkomaailmaan tunti pelattavaa (4.12.2026)

Käyttäjän pyyntö: "Make a long time plan for how you are going to develop the forest and outside world to the next level, so that a player actually has an hour of playable content in the outside world."

Pohjat: `docs/core/story.md` (Ulkomaailma: heimo jakautunut, päällikkö noussut Demon Kingiksi, jäljelle jääneet liittolaisia, ihmiskylä ja huppu, tehtävät syntyvät maailmasta), `docs/plans/community/suunnitelma_nayttos2.md` (yhteisö, ekosysteemi, valta; päätökset 3.12.: ei RTS:ää, ei seuraajia, johtajuus kasvaa vallasta), `docs/plans/world/suunnitelma_metsa_hauska.md` (metsän huoneet), decisions.md (ei tasoskaalausta, lepo on tallennus, checkpoint ulostulossa).

## 1. Nykytila (mitattu 4.12. ilta)
| Osa | Mitä on | Arvioitu peliaika nyt |
|---|---|---|
| Laakso (luolansuu) | checkpoint, näköalapaikka, laudoitettu kaivos, 4 kätköä, kumpareet, poltettu polku | 3–5 min |
| Metsätie 400 m | 6 huonetta (osa tyhjiä), rosvoleiri, pedon aukio + metsästäjä, pystykivet, vartijan sali, ~17 kulkijaa | 5–8 min |
| Goblinien leiri (metsässä) | tiedustelija, shamaani, päällikön paikka, 5 tehtävää, liittyminen, 2 asukasta, käsityöläisen palvelu, metsästyspaine, yöhyökkäys, 1 päätös | 8–10 min |
| Kylä | 10 taloa (umpinaisia), portti, vartijat, 5 puhujaa, kauppa, lyhdyt, 6 tehtävää | 5–8 min |
| Yhteensä | 13 tehtävää, 14 dialogia ulkona, ei yhtään sisätilaa | **noin 25 min**, josta suuri osa kävelyä |

Puutteet: kylä on kulissi (talot umpinaisia, asukkaat seisovat), tehtävät ovat "tapa N / tuo N", huppu on vain dialogissa, leirin ja kylän välillä ei ole jännitettä, tarinan ulkomaailman käänne (Demon King, jakautunut heimo) puuttuu, palkinnot eivät rytmitä etenemistä (ei evoluutiota ulkona), samoja asioita ei ole syytä tehdä yöllä ja päivällä.

## 2. Tavoite: tunnin kaari (yksi läpipeluu, normaali tahti, taso ~12–16 tullessa ulos)
| Min | Vaihe | Pelaajan kokemus |
|---|---|---|
| 0–5 | Ulos pääsy | checkpoint, laakso, ensimmäinen näkymä metsään; savu kertoo, että joku pitää tulta |
| 5–20 | Metsä ja leiri | metsätien huoneet (2–3 min kukin), leirin löytäminen, paluu heimon luo: kuka jäi, mitä tapahtui (tarinan käänne), liittyminen |
| 20–35 | Kylä | huppu, sisäänpääsy, kylän ihmiset ja heidän ongelmansa; ensimmäiset tehtävät, jotka syntyvät metsän tapahtumista |
| 35–50 | Ristiriita | leirin ja kylän tarpeet törmäävät (metsästysmaat, varastettu kärry, vartijoiden partio metsässä); pelaaja valitsee tai sovittelee; seuraukset näkyvät molemmissa paikoissa |
| 50–60 | Retket ja huipennus | harjanne, poltettu sola (päällikön jälki), kaivoksen avaaminen -> silta näytökseen III; ulkoalueen oma huipennus (vartija, peto tai harjanteen lentäjä) |
| koko ajan | Kehitys | yksi evoluutio ulkona (kattotaso saavutetaan noin 35–45 min kohdalla), varusteita, valtaa leirissä, mainetta kylässä |

Mittari: jotain huomattavaa 60–90 s välein; vähintään 25 tehtävää (nyt 13), 30 puhuvaa dialogia (nyt 14), 8 ainutlaatuista kohtaamista, 3 valintaa pysyvin seurauksin, 1 sisätila.

## 3. Rakennuspalikat (järjestelmät ennen sisältöä)
Jokainen on yhteinen perusta, jota sisältö käyttää; yksikään ei ole uusi RTS- tai seuraajajärjestelmä.
1. **Maailmasta syntyvät tehtävät:** tehtävä alkaa havainnosta (kaatunut kärry, jäljet, kuultu keskustelu), ei ilmoitustaululta. Tehtäväjärjestelmään laukaisijat `on_see`, `on_enter`, `on_event` ja tila "kuultu/nähty" ennen antajaa. Tavoitetyypit lisätään: `escort` (kärry/kulkija perille), `sneak` (pääse paikkaan huomaamatta), `talk_chain` (vie viesti), `choose` (dialogivalinta ratkaisee).
2. **Huppu ja epäily kylässä:** näkyvä epäilymittari ihmisten lähellä (huppu, koko, muoto, teot, vuorokausi); ylittyessä vartijat kysyvät, sitten ajavat pois. Muoto vaikuttaa (pienet piiloutuvat, isot eivät): story.md "evoluutiovalinnat vaikuttavat ihmisten kanssa toimimiseen".
3. **Maine kahdelle puolelle:** ihmisten maine ja leirin valta (olemassa) näkyvät Tab-valikossa sanoina; teot toisella puolella liikuttavat toista (yhteisöjärjestelmän `rep`).
4. **Asukkaiden päivärytmi:** kylän ja leirin asukkaat kulkevat 3–4 paikan välillä vuorokauden mukaan (koti, työ, tuli/kapakka, vartiopaikka). Yöllä eri ihmiset ja eri puheet.
5. **Tien tapahtumat:** 6–8 satunnaista mutta siemenen mukaan pysyvää tapahtumaa tielle (kauppakaravaani, ryöstö käynnissä, haavoittunut kulkija, laumat, metsästysretki), joista osa avaa tehtävän. Uusintapeluu ja "elävä tie".
6. **Sisätila:** yksi sisätila kylään (majatalo: lepo, juorut, tehtävät, kaupankäynti) Modular Village -kitillä; myöhemmin 2–3 lisää.
7. **Läpipeluumittari ulkomaailmalle:** botti kiertää kaaren (laakso -> huoneet -> leiri -> kylä -> retket) ja mittaa ajan, kohtaamiset ja tehtävät; raportti kertoo minuutit per vaihe ja "tyhjät" yli 2 min jaksot.

## 4. Vaiheet (sprintit; jokainen pelattava, kuvat ja mittari ennen raporttia)
### V1. Metsän huoneet täyteen (noin 2 sessiota) — tehty 4.12. (piilo, kätköt, salin palkinto, leirin ja kylän tehtävät, tarinamerkit)
`docs/plans/world/suunnitelma_metsa_hauska.md` vaiheet 2–4: rosvojen piilo (hiivi/taistele, varastettu tavara -> kylän tehtävä), pystykivien arvoitus omalla aukiollaan, pedon reviiri jälkineen, syrjäinen kätkö, vartijan salin palkinto ja kohtaamisen viimeistely (tasapaino tason 14 muodolle), metsästys- ja keräilytehtävät leirille, rosvovalinnan seuraus kylässä. Tavoite +12 min.

### V2. Leiri tarinan keskuksena (noin 2 sessiota) — tehty 4.12. (käänne, riitti, vartiotuli- ja ansapäätös, sisään kävelevät asukkaat, haavoittunut asukas)
Tarinan käänne: miksi leiri on pieni (heimo lähti päällikön mukana), shamaanin ja jääneiden suhtautuminen pelaajaan ("kirottu" palaa elävänä), päällikön jälki poltetulla solalla. Asukkaat kävelevät leiriin (nyt ilmestyvät), toinen palvelu (shamaanin riitti: vihje seuraavaan evoluutioon tai väliaikainen siunaus), 2 uutta päätöstä näkyvin seurauksin (vartiotuli, ansat metsään, metsästyssuunta), yöhyökkäyksen seuraus (haavoittunut asukas, korjattava). Tavoite +8 min.

### V3. Kylä eläväksi (noin 3 sessiota) — tehty 4.12. (majatalo, päivärytmi, 4 puhujaa, osto ja myynti, 3 tehtävää, maineen portaat, epäilymittari)
Huppu- ja epäilyjärjestelmä (kohta 3.2), majatalo sisätilana, asukkaiden päivärytmi, 4 uutta puhujaa (yhteensä ~9), kauppa osto ja myynti, kylän omat ongelmat tehtävinä (kadonnut lapsi metsässä, vartijan epäilys, kauppiaan kärry), ensimmäinen ihmisten maineen porras (pääsy, alennus, vartijoiden luottamus). Tavoite +10 min.

### V4. Ristiriita leirin ja kylän välillä (noin 2 sessiota) — tehty 4.12. (4 ratkaisua, pysyvät seuraukset, partio)
Konkreettiset tarpeet törmäävät (suunnitelma_nayttos2 kohta 2): leirin metsästys harventaa kylän riistaa, kylä lähettää metsään partion, leiriltä katoaa jotain kylään. Pelaajalle 3 tapaa ratkaista (toinen puoli, sovittelu, salaa molemmille), jokaisella pysyvä seuraus (partiot tiellä, leirin ansat, kauppareitin sulkeutuminen tai avautuminen). Ensimmäinen askel poliittisiin suuntiin ilman erillistä järjestelmää. Tavoite +10 min, uudelleenpeluuarvo.

### V5. Retket ja huipennus (noin 2 sessiota) — tehty 4.12. (kaivoksen oikotie, solan koukku, huipun tehtävä, laitumen lentäjä)
Harjanne ja sen lentäjä (tehtävä on, reitti ja paikka viimeistellään), poltettu sola päällikön jäljille (tarinan koukku loppuun), kaivoksen suun avaaminen ja yhteys luolaan (näytöksen III silta, oikotie), vuoren jättiläisen kiivettävä reitti (päätös 26.11.). **Käyttäjän lisäys 4.12.:** luolansuu nostetaan metsän tasolle ja upotetaan luolan yläpuolella olevaan kivirakenteeseen; kivirakenne laajennetaan vuoreksi, jonka huipulla on lohikäärme (yksi jättiläisistä); **tehty 4.12.** (sisäinen käytävä kraateriin). Tavoite +10 min.

### V6. Elävä tie ja vuorokausi (noin 1–2 sessiota) — tehty 4.12. (6 tien tapahtumaa, kauppa ja epäily vuorokauden mukaan)
Tien tapahtumat (3.5), päivä/yö-erot sisällössä (eri kulkijat, eri tehtävät, leirin yötuli, kylän portti kiinni yöllä), saaliseläinten laumat aukioilla. Ei koriste-efektejä (käyttäjän linja), vain pelillisiä eroja.

### V7. Tasapaino ja tahti (jatkuva, vahvimmin lopussa) — mitattu 4.12. (`tools/reports/outdoor_pacing.py`; XP-käyrä odottaa pelitestiä)
XP-tahti niin, että yksi evoluutio osuu ulkona noin 35–45 min kohdalla; kohtaamisten vaikeus tason 12–16 muodoille (ilman tasoskaalausta: vaara tulee lajista ja paikasta); palkintojen rytmi (varuste, taito, valta tai maine vähintään joka 5. minuutti); läpipeluumittari ja käyttäjän pelitesti jokaisen vaiheen jälkeen.

## 5. Mitä ei tehdä
Ei tasoskaalausta, ei seuraajia, ei resurssilaskureita eikä rakennusruudukkoa, ei koriste-efektejä (tuuli, leijuvat lehdet), ei uusia alueita ennen kuin tämä tunti on pelattava. Sekayhteisö ja poliittiset suunnat täysinä järjestelminä vasta kun V4 toimii (päätös 3.12.).

## 6. Riskit
- Kylän sisätila ja asukkaiden päivärytmi ovat työläimmät (navigointi kylässä, kitin mitat).
- Ulkoalueen rakennusaika ja ruudunpäivitys kasvavat sisällön myötä: mittaa jokaisessa vaiheessa (raja 8 s rakennus, 10 ms ruutu).
- Tarinan käänne (Demon King) vaatii käyttäjän hyväksynnän sävylle; story.md on käyttäjän käsikirjoitus, jota agentti ei laajenna oma-aloitteisesti: V2:n tarinatekstit kirjoitetaan story.md:n rajoissa.

## 7. Järjestys ja arvio
V1 -> V2 -> V3 -> V4 -> V5 -> V6, V7 jatkuvana. Yhteensä noin 12–14 työsessiota. Jokaisen vaiheen jälkeen: läpipeluumittarin minuutit, kuvat, liittyvät testit, vienti ja käyttäjän pelitesti ennen seuraavaa.

