/* A small z-buffer renderer for the garment sheets (quick.py): triangles with a normal and a colour a
   corner, a sun with a soft shadow, light from the sky, darkening where surfaces meet. */
#include <math.h>
#include <stdlib.h>
#include <string.h>
typedef struct { float x, y, z; } v3;
static float cl(float a, float b, float c) { return a < b ? b : a > c ? c : a; }

/* pos: 9 floats a triangle (view space: x right, y up, z toward the eye), nrm: 9, col: 9 (linear),
   glow: 1. rgb: w*h*3, dep: w*h, nbuf w*h*3, sh: shadow visibility */
void raster(const float *pos, const float *nrm, const float *col, const float *glow, int nt, int w, int h, float sx, float sy, float ox, float oy,
            const float *L, float *rgb, float *dep, float *nb) {
    /* the sun's own depth map */
    int S = 2600; float *sm = malloc(sizeof(float) * S * S);
    for (int i = 0; i < S * S; i++) sm[i] = -1e9f;
    v3 l = { L[0], L[1], L[2] }; v3 u = { l.z, 0, -l.x }; float ul = sqrtf(u.x * u.x + u.z * u.z); u.x /= ul; u.z /= ul;
    v3 q = { l.y * u.z - l.z * u.y, l.z * u.x - l.x * u.z, l.x * u.y - l.y * u.x };
    float lo[2] = { 1e9, 1e9 }, hi[2] = { -1e9, -1e9 };
    float *lp = malloc(sizeof(float) * nt * 9);
    for (int i = 0; i < nt * 3; i++) {
        const float *p = pos + i * 3;
        lp[i * 3] = p[0] * u.x + p[1] * u.y + p[2] * u.z; lp[i * 3 + 1] = p[0] * q.x + p[1] * q.y + p[2] * q.z; lp[i * 3 + 2] = p[0] * l.x + p[1] * l.y + p[2] * l.z;
        for (int k = 0; k < 2; k++) { if (lp[i * 3 + k] < lo[k]) lo[k] = lp[i * 3 + k]; if (lp[i * 3 + k] > hi[k]) hi[k] = lp[i * 3 + k]; }
    }
    float ks = (S - 4) / fmaxf(hi[0] - lo[0], hi[1] - lo[1]);
    for (int pass = 0; pass < 2; pass++)
        for (int t = 0; t < nt; t++) {
            float X[3], Y[3], Z[3];
            for (int k = 0; k < 3; k++) {
                if (pass == 0) { X[k] = (lp[t * 9 + k * 3] - lo[0]) * ks + 2; Y[k] = (lp[t * 9 + k * 3 + 1] - lo[1]) * ks + 2; Z[k] = lp[t * 9 + k * 3 + 2]; }
                else { X[k] = pos[t * 9 + k * 3] * sx + ox; Y[k] = oy - pos[t * 9 + k * 3 + 1] * sy; Z[k] = pos[t * 9 + k * 3 + 2]; }
            }
            int W = pass ? w : S, H = pass ? h : S;
            float A = (X[1] - X[0]) * (Y[2] - Y[0]) - (X[2] - X[0]) * (Y[1] - Y[0]);
            if (fabsf(A) < 1e-7f) continue;
            if (pass == 1 && A > 0) continue; /* faces away */
            int x0 = (int)floorf(fminf(X[0], fminf(X[1], X[2]))), x1 = (int)ceilf(fmaxf(X[0], fmaxf(X[1], X[2])));
            int y0 = (int)floorf(fminf(Y[0], fminf(Y[1], Y[2]))), y1 = (int)ceilf(fmaxf(Y[0], fmaxf(Y[1], Y[2])));
            if (x0 < 0) x0 = 0; if (y0 < 0) y0 = 0; if (x1 >= W) x1 = W - 1; if (y1 >= H) y1 = H - 1;
            for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) {
                float px = x + 0.5f, py = y + 0.5f;
                float a = ((X[1] - px) * (Y[2] - py) - (X[2] - px) * (Y[1] - py)) / A, b = ((X[2] - px) * (Y[0] - py) - (X[0] - px) * (Y[2] - py)) / A, c = 1 - a - b;
                if (a < -1e-5f || b < -1e-5f || c < -1e-5f) continue;
                float z = a * Z[0] + b * Z[1] + c * Z[2];
                int i = y * W + x;
                if (pass == 0) { if (z > sm[i]) sm[i] = z; continue; }
                if (z <= dep[i]) continue;
                dep[i] = z;
                const float *N = nrm + t * 9, *C = col + t * 9;
                float nx = a * N[0] + b * N[3] + c * N[6], ny = a * N[1] + b * N[4] + c * N[7], nz = a * N[2] + b * N[5] + c * N[8];
                float nl = sqrtf(nx * nx + ny * ny + nz * nz) + 1e-9f; nx /= nl; ny /= nl; nz /= nl;
                nb[i * 3] = nx; nb[i * 3 + 1] = ny; nb[i * 3 + 2] = nz;
                const float *P = pos + t * 9; float w3[3];
                for (int k = 0; k < 3; k++) w3[k] = a * P[k] + b * P[k + 3] + c * P[k + 6] + (k == 0 ? nx : k == 1 ? ny : nz) * 0.03f;
                float su = (w3[0] * u.x + w3[1] * u.y + w3[2] * u.z - lo[0]) * ks + 2, sv = (w3[0] * q.x + w3[1] * q.y + w3[2] * q.z - lo[1]) * ks + 2, sd = w3[0] * l.x + w3[1] * l.y + w3[2] * l.z;
                float vis = 0; int R = (int)(0.045f * ks); if (R < 1) R = 1;
                for (int j = -2; j <= 2; j++) for (int k = -2; k <= 2; k++) {
                    int ux = (int)su + j * R / 2, uy = (int)sv + k * R / 2;
                    if (ux < 0 || uy < 0 || ux >= S || uy >= S || sm[uy * S + ux] < sd + 0.03f) vis += 1;
                }
                vis /= 25;
                float d = fmaxf(0, nx * l.x + ny * l.y + nz * l.z) * vis, fill = fmaxf(0, nx * -0.75f + ny * 0.25f + nz * 0.6f), sky = 0.5f + 0.5f * ny;
                float hx = l.x, hy = l.y, hz = l.z + 1, hl = sqrtf(hx * hx + hy * hy + hz * hz), sp = powf(fmaxf(0, (nx * hx + ny * hy + nz * hz) / hl), 26) * vis * 0.10f;
                float lit[3] = { 0.98f * d + 0.11f * fill + 0.30f + 0.20f * sky, 0.96f * d + 0.12f * fill + 0.31f + 0.21f * sky, 0.92f * d + 0.14f * fill + 0.36f + 0.24f * sky };
                for (int k = 0; k < 3; k++) {
                    float cc = a * C[k] + b * C[k + 3] + c * C[k + 6];
                    rgb[i * 3 + k] = glow[t] > 0 ? cc * 1.25f : cc * lit[k] + sp;
                }
            }
        }
    free(sm); free(lp);
}

