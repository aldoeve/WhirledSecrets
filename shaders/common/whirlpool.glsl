#ifndef WHIRLPOOL_GLSL
#define WHIRLPOOL_GLSL

vec2 rotate(vec2 drainPoint, float radius) {
    float s = sin(radius);
    float c = cos(radius);
    return vec2(c * drainPoint.x - s * drainPoint.y,
                s * drainPoint.x + c * drainPoint.y);
}

#endif