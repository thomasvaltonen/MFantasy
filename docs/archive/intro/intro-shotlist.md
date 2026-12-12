# Intron otoslista (elokuvamainen uudelleensuunnittelu, 25.11.2026)

Tavoite: tarina (syntymä, erilaisuus, kirous, karkotus, pudotus, herääminen veden pohjalla) kerrotaan kuvalla ja äänellä, ei selostuksella. Ruututeksti: yksi sana ("Kirottu"). Ei muuta tekstiä.
Kokonaiskesto ennen kuin pelaaja saa ohjauksen: noin 84 s (alkuosa 70 s + lyhennetty herätys 14 s). Ohitus (pidä näppäintä) säilyy.

## Keinot (rajatut resurssit)
Siluetit nuotiota vasten (kamera on hahmojen takana, ympäristövalo lähes nolla), lähikuvat (käsi, silmät), varjoteatteri nahkaseinällä, valo kertojana (lämmin oranssi = heimo ja turva; kylmä sininen = kuilu ja vesi), ääni kantaa (rummut, laulu, hiljaisuus, tuuli, veden alla vaimennus), hidas kameraliike ja leikkaus liikkeen kohdalla. Animaatio: vain Idle sekä proseduraalinen keinunta rummun tahtiin (siluetit kätkevät puutteet).

## Otokset
| # | Aika | Rajaus ja kamera | Näkyy / kuuluu | Kertoo | Assetit |
|---|---|---|---|---|---|
| 1 | 0–4 s | Maan tasolta makrokuva hiillokseen, ei liikettä | Musta. Kaukaiset rummut (hidas syke), tuuli. Kipinä syttyy, hiillos hehkuu, valo nousee. | Tuli = heimo, alku | Pisteen valo, kipinähiukkaset (koodi), rumpu ja tuuli (generoitu) |
| 2 | 4–13 s | Matala kamera tanssijoiden takana, hidas dolly sisäänpäin nuotiota kohti | Goblin-siluetit nuotiota vasten keinuvat rummun tahtiin, kipinöitä, teltan ja lipun ääriviivat taustalla. Rummut ja yhteislaulu (matala humina). | Heimo juhlii, yhteisö | Leirin Meshy-mallit, goblin-rigi, nuotio, laulu ja rummut (generoitu) |
| 3 | 13–19 s | Lähikuva pienestä kädestä tulen valossa, hidas zoomaus; hetken päästä kamera nousee lapsen kasvoihin | Käsi on väriltään väärä (kylmä sinertävä, heimon muut vihertävän ruskeita). Laulu katkeaa kesken, rummut pysähtyvät, jää vain nuotion rätinä. | Erilaisuus huomataan | Goblin-rigin käsi (kamera luukiinnityksessä), pelaajan sävy |
| 4 | 19–24 s | Rinki kääntyy: puoli-lähikuva vastasyntyneestä etualalla, heimolaiset taustalla kääntävät päänsä yksi kerrallaan häntä kohti | Täysi hiljaisuus, vain rätinä ja yksi kuiskaus. Heimolaisten ilmeetön katse. | Ulossulkeminen alkaa | Goblin-rigi (pään kääntö koodilla) |
| 5 | 24–31 s | Seinä (nahkakangas) täyttää kuvan; shamaanin varjo nousee, sauva nousee ja osoittaa pientä varjoa | Tuli takaa heittää varjot kankaalle. Matala mutina, sauvan valo hehkuu. Ruudulle sana "Kirottu" (kun sauva osoittaa). | Kirous julistetaan | Kangasseinä (primitiivi: tasainen pinta, ei hahmo), shamaanin malli varjona |
| 6 | 31–36 s | Lähikuva päällikön kasvoista tummuudesta, hidas työntö silmiin | Silmät hohtavat tulen valossa, ei muuta näy. Karjunta kuuluu (lopussa leikkaus). | Päällikkö hylkää, pelko ja valta | Päällikkömalli (voimahaaran huippu), karjunta (olemassa) |
| 7 | 36–42 s | Kuilun reuna: matala kamera takaa, tähdet yläpuolella, alhaalla sinimusta pimeys | Siluettikädet nostavat vastasyntyneen, ote irtoaa. Tuuli nousee. Valo vaihtuu lämpimästä kylmään. | Karkotus | Goblin-rigi, tähdet (koodi), kuilu (musta) |
| 8 | 42–50 s | Kamera putoavan hahmon alapuolella katsoo ylös: pieni hahmo siluettina kapenevaa lämmintä aukkoa vasten | Tuuli voimistuu, aukko pienenee, kuva pimenee mustaksi. Isku ja täysi hiljaisuus. | Pudotus | Kuilun seinät (tummat kalliot), valo |
| 9 | 50–58 s | Vedenalainen sininen hämärä, kamera kiertää hitaasti vajoavaa hahmoa | Kuplia, valokiila ylhäältä, luita (kallo, kylkiluut, käsivarsi) hämärästä. Vaimennettu sydämenlyönti. | Heitettyjä on ollut ennenkin | Luut (koodilla muotoillut, tarkistettava), kuplat, kamera |
| 10 | 58–63 s | Lähikuva kasvoista, silmät aukeavat, tarkentuu | Hengitys vedessä, sydämenlyönti kiihtyy | Herääminen | Goblin-rigi |
| 11 | 63–70 s | Kamera nousee hahmon mukana kohti valoa; pinnan murtuessa kuva vaalenee | Kuplat, nousuääni, pinnalla ensimmäinen henkäys ja luolan kaiku | Pelastautuminen | Vedenpinta (läpinäkyvä taso), luolan ääni |
| 12 | 70–84 s | Siirtymä pelin omaan maailmaan: valkoisesta ylös (vanha herätyskamera, lyhennettynä), loppu = pelikamera | Luolan tunnelma, pisaroita | Peli alkaa | Olemassa oleva intro (alkaa ajasta 32 s) |

## Päätökset ja uudelleensuunnittelut
- Pelaajan ohjattu uinti ylös jätetty pois: vaatii vesifysiikkaa pelilogiikkaan (intron ulkopuolelle). Nousu on automaattinen otos 11 ja siirtyy peliin ilman latausruutua.
- Päällikön ja shamaanin täysi kehonkieli (nyrkki, karjunta) on korvattu lähikuvalla kasvoista ja varjolla: animaatioklippejä ei ole, mutta kasvolähikuva toimii ilman.
- Shamaanin varjo: oikea 3D-malli, valo takaa ja nahkaseinä vastaanottimena. Ei tasaista piirrettyä siluettia.
- Ääni: rummut, laulu (formanttihumina), kuiskaukset, tuuli ja vedenalainen vaimennus syntetisoidaan skriptillä (`tools/audio/gen_intro_audio.py`, CC0), koska sopivaa pakettia ei ole.
- Dialogi: ei repliikkejä; vain sana "Kirottu" (ilman pistettä: käyttäjän linja, ei pisteitä peli-ilmoituksissa).
