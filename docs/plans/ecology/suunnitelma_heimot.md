# Suunnitelma: heimopesät r2, r3 ja r5, luolan goblinien korvaus (3.12.2026)

Käyttäjän päätökset 3.12.2026 (chat). Toteutus vaiheittain, kukin vaihe oma commit. Spoilerit sallittu tässä tiedostossa.

## Päätökset
1. **Elder Spider siirtyy r5:ltä r2:lle**, ja r2:sta tehdään hämähäkkien ultimaattinen heimopesä: laaja hierarkia, hämähäkit näkyvät koko alueella.
2. **Glowing Widow jää r2:lle kuningattareksi**, jolla on oma siipi. Elder on emo. **Widow'n tappaminen herättää Elderin ja raivostuttaa sen.**
3. **Vaikeus "reunat ensin":** yläkerroksen reunoilla heikot ja pienet, syvemmällä hierarkia kovenee; Elderin ja Widow'n salit ovat loppupelin kohteita (näytös III). Alueen läpi pääsee hiipimällä.
4. **Muut hämähäkit pysyvät muualla** (r1:n yksittäiset, r3:n hämähäkkiheimo). r3:n hämähäkkiheimo siirtyy pois alueen keskisalista luoteisnurkkaan.
5. **Golem-heimon pieni vartio r2:lle** r4:n rajalle. Suhde hämähäkkeihin on jännitteinen (ei sotaa). **Jos pelaaja tuo hämähäkkejä vartion luo, golemit suuttuvat sekä hämähäkeille että pelaajalle ja hyökkäävät ensin hämähäkkien kimppuun** (tunnistavat ne vihollisiksi naapurireviirien vuoksi).
6. **Taikahämähäkit ovat erityisiä** (käyttäjän nimet malleille): `spider_magic_1` (siniset viivat; lajit web_spider ja glow_spider) osaa pienen siistin kyvyn, esimerkiksi teleportin. `spider_magic_2` (paljon kultaa; laji shade_spider) on erittäin vaarallinen ja erikoinen: teleportti ja ehkä psykologinen kyky. Kyvyt työstetään myöhemmin; sijoittelussa magic_1 on harvinainen erikoisuus (1 per siirtokunta) ja magic_2 harvinainen eliitti vain syvällä.
7. **r3:n liskoheimo isoksi** r2:n laajuuden mallilla: **r3:lle lisätään tiloja** (18 -> noin 24), ja heimo kattaa eteläpuoliskon.
8. **r5 = kirottujen goblinien torni** (korvaa aiemman rintamaidean, ei konfliktia sisääntulossa). Pelaaja näkee siellä ensimmäistä kertaa muita goblineja ja saa tietää juuristaan: kirous ja legenda. Lisäksi joku muu legenda on joskus joutunut kaivoon ja jättänyt jälkensä. **Osa kirotuista puhuu** (vaatii dialogijärjestelmän, CLAUDE.md kohta 9 tehtävä 1a). **Tarinatekstit näytetään käyttäjälle luonnoksina ennen käyttöönottoa** (tarina on käyttäjän käsikirjoitus, `docs/core/story.md`).
9. **Muut luolan goblinit korvataan muilla lajeilla**, jotta tarina pysyy johdonmukaisena: r1 (Little Goblin -pesä, örkkivartija, tulisijan Ember Goblin), r3 (Crystal Goblin -pesä ja kulkijat), r4 (Crystal Goblin -kulkijat, Ember Goblin -halkeamapesä). Ulkomaailman (r6) Ember Goblin säilyy (kekäleiden heimo asuu ulkona). **Agentti ehdottaa korvaavat lajit ensin, käyttäjä hyväksyy.**

## r2: hämähäkkien heimopesä (toteutus 1)
Kerrokset: yläkäytävät (noin y 16; sisäänkäynti r1:stä lännessä) ja syvä alakerros (y 6 ... -6). Suunta ylhäältä alas = reunoilta ytimeen.

