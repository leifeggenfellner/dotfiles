#version 440

// Soul Sea: a dark sea under a black sun, seven cores on a tilted ring.
// Port of docs/design/prototypes/sunless.html (the reference). All
// numbers live in uv space with the origin bottom-left; Qt's
// qt_TexCoord0 is top-left, so y is flipped on entry.
//
// ShaderEffect can't pass arrays, so ripples arrive as rip0..rip7
// (world x, z, t0, strength) and core glows as glowA (cores 0-3) and
// glowB.xyz (cores 4-6). Colours are uniforms so the theme supplies
// them as token refs; the runtime never hard-codes a palette.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float phase;
    float hover;
    float fail;
    float open;
    vec2 mouse;
    vec2 resolution;
    vec4 rip0;
    vec4 rip1;
    vec4 rip2;
    vec4 rip3;
    vec4 rip4;
    vec4 rip5;
    vec4 rip6;
    vec4 rip7;
    vec4 glowA;
    vec4 glowB;
    vec4 ash;
    vec4 accent;
    vec4 danger;
};

const float TAU = 6.2831853;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float inside(float a, float b, float x) {
    return 1.0 - smoothstep(a, b, x);
}

vec3 scene(vec2 uv, float asp, float hy, vec2 sun, float tilt, float ph) {
    vec3 ASH = ash.rgb;
    vec3 acc = accent.rgb;
    vec3 DANGER = danger.rgb;
    float glow[7] = float[7](glowA.x, glowA.y, glowA.z, glowA.w, glowB.x, glowB.y, glowB.z);

    float above = uv.y - hy;
    vec3 col = mix(vec3(0.07, 0.068, 0.085), vec3(0.024, 0.024, 0.032), smoothstep(0.0, 0.55, above));
    col += vec3(0.035, 0.034, 0.042) * exp(-abs(above) * 26.0);

    vec2 q = (uv - sun) * vec2(asp, 1.0);
    float R = 0.085;
    float l = length(q);
    vec3 ring = mix(ASH, DANGER, fail);
    ring = mix(ring, acc, open);
    float o = max(l - R, 0.0);
    float br = 0.9 + 0.1 * sin(time * 0.55);
    col += ring * (exp(-o * 32.0) * 0.38 + exp(-o * 7.5) * 0.075) * br * (1.0 + open * 2.0);

    float rr = 0.205 * (1.0 - 0.85 * open);

    // Shadow filaments: faint strands radiating from the sun, bent by a
    // slow travelling wave. Angular width is constant, so they widen
    // and fade together with distance.
    if (l > R) {
        float th = atan(q.y, q.x);
        float bend = th + 0.11 * sin(l * 9.0 - time * 0.35 + th * 2.0);
        float s = abs(sin(bend * 9.0));
        float strand = inside(0.0, 0.05, s) * smoothstep(R, R + 0.06, l) * exp(-(l - R) * 2.6);
        col += ASH * strand * 0.06 * (1.0 - open);
    }

    // Cores sit within rr of the sun; their glow and threads are below
    // the dither floor 0.15 beyond that, so skip the rest for most pixels.
    if (l > rr + 0.15) return col;

    // Threads: one per core, a taut string from the sun's rim to the
    // core with a slight vibration (fixed at both ends). Drawn before the cores
    // and the sun's disc, so both sit in front of them.
    for (int i = 0; i < 7; i++) {
        float a = ph + float(i) * TAU / 7.0;
        vec2 op = vec2(cos(a) * rr, sin(a) * rr * tilt);
        float len = length(op);
        if (len <= R) continue;
        vec2 dir = op / len;
        vec2 p0 = dir * R;
        float span = len - R;
        vec2 rel = q - p0;
        float t = dot(rel, dir) / span;
        if (t <= 0.0 || t >= 1.0) continue;
        float sway = sin(t * 5.0 - time * 0.6 + float(i) * 1.3) * 0.0035 * sin(t * 3.14159);
        float d = abs(dot(rel, vec2(-dir.y, dir.x)) - sway);
        float g = glow[i];
        vec3 tc = mix(ASH * 0.35, acc * 0.8, g * 0.7);
        col += tc * exp(-d * d / 0.0000022) * (0.12 + 0.25 * g) * (1.0 - open);
    }
    for (int pass = 0; pass < 2; pass++) {
        if (pass == 1) {
            col = mix(col, vec3(0.003, 0.003, 0.005), inside(R - 0.0016, R + 0.0016, l));
            col += ring * 0.22 * exp(-abs(l - R + 0.002) * 500.0) * (1.0 + open);
        }
        for (int i = 0; i < 7; i++) {
            float a = ph + float(i) * TAU / 7.0;
            float dp = sin(a);
            if (pass == 0 && dp <= 0.0) continue;
            if (pass == 1 && dp > 0.0) continue;
            vec2 op = vec2(cos(a) * rr, dp * rr * tilt);
            float s = 0.012 * (1.0 - 0.3 * dp);
            vec2 dq = q - op;
            float d = length(dq);
            float g = glow[i];
            vec3 oc = mix(ASH * 0.6, acc, g);
            oc = mix(oc, DANGER, fail * 0.85);
            float body = inside(s * 0.82, s, d);
            vec3 bc = vec3(0.012) + oc * (0.1 + 0.55 * g) * inside(-s * 0.6, s * 0.9, length(dq - vec2(-0.3, 0.45) * s));
            col = mix(col, bc, body);
            col += oc * exp(-max(d - s, 0.0) * (85.0 - 45.0 * g)) * (0.1 + 0.5 * g) * (1.0 - body * 0.6);
            col += oc * 0.5 * (inside(s * 0.9, s * 1.02, d) - inside(s * 0.75, s * 0.9, d));
        }
    }
    return col;
}

