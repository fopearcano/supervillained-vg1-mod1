// Port of src/core/render/filters/textGlitchFilter.ts (its fragment shader; the driver is
// godot/src/core/render/filters/text_glitch_filter.gd).
//
// Glitch for the title's lettering (SUPERVILLAINED CRUSADER): in a burst, horizontal slices jump sideways, the colors
// split and rows flicker; in between, a faint shiver. The TS GLSL as a canvas_item shader: the same maths in the same
// order, the same noise, the uniforms by their TS names.
// - UV is snapped to the centre of its logical texel (PIXI's vTextureCoord), so the shader also works where the
//   lettering is drawn at a scale; drawn 1:1 the snap changes nothing.
// - uTexture is TEXTURE; uInputSize (w, h, 1/w, 1/h) and uInputClamp (the first and last texels' centres in UV) are
//   PIXI's filter globals, set by the driver (TextGlitchFilter.set_input_size: the size of what it draws).
// - Premultiplied, as in PIXI: the input is the lettering on a transparent background as PIXI's filter textures hold it
//   (premultiplied: a transparent SubViewport's texture or a CanvasGroup's backbuffer, which Godot's blending fills with
//   colour times alpha), and the TS output vec4(min(col, vec3(a)), a) is premultiplied (white is vec3(a), so the
//   transparent space around the letters stays untouched): hence blend_premul_alpha.
// - The TS filter's `padding: 14` (room for the displaced slices) is not a material's: TextGlitchFilter.PADDING, the
//   margin the lettering is drawn with (phase 06).
shader_type canvas_item;
render_mode blend_premul_alpha;

uniform highp vec4 uInputSize;
uniform highp vec4 uInputClamp;
uniform float uTime;
uniform float uBurst;
uniform float uIdle;

float rand(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

// The TS sampleAt(uv) (a macro: Godot's custom functions cannot read TEXTURE).
#define sampleAt(at) texture(TEXTURE, clamp(at, uInputClamp.xy, uInputClamp.zw))

void fragment() {
	vec2 uv = (floor(UV * uInputSize.xy) + 0.5) * uInputSize.zw;
	vec2 onePx = uInputSize.zw;
	float py = uv.y * uInputSize.y;
	float tick = floor(uTime * 20.0);
	float b = uBurst;

	// Horizontal slices of the letters jump sideways during a burst.
	float band = floor(py / (2.0 + floor(rand(vec2(tick, 5.1)) * 5.0)));
	float r = rand(vec2(band, tick));
	if (r < b * 0.55) uv.x += floor((rand(vec2(band * 1.7, tick + 3.0)) - 0.5) * 24.0 * b) * onePx.x;
	// A faint shiver between bursts.
	if (r > 1.0 - uIdle * 0.04) uv.x += (rand(vec2(band, tick + 9.0)) > 0.5 ? 1.0 : -1.0) * onePx.x;

	// RGB split: red one way, blue the other (wider in a burst).
	float split = floor(uIdle + b * 3.0 + 0.5);
	vec4 c = sampleAt(uv);
	vec4 cr = sampleAt(uv - vec2(split * onePx.x, 0.0));
	vec4 cb = sampleAt(uv + vec2(split * onePx.x, 0.0));
	float a = max(c.a, max(cr.a, cb.a));
	vec3 col = vec3(cr.r, c.g, cb.b);

	// A burst also flickers some rows of the letters bright (premultiplied: white is vec3(a), so
	// the transparent space around the letters stays untouched).
	if (rand(vec2(floor(py / 2.0), tick + 17.0)) < b * 0.12) col = mix(col, vec3(a), 0.6);

	COLOR = vec4(min(col, vec3(a)), a);
}
