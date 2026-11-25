"""Käännös englanniksi: evoluutiot, ryhmittymät, läsnäolo, esineet, viholliset, rekvisiitat, ilmoitukset, alueiden nimet, intro. Ajo: python tools/i18n/phase2_misc.py"""
import json

def load(p):
    raw = open(p, "rb").read().decode("utf-8")
    return json.loads(raw), ("\r\n" if "\r\n" in raw else "\n")

def save(p, d, nl):
    open(p, "wb").write(json.dumps(d, ensure_ascii=False, indent=1).replace("\n", nl).encode("utf-8"))

# --- evoluutiot
EV = {
 "goblin_weak": ("Weak Goblin", "The weakest in the world.", None),
 "goblin_brute": ("Brute Goblin", "Meat and bone. Hits hard, but is not fast.", "Heavy blows and plenty of damage to the enemy."),
 "goblin_shadow": ("Shadow Goblin", "Walks quietly and strikes from behind. Frail, but quick.", "Sneaking and unnoticed strikes."),
 "goblin_spore": ("Spore Goblin", "Mushrooms have seeped into the blood. Strange and magical.", "Eating glow mushrooms."),
 "goblin_crusher": ("Crusher", "Pure strength. Every blow is a tremor.", "More heavy blows and many slain enemies."),
 "goblin_assassin": ("Shadow Butcher", "Death comes without a sound.", "Kills from behind, hidden."),
 "goblin_myco": ("Mushroom Master", "The spores speak through its mouth.", "Eating glow mushrooms continuously."),
 "goblin_stone": ("Stone Goblin", "The rock is its flesh. Slow, but does not fall.", "Eating stone and enduring pain."),
 "goblin_warlord": ("Warlord", "Others step aside. The one who felled a giant leads.", "Felling giants and a long, bloody road."),
 "goblin_wraith": ("Wraith", "Darkness no longer hides it. Darkness is its body.", "Long wandering in the dark and finding hidden places."),
}
d, nl = load("data/evolutions.json")
for k, (n, ds, h) in EV.items():
    d[k]["name"], d[k]["desc"] = n, ds
    if h is not None:
        d[k]["hint"] = h
save("data/evolutions.json", d, nl)

# --- ryhmittymät
d, nl = load("data/factions.json")
FA = {"hearth": ("Ember Tribe", "expand", "Small, quiet, and strong among them. They grow their camps."),
      "weavers": ("Web Folk", "hunt", "Silent hunters who keep the dark as their own."),
      "stone_kin": ("Stone Kin", "defend", "Slow and patient. They guard their places forever."),
      "wyrm": ("Guardian of the Depths", "hoard", "Solitary, old, and hostile to all.")}
for k, (n, g, ds) in FA.items():
    d["factions"][k]["name"], d["factions"][k]["goal"], d["factions"][k]["desc"] = n, g, ds
save("data/factions.json", d, nl)

# --- läsnäolo
d, nl = load("data/presence.json")
PR = {"home": ("It moves as if at home, and does not seem to be going anywhere.", "Lives here and stays near its home."),
      "guarding": ("It stays in place and keeps looking in the same direction, as if guarding something.", "Guards the place and does not leave it."),
      "feeding": ("Its tracks run the same path back and forth between its home and a feeding ground.", "Travels between its home and a feeding ground."),
      "patrol": ("It circles the same route and stops to listen.", "Patrols its territory along the same route."),
      "hunting": ("It is searching for something, and hunger shows in its movements.", "Hunts for prey, hungry."),
      "scavenging": ("It sniffs the remains around a destroyed place.", "Searches for remains around a destroyed place."),
      "migration": ("It glances around restlessly, as if about to leave.", "Leaving a crowded area."),
      "raid": ("It moves with purpose and readiness, as if on the way somewhere.", "On a raid toward an enemy group.")}
for k, (h, t) in PR.items():
    d["reasons"][k]["hint"], d["reasons"][k]["text"] = h, t
save("data/presence.json", d, nl)

