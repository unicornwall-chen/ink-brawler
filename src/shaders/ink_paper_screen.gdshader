// ink_paper_screen.gdshader — 全螢幕「宣紙淡彩氛圍」後處理
// 適用：Godot 4.3+ Compatibility 渲染器。
// 掛法：CanvasLayer（layer 設在遊戲畫面之上、HUD 之下，例如 10；HUD 放 20）
//       └─ ColorRect（anchors 全滿、mouse_filter = Ignore）→ Material → ShaderMaterial
// 原理：hint_screen_texture 讀取這個 ColorRect 之前畫好的畫面，再疊紙紋、暗角、淡彩。
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;   // 不用 mipmap，手機省下每格重建縮圖的時間
uniform sampler2D paper_tex : repeat_enable, filter_linear;
uniform bool use_paper_tex = false;

// ---- 宣紙 ----
uniform float paper_strength : hint_range(0.0, 0.5) = 0.06;   // 極細微
uniform float paper_scale : hint_range(0.5, 8.0) = 2.0;
uniform vec4 paper_tint : source_color = vec4(0.97, 0.94, 0.86, 1.0); // 暖米白紙色
uniform float paper_tint_amount : hint_range(0.0, 1.0) = 0.10;

// ---- 淡彩調色 ----
uniform float saturation : hint_range(0.0, 2.0) = 0.92;
uniform float contrast : hint_range(0.5, 1.5) = 1.03;

// ---- 四角暗角 ----
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.28;
uniform float vignette_softness : hint_range(0.1, 1.5) = 0.75;
uniform vec4 vignette_color : source_color = vec4(0.10, 0.09, 0.08, 1.0);

// ---- 大招奧義：壓暗背景 ----
// 0 = 平常；1 = 完全進入奧義演出
uniform float ultimate_dim : hint_range(0.0, 1.0) = 0.0;
uniform float ultimate_dim_amount : hint_range(0.0, 1.0) = 0.55;  // 背景最多壓暗多少
uniform float ultimate_desaturate : hint_range(0.0, 1.0) = 0.6;   // 背景同時轉灰，像退成水墨
uniform vec4 ultimate_tint : source_color = vec4(0.12, 0.13, 0.18, 1.0);
// 主角周圍保留亮區（突顯主角）。座標是螢幕 UV（0~1），由 InkScreenFx.gd 每幀寫入。
uniform vec2 focus_uv = vec2(0.5, 0.6);
uniform float focus_radius : hint_range(0.0, 1.0) = 0.28;
uniform float focus_softness : hint_range(0.01, 1.0) = 0.25;
uniform float focus_enabled : hint_range(0.0, 1.0) = 1.0;
uniform float screen_aspect = 1.7778; // 螢幕寬/高，腳本自動寫入，讓亮區是圓的不是橢圓

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
	           mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

float paper(vec2 uv) {
	if (use_paper_tex) {
		return texture(paper_tex, uv).r;
	}
	float clouds = vnoise(uv * 6.0) * 0.6 + vnoise(uv * 13.0) * 0.4;
	float fiber = vnoise(uv * vec2(90.0, 18.0)) * 0.5 + vnoise(uv * vec2(18.0, 90.0)) * 0.5;
	return mix(clouds, fiber, 0.4);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(screen_tex, uv).rgb;

	// 1) 淡彩調色
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(lum), col, saturation);
	col = (col - 0.5) * contrast + 0.5;

	// 2) 紙色與纖維（柔光式疊加，不會把暗部糊掉）
	col = mix(col, col * paper_tint.rgb * 1.05, paper_tint_amount);
	float p = paper(uv * paper_scale * vec2(screen_aspect, 1.0));
	col *= mix(1.0, 0.85 + 0.3 * p, paper_strength * 2.0);

	// 3) 四角暗角
	vec2 vc = (uv - 0.5) * vec2(screen_aspect, 1.0);
	float vd = length(vc) / length(vec2(screen_aspect, 1.0) * 0.5);
	float vig = smoothstep(1.0 - vignette_softness, 1.0, vd) * vignette_strength;
	col = mix(col, col * vignette_color.rgb, vig);

	// 4) 奧義壓暗：主角周圍的亮區不壓暗
	if (ultimate_dim > 0.001) {
		vec2 fc = (uv - focus_uv) * vec2(screen_aspect, 1.0);
		float fd = length(fc);
		float inside = 1.0 - smoothstep(focus_radius, focus_radius + focus_softness, fd);
		float keep_bright = inside * focus_enabled;
		float dim = ultimate_dim * (1.0 - keep_bright);
		float l2 = dot(col, vec3(0.299, 0.587, 0.114));
		vec3 inked = mix(col, vec3(l2), ultimate_desaturate * dim);
		inked = mix(inked, inked * ultimate_tint.rgb * 2.0, 0.35 * dim);
		col = mix(col, inked * (1.0 - ultimate_dim_amount), dim);
	}

	COLOR = vec4(col, 1.0);
}
