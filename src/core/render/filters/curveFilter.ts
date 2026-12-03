import { Filter, GlProgram, UniformGroup } from 'pixi.js';

// PIXI's default filter vertex shader (as in glitchFilter.ts).
const vertex = `in vec2 aPosition;
out vec2 vTextureCoord;

uniform highp vec4 uInputSize;
uniform highp vec4 uOutputFrame;
uniform highp vec4 uOutputTexture;

vec4 filterVertexPosition(void)
{
    vec2 position = aPosition * uOutputFrame.zw + uOutputFrame.xy;
    position.x = position.x * (2.0 / uOutputTexture.x) - 1.0;
    position.y = position.y * (2.0 * uOutputTexture.z / uOutputTexture.y) - uOutputTexture.z;
    return vec4(position, 0.0, 1.0);
}

vec2 filterTextureCoord(void)
{
    return aPosition * (uOutputFrame.zw * uInputSize.zw);
}

void main(void)
{
    gl_Position = filterVertexPosition();
    vTextureCoord = filterTextureCoord();
}
`;

// For every pixel on screen: which pixel of the flat ground it shows (the inverse of the curve's
// drop, core/math/curve.ts unbendY), sampled at that texel's centre (the pooled input texture is
// sampled linear: snapping keeps the pixel art crisp). Above the dome's horizon: nothing.
// `precision highp float;` must come first (PIXI then adds no mediump of its own, and the
// uniforms shared with the vertex shader keep the same precision).
const fragment = `precision highp float;
in vec2 vTextureCoord;
out vec4 finalColor;

uniform sampler2D uTexture;
uniform highp vec4 uInputSize;
uniform highp vec4 uOutputFrame;
uniform highp vec4 uGlobalFrame;
// The dome's centre on screen (logical px).
uniform vec2 uCentre;
// kx, ky, lift: a ground point at (x, y) from the centre is shown kx*x*x + ky*y*y - lift px lower.
uniform vec3 uCurve;

void main(void)
{
    // The input frame's top-left on screen, nested in other filters or not.
    vec2 origin = uGlobalFrame.xy + uOutputFrame.xy;
    vec2 p = origin + vTextureCoord * uInputSize.xy - uCentre;
    // Solve y + kx*x*x + ky*y*y - lift = p.y for the root on the near side of the horizon.
    float t = p.y + uCurve.z - uCurve.x * p.x * p.x;
    float disc = 1.0 + 4.0 * uCurve.y * t;
    if (disc < 0.0) { finalColor = vec4(0.0); return; }
    float y = 2.0 * t / (1.0 + sqrt(disc));
    vec2 src = vec2(p.x, y) + uCentre - origin;
    if (src.x < 0.0 || src.y < 0.0 || src.x >= uOutputFrame.z || src.y >= uOutputFrame.w) { finalColor = vec4(0.0); return; }
    finalColor = texture(uTexture, (floor(src) + 0.5) * uInputSize.zw);
}
`;

/**
 * The curved world's ground (OPTIONS > WORLD): bends the layer it is set on into the dome of
 * core/math/curve.ts. Set by `WorldCurve` on the world's ground layer, with a filter area that
 * reaches above the screen (it pulls the ground from there) and `clipToViewport` off so PIXI
 * keeps that strip. WebGL only (like every filter of the game).
 */
export class CurveFilter extends Filter {
  private readonly u: UniformGroup<{
    uCentre: { value: Float32Array; type: 'vec2<f32>' };
    uCurve: { value: Float32Array; type: 'vec3<f32>' };
  }>;

  constructor() {
    const u = new UniformGroup({
      uCentre: { value: new Float32Array(2), type: 'vec2<f32>' },
      uCurve: { value: new Float32Array(3), type: 'vec3<f32>' },
    });
    super({
      glProgram: GlProgram.from({ vertex, fragment, name: 'sv-curved-ground' }),
      resources: { curveUniforms: u },
      resolution: 1,
      antialias: 'off',
      clipToViewport: false,
    });
    this.u = u;
  }

  /** The dome: centred on screen point (cx, cy), drop kx·x² + ky·y² − lift. */
  set(cx: number, cy: number, kx: number, ky: number, lift: number): void {
    const c = this.u.uniforms.uCentre;
    c[0] = cx;
    c[1] = cy;
    const k = this.u.uniforms.uCurve;
    k[0] = kx;
    k[1] = ky;
    k[2] = lift;
    this.u.update();
  }
}