# --- esineet (ruoka)
d, nl = load("data/items.json")
for k, n in {"glow_mushroom": "Glow Mushroom", "raw_meat": "Raw Meat", "mineral": "Mineral"}.items():
    d[k]["name"] = n
save("data/items.json", d, nl)

# --- viholliset
MO = {
 "test_enemy": ("Little Goblin", "After attacking it is helpless for a moment.", "Notices a sneaking foe from behind poorly."),
 "skirmisher": ("Scratcher", "Merciless. Flees when things go badly.", "Returns once it has recovered."),
 "brute": ("Lumbering Brute", "Slow. Every blow gives it time to answer.", "Does not attack unless disturbed."),
 "ember_goblin": ("Ember Goblin", "Hot-headed: rarely flees, but is utterly exhausted by a long chase.", "Withstands fire but not a heavy blow."),
 "slag_spider": ("Slag Spider", "Fast but frail.", "Always attacks the nearest first."),
 "magma_golem": ("Magma Golem", "Slow and big. Dodge to the side.", "Its heat lets up once it is tired."),
 "crystal_goblin": ("Crystal Goblin", "Its crystal shell resists light blows.", "A heavy blow splits the shell."),
 "gloom_spider": ("Gloom Crawler", "Very fast, but does not last.", "Does not see a sneaking foe well."),
 "stone_golem": ("Stone Golem", "Strikes rarely, but hard.", "An earlier encounter has left a mark."),
 "golem_large": ("Stone Bearer", "Powerful, but every blow leaves an opening. It enrages at half health.", "Does not tire. Wait for its blow and dodge."),
 "widow_giant": ("Glowing Widow", "Fast and precise. Enrages at half health.", "Leaps a long distance, but recovers slowly."),
 "hydra_giant": ("Abyss Hydra", "Far too strong until you learn its rhythm. Enrages at half health.", "A blow takes long, and its flank is open during it."),
 "wyvern": ("Winged Drake", "Heavy, but slow to turn.", "Its back is unprotected."),
 "ork": ("Orc", "Hot-headed: rarely flees, but is utterly exhausted by a long chase.", "Withstands fire but not a heavy blow."),
 "ork_chief": ("Scarred Orc", "Hot-headed: rarely flees, but is utterly exhausted by a long chase.", "Withstands fire but not a heavy blow."),
 "cellar_spider": ("Little Cellar Spider", "Small and fast, but frail.", "Flees the moment its web is cut."),
 "rock_spider": ("Rock Spider", "Cannot stand a long chase.", "Hides in rock crevices when wounded."),
 "web_spider": ("Web Spider", "Slow to turn.", "Moves surely in its own web, but not outside it."),
 "glow_spider": ("Glow Spider", "Its light gives it away.", "Fears its own reflection."),
 "shade_spider": ("Shade Spider", "Sees poorly in light.", "Strikes only from the back."),
 "elder_spider": ("Elder Spider", "Old and slow to get moving, but precise. Enrages at half health.", "Its old web feels every tremor: sneaking only helps if you stand still."),
 "rock_lizard": ("Rock Lizard", "Slower in the cold.", "Rests on hot stones and does not notice a sneaking foe then."),
 "crest_lizard": ("Crest Lizard", "Its crest reddens when it means to strike: the telegraph is easy to see.", "Dodges a heavy blow but not a sideways move."),
 "armored_lizard": ("Stone-Shelled Lizard", "The shell is thick on the back but thin on the belly.", "Withstands fire but cold exhausts it."),
}
d, nl = load("data/monsters.json")
for k, (n, w, s) in MO.items():
    d[k]["name"], d[k]["appraise_weakness"], d[k]["appraise_secret"] = n, w, s
save("data/monsters.json", d, nl)

