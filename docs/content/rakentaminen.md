# Tyyli, saumat ja sijoittelu

Siirretty data/CLAUDE.md:stä sellaisenaan 12.12.2026 (siivous). Nämä ovat sisällön sääntöjä: lue tämä ennen kuin muutat seuraavia: rakennelmat, maamerkit, `rooms.json`, `cave.look`, minkä tahansa kohteen sijoittelu lattialle.

## Tyyli ja saumat (docs/core/style.md)
- **Siirtymävyöhyke on yleissääntö:** jokaisen rakennelman, pesän, maamerkin ja ison esineen ympärille sijoitetaan irtokiviä, soraa, roskaa, sammalta tai lajille ominaista materiaalia (`world/seams.gd`: `scatter`, `contact_shadow`), ja kosketuskohta tummuu. Uusi rakennelma ilman siirtymävyöhykettä ei ole valmis.
- Rakennetut osat saavat olla osittain kallion sisässä (huoneen perällä sortunut kiviröykkiö, pylväät jatkuvat kattoon). Aarrehuoneet ovat suljettuja palakokoonpanoja pyöristetyn SDF-tyhjän tilan sisällä (`cave.rooms`, reunus 2 m); huoneen sisään ei saa jäädä luolan pintaa (ei kallioröykkiöitä sisällä), ja uusi variaatio lisätään palojen yhdistelmänä `data/rooms.json`:iin.
- Alueen ulkoasu: `cave.look` (väripaletti ja kuvion mittakaava) ottaa käyttöön tyylitellyn luolashaderin (`world/cave_stylized.gdshader`). Aloitusalue on valmis; muille alueille tyyli viedään vasta hyväksynnän jälkeen. Pehmeämpi kohina: `cave.noise` (`amp_small` pieni).
- Jokaisen rakennelmatyypin alkuperä (kuka rakensi ja milloin) kirjataan `lore.md`:hen; saman alkuperän rakennelmat näyttävät samalta ja sijaitsevat samantyyppisissä paikoissa.

## Sijoittelu
- Uusi sijoitettava kohde (esine, pesän osa, rakennelma, maamerkki) merkitään `set_meta("grounded", true)`, jotta sijoittelutesti tarkistaa sen. Käytä `Placement.settle_node` tai `Placement.heights/rest_y/fits` ja korkeusvihjeellistä lattiakyselyä (`floor_near`); älä käytä yhden pisteen korkeutta tai raycastia, älä myöskään ajonaikaisessa sijoittelussa (pudotukset, kasat). Esineet eivät sijoitu pesäalustan reunalle (7,5 m pesästä), koska pinnan meshaus pyöristää jyrkän reunan.
