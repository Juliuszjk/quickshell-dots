// goo — the bar's dropdown bodies as liquid (BarGoo.qml). Port of the SDF blob
// merge in Caelestia's Blobs plugin (caelestia-dots/shell, GPL-3.0,
// plugin/src/Caelestia/Blobs/shaders/blob.frag): each body is a rounded box,
// joined to the bar (or its pill) and to the other bodies with a circular
// smooth-min, so they hang from it on fillets, drip out of it on a neck and fuse
// while near. In the merged styles the bar itself is drawn by BarBackground;
// `bar` holds its pixels under this item, and only the coverage the merge adds
// on top of them is painted. With pills the shown menus' pills are drawn here.
// Rebuild after editing:
//   /usr/lib/qt6/bin/qsb --qt6 -o goo.frag.qsb goo.frag
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4  qt_Matrix;
    float qt_Opacity;
    vec4  box;        // this item in window px: x, y, width, height
    vec4  fill;       // bar colour, opaque
    float alpha;      // bar colour's alpha
    float smoothing;  // smooth-min radius = fillet radius
    float barRadius;  // the blocks' convex bottom corners
    float useBar;     // 1: add to BarBackground's pixels (`bar`); 0: no bar shape
    vec4  walls;      // screen sides and top edge: left x, top y, right x
    vec4  block0;     // bar parts (x, y, width, height; width 0 = none):
    vec4  block1;     // left block, title tab, right block, notification panel
    vec4  block2;
    vec4  block3;
    vec4  menu0;      // bodies (x, y, width, height; width 0 = none)
    vec4  menu1;
    vec4  menu2;
    vec4  menu3;
    vec4  menu4;
    vec4  menu5;
    vec4  menu6;
    vec4  menu7;
    vec4  radii0;     // their corner radii: top-right, bottom-right, bottom-left, top-left
    vec4  radii1;
    vec4  radii2;
    vec4  radii3;
    vec4  radii4;
    vec4  radii5;
    vec4  radii6;
    vec4  radii7;
    vec4  own0;       // a body's own block with the sides it shares cut back
    vec4  own1;       // (width 0 = none), replacing block `skip` in its merge
    vec4  own2;
    vec4  own3;
    vec4  own4;
    vec4  own5;
    vec4  own6;
    vec4  own7;
    vec4  skip0;      // per body (0-3, 4-7): index of the replaced block, -1 = none
    vec4  skip1;
    vec4  pill0;      // pills style: the shown menus' pills (stadiums, width 0 = none)
    vec4  pill1;
    vec4  pill2;
    vec4  pill3;
    vec4  pill4;
    vec4  pill5;
    vec4  pill6;
    vec4  pill7;
    int   count;      // bodies in use: slots 0..count-1, the rest are empty
};

layout(binding = 1) uniform sampler2D bar;

const int N = 8;   // body slots (BarGoo.slots)

float sdRoundedBox4(vec2 p, vec4 rect, vec4 r) {
    vec2 h = rect.zw * 0.5;
    p -= rect.xy + h;
    r.xy = (p.x > 0.0) ? r.xy : r.wz;
    r.x  = (p.y > 0.0) ? r.y : r.x;
    vec2 q = abs(p) - h + r.x;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r.x;
}

// A bar part: square top, rounded bottom corners
float sdBlock(vec2 p, vec4 rect) {
    if (rect.z <= 0.0) return 1e5;
    float r = min(barRadius, min(rect.z, rect.w) * 0.5);
    return sdRoundedBox4(p, rect, vec4(0.0, r, r, 0.0));
}

float sdPill(vec2 p, vec4 rect) {
    if (rect.z <= 0.0) return 1e5;
    float r = min(rect.z, rect.w) * 0.5;
    return sdRoundedBox4(p, rect, vec4(r));
}

