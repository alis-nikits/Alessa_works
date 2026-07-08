// ============================================================
// ASH MOUND
// ============================================================

/obj/structure/closet/ash_mound
	name = "ash mound"
	desc = "A small mound of ash. It looks like something is buried underneath."
	icon = 'icons/obj/lavaland/ash_mound.dmi'
	icon_state = "ash_mound"
	anchored = TRUE
	density = FALSE
	mob_storage_capacity = 1
	locked = TRUE
	breakout_time = 0

/obj/structure/closet/ash_mound/get_ru_names()
	return alist(
		NOMINATIVE = "пепельный холмик",
		GENITIVE = "пепельного холмика",
		DATIVE = "пепельному холмику",
		ACCUSATIVE = "пепельный холмик",
		INSTRUMENTAL = "пепельным холмиком",
		PREPOSITIONAL = "пепельном холмике",
	)

/obj/structure/closet/ash_mound/Initialize(mapload)
	. = ..()
	close()
	update_icon()

/obj/structure/closet/ash_mound/Destroy()
	for(var/mob/living/L in contents)
		remove_unbury_action(L)
	return ..()

/obj/structure/closet/ash_mound/examine(mob/user)
	. = ..()
	if(contents.len)
		. += "Из-под пепла что-то торчит."
	else
		. += "Внутри пусто."

/obj/structure/closet/ash_mound/attackby(obj/item/W, mob/user, params)
	if(istype(W, /obj/item/shovel))
		start_excavation(user, W, tool_speed = 5 SECONDS)
		return ATTACK_CHAIN_BLOCKED_ALL
	if(istype(W, /obj/item/pickaxe))
		start_excavation(user, W, tool_speed = 7 SECONDS)
		return ATTACK_CHAIN_BLOCKED_ALL
	if(istype(W, /obj/item/kitchen/knife))
		start_excavation(user, W, tool_speed = 12 SECONDS, damage_chance = 5)
		return ATTACK_CHAIN_BLOCKED_ALL
	return ..()

/obj/structure/closet/ash_mound/attack_hand(mob/user, list/modifiers)
	if(!user.get_active_hand())
		start_excavation(user, null, tool_speed = 20 SECONDS, damage_chance = 10, self_damage = TRUE)
		return TRUE
	return ..()

/obj/structure/closet/ash_mound/proc/start_excavation(mob/user, obj/item/tool, tool_speed, damage_chance = 0, self_damage = FALSE)
	var/turf/T = get_turf(src)
	if(!T)
		return
	to_chat(user, span_notice("Вы начинаете раскапывать [src]..."))
	if(tool)
		playsound(T, tool.usesound, 50, TRUE)
	else
		playsound(T, 'sound/effects/shovel_dig.ogg', 50, TRUE)
	if(!do_after(user, tool_speed, target = src))
		return
	if(QDELETED(src))
		return
	T = get_turf(src)
	if(!T)
		return
	if(T.is_blocked_turf(exclude_mobs = TRUE))
		to_chat(user, span_warning("Место над холмиком занято, раскопать не получится."))
		return

	for(var/mob/living/L in contents)
		remove_unbury_action(L)

	if(damage_chance && prob(damage_chance))
		for(var/atom/movable/AM in contents)
			if(isliving(AM))
				to_chat(user, span_danger("Вы задели что-то живое внутри!"))
			else if(isobj(AM))
				var/obj/O = AM
				O.take_damage(5)
				to_chat(user, span_danger("Вы повредили [O] внутри!"))

	if(self_damage && prob(10))
		to_chat(user, span_danger("Вы поцарапали руки!"))

	for(var/atom/movable/AM in contents)
		AM.forceMove(T)

	playsound(T, 'sound/effects/shovel_dig.ogg', 50, TRUE)
	T.visible_message(span_notice("[user] раскапывает [src], обнаруживая содержимое!"))
	qdel(src)

// ============================================================
// FORMING MOUND (automatic burial)
// ============================================================

