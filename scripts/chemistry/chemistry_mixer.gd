extends RefCounted
class_name ChemistryMixer
## Handles mixing ingredients to create new chemicals

## Result status enum
enum MixResult { SUCCESS, WARNING, FAILURE, DANGEROUS }

## Mix multiple ingredients together
## Returns Dictionary with "chemical" (Chemical) and "result" (MixResult)
static func mix_ingredients(ingredients: Array[Dictionary]) -> Dictionary:
	if ingredients.is_empty():
		return {"chemical": null, "result": MixResult.FAILURE, "message": "No ingredients"}
	
	# Load all ingredient data
	var ingredient_data: Array[Dictionary] = []
	var total_amount: float = 0.0
	
	for ing in ingredients:
		var id: String = ing.get("id", "")
		var amount: float = ing.get("amount", 0.0)
		var data: Dictionary = DataManager.get_ingredient(id)
		
		if data.is_empty():
			continue
		
		data["_amount"] = amount
		ingredient_data.append(data)
		total_amount += amount
	
	if ingredient_data.is_empty() or total_amount <= 0:
		return {"chemical": null, "result": MixResult.FAILURE, "message": "Invalid ingredients"}
	
	# Check for dangerous combinations first
	var danger_check: Dictionary = _check_dangerous_combinations(ingredient_data)
	if danger_check["is_dangerous"]:
		return {
			"chemical": null,
			"result": MixResult.DANGEROUS,
			"message": danger_check["message"]
		}
	
	# Create the mixed chemical
	var chem: Chemical = Chemical.new()
	
	# Calculate weighted pH
	chem.ph_level = _calculate_weighted_ph(ingredient_data, total_amount)
	
	# Determine dominant solvent
	chem.solvent_type = _determine_dominant_solvent(ingredient_data)
	
	# Calculate strength
	chem.strength = _calculate_strength(ingredient_data, total_amount)
	
	# Combine properties
	_combine_properties(chem, ingredient_data)
	
	# Calculate danger level
	chem.danger_level = _calculate_danger_level(ingredient_data)
	
	# Calculate color (average)
	chem.color = _calculate_color(ingredient_data, total_amount)
	
	# Store source ingredients
	chem.source_ingredients.assign(ingredients)
	
	# Check for recipe match
	var recipe_match: Dictionary = RecipeManager.check_recipe_match(ingredients)
	var result: MixResult = MixResult.SUCCESS
	var message: String = "Mixture created successfully"
	
	if recipe_match["matched"]:
		chem.matched_recipe_id = recipe_match["recipe_id"]
		chem.display_name = recipe_match["display_name"]
		
		# Apply recipe bonuses
		var bonuses: Dictionary = recipe_match.get("bonuses", {})
		if bonuses.has("strength_bonus"):
			chem.strength = min(100, chem.strength + bonuses["strength_bonus"])
		
		message = "Created " + chem.display_name + "!"
	else:
		chem.display_name = "Custom Mixture"
	
	# Warning for high danger
	if chem.danger_level >= 5:
		result = MixResult.WARNING
		message += " (Caution: High danger level)"
	
	return {
		"chemical": chem,
		"result": result,
		"message": message
	}


## Check for dangerous ingredient combinations
static func _check_dangerous_combinations(ingredients: Array[Dictionary]) -> Dictionary:
	var has_bleach: bool = false
	var has_ammonia: bool = false
	var has_strong_acid: bool = false
	var has_strong_base: bool = false
	
	for ing in ingredients:
		var props: Array = ing.get("properties", [])
		var incompatible: Array = ing.get("incompatible_with", [])
		var ph: float = ing.get("ph_contribution", 7.0)
		
		if "whitener" in props or "mold_killer" in props:
			has_bleach = true
		if "ammonia" in ing.get("ingredient_id", "") or "ammonia" in str(props):
			has_ammonia = true
		if ph < 2:
			has_strong_acid = true
		if ph > 12:
			has_strong_base = true
		
		# Check incompatibility lists
		for other_ing in ingredients:
			var other_id: String = other_ing.get("ingredient_id", str(other_ing.get("id", "")))
			if other_id in incompatible:
				return {
					"is_dangerous": true,
					"message": "⚠️ DANGEROUS: %s and %s should never be mixed!" % [
						ing.get("display_name", "Unknown"),
						other_ing.get("display_name", "Unknown")
					]
				}
	
	# Bleach + Ammonia = Toxic gas
	if has_bleach and has_ammonia:
		return {
			"is_dangerous": true,
			"message": "⚠️ TOXIC: Bleach + Ammonia creates toxic chloramine gas!"
		}
	
	# Strong acid + strong base = violent reaction
	if has_strong_acid and has_strong_base:
		return {
			"is_dangerous": true,
			"message": "⚠️ DANGER: Strong acid + strong base causes violent reaction!"
		}
	
	return {"is_dangerous": false, "message": ""}


