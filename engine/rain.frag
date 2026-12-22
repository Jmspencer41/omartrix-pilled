#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 res;
    float time;
    float cellW;
    float cellH;
    float atlasCols;
    float atlasRows;
    float glyphCount;
    float density;
    float tail;
    float speed;
    float flicker;
    float head;
    float glow;
    float scan;
    float accentPct;
    float layers;
    float reveal;
    float burst;
    float glitch;
    float glitchSeed;
    float alert;
    float textStrength;
    float crtCurve;
    float crtFringe;
    float crtVignette;
    float direction;   // 0 down, 1 up, 2 left, 3 right
    vec4 baseColor;
    vec4 accentA;
    vec4 accentB;
    vec4 alertColor;
};
layout(binding = 1) uniform sampler2D atlas;
layout(binding = 2) uniform sampler2D maskTex;

float h11(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float h21(vec2 p)  { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// One depth layer of rain; s scales the cell size, k is a per-layer seed.
vec4 layer(vec2 px, float s, float k, float dim, float useMask) {
    vec2 cell = vec2(cellW, cellH) * s;
    vec2 g = px / cell;
    float col = floor(g.x), row = floor(g.y);
    vec2 local = fract(g);
    // A stream is a column when the rain falls vertically and a row when it moves sideways.
    // The glyphs themselves stay upright and screen-aligned either way.
    bool horiz = direction > 1.5;
    bool reverse = direction > 0.5 && direction < 2.5;     // up and left run against the grid
    float strm = horiz ? row : col;
    float along = horiz ? col : row;
    float nAlong = horiz ? ceil(res.x / cell.x) : ceil(res.y / cell.y);
    if (reverse) along = nAlong - 1.0 - along;

    float hc = h11(strm + k * 91.7);
    bool skipCol = hc > density;
    bool maskOn = useMask > 0.5 && reveal > 0.0;
    if (skipCol && !maskOn) return vec4(0.0);

    float tl = max(3.0, (10.0 + h11(strm * 1.7 + k) * 16.0) * tail);
    float period = nAlong + tl;
    float spd = (3.0 + h11(strm * 3.1 + k * 5.0) * 9.0) * speed;
    float pos = mod(time * spd + h11(strm * 7.3 + k) * period, period);
    float d = mod(pos - along, period);
    bool inTrail = !skipCol && d < tl;
    if (!inTrail && !maskOn) return vec4(0.0);
    if (!inTrail) d = tl - 0.001;

    float b = pow(1.0 - d / tl, 1.6);
    if (useMask > 0.5 && reveal > 0.0) {
        vec2 cuv = (vec2(col, row) + 0.5) * cell / res;
        float mk = texture(maskTex, cuv).a;
        float lit = reveal * mk * (0.85 + 0.15 * h21(vec2(col, row + floor(time * 6.0))));
        b = max(inTrail ? b : 0.0, lit);
    }
    float step = floor(time * flicker + h21(vec2(col, row)) * 10.0);
    float gi = floor(h21(vec2(col + k, row + step)) * glyphCount);
    vec2 auv = (vec2(mod(gi, atlasCols), floor(gi / atlasCols)) + local) / vec2(atlasCols, atlasRows);
    float m = texture(atlas, auv).a;

    vec3 c = mix(baseColor.rgb, alertColor.rgb, alert);
    float pa = h11(strm * 5.9 + k * 3.0);
    if (pa < accentPct) c = (h11(strm + 0.5) < 0.5) ? accentA.rgb : accentB.rgb;
    c *= b;
    float hd = clamp(1.0 - d, 0.0, 1.0) * head;
    c += hd * (vec3(0.8) - c * 0.5);
    float halo = glow * pow(b, 4.0) * (1.0 - length(local - 0.5) * 1.4);
    c += clamp(hd, 0.0, 1.0) * 0.0;
    vec3 outc = c * m * dim + mix(baseColor.rgb, alertColor.rgb, alert) * max(halo, 0.0) * 0.35 * dim;
    return vec4(outc, m * b * dim);
}

// The clock / message: a finer grid than the rain, sampled from the mask with a few taps so
// letter edges stay clean. Each lit cell shows a changing glyph, brighter than the rain.
vec3 textLayer(vec2 px) {
    if (reveal <= 0.0) return vec3(0.0);
    vec2 cell = vec2(cellW, cellH) * 0.5;
    vec2 g = px / cell;
    float col = floor(g.x), row = floor(g.y);
    vec2 local = fract(g);
    vec2 cuv = (vec2(col, row) + 0.5) * cell / res;
    vec2 d = cell / res * 0.3;
    float cov = texture(maskTex, cuv).a * 0.4
              + (texture(maskTex, cuv + vec2(d.x, 0.0)).a + texture(maskTex, cuv - vec2(d.x, 0.0)).a
               + texture(maskTex, cuv + vec2(0.0, d.y)).a + texture(maskTex, cuv - vec2(0.0, d.y)).a) * 0.15;
    float on = smoothstep(0.4, 0.6, cov) * reveal;
    if (on <= 0.0) return vec3(0.0);
    float st = floor(time * flicker + h21(vec2(col, row)) * 10.0);
    float gi = floor(h21(vec2(col + 9.0, row + st)) * glyphCount);
    vec2 auv = (vec2(mod(gi, atlasCols), floor(gi / atlasCols)) + local) / vec2(atlasCols, atlasRows);
    float m = texture(atlas, auv).a;
    vec3 c = mix(baseColor.rgb, alertColor.rgb, alert);
    c = mix(c, vec3(1.0), 0.2 + 0.3 * textStrength);
    return c * on * (m + 0.12) * (0.4 + 0.6 * textStrength);
}

// Everything the wallpaper draws at one pixel, before the CRT finishing touches.
vec3 scene(vec2 px) {
    if (glitch > 0.0) {
        float band = floor(px.y / 24.0);
        float hb = h21(vec2(band, glitchSeed));
        if (hb > 0.78) px.x += (h21(vec2(band, glitchSeed + 3.0)) - 0.5) * glitch * res.x * 0.12;
    }
    vec3 rgb = vec3(0.0);
    if (layers > 1.5) {
        rgb += layer(px, 0.6, 1.0, 0.45, 0.0).rgb;
        rgb += layer(px, 1.0, 2.0, 0.8, 0.0).rgb;
        rgb += layer(px, 1.5, 3.0, 1.0, 0.0).rgb;
    } else {
        rgb += layer(px, 1.0, 2.0, 1.0, 0.0).rgb;
    }
    // Quiet the rain behind the text so the letters stand out, then draw the text on top.
    if (reveal > 0.0) {
        float mk = texture(maskTex, px / res).a;
        rgb *= 1.0 - 0.8 * textStrength * reveal * smoothstep(0.15, 0.55, mk);
        rgb += textLayer(px);
    }
    rgb *= 1.0 + burst * 0.8;
    if (glitch > 0.0) rgb = mix(rgb, rgb.brg * vec3(1.4, 0.3, 0.3), glitch * 0.25);
    return rgb;
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 cc = uv * 2.0 - 1.0;            // -1..1 across the screen
    float inside = 1.0;
    if (crtCurve > 0.5) {
        // Barrel distortion: sample further out toward the corners, so the picture bulges
        // like curved glass and the corners fall off the edge of the screen.
        vec2 w = cc * (1.0 + 0.07 * dot(cc, cc));
        inside = step(abs(w.x), 1.0) * step(abs(w.y), 1.0);
        uv = w * 0.5 + 0.5;
    }
    vec2 px = uv * res;

    vec3 rgb;
    if (crtFringe > 0.0) {
        // The colour channels drift apart toward the edges of the screen.
        float dx = crtFringe * 3.0 * (0.3 + abs(cc.x));
        rgb = vec3(scene(px - vec2(dx, 0.0)).r, scene(px).g, scene(px + vec2(dx, 0.0)).b);
    } else {
        rgb = scene(px);
    }
    rgb *= 1.0 - crtVignette * smoothstep(0.4, 1.25, length(cc));
    float scanl = 1.0 - scan * (0.5 + 0.5 * sin(px.y * 3.14159));
    fragColor = vec4(rgb * scanl * inside, 1.0) * qt_Opacity;
}
