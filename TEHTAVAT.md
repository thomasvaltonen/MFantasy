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

[KYSY](
# Taistelun muutokset (pelitestipalaute)

Pelitestissä taistelu tuntui riskittömältä. Se on ristiriidassa suunnan kanssa, jonka mukaan taisteluita pitäisi välttää, ellei pelaajalla ole selvää etua. Tee alla olevat kolme muutosta yhtenä kokonaisuutena, jotta voin testata uuden taistelutuntuman kerralla. Kaikki luvut ovat lähtöarvoja, joita säädetään testauksen perusteella, joten tallenna ne dataan (`balance.json` tai vastaava), älä koodiin.

## 1. Alkulyöntien aluevahinko

**Ongelma:** alkulyönnit (kevyt ja raskas) ovat aluevahingon takia liian tehokkaita joukkoa vastaan. Esimerkiksi viisi heikkoa vihollista kaatuu kahdella iskulla.

**Muutos:**
- Kevyt lyönti osuu vain yhteen kohteeseen (lähimpään tai tähdättyyn).
- Raskas lyönti osuu kapeassa kaaressa enintään kolmeen kohteeseen. Lähin ottaa täyden vahingon, muut selvästi vähemmän (lähtöarvo noin 1/3).
- Raskas lyönti voi keskeyttää vain päävihollisen iskun (ks. kohta 2). Sivukohteiden iskut jatkuvat normaalisti, ettei yksi isku pysäytä koko joukkoa.
- Laajempi aluevahinko jätetään asiaksi, joka ansaitaan myöhemmin (evoluutio tai taidot), samalla periaatteella kuin väistö.

**Tavoite:** joukko on heikolle goblinille oikeasti vaarallinen, ja vihollisten houkuttelu yksitellen esimerkiksi kapeaan paikkaan kannattaa.

## 2. Keskeytykset

**Ongelma:** pelaajan lyönnit keskeyttävät vihollisen iskun liian helposti. Oman kokoista vihollista vastaan riittää, että hakkaa hiiren vasenta nappia, jolloin vihollinen ei pääse lyömään koskaan.

**Muutos (sitkeys- eli poise-järjestelmä):**
- Kun vihollisen isku on alkanut latautua, oman kokoisen pelaajan kevyt lyönti ei keskeytä sitä. Raskas lyönti voi keskeyttää.
- Keskeytyksen jälkeen vihollinen on hetken immuuni uudelle keskeytykselle, joten keskeytyksiä ei voi ketjuttaa.
- Koko vaikuttaa: pelaajaa isommat viholliset eivät juuri keskeydy, ja pienemmät keskeytyvät helpommin.
- Osa lajeista reagoi jatkuvaan hakkaamiseen lajille sopivalla tavalla (perääntyminen, väistö tai vastaisku), jotta hakkaaminen ei ole aina turvallista. Valitse lajit ja reaktiot itse lajien luonteen mukaan.

## 3. Hyökkäys takaa-ajossa

**Ongelma:** jahtaava vihollinen tulee ensin pelaajan luo ja vasta sitten lataa iskun. Jos pelaaja jatkaa liikkumista, isku ei osu koskaan, vaikka pelaaja olisi vihollista hitaampi.

**Muutos:**
- Vihollinen voi hyökätä liikkeestä: se aloittaa latauksen jo syöksyetäisyydellä, ja iskuun kuuluu syöksy eteenpäin.
- Latauksen aikana vihollinen kääntyy pelaajaa kohti, joten pelkkä liikkeessä pysyminen tai sivuaskel ei riitä väistöksi.
- Jos vihollinen on nopeampi, se saa pelaajan kiinni ja osuu. Karkuun pääseminen vaatii edun (tämä on jo aiemmin päätetty: yhtä suuri nopeus ei riitä pakoon).
- Osuma hidastaa pelaajaa hetkeksi, jotta osuma jahdin aikana on oikeasti vaarallinen.
- Tee syöksyhyökkäyksestä yleinen mekaniikka, jota säädetään lajikohtaisesti (syöksyn pituus, latausaika, kääntymisnopeus). Raskaiden olentojen pitkä ulottuvuus ja suora rynnäkkö avoimessa maastossa rakentuvat tämän päälle.

## Työtapa

- Tee muutokset ensin aloitusalueelle.
- Pienten korjausten välissä aja vain muutokseen liittyvät testit. Koko sarja ajetaan kerran ennen vientiä ja pushia.
- Raportoi järjestelmätasolla ilman sisällön nimiä. Kerro, mitä et pystynyt tarkistamaan itse (osumatuntuma, ajoitukset ja hauskuus selviävät vain minun testauksellani).
- Kun versio on valmis, kerro mitä testaan (taistelu joukkoa vastaan, oman kokoista vihollista vastaan ja jahdissa) ja kauanko testi kestää.

---

)

## Työn alla

(agentti siirtää tähän tehtävän, kun aloittaa sen)

---

## Tehty

(agentti siirtää tähän valmiit tehtävät päivämäärän ja yhden rivin tiivistelmän kanssa; raportoi tehdystä järjestelmätasolla ilman sisältöspoilereita)
