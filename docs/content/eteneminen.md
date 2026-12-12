# Evoluutiot, taidot ja tasapainotus

Siirretty data/CLAUDE.md:stä sellaisenaan 12.12.2026 (siivous). Nämä ovat sisällön sääntöjä: lue tämä ennen kuin muutat seuraavia: `evolutions.json`, `skills.json`, `balance.json`, evoluutioiden ulkoasu.

## Evoluutiopuu
- Lähtömuoto on heikko goblin. Puu on nyt 4 tasoa (0–3) ja 10 muotoa. Alkuperäinen tavoite oli 6–8 muotoa, ja ylitys on hyväksytty, kunnes toisin päätetään (ks. CLAUDE.md Avoimet tehtävät). Joka tasolla 2–4 vaihtoehtoa; vähintään yksi haara koko puussa on piilotettu ja vaatii epätavallisen pelityylin.
- Haarat edustavat selvästi eri arkkityyppejä (lihasvoima, oveluus ja varjot, taika, outo tai mutatoitunut ovat vain esimerkkejä). Älä tee yhtään haaraa ylivoimaisesti parhaaksi; peli on voitettava usealla reitillä.
- **Ulkoasu:** suunnittele evoluutiot saatavilla olevien assettien mukaan. Varhaiset muodot käyttävät samaa riggattua mallia, jonka kokoa, mittasuhteita, väriä, materiaalia ja kiinnitettyjä lisäosia muutetaan; myöhäiset muodot voivat vaihtaa mallia. Jokaisen muodon on näytettävä selvästi erilaiselta. Goblin-teemaa saa venyttää.
- Evoluution data viittaa ulkoasuresurssiin (malli, materiaali, lisäosat, skaala) ja antaa 1–2 lajitaitoa.

## Taidot
- Tavoite noin 30–40 taitoa, joista noin kolmasosa piilotettuja (nyt 38, 4 piilotettua). Jokaisella taidolla on selkeä vaikutus, jonka pelaaja tuntee heti.
- Toistolla avautuvien taitojen ehtojen on oltava sellaisia, että utelias pelaaja voi löytää ne vahingossa. Osa taidoista saa olla outoja tai "huonoja" (esim. vain vahinkoa ottamalla kehittyviä).
- Yhdistyvät taidot: `merge`-kenttä (ehtona esim. kahden taidon taso).

## Tasapainotus
- Edistymistä on hidastettu (24.11.2026, käyttäjän linja): ensimmäiseen evoluutioon tarvitaan taso 20 ja noin 2000 XP (`balance.json` `progression`: `xp_base` 23, `xp_growth` 1,15), tasokohtainen statikasvu on 9/19 vanhasta (`stat_level_scale`, taso 20 = vanha taso 10) ja taitopisteitä tulee yksi per taso (`skill_points_num`/`skill_points_den` = 1/1). Evoluutioiden tasokatot ovat 20, 24, 32 ja 40. Ensimmäisen evoluution ajoitus on siis selvästi pidempi kuin aiempi 8–12 min; säädä käyrää `xp_base`/`xp_growth`-arvoilla.
- Kaikki säädöt `balance.json`:iin; tarkista bottiajolla, ettei muutos rikkonut muuta.
