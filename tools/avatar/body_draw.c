/* A small z-buffer for tools/avatar/body_fit.py. Triangles as tools/avatar/body_tris writes them (27 floats: places,
   normals, shades). tris: also what each pixel shows (its triangle, whether from behind). gcc -O2 -shared -fPIC -lm */
#include <math.h>
#include <stdlib.h>
/* V: 12 floats, a world place -> view x, y, z (z toward the eye); k: the lens (pixels at distance 1);
   col: 3 floats a triangle; alpha: 1 a triangle (0: not drawn); both: 0 = faces turned away are not drawn */
void draw(const float *T, const float *col, const float *alpha, int nt, const float *V, float k, int w, int h, int both,
          const float *L, float *rgb, float *dep, int *who, unsigned char *back) {
    for (int t = 0; t < nt; t++) {
        if (alpha[t] <= 0) continue;
        const float *p = T + t * 27;
        float X[3], Y[3], Z[3], ok = 1;
        for (int i = 0; i < 3; i++) {
            const float *q = p + i * 3;
            float x = V[0] * q[0] + V[1] * q[1] + V[2] * q[2] + V[3], y = V[4] * q[0] + V[5] * q[1] + V[6] * q[2] + V[7], z = -(V[8] * q[0] + V[9] * q[1] + V[10] * q[2] + V[11]);
            if (z < 0.05f) { ok = 0; break; }
            X[i] = w / 2.f + x / z * k; Y[i] = h / 2.f - y / z * k; Z[i] = 1 / z;
        }
        if (!ok) continue;
        float A = (X[1] - X[0]) * (Y[2] - Y[0]) - (X[2] - X[0]) * (Y[1] - Y[0]);
        if (fabsf(A) < 1e-7f) continue;
        int away = A > 0;
        if (away && !both) continue;
        int x0 = fmaxf(0, floorf(fminf(X[0], fminf(X[1], X[2])))), x1 = fminf(w - 1, ceilf(fmaxf(X[0], fmaxf(X[1], X[2]))));
        int y0 = fmaxf(0, floorf(fminf(Y[0], fminf(Y[1], Y[2])))), y1 = fminf(h - 1, ceilf(fmaxf(Y[0], fmaxf(Y[1], Y[2]))));
        for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) {
            float fx = x + .5f, fy = y + .5f;
            float a = ((X[1] - fx) * (Y[2] - fy) - (X[2] - fx) * (Y[1] - fy)) / A, b = ((X[2] - fx) * (Y[0] - fy) - (X[0] - fx) * (Y[2] - fy)) / A, c = 1 - a - b;
            if (a < 0 || b < 0 || c < 0) continue;
            float z = a * Z[0] + b * Z[1] + c * Z[2];
            int i = y * w + x;
            if (z <= dep[i]) continue;
            dep[i] = z; who[i] = t; back[i] = away;
            float n[3], s[3];
            for (int j = 0; j < 3; j++) { n[j] = a * p[9 + j] + b * p[12 + j] + c * p[15 + j]; s[j] = a * p[18 + j] + b * p[21 + j] + c * p[24 + j]; }
            float l = sqrtf(n[0] * n[0] + n[1] * n[1] + n[2] * n[2]) + 1e-9f;
            float d = (n[0] * L[0] + n[1] * L[1] + n[2] * L[2]) / l;
            if (away) d = -d;
            float lit = alpha[t] > 1.5f ? 1.15f : 0.52f + 0.5f * (d > 0 ? d : d * 0.35f);
            for (int j = 0; j < 3; j++) rgb[i * 3 + j] = col[t * 3 + j] * s[j] * lit;
        }
    }
}
/* Two skins at one height flicker in each other. part: a triangle's part; near: studs. one, two: the part each pixel
   shows, and another part whose face (turned here too) is no further behind it than `near` (-1: none).
   Straight on (no lens): k pixels a stud. */
