// 墨軍留白描邊：黑色人物四周留一圈淡淡的宣紙色，深色關卡也看得清楚。只取樣 8 次，手機可負擔。
shader_type canvas_item;

uniform vec4 rim_color : source_color = vec4(0.93, 0.89, 0.80, 0.62);
uniform float rim_width : hint_range(0.5, 4.0) = 1.4;
varying float mod_a;

void vertex() {
	mod_a = COLOR.a;
}

void fragment() {
	vec2 px = vec2(rim_width / 256.0);      // 和圖的解析度無關，描邊粗細都一樣
	float own = texture(TEXTURE, UV).a;
	float n = 0.0;
	n = max(n, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
	n = max(n, texture(TEXTURE, UV - vec2(px.x, 0.0)).a);
	n = max(n, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
	n = max(n, texture(TEXTURE, UV - vec2(0.0, px.y)).a);
	n = max(n, texture(TEXTURE, UV + px * 0.7).a);
	n = max(n, texture(TEXTURE, UV - px * 0.7).a);
	n = max(n, texture(TEXTURE, UV + vec2(px.x, -px.y) * 0.7).a);
	n = max(n, texture(TEXTURE, UV + vec2(-px.x, px.y) * 0.7).a);
	float rim = clamp(n - own, 0.0, 1.0) * rim_color.a * mod_a;
	vec4 c = COLOR;
	float a = c.a + rim * (1.0 - c.a);
	COLOR = vec4(a > 0.001 ? (c.rgb * c.a + rim_color.rgb * rim * (1.0 - c.a)) / a : c.rgb, a);
}
