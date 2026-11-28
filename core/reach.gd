class_name Reach
extends RefCounted
## Ylettyykö isku: korkeuksien pitää kohdata (ei lyöntiä kerroksesta toiseen) eikä välissä saa olla maailman kiveä.
## Paikat ovat jalkojen kohdalta, korkeus on kappaleen korkeus metreinä.

const SLACK := 0.5   ## näin paljon korkeusvälin yli isku vielä ylettyy (rinne, askelma)


static func vertical(a_feet_y: float, a_height: float, t_feet_y: float, t_height: float) -> bool:
	return t_feet_y <= a_feet_y + a_height + SLACK and t_feet_y + t_height >= a_feet_y - SLACK


## Säde lyöjän rinnasta kohteen lähimpään korkeuteen; vain maailman törmäys (kerros 1) estää.
static func clear(space: PhysicsDirectSpaceState3D, a_feet: Vector3, a_height: float, t_feet: Vector3, t_height: float) -> bool:
	var from := a_feet + Vector3(0, maxf(a_height * 0.6, 0.3), 0)
	var to := Vector3(t_feet.x, clampf(from.y, t_feet.y + 0.2, t_feet.y + maxf(t_height - 0.1, 0.25)), t_feet.z)
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()


static func can_hit(space: PhysicsDirectSpaceState3D, a_feet: Vector3, a_height: float, t_feet: Vector3, t_height: float) -> bool:
	return vertical(a_feet.y, a_height, t_feet.y, t_height) and clear(space, a_feet, a_height, t_feet, t_height)
