# Kykyjärjestelmän suunnitelma (docs/plans/evolution/suunnitelma_kyvyt.md)

Laadittu yötyön aikana 7.12.2026. Pohjana: `docs/core/pelin_suunta.md` (P3 kasvu tekemällä, P4 maailma kertoo, P5 reilu pelko), `docs/core/kehityssuunnitelma_20h.md` (M3 kasvu, Q14 tieto ja muisti), `data/skills.json` (nykyinen taitomalli) ja `actors/player/player.gd` (taitojen käyttö).

Tämä on suunnitteludokumentti: se saa sisältää sisältötietoa. Chattiin, raportteihin ja commit-viesteihin ei sisältönimiä.

---

## 1. Nykytila

Taidot on määritelty `data/skills.json`:ssa. Jokaisella taidolla on:

- `type`: `passive` (kaikki nykyiset taidot ovat passiivisia)
- `start`: onko lähtötaito
- `max_level`: enimmäistaso (useimmiten 10)
- `desc`: kuvaus pelaajalle
- `unlock`: ehto (`counter` + `gte`) — taito avataan kun pelaaja on tehnyt jotain tarpeeksi monta kertaa
- `mastery`: mitä lasketaan osaamiseen (`counter`-avain + kerroin)
- `mastery_scale`: kuinka nopeasti osaaminen kertyy
- `effects`: tilastomuutokset (esim. `damage_mult`, `noise_mult_sneak`, `max_stamina_add`)

Taitoja avataan taitopisteillä (yksi per taso, `run.progression.skill_points`). Aktiiviset taidot laukaistaan syötteestä (`skill_1`, `skill_2`, `skill_3`) ja maksavat MP:tä (`vitals.mp`, `run.skills.mp_cost(id, base_mp)` — hinta halpenee osaamisen myötä). Arviointi (Appraisal) on passiivinen taito joka maksaa MP:tä käytettäessä.

Puutteita nykytilassa:
- Kaikki taidot ovat passiivisia; aktiivisia kykyjä on vain syöte-laukaisuiset iskut (tuulahdus, raskas isku, väijytys) joilla ei ole taitotasoa.
- Ei taitopuuta tai haarautumista: taidot ovat riippumattomia toisistaan.
- Ei "yhdistymiä" (combinations) — kaksi taitoa ei vahvista toistaan.
- Tietokirja (Q14) puuttuu: Arvioinnin tulokset eivät kertyä pelaajan muistiin.
- Ei myöhäisen pelin tason 10 taitoja (suunniteltu M3.6:ssa).
- Piilotettuja taitoja on vain 4 (tavoite noin kolmasosa, kehityssuunnitelma 2.2).

---

## 2. Suunnitteluperiaatteet

Seuraa `docs/core/pelin_suunta.md`:n pilareita:

- **P3 Kasvu tekemällä:** taidon täytyy tuntua kädessä heti, ei vain luvuissa. Osa taidoista on outoja; arvo selviää myöhemmin. Ehdot löydettävissä vahingossa.
- **P4 Maailma kertoo:** ei tekstiseiniä, ei opasteita. Taitojen kuvaukset lyhyitä ja maailmaan sopivia.
- **P5 Reilu pelko:** jokainen aktiivinen kyky on ennakkoon varoitettu ja väistettävissä.
- **P6 Valta ilman RTS:ää:** ei seuraajia, ei yksiköiden komentamista.
- **P7 Yhtenäinen tyyli:** jokaisella kyvyllä luettava efekti, ääni ja animaatio.

---

## 3. Taitotyypit

### 3.1 Passiiviset taidot

Aina päällä, eivät maksa MP:tä. Muokkaavat tilastoja ja käyttäytymistä (esim. melun hiljeneminen hiiviskelyssä, vahinkokerroin, maksimi-MP). Tason nousu vahvistaa vaikutusta lineaarisesti (`scale_per_level`).

### 3.2 Aktiiviset taidot

Laukaistaan syötteestä (`skill_1`–`skill_3`), maksavat MP:tä, sisältävät tuulahdusajan (`windup`) ja ennakon (`telegraph`) jotka pelaaja lukee ja väistää. Vaikuttavat vain käyttäjään ja kohteeseen — ei aluevaikutuksia jotka rikkovat P5:tä.

### 3.3 Piilotetut taidot

Ei näy valikossa ennen avaamista. Avautuvat yllättävistä ehdoista (esim. "käy vedessä 10 kertaa", "syo raatoa 5 kertaa", "ole hiljaa 5 min putkeen"). Kuvausta ei näy ennen avaamista. Tavoite: noin kolmasosa kaikista taidoista piilotettuja (kehityssuunnitelma 2.2).

---

## 4. Taitojen eteneminen

1. **Lukittu:** ei näy valikossa, ei vaikutusta.
2. **Avattu:** näkyy valikossa, taso 1, perusvaikutus.
3. **Tason nousu:** taitopisteellä (+1 taso, vahvempi vaikutus).
4. **Osaaminen (mastery):** kertyy käytöstä (`mastery`-ehdon mukaan). Taso 10 = mestaritaso, erillinen viesti pelaajalle.
5. **Yhdistymä:** kaksi tai useampi mestaritasoinen taito synnyttää uuden käyttötavan (esim. hiiviskely + raskas isku = äänetön syöksy). Yhdistymiä on harvoin, ja ne kertovat pelaajalle vasta kun molemmat taidot on mestaroitu.