void close_(const float *T, const float *alpha, const int *part, int nt, const float *V, float k, int w, int h, float near_, int *one, int *two, float *d1, float *gap) {
    float *d2 = malloc(sizeof(float) * w * h);
    for (int i = 0; i < w * h; i++) { d1[i] = d2[i] = -1e9f; one[i] = two[i] = -1; }
    for (int t = 0; t < nt; t++) {
        if (alpha[t] <= 0) continue;
        const float *p = T + t * 27; float X[3], Y[3], Z[3];
        for (int i = 0; i < 3; i++) { const float *q = p + i * 3;
            X[i] = w / 2.f + k * (V[0] * q[0] + V[1] * q[1] + V[2] * q[2] + V[3]); Y[i] = h / 2.f - k * (V[4] * q[0] + V[5] * q[1] + V[6] * q[2] + V[7]); Z[i] = V[8] * q[0] + V[9] * q[1] + V[10] * q[2] + V[11]; }
        float A = (X[1] - X[0]) * (Y[2] - Y[0]) - (X[2] - X[0]) * (Y[1] - Y[0]);
        if (A > -1e-6f) continue;
        int x0 = fmaxf(0, floorf(fminf(X[0], fminf(X[1], X[2])))), x1 = fminf(w - 1, ceilf(fmaxf(X[0], fmaxf(X[1], X[2]))));
        int y0 = fmaxf(0, floorf(fminf(Y[0], fminf(Y[1], Y[2])))), y1 = fminf(h - 1, ceilf(fmaxf(Y[0], fmaxf(Y[1], Y[2]))));
        for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) {
            float fx = x + .5f, fy = y + .5f;
            float a = ((X[1] - fx) * (Y[2] - fy) - (X[2] - fx) * (Y[1] - fy)) / A, b = ((X[2] - fx) * (Y[0] - fy) - (X[0] - fx) * (Y[2] - fy)) / A, c = 1 - a - b;
            if (a < 0 || b < 0 || c < 0) continue;
            float z = a * Z[0] + b * Z[1] + c * Z[2]; int i = y * w + x;
            if (z > d1[i]) { if (one[i] != part[t]) { d2[i] = d1[i]; two[i] = one[i]; } d1[i] = z; one[i] = part[t]; }
            else if (part[t] != one[i] && z > d2[i]) { d2[i] = z; two[i] = part[t]; }
        }
    }
    for (int i = 0; i < w * h; i++) { gap[i] = d1[i] - d2[i]; if (two[i] >= 0 && gap[i] > near_) two[i] = -1; }
    free(d2);
}
/* how far each of n places is from the nearest of nt triangles (27 floats each), no further than `most` */
static float pt(const float *p, const float *t) {
    float ab[3], ac[3], ap[3]; for (int i = 0; i < 3; i++) { ab[i] = t[3 + i] - t[i]; ac[i] = t[6 + i] - t[i]; ap[i] = p[i] - t[i]; }
#define D(a, b) (a[0] * b[0] + a[1] * b[1] + a[2] * b[2])
    float d1 = D(ab, ap), d2 = D(ac, ap), v = 0, w = 0;
    float bp[3] = { p[0] - t[3], p[1] - t[4], p[2] - t[5] }, cp[3] = { p[0] - t[6], p[1] - t[7], p[2] - t[8] };
    float d3 = D(ab, bp), d4 = D(ac, bp), d5 = D(ab, cp), d6 = D(ac, cp), vc = d1 * d4 - d3 * d2, vb = d5 * d2 - d1 * d6, va = d3 * d6 - d5 * d4;
    if (d1 <= 0 && d2 <= 0) ; else if (d3 >= 0 && d4 <= d3) v = 1; else if (vc <= 0 && d1 >= 0 && d3 <= 0) v = d1 / (d1 - d3); else if (d6 >= 0 && d5 <= d6) w = 1;
    else if (vb <= 0 && d2 >= 0 && d6 <= 0) w = d2 / (d2 - d6); else if (va <= 0 && d4 - d3 >= 0 && d5 - d6 >= 0) { w = (d4 - d3) / ((d4 - d3) + (d5 - d6)); v = 1 - w; }
    else { float q = 1 / (va + vb + vc); v = vb * q; w = vc * q; }
    float s = 0; for (int i = 0; i < 3; i++) { float e = ap[i] - v * ab[i] - w * ac[i]; s += e * e; } return s;
}
void dist(const float *P, int n, const float *T, int nt, float most, float *out) {
    for (int i = 0; i < n; i++) {
        float best = most * most; const float *p = P + i * 3;
        for (int t = 0; t < nt; t++) { const float *q = T + t * 27; float r = sqrtf(best); int far_ = 0;
            for (int k = 0; k < 3 && !far_; k++) far_ = (q[k] - p[k] > r && q[k + 3] - p[k] > r && q[k + 6] - p[k] > r) || (p[k] - q[k] > r && p[k] - q[k + 3] > r && p[k] - q[k + 6] > r);
            if (far_) continue; float d = pt(p, q); if (d < best) best = d; }
        out[i] = sqrtf(best);
    }
}