// Circular smooth min (as in Caelestia): the blend is a true circular arc of
// radius k tangent to both shapes; it differs from min() only where both are
// closer than k
float smin(float a, float b, float k) {
    return max(k, min(a, b)) - length(max(vec2(k) - vec2(a, b), vec2(0.0)));
}

void main() {
    vec2  p = box.xy + qt_TexCoord0 * box.zw;
    float k = smoothing;

    float dWall = min(min(p.x - walls.x, walls.z - p.x), p.y - walls.y);
    float b[4] = float[](sdBlock(p, block0), sdBlock(p, block1), sdBlock(p, block2), sdBlock(p, block3));

    vec4  M[N]  = vec4[](menu0, menu1, menu2, menu3, menu4, menu5, menu6, menu7);
    vec4  R[N]  = vec4[](radii0, radii1, radii2, radii3, radii4, radii5, radii6, radii7);
    vec4  O[N]  = vec4[](own0, own1, own2, own3, own4, own5, own6, own7);
    float S[N]  = float[](skip0.x, skip0.y, skip0.z, skip0.w, skip1.x, skip1.y, skip1.z, skip1.w);
    vec4  P[N]  = vec4[](pill0, pill1, pill2, pill3, pill4, pill5, pill6, pill7);
    float dm[N];

    // Only the used slots are evaluated (one open menu costs one body); the
    // loops keep the constant bound, with an early break, so they still unroll

    // Pills style: the pills are part of the shape (nothing else draws them)
    float dPill = 1e5;
    for (int i = 0; i < N; i++) {
        if (i >= count) break;
        dPill = min(dPill, sdPill(p, P[i]));
    }
    float d = dPill;

    // Each body against the bar: plain union far from it, a fillet near it.
    // Bar-only pixels never change: BarBackground already drew them.
    for (int i = 0; i < N; i++) {
        if (i >= count) break;
        if (M[i].z <= 0.0) { dm[i] = 1e5; continue; }
        dm[i] = sdRoundedBox4(p, M[i], R[i]);
        float dBar = min(dWall, sdBlock(p, O[i]));
        for (int j = 0; j < 4; j++)
            if (float(j) != S[i]) dBar = min(dBar, b[j]);
        d = min(d, dm[i] < k && dBar < k ? smin(dm[i], dBar, k) : dm[i]);
        // Pills: each body against its own pill. Hanging a little below it, it
        // gets a wider radius, which flares the waist like a drop, not a
        // straight band; right under it, the plain fillet. The blend stays
        // within the pill's and the body's span, so a side running on from the
        // pill's stays straight instead of bulging where the two meet
        float kp = M[i].y > P[i].y + P[i].w + 0.5 ? 2.0 * k : k, dOwn = sdPill(p, P[i]);
        if (dm[i] < kp && dOwn < kp) {
            float span = max(min(M[i].x, P[i].x) - p.x, p.x - max(M[i].x + M[i].z, P[i].x + P[i].z));
            d = min(d, max(smin(dm[i], dOwn, kp), span));
        }
    }
    // Bodies against each other: they fuse while closer than k
    for (int i = 0; i < N; i++) {
        if (i >= count) break;
        for (int j = i + 1; j < N; j++) {
            if (j >= count) break;
            if (dm[i] < k && dm[j] < k) d = min(d, smin(dm[i], dm[j], k));
        }
    }

    // Linear coverage over one pixel: edges on pixel boundaries come out exactly
    // 0 or 1, like the bar's own geometry, so nothing fringes where they meet
    float cov = clamp(0.5 - d / max(fwidth(d), 1e-4), 0.0, 1.0);

    // Paint x so that x + s (1 - x) is the merged alpha: the bar (alpha s) is
    // never painted twice where the bodies overlap it
    float s = useBar * texture(bar, qt_TexCoord0).a;
    float x = max(alpha * cov - s, 0.0) / max(1.0 - s, 1e-4);
    fragColor = vec4(fill.rgb * x, x) * qt_Opacity;
}
