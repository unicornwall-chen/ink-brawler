class_name HurtboxComponent
extends Area2D
## 受擊開關。monitoring 關閉時（例如陣亡、復活中）不會被任何攻擊選為目標。

@export var actor_path: NodePath
var actor: Actor25D

func _ready() -> void:
	if actor == null:
		if actor_path != NodePath():
			actor = get_node_or_null(actor_path) as Actor25D
		else:
			var n: Node = get_parent()
			while n and not (n is Actor25D):
				n = n.get_parent()
			actor = n as Actor25D

func is_hittable() -> bool:
	return monitoring and actor != null and actor.alive and not actor.invulnerable
