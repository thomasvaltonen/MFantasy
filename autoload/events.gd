extends Node
## Tapahtumaväylä. Osaamis- ja evoluutiojärjestelmät kuuntelevat näitä.

signal attacked(heavy: bool)
signal sneak_attack
signal ate
signal took_damage(type: String, amount: float)
signal dealt_damage(amount: float)
signal player_died(cause: String)
signal enemy_killed(enemy: Node)
