extends Resource
class_name Chemical
## Represents a crafted or base chemical mixture

## pH level (0-14, 7 is neutral)
@export_range(0, 14) var ph_level: float = 7.0

## Solvent type
@export_enum("water", "oil", "alcohol", "solvent") var solvent_type: String = "water"

## Cleaning strength (0-100)
@export_range(0, 100) var strength: int = 50

## Special properties
@export var has_surfactant: bool = false
@export var has_enzyme: bool = false
@export var has_abrasive: bool = false
@export var has_bleach: bool = false
@export var is_acidic: bool = false
@export var is_basic: bool = false
@export var is_degreaser: bool = false
@export var is_disinfectant: bool = false

## Danger level (0-10)
@export_range(0, 10) var danger_level: int = 0

## Display properties
@export var display_name: String = "Custom Mixture"
@export var color: Color = Color(0.7, 0.8, 1.0, 0.8)

## Viscosity (affects application, 0=watery, 100=thick gel)
@export_range(0, 100) var viscosity: int = 20

## Recipe ID if this matches a known recipe
var matched_recipe_id: String = ""

## Original ingredients used to create this
var source_ingredients: Array[Dictionary] = []


func _init() -> void:
	pass


## Create chemical from ingredient data
static func create_from_ingredient(ingredient_id: String) -> Chemical:
	var chem: Chemical = Chemical.new()
	var data: Dictionary = DataManager.get_ingredient(ingredient_id)
	
	if data.is_empty():
		return chem
	
	chem.display_name = data.get("display_name", ingredient_id)
	chem.ph_level = data.get("ph_contribution", 7.0)
	chem.solvent_type = data.get("solvent_type", "water")
	chem.strength = data.get("strength", 50)
	chem.danger_level = data.get("danger_level", 0)
	
	var color_string: String = data.get("color", "#AACCFF")
	chem.color = Color.from_string(color_string, Color(0.7, 0.8, 1.0))
	
	var properties: Array = data.get("properties", [])
	chem.has_surfactant = "surfactant" in properties
	chem.has_enzyme = "enzyme" in properties
	chem.has_abrasive = "abrasive" in properties
	chem.has_bleach = "whitener" in properties or "mold_killer" in properties
	chem.is_acidic = "acidic" in properties
	chem.is_basic = "basic" in properties
	chem.is_degreaser = "degreaser" in properties
	chem.is_disinfectant = "disinfectant" in properties
	
	chem.source_ingredients = [{"id": ingredient_id, "amount": 100}]
	
	return chem


## Get all special properties as array
func get_properties() -> Array[String]:
	var props: Array[String] = []
	if has_surfactant:
		props.append("surfactant")
	if has_enzyme:
		props.append("enzyme")
	if has_abrasive:
		props.append("abrasive")
	if has_bleach:
		props.append("bleach")
	if is_acidic:
		props.append("acidic")
	if is_basic:
		props.append("basic")
	if is_degreaser:
		props.append("degreaser")
	if is_disinfectant:
		props.append("disinfectant")
	return props


## Get description for UI
func get_description() -> String:
	var desc: String = display_name + "\n"
	desc += "pH: %.1f (%s)\n" % [ph_level, _get_ph_description()]
	desc += "Strength: %d%%\n" % strength
	desc += "Solvent: %s\n" % solvent_type.capitalize()
	
	var props: Array[String] = get_properties()
	if not props.is_empty():
		desc += "Properties: " + ", ".join(props)
	
	if danger_level > 0:
		desc += "\n⚠️ Danger Level: %d/10" % danger_level
	
	return desc


## Get pH description
func _get_ph_description() -> String:
	if ph_level < 3:
		return "Strong Acid"
	elif ph_level < 6:
		return "Acidic"
	elif ph_level < 8:
		return "Neutral"
	elif ph_level < 11:
		return "Basic"
	else:
		return "Strong Base"


## Get properties dictionary for cleaning calculator
func get_cleaning_properties() -> Dictionary:
	return {
		"ph": ph_level,
		"solvent_type": solvent_type,
		"strength": strength,
		"properties": get_properties(),
		"danger_level": danger_level
	}


## Serialize to dictionary for saving
func serialize() -> Dictionary:
	return {
		"display_name": display_name,
		"ph_level": ph_level,
		"solvent_type": solvent_type,
		"strength": strength,
		"has_surfactant": has_surfactant,
		"has_enzyme": has_enzyme,
		"has_abrasive": has_abrasive,
		"has_bleach": has_bleach,
		"is_acidic": is_acidic,
		"is_basic": is_basic,
		"is_degreaser": is_degreaser,
		"is_disinfectant": is_disinfectant,
		"danger_level": danger_level,
		"color": color.to_html(),
		"viscosity": viscosity,
		"matched_recipe_id": matched_recipe_id,
		"source_ingredients": source_ingredients
	}


## Deserialize from dictionary
static func deserialize(data: Dictionary) -> Chemical:
	var chem: Chemical = Chemical.new()
	chem.display_name = data.get("display_name", "Unknown")
	chem.ph_level = data.get("ph_level", 7.0)
	chem.solvent_type = data.get("solvent_type", "water")
	chem.strength = data.get("strength", 50)
	chem.has_surfactant = data.get("has_surfactant", false)
	chem.has_enzyme = data.get("has_enzyme", false)
	chem.has_abrasive = data.get("has_abrasive", false)
	chem.has_bleach = data.get("has_bleach", false)
	chem.is_acidic = data.get("is_acidic", false)
	chem.is_basic = data.get("is_basic", false)
	chem.is_degreaser = data.get("is_degreaser", false)
	chem.is_disinfectant = data.get("is_disinfectant", false)
	chem.danger_level = data.get("danger_level", 0)
	chem.color = Color.from_string(data.get("color", "#AACCFF"), Color.WHITE)
	chem.viscosity = data.get("viscosity", 20)
	chem.matched_recipe_id = data.get("matched_recipe_id", "")
	return chem
