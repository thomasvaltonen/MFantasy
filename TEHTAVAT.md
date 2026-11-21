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

[KYSY] **Taistelun muutokset, kohta 3 (jätetty myöhemmäksi käyttäjän ohjeella 21.11.).** Kohdat 1 ja 2 on tehty (ks. Tehty). Alkuperäinen teksti:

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

## Työn alla

(agentti siirtää tähän tehtävän, kun aloittaa sen)

---

## Tehty

- 21.11.2026 **Taistelun muutokset, kohdat 1 ja 2** (commit e24f7a9): kevyt isku yhteen kohteeseen, raskas enintään kolmeen kapeassa kaaressa (sivukohteet 1/3 vahinkoa, ei keskeytystä); sitkeys: immuniteetti keskeytyksen jälkeen, koko ratkaisee, jatkuva hakkaaminen laukaisee lajikohtaisen reaktion; luvut `balance.json` ja `survival.json` (`poise`); testi `test_poise`. Tarkistamatta pelissä: osumatuntuma ja ajoitukset.