---

## 5. Evoluutiomuotojen ja taitojen yhteys (M3.2)

Jokaisella evoluutiohaaralla on **tunnusmekaniikka**, ei pelkkä statsipäivitys. Haaran muodot syventävät samaa mekaniikkaa:

- **Voima:** työntäminen, murskaaminen, rakojen avaaminen. Taidot: raskaan iskun voimistuminen, kaatumiskestävyys, ympäristön käyttö taistelussa.
- **Varjo:** pimeään sulautuminen, takaa iskeminen. Taidot: hiiviskelyn melun pienentäminen, väijytys, pimeässä näkeminen.
- **Itiöt:** myrkky, sienten kasvatus, raatojen hyödyntäminen. Taidot: myrkyllinen ilma, raadosta parantuminen, sienten varoitusmerkit.
- **Suomut:** uinti, sukellus, kuumuuden sieto. Taidot: sukellusaika, uimavauhti, kuumuuden kesto.
- **Kaivaja:** lyhyt kaivautuminen, ahtaat reitit. Taidot: maahan uppoutuminen, ahtaasta läpäisy, maasta nousu.

Jokaisen haaran on oltava pelattavissa loppuun asti: jokainen tason 4 muoto pystyy kohtaamaan finaalin omalla tavallaan (kehityssuunnitelma M3.7).

---

## 6. Myöhäisen pelin taidot (M3.6)

Tason 10 taidot antavat keinoja legendaarisia uhkia vastaan ilman, että ne kumoavat oveluuden:

- Pidempi Arviointi: paljastaa rutiinin tai heikon hetken.
- Kiipeäminen: uusia reittejä korkeisiin paikkoihin.
- Äänen ja hajun hallinta: vihollisen havaintokantaman pienentäminen.
- Yhdistymät: kaksi mestaritason taitoa synergiana.

Nämä ovat vaihtoehtoja, ei pakollisia: pelaaja pärjää ilman niitäkin oveluudella.

---

## 7. Tietokirja (Q14, kehityssuunnitelma luku 4b)

Arvioinnin tulokset kertyvät pelaajan tietokirjaan: lajit, tavat, heikkoudet, paikat, tarinalöydöt. Pelaajan oppiminen näkyy ja palkitsee tutkimuksen.

Säännöt:
- Kirjaan tulee vain sitä, mitä pelaaja on itse havainnut (Arviointi-tasolla 3+ paljastaa uusia tietoja).
- Ei spoilaa mitään etukäteen.
- Noir-UI: lyhyet merkkaukset, ei pitkiä selityksiä.
- Tieto säilyy kuoleman yli (maailma on pysyvä, P2).

---

## 8. MP-järjestelmä

`Vitals` sisältää `max_mp` ja `mp_regen`. MP palautuu ajan myötä (`vitals.tick`). Aktiiviset taidot ja Arviointi kuluttavat MP:tä. Taitotaso alentaa MP-kustannusta (`mp_cost`). MP:n puute antaa viestin "[Not enough MP.]" eikä taitoa voi käyttää.

MP on tarkoitettu harvoihin, harkittuihin käyttöihin — ei jatkuvaan spammaamiseen. Ensimmäinen Arviointi vie kaikki MP (käyttäjän linja 25.11.).

---

## 9. Toteutus (M3, M3.6, Q14)

### 9.1 Tietomalli (data/skills.json)

Lisää kentät olemassa olevaan malliin:

```json
"taito_id": {
  "type": "passive" | "active",
  "hidden": false,
  "start": false,
  "max_level": 10,
  "desc": "...",
  "unlock": { "counter": "...", "gte": N },
  "mastery": { "counter": "...", "scale": 1.0 },
  "mastery_scale": 3.0,
  "effects": { "stat": value },
  "active": {
    "mp_cost": 10,
    "windup": 0.6,
    "telegraph": 0.3,
    "input": "skill_1"
  },
  "combo_with": ["toinen_taito"],
  "combo_effect": "..."
}
```

### 9.2 Koodimuutokset

- `actors/player/player.gd`: aktiivisten taitojen tuulahdus ja ennakko (`_begin_telegraph` jo olemassa, laajennetaan taitokohtaisesti), MP-kustannus, yhdistymien tarkistus.
- `core/skills.gd` (tai vastaava): taitojen omistaminen, tasot, osaaminen, yhdistymien laskenta.
- Tietokirja: uusi tietorakenne pelaajan havainnoille (`data/knowledge.json` tai vastaava), Arviointi tallentaa sinne.

### 9.3 Aikataulu

- Ensin aloitusalueelle (r1): 10–12 uutta taitoa, joista osa piilotettuja (M1.3).
- Sitten muut alueet hyväksynnän jälkeen (M3.2).
- Myöhäisen pelin tason 10 taidot ja yhdistymät M3.6:ssa.
- Tietokirja Q14:n mukaisesti.

---

## 10. Hyväksymisehdot

- Jokaisella evoluutiohaaralla on tunnusmekaniikka pelattavana.
- Noin kolmasosa taidoista piilotettuja.
- Tason 10 taitoja on olemassa, mutta ne eivät ole pakollisia voittoon.
- Tietokirjaan kertyy vain havaittua.
- Kaikilla aktiivisilla kyvyllä on luettava ennakko ja väistettävyys (P5).
- Nopeat testit menevät läpi; pelattavuus käyttäjän pelitestattavissa.

