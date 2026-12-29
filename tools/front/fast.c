/* A quick look at a filmed frame (tools/front/film.py): triangles, lamps, haze. Not a renderer:
   what stands where, how big, how it reads. cc -O3 -shared -fPIC -o fast.so fast.c -lm */
#include <math.h>
#include <stdlib.h>
#include <string.h>
typedef struct { float x, y, z; } V;
static float hash3(int x, int y, int z) { unsigned n = x * 374761393u + y * 668265263u + z * 2147483647u; n = (n ^ (n >> 13)) * 1274126177u; return ((n ^ (n >> 16)) & 0xffff) / 65535.f; }
static float noise(float x, float y, float z) {
	int i = floorf(x), j = floorf(y), k = floorf(z);
	float a = x - i, b = y - j, c = z - k, s = 0;
	a = a * a * (3 - 2 * a); b = b * b * (3 - 2 * b); c = c * c * (3 - 2 * c);
	for (int q = 0; q < 8; q++) s += hash3(i + (q & 1), j + (q >> 1 & 1), k + (q >> 2)) * ((q & 1) ? a : 1 - a) * ((q >> 1 & 1) ? b : 1 - b) * ((q >> 2) ? c : 1 - c);
	return s;
}
/* cam: right, up, back (rows of 3), eye. Triangles go to z, normal, colour, kind and place buffers. */
static void view(const float *cam, const float *p, float *o) {
	float d[3] = { p[0] - cam[9], p[1] - cam[10], p[2] - cam[11] };
	o[0] = d[0] * cam[0] + d[1] * cam[1] + d[2] * cam[2];
	o[1] = d[0] * cam[3] + d[1] * cam[4] + d[2] * cam[5];
	o[2] = -(d[0] * cam[6] + d[1] * cam[7] + d[2] * cam[8]);
}
void raster(int nt, const float *v, const float *n, const float *c, const unsigned char *kind, int W, int H, const float *cam, float f, float *zb, float *nb, float *cb, unsigned char *kb) {
	for (int t = 0; t < nt; t++) {
		float a[3][3];
		for (int k = 0; k < 3; k++) view(cam, v + t * 9 + k * 3, a[k]);
		/* (cut at the lens) */
		float P[4][3]; float B[4][3]; int m = 0;
		for (int k = 0; k < 3; k++) {
			float *p = a[k], *q = a[(k + 1) % 3]; float near = .25f;
			float bp[3] = { k == 0, k == 1, k == 2 }, bq[3] = { (k + 1) % 3 == 0, (k + 1) % 3 == 1, (k + 1) % 3 == 2 };
			if (p[2] >= near) { memcpy(P[m], p, 12); memcpy(B[m], bp, 12); m++; }
			if ((p[2] >= near) != (q[2] >= near)) { float s = (near - p[2]) / (q[2] - p[2]); for (int i = 0; i < 3; i++) { P[m][i] = p[i] + (q[i] - p[i]) * s; B[m][i] = bp[i] + (bq[i] - bp[i]) * s; } m++; }
		}
		for (int j = 1; j + 1 < m; j++) {
			int id[3] = { 0, j, j + 1 }; float sx[3], sy[3], iz[3];
			for (int k = 0; k < 3; k++) { iz[k] = 1 / P[id[k]][2]; sx[k] = W * .5f + P[id[k]][0] * iz[k] * f; sy[k] = H * .5f - P[id[k]][1] * iz[k] * f; }
			float A = (sx[1] - sx[0]) * (sy[2] - sy[0]) - (sx[2] - sx[0]) * (sy[1] - sy[0]);
			if (fabsf(A) < 1e-6f) continue;
			int x0 = fmaxf(0, floorf(fminf(sx[0], fminf(sx[1], sx[2])))), x1 = fminf(W - 1, ceilf(fmaxf(sx[0], fmaxf(sx[1], sx[2]))));
			int y0 = fmaxf(0, floorf(fminf(sy[0], fminf(sy[1], sy[2])))), y1 = fminf(H - 1, ceilf(fmaxf(sy[0], fmaxf(sy[1], sy[2]))));
			for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) {
				float px = x + .5f, py = y + .5f;
				float w1 = ((px - sx[0]) * (sy[2] - sy[0]) - (sx[2] - sx[0]) * (py - sy[0])) / A, w2 = ((sx[1] - sx[0]) * (py - sy[0]) - (px - sx[0]) * (sy[1] - sy[0])) / A, w0 = 1 - w1 - w2;
				if (w0 < 0 || w1 < 0 || w2 < 0) continue;
				float i = w0 * iz[0] + w1 * iz[1] + w2 * iz[2], z = 1 / i; int o = y * W + x;
				if (z >= zb[o]) continue;
				float u0 = w0 * iz[0] * z, u1 = w1 * iz[1] * z, u2 = w2 * iz[2] * z, b[3];
				for (int k = 0; k < 3; k++) b[k] = u0 * B[0][k] + u1 * B[id[1]][k] + u2 * B[id[2]][k];
				zb[o] = z; kb[o] = kind[t];
				for (int k = 0; k < 3; k++) { nb[o * 3 + k] = b[0] * n[t * 9 + k] + b[1] * n[t * 9 + 3 + k] + b[2] * n[t * 9 + 6 + k]; cb[o * 3 + k] = b[0] * c[t * 9 + k] + b[1] * c[t * 9 + 3 + k] + b[2] * c[t * 9 + 6 + k]; }
			}
		}
	}
}
/* L: at3, colour3, range, bright, dir3, cos of its half angle (-1: all round). top: a height map of the
   figures from above, S squares a side, `cell` studs each, from x0 z0: a soft shadow under them. */
