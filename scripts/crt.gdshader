shader_type canvas_item;

// Everwood Defense CRT (v0.10): a gentle tube over the game screen —
// barrel curvature, scanlines, a faint grille, chromatic fringe,
// vignette and a whisper of flicker. `enabled` off = clean passthrough.
uniform bool enabled = true;
uniform float curvature = 8.0;
uniform float zoom = 1.06;
uniform float scanline_strength = 0.20;
uniform float grille_strength = 0.08;
uniform float brightness = 1.07;
uniform float flicker_amount = 0.012;

vec2 curve(vec2 uv) {
	uv = uv * 2.0 - 1.0;
	vec2 off = abs(uv.yx) / vec2(curvature, curvature);
	uv = uv + uv * off * off;
	uv = uv * 0.5 + 0.5;
	return uv;
}

void fragment() {
	vec3 col = texture(TEXTURE, UV).rgb;
	if (enabled) {
		// Overscan compensation: pull the picture slightly inside the
		// tube so edge HUD text is never eaten by the curvature.
		vec2 uv = curve(UV * zoom - (zoom - 1.0) * 0.5);
		col = vec3(0.0);
		if (uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0) {
		col.r = texture(TEXTURE, uv + vec2(0.0009, 0.0)).r;
		col.g = texture(TEXTURE, uv).g;
		col.b = texture(TEXTURE, uv - vec2(0.0009, 0.0)).b;
		float sl = 0.5 + 0.5 * sin(FRAGCOORD.y * 3.14159);
		col *= 1.0 - scanline_strength * (1.0 - sl);
		float gr = 0.5 + 0.5 * sin(FRAGCOORD.x * 3.14159);
		col *= 1.0 - grille_strength * (1.0 - gr);
		col *= brightness;
		col *= 1.0 + flicker_amount * sin(TIME * 110.0);
			float vig = smoothstep(1.35, 0.45, length(uv - vec2(0.5)));
			col *= mix(0.78, 1.0, vig);
		}
	}
	COLOR = vec4(col, 1.0);
}
