"""Käännös englanniksi: data/equipment.json (varusteet, nimikkeet, vihjeet). Ajo: python tools/i18n/phase2_equipment.py"""
import json

P = "data/equipment.json"
raw = open(P, "rb").read().decode("utf-8")
nl = "\r\n" if "\r\n" in raw else "\n"
e = json.loads(raw)

ADJ = {"Nahkainen": "Leather", "Luinen": "Bone", "Köysinen": "Rope", "Sammaleinen": "Mossy", "Kaarnainen": "Bark", "Kuparinen": "Copper",
       "Suomuinen": "Scale", "Rautainen": "Iron", "Hämäränvärinen": "Dusk", "Piikikäs": "Spiked", "Jäkäläinen": "Lichen", "Kristallinen": "Crystal",
       "Obsidiaaninen": "Obsidian", "Teräksinen": "Steel", "Tulikivinen": "Ember", "Silkkinen": "Silk"}
MATD = {"Kulunutta nahkaa.": "Worn leather.", "Koottu luista.": "Assembled from bones.", "Punottua köyttä.": "Braided rope.", "Elävää sammalta.": "Living moss.",
        "Kovaa kaarnaa.": "Hard bark.", "Kuparia, jossa on vihreää patinaa.": "Copper with a green patina.", "Suomuja päällekkäin.": "Overlapping scales.",
        "Karkeaa rautaa.": "Rough iron.", "Imee valoa itseensä.": "Absorbs light into itself.", "Piikkejä joka puolella.": "Spikes all around.",
        "Kitkerää jäkälää.": "Bitter lichen.", "Kirkasta kristallia.": "Clear crystal.", "Teräviä lasimaisia särmiä.": "Sharp glassy edges.",
        "Taottua terästä.": "Forged steel.", "Hehkuu himmeästi.": "Glows faintly.", "Hämähäkinseittiä muistuttava silkki.": "Silk like spider web."}
TYPE = {  # suomalainen tyyppisana (nimen loppu) -> (englanti, kuvaus suomeksi -> englanniksi)
    "kypärä": ("Helm", "Suojaa päätä iskuilta.", "Protects the head from blows."),
    "huppu": ("Hood", "Peittää kasvot ja vaimentaa äänet.", "Hides the face and muffles sound."),
    "kruunu": ("Crown", "Painaa päässä mutta terävöittää mielen.", "Heavy on the head, but sharpens the mind."),
    "naamio": ("Mask", "Peittää ilmeen: vihollinen ei näe, mihin isket.", "Hides your expression: the enemy cannot see where you will strike."),
    "otsapanta": ("Headband", "Pitää hien pois silmistä.", "Keeps sweat out of your eyes."),
    "lakki": ("Cap", "Pieni mutta sitkeä lakki.", "A small but tough cap."),
    "haarniska": ("Armor", "Raskas suoja: hidastaa mutta kestää.", "Heavy protection: slows you but holds."),
    "liivi": ("Vest", "Kevyt ja joustava.", "Light and flexible."),
    "viitta": ("Cloak", "Hulmuaa hiljaa varjoissa.", "Flows silently in the shadows."),
    "kaapu": ("Robe", "Taikojen kuljettajan vaate.", "Garb of a spell carrier."),
    "olkapanssari": ("Pauldrons", "Leveät olkasuojat iskujen varalle.", "Broad shoulder guards against blows."),
    "kaulavaate": ("Scarf", "Lämmittää ja säästää voimia.", "Warms you and saves strength."),
    "hanskat": ("Gloves", "Pitävä ote ja terävä isku.", "A firm grip and a sharp strike."),
    "nuija": ("Club", "Painava ase: raskaat iskut painavat.", "A heavy weapon: heavy blows weigh heavy."),
    "kourat": ("Gauntlets", "Panssaroidut kädet.", "Armored hands."),
    "kynsikäsineet": ("Claw Gloves", "Kynnet repivät hiljaisen uhrin.", "The claws tear into a silent victim."),
    "rannekkeet": ("Bracers", "Kevyet ja nopeat.", "Light and quick."),
    "nyrkkirenkaat": ("Knuckle Rings", "Pienet mutta tuhoisat.", "Small but ruinous."),
    "saappaat": ("Boots", "Kestävät pitkän marssin.", "Built for a long march."),
    "sandaalit": ("Sandals", "Kevyet ja hiljaiset.", "Light and quiet."),
    "sääripanssarit": ("Greaves", "Suojaavat säärtä ja pitävät pystyssä.", "Protect the shins and keep you upright."),
    "jalkasiteet": ("Foot Wraps", "Vaimentavat askeleen.", "Muffle your footsteps."),
    "kengät": ("Shoes", "Notkeat ja pitävät.", "Nimble and grippy."),
    "kannukset": ("Spurs", "Antavat vauhtia juoksuun.", "Give speed to your run."),
    "riipus": ("Pendant", "Pieni hohtava korukivi.", "A small shining gemstone."),
    "amuletti": ("Amulet", "Suojaa ja parantaa.", "Protects and heals."),
    "hammaskoru": ("Tooth Charm", "Saaliin hammas, joka janoaa lisää.", "A tooth from prey, hungry for more."),
    "sormus": ("Ring", "Kapea rengas, joka tuntuu sormessa.", "A slim band you can feel on your finger."),
    "onnenkalu": ("Lucky Trinket", "Pieni kalu, jonka sanotaan tuovan onnea.", "A little trinket said to bring luck."),
    "talismaani": ("Talisman", "Katkera hajuinen talismaani.", "A bitter-smelling talisman."),
}