/obj/structure/closet/ash_mound/forming
	name = "ash mound"
	desc = "Ash is accumulating, forming a mound. Something seems to be disappearing underneath it."
	icon_state = "ash_mound_forming"
	var/form_time = 20 SECONDS
	var/form_timerid

/obj/structure/closet/ash_mound/forming/get_ru_names()
	return alist(
		NOMINATIVE = "пепельный холмик",
		GENITIVE = "пепельного холмика",
		DATIVE = "пепельному холмику",
		ACCUSATIVE = "пепельный холмик",
		INSTRUMENTAL = "пепельным холмиком",
		PREPOSITIONAL = "пепельном холмике",
	)

/obj/structure/closet/ash_mound/forming/Initialize(mapload)
	. = ..()
	form_timerid = addtimer(CALLBACK(src, PROC_REF(finish_forming)), form_time, TIMER_STOPPABLE)

/obj/structure/closet/ash_mound/forming/Destroy()
	if(form_timerid)
		deltimer(form_timerid)
	return ..()

/obj/structure/closet/ash_mound/forming/proc/finish_forming()
	if(QDELETED(src))
		return
	var/turf/T = get_turf(src)
	if(!T)
		return

	var/list/collected = list()
	for(var/atom/movable/AM in T.contents)
		if(AM == src)
			continue
		if(isliving(AM))
			var/mob/living/L = AM
			if(ishuman(L) && L.stat >= UNCONSCIOUS)
				collected += L
			continue
		if(isitem(AM) || (istype(AM, /obj/structure) && can_bury_structure(AM)))
			collected += AM

	var/obj/structure/closet/ash_mound/mound = new(T)
	for(var/atom/movable/AM in collected)
		AM.forceMove(mound)
		if(isliving(AM))
			add_unbury_action(AM)

	qdel(src)

// ============================================================
// DIG OUT BUTTON
// ============================================================

/obj/structure/closet/ash_mound/Entered(atom/movable/AM, atom/oldLoc)
	. = ..()
	if(isliving(AM))
		add_unbury_action(AM)

/datum/action/innate/ash_unbury
	name = "Выбраться из пепла"
	desc = "Попытаться выбраться наружу."
	button_icon = 'icons/mob/actions/actions.dmi'
	button_icon_state = "unbury"
	var/time_to_exit = 15 SECONDS
	var/damage_interrupt = FALSE

/datum/action/innate/ash_unbury/Trigger(trigger_flags)
	. = ..()
	var/mob/living/user = owner
	var/obj/structure/closet/ash_mound/mound = user.loc
	if(!istype(mound))
		Remove(user)
		return
	damage_interrupt = FALSE
	to_chat(user, span_notice("Вы начинаете выкарабкиваться из пепла..."))
	RegisterSignal(user, COMSIG_MOB_APPLY_DAMAGE, PROC_REF(on_unbury_damage))
	var/success = do_after(user, time_to_exit, target = mound, extra_checks = CALLBACK(src, PROC_REF(can_continue_unbury)))
	UnregisterSignal(user, COMSIG_MOB_APPLY_DAMAGE)
	if(!success)
		return
	if(user.loc != mound || QDELETED(mound))
		return
	var/turf/T = get_turf(mound)
	if(!T)
		return
	user.forceMove(T)
	playsound(T, 'sound/effects/shovel_dig.ogg', 50, TRUE)
	T.visible_message(span_warning("[user] выбирается из пепельного холмика!"))
	qdel(mound)
	Remove(user)

/datum/action/innate/ash_unbury/proc/on_unbury_damage(datum/source, damage, damagetype, def_zone, blocked, sharp, used_weapon, spread_damage, forced)
	SIGNAL_HANDLER
	damage_interrupt = TRUE

/datum/action/innate/ash_unbury/proc/can_continue_unbury()
	return !damage_interrupt

// ============================================================
// HELPER PROCS
// ============================================================

/proc/turf_has_ash_mound(turf/T)
	for(var/atom/content in T)
		if(istype(content, /obj/structure/closet/ash_mound))
			return TRUE
	return FALSE

