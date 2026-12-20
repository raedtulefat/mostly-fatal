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
  float metal = light.x;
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
  fragColor = item(p, src);
}