MANUAL = {
 "helm_bone": ("Bone Helm", "A heap of bones on a leather strap. Protects the head."),
 "helm_crest": ("Crested Helm", "A heavy, horned helmet."),
 "helm_night": ("Night-Sight Hood", "A narrow slit at the eyes and a padded cup."),
 "hide_scrap": ("Hide Scrap", "Rough animal hide over the chest."),
 "plate_scale": ("Scale Armor", "Overlapping stone scales. Heavy."),
 "cloak_dusk": ("Horned Armor", "Black armor with red horns. Swallows shadows."),
 "club_knob": ("Stone Hammer", "A heavy stone hammer on a long haft."),
 "claw_wraps": ("Claw Glove", "Sharp claws bound to the fingers of a glove."),
 "gauntlet_iron": ("Iron Gauntlets", "Forged metal. Blows thunder."),
 "boots_soft": ("Soft Footwraps", "Wraps around the feet. Footsteps are muffled."),
 "boots_runner": ("Runner's Boots", "Light and springy."),
 "charm_tooth": ("Stone Pendant", "A small violet stone on a cord. You can run longer."),
 "charm_spark": ("Spark Pendant", "A small crystal that fizzes."),
 "charm_heart": ("Heartstone", "A glowing stone that beats against your chest."),
 "hood_moss": ("Moss Hood", "A hood made of moss and hide. Muffles footsteps."),
 "helm_horned": ("Skull Helm", "A bony helmet with a skull. A frightening sight."),
 "hood_glass": ("Glass-Crystal Hood", "A hood sewn with shining crystal shards. Your thoughts run clearer."),
 "vest_leather": ("Leather Vest", "A vest of thick leather. Does not slow you down."),
 "plate_riveted": ("Riveted Plate Vest", "Metal plates on a leather base. Protects, but weighs."),
 "mail_copper": ("Golden Armor", "Gilded armor decorated with horns. Withstands good blows."),
 "gloves_hide": ("Hide Gloves", "Worn gloves. The grip stays firm."),
 "gloves_spiked": ("Spiked Gloves", "Spikes on the knuckles. Blows send foes flying farther."),
 "sandals_rope": ("Rope Sandals", "Light sandals that do not creak."),
 "boots_ironshod": ("Iron-Toed Boots", "Sturdy boots with iron toes. A sure step and a kick you feel."),
 "charm_feather": ("Fishbone Pendant", "A light fishbone on a cord. Your breathing settles faster."),
 "charm_ember_stone": ("Ice Crystal", "A clear blue crystal that glows faintly in the dark."),
 "charm_cone": ("Amethyst Pendant", "A violet stone on a cord. Heavy blows hit harder."),
 "belt_knots": ("Belt Pouch", "A leather pouch on a belt, big enough for supplies."),
 "wraps_thorn": ("Thornwraps", "Bindings wound with a thorny branch."),
 "boots_marsh": ("Marsh Boots", "Waterproof boots. Your step is quiet but slow."),
 "ring_gold": ("Gold Ring", "A plain golden ring. Strikes feel sharper."),
 "ring_twist": ("Twisted Ring", "Twisted gold wire. Your breath returns faster."),
 "ring_teal": ("Teal Band", "A blue-green band. Blows hurt less."),
 "ring_signet": ("Signet Ring", "A broad ring with a red seal. Your blows land harder."),
 "ring_aqua": ("Aqua-Gem Ring", "A ring with two blue gems. Your strength returns faster."),
 "ring_emerald": ("Emerald Ring", "A ring with a green stone. Wounds slowly heal on their own."),
 "ring_amethyst": ("Amethyst Ring", "A ring with violet stones. Power grows and learning quickens."),
 "weapon_dagger": ("Dagger", "A short curved dagger. Critical strikes become common."),
 "weapon_sword": ("Sword", "A well-balanced iron sword."),
 "weapon_axe": ("Axe", "A small broad-bladed axe. Heavy blows hit harder."),
 "weapon_sword_big": ("Greatsword", "A long and heavy sword. Slower to move in."),
 "weapon_axe_double": ("Double Axe", "A double-bladed war axe. Blows send foes flying."),
 "weapon_sword_gold": ("Golden Sword", "A gilded sword. Sharp and quick."),
 "weapon_dagger_gold": ("Golden Dagger", "A gilded dagger. Often strikes critically."),
 "weapon_axe_gold": ("Golden Axe", "A gilded axe. Strong and quick."),
 "weapon_hammer_gold": ("Golden Hammer", "A gilded war hammer. Blows hurl the foe backward."),
 "belt_bag": ("Leather Satchel", "A large leather satchel at the belt. Eating heals more."),
 "belt_rope": ("Rope Belt", "A tightly knotted rope. You last longer."),
 "belt_bone": ("Bone Belt", "A leather belt with bone pieces. Protects a little."),
 "belt_iron": ("Iron Belt", "A heavy iron belt. Withstands more blows."),
}