void main() {
    vec2 uv = vec2(qt_TexCoord0.x, 1.0 - qt_TexCoord0.y);
    vec2 px = uv * resolution;
    float asp = resolution.x / max(resolution.y, 1.0);
    vec2 m = mouse - 0.5;
    float hy = 0.40 - m.y * 0.02;
    vec2 sun = vec2(0.5 + m.x * 0.012, hy + 0.2 + m.y * 0.006);
    float tilt = 0.30 + m.y * 0.22;
    float ph = phase + m.x * 0.7;

    vec3 col;
    if (uv.y >= hy) {
        col = scene(uv, asp, hy, sun, tilt, ph);
    } else {
        float d = hy - uv.y;
        float z = 1.0 / d;
        float t = time;
        vec2 p = vec2((uv.x - 0.5) * asp * z + m.x * 0.035, z);
        vec2 g = vec2(0.0);
        float h = 0.0;
        float k;
        float A;
        vec2 dir;
        float ar;
        dir = normalize(vec2(0.3, 1.0));  k = 25.0;  A = 0.020 * exp(-z * k * 0.0012);  ar = dot(dir, p) * k - t * 0.55; h += A * sin(ar); g += A * k * dir * cos(ar);
        dir = normalize(vec2(-0.6, 1.0)); k = 41.0;  A = 0.009 * exp(-z * k * 0.0012);  ar = dot(dir, p) * k - t * 0.8;  h += A * sin(ar); g += A * k * dir * cos(ar);
        dir = normalize(vec2(1.0, 0.25)); k = 73.0;  A = 0.004 * exp(-z * k * 0.0012);  ar = dot(dir, p) * k - t * 1.1;  h += A * sin(ar); g += A * k * dir * cos(ar);
        dir = normalize(vec2(-0.2, 1.0)); k = 120.0; A = 0.0018 * exp(-z * k * 0.0012); ar = dot(dir, p) * k - t * 1.5;  h += A * sin(ar); g += A * k * dir * cos(ar);

        vec4 rips[8] = vec4[8](rip0, rip1, rip2, rip3, rip4, rip5, rip6, rip7);
        for (int j = 0; j < 8; j++) {
            vec4 r = rips[j];
            float age = t - r.z;
            if (age < 0.0 || age > 7.0) continue;
            vec2 dv = p - r.xy;
            float dist = length(dv);
            float front = age * 0.55;
            float env = exp(-age * 0.75) * inside(front - 0.06, front + 0.08, dist) * exp(-dist * 1.2) * r.w;
            float rp = dist * 48.0 - age * 7.0;
            float A2 = 0.006 * exp(-z * 0.02);
            h += A2 * env * sin(rp);
            g += A2 * env * 48.0 * cos(rp) * dv / max(dist, 1e-4);
        }

        float gy = clamp(g.y, -2.0, 2.0);
        vec2 ruv = vec2(uv.x + g.x * d * 0.06, hy + d * max(0.15, 1.0 + gy * 0.35));
        vec3 refl = scene(ruv, asp, hy, sun, tilt, ph);
        float fres = mix(0.35, 0.92, inside(0.0, 0.25, d));
        col = mix(vec3(0.012, 0.012, 0.017), refl * 0.7, fres);
        col += ash.rgb * 0.022 * smoothstep(0.01, 0.03, h) * exp(-z * 0.03);
        vec2 sd = (uv - mouse) * vec2(asp, 2.6);
        col *= 1.0 - 0.42 * hover * exp(-dot(sd, sd) * 90.0);
        col = mix(col, vec3(0.06, 0.058, 0.072), exp(-d * 40.0) * 0.8);
    }

    vec2 vq = (uv - 0.5) * vec2(1.0, 1.3);
    col *= 1.0 - 0.55 * dot(vq, vq);
    col *= 1.0 - smoothstep(0.55, 1.0, open);
    col += (hash(px + fract(time) * 91.0) - 0.5) * (1.5 / 255.0);
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