## Calculate weighted average pH
static func _calculate_weighted_ph(ingredients: Array[Dictionary], total: float) -> float:
	var weighted_sum: float = 0.0
	
	for ing in ingredients:
		var ph: float = ing.get("ph_contribution", 7.0)
		var amount: float = ing.get("_amount", 0.0)
		weighted_sum += ph * amount
	
	return weighted_sum / total


## Determine the dominant solvent type
static func _determine_dominant_solvent(ingredients: Array[Dictionary]) -> String:
	var solvent_amounts: Dictionary = {
		"water": 0.0,
		"oil": 0.0,
		"alcohol": 0.0,
		"solvent": 0.0
	}
	
	for ing in ingredients:
		var solvent: String = ing.get("solvent_type", "water")
		var amount: float = ing.get("_amount", 0.0)
		if solvent_amounts.has(solvent):
			solvent_amounts[solvent] += amount
	
	var max_solvent: String = "water"
	var max_amount: float = 0.0
	
	for solvent in solvent_amounts:
		if solvent_amounts[solvent] > max_amount:
			max_amount = solvent_amounts[solvent]
			max_solvent = solvent
	
	return max_solvent


## Calculate overall strength
static func _calculate_strength(ingredients: Array[Dictionary], total: float) -> int:
	var weighted_sum: float = 0.0
	
	for ing in ingredients:
		var strength: int = ing.get("strength", 50)
		var amount: float = ing.get("_amount", 0.0)
		weighted_sum += strength * amount
	
	return int(weighted_sum / total)


## Combine special properties from all ingredients
static func _combine_properties(chem: Chemical, ingredients: Array[Dictionary]) -> void:
	for ing in ingredients:
		var props: Array = ing.get("properties", [])
		
		if "surfactant" in props:
			chem.has_surfactant = true
		if "enzyme" in props:
			chem.has_enzyme = true
		if "abrasive" in props:
			chem.has_abrasive = true
		if "whitener" in props or "mold_killer" in props:
			chem.has_bleach = true
		if "acidic" in props:
			chem.is_acidic = true
		if "basic" in props:
			chem.is_basic = true
		if "degreaser" in props:
			chem.is_degreaser = true
		if "disinfectant" in props:
			chem.is_disinfectant = true


## Calculate overall danger level
static func _calculate_danger_level(ingredients: Array[Dictionary]) -> int:
	var max_danger: int = 0
	
	for ing in ingredients:
		var danger: int = ing.get("danger_level", 0)
		max_danger = max(max_danger, danger)
	
	# Mixing dangerous chemicals increases danger
	var dangerous_count: int = 0
	for ing in ingredients:
		if ing.get("danger_level", 0) >= 3:
			dangerous_count += 1
	
	if dangerous_count > 1:
		max_danger = min(10, max_danger + dangerous_count - 1)
	
	return max_danger


## Calculate average color
static func _calculate_color(ingredients: Array[Dictionary], total: float) -> Color:
	var r: float = 0.0
	var g: float = 0.0
	var b: float = 0.0
	
	for ing in ingredients:
		var color_string: String = ing.get("color", "#AACCFF")
		var color: Color = Color.from_string(color_string, Color.WHITE)
		var amount: float = ing.get("_amount", 0.0)
		
		r += color.r * amount
		g += color.g * amount
		b += color.b * amount
	
	return Color(r / total, g / total, b / total, 0.8)
