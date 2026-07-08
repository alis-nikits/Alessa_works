/// Tracks ash buildup on living mobs during ash storms and renders a grey overlay.
/datum/component/ash_coating
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/ash_level = 0
	var/ash_overlay_key = "ash_coating"

/datum/component/ash_coating/Initialize()
	. = ..()
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE
	RegisterSignal(parent, COMSIG_LIVING_LIFE, PROC_REF(on_life))

/datum/component/ash_coating/UnregisterFromParent()
	. = ..()
	var/mob/living/living_parent = parent
	living_parent.cut_overlay(ash_overlay_key)

/datum/component/ash_coating/proc/on_life(datum/source, seconds_per_tick)
	SIGNAL_HANDLER
	if(ash_level <= 0)
		return
	if(is_in_ash_storm())
		return
	ash_level = max(ash_level - 0.1 * seconds_per_tick, 0)
	update_overlay()

/datum/component/ash_coating/proc/add_ash(amount)
	var/mob/living/living_parent = parent
	if(istype(living_parent.loc, /obj/structure/closet/ash_mound))
		return
	ash_level = min(ash_level + amount, 100)
	update_overlay()

/datum/component/ash_coating/proc/is_in_ash_storm()
	var/mob/living/living_parent = parent
	var/turf/mob_turf = get_turf(living_parent)
	if(!istype(mob_turf, /turf/simulated/floor/plating/asteroid))
		return FALSE
	for(var/datum/weather/ash_storm/storm as anything in SSweather.processing)
		if(storm.stage != MAIN_STAGE)
			continue
		if(!(mob_turf.z in storm.impacted_z_levels))
			continue
		if(!(get_area(living_parent) in storm.impacted_areas))
			continue
		return TRUE
	return FALSE

/datum/component/ash_coating/proc/update_overlay()
	var/mob/living/living_parent = parent
	living_parent.cut_overlay(ash_overlay_key)
	if(ash_level <= 30)
		return
	var/mutable_appearance/ash_overlay = mutable_appearance(living_parent.icon, living_parent.icon_state, layer = living_parent.layer + 0.05)
	ash_overlay.color = ash_level > 70 ? "#404040" : "#808080"
	ash_overlay.alpha = clamp((ash_level - 30) * 2, 0, 100)
	living_parent.add_overlay(ash_overlay, ash_overlay_key)

/proc/apply_ash_coating(mob/living/target, amount)
	var/datum/component/ash_coating/coat = target.GetComponent(/datum/component/ash_coating)
	if(!coat)
		coat = target.AddComponent(/datum/component/ash_coating)
	coat.add_ash(amount)
