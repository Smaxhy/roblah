/* mk_finer.py's quick half: draws triangles into small pictures, and picks shapes by what they make right. */
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

/* n triangles (9 floats, already turned: x right, y up, z toward the eye, in dots), colours rgb each */
static void raster(int S, float *z, float *rgb, int n, const float *t, const float *c, int *box) {
  for (int i = 0; i < n; i++) {
    const float *p = t + 9 * i;
    float x0 = p[0], y0 = p[1], x1 = p[3], y1 = p[4], x2 = p[6], y2 = p[7];
    float d = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0);
    if (!(fabsf(d) > 1e-6f)) continue;
    int lx = fmaxf(0, floorf(fminf(x0, fminf(x1, x2)))), hx = fminf(S - 1, ceilf(fmaxf(x0, fmaxf(x1, x2))));
    int ly = fmaxf(0, floorf(fminf(y0, fminf(y1, y2)))), hy = fminf(S - 1, ceilf(fmaxf(y0, fmaxf(y1, y2))));
    if (lx > hx || ly > hy) continue;
    if (box) { if (lx < box[0]) box[0] = lx; if (ly < box[1]) box[1] = ly; if (hx > box[2]) box[2] = hx; if (hy > box[3]) box[3] = hy; }
    for (int y = ly; y <= hy; y++) for (int x = lx; x <= hx; x++) {
      float px = x + .5f - x0, py = y + .5f - y0;
      float u = (px * (y2 - y0) - (x2 - x0) * py) / d, v = ((x1 - x0) * py - px * (y1 - y0)) / d;
      if (u < -1e-4f || v < -1e-4f || u + v > 1.0002f) continue;
      float zz = p[2] + u * (p[5] - p[2]) + v * (p[8] - p[2]);
      int k = y * S + x;
      if (zz > z[k]) { z[k] = zz; memcpy(rgb + 3 * k, c + 3 * i, 12); }
    }
  }
}
#define NONE -1e8f
static inline float off(const float *a, int ina, const float *b, int inb) {
  /* (what sticks out where there is nothing is worse than a piece that is missing) */
  if (ina != inb) return ina ? 1.7f : 1.1f;
  if (!ina) return 0;
  float d = fabsf(a[0] - b[0]) + fabsf(a[1] - b[1]) + fabsf(a[2] - b[2]);
  d *= 1.1f;
  return d > 1 ? 1 : d;
}
/* many candidates against one picture of V views (each S x S): out[k] = its mistakes over the dots there are */
void alone(int S, int V, int n, const float *t, const float *c, int K, const int *from, const float *ct, const float *cc, float *out) {
  /* t: V x n x 9 */
  float *z = malloc(4 * S * S * V), *r = malloc(12 * S * S * V), *z2 = malloc(4 * S * S), *r2 = malloc(12 * S * S);
  for (int i = 0; i < S * S * V; i++) z[i] = -1e9f;
  int all = from[K];
  float dots = 1;
  for (int v = 0; v < V; v++) raster(S, z + v * S * S, r + 3 * v * S * S, n, t + 9 * n * v, c + 3 * n * v, 0);
  for (int i = 0; i < S * S * V; i++) dots += z[i] > NONE;
  for (int k = 0; k < K; k++) {
    float e = 0;
    for (int v = 0; v < V; v++) {
      for (int i = 0; i < S * S; i++) z2[i] = -1e9f;
      raster(S, z2, r2, from[k + 1] - from[k], ct + 9 * (all * v + from[k]), cc + 3 * (all * v + from[k]), 0);
      for (int i = 0; i < S * S; i++) e += off(r2 + 3 * i, z2[i] > NONE, r + 3 * (v * S * S + i), z[v * S * S + i] > NONE);
    }
    out[k] = e / dots;
  }
  free(z); free(r); free(z2); free(r2);
}
typedef struct { int b[4]; float *z, *r; } Pic;
/* K candidates over V views; fixed: the first F are in from the start. must[k] >= 0: one of each such number has to be in.
   picks: in their order; returns how many. weight: a dot's in each view */
