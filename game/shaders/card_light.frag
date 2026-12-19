#include <flutter/runtime_effect.glsl>

// Material, floor contact (x, y), half-width of the footprint.
uniform vec4 light;
uniform sampler2D art;
out vec4 fragColor;

const vec2 canvas = vec2(1024., 1536.);

float falloff(vec2 d) {
  return exp(-dot(d, d));
}

float luminance(vec3 c) {
  return dot(c, vec3(.25, .65, .10));
}

// A few static, irregular motes in the shaft, behind the subject.
float dust(vec2 p) {
  vec2 cell = p / 52.;
  vec3 h = fract(floor(cell).xyx * vec3(.1031, .1030, .0973));
  h += dot(h, h.yzx + 33.33);
  h = fract((h.xxy + h.yzz) * h.zyx);
  vec2 d = (fract(cell) - (.18 + .64 * h.xy)) * 52.;
  return smoothstep(.58, 1., h.z) *
         (falloff(d / (1.2 + 1.2 * h.x)) + .19 * falloff(d / 8.));
}

// Keep the frame, swallowtails and bronze lip in the original painting.
float stoneMask(vec2 p) {
  float x = min(p.x, canvas.x - p.x);
  float border = min(min(x - 23., p.y - 22.), 1013. - p.y);
  float tab = max(abs(x - 120.) - 87., p.y - 50.);
  float flag = max(abs(x - 120.) - 69., p.y - 214. - .88 * abs(x - 120.));
  return smoothstep(0., 6., min(border, min(tab, flag)));
}

vec3 ruins(vec2 p, vec3 stone) {
  float mask = stoneMask(p);
  if (mask <= 0.) return stone;
  float silver = 1. - step(.5, light.x);
  // Follow the painted diagonal from the break in the arch. Widen and
  // soften it with distance. Only exposed planes catch the reflected gold.
  float axis = p.x - (246. + .79 * (p.y - 145.));
  float shaft = falloff(vec2(axis / (51. + .18 * p.y), (p.y - 210.) / 275.));
  float arch = falloff((p - vec2(270., 132.)) / vec2(230., 150.));
  float pool = falloff((p - vec2(437., 923.)) / vec2(418., 151.));
  float pillars = falloff(vec2((abs(p.x - 512.) - 402.) / 110., (p.y - 495.) / 495.));
  float bounce = .92 * pool + .6 * pillars + .28 * arch;
  float key = min(1., 1.30 * shaft + .66 * arch);
  // Silver Ash starts with a brighter beam than the blue-grey weapon ruins.
  float value = luminance(stone) * (1. - silver * (.107 * key + .069 * pool));
  float lit = min(1., key + bounce * smoothstep(.13, .69, value));
  vec3 honey = vec3(1.30, .79, .335) * value + vec3(.039, .007, .008);
  vec3 result = mix(stone, min(honey, vec3(1.)), lit);
  // Warm light in the air is strongest where the beam meets the stone.
  float mist = falloff((p - vec2(474., 515.)) / vec2(323., 431.));
  vec3 amber = vec3(1., .53, .105);
  result += (1. - result) * amber * (.056 * mist + .18 * shaft + .10 * pool);
  float motes = dust(p) * mist * (1. + .35 * shaft);
  result += vec3(1., .52, .13) * motes;
  return mix(stone, clamp(result, 0., 1.), mask);
}

// The tight shadow touches the actual foot or pommel. The softer cast
// shadow recedes to the right. Standalone gallery assets have no floor.
float floorShadow(vec2 p) {
  float r = light.w;
  if (r <= 0. || abs(p.y - light.z) > 140.) return 0.;
  vec2 d = p - light.yz;
  d.y += .042 * d.x;
  float core = falloff(d / vec2(1.09 * r, 13. + .032 * r));
  float penumbra = falloff((d - vec2(r * .48 + 98., 0.)) / vec2(r + 150., 33.));
  // Keep contact dark even when the pommel sits near the canvas edge.
  // Give the longer, receding end of a broad shadow more room to fade.
  float fade = min(36., .65 * (canvas.y - light.z));
  float bottom = smoothstep(0., fade, canvas.y - p.y);
  float sides = smoothstep(0., 36., p.x) * smoothstep(0., 165., canvas.x - p.x);
  return min(.95, .7 * core + .55 * penumbra) * sides * bottom;
}

vec4 item(vec2 p, vec4 src) {
  float shadow = floorShadow(p) * (1. - src.a);
  vec4 ground = vec4(.055, .026, .013, 1.) * shadow;
  if (src.a < .5) return src + ground;

  vec2 uv = p / canvas;
  vec3 color = src.rgb / src.a;
  float value = luminance(color);
  // Sample towards the light *inside* the silhouette. A sheltered edge
  // receives no rim. Retain small breaks between facets and dark recesses.
  vec2 ray = vec2(.65, .83) / canvas;
  float edge = 1. - texture(art, uv - 4. * ray).a;
  float bevel = 1. - texture(art, uv - 10. * ray).a;
  float wrap = 1. - texture(art, uv - 25. * ray).a;
  float facing = clamp(1.39 - .72 * uv.x - .84 * uv.y, 0., 1.);
  float facet = .30 + .70 * smoothstep(.10, .56, value);
  float rim = (.48 * edge + .36 * bevel + .16 * wrap) * facing * facet;
  float metal = step(2.5, light.x);
  vec3 warm = vec3(1., .68, .21);
  vec3 lit = color * mix(vec3(.83, .81, .86), vec3(1.07, 1., .90), facing);
  lit += (1. - lit) * warm * (.19 * facing * facet);
  lit += (vec3(1.18, .83, .33) - lit * .64) * rim * (1.1 - .44 * metal);
  // Light reflected by the floor grazes the underside.
  float base = 1. - texture(art, uv + vec2(0., .006)).a;
  lit += vec3(.083, .043, .011) * base * smoothstep(.55, .9, uv.y);
  color = mix(color, lit, smoothstep(.50, .95, src.a));
  return vec4(clamp(color, 0., 1.) * src.a, src.a) + ground;
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec4 src = texture(art, p / canvas);
  if (light.x < 1.5) {
    fragColor = vec4(ruins(p, src.rgb), src.a);
  } else {
    fragColor = item(p, src);
  }
}
