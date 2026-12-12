# Tarina, dialogi ja äänet

Siirretty data/CLAUDE.md:stä sellaisenaan 12.12.2026 (siivous). Nämä ovat sisällön sääntöjä: lue tämä ennen kuin muutat seuraavia: `dialogue.json`, `lore.md`:n juoni, uudet äänet ja `audio.json`.

## Tarina ja dialogi (suunniteltu, ei vielä toteutettu)
- Agentti kirjoittaa juonen, hahmot ja repliikit itse. Juonen runko kirjataan `lore.md`:hen tai omaan tiedostoonsa `data/`-kansioon; repliikit tiedostoon `data/dialogue.json`.
- Jokaisella avainhahmolla on tavoite, joka liittyy hänen ryhmittymänsä tavoitteeseen, ja vähintään yksi valinta, jolla on pysyvä seuraus (maine, suhteet, `WorldState`-liput, mahdollisesti evoluutioehdot). Valinnat 2–3 vaihtoehtoa.
- Juonen paljastukset ovat johdonmukaisia ympäristökerronnan kanssa, ja ympäristö vihjaa niistä etukäteen.
- Repliikit ovat lyhyitä ja sävyltään järjestelmäviestien muodollista tyyliä. Pelaaja on hirviö: hahmojen suhtautuminen riippuu siitä, miltä hän näyttää ja mitä hän on tehnyt. Dialogi reagoi myös sukupolvihistoriaan.
- Pääjuoni ei saa estää vapaata tutkimista eikä sukupolvi-kuolemaa.

## Äänet
- Uusi ääni: nimeä `<tunnus>_<n>_<lisenssi>.<pääte>`, lisää rivi CREDITS.md:hen (tekijä, ID, lisenssi, ✅/⚠️) ja tarvittaessa tapahtumakytkentä `data/audio.json`:iin. Toistuvalle äänelle vähintään 2 variaatiota.