/* how shut in each sample is: rays over its half space against the triangles near it.
   tri: 9 floats each; smp: position and normal; dirs: nd x 3 (z out); out: 0 open .. 1 shut */
void occlusion(const float *tri, int nt, const float *smp, int ns, const float *dirs, int nd, float reach, float *out) {
    float *bc = malloc(sizeof(float) * nt * 4); int *near_ = malloc(sizeof(int) * nt);
    for (int t = 0; t < nt; t++) {
        const float *p = tri + t * 9; float r = 0;
        for (int k = 0; k < 3; k++) bc[t * 4 + k] = (p[k] + p[k + 3] + p[k + 6]) / 3;
        for (int c = 0; c < 3; c++) { float d = 0; for (int k = 0; k < 3; k++) d += (p[c * 3 + k] - bc[t * 4 + k]) * (p[c * 3 + k] - bc[t * 4 + k]); if (d > r) r = d; }
        bc[t * 4 + 3] = sqrtf(r);
    }
    for (int s = 0; s < ns; s++) {
        const float *q = smp + s * 6, *n = q + 3; int m = 0;
        for (int t = 0; t < nt; t++) {
            float dx = bc[t * 4] - q[0], dy = bc[t * 4 + 1] - q[1], dz = bc[t * 4 + 2] - q[2], R = reach + bc[t * 4 + 3];
            if (dx * dx + dy * dy + dz * dz < R * R) near_[m++] = t;
        }
        float a[3]; if (fabsf(n[1]) < 0.9f) { a[0] = n[2]; a[1] = 0; a[2] = -n[0]; } else { a[0] = 0; a[1] = n[2]; a[2] = -n[1]; }
        float l = sqrtf(a[0] * a[0] + a[1] * a[1] + a[2] * a[2]); for (int k = 0; k < 3; k++) a[k] /= l;
        float b[3] = { n[1] * a[2] - n[2] * a[1], n[2] * a[0] - n[0] * a[2], n[0] * a[1] - n[1] * a[0] };
        float hit = 0, all = 0;
        for (int d = 0; d < nd; d++) {
            const float *D = dirs + d * 3; float w[3]; all += D[2];
            for (int k = 0; k < 3; k++) w[k] = a[k] * D[0] + b[k] * D[1] + n[k] * D[2];
            float best = reach;
            for (int i = 0; i < m; i++) {
                const float *p = tri + near_[i] * 9;
                float e1[3] = { p[3] - p[0], p[4] - p[1], p[5] - p[2] }, e2[3] = { p[6] - p[0], p[7] - p[1], p[8] - p[2] };
                float h[3] = { w[1] * e2[2] - w[2] * e2[1], w[2] * e2[0] - w[0] * e2[2], w[0] * e2[1] - w[1] * e2[0] };
                float A = e1[0] * h[0] + e1[1] * h[1] + e1[2] * h[2]; if (fabsf(A) < 1e-9f) continue;
                float f = 1 / A, z[3] = { q[0] - p[0], q[1] - p[1], q[2] - p[2] }, u = f * (z[0] * h[0] + z[1] * h[1] + z[2] * h[2]);
                if (u < 0 || u > 1) continue;
                float g[3] = { z[1] * e1[2] - z[2] * e1[1], z[2] * e1[0] - z[0] * e1[2], z[0] * e1[1] - z[1] * e1[0] }, v = f * (w[0] * g[0] + w[1] * g[1] + w[2] * g[2]);
                if (v < 0 || u + v > 1) continue;
                float t = f * (e2[0] * g[0] + e2[1] * g[1] + e2[2] * g[2]);
                if (t > 1e-5f && t < best) best = t;
            }
            hit += (1 - best / reach) * D[2];
        }
        out[s] = hit / all;
    }
    free(bc); free(near_);
}
