shader_type canvas_item;
// One cheap pass for every state a piece can be in. All inputs are uniforms, so
// nothing animates (and nothing redraws) unless the game asks for it.

uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 outline : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float drain : hint_range(0.0, 1.0) = 0.0;   // light has left the piece
uniform vec3 drain_tint = vec3(0.56, 0.55, 0.66);
uniform float glint : hint_range(-0.5, 2.5) = -0.5; // position of the reflection sweep
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE);
	float luma = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	// Spent: cooler, darker, lower contrast, but the silhouette stays intact.
	c.rgb = mix(c.rgb, vec3(luma) * drain_tint + vec3(0.05, 0.045, 0.08), drain * 0.80);
	// Reflection: a two-pixel diagonal band that only brightens lit material.
	float band = UV.x + UV.y * 0.5;
	if (abs(band - glint) < 0.05 && luma > 0.42) {
		c.rgb = min(c.rgb * 1.22 + 0.10, vec3(1.0));
	}
	c.rgb = mix(c.rgb, flash.rgb, flash.a);
	if (c.a < 0.5 && outline.a > 0.0) {
		float near = texture(TEXTURE, UV + vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a
			+ texture(TEXTURE, UV - vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a
			+ texture(TEXTURE, UV + vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a
			+ texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a;
		if (near > 0.5) {
			c = outline;
		}
	}
	if (dissolve > 0.0 && hash(floor(pixel / 2.0)) < dissolve) {
		c.a = 0.0;
	}
	COLOR = c * tint;
}
