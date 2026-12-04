# Suunnitelma: kiinteä metsä, joka ei näytä maahan liimatulta (4.12.2026, versio 3)

Käyttäjän linja: ei realismia eikä pikkuyksityiskohtia (ei tuulta, leijuvia lehtiä tms.). Tarvitaan kiinteä metsä, jossa puut ja pensaat eivät näytä maahan liimatuilta. Versiot 1 (realistiset kentät) ja 2 (tyylikokeet, tuuli, elämä) hylätty.

## Miksi liimattu
- Puut seisovat yksin tasaisella nurmella tasavälein: jokainen runko näkyy kokonaan tyveä myöten, ja maa jatkuu rungon alle muuttumattomana.
- Rungon ja maan kohtaamisessa ei ole mitään: ei tummumista, ei juurakkoa, ei kasvillisuutta.
- Latvukset eivät kosketa toisiaan, joten metsä ei muodosta massaa vaan rivin erillisiä esineitä.
- Pienet ruohotupsut kelluvat tasaisella pinnalla omina esineinään.

## Toteutus
1. **Metsä massoina:** puut tiheiksi ryhmiksi, joissa latvukset limittyvät (3–4 m väli ryhmän sisällä, 2–3 kokoa samassa ryhmässä); ryhmien väliin aukiot. Metsän reuna yhtenäisenä seinänä, ei yksittäisinä puina nurmella. Yksittäinen puu vain tarkoituksella (aukion maamerkki).
2. **Metsän pohja:** puuryhmän alle maan sävy tummemmaksi (varjo + multa) leveänä pehmeänä alueena latvuksen säteelle, jolloin metsä "istuu" maassa. Maaston shaderiin puiden paikoista leivottu tummuuskartta.
3. **Reunakasvillisuus peittää saumat:** metsän reunaan ja jokaisen ryhmän ympärille tiheä, matala ja leveä pensasvyö (pensaat isoina, osin maahan upotettuina, sävytettyinä maan ja puiden väriin), joka peittää runkojen tyvet ja reunan. Pensaat vain tässä vyössä, ei avoimella nurmella.
4. **Tyvet:** jokaisen näkyvän rungon juurelle juurakko-/kivi-/saniaisryhmä tai maan kohouma, ei suoraa runkoa tasaiseen maahan.
5. **Avoin maa:** yksittäiset ruohotupsut pois nurmelta; ruoho vain metsän ja kivien reunoilla ryhminä. Avoin maa saa pysyä selkeänä.
6. **Värit yhteen:** kasvi- ja puumallien sävyt samaan palettiin maan kanssa (tyvi maan sävyyn, latva vaaleampi), jottei mikään erotu eri lähteestä tulleena.

## Järjestys
Laakso ensin (käyttäjän kuvakaappauksen kohta ja leiri), ennen/jälkeen-kuvat samasta kulmasta; hyväksynnän jälkeen metsätie. Suorituskyky: puiden määrä ei saa kasvaa hallitsemattomasti (ryhmät korvaavat hajapuut, kaukaiset ryhmät kevennetyllä mallilla).
