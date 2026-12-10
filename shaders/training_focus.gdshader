shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scene : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec4 focus_rect;
uniform float dim : hint_range(0.0, 0.85) = 0.56;
uniform float desaturate : hint_range(0.0, 1.0) = 0.78;

void fragment() {
	vec2 p = UV * vec2(1280.0, 720.0);
	vec2 delta = max(focus_rect.xy - p, p - focus_rect.zw);
	float outside = step(0.0, max(delta.x, delta.y));
	vec3 src = textureLod(scene, SCREEN_UV, 0.0).rgb;
	float gray = dot(src, vec3(0.299, 0.587, 0.114));
	vec3 muted = mix(src, vec3(gray), desaturate);
	COLOR = vec4(mix(src, mix(muted, vec3(0.045, 0.048, 0.075), dim), outside), 1.0);
}
