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


## Receita que junta estes dois componentes (ou null).
func get_recipe_for(item1: Item, item2: Item) -> ItemRecipe:
	if not item1 or not item2 or not item1.component or not item2.component:
		return null
	return _get_recipe_from_components(item1, item2)


## Todas as receitas que usam este componente.
func get_recipes_using(item: Item) -> Array[ItemRecipe]:
	var result: Array[ItemRecipe] = []
	for recipe: ItemRecipe in recipes:
		if recipe.result and (recipe.source_item_1.id == item.id or recipe.source_item_2.id == item.id):
			result.append(recipe)
	return result


## Receita que produz este item combinado (ou null).
func get_recipe_producing(item: Item) -> ItemRecipe:
	for recipe: ItemRecipe in recipes:
		if recipe.result and recipe.result.id == item.id:
			return recipe
	return null


## Texto (BBCode) do tooltip de um item: efeito + receitas.
func describe(item: Item) -> String:
	var lines: PackedStringArray = [item.description, ""]
	if item.component:
		lines.append("[color=#8a8f98]COMBINA COM:[/color]")
		for recipe in get_recipes_using(item):
			var other := recipe.get_other_source_item(item)
			lines.append("+ [color=#9fd3ff]%s[/color]  =  [color=#fafa82]%s[/color]" % [other.name, recipe.result.name])
		lines.append("")
		lines.append("[color=#8a8f98]Arraste sobre uma unidade (ou outro componente) para ver o resultado.[/color]")
	else:
		var recipe := get_recipe_producing(item)
		if recipe:
			lines.append("[color=#8a8f98]FEITO COM:[/color] [color=#9fd3ff]%s[/color] + [color=#9fd3ff]%s[/color]" % [
				recipe.source_item_1.name, recipe.source_item_2.name])
	return "\n".join(lines)
