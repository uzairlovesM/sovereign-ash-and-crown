#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uResolution;
uniform float uTime;
uniform float uProgress;

out vec4 fragColor;

float hash(vec2 p) {
  return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(hash(i + vec2(0.0, 0.0)), hash(i + vec2(1.0, 0.0)), u.x),
    mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
    u.y
  );
}

float fbm(vec2 p) {
  float value = 0.0;
  float amp = 0.5;
  for (int i = 0; i < 4; i++) {
    value += amp * noise(p);
    p *= 2.03;
    amp *= 0.5;
  }
  return value;
}

void main() {
  vec2 uv = FlutterFragCoord().xy / max(uResolution, vec2(1.0));
  vec2 centered = uv - 0.5;
  float dist = length(centered * vec2(uResolution.x / max(uResolution.y, 1.0), 1.0));

  float drift = fbm(uv * 3.8 + vec2(uTime * 0.06, -uTime * 0.04));
  float mist = fbm(uv * 6.5 - vec2(uTime * 0.09, uTime * 0.05));

  vec3 obsidian = vec3(0.047, 0.051, 0.063);
  vec3 slate = vec3(0.11, 0.12, 0.15);
  vec3 ember = vec3(0.82, 0.58, 0.24);

  vec3 col = mix(obsidian, slate, drift * 0.72);
  float glowMask = smoothstep(0.68, 0.08, dist) * (0.45 + 0.55 * sin(uProgress * 3.14159));
  col += ember * glowMask * mist * 0.34;

  // Vignette for cinematic depth
  float vignette = smoothstep(0.95, 0.22, dist);
  col *= mix(0.45, 1.0, vignette);

  fragColor = vec4(col, 1.0);
}
