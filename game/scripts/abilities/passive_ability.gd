class_name PassiveAbility
extends Ability
## Marker ability with no active behaviour (mechanism expertise, precision
## jump, heavy weight). Other systems query `character.has_ability_node(id)`.

@export_multiline var description_key: String = ""
