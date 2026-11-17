# Tyyliopas (visuaaliset säännöt)

Päätös 17.11.2026: tyylitelty ja yhtenäinen. Tavoite on, että luola, rakennelmat, pesät, esineet, hahmot ja ulkomaailma näyttävät kuuluvan samaan maailmaan. Tunnelma on pimeä ja synkkä, ja se tehdään valaistuksella, ei realistisilla tekstuureilla. Tämä tiedosto sisältää vain visuaaliset säännöt, ei pelisisältöä.

## Väripaletti
Paletti pohjautuu nykyisiin tyyliteltyihin paketteihin (hahmot, kasvillisuus, kylärakennukset), koska ne ovat valtaosa assetteista. Albedo-arvot ovat kohtuullisen vaaleita, koska pimeys syntyy valaistuksesta (heikko oma valo, harvat valonlähteet), ei tummista väreistä; liian tumma albedo tekee luolasta lukukelvottoman.

| Käyttö | Sävy | RGB (0–1) |
|---|---|---|
| Kivi, lattia (lämmin harmaanruskea) | pohja | 0.46, 0.39, 0.33 |
| Kivi, seinä (hieman kylmempi) | pohja | 0.38, 0.35, 0.36 |
| Kivi, katto (tumma, kylmä) | pohja | 0.22, 0.22, 0.28 |
| Kivi, vaalea laikku / reunavalo | korostus | 0.70, 0.62, 0.52 |
| Puu | pohja | 0.30, 0.20, 0.12 |
| Metalli (himmeä, tumma) | pohja | 0.26, 0.27, 0.30 |
| Kasvillisuus, ruoho | pohja | 0.32, 0.45, 0.18 |
| Hiekka | pohja | 0.62, 0.52, 0.34 |
| Nahka, kangas | pohja | 0.36, 0.26, 0.17 |
| Lämmin valo (tuli, soihtu) | korostus | 1.00, 0.60, 0.25 |
| Kylmä hehku (harvoin: kristallit, sienet) | korostus | 0.45, 0.70, 1.00 |
| Vaara (veri, varoitus) | korostus | 0.70, 0.12, 0.08 |
| Aarre (kulta) | korostus | 0.95, 0.78, 0.38 |

Alueen oma geologia näkyy sävyn, kuvion mittakaavan ja muotojen erona (`theme.geology`: kolme kiven sävyä ja kuvion koko), ei eri tekstuurikirjastona.

## Materiaalikieli
- Tasaiset pinnat ja pehmeät väriliukumat. Ei fotorealistisia tekstuureja eikä kuvapohjaisia kivikuvioita.
- Pintojen yksityiskohta tulee proseduraalisesta, käsinmaalatun näköisestä kuviosta: leveät pehmeät laikut, harvat tummat halkeamat, kevyt kerroksellisuus. Kuvio on matalakontrastinen ja luettava etäältä.
- Kaltevuus ratkaisee materiaalin: lattia (lämmin, hieman vaaleampi), seinä (kylmempi, vaakaraidoin), katto (tumma, kylmä).
- Roughness korkea (0,85–1,0), metallisuus 0, paitsi metalliesineissä.
- Ristiriitaiset assetit väritetään tai teksturoidaan uudelleen palettiin (tint, kylläisyys, roughness) tai jätetään pois.

## Muotokieli
- Selkeät, hieman liioitellut muodot ja luettavat siluetit: isot muodot ensin, pieni kohina vain pintaan.
- Luolan kohina on pehmeää ja matalataajuista (vähän rakeisuutta). Mittakaava ja vertikaalisuus säilyvät.
- Rakennelmat ovat osa luolan muotoa: sortuneita seiniä, kallion läpi kulkevia pylväitä, raunioita. Ei siististi laatikoiksi kaiverrettuja tiloja.

## Saumat
- Jokaisen rakennelman, pesän, maamerkin ja ison esineen ympärille sijoitetaan siirtymävyöhyke: irtokiviä, soraa, roskaa, sammalta tai lajille ominaista materiaalia. Kosketuskohta tummuu (kosketusvarjo).
- Rakennetut osat saavat olla osittain kallion sisässä. Mikään ei saa näyttää asetetulta luolan päälle.
- Saman alkuperän rakennelmat näyttävät samalta ja sijaitsevat samantyyppisissä paikoissa (alkuperä kirjataan `data/lore.md`:hen).

## Valaistus
- Pimeä oletus. Lämpimät valonlähteet (tulet, soihdut) ovat pääasia; kylmiä hehkuja harvoin.
- Sumu antaa syvyyttä (kylmä, tumma sävy alueen paletista), ja kosketusvarjot (SSAO) pitävät esineet kiinni maassa.
- Valon pitää kertoa jotain: pesien tulet, aarrehuoneiden soihdut, harvat korostukset.
