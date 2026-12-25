// ink_character.gdshader — 角色「現代水墨＋受擊回饋」
// 適用：Godot 4.3+ Compatibility 渲染器（GLES3 / WebGL2），只用 canvas_item 功能，不讀螢幕。
// 掛法：角色的 Sprite2D / AnimatedSprite2D / Polygon2D（Skeleton2D 底下的肢體）→ Material → ShaderMaterial。
// 注意：Skeleton2D 角色每個肢體各有材質，受擊時要一起設參數，見 InkFx.gd 的 set_param_recursive()。
shader_type canvas_item;
render_mode blend_mix;

// ---- 貼圖 ----
uniform sampler2D paper_tex : repeat_enable, filter_linear;   // 可平鋪的宣紙纖維灰階圖；沒指定時用內建程式雜訊
uniform bool use_paper_tex = false;

// ---- 水墨風格 ----
uniform float paper_strength : hint_range(0.0, 1.0) = 0.12;   // 宣紙纖維疊加強度（淡淡的就好）
uniform float paper_scale : hint_range(0.5, 16.0) = 4.0;      // 纖維紋理密度
uniform float ink_edge_strength : hint_range(0.0, 1.0) = 0.45; // 墨邊強化
uniform float ink_edge_width : hint_range(0.5, 4.0) = 1.5;    // 墨邊取樣距離（像素）
uniform float ink_wash : hint_range(0.0, 1.0) = 0.15;         // 淡彩化：稍微降低飽和、提亮，讓顏色像水彩
uniform vec4 ink_color : source_color = vec4(0.08, 0.08, 0.10, 1.0); // 墨色

// ---- 受擊回饋 ----
uniform float hit_flash_amount : hint_range(0.0, 1.0) = 0.0;   // 0 = 無，1 = 全閃
uniform vec4 hit_flash_color : source_color = vec4(1.0, 0.96, 0.92, 1.0); // 預設閃白；硃砂紅可用 (0.86, 0.20, 0.16)
uniform float hit_flash_ink_keep : hint_range(0.0, 1.0) = 0.35; // 閃光時保留多少墨邊，避免變一塊死白

// ---- 水墨消散（陣亡）----
uniform float ink_dissolve_amount : hint_range(0.0, 1.0) = 0.0; // 0 = 完整，1 = 完全消散
uniform float dissolve_scale : hint_range(1.0, 20.0) = 7.0;
uniform float dissolve_edge : hint_range(0.01, 0.3) = 0.08;   // 消散邊緣寬度
uniform vec4 dissolve_edge_color : source_color = vec4(0.05, 0.05, 0.07, 1.0); // 邊緣濃墨
uniform float dissolve_upward : hint_range(0.0, 1.0) = 0.35;  // 由下往上暈開的程度

// ---- 霸體金光外框（BOSS）----
uniform float super_armor_tint : hint_range(0.0, 1.0) = 0.0;
uniform vec4 super_armor_color : source_color = vec4(1.0, 0.80, 0.30, 1.0);
uniform float super_armor_width : hint_range(1.0, 6.0) = 3.0;  // 外框寬度（像素）
uniform float super_armor_pulse_speed : hint_range(0.0, 12.0) = 5.0;

varying vec2 world_uv;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += amp * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.7);
		amp *= 0.5;
	}
	return v;
}

// 宣紙纖維：大塊雲狀暈染 + 細纖維
float paper(vec2 uv) {
	if (use_paper_tex) {
		return texture(paper_tex, uv).r;
	}
	float clouds = fbm(uv * 3.0);
	float fiber = vnoise(uv * vec2(40.0, 9.0)) * 0.5 + vnoise(uv * vec2(9.0, 40.0)) * 0.5;
	return mix(clouds, fiber, 0.35);
}

