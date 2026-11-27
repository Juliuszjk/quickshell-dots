// tabgoo — the neck between the bar's two title tabs while they split or join
// (TabGoo.qml, TitleCenter). Same circular smooth-min as goo.frag: each half
// hangs from the top edge (merged styles) or is a stadium (pills), and while
// they are close the two fuse. Only coverage added on top of what is already
// drawn is painted: in the merged styles BarBackground's pixels (`bar`), with
// pills the two pills, whose union is computed here.
// Rebuild after editing:
//   /usr/lib/qt6/bin/qsb --qt6 -o tabgoo.frag.qsb tabgoo.frag
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4  qt_Matrix;
    float qt_Opacity;
    vec4  box;        // this item in window px: x, y, width, height
    vec4  fill;       // bar colour, opaque
    float alpha;      // bar colour's alpha
    float kWall;      // fillet against the top edge (the tabs' inverted corners)
    float kMid;       // smooth-min radius between the halves
    float barRadius;  // the tabs' convex bottom corners
    float wallY;      // the top edge (frame: its inner edge)
    float useBar;     // 1: merged, add to BarBackground's pixels; 0: pills
    vec4  half0;      // the halves: x, y, width, height (width 0 = none)
    vec4  half1;
};

layout(binding = 1) uniform sampler2D bar;

float sdRoundedBox4(vec2 p, vec4 rect, vec4 r) {
    vec2 h = rect.zw * 0.5;
    p -= rect.xy + h;
    r.xy = (p.x > 0.0) ? r.xy : r.wz;
    r.x  = (p.y > 0.0) ? r.y : r.x;
    vec2 q = abs(p) - h + r.x;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r.x;
}

float sdHalf(vec2 p, vec4 rect) {
    if (rect.z <= 0.5 || rect.w <= 0.5) return 1e5;
    if (useBar < 0.5) return sdRoundedBox4(p, rect, vec4(min(rect.z, rect.w) * 0.5));
    float r = min(barRadius, min(rect.z, rect.w) * 0.5);   // square top, rounded bottom
    return sdRoundedBox4(p, rect, vec4(0.0, r, r, 0.0));
}

float smin(float a, float b, float k) {
    return max(k, min(a, b)) - length(max(vec2(k) - vec2(a, b), vec2(0.0)));
}

float coverage(float d) { return clamp(0.5 - d / max(fwidth(d), 1e-4), 0.0, 1.0); }

void main() {
    vec2  p  = box.xy + qt_TexCoord0 * box.zw;
    float d0 = sdHalf(p, half0), d1 = sdHalf(p, half1);

    float d = min(d0, d1);
    if (useBar > 0.5) d = smin(smin(p.y - wallY, d0, kWall), d1, kWall);
    if (d0 < kMid && d1 < kMid) d = min(d, smin(d0, d1, kMid));

    float s = useBar > 0.5 ? texture(bar, qt_TexCoord0).a : alpha * coverage(min(d0, d1));
    float x = max(alpha * coverage(d) - s, 0.0) / max(1.0 - s, 1e-4);
    fragColor = vec4(fill.rgb * x, x) * qt_Opacity;
}