LABELS = {"max_hp_add": "HP", "resist_physical": "Physical resistance", "damage_mult": "Damage", "heavy_damage_mult": "Heavy attacks", "knockback_mult": "Knockback",
 "speed_mult": "Speed", "sprint_cost_mult": "Sprint cost", "dodge_cost_mult": "Dodge cost", "max_stamina_add": "Stamina", "max_mp_add": "MP", "mp_regen_mult": "MP regeneration",
 "night_vision": "Night vision", "noise_mult_sneak": "Sneaking noise", "sneak_attack_mult": "Backstab", "sneak_speed_mult": "Sneaking speed",
 "low_hp_damage_mult": "Damage at low HP", "low_hp_speed_mult": "Speed at low HP", "stamina_regen_mult": "Stamina regeneration", "poison_on_hit": "Poison",
 "poison_duration": "Poison duration", "bleed_on_heavy": "Bleeding", "life_steal": "Life steal", "crit_chance": "Critical chance", "crit_mult": "Critical power",
 "heal_on_kill": "Heal on kill", "hp_regen": "Health regeneration", "hunger_rate_mult": "Hunger growth", "eat_heal_mult": "Eating healing", "noise_mult_walk": "Walking noise",
 "mastery_gain_mult": "Mastery gain"}
HELP = {"max_hp_add": "Increases your maximum health.", "resist_physical": "Reduces the physical damage you take by this percentage.",
 "damage_mult": "Changes the damage of all your strikes by this percentage.", "heavy_damage_mult": "Changes the damage of heavy strikes by this percentage.",
 "knockback_mult": "Changes how far your strikes send the target flying.", "speed_mult": "Changes your movement speed by this percentage.",
 "sprint_cost_mult": "Changes the stamina cost of sprinting; a lower cost is better.", "dodge_cost_mult": "Changes the stamina cost of dodging; a lower cost is better.",
 "max_stamina_add": "Increases your maximum stamina.", "max_mp_add": "Increases your maximum magic power (MP).", "mp_regen_mult": "Changes how fast MP regenerates.",
 "night_vision": "Extends the distance you can see in the dark.", "noise_mult_sneak": "Changes the noise you make while sneaking; less noise is better.",
 "sneak_attack_mult": "Changes the damage of an unnoticed strike.", "sneak_speed_mult": "Changes your sneaking speed.",
 "low_hp_damage_mult": "Changes your damage when your health is low.", "low_hp_speed_mult": "Changes your speed when your health is low.",
 "skill": "Raises the level of that skill for as long as the item is worn.", "stamina_regen_mult": "Changes how fast your stamina recovers, by this percentage.",
 "poison_on_hit": "Your strikes poison the target: this much damage per second for a while.", "poison_duration": "Extends the duration of poison in seconds.",
 "bleed_on_heavy": "Heavy strikes cause bleeding: this much damage per second for a few seconds.", "life_steal": "Restores this share of the damage you deal as health.",
 "crit_chance": "The chance that a strike lands critically and deals clearly more damage.", "crit_mult": "Increases the damage of critical strikes.",
 "heal_on_kill": "Killing restores this share of your maximum health.", "hp_regen": "Health slowly recovers by this much per second.",
 "hunger_rate_mult": "Changes how fast hunger grows; lower is better.", "eat_heal_mult": "Eating heals this percentage more.",
 "noise_mult_walk": "Changes the noise of walking; lower is quieter.", "mastery_gain_mult": "Your skills improve this percentage faster through use."}
