#include <flutter/runtime_effect.glsl>
#include "common/whirlpool.glsl"

uniform vec2 uSize;
uniform float uProgress;
uniform sampler2D uTex;
uniform vec2 uCenter;

out vec4 fragColor;

void main() {
    vec2 pixel = FlutterFragCoord().xy;
    vec2 uv = pixel / uSize;

    vec2 drainPoint = uv - uCenter;
    drainPoint.x *= uSize.x / uSize.y;

    float distFromOrigin = length(drainPoint);

    float falloff = 1.0 - smoothstep(0.0, 0.5, distFromOrigin);
    float angle = uProgress * 6.0 * falloff;

    float scale = max(1.0 - uProgress, 0.001);
    vec2 q = rotate(drainPoint, angle) / scale;

    vec2 textureUV = q;
    textureUV.x /= uSize.x / uSize.y;
    textureUV += uCenter;

    vec2 inside = step(vec2(0.0), textureUV) * step(textureUV, vec2(1.0));
    float mask = inside.x * inside.y;

    float fade = 1.0 - smoothstep(0.85, 1.0, uProgress);

    fragColor = texture(uTex, clamp(textureUV, 0.0, 1.0)) * mask * fade;
}