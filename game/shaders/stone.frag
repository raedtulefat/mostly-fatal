#include <flutter/runtime_effect.glsl>
uniform vec2 size;
uniform float seed;
uniform float roughness;
uniform float variation;
uniform vec3 pigment;
uniform vec2 sun;
uniform float sandstone;
out vec4 fragColor;

float hash(vec2 p) {
  vec3 a = fract(vec3(p.xyx) * vec3(.1031,.1030,.0973));
  a += dot(a, a.yzx + 33.33);
  return fract((a.x + a.y)*a.z);
}

// Interpolate over triangular planes so the grain follows broken mineral faces.
float plane(vec2 p) {
  vec2 i=floor(p), f=fract(p);
  vec2 v=f.x>f.y ? vec2(1,0) : vec2(0,1);
  return hash(i)*(1.-max(f.x,f.y)) + hash(i+v)*abs(f.x-f.y)
         + hash(i+1.)*min(f.x,f.y) - .5;
}

void main() {
  vec2 xy=FlutterFragCoord().xy;
  vec2 uv=xy/size;
  vec2 p=vec2(uv.x*7.,uv.y);
  p=vec2(p.x+p.y*.7,p.y-p.x*.29)+vec2(seed,seed*.33);
  float vein=plane(p*2.5);
  float grit=plane(p*8.)*.44+plane(p*18.)*.32+plane(p*40.)*.24;
  float edge=smoothstep(.23,.51,max(abs(uv.x-.5),abs(uv.y-.5)));
  if (sandstone > .5) {
    // Broad broken planes with a quieter field behind the type.
    vec2 cell = p * 1.65;
    vec2 f = fract(cell);
    float facet = hash(floor(cell) + vec2(step(f.x, f.y), .37)) - .5;
    float facing = dot(uv - .5, sun);
    float relief = .55 * plane(cell) + .30 * facet + .15 * vein;
    float light = .57 + .36 * facing + relief * (.65 + 2. * variation)
                  * (.58 + edge) + roughness * grit * .56;
    float rim = edge * smoothstep(.05, .6, facing);
    light += .28 * rim - .15 * edge * (1. - rim);
    // Preserve contrast under the lettering and concentrate gold on lit edges.
    light = max(light, .36 * (1. - edge));
    vec3 amber = mix(vec3(.69,.27,.045), vec3(.92,.53,.14),
                     smoothstep(-.04,.32,light));
    amber = mix(amber, pigment, smoothstep(.28,.60,light));
    amber = mix(amber,vec3(1.,.90,.58),smoothstep(.59,1.07,light));
    float grain = hash(floor(xy*1.6)+seed)-.5;
    fragColor = vec4(amber + roughness * (.08 * grain + .14 * grit),1.);
    return;
  }
  float light=1.10-.16*uv.y-.08*uv.x-.10*edge;
  float grain=hash(floor(xy*1.6)+seed)-.5;
  light+=roughness*(grit+.17*grain+vein*.36)*(.64+edge);
  vec3 rock=pigment*light+variation*vein*vec3(.14,.64,.63);
  fragColor=vec4(clamp(rock,0.,1.),1.);
}
