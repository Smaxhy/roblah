// MONSTER KIT, QUICK PICTURES: the inner loop (triangles into a depth buffer, then a contact shade)
#include <math.h>
#include <stdlib.h>
// p: n triangles, 9 floats each (x, y in pixels, z toward the eye in pixels); nn: normals; c: linear
// colours; kind 0 matt, 1 neon, 2 metal
void paint(int n, const double *p, const double *nn, const double *c, const int *kind, int W, int H, double *zb, double *col, double *glow, const double *key) {
  double hv[3] = {key[0], key[1], key[2] + 1};
  double hl = sqrt(hv[0]*hv[0] + hv[1]*hv[1] + hv[2]*hv[2]);
  for (int q = 0; q < 3; q++) hv[q] /= hl;
  for (int i = 0; i < n; i++) {
    const double *t = p + 9*i, *m = nn + 3*i, *b = c + 3*i;
    if (m[2] <= 0) continue;
    double D = (t[3]-t[0])*(t[7]-t[1]) - (t[6]-t[0])*(t[4]-t[1]);
    if (fabs(D) < 1e-9) continue;
    double ax = fmin(t[0], fmin(t[3], t[6])), bx = fmax(t[0], fmax(t[3], t[6]));
    double ay = fmin(t[1], fmin(t[4], t[7])), by = fmax(t[1], fmax(t[4], t[7]));
    int x0 = (int)fmax(0, floor(ax)), x1 = (int)fmin(W-1, ceil(bx)), y0 = (int)fmax(0, floor(ay)), y1 = (int)fmin(H-1, ceil(by));
    double cc[3], g[3] = {0,0,0};
    if (kind[i] == 1) { for (int q = 0; q < 3; q++) { cc[q] = fmin(1, b[q]*1.15 + 0.03); g[q] = b[q]; } }
    else {
      double d = fmax(0, m[0]*key[0] + m[1]*key[1] + m[2]*key[2]), sky = 0.5 + 0.5*m[1];
      double s = pow(fmax(0, m[0]*hv[0] + m[1]*hv[1] + m[2]*hv[2]), 14) * (kind[i] == 2 ? 0.5 : 0.22) * 0.45;
      for (int q = 0; q < 3; q++) cc[q] = b[q]*(0.36 + 0.24*sky + 0.78*d) + s;
    }
    for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) {
      double X = x + 0.5, Y = y + 0.5;
      double u = ((X-t[0])*(t[7]-t[1]) - (t[6]-t[0])*(Y-t[1])) / D, w = ((t[3]-t[0])*(Y-t[1]) - (X-t[0])*(t[4]-t[1])) / D;
      if (u < -1e-6 || w < -1e-6 || u + w > 1 + 1e-6) continue;
      double z = t[2] + u*(t[5]-t[2]) + w*(t[8]-t[2]);
      int k = y*W + x;
      if (z > zb[k]) { zb[k] = z; for (int q = 0; q < 3; q++) { col[3*k+q] = cc[q]; glow[3*k+q] = g[q]; } }
    }
  }
}
void shade(int W, int H, const double *zb, double *col, const double *glow, double r) {
  int N = 14; double ox[14], oy[14];
  for (int i = 0; i < N; i++) { double a = i*2.39996, q = r*sqrt((i+0.7)/N); ox[i] = q*cos(a); oy[i] = q*sin(a); }
  for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
    int k = y*W + x;
    if (zb[k] < -1e8 || glow[3*k] + glow[3*k+1] + glow[3*k+2] > 0) continue;
    double o = 0;
    for (int i = 0; i < N; i++) {
      int a = x + (int)ox[i], b = y + (int)oy[i];
      if (a < 0 || b < 0 || a >= W || b >= H) continue;
      double d = zb[b*W + a] - zb[k];
      if (d > r*0.35 && d < r*5) o += 1;
    }
    double f = 1 - 0.42*o/N;
    for (int q = 0; q < 3; q++) col[3*k+q] *= f;
  }
}