| Taso | Tilat | Asukkaat |
|---|---|---|
| 1 Reunat | A, W, P, Q, U, R (keskikuilu) | kulkijat: Little Cellar Spider, Slag Spider, Scratcher; P:n kolo (n2, Slag Spider, johtajana Web Spider 50 %) |
| 2 Siirtokunnat (3) | pohjoinen H (J, K), itäinen F (N, S), läntinen Q:n alla X:n suulla -> sijoitus: pohjoinen H, itäinen F, läntinen B | kussakin **Reaver Spider** (soturi) + Rock Spider -vartijat + yksi Web Spider (magic_1) + Gloom Crawler / Slag Spider |
| 3 Hovi | C (munat), D (ruokavarasto), T | Brood Warden -hoitajat, nuoret, Glow Spider -kerääjät (magic_1) |
| 4a Emo | L (The Mound Hall) | **Elder Spider**, henkivartijat Rock Spider x2, Shade Spider x1 (magic_2) |
| 4b Kuningatar | X (Fallen Vault) + M (Husk Pit) | **Glowing Widow**, Shade Spider x1, Web Spider x1; M: vartijat |
| Golemvartio | I (Twin Watch, r4:n rajalla) | Moss Golem (earth_golem) + Young Golem x2, kivikehä |

Toteutus heimojärjestelmällä (`data/tribes.json` r2): Elderin heimo (giant), Widow'n heimo (giant), golemvartio (`leader_species`). Uusi kammiorooli `colony` (siirtokunta: pesän ilme ja vartioivat asukkaat). Widow'n kuolema -> Elder herää ja raivostuu (koodi). Golemvartio: hämähäkki, joka jahtaa pelaajaa vartion säteellä, suututtaa vartion (kohteena ensin hämähäkit, sitten pelaaja).

## r3: liskoheimo (toteutus 2)

**Uusi asettelu 8.12.2026:** Hydra siirtyi keskussaliin N. P, S ja V ovat siirtokuntia, W ja Y sivukammioita, A:ssa kaksi Crest-vartijaa ja kaksi panssaroitua vartijaa. L:ssä on imppien pesä; vanhat eteläiset kammioyhteydet jäävät imppien reviiriksi. Itäinen ohitus yhdistää sisääntulon ja ulosmenon kohtaamisten ohi; itsenäiset reunakulkijat G ja I tarjoavat kevyitä taisteluita. Alla oleva 3.12. kuvaus on historiaa.
Abyss Hydra on heimon pää (A). Laajennus: 6 uutta tilaa eteläpuoliskolle, heimo noin 10 tilaan: Hydran sali (henkivartijat Stone-Shelled Lizard), 3 pesää Crest Lizard -sotureineen, muninta-alue, nuoret, kerääjät, tähystys. Hämähäkkiheimo luoteisnurkkaan (Q, H, J). Liskolajeja vain 3; `Reptile_base.glb` (B:n luovutus) mahdollinen neljäs.
**Toteutettu 3.12.:** 6 uutta tilaa etelään (B Basking Ring, C Scale Posts, D Watch Horns, F Warm Sand Disc, L Brood Spires, U Shed Lines; `spaces.json` `ext`), r3:lla 24 tilaa. Heimo 10 tilassa: A (Hydra + Stone-Shelled x2), siirtokunnat B, C, D (kussakin Crest Lizard -soturi; D tähystää itään imppien suuntaan), nuoret V, L, F, vartijat W, kerääjät Y, U; noin 28 liskoa. Hämähäkkiheimo siirretty: sisin Q, vartijat H, nuoret J, kerääjät E. Kulkija w6 siirretty F -> Y. Testi `tests/slow/test_lizard_tribe.gd`. Kaikki uudet yhteydet kävellen kuljettavia (`debug/runs/room_reach.tscn -- r3`); vanhat huomiot M ja W (tilapisteen valinta, lattiapisteet saavutettavissa) ennallaan.

## r5: kirottujen torni (toteutus 3, suunnitelma hyväksytettävä)
Elder ja r5:n hämähäkkiheimo poistuvat jo vaiheessa 1. Tornin sisältö, kirottujen lajit ja tarinalöydöt suunnitellaan ja näytetään käyttäjälle ennen toteutusta.