STAT_HELP = {"HP": "Health: you die when it runs out.", "Stamina": "Endurance: spent when running, dodging, and striking; recovers at rest.",
 "MP": "Magic power: spent on using skills.", "Attack": "Increases the damage of your strikes.", "Defense": "Reduces the damage you take.",
 "Speed": "Your movement speed.", "Magic": "Increases the power of your skills."}

items = e["items"]
# generoidut sormukset (amuletti-paikalta sormuspaikkaan)
for k, v in items.items():
    if k.startswith("ring_") and v["slot"] == "amulet":
        v["slot"] = "ring"
        v["visual"] = {"kind": "ring", "color": v["visual"]["color"]}
miss = []
for k, v in items.items():
    if k in MANUAL:
        v["name"], v["desc"] = MANUAL[k]
        continue
    name = v["name"]
    done = False
    for adj_fi, adj_en in ADJ.items():
        if name.startswith(adj_fi + " "):
            rest = name[len(adj_fi) + 1:]
            if rest in TYPE:
                en_t, tfi, ten = TYPE[rest]
                d = v["desc"]
                if d.startswith(tfi + " "):
                    mat = d[len(tfi) + 1:]
                    if mat in MATD:
                        v["name"] = "%s %s" % (adj_en, en_t)
                        v["desc"] = "%s %s" % (ten, MATD[mat])
                        done = True
        if done:
            break
    if not done:
        miss.append(k)
print("käsittelemättä:", miss)
e["labels"] = LABELS
e["label_help"] = HELP
e["stat_help"] = STAT_HELP
open(P, "wb").write(json.dumps(e, ensure_ascii=False, indent=1).replace("\n", nl).encode("utf-8"))
