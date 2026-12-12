#include <flutter/runtime_effect.glsl>
precision highp float;
uniform vec2 uSize;
uniform vec4 uColor;
out vec4 fragColor;

void main() {
  vec2 pixel = floor(FlutterFragCoord().xy / max(uSize, vec2(1.0)) * 960.0);
  float grain = fract(sin(dot(pixel, vec2(12.9898, 78.233))) * 43758.5453);
  float alpha = step(0.998, grain) * uColor.a;
  // Flutter canvas colors are premultiplied.
  fragColor = vec4(uColor.rgb * alpha, alpha);
}