# --- rekvisiitat (tutkittavat tekstit)
PI = {
 "rock": ["Rock", "A heavy boulder that has come loose from the wall or ceiling.", "The edges are fresh: the stone fell long ago, not yesterday.", "Useless, but you can hide behind it."],
 "pebble": ["Pebble", "Bits of stone that have rolled down the slope.", "Dry gravel and fine dust: there is no running water here.", "Rock all around, so the crumbs are no use."],
 "bone": ["Bone", "An old bone, gnawed clean.", "Tooth marks: someone ate this on the spot and did not move it.", "No nourishment, but it tells you someone has eaten here."],
 "skull": ["Skull", "A skull with the jaw missing.", "The teeth are small and sharp: its owner was not big.", "It tells you someone died here, and was not carried."],
 "branch": ["Stone Piece", "A carved piece of stone, broken from an old structure.", "The edges are even: the piece was split off on purpose.", "It tells you something was once built here."],
 "pole": ["Stone Pillar", "A carved pillar, standing or fallen.", "A pattern is carved into the surface: made by someone with a tool.", "It tells of an inhabitant who carves stone."],
 "sack": ["Sack", "A woven carrying bag.", "The contents have spilled out: only dust is left at the bottom.", "Someone carried goods in this. The carrier is good with their hands."],
 "mineral": ["Mineral", "A solid crystalline piece in the wall.", "It glows faintly: something inside swallows the light.", "Edible for certain species, and valuable to collect."],
 "fungus": ["Mushroom", "A pale mushroom growing in the damp.", "It grows in a tight cluster, and the ground beneath it is soft.", "May be edible, but do not trust appearances."],
 "meat": ["Meat", "Raw meat that has not been eaten yet.", "The blood is still wet: someone killed this just now.", "Nourishing, but the smell attracts others."],
 "armor": ["Armor Piece", "A broken part of protective gear.", "The metal is forged: made by someone who can handle molten metal.", "Its former owner no longer needs it."],
 "gloves": ["Gloves", "A pair of worn gloves.", "The fingertips are worn through: they were used for a long time.", "They do not fit a goblin's hand, but the marks tell of the user."],
 "charm": ["Pendant", "A small ornament made to hang.", "It is fixed to a cord and not broken: it was held dear.", "It meant something to its owner, perhaps not to you."],
 "crown": ["Crown", "A metal headpiece.", "Heavy, but scratched at the edges: it has lain on the ground.", "Valuable to someone who appreciates such things."],
 "treasure": ["Treasure", "A heap of glittering objects.", "Items from different times lie in the pile: someone has gathered it for long.", "Valuable, and its owner wants it back."],
 "moss": ["Moss", "A damp layer of moss on the rock.", "It grows only where light never reaches.", "Soft, but not edible."],
 "chest_closed": ["Chest", "A closed chest.", "The hinges are oiled: someone has used it.", "There is something inside."],
 "chest_ingots": ["Chest", "A chest full of ingots.", "The edges are pressed in against the contents.", "The contents are heavy."],
 "chest_open": ["Opened Chest", "A chest with its lid open.", "The contents have been searched.", "Empty or nearly empty."],
 "coin": ["Coin", "A round metal disc.", "Thin and worn: it has passed through many hands.", "A means of exchange that not everyone here has."],
 "ingots": ["Ingot", "A cast piece of metal.", "The shape is even: someone cast it in a mold.", "Valuable to those who can work metal."],
 "chalice": ["Chalice", "A decorated drinking vessel.", "The rim is worn: it has been drunk from.", "Its worth lies more in its maker than in its contents."],
 "camp_goods": ["Goods", "Camp goods: bundles and vessels.", "They were packed in a hurry and left in place.", "It tells you someone lives or has lived here."],
 "camp_tool": ["Tool", "A crudely made tool.", "The edge is sharpened on a stone.", "Its maker knows how to use implements."],
 "camp_work": ["Stone Workbench", "A workplace with something unfinished.", "The stone shavings are still fresh.", "This is the maker's workplace, and the maker will return."],
 "weapon": ["Weapon", "A weapon left lying around.", "The grip is worn: it was used many times.", "A fighter who did not return."],
 "shield": ["Shield", "A dent and a crack in the surface.", "The shield took blows its bearer could not endure.", "It protects only the one who carries it."],
 "bone_pile": ["Bone Pile", "A pile of bones gathered together.", "The bones are from different animals: prey was brought here to be eaten.", "It tells you this is a feeding place."],
 "monster_weapon": ["Huge Weapon", "A giant weapon that a human could not lift.", "The handle is made for a big hand.", "Its owner is bigger than you."],
 "cocoon": ["Cocoon", "A hard, dried cocoon.", "Its contents have dug their way out: the edges are broken from the inside.", "Someone changed here."],
 "web_mat": ["Web Mat", "A dense mat of web on the floor.", "The fibers are fresh and springy: something has moved here recently.", "A spider's snare: stepping on it shakes the web."],
 "web_sheet": ["Web Curtain", "A thin curtain spread across the passage.", "The web is intact: no one has passed through here.", "A sign of a spider's territory."],
 "egg": ["Egg", "A hard-shelled egg.", "It is warm: something was recently on top of it.", "The egg's owner returns here, and will defend it."],
 "ember": ["Embers", "Dying embers.", "They have been tended: the ash is brushed aside.", "Warmth and light, but it attracts inhabitants."],
 "flame": ["Flame", "A small flame.", "It burns steadily: someone has fed it.", "A light visible from far away."],
 "ash": ["Ash", "A soft layer of ash.", "The ash is cold: the fire went out long ago.", "It tells you something was burned here."],
 "footprint": ["Track", "A footprint in soft ground.", "The track is fresh: whoever left it passed through just now.", "By following it you can see where it led."],
 "hide_shelter": ["Hide Shelter", "A low shelter made of hides and sticks.", "The hides are fastened with care: its maker has spent a lot of time here.", "Someone sleeps here."],
 "straw_pile": ["Straw Bed", "A pile of dry straw.", "The straw is pressed into a hollow: someone has slept on it.", "A soft place to rest, if its owner is not around."],
 "mine_mouth": ["Boarded Opening", "Thick boards are nailed crosswise over an old stone frame.", "The nails are rusty, but the boards are fresh: someone maintains this barrier.", "Cold, earthy air blows from behind the opening, the smell of the cave you know."],
 "mine_cart": ["Old Mine Cart", "The cart has been left standing on rusty wheels and has not been moved for years.", "There are remains of rails on the ground leading to the boarded opening.", "Loads were driven out of here, until someone stopped."],
 "offering": ["Clay Pot", "Stones are arranged around a small clay pot.", "Inside are dried food and a burnt candle stub.", "This was left for someone who will not come to collect it."],
 "warning_stone": ["Warning Stone", "A cross is chiseled into the stone, with three lines beneath it.", "Similar stones form a ring around the opening.", "People do not want anything to come out."],
 "old_camp": ["Abandoned Camp", "At the fire pit are cold ash, hay bales, and firewood.", "Someone camped here and left in a hurry: the food was left uneaten.", "The tracks lead toward the village, not away from it."],
 "view_stone": ["Viewing Stone", "A stone shaped like a bench is turned over the forest toward the village.", "From here you can see the chimneys and the smoke rising straight up.", "The wind does not reach here, but the village fires smell of food."],
 "gate_sign": ["Gate Sign", "One arrow points to the village, another down into the forest.", "Carved into the lowest board: No darkness. Not at night.", "Beneath it is a scratch whose marks resemble claws."],
 "abandoned_door": ["Closed Door", "The door is nailed shut with boards crosswise.", "There is dust and leaves on the threshold, but no tracks: no one has lived here for a long time.", "The window shutters are closed from the inside."],
 "ember_fire": ["Camp Fire", "A fire burns within a ring of stones, tended for a long time.", "The embers under the ash are days old: the fire has never gone out.", "The tribe is said to be children of fire. This is their heart."],
 "ember_tent": ["Tribe Tent", "A tent sewn of hides, with the door toward the fire.", "Inside are sleeping places and gear: more than one lives here.", "A small flame sign is burned into the edge."],
 "ember_banner": ["Tribe Banner", "Red cloth on the end of a long pole.", "A flame sign is sewn into the cloth, worn and dark.", "The banner tells whose land this is."],
 "ember_gate": ["Camp Gatepost", "A stone pillar at the camp entrance.", "Flames are carved into the pillar. Some have been smashed.", "The gate is made to keep onlookers polite, not outsiders away."],
 "ember_chief": ["Chieftain", "A huge goblin sits by the fire without moving.", "His skin glows faintly like embers. He is not angry, he is waiting.", "He is stronger than anything you have seen. He does not look at you."],
 "ember_shaman": ["Shaman", "A slender goblin stands silently by the fire.", "He mutters something to himself and watches the flames.", "His gaze withdraws from you too quickly."],
 "ember_goblin": ["Tribesman", "A goblin warms himself by the fire.", "He does not notice you, or does not want to.", "Tribe members do not harm each other. That is the first rule of the law."],
 "ember_throne": ["Chieftain's Seat", "A seat built of hides, bones, and wood.", "The seat is made for someone larger than anyone in the tribe. A hollow is pressed into the hides.", "It is empty although the chieftain is near: he does not sit, he stands."],
}
d, nl = load("data/props.json")
for k, v in PI.items():
    d["inspect"][k] = v
