#version 440

// Plate: motion over a painted wallpaper (#100). Port of the plate
// prototype in docs/design/prototypes/.
//
// The painting is already on screen as awww's still, so this draws only
// what moves, premultiplied over it: fog banks, brightening light,
// shafts and motes, and, where the plate swirls, the plate itself
// resampled on a looping flow map. Where nothing moves the output is
// fully transparent, so a failed shader simply leaves the still.
//
// The motion map is a small RGB image in plate space:
//   R fog   where fog may roll, and how dense
//   G light what breathes and flickers (the plate brightens there)
//   B swirl how strongly the plate turns around `centre`
//
// All coordinates are uv with the origin bottom-left; qt_TexCoord0 is
// top-left, so y is flipped on entry. The plate covers the screen the
// way awww's default crop does: scaled to fill, centred.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float hover;
    float shafts;      // 0..1: light shafts and motes toward `lightAt`
    float plateAspect; // plate width / height
    float fogStrength; // 1 = as painted; sky presets thicken it (D-097)
    vec2 mouse;        // screen uv
    vec2 resolution;   // pixels
    vec2 lightAt;      // plate uv of the light source
    vec2 centre;       // plate uv of the swirl centre
    vec4 fogTint;
    vec4 lightTint;
};

layout(binding = 1) uniform sampler2D plate;
layout(binding = 2) uniform sampler2D motion;

// Precision-safe hash (no large sin arguments).
float hash(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
               mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// Four octaves for the fog body, three for the warp that bends it: the
// fifth octave was below what half resolution can show (P1 budget).
float fbm(vec2 p, int octaves) {
    float a = 0.5, s = 0.0;
    for (int i = 0; i < octaves; i++) {
        s += a * noise(p);
        p = p * 2.03 + vec2(1.7, 9.2);
        a *= 0.5;
    }
    return s;
}

// Textures are stored top-down; flip uv for sampling.
vec3 platePx(vec2 pv) { return texture(plate, vec2(pv.x, 1.0 - pv.y)).rgb; }
vec3 motionPx(vec2 pv) { return texture(motion, vec2(pv.x, 1.0 - pv.y)).rgb; }

mat2 rot(float a) {
    float s = sin(a), c = cos(a);
    return mat2(c, -s, s, c);
}

void main() {
    vec2 uv = vec2(qt_TexCoord0.x, 1.0 - qt_TexCoord0.y);
    float asp = resolution.x / max(1.0, resolution.y);

    // Screen uv -> plate uv (cover, centred).
    float k = asp / plateAspect;
    vec2 pv = k > 1.0 ? vec2(uv.x, (uv.y - 0.5) / k + 0.5)
                      : vec2((uv.x - 0.5) * k + 0.5, uv.y);
    vec2 a = vec2(plateAspect, 1.0);

    vec3 m = motionPx(pv);
    vec3 base = platePx(pv);
    float t = time;

    // Premultiplied output: rgb is what is added on top of the still
    // after it is scaled by (1 - alpha).
    vec3 rgb = vec3(0.0);
    float alpha = 0.0;

    // ── Swirl: the plate itself, turned around the centre ──
    if (m.b > 0.002) {
        vec2 d = (pv - centre) * a;
        float r = length(d);
        float t1 = fract(t * 0.045);
        float t2 = fract(t * 0.045 + 0.5);
        float amax = 0.22 * m.b * (1.3 - r);
        vec2 d1 = rot((t1 - 0.5) * amax) * d * (1.0 + (t1 - 0.5) * 0.04 * m.b);
        vec2 d2 = rot((t2 - 0.5) * amax) * d * (1.0 + (t2 - 0.5) * 0.04 * m.b);
        vec3 s1 = platePx(clamp(centre + d1 / a, 0.001, 0.999));
        vec3 s2 = platePx(clamp(centre + d2 / a, 0.001, 0.999));
        vec3 sw = mix(s2, s1, 1.0 - abs(2.0 * t1 - 1.0));
        float w = smoothstep(0.0, 0.25, m.b);
        rgb = sw * w;
        alpha = w;
        base = mix(base, sw, w);
    }

    // ── Light: the plate brightens where it breathes ──
    if (m.g > 0.002) {
        float breath = 0.6 + 0.4 * sin(t * 1.1);
        float flicker = noise(pv * 40.0 + t * 2.0);
        float lift = m.g * (0.45 * breath + 0.35 * flicker);
        rgb += base * lift;
    }

    // ── Shafts and motes toward the light ──
    if (shafts > 0.0) {
        float acc = 0.0;
        vec2 dir = lightAt - pv;
        for (int i = 0; i < 8; i++) {
            float f = float(i) / 8.0;
            acc += motionPx(pv + dir * f * 0.9).g * (1.0 - f * 0.8);
        }
        float cone = smoothstep(0.55, 0.0, abs((pv.x - lightAt.x) * plateAspect) - (lightAt.y - pv.y) * 0.35)
                   * smoothstep(0.0, 0.5, pv.y);
        float breath = 0.75 + 0.25 * sin(t * 1.7);
        float shaft = acc / 8.0 * cone * (0.6 + 0.4 * noise(vec2(pv.x * 6.0 + t * 0.05, t * 0.08)));
        rgb += lightTint.rgb * shaft * 0.35 * breath * shafts;

        vec2 g = pv * vec2(plateAspect * 38.0, 38.0) + vec2(0.0, -t * 0.6);
        vec2 id = floor(g), fp = fract(g) - 0.5;
        float rnd = hash(id);
        if (rnd > 0.93) {
            vec2 o = vec2(hash(id + 1.7), hash(id + 3.1)) - 0.5;
            float d = length(fp - o * 0.6);
            rgb += lightTint.rgb * smoothstep(0.09, 0.0, d) * cone * 0.9 * shafts
                 * (0.5 + 0.5 * sin(t * 2.0 + rnd * 40.0));
        }
    }

    // ── Fog banks, parted by the pointer ──
    if (m.r > 0.002) {
        vec2 mp = (uv - mouse) * vec2(asp, 1.0);
        float clear = hover * smoothstep(0.24, 0.0, length(mp));
        vec2 q = vec2(pv.x * plateAspect * 1.1, pv.y * 2.4);
        vec2 w = vec2(fbm(q + t * 0.03, 3), fbm(q + vec2(5.2, 1.3) - t * 0.025, 3));
        float f = fbm(q * 1.2 + 2.0 * w + vec2(-t * 0.04, t * 0.01), 4);
        float fa = min(0.92, smoothstep(0.35, 0.9, f) * m.r * 0.7 * fogStrength * (1.0 - clear * 0.8));
        vec3 fc = fogTint.rgb * (0.35 + 0.4 * f);
        rgb = rgb * (1.0 - fa) + fc * fa;
        alpha = alpha + fa * (1.0 - alpha);
    }

    fragColor = vec4(rgb, alpha) * qt_Opacity;
}
