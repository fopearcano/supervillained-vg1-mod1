// Port of src/core/render/filters/glitchFilter.ts (its fragment shader; the driver is
// godot/src/core/render/filters/glitch_filter.gd).
//
// Retro glitch / CRT post effect: horizontal slices, RGB split, scanlines, sepia palette shift and a white flash. The
// TS GLSL as a canvas_item shader: the same maths in the same order, the same noise, the uniforms by their TS names.
// - PIXI runs a filter at the logical resolution, one fragment per logical pixel; the transition puts this material on
//   the TextureRect that shows the logical view at its integer scale (Game.present), so UV is first snapped to the
//   centre of its logical texel (PIXI's vTextureCoord): every computation is in logical pixels and each logical pixel
//   comes out as one block. Drawn 1:1, the snap changes nothing.
// - uTexture is TEXTURE; uInputSize (w, h, 1/w, 1/h) and uInputClamp (the first and last texels' centres in UV) are
//   PIXI's filter globals, set by the driver (GlitchFilter.set_input_size: the TS filterArea, the logical view).
// - PIXI's filter textures hold premultiplied colours and the TS maths are premultiplied (the flash's white is
//   vec3(cg.a)): the output is premultiplied too, hence blend_premul_alpha (on the opaque logical view, as on PIXI's
//   opaque stage, it is the same as the default blend).
// - PIXI declares the scalars at the default fragment precision (mediump, which desktop GPUs and SwiftShader run as
//   32-bit floats); Godot's GLES3 shaders are highp throughout.
shader_type canvas_item;
render_mode blend_premul_alpha;

uniform highp vec4 uInputSize;
uniform highp vec4 uInputClamp;
uniform float uTime;
uniform float uGlitch;
uniform float uRgb;
uniform float uSepia;
uniform float uScanlines;
uniform float uFlash;

float rand(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = (floor(UV * uInputSize.xy) + 0.5) * uInputSize.zw;
	vec2 onePx = uInputSize.zw;
	float py = uv.y * uInputSize.y;

	// Horizontal slice displacement (blocky, changes ~12 times per second).
	float tick = floor(uTime * 12.0);
	float band = floor(py / 5.0);
	float r = rand(vec2(band, tick));
	float shift = 0.0;
	if (r < uGlitch * 0.4) {
		shift = floor((rand(vec2(band * 1.7, tick + 3.1)) - 0.5) * 30.0 * uGlitch);
	}
	uv.x += shift * onePx.x;

	// RGB split.
	float split = floor(uRgb + 0.5) * onePx.x;
	vec4 cg = texture(TEXTURE, clamp(uv, uInputClamp.xy, uInputClamp.zw));
	float cr = texture(TEXTURE, clamp(uv + vec2(split, 0.0), uInputClamp.xy, uInputClamp.zw)).r;
	float cb = texture(TEXTURE, clamp(uv - vec2(split, 0.0), uInputClamp.xy, uInputClamp.zw)).b;
	vec3 col = vec3(cr, cg.g, cb);

	// Palette shift toward brown / sepia (the "under attack" look).
	vec3 sep = vec3(
		dot(col, vec3(0.393, 0.769, 0.189)),
		dot(col, vec3(0.349, 0.686, 0.168)),
		dot(col, vec3(0.272, 0.534, 0.131))
	) * vec3(1.08, 0.82, 0.55);
	col = mix(col, sep, uSepia);

	// Scanlines (every other logical row).
	col *= 1.0 - uScanlines * 0.28 * mod(floor(py), 2.0);

	// White flash.
	col = mix(col, vec3(cg.a), uFlash);

	COLOR = vec4(col, cg.a);
}
