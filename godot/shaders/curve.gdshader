// Port of src/core/render/filters/curveFilter.ts (its fragment shader; the driver is
// godot/src/core/render/filters/curve_filter.gd).
//
// The curved world's ground (OPTIONS > WORLD). For every pixel shown: which pixel of the flat ground it shows (the
// inverse of the curve's drop, core/math/curve.gd unbend_y), sampled at that texel's centre (snapping keeps the pixel
// art crisp). Above the dome's horizon, and outside the ground's texture: nothing.
// - PIXI renders the ground layer into a filter texture over its filter area (the view and `reach` px above it) and
//   runs this per screen pixel. Here the driver draws the ground layer into a SubViewport of exactly that area (1:1,
//   transparent, nearest) and shows its texture through this material on a Sprite2D placed at the area's top-left, so
//   a pixel's position in the texture (UV * uSize) is its position in the area. The TS works in screen px
//   (`origin + vTextureCoord * uInputSize.xy - uCentre`, `src = ... + uCentre - origin`); the area's offset on screen
//   cancels out, so here everything is in the area's own px: `uCentre` is the dome's centre in them, `uSize` the
//   area's size (the TS uOutputFrame.zw), and the texel centre is sampled as `(floor(src) + 0.5) / uSize`.
// - kx, ky, lift (uCurve): a ground point at (x, y) from the centre is shown kx*x*x + ky*y*y - lift px lower.
// - The SubViewport's texture holds premultiplied colours (a transparent viewport blends over transparent black), as
//   PIXI's filter textures do: the output is premultiplied too, hence blend_premul_alpha.
// - PIXI's fragment shader asks for `precision highp float`; Godot's GLES3 shaders are highp throughout.
shader_type canvas_item;
render_mode blend_premul_alpha;

// The dome's centre in the area's px.
uniform highp vec2 uCentre;
// kx, ky, lift.
uniform highp vec3 uCurve;
// The area's size (px): the SubViewport's.
uniform highp vec2 uSize;

void fragment() {
	vec2 p = UV * uSize - uCentre;
	// Solve y + kx*x*x + ky*y*y - lift = p.y for the root on the near side of the horizon.
	float t = p.y + uCurve.z - uCurve.x * p.x * p.x;
	float disc = 1.0 + 4.0 * uCurve.y * t;
	if (disc < 0.0) {
		COLOR = vec4(0.0);
	} else {
		float y = 2.0 * t / (1.0 + sqrt(disc));
		vec2 src = vec2(p.x, y) + uCentre;
		if (src.x < 0.0 || src.y < 0.0 || src.x >= uSize.x || src.y >= uSize.y) {
			COLOR = vec4(0.0);
		} else {
			COLOR = texture(TEXTURE, (floor(src) + 0.5) / uSize);
		}
	}
}
