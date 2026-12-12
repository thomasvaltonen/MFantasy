"""Assettien käyttöauditointi: etsii gitissä olevat assetit (assets/, ei _source eikä _unused), joihin ei viitata koodissa tai datassa.
Käyttö:
  python tools/audit_assets.py            # luettelo käyttämättömistä (ryhmittäin)
  python tools/audit_assets.py --write    # kirjoittaa assets/_unused/KARTOITUS.md:n generoidun osan (perustelu per assetti)
  python tools/audit_assets.py --check    # virhe (exit 1), jos käyttämätön assetti puuttuu KARTOITUS.md:stä
Menetelmä: tiedoston nimi, polku tai (kuvakkeille, äänille) tunnus esiintyy tekstissä (gd, tscn, tres, json, cfg, gdshader, py, js, gltf/glb/fbx-binäärit).
Rajoite: nimen rakentaminen ajossa (esim. `load_%d.png`) ei näy; tällaiset tiedostot lisätään KNOWN_DYNAMIC-listaan.
Perustelu annetaan polun säännöllä (REASONS); oletus on 'ei viittausta'. Käsin kirjoitettu osa KARTOITUS.md:ssä (otsikon '## Käsin kirjoitettu' alla) säilyy."""
import collections
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)
DOC = "assets/_unused/KARTOITUS.md"
MARK = "<!-- GENEROITU: tools/audit_assets.py --write; älä muokkaa käsin tämän rivin alapuolella -->"
TEXT_EXT = (".gd", ".tscn", ".tres", ".json", ".cfg", ".godot", ".gdshader", ".py", ".js", ".res", ".gltf", ".mtl", ".scn", ".glb", ".fbx", ".material")
KNOWN_DYNAMIC = [r"^assets/ui/loading/load_\d+\.png$", r"^assets/city_lite/dwarf_\w+\.glb$", r"^assets/props_meshy/dwarf_(ruined_\w+?|stone_rubble)(_Image_\d+)?\.(glb|jpg)$"]   # ladataan nimenrakennuksella (ui/loading_screen.gd)
REASONS = [
    (r"^assets/audio/sfx/owner/", "Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/audio/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille."),
    (r"^assets/props_meshy/", "Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4)."),
    (r"^assets/Icons/Generated_Owner/", "Meshy-kuvakearkki, josta taitoikonit on leikattu (`tools/assets/slice_skill_icons.py`); lähde säilytetään uusintaleikkausta varten."),
    (r"^assets/Icons/", "Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille."),
    (r"^assets/ui/skill_icons/", "Varakuva: ei kartoitettu millekään taidolle (`data/skill_icons.json`); käyttäjän Meshy-arkeista leikattu ylijäämä."),
    (r"^assets/monsters/.*(Normal|ORM|Emissive)", "Mallin lisätekstuuri (normaali-, ORM- tai emissiivinen kartta), jota käytössä oleva materiaali ei käytä (tyylioppaan mukaan mattapinta ilman kuvakarttoja)."),
    (r"^assets/(village_kit|props|cemetery)/", "Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä."),
    (r"^assets/glTF/", "Luonnonpaketin tekstuuri, joka ei kuulu käytössä oleviin malleihin (ulkoalueen puut ovat nykyään Meshy-malleja)."),
    (r"^assets/generated/", "Tekoälymallin lähdekuva tai vanha versio: korvattu myöhemmällä mallilla (`data/generated.json` `superseded`)."),
    (r"^assets/(converted|goblin)/", "Vanha malli- tai tekstuuriversio: korvattu tuodulla ja käsitellyllä mallilla."),
    (r"^assets/Harpy\.fbx", "Käyttämätön FBX-malli: tekstuurit puuttuvat eikä lajia ole kytketty."),
    (r"^assets/Universal Animation Library", "Animaatiokirjaston muu tiedostomuoto/versio; käytössä on Godot-versio (`UAL1_Standard.glb`, `UAL2_Standard.glb`)."),
]
DEFAULT_REASON = "Ei viittausta koodissa tai datassa (automaattitarkistus). Tarkista ennen poistoa; jos tarpeeton, siirrä `assets/_unused/`-kansioon."


def tracked():
    out = subprocess.run(["git", "ls-files"], capture_output=True, text=True, encoding="utf-8", errors="replace").stdout.split("\n")
    return [f for f in out if f]