void shade(int W, int H, const float *cam, float f, const float *zb, const float *nb, const float *cb, const unsigned char *kb, int nl, const float *L, const float *amb, const float *sun, const float *suncol, const float *fog, float fogk, const float *top, int S, float tx, float tz, float cell, float *out) {
	for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
		int o = y * W + x; float z = zb[o], *q = out + o * 3;
		if (z > 1e8f) { for (int k = 0; k < 3; k++) q[k] = fog[k] * .5f; continue; }
		float vx = (x + .5f - W * .5f) / f * z, vy = -(y + .5f - H * .5f) / f * z, p[3];
		for (int k = 0; k < 3; k++) p[k] = cam[9 + k] + cam[k] * vx + cam[3 + k] * vy - cam[6 + k] * z;
		const float *C = cb + o * 3;
		if (kb[o] == 1) { float hi = fmaxf(C[0], fmaxf(C[1], C[2])); for (int k = 0; k < 3; k++) q[k] = C[k] * 1.9f + .05f * fminf(1, hi * 8); continue; } /* (a dark neon stays dark) */
		float N[3] = { nb[o * 3], nb[o * 3 + 1], nb[o * 3 + 2] }, l = sqrtf(N[0] * N[0] + N[1] * N[1] + N[2] * N[2]) + 1e-6f;
		float e[3] = { cam[9] - p[0], cam[10] - p[1], cam[11] - p[2] }, el = sqrtf(e[0] * e[0] + e[1] * e[1] + e[2] * e[2]) + 1e-6f, fd = 0;
		for (int k = 0; k < 3; k++) { N[k] /= l; e[k] /= el; fd += N[k] * e[k]; }
		if (fd < 0) for (int k = 0; k < 3; k++) N[k] = -N[k];
		float s[3], sh = 1, up = .62f + .38f * N[1];
		if (kb[o] == 2) { /* the ground and the walls: grain, and the shadow of who stands there */
			sh = .84f + .32f * noise(p[0] * .55f, p[1] * .55f, p[2] * .55f) * (.7f + .3f * noise(p[0] * 2.3f, p[1] * 2.3f, p[2] * 2.3f));
			int a = (p[0] - tx) / cell, b = (p[2] - tz) / cell;
			if (N[1] > .5f && a > 0 && b > 0 && a < S && b < S) { float hh = top[b * S + a]; sh *= 1 - .62f * hh; }
		}
		for (int k = 0; k < 3; k++) s[k] = amb[k] * up;
		float d = fmaxf(0, N[0] * sun[0] + N[1] * sun[1] + N[2] * sun[2]);
		for (int k = 0; k < 3; k++) s[k] += suncol[k] * d;
		for (int i = 0; i < nl; i++) {
			const float *g = L + i * 12; float r[3] = { g[0] - p[0], g[1] - p[1], g[2] - p[2] }, dd = r[0] * r[0] + r[1] * r[1] + r[2] * r[2];
			if (dd > g[6] * g[6]) continue;
			float dl = sqrtf(dd) + 1e-5f, w = 1 - dl / g[6], nd = (N[0] * r[0] + N[1] * r[1] + N[2] * r[2]) / dl;
			if (g[11] > -1) { float cs = -(g[8] * r[0] + g[9] * r[1] + g[10] * r[2]) / dl; if (cs < g[11]) continue; w *= fminf(1, (cs - g[11]) / (.25f * (1 - g[11]) + 1e-4f)); }
			w *= w * g[7] * (.18f + .82f * fmaxf(0, nd));
			for (int k = 0; k < 3; k++) s[k] += g[3 + k] * w;
		}
		float rim = powf(1 - fabsf(fd), 3) * .25f, hz = 1 - expf(-fogk * z);
		for (int k = 0; k < 3; k++) { float a = C[k] * s[k] * sh + (kb[o] == 3 ? rim * s[k] : 0); q[k] = a + (fog[k] - a) * hz; }
	}
}
/* light and smoke, over the picture: four corners each, colour, alpha, mode (0 glow, round; 1 smoke; 2 a strip; 16..23 an eighth of a round glow drawn out along a beam; 32..39 the same of a puff of smoke, which covers and is cut hard by what it stands in, as in the game) */
void cards(int n, const float *Q, const float *c, const int *mode, int W, int H, const float *cam, float f, const float *zb, float *out) {
	for (int i = 0; i < n; i++) {
		float s[4][3]; int ok = 1;
		for (int k = 0; k < 4; k++) { view(cam, Q + i * 12 + k * 3, s[k]); if (s[k][2] < .3f) ok = 0; }
		if (!ok) continue;
		float X[4], Y[4], z = 0, lo = 1e9, hi = -1e9, l2 = 1e9, h2 = -1e9;
		for (int k = 0; k < 4; k++) { X[k] = W * .5f + s[k][0] / s[k][2] * f; Y[k] = H * .5f - s[k][1] / s[k][2] * f; z += s[k][2] / 4; lo = fminf(lo, X[k]); hi = fmaxf(hi, X[k]); l2 = fminf(l2, Y[k]); h2 = fmaxf(h2, Y[k]); }
		for (int y = fmaxf(0, l2); y <= fminf(H - 1, h2); y++) for (int x = fmaxf(0, lo); x <= fminf(W - 1, hi); x++) {
			float u = -1, v = 0; /* (z: this point's own depth: a wide card seen from the side cuts what it stands in where it does) */
			for (int t = 0; t < 2 && u < 0; t++) {
				int a = 0, b = t ? 2 : 1, d = t ? 3 : 2; float A = (X[b] - X[a]) * (Y[d] - Y[a]) - (X[d] - X[a]) * (Y[b] - Y[a]); if (fabsf(A) < 1e-6f) continue;
				float w1 = ((x + .5f - X[a]) * (Y[d] - Y[a]) - (X[d] - X[a]) * (y + .5f - Y[a])) / A, w2 = ((X[b] - X[a]) * (y + .5f - Y[a]) - (x + .5f - X[a]) * (Y[b] - Y[a])) / A;
				if (w1 < 0 || w2 < 0 || w1 + w2 > 1) continue;
				if (!t) { u = w1 + w2; v = w2; } else { u = w1; v = w1 + w2; }
				z = 1 / ((1 - w1 - w2) / s[a][2] + w1 / s[b][2] + w2 / s[d][2]);
			}
			if (u < 0) continue;
			int o = y * W + x; float soft = mode[i] >= 32 ? (z < zb[o]) : fminf(1, fmaxf(0, (zb[o] - z) / 1.2f + .2f)); if (soft <= 0) continue;
			float k; if (mode[i] == 2) { float e = 1 - fabsf(u * 2 - 1); k = e * e * (3 - 2 * e); } else if (mode[i] >= 32) { /* (the picture is a soft round cloud with folds in it) */ float a = (mode[i] - 32 + v) / 4 - 1, b = u * 2 - 1, r = sqrtf(a * a + b * b), g = .5f + .5f * sinf(a * 5.1f + 1.9f * sinf(b * 4.3f + 1)) * sinf(b * 5.7f + 1.7f * sinf(a * 3.9f)); k = r > 1 ? 0 : (1 - r * r); k = fminf(1, k * k * (1.15f + .5f * g) * (.72f + .4f * g)); } else if (mode[i] >= 16) { float a = (mode[i] - 16 + v) / 4 - 1, r = sqrtf(a * a + (u * 2 - 1) * (u * 2 - 1)); k = r > 1 ? 0 : (1 - r) * (1 - r) * (1 + 2 * r); } else { float r = sqrtf((u - .5f) * (u - .5f) + (v - .5f) * (v - .5f)) * 2; k = r > 1 ? 0 : (1 - r) * (1 - r) * (1 + 2 * r); }
			k *= c[i * 4 + 3] * soft;
			for (int q = 0; q < 3; q++) out[o * 3 + q] = mode[i] >= 32 ? out[o * 3 + q] * (1 - k) + c[i * 4 + q] * k : mode[i] == 1 ? out[o * 3 + q] * (1 - k) + c[i * 4 + q] * .5f * k : out[o * 3 + q] + c[i * 4 + q] * k * 1.5f;
		}
	}
}
/* figures from above into a height map */
void above(int nt, const float *v, float floor_, int S, float tx, float tz, float cell, float *top) {
	for (int t = 0; t < nt; t++) {
		const float *p = v + t * 9; float a[3][2], h = (p[1] + p[4] + p[7]) / 3 - floor_; if (h < -1) continue;
		for (int k = 0; k < 3; k++) { a[k][0] = (p[k * 3] - tx) / cell; a[k][1] = (p[k * 3 + 2] - tz) / cell; }
		float A = (a[1][0] - a[0][0]) * (a[2][1] - a[0][1]) - (a[2][0] - a[0][0]) * (a[1][1] - a[0][1]); if (fabsf(A) < 1e-7f) continue;
		float k = 1 / (1 + h * .09f);
		for (int y = fmaxf(0, fminf(a[0][1], fminf(a[1][1], a[2][1]))); y <= fminf(S - 1, fmaxf(a[0][1], fmaxf(a[1][1], a[2][1]))); y++)
			for (int x = fmaxf(0, fminf(a[0][0], fminf(a[1][0], a[2][0]))); x <= fminf(S - 1, fmaxf(a[0][0], fmaxf(a[1][0], a[2][0]))); x++) {
				float px = x + .5f, py = y + .5f, w1 = ((px - a[0][0]) * (a[2][1] - a[0][1]) - (a[2][0] - a[0][0]) * (py - a[0][1])) / A, w2 = ((a[1][0] - a[0][0]) * (py - a[0][1]) - (px - a[0][0]) * (a[1][1] - a[0][1])) / A;
				if (w1 >= -.05f && w2 >= -.05f && w1 + w2 <= 1.05f) top[y * S + x] = fmaxf(top[y * S + x], k);
			}
	}
}
