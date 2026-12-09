shader_type spatial;
// A cut-out paper card for the diorama: the drawing with a white paper border
// around its outline (mode 0), its paper edge (mode 1, a grey copy just behind
// it) or the soft shadow it casts on the cards behind (mode 2).
render_mode unshaded, cull_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 texel = vec2(0.001);  // 1 / texture size
uniform float border_px = 6.0;  // paper border, in texels
uniform int mode = 0;
uniform float fade = 1.0;  // cards the camera walks past fade out
uniform vec3 paper = vec3(0.97, 0.96, 0.92);
uniform vec3 edge = vec3(0.62, 0.6, 0.56);

// Alpha grown by `r` texels (the border's outline).
float grown(vec2 uv, float r) {
	float a = texture(tex, uv).a;
	for (int i = 0; i < 12; i++) {
		float ang = float(i) * 0.5235988;
		a = max(a, texture(tex, uv + vec2(cos(ang), sin(ang)) * r * texel).a);
	}
	return a;
}

// Alpha blurred over two rings, for the shadow (cheap: 17 taps).
float soft(vec2 uv, float r) {
	float sum = texture(tex, uv).a;
	for (int i = 0; i < 8; i++) {
		float ang = float(i) * 0.7853982;
		vec2 dir = vec2(cos(ang), sin(ang)) * texel;
		sum += texture(tex, uv + dir * r).a + texture(tex, uv + dir * r * 2.0).a;
	}
	return min(sum / 9.0, 1.0);
}

void fragment() {
	vec4 c = texture(tex, UV);
	if (mode == 2) {
		ALBEDO = vec3(0.0);
		ALPHA = soft(UV, border_px * 2.0) * 0.38 * fade;
	} else if (mode == 1) {
		ALBEDO = edge;
		ALPHA = grown(UV, border_px) * fade;
	} else {
		// A faint paper grain, so flat colour reads as paper.
		float grain = fract(sin(dot(floor(UV / texel / 3.0), vec2(12.9898, 78.233))) * 43758.5453);
		ALBEDO = mix(paper, c.rgb, c.a) * (0.97 + 0.03 * grain);
		ALPHA = grown(UV, border_px) * fade;
	}
	if (ALPHA < 0.01) {
		discard;
	}
}
