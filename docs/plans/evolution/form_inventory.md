# Evolution form inventory (M3.1)

Source: evolution and skill data plus RunState, Player, Ecology, Factions and VillageWatch. Walk speed is the range at level 1 across legal parent paths, with no optional modifiers or low-HP effects. The capsule dimensions are diameter by height. They are clearance requirements, not measured route access.

The hood can conceal a form at size 1.20 or below, subject to detection rules. Ecology compares each build's combat strength to the observer's species strength. Faction form affinity is the faction's configured value multiplied by the listed tier factor. Validate actual travel and social access in M3.3 and M4.4.

| Form | Tier | Granted skills and effect types | Capsule (m) | Base walk (m/s) | Hood size eligible | Affinity factor |
|---|---:|---|---:|---:|---|---:|
| `goblin_baby` | 0 | None | 0.42 by 0.70 | 2.50 | Yes | 1 |
| `goblin_weak` | 0 | None | 0.60 by 1.00 | 2.60 | Yes | 1 |
| `goblin_brute` | 1 | `raw_might` (revenge_damage); `guard_break` (interrupt_arc) | 0.71 by 1.19 | 2.54 | Yes | 1 |
| `goblin_shadow` | 1 | `shadow_kin` (still_hide); `echo_lure` (decoy_noise) | 0.53 by 0.88 | 2.86 | Yes | 1 |
| `goblin_spore` | 1 | `spore_blood` (hurt_spores); `spore_burst` (poison_cloud) | 0.60 by 1.00 | 2.60 | Yes | 1 |
| `goblin_crusher` | 2 | `crushing_grip` (heavy_breaks) | 0.92 by 1.53 | 2.68 | No | 0.5 |
| `goblin_assassin` | 2 | `silent_death` (silent_kill) | 0.53 by 0.88 | 3.58 | Yes | 0.5 |
| `goblin_myco` | 2 | `fungal_mind` (kill_mp) | 0.64 by 1.06 | 2.60 | Yes | 0.5 |
| `goblin_stone` | 2 | `stone_hide` (defense_add, max_hp_add, speed_mult) | 0.92 by 1.53 | 2.47 to 3.40 | No | 0.5 |
| `goblin_warlord` | 3 | `warlord_will` (kill_scare) | 1.11 by 1.85 | 2.47 to 3.73 | No | 0.2 |
| `goblin_wraith` | 3 | `veil_walk` (dark_damage) | 0.53 by 0.88 | 2.99 to 4.03 | Yes | 0.2 |
| `goblin_scaled` | 1 | `lizard_scales` (max_hp_add) | 0.54 by 0.90 | 2.67 | Yes | 1 |
| `goblin_delver` | 1 | `curious_gut` (hp_regen, hunger_rate_mult) | 0.63 by 1.05 | 2.73 | Yes | 1 |
| `goblin_crested` | 2 | `tough_flesh` (hp_regen) | 0.66 by 1.10 | 2.79 | Yes | 0.5 |
| `goblin_orc` | 2 | `heavy_feeder` (eat_heal_mult) | 0.81 by 1.35 | 2.73 to 2.75 | No | 0.5 |
| `goblin_slinger` | 2 | `stone_arm` (throw_range_mult) | 0.55 by 0.92 | 2.99 to 3.58 | Yes | 0.5 |
| `goblin_drakeblood` | 3 | `slow_burn` (hunger_rate_mult, eat_heal_mult) | 0.90 by 1.50 | 2.79 to 3.10 | No | 0.2 |
| `goblin_warchief` | 3 | `kin_eater` (damage_mult, crit_chance) | 0.96 by 1.60 | 2.73 to 3.03 | No | 0.2 |
| `goblin_stalker` | 3 | `night_hunter` (noise_mult_sneak, noise_mult_walk, night_vision) | 0.55 by 0.92 | 3.83 to 4.03 | Yes | 0.2 |
| `goblin_titan` | 4 | `giant_slayer` (max_hp_add, damage_mult) | 1.20 by 2.00 | 2.47 to 4.03 | No | 0.2 |
| `goblin_umbra` | 4 | `night_stalker` (noise_mult_sneak, night_vision) | 0.55 by 0.92 | 4.03 | Yes | 0.2 |
| `goblin_ancient` | 4 | `tough_flesh` (hp_regen) | 1.08 by 1.80 | 2.47 to 4.03 | No | 0.2 |

## Gaps to verify

- Room passability needs a route check for each capsule envelope. Start with one constriction and the two most different envelopes.
- The form size cutoff affects concealment directly. Ecology uses combat stats and faction affinity uses tier, so forms of the same tier need an encounter check to establish when their choice matters.
- Three main branches have active signature mechanics. Several other forms grant passive effects only or inherit access indirectly. Verify branch identity and access in M3.2 and M3.7.
- Prioritise a second way through encounters that depend on tight clearance or concealment before extending downstream routes.
