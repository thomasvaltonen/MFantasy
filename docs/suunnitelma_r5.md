# Suunnitelma: r5 kirottujen torni (luonnos 3.12.2026, odottaa käyttäjän hyväksyntää)

Pohja: `docs/story.md` (karkotetut kekäleet ovat kirottuja, riivattuja ja sekaisin; kirouksen alkuperä auki; pelaajan väri on ennustuksen merkki mutta muistuttaa kirottujen väriä), `docs/suunnitelma_heimot.md` kohta 8 (pelaaja näkee r5:llä ensimmäistä kertaa muita goblineja, saa tietää juuristaan: kirous ja legenda; joku muu legenda on joskus joutunut kaivoon ja jättänyt jälkensä; osa kirotuista puhuu). Kirouksen alkuperää ei ratkaista tässä.

## Rakenne (12 tilaa, kerrokset alhaalta ylös)
| Kerros | Tilat | Asukkaat ja sisältö |
|---|---|---|
| Juuri (sisääntulo r3:lta) | A, B, C, D, E, F | **Riivatut kirotut**: vihamielisiä, sekavia, laumoina; pesä C:ssä (nykyinen golemipesä siirtyy pois tai jää vartioimaan juurta, ks. kysymys 2). Seinissä raapustuksia, joiden merkitys selviää ylempänä. |
| Keskikerros | G, H, M | **Puoliksi selväjärkiset**: eivät hyökkää heti, jos pelaaja ei uhkaa; yksi puhuva (Laskija). Kirottujen luut ja vanhat makuusijat. |
| Yläkerros | I, J, K | **Selväjärkisten viimeinen piiri**: kaksi puhuvaa (Portaiden vartija, Kuiskaaja). Toisen legendan jäljet: kaiverrukset, jotka johtavat ylös, ja tyhjä makuusija huipulla. |

Kammiot yläkerroksiin ovat jo avoin tehtävä (CLAUDE.md 9 kohta 12); tehdään tässä samalla.

## Lajit (uudet, ryhmittymä `cursed`)
- **Cursed Goblin**: goblinin perusmalli sairaalloisella sävyllä, riivattu (aggressiivinen, arvaamaton: välillä pysähtyy, välillä ryntää).
- **Hollow-Eyed Goblin**: sama malli, eri sävy; selväjärkisempi (reviiriään puolustava, ei hyökkää heti).
- Puhuvat yksilöt ovat nimettyjä hahmoja (`dialogue.json` `speakers`), eivät lajeja.
- Ryhmittymä `cursed`: sota epäkuolleita ja hämähäkkejä vastaan, välinpitämätön muihin; suhde pelaajaan riippuu siitä, puhuuko pelaaja vai hyökkääkö.

## Toisen legendan jäljet (ympäristökerronta, havainnot)
1. Juuri: raapustus "same colour" -merkillä (pelaaja tunnistaa oman värinsä).
2. Keskikerros: rivi viiltoja, joka nousee seinää pitkin; joka kerroksessa sama merkki.
3. Huippu: tyhjä makuusija, kaiverrettu kuva hahmosta kuilun suulla ja viimeinen merkki, joka osoittaa ylös ja ulos (vihje uloskäynnistä, ei kerro minne).

## Tekstiluonnokset (englanniksi kuten pelissä; lyhyitä, muodollinen sävy)

**Laskija (The Counter), keskikerros**
- start: "Another one. Down the shaft, into the water, up through the bones. I count them all."
- valinta "Who are you?": "One of the thrown. We were thrown for our colour. Most of us earned the name they gave us."
- valinta "Earned it how?": "The cursed lose themselves. Slowly, then all at once. Listen to the ones below."
- valinta "Your colour is like mine.": "No. Look again. Yours is too bright. The last one that bright did not stay."
- seuraus: laskuri `met_counter`; maine `cursed` +5.

**Portaiden vartija (Stair Keeper), yläkerros**
- start: "Stop. The lucid sleep above. Prove your head is clear."
- valinta "I mean no harm.": "Words are easy. The mad ones say them too. Show me: leave the next one below alive."
  - ehto myöhemmin: jos pelaaja ei ole tappanut kirottuja keskikerroksessa (laskuri), "You kept your word. Go up."
- valinta "Out of my way." -> vartija suuttuu (taistelu), maine `cursed` -20.

**Kuiskaaja (The Whisperer), huippu**
- start: "You came up the marks. Good. Few read them."
- "Long before me, one fell who was not cursed. Bright like you. He did not lose himself."
- "He climbed. He carved. He waited for something, and then he was gone. The marks end at the top."
- valinta "Where did he go?": "Out. Or further in. The marks do not say. He wrote one word: wait."
- valinta "What is the curse?": "We do not know. We only know who throws us down, and who tells them to."
- seuraus: laskuri `heard_legend`; mahdollinen evoluutioehto myöhemmin (ei nyt).

**Riivattujen huudahdukset (ei dialogia, äänet ja tekstitykset harvoin)**
- "Down, down, down." / "Not my colour. Not mine." / "The water remembers."

## Avoimet kysymykset käyttäjälle
1. Hyväksytkö rakenteen ja tekstien sävyn (muuta, poista tai lisää)?
2. r5:n nykyiset asukkaat (golemit, hämähäkit, raapijat): poistetaanko kaikki vai jätetäänkö muutama juurelle?
3. Saako toisen legendan ("Bright like you", "He wrote one word: wait") vihjata ennustukseen, vai pidetäänkö yhteys täysin auki?
4. Kirottujen malli: goblinin perusmalli sävytettynä (ehdotus) vai jokin muu?