void vertex() {
	// 用世界座標當紙紋座標，角色移動時紙紋不會跟著滑動，比較像畫在紙上
	world_uv = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy / 256.0;
}

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;

	// 1) 宣紙纖維疊加（只作用在不透明處）
	float p = paper(world_uv * paper_scale);
	col.rgb *= mix(1.0, 0.82 + 0.36 * p, paper_strength);

	// 2) 淡彩化
	float lum = dot(col.rgb, vec3(0.299, 0.587, 0.114));
	col.rgb = mix(col.rgb, mix(vec3(lum), col.rgb, 0.75) * 1.04, ink_wash);

	// 3) 微墨邊：自身在輪廓內側、且旁邊有透明像素 → 加深成墨線
	float e = ink_edge_width;
	float a_min = col.a;
	a_min = min(a_min, texture(TEXTURE, UV + vec2( px.x * e, 0.0)).a);
	a_min = min(a_min, texture(TEXTURE, UV + vec2(-px.x * e, 0.0)).a);
	a_min = min(a_min, texture(TEXTURE, UV + vec2(0.0,  px.y * e)).a);
	a_min = min(a_min, texture(TEXTURE, UV + vec2(0.0, -px.y * e)).a);
	a_min = min(a_min, texture(TEXTURE, UV + vec2( px.x,  px.y) * e * 0.707).a);
	a_min = min(a_min, texture(TEXTURE, UV + vec2(-px.x, -px.y) * e * 0.707).a);
	float inner_edge = clamp(col.a - a_min, 0.0, 1.0);
	// 墨邊濃淡跟著紙紋變化，才有毛筆乾濕不一的感覺
	float edge_ink = inner_edge * ink_edge_strength * (0.7 + 0.6 * p);
	col.rgb = mix(col.rgb, ink_color.rgb, clamp(edge_ink, 0.0, 1.0));

	// 4) 霸體金光外框：找透明處旁邊的不透明像素 → 外側描金邊
	if (super_armor_tint > 0.001) {
		float w = super_armor_width;
		float a_max = col.a;
		a_max = max(a_max, texture(TEXTURE, UV + vec2( px.x * w, 0.0)).a);
		a_max = max(a_max, texture(TEXTURE, UV + vec2(-px.x * w, 0.0)).a);
		a_max = max(a_max, texture(TEXTURE, UV + vec2(0.0,  px.y * w)).a);
		a_max = max(a_max, texture(TEXTURE, UV + vec2(0.0, -px.y * w)).a);
		a_max = max(a_max, texture(TEXTURE, UV + vec2( px.x,  px.y) * w * 0.707).a);
		a_max = max(a_max, texture(TEXTURE, UV + vec2(-px.x,  px.y) * w * 0.707).a);
		a_max = max(a_max, texture(TEXTURE, UV + vec2( px.x, -px.y) * w * 0.707).a);
		a_max = max(a_max, texture(TEXTURE, UV + vec2(-px.x, -px.y) * w * 0.707).a);
		float outer = clamp(a_max - col.a, 0.0, 1.0);
		float pulse = 0.75 + 0.25 * sin(TIME * super_armor_pulse_speed);
		float glow = outer * super_armor_tint * pulse;
		col.rgb = mix(col.rgb, super_armor_color.rgb, glow);
		col.a = max(col.a, glow * super_armor_color.a);
		// 本體也輕輕鍍一層金
		col.rgb = mix(col.rgb, col.rgb * super_armor_color.rgb * 1.2, 0.25 * super_armor_tint * col.a);
	}

	// 5) 受擊閃白／硃砂紅
	if (hit_flash_amount > 0.001) {
		vec3 flash = mix(hit_flash_color.rgb, mix(hit_flash_color.rgb, ink_color.rgb, edge_ink), hit_flash_ink_keep);
		col.rgb = mix(col.rgb, flash, hit_flash_amount);
	}

	// 6) 水墨消散：雜訊 + 由下往上，邊緣留下一圈濃墨，再往外暈淡
	if (ink_dissolve_amount > 0.001) {
		float n = fbm(world_uv * dissolve_scale * 2.0);
		n = mix(n, n * 0.7 + (1.0 - UV.y) * 0.3, dissolve_upward);
		float t = ink_dissolve_amount * (1.0 + dissolve_edge * 2.0);
		float d = n - t + dissolve_edge;
		float keep = smoothstep(0.0, dissolve_edge, d);
		float rim = (1.0 - smoothstep(dissolve_edge, dissolve_edge * 2.0, d)) * keep;
		col.rgb = mix(col.rgb, dissolve_edge_color.rgb, rim);
		col.a *= keep;
	}

	COLOR = col;
}