def find_unused():
    files = tracked()
    assets = [f for f in files if f.startswith("assets/") and not f.startswith(("assets/_source/", "assets/_unused/")) and not f.endswith((".import", ".uid", ".md", ".txt", ".gdignore"))]
    parts = []
    for f in files:
        if f.startswith(("assets/_source/", "assets/_unused/", "docs/", "debug/output/")):
            continue
        if f.endswith(TEXT_EXT) and os.path.getsize(f) < 80e6:
            try:
                parts.append(open(f, encoding="utf-8", errors="replace").read())
            except OSError:
                pass
    big = "\n".join(parts)
    tokens = set(re.split(r"[\s\"'/\\()=,;:<>{}\[\]%]+", big))   # nopea jäsenyystesti (substring-haku 50 Mt:n tekstistä kesti minuutteja)
    # Viitattujen mallien stemmit: mallin materiaalitekstuuri (necromancer_cauldron_normal.jpg jne.) on käytössä,
    # kun kuvan stemmi alkaa viitatun mallin stemmalla ja alaviivalla.
    ref_stems = {os.path.splitext(t)[0] for t in tokens if t.endswith((".glb", ".gltf"))}
    sidecar = re.compile(r"^(.*)_Image_\d+\.(jpg|png|webp)$")
    ids = set(re.findall(r'"([A-Za-z0-9_\-]+)"', big))
    unused = []
    for f in assets:
        if any(re.match(p, f) for p in KNOWN_DYNAMIC):
            continue
        base = os.path.basename(f)
        stem = os.path.splitext(base)[0]
        if any(stem == rs or stem.startswith(rs + "_") for rs in ref_stems):
            continue
        sm = sidecar.match(f)
        if sm and (os.path.exists(sm.group(1) + ".glb") or os.path.exists(sm.group(1) + ".gltf")) and (os.path.basename(sm.group(1)) in tokens or (os.path.basename(sm.group(1)) + ".glb") in tokens):
            continue
        if base in tokens or (len(stem) >= 4 and stem in tokens) or f in big:
            continue
        if f.startswith("assets/audio/"):
            m = re.match(r"(.+?)_\d+_", stem)
            if (m.group(1) if m else stem) in ids:
                continue
        unused.append(f)
    return unused


def reason(f):
    for pat, why in REASONS:
        if re.search(pat, f):
            return why
    return DEFAULT_REASON


def table(unused):
    groups = collections.defaultdict(list)
    for f in unused:
        groups[os.path.dirname(f)].append(f)
    lines = []
    for g in sorted(groups):
        lines.append("\n### %s (%d tiedostoa)\n" % (g, len(groups[g])))
        lines.append("| Tiedosto | Koko | Perustelu |")
        lines.append("|---|---|---|")
        for f in sorted(groups[g]):
            lines.append("| `%s` | %.1f Mt | %s |" % (f, os.path.getsize(f) / 1e6 if os.path.exists(f) else 0, reason(f)))
    return "\n".join(lines)


def main():
    unused = find_unused()
    if "--check" in sys.argv:
        doc = open(DOC, encoding="utf-8").read() if os.path.exists(DOC) else ""
        missing = [f for f in unused if "`%s`" % f not in doc]
        for f in missing:
            print("PUUTTUU KARTOITUKSESTA:", f)
        print("käyttämättömiä %d, kartoituksesta puuttuu %d" % (len(unused), len(missing)))
        sys.exit(1 if missing else 0)
    if "--write" in sys.argv:
        head = open(DOC, encoding="utf-8").read().split(MARK)[0] if os.path.exists(DOC) else "# Käyttämättömät assetit\n"
        body = "%s\n\n## Pelissä käyttämättömät assetit, jotka ovat vielä `assets/`-kansiossa (automaattinen luettelo %s)\n\nYhteensä %d tiedostoa, %.0f Mt. Perustelut tulevat säännöistä tiedostossa `tools/audit_assets.py` (`REASONS`); tarkenna sääntöä, jos perustelu on epätarkka.\n%s\n" % (
            MARK, subprocess.run(["git", "log", "-1", "--format=%cd", "--date=short"], capture_output=True, text=True).stdout.strip(), len(unused), sum(os.path.getsize(f) for f in unused if os.path.exists(f)) / 1e6, table(unused))
        open(DOC, "w", encoding="utf-8", newline="\n").write(head.rstrip() + "\n\n" + body)
        print("kirjoitettu", DOC, len(unused), "tiedostoa")
        return
    for f in unused:
        print(f)
    print("käyttämättömiä:", len(unused))


if __name__ == "__main__":
    main()
