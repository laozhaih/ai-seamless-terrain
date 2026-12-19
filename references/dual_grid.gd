@tool
extends TileMapLayer
## 四层 16 格双网格笔刷（Dual-Grid Autotile）—— Godot 4.4+
##
## 原理：逻辑网格 = 「这一格是什么地表」；视觉网格 = 「这一格的四角怎么接」。
## 两者错开半格（-0.5, -0.5），16 格瓦片正好覆盖全部拐角组合，
## 于是笔刷一涂，弯道 / 水岸的自动圆角是免费得到的。
##
## 用法：
##   1. 建两个 TileMapLayer：Logic（本脚本挂在 Visual 上，Logic 作为引用）
##   2. Visual.position = Vector2(-tile_w / 2.0, -tile_h / 2.0)   ← 这就是 (-0.5, -0.5) 格偏移
##   3. Visual.tile_set 里准备 4x4 = 16 格 atlas：atlas 坐标 (mask % 4, mask / 4)
##      bit 0 = NW, bit 1 = NE, bit 2 = SW, bit 3 = SE（哪个角有地表就置 1）
##   4. 涂地表只调 paint_cell(cell)，不要直接 set_cell 到视觉层
##
## 4 层地表（草地 / 碎石 / 水面 / 石板）各来一份，或做成一个字典在一层里分 atlas source。

@export var logic_layer: TileMapLayer
@export var terrain_source_id: int = 0
## 每格 16 张瓦片在 atlas 里的排布：{ mask: Vector2i }
@export var atlas_coords_for_mask: Dictionary = {}
@export var columns: int = 4
@export var rows: int = 4
## 是否在 _ready 时整图重建（编辑器里改完逻辑层可以手动调 rebuild_all）
@export var rebuild_on_ready: bool = true

const OFF := Vector2i(-1, -1)


func _ready() -> void:
	if rebuild_on_ready and logic_layer:
		rebuild_all()


## 在逻辑层涂一格，并刷新它周围的 4 个视觉格
func paint_cell(cell: Vector2i) -> void:
	if not logic_layer:
		push_warning("ai-seamless-terrain: logic_layer 未设置")
		return
	logic_layer.set_cell(cell, terrain_source_id, Vector2i.ZERO)
	for dx in [0, 1]:
		for dy in [0, 1]:
			_refresh_dual(cell + Vector2i(dx, dy))


## 擦掉逻辑层一格，并刷新它周围的 4 个视觉格
func erase_cell_logic(cell: Vector2i) -> void:
	if not logic_layer:
		return
	logic_layer.erase_cell(cell)
	for dx in [0, 1]:
		for dy in [0, 1]:
			_refresh_dual(cell + Vector2i(dx, dy))


## 单个视觉格：由它 4 个角对应的逻辑格推导 bitmask
func _refresh_dual(c: Vector2i) -> void:
	var m := 0
	# 视觉格的 4 个角在逻辑网格里的坐标
	var corners := [
		[c + Vector2i(-1, -1), 1],  # NW
		[c + Vector2i(0, -1), 2],   # NE
		[c + Vector2i(-1, 0), 4],   # SW
		[c + Vector2i(0, 0), 8],    # SE
	]
	for pair in corners:
		if _has_logic(pair[0]):
			m |= pair[1]
	if m == 0:
		erase_cell(c)
	else:
		set_cell(c, terrain_source_id, _atlas_for(m))


func _has_logic(cell: Vector2i) -> bool:
	return logic_layer and logic_layer.get_cell_source_id(cell) != -1


func _atlas_for(mask: int) -> Vector2i:
	if atlas_coords_for_mask.has(mask):
		return atlas_coords_for_mask[mask]
	if columns * rows < 16:
		push_warning("ai-seamless-terrain: atlas 小于 4x4=16 格，无法覆盖全部拐角组合")
	return Vector2i(mask % columns, mask / columns)


## 整图重建：清空视觉层，按逻辑层重算所有涉及的视觉格
func rebuild_all() -> void:
	if not logic_layer:
		return
	clear()
	var cells := logic_layer.get_used_cells()
	var seen := {}
	for cell in cells:
		for dx in [0, 1]:
			for dy in [0, 1]:
				var d: Vector2i = cell + Vector2i(dx, dy)
				if not seen.has(d):
					seen[d] = true
					_refresh_dual(d)


## —— 交互层示例（B3）————————————————————————————
## 水岸沫花 / 雪地脚印 / 踩草分浪，都只是「再挂一个双网格层 + 换一套 16 格瓦片」。
## 例如沫花层：只在 bitmask 属于水岸组合（例如水 + 非水相邻）时 set_cell。
func refresh_foam(foam_layer: TileMapLayer, foam_source_id: int) -> void:
	if not logic_layer or not foam_layer:
		return
	foam_layer.clear()
	for c in get_used_cells():
		var m := 0
		if _has_logic(c + Vector2i(-1, -1)): m |= 1
		if _has_logic(c + Vector2i(0, -1)): m |= 2
		if _has_logic(c + Vector2i(-1, 0)): m |= 4
		if _has_logic(c): m |= 8
		if m != 0 and m != 15:  # 只在边界处铺沫花
			foam_layer.set_cell(c, foam_source_id, Vector2i(m % 4, m / 4))