## Goblinien korvaus (toteutus 4)
- Käyttäjä hylkäsi rotat (3.12.). **r1:lle uusi ryhmittymä: epäkuolleet (Undead).** Tarinassa ne ovat **vanhoja kuolleita**: tuntemattomia, luolassa kauan sitten kuolleita (eivät kuiluun heitettyjä goblineja); tarina selviää myöhemmin, agentti ei kirjoita sitä oma-aloitteisesti.
- **Luolassa epäkuolleet keskittyvät r1:lle.** Ulkomaailmassa voisi myöhemmin olla iso kampanja niitä vastaan (näytös II, idea; ei toteuteta nyt, kirjattu `docs/core/ideas.md`).
- **Mallit: KayKit Skeletons (CC0, `assets/_library/kaykit/KayKit-Character-Pack-Skeletons-1.0`) ensin**: Minion, Warrior, Rogue, Mage + aseet; käyttäjä voi korvata omilla myöhemmin. Tyylin sopivuus tarkistetaan kuvasta ennen käyttöönottoa.
- Hierarkia r1:llä: kätyrit (Minion) pesän joukkona ja kulkijoina, soturi (Warrior) pesän vartijana, vaanija (Rogue) ja taikoja (Mage) harvinaisempina.
- **Toteutettu 3.12.:** ryhmittymä `undead` ("The Old Dead", tavoite defend; sota hämähäkkejä, hearthia, demoneja, liskoja ja ihmisiä vastaan). Lajit: `rattling_skeleton` (Minion, n1:n laji ja kulkijat w1, w10, w3; Little Goblinin arvot), `helmed_skeleton` (Warrior, kirves ja kilpi; pesän vartija `cast.guard`, örkin arvot), `robed_skeleton` (Mage, sauva; `cast.hearth` 25 %), `hooded_skeleton` (Rogue, kaksi terää; kulkija w4), `grave_lich` (käyttäjän nekromanttimalli; n1:n johtaja 30 %). Mallit: KayKitin omat animaatiot (`Walking_D_Skeletons`, `Death_C_Skeletons` jne.), aseet luihin `handslot.r/l` (`tools/prep_undead.gd`). Eivät puhu. Lähtöpeto `rattling_skeleton` on `balance.json` size_limits -poikkeuksissa kuten Little Goblin. Aloitusopastus (`danger_species` brood_warden) ennallaan, `test_start_guide` läpi.
- **Avoimet:** KayKit-hahmot ovat sarjakuvamaisia (iso pää) ja poikkeavat pelin semirealistisesta tyylistä; käyttäjä voi korvata omilla malleilla. Pesä käyttää yhä leirityyliä (teltat ja tulet, `den: sprawl`); epäkuolleille oma pesätyyli (hauta, luut) on jatkotyö. Little Goblin (`test_enemy`) jää dataan testien yleislajiksi.
- **r3 ja r4 (toteutettu 3.12., käyttäjä hyväksyi imppien käytön):** goblinien tilalle uusi ryhmittymä **demonit (`demons`, "Ashen Brood")** vanhalla imp-mallilla (aiempi Ember Goblinin malli): `crystal_imp` (Crystal Imp, sininen sävy, r3:n pesä P:ssä ja kulkijat, r4:n kulkijat), `cinder_imp` (Cinder Imp, hiillossävy, r4:n halkeamapesä D:ssä) ja johtaja `ash_fiend` (Ash Fiend, iso imp, r4:n pesän johtaja 50 %). Suhteet kopioitu hearthilta (sota hämähäkkejä ja liskoja vastaan, kauppa golemien kanssa) + sota hearthia vastaan. Ei puhu (`communicates: false`). Vanhat lajit `crystal_goblin` ja `ember_goblin` jäävät dataan (ember_goblin r6:lla ja r1:n tulisijalla kunnes epäkuolleet tulevat).
- **Käyttäjä 3.12.: demoneista voisi tehdä isomman ryhmittymän, mutta se voisi olla luolan ulkopuolella.** Luolassa vain pieni etuvartio (r3, r4); iso demoniryhmittymä ulkomaailmaan on idea (`docs/core/ideas.md`), ei toteuteta nyt.

