// Port of PIXI 8's ColorMatrixFilter as src/story/engine/effects.ts uses it (node_modules/pixi.js,
// filters/defaults/color-matrix: colorMatrixFilter.frag); the driver (the matrix, `reset` and `saturate`, the layers it
// is set on) is godot/src/story/engine/effects.gd, StoryEffects.ColorMatrixFilter and StoryEffects.BleachLayer.
//
// The bleach of 6.4 and 7.1: each pixel's colour through a 5 x 4 matrix (uColorMatrix, row by row, the fifth column an
// offset), mixed with the original by uAlpha (1, PIXI's default), in PIXI's order of operations.
// - The input is a transparent SubViewport's texture (the layer drawn alone), which holds colour times alpha as PIXI's
//   filter textures do: unpremultiplied first, premultiplied again at the end, as PIXI's shader does; the output is
//   premultiplied, hence blend_premul_alpha.
// - Each fragment reads its own texel (the viewport is drawn 1:1): no neighbour is sampled.
// - PIXI's random value (`rand(gl_FragCoord.xy * 0.2)`, its `diff`) is computed and never used there: left out.
shader_type canvas_item;
render_mode blend_premul_alpha;

uniform float uColorMatrix[20];
uniform float uAlpha = 1.0;

void fragment() {
	vec4 color = texture(TEXTURE, UV);

	if (uAlpha == 0.0) {
		COLOR = color;
	} else {
		if (color.a > 0.0) {
			color.rgb /= color.a;
		}

		vec4 result;

		result.r = (uColorMatrix[0] * color.r);
		result.r += (uColorMatrix[1] * color.g);
		result.r += (uColorMatrix[2] * color.b);
		result.r += (uColorMatrix[3] * color.a);
		result.r += uColorMatrix[4];

		result.g = (uColorMatrix[5] * color.r);
		result.g += (uColorMatrix[6] * color.g);
		result.g += (uColorMatrix[7] * color.b);
		result.g += (uColorMatrix[8] * color.a);
		result.g += uColorMatrix[9];

		result.b = (uColorMatrix[10] * color.r);
		result.b += (uColorMatrix[11] * color.g);
		result.b += (uColorMatrix[12] * color.b);
		result.b += (uColorMatrix[13] * color.a);
		result.b += uColorMatrix[14];

		result.a = (uColorMatrix[15] * color.r);
		result.a += (uColorMatrix[16] * color.g);
		result.a += (uColorMatrix[17] * color.b);
		result.a += (uColorMatrix[18] * color.a);
		result.a += uColorMatrix[19];

		vec3 rgb = mix(color.rgb, result.rgb, uAlpha);

		// Premultiply alpha again.
		rgb *= result.a;

		COLOR = vec4(rgb, result.a);
	}
}
