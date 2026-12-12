# Kokoluokat ja tasapaino (luola V5, 28.11.2026)

Mittari: `core/matchup.gd` (oletukset `balance.json` `matchup`, arvauksia), taulukko: `godot --headless --path . debug/runs/matchup_report.tscn`. Mittari ei huomioi liikettä, väistöä taitoina, varusteita eikä maastoa: se näyttää suunnan, ei pelikokemusta. Kokoluokat `monsters.json` `size_class`; rajat `balance.json` `size_limits` (testi `tests/fast/test_size_limits.gd`).

## Täyttyy jo nyt
- Alussa iso ja jättiläinen eivät kaadu (reilu eikä yllätys).
- Alussa pienet ovat voitettavissa; pelaajan kokoiset häviävät reilussa taistelussa (yksi poikkeus).
- Ensimmäisen evoluution kynnyksellä pienet ovat helppoja ja pelaajan kokoiset kaatuvat yllätyksellä.
- Jättiläiset eivät kaadu ensimmäisen eivätkä toisen vaiheen muodoilla.

## Ei täyty (lukuja ei muutettu; päätös käyttäjältä)
1. **Alussa pelaajan kokoinen ei kaadu yllätykselläkään** (yhtä lukuun ottamatta yllätysvoitto 0-31 %). Ehdotus: `combat.sneak_attack_mult` 5 -> 12; mitattu kahdella lajilla noin 86-87 %, muilla 35-40 %.
2. **Yksi aloituslaji on reilussa taistelussa liian helppo** (test_enemy 97 %). Ehdotus: `max_hp` 20 -> 26: reilu 33 %, yllätys 84 %.
3. **Loppupelissä jättiläiset kaatuvat reilussa taistelussa** (crusher L24 yhden 99 %, warlord ja titan kaikki 100 %), vaikka linjan mukaan silloinkin tarvitaan oveluutta. Syy: puolustus pienentää iskut noin neljäsosaan. Ehdotus: jättiläisille hp x6 ja vahinko x4: titan L40 voittaa heikoimman 15 %, muita ei; warlord ei yhtäkään. Vaatii pelitestin.
4. Kaksi isoa lajia (brute, crest_lizard) kaatuu yllätyksellä jo ennen ensimmäistä evoluutiota; ne ovat testin poikkeuksina.

## Päivitys 28.11. (pelitestipalaute)
Yllä olevat luvut ovat vanhoja: yllätyskerroin on nyt 8, vihollisten vahingolla kokoluokkakerroin ja puolustuksen teho puolitettu. Jättiläisten hp-ehdotusta ei ole toteutettu.