miss = [k for k in d["inspect"] if k not in PI]
print("rekvisiitat ilman käännöstä:", miss)
save("data/props.json", d, nl)

# --- ilmoitukset
d, nl = load("data/survival.json")
d["dodge"]["unlock_message"] = "[Your body learned to dodge.]"
d["dodge"]["hint"] = "Q dodge"
d["rest"]["hint_levels"][0]["text"] = "[The place feels quiet.]"
d["rest"]["hint_levels"][1]["text"] = "[Something about this place feels vaguely wrong.]"
d["rest"]["hint_levels"][2]["text"] = "[The air is restless. This is no place to sleep.]"
d["rest"]["hint_levels"][3]["text"] = "[Something is close. This is a bad place to rest.]"
d["evolution"]["text_break"] = "[The cocoon broke. Evolution was interrupted, and you were thrown out.]"
d["evolution"]["text_start"] = "[Evolution begins. You are defenseless until it ends.]"
d["evolution"]["text_done"] = "[Evolution ended.]"
d["appraise"]["no_mp_msg"] = "[Not enough MP to inspect.]"
save("data/survival.json", d, nl)

# --- alueiden nimet ja lukitut siirtymät
d, nl = load("data/regions.json")
RN = {"r1": "Dark Passages", "r2": "Glowing Chasms", "r3": "Crystal Depths", "r4": "Silent Crevice", "r5": "Crystal Chamber", "r6": "The Outer World"}
BL = {"to_r4": "[The gap is too narrow or too frightening. You do not dare yet.]",
      "to_r5": "[The darkness is too dense. Your eyes are not yet enough.]",
      "to_r6": "[The door will not open. Something still guards the way.]"}
for rid, n in RN.items():
    d["regions"][rid]["name"] = n
    for t in d["regions"][rid].get("transitions", []):
        if t.get("id") in BL and t.get("blocked"):
            t["blocked"] = BL[t["id"]]
save("data/regions.json", d, nl)

# --- intro-kuvatekstit
d, nl = load("data/intro_panels.json")
CAP = ["In the middle of the night, the Ember Tribe gathered around the fire.", "That night, a new life was born into the tribe.", "But the child was different.",
       "The chief saw it at once.", "He saw something in the child that others did not see.", "Fear awoke in the chief's mind.",
       "The seer was summoned to examine the child.", "The crystal reacted to the child.", "The seer declared the child cursed.",
       "The mother understood that she could not protect her child.", "Under cover of night, the child was taken far from the camp.",
       "A tiny life fell into the darkness.", "But the child did not die."]
for p, c in zip(d["panels"], CAP):
    p["text"] = c
save("data/intro_panels.json", d, nl)
print("valmis")
