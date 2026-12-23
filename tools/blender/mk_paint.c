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
// which faces nobody can ever see: from points on face i (its triangles tf[i]..tf[i+1]), a ray in each
// of nd directions; seen as soon as one gets away without meeting another triangle of the o list
static int hits(const double *o, const double *d, const double *T, int n) {
  for (int k = 0; k < n; k++) {
    const double *t = T + 12*k;  // a, e1, e2, (spare)
    double px = d[1]*t[8]-d[2]*t[7], py = d[2]*t[6]-d[0]*t[8], pz = d[0]*t[7]-d[1]*t[6];
    double D = t[3]*px + t[4]*py + t[5]*pz;
    if (fabs(D) < 1e-12) continue;
    double sx = o[0]-t[0], sy = o[1]-t[1], sz = o[2]-t[2];
    double u = (sx*px + sy*py + sz*pz)/D;
    if (u < 0 || u > 1) continue;
    double qx = sy*t[5]-sz*t[4], qy = sz*t[3]-sx*t[5], qz = sx*t[4]-sy*t[3];
    double v = (d[0]*qx + d[1]*qy + d[2]*qz)/D;
    if (v < 0 || u + v > 1) continue;
    if ((t[6]*qx + t[7]*qy + t[8]*qz)/D > 1e-6) return 1;
  }
  return 0;
}
void seen(int nf, const int *tf, const double *P, const double *N, int no, const double *O, int nd, const double *dirs, int *out) {
  double *T = malloc(sizeof(double)*12*(no+1));
  for (int k = 0; k < no; k++) for (int q = 0; q < 3; q++) {
    T[12*k+q] = O[9*k+q]; T[12*k+3+q] = O[9*k+3+q]-O[9*k+q]; T[12*k+6+q] = O[9*k+6+q]-O[9*k+q];
  }
  static const double W[4][3] = {{.3333,.3333,.3334},{.8,.1,.1},{.1,.8,.1},{.1,.1,.8}};
  for (int i = 0; i < nf; i++) {
    int s = 0;
    for (int j = tf[i]; j < tf[i+1] && !s; j++) {
      const double *t = P + 9*j, *n = N + 3*j;
      for (int w = 0; w < 4 && !s; w++) {
        double o[3];
        for (int q = 0; q < 3; q++) o[q] = W[w][0]*t[q] + W[w][1]*t[3+q] + W[w][2]*t[6+q] + n[q]*2e-3;
        for (int d = 0; d < nd && !s; d++) {
          const double *r = dirs + 3*d;
          if (r[0]*n[0] + r[1]*n[1] + r[2]*n[2] < 0.05) continue;
          if (!hits(o, r, T, no)) s = 1;
        }
      }
    }
    out[i] = s;
  }
  free(T);
}