/proc/add_unbury_action(mob/living/L)
	if(!L.client)
		return
	if(!locate(/datum/action/innate/ash_unbury) in L.actions)
		var/datum/action/innate/ash_unbury/A = new()
		A.Grant(L)

/proc/remove_unbury_action(mob/living/L)
	if(!L.client)
		return
	var/datum/action/innate/ash_unbury/A = locate(/datum/action/innate/ash_unbury) in L.actions
	if(A)
		A.Remove(L)

// Checks if an item or structure can be buried (not anchored, not large)
/proc/can_bury_structure(atom/movable/AM)
	if(isitem(AM))
		var/obj/item/I = AM
		return !I.anchored
	if(istype(AM, /obj/structure))
		var/obj/structure/S = AM
		if(S.anchored)
			return FALSE
		if(istype(S, /obj/structure/window))
			return FALSE
		if(istype(S, /obj/structure/grille))
			return FALSE
		if(istype(S, /obj/structure/table))
			return FALSE
		if(istype(S, /obj/structure/rack))
			return FALSE
		if(istype(S, /obj/structure/closet/ash_mound))
			return FALSE
		return TRUE
	return FALSE

// Buries a mob (self or another) along with all unanchored items/structures and unconscious mobs on the turf
/proc/bury_mob(mob/living/target, mob/user, time_to_bury)
	var/turf/T = get_turf(target)
	if(!istype(T, /turf/simulated/floor/plating/asteroid))
		to_chat(user, span_warning("Здесь неподходящая поверхность для закапывания."))
		return
	if(turf_has_ash_mound(T))
		to_chat(user, span_warning("Здесь уже есть пепельный холмик."))
		return
	if(target == user)
		to_chat(user, span_notice("Вы начинаете закапываться в пепел..."))
	else
		to_chat(user, span_notice("Вы начинаете закапывать [target]..."))
	playsound(T, 'sound/effects/shovel_dig.ogg', 50, TRUE)
	if(!do_after(user, time_to_bury, target = target))
		return
	if(get_turf(target) != T)
		return
	var/obj/structure/closet/ash_mound/mound = new(T)
	for(var/atom/movable/AM in T.contents)
		if(AM == mound)
			continue
		if(isliving(AM))
			var/mob/living/L = AM
			if(L.stat >= UNCONSCIOUS)
				L.forceMove(mound)
		else if(isitem(AM) || istype(AM, /obj/structure))
			if(can_bury_structure(AM))
				AM.forceMove(mound)
	target.forceMove(mound)
	playsound(T, 'sound/effects/shovel_dig.ogg', 50, TRUE)
	T.visible_message(span_warning("[target] зарывается в пепел, и всё вокруг исчезает под холмиком."))
	add_unbury_action(target)

// Buries a single item/structure without mobs
/proc/bury_thing(atom/movable/AM, mob/user, time_to_bury)
	var/turf/T = get_turf(AM)
	if(!istype(T, /turf/simulated/floor/plating/asteroid))
		to_chat(user, span_warning("Здесь неподходящая поверхность для закапывания."))
		return
	if(turf_has_ash_mound(T))
		to_chat(user, span_warning("Здесь уже есть пепельный холмик."))
		return
	to_chat(user, span_notice("Вы начинаете закапывать [AM]..."))
	playsound(T, 'sound/effects/shovel_dig.ogg', 50, TRUE)
	if(!do_after(user, time_to_bury, target = AM))
		return
	if(get_turf(AM) != T)
		return
	var/obj/structure/closet/ash_mound/mound = new(T)
	for(var/atom/movable/thing in T.contents)
		if(thing == mound)
			continue
		if(isitem(thing) || istype(thing, /obj/structure))
			if(can_bury_structure(thing))
				thing.forceMove(mound)
	playsound(T, 'sound/effects/shovel_dig.ogg', 50, TRUE)
	T.visible_message(span_warning("[user] закапывает [AM], и всё вокруг исчезает под холмиком."))
