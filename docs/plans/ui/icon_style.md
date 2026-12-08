# Ikonien tyyliohje (22.11.2026)

Tavoite: taito- ja esineikonit, jotka erottuvat pienenä, sopivat noir-käyttöliittymään (`docs/core/style.md`) ja näyttävät yhtenäiseltä sarjalta. Tämä ohje kuvaa tyylin niin, että sen voi antaa kuvantekijälle tai tekoälytyökalulle sellaisenaan.

## Yhteiset periaatteet
- **Luettavuus ensin:** yksi selkeä pääsymboli keskellä, täyttää noin 70–80 % ruudusta. Ikonin pitää tunnistua 40 px:n koossa. Ei pientä yksityiskohtaa, jota ei näe pienenä.
- **Silhuetti:** muoto kertoo tyypin (kypärä, käsine, silmä, nyrkki). Hahmota ensin siluetti, sitten pinnat.
- **Valo:** yksi pääasiallinen valo ylävasemmalta (kylmä, valkea kiilto) ja lämmin heikko reunavalo alaoikealta (oranssi). Tummat varjot alaoikealla.
- **Kontrasti:** tumma tausta, kirkkain kohta on esineen tärkein osa (jalokivi, terän reuna, silmä). Pimeintä on reunoilla (vinjetti).
- **Palettii:** hillitty ja lämmin: teräksenharmaa, nahanruskea, tumma violetti, kullanvärinen; yksi voimakas korostusväri per ikoni. Ei kirkkaita pastelli- tai neonvärejä.
- **Ei tekstiä, ei numeroita, ei kuvakkeen sisäistä kehystä.** Kehyksen tekee peli.

## Kuvan rakenne
- **Koko:** tuotanto 256×256 px (esineet) tai 512×512 px (taidot), läpinäkyvä tai tumma tausta; pelissä 40–64 px.
- **Tausta:** tumma (lähes musta ruskea) pehmeällä säteittäisellä hehkulla ikonin takana. Hehkun väri kertoo tason tai ryhmän (ks. alla). Ei yksityiskohtaista taustaa.
- **Varjo:** pehmeä varjo kohteen alle oikealle.
- **Reunat:** kohteen ulkoreunassa ohut tumma viiva (noin 1–2 % koosta), ei värillistä ääriviivaa.

## Esineet (varusteet, kulutettavat)
- **Tyyli:** kulunut ja käytetty toimintaroolipelityyli: naarmuja, kulumaa, patinaa, kultakoristeita, piikkejä ja niittejä. Ei puhtaita uuden näköisiä.
- **Materiaalit:** metalli (harjattu, kiiltävä reunoilta), nahka (rakeinen, ommeltu), kangas (poimuja, matta), kivi ja kristalli (kirkkaat tahot, sisäinen hehku), lasi (heijastus, neste).
- **Kuvakulma:** edestä, hieman ylhäältä; kohde keskellä ja suoraan.
- **Taso:** tasovärin hehku ruudun alaosassa: tavallinen = harmaa, hyvä = vihreä tai sininen, erikoinen = kulta, harvinainen = oranssi.

## Taidot
- **Tyyli:** maalattu, synkkä fantasia, kuten valitut esimerkkikuvat: yksi keskeinen symboli (nyrkki, kilpi, silmä, kallo, panssarihahmo, aalto, terä, sienipilvi). Pehmeä hehku symbolin takana.
- **Pienennys:** kuva voidaan pikselöidä 32 px:ään (16 väriä) ja asettaa kahdeksankulmaiseen kehykseen; sen takia pienet yksityiskohdat eivät saa kantaa merkitystä.
- **Ryhmävärit (taustan hehku ja korostus):**
  - aistit ja piilottelu: syvä sininen tai violetti
  - iskut ja voima: punainen tai oranssi
  - kestävyys ja nahka: kulta tai ruskea
  - itiöt ja taika: vihreä tai turkoosi
  - liike ja nopeus: valkoinen tai vaalea sininen
  - löytöpalkinnot: kulta (yhteinen hieno kehys)
- **Yhdistyvät taidot:** kahden lähdetaidon symbolit yhdessä; **piilotetut:** hieman salaperäinen, tummempi ja vähemmän kylläinen.

## Älä
- Älä käytä ihmiskasvoja tai realistisia ihmishahmoja (pelin päähahmo on goblin).
- Älä käytä tekstiä, tekijänoikeudenalaisia tunnuksia tai tunnettujen pelien symboleja.
- Älä tee kirkasta pehmeää "mobiilipeli"-ilmettä: ei paksuja mustia ääriviivoja, ei pastelleja, ei yli-kiiltoa.

## Valmiin tekoälykehotteen pohja (esine)
"Fantasy game inventory icon of a [kohde], centered, front view slightly from above, dark gritty worn metal and leather with scratches and gold trim, strong contrast, cold white highlight from top-left and warm orange rim light from bottom-right, soft radial glow in [värin] behind the object on a near-black brown background, soft drop shadow, painterly digital art, no text, no border, readable at 40 px."

## Valmiin tekoälykehotteen pohja (taito)
"Fantasy game skill icon, single central symbol of [symboli], dark gritty painted style, glowing [värin] aura, near-black background with vignette, high contrast, simplified shapes that read at 32 px, no text, no frame, no human faces."

