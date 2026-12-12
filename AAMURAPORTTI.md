# Raportti 12.12.2026: r4 Delver ja perijän koetukset, r5 kuiskaus

**Agentti A.** Viimeisin vienti ennen yötä: `build/gorbave.exe` 12.12. klo 00.15. Yön vienti: katso alla (päivitetään viennin jälkeen). Koko sarja ajetaan commitille `0ac9c2ce` testikopiossa; tulos alla.

## Tehty
- **Korkea istuin poistettu** (et pitänyt siitä). Tilalla r4:ssä kaksi ideaa yhdessä:
- **The Delver** (Crystal Wyrm, oma Meshy-mallisi): uusi jättiläinen kaupungin alla. Se uiskentelee paljaan lattian alla, kuulee askeleesi (kivellä vain 35 %), nousee lattiasta (0,95 s varoitus: halkeamat, pöly, kalina), puree, iskee ja sukeltaa. Rakennettua kiveä (sisätilat, piha, vesi) se ei läpäise. Syö impit ja golemit, jotka kuulee tappelevan. Ensimmäisellä kerralla se näyttäytyy edessäsi ja sukeltaa pois.
- **Kolme koetusta:** Seal of the Hammer (työpaja, koetuskivet raskailla iskuilla), Seal of the Quiet Step (pyhäkkö, kuuntelulaatat, nimialttari), Seal of the Third Ruler (valtaistuinsali, riimukivet järjestyksessä pick, hammer, faceless). Jokainen sinetti: 50 XP + 1 taitopiste, ja herättää Delverin lisää.
- **Holvi** aukeaa kolmella sinetillä; avaaja on perijä (vartijat polvistuvat, liittolaisia). **Syvyyssinetti** holvissa sulkee syvyyden (Delver ei nouse enää); toinen loppu on Delverin tappo.
- **Sanakivi:** nukkuvan vartijan selästä hiipien (vartija kuolee, kivi hiljentää muita).
- **Kätköt kiveen rakennettuina:** irtokivi reunan reliefin alla, jättäneiden merkki nimilistan alla (vaatii listan lukemisen), viemärilaatta pihalla, impien saalis.
- **r5 Tornin kuiskaus:** alhaalla pimeässä kirottujen lähellä kuulet kuiskauksia ja näet haamu-kirottuja; valo ja ylemmät kerrokset rauhoittavat. Eivät vahingoita.
- **r6:** proppitarkistus tarkistaa nyt ulkomaailman korkeuskentän (192 -> 109 löydöstä, loput pieniä).

## Kokeile (noin 30 min)
Kävele r4:ssä paljaalla lattialla (Delver), hiivi kivilattiaa pitkin, tee kolme koetusta, avaa holvi, käännä syvyyssinetti. r5:ssä seiso pimeässä tornin juurella.

## En voinut tarkistaa
Delverin tuntuma ja reiluus, äänet (synteettisiä), koetusten vaikeus, haamujen luettavuus, kuvat vain kehittäjäkulmista.

## Odottaa vahvistusta
Ei F8-merkintöjä tästä erästä. Kysymykset: `docs/core/kysymykset.md` 51–55.

## Testit
Uusi `tests/fast/test_heir_trials.gd` (4/4), r5-läpipeluu läpi (263 s, 0 virhettä). Koko sarja: katso alla.
