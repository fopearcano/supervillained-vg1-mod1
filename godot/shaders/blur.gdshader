// Port of PIXI 8's BlurFilterPass as src/core/render/filters/blur.ts's BlurFilter uses it (node_modules/pixi.js,
// filters/defaults/blur: generateBlurVertSource and generateBlurFragSource at the default kernel size 5,
// GAUSSIAN_VALUES[5]); the driver, the passes and their strengths are godot/src/core/render/filters/blur.gd.
//
// One pass of the Gaussian blur: five samples along a line, `uStrength` texels apart, weighted by PIXI's kernel
// 0.153388, 0.221461, 0.250301, 0.221461, 0.153388 and summed in PIXI's order.
// - PIXI generates one program per direction (BlurFilterPass's `horizontal`); here one shader with uHorizontal.
// - PIXI's vertex shader computes the five coordinates (pixelStrength = uInputSize.z or .w * uStrength); here the
//   fragment does, from UV snapped to its texel's centre (drawn 1:1, as the passes are, the snap changes nothing).
// - The samples fall between texels: the node drawing a pass samples linearly (texture_filter linear, set by the
//   driver), as PIXI's pooled filter textures do. The edge is clamped to the texels' centres (uInputClamp).
// - Premultiplied, as in PIXI: the passes average premultiplied colours (a transparent SubViewport's texture holds
//   colour times alpha) and write them as they are: blend_premul_alpha.
shader_type canvas_item;
render_mode blend_premul_alpha;

uniform highp vec4 uInputSize;
uniform highp vec4 uInputClamp;
uniform float uStrength;
uniform bool uHorizontal;

void fragment() {
	vec2 textureCoord = (floor(UV * uInputSize.xy) + 0.5) * uInputSize.zw;
	float pixelStrength = (uHorizontal ? uInputSize.z : uInputSize.w) * uStrength;
	vec2 dir = uHorizontal ? vec2(pixelStrength, 0.0) : vec2(0.0, pixelStrength);
	COLOR = texture(TEXTURE, clamp(textureCoord + -2.0 * dir, uInputClamp.xy, uInputClamp.zw)) * 0.153388
		+ texture(TEXTURE, clamp(textureCoord + -1.0 * dir, uInputClamp.xy, uInputClamp.zw)) * 0.221461
		+ texture(TEXTURE, clamp(textureCoord + 0.0 * dir, uInputClamp.xy, uInputClamp.zw)) * 0.250301
		+ texture(TEXTURE, clamp(textureCoord + 1.0 * dir, uInputClamp.xy, uInputClamp.zw)) * 0.221461
		+ texture(TEXTURE, clamp(textureCoord + 2.0 * dir, uInputClamp.xy, uInputClamp.zw)) * 0.153388;
}
