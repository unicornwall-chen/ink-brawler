class_name FloorPlane
extends RefCounted
## 可走地面的範圍與遠近比例。畫面越下方離鏡頭越近，角色越大。

const TOP: float = 690.0
const BOTTOM: float = 1048.0
const FAR_SCALE: float = 0.86
const NEAR_SCALE: float = 1.12
## 縱深方向走得比左右慢一點，才有斜俯視的感覺。
const DEPTH_SPEED: float = 0.72

static var enabled: bool = false

static func view_scale(y: float) -> float:
	if not enabled:
		return 1.0
	return lerpf(FAR_SCALE, NEAR_SCALE, clampf((y - TOP) / (BOTTOM - TOP), 0.0, 1.0))

static func clamp_y(y: float, margin: float = 12.0) -> float:
	return clampf(y, TOP + margin, BOTTOM - margin)
