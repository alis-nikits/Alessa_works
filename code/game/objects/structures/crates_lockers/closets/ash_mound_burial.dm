// Intercepts shovel/pickaxe clicks on closets before the closet opens (Grab intent, lavaland asteroid turfs).

/obj/item/shovel/pre_attackby(atom/target, mob/living/user, list/modifiers)
	if(user.a_intent == INTENT_GRAB && istype(target, /obj/structure/closet))
		var/obj/structure/closet/closet_target = target
		if(istype(closet_target.loc, /turf/simulated/floor/plating/asteroid) && can_bury_structure(closet_target))
			bury_thing(closet_target, user, 20 SECONDS)
			return ATTACK_CHAIN_BLOCKED_ALL
	return ..()

/obj/item/pickaxe/pre_attackby(atom/target, mob/living/user, list/modifiers)
	if(user.a_intent == INTENT_GRAB && istype(target, /obj/structure/closet))
		var/obj/structure/closet/closet_target = target
		if(istype(closet_target.loc, /turf/simulated/floor/plating/asteroid) && can_bury_structure(closet_target))
			bury_thing(closet_target, user, 20 SECONDS)
			return ATTACK_CHAIN_BLOCKED_ALL
	return ..()