int pick(int S, int V, const float *w, int n, const float *t, const float *c, int K, const int *from, const float *ct, const float *cc,
         const float *cost, int F, int most, float eps, const float *depth, int *picks, float *gains) {
  int SS = S * S, all = from[K];
  float *z = malloc(4L * SS * V), *r = malloc(12L * SS * V), *nz = malloc(4L * SS * V), *nr = malloc(12L * SS * V), *err = malloc(4L * SS * V);
  for (int i = 0; i < SS * V; i++) { z[i] = nz[i] = -1e9f; }
  for (int v = 0; v < V; v++) raster(S, z + v * SS, r + 3 * v * SS, n, t + 9L * n * v, c + 3L * n * v, 0);
  Pic *P = calloc((size_t)K * V, sizeof(Pic));
  float *tz = malloc(4 * SS), *tr = malloc(12 * SS);
  for (int k = 0; k < K; k++) for (int v = 0; v < V; v++) {
    Pic *q = P + k * V + v;
    q->b[0] = q->b[1] = S; q->b[2] = q->b[3] = -1;
    for (int i = 0; i < SS; i++) tz[i] = -1e9f;
    raster(S, tz, tr, from[k + 1] - from[k], ct + 9L * (all * (long)v + from[k]), cc + 3L * (all * (long)v + from[k]), q->b);
    int W = q->b[2] - q->b[0] + 1, H = q->b[3] - q->b[1] + 1;
    if (W < 1 || H < 1) { q->b[2] = -1; continue; }
    q->z = malloc(4 * W * H); q->r = malloc(12 * W * H);
    for (int y = 0; y < H; y++) { memcpy(q->z + y * W, tz + (y + q->b[1]) * S + q->b[0], 4 * W); memcpy(q->r + 3 * y * W, tr + 3 * ((y + q->b[1]) * S + q->b[0]), 12 * W); }
  }
  for (int i = 0; i < SS * V; i++) err[i] = off(nr + 3 * i, nz[i] > NONE, r + 3 * i, z[i] > NONE);
  char *in = calloc(K, 1);
  float *last = malloc(4 * K);
  int got = 0;
#define PUT(k) for (int v = 0; v < V; v++) { Pic *q = P + (k) * V + v; if (q->b[2] < 0) continue; int W = q->b[2] - q->b[0] + 1; \
    for (int y = q->b[1]; y <= q->b[3]; y++) for (int x = q->b[0]; x <= q->b[2]; x++) { int i = v * SS + y * S + x, j = (y - q->b[1]) * W + x - q->b[0]; \
      if (q->z[j] > nz[i]) { nz[i] = q->z[j]; memcpy(nr + 3 * i, q->r + 3 * j, 12); err[i] = off(nr + 3 * i, 1, r + 3 * i, z[i] > NONE); } } }
  for (int round = 0; round < 3; round++) {
    if (round == 0) for (int k = 0; k < F; k++) { in[k] = 1; PUT(k) }
    /* (what a shape makes right only shrinks as others go in, nearly always: so the last number known of each is
       enough to know whom to ask again, and all of them are asked anew every now and then) */
    for (int k = F; k < K; k++) last[k] = 1e9f;
    while (got < most) {
      if (got % 16 == 0) for (int k = F; k < K; k++) last[k] = 1e9f;
      int best = -1; float bg = eps;
      for (;;) {
        int k = -1; float top = bg;
        for (int j = F; j < K; j++) if (!in[j] && j != best && last[j] > top) { top = last[j]; k = j; }
        if (k < 0) break;
        float g = 0;
        for (int v = 0; v < V; v++) { Pic *q = P + k * V + v; if (q->b[2] < 0) continue; int W = q->b[2] - q->b[0] + 1; float gv = 0;
          for (int y = q->b[1]; y <= q->b[3]; y++) for (int x = q->b[0]; x <= q->b[2]; x++) { int i = v * SS + y * S + x, j = (y - q->b[1]) * W + x - q->b[0];
            if (q->z[j] > nz[i]) { float e = err[i] - off(q->r + 3 * j, 1, r + 3 * i, z[i] > NONE);
              /* (what stands out of the flesh is wrong even in the right colour: it hides what comes next) */
              if (z[i] > NONE && q->z[j] > z[i] + depth[v]) e -= v < 5 ? 0.25f : 0.7f;
              gv += e; } }
          g += gv * w[v]; }
        g *= cost[k];
        last[k] = g;
        if (g > bg) { bg = g; best = k; }
      }
      if (best < 0) break;
      in[best] = 1; picks[got] = best; gains[got] = bg; got++;
      PUT(best)
    }
    if (round == 2) break;
    /* what has come to nothing goes, and makes room */
    int gone = 0;
    for (int a = got - 1; a >= 0; a--) {
      /* without it */
      float g = 0; int k = picks[a];
      for (int v = 0; v < V; v++) { Pic *q = P + k * V + v; if (q->b[2] < 0) continue; int W = q->b[2] - q->b[0] + 1; float gv = 0;
        for (int y = q->b[1]; y <= q->b[3]; y++) for (int x = q->b[0]; x <= q->b[2]; x++) { int i = v * SS + y * S + x, j = (y - q->b[1]) * W + x - q->b[0];
          if (q->z[j] < nz[i] || q->z[j] < NONE) continue;
          float bz = -1e9f; const float *bc = 0;
          for (int o = -F; o < got; o++) { int m = o < 0 ? o + F : picks[o]; if (m == k) continue; Pic *s = P + m * V + v; if (x < s->b[0] || x > s->b[2] || y < s->b[1] || y > s->b[3]) continue;
            int h = (y - s->b[1]) * (s->b[2] - s->b[0] + 1) + x - s->b[0]; if (s->z[h] > bz) { bz = s->z[h]; bc = s->r + 3 * h; } }
          gv += off(bc ? bc : r, bz > NONE, r + 3 * i, z[i] > NONE) - err[i]; }
        g += gv * w[v]; }
      if (g < eps) {
        in[k] = 0; gone++;
        for (int o = a; o + 1 < got; o++) { picks[o] = picks[o + 1]; gains[o] = gains[o + 1]; }
        got--;
        for (int i = 0; i < SS * V; i++) { nz[i] = -1e9f; err[i] = off(nr, 0, r + 3 * i, z[i] > NONE); }
        for (int o = 0; o < F; o++) { PUT(o) }
        for (int o = 0; o < got; o++) { PUT(picks[o]) }
      }
    }
    if (!gone) break;
  }
  for (int i = 0; i < K * V; i++) { free(P[i].z); free(P[i].r); }
  free(P); free(z); free(r); free(nz); free(nr); free(err); free(tz); free(tr); free(in); free(last);
  return got;
}
