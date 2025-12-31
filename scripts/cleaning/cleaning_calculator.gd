extends RefCounted
class_name CleaningCalculator
## Static utility class for calculating cleaning effectiveness
## Takes into account stain properties, chemicals, tools, and skills

## Calculate the overall cleaning effectiveness multiplier
## Returns a value from 0.0 (no effect) to 2.0+ (very effective)
static func calculate_effectiveness(
	stain_props: Dictionary,
	chemical_props: Dictionary,
	tool_props: Dictionary,
	skill_bonuses: Dictionary = {}
) -> float:
	
	var effectiveness: float = 0.5  # Base effectiveness
	
	# 1. Solvent match bonus (+0.5 if correct solvent type)
	effectiveness += _calculate_solvent_bonus(stain_props, chemical_props)
	
	# 2. pH match bonus (up to +0.3 for neutralization)
	effectiveness += _calculate_ph_bonus(stain_props, chemical_props)
	
	# 3. Tool effectiveness for this stain type (+0.0 to +0.5)
	effectiveness += _calculate_tool_bonus(stain_props, tool_props)
	
	# 4. Special property bonuses
	effectiveness += _calculate_special_bonuses(stain_props, chemical_props, tool_props)
	
	# 5. Apply skill bonuses
	var cleaning_speed_bonus: float = skill_bonuses.get("cleaning_speed", 1.0)
	effectiveness *= cleaning_speed_bonus
	
	# 6. Difficulty penalty
	var difficulty: int = stain_props.get("difficulty", 1)
	var difficulty_penalty: float = 1.0 - (difficulty - 1) * 0.1  # 0.6 to 1.0
	effectiveness *= difficulty_penalty
	
	return clamp(effectiveness, 0.0, 3.0)


## Calculate solvent match bonus
static func _calculate_solvent_bonus(stain_props: Dictionary, chemical_props: Dictionary) -> float:
	var stain_solubility: String = stain_props.get("solubility", "water")
	var chemical_solvent: String = chemical_props.get("solvent_type", "water")
	
	# Direct match
	if stain_solubility == chemical_solvent:
		return 0.5
	
	# Water is universal base solvent (small bonus)
	if chemical_solvent == "water" and stain_solubility != "insoluble":
		return 0.1
	
	# Alcohol helps with some oil stains
	if stain_solubility == "oil" and chemical_solvent == "alcohol":
		return 0.2
	
	# Insoluble stains get no solvent bonus
	if stain_solubility == "insoluble":
		return 0.0
	
	return 0.0


## Calculate pH neutralization bonus
static func _calculate_ph_bonus(stain_props: Dictionary, chemical_props: Dictionary) -> float:
	var stain_ph: float = float(stain_props.get("ph", 7))
	var chemical_ph: float = float(chemical_props.get("ph", 7.0))
	
	# Neutral stains don't benefit from pH
	if abs(stain_ph - 7.0) < 1.0:
		return 0.0
	
	# Check if chemical can neutralize stain
	# Acidic stains (pH < 7) benefit from basic chemicals (pH > 7)
	# Basic stains (pH > 7) benefit from acidic chemicals (pH < 7)
	
	var stain_is_acidic: bool = stain_ph < 7.0
	var chemical_is_basic: bool = chemical_ph > 7.0
	
	if (stain_is_acidic and chemical_is_basic) or (not stain_is_acidic and not chemical_is_basic):
		# Correct neutralization direction
		var ph_difference: float = abs(stain_ph - chemical_ph)
		var bonus: float = min(ph_difference / 10.0, 0.3)
		return bonus
	
	return 0.0


## Calculate tool effectiveness bonus
static func _calculate_tool_bonus(stain_props: Dictionary, tool_props: Dictionary) -> float:
	var bonus: float = 0.0
	
	var stain_type: String = stain_props.get("stain_type_id", "")
	var tool_effectiveness: Dictionary = tool_props.get("effectiveness", {})
	
	# Check if tool has specific effectiveness for this stain
	if tool_effectiveness.has(stain_type):
		var multiplier: float = tool_effectiveness[stain_type]
		bonus += (multiplier - 1.0) * 0.5  # Convert multiplier to bonus
	
	# Stiffness vs adhesion
	var adhesion: int = stain_props.get("adhesion", 50)
	var stiffness: int = tool_props.get("stiffness", 50)
	
	# High stiffness helps with high adhesion stains
	if adhesion > 70 and stiffness > 60:
		bonus += 0.2
	
	# But too much stiffness on low adhesion is wasteful
	if adhesion < 30 and stiffness > 80:
		bonus -= 0.1
	
	return max(0.0, bonus)


