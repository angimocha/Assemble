class_name ItemDB
extends Resource

@export var recipes: Array[ItemRecipe]
## Componentes básicos (recompensas, loja, inventário inicial).
@export var components: Array[Item]
## Itens combinados (recompensas raras e loja).
@export var combined: Array[Item]


func get_recipe_for_new_item(equipped_items: Array[Item], new_item: Item) -> ItemRecipe:
	var components := _get_component_items(equipped_items)
	
	if not new_item.component or components.is_empty():
		return null
	
	# Tenta combinar com cada componente equipado, na ordem.
	for component: Item in components:
		var recipe := _get_recipe_from_components(component, new_item)
		if recipe:
			return recipe
	return null


func _get_component_items(items: Array[Item]) -> Array[Item]:
	return items.filter(
		func(item: Item) -> bool:
			if not item: return false
			return item.component
	)


func _get_recipe_from_components(item1: Item, item2: Item) -> ItemRecipe:
	for recipe: ItemRecipe in recipes:
		if recipe.result and recipe.can_be_combined(item1, item2):
			return recipe
	
	return null
