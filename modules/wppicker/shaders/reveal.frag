// reveal — the apply animation's focus pull: the screen goes from the blurred
// backdrop through a lighter blur to the sharp wallpaper, starting at the card's
// rounded rectangle and spreading outward over a wide soft band.
// Rebuild after editing:
//   /usr/lib/qt6/bin/qsb --qt6 -o reveal.frag.qsb reveal.frag
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4  qt_Matrix;
    float qt_Opacity;
    vec2  size;       // item size in px
    vec4  rect;       // the card: x, y, width, height in px
    float radius;
    float edge;       // distance from the card the sharp part has reached, in px
    float feather;    // width of the band between blurred and sharp
};

layout(binding = 1) uniform sampler2D sharp;
layout(binding = 2) uniform sampler2D mid;
layout(binding = 3) uniform sampler2D blurred;

float roundedBox(vec2 p, vec2 half_, float r) {
    vec2 q = abs(p) - half_ + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    vec2  p = qt_TexCoord0 * size;
    // Inside the card counts as distance 0: it sharpens first, all at once
    float d = max(roundedBox(p - rect.xy - rect.zw * 0.5, rect.zw * 0.5, radius), 0.0);
    float m = 1.0 - smoothstep(edge - feather, edge, d);
    vec4  c = m < 0.5 ? mix(texture(blurred, qt_TexCoord0), texture(mid, qt_TexCoord0), m * 2.0)
                      : mix(texture(mid, qt_TexCoord0), texture(sharp, qt_TexCoord0), m * 2.0 - 1.0);
    fragColor = c * qt_Opacity;
}
