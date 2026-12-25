## InkFx.gd — 角色材質參數的小工具（Autoload 或靜態呼叫皆可）
## Skeleton2D 角色的每個 Polygon2D 肢體都有自己的 ShaderMaterial，
## 所以受擊、消散、霸體要對整棵子樹一起設定。
class_name InkFx
extends RefCounted


## 對 node 本身與其所有子節點中，使用 ShaderMaterial 的 CanvasItem 設定參數。
static func set_param_recursive(node: Node, param: StringName, value: Variant) -> void:
	var ci: CanvasItem = node as CanvasItem
	if ci != null:
		var sm: ShaderMaterial = ci.material as ShaderMaterial
		if sm != null:
			sm.set_shader_parameter(param, value)
	for child: Node in node.get_children():
		set_param_recursive(child, param, value)


## 若多個角色共用同一個 ShaderMaterial，參數會互相影響。
## 生成角色時呼叫一次，讓每個角色（含每個肢體）拿到自己的材質副本。
static func make_materials_unique(node: Node) -> void:
	var ci: CanvasItem = node as CanvasItem
	if ci != null and ci.material is ShaderMaterial:
		ci.material = ci.material.duplicate()
	for child: Node in node.get_children():
		make_materials_unique(child)


## 受擊瞬間閃一下再退回。color 可換成硃砂紅。
static func hit_flash(owner_node: Node, duration: float = 0.12, color: Color = Color(1, 0.96, 0.92)) -> void:
	set_param_recursive(owner_node, &"hit_flash_color", color)
	set_param_recursive(owner_node, &"hit_flash_amount", 1.0)
	var tw: Tween = owner_node.create_tween()
	tw.tween_method(
		func(v: float) -> void: set_param_recursive(owner_node, &"hit_flash_amount", v),
		1.0, 0.0, duration
	)


## 陣亡化墨。播完發出 finished 由呼叫端決定是否 queue_free。
static func dissolve(owner_node: Node, duration: float = 0.8) -> Tween:
	var tw: Tween = owner_node.create_tween()
	tw.tween_method(
		func(v: float) -> void: set_param_recursive(owner_node, &"ink_dissolve_amount", v),
		0.0, 1.0, duration
	).set_trans(Tween.TRANS_SINE)
	return tw