## Calculate special property bonuses (enzymes, bleach, heat, etc.)
static func _calculate_special_bonuses(
	stain_props: Dictionary,
	chemical_props: Dictionary,
	tool_props: Dictionary
) -> float:
	var bonus: float = 0.0
	
	var stain_requires: String = stain_props.get("requires", "")
	var chemical_properties: Array = chemical_props.get("properties", [])
	var has_heat: bool = tool_props.get("provides_heat", false)
	
	# Check if stain requires a specific treatment
	if stain_requires != "":
		match stain_requires:
			"enzyme":
				if "enzyme" in chemical_properties:
					bonus += 0.5
			"bleach":
				if "mold_killer" in chemical_properties or "whitener" in chemical_properties:
					bonus += 0.4
			"acidic":
				if "acidic" in chemical_properties or "descaler" in chemical_properties:
					bonus += 0.4
			"degreaser":
				if "degreaser" in chemical_properties:
					bonus += 0.4
			"solvent":
				var solvent_type: String = chemical_props.get("solvent_type", "water")
				if solvent_type in ["alcohol", "oil", "solvent"]:
					bonus += 0.4
			"heat":
				if has_heat:
					bonus += 0.5
			"cold":
				# Cold treatment would need special handling
				pass
			"scraping":
				# Scraping tools like scrapers
				var tool_type: String = tool_props.get("tool_type", "")
				if tool_type == "scraper":
					bonus += 0.5
	
	# Heat response
	var heat_response: String = stain_props.get("heat_response", "neutral")
	if has_heat:
		match heat_response:
			"softens":
				bonus += 0.3  # Heat helps
			"sets":
				bonus -= 0.3  # Heat makes it worse!
	
	# Surfactant helps with oil-based stains
	if "surfactant" in chemical_properties:
		var solubility: String = stain_props.get("solubility", "water")
		if solubility == "oil":
			bonus += 0.2
	
	# Abrasive helps with buildup/embedded stains
	if "abrasive" in chemical_properties:
		var layer_depth: String = stain_props.get("layer_depth", "surface")
		if layer_depth == "embedded":
			bonus += 0.2
	
	return bonus


## Calculate the risk of damaging the surface
## Returns probability from 0.0 to 1.0
static func calculate_damage_risk(
	surface_type: String,
	chemical_props: Dictionary,
	tool_props: Dictionary
) -> float:
	var risk: float = 0.0
	
	var ph: float = float(chemical_props.get("ph", 7.0))
	var chemical_properties: Array = chemical_props.get("properties", [])
	var stiffness: int = tool_props.get("stiffness", 50)
	var tool_damages: Array = tool_props.get("damages", [])
	
	# Check if tool explicitly damages this surface type
	if surface_type in tool_damages:
		risk += 0.5
	
	# Surface-specific chemical risks
	match surface_type:
		"marble", "stone":
			if ph < 5.0:
				risk += 0.7
		"wood":
			if ph > 11.0:
				risk += 0.5
			if "bleach" in str(chemical_properties):
				risk += 0.3
		"fabric", "carpet":
			if "whitener" in chemical_properties or "bleach" in str(chemical_properties):
				risk += 0.6
		"glass":
			if "abrasive" in chemical_properties:
				risk += 0.4
			if stiffness > 80:
				risk += 0.3
		"metal":
			if ph < 4.0:
				risk += 0.5
		"plastic":
			if "solvent" in str(chemical_props.get("solvent_type", "")):
				risk += 0.4
	
	# Very high stiffness tools risk scratching most surfaces
	if stiffness > 90:
		risk += 0.2
	
	return clamp(risk, 0.0, 1.0)


## Get a hint about what would work better
static func get_cleaning_hint(stain_props: Dictionary, current_effectiveness: float) -> String:
	if current_effectiveness >= 1.0:
		return ""  # Already working well
	
	var stain_requires: String = stain_props.get("requires", "")
	var solubility: String = stain_props.get("solubility", "water")
	var adhesion: int = stain_props.get("adhesion", 50)
	
	# Check what might help
	if stain_requires == "enzyme":
		return "Try an enzyme cleaner for organic stains"
	elif stain_requires == "acidic":
		return "Try an acidic cleaner like vinegar"
	elif stain_requires == "bleach":
		return "Try bleach for mold and mildew"
	elif stain_requires == "heat":
		return "Try using a steam cleaner"
	elif stain_requires == "scraping":
		return "Try using a scraper tool"
	elif solubility == "oil":
		return "Try a degreaser or solvent"
	elif solubility == "alcohol":
		return "Try rubbing alcohol"
	elif solubility == "insoluble":
		return "This stain needs mechanical action or special treatment"
	elif adhesion > 70:
		return "Try a stiffer brush for stubborn stains"
	
	return "Try a different chemical or tool"
