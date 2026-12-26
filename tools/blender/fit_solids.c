/* fit_solids.py's loops: pictures of triangles from one side, and what is inside a lump. */
#include <math.h>

/* n triangles (x, y, z of three corners each, x and y in pixels, z away from the eye): the nearest
   triangle at every pixel of an N x N picture, and how far it is */
void zbuf(int n, const double *t, int N, double *depth, int *who)
{
	for (int k = 0; k < n; k++, t += 9) {
		double x0 = t[0], y0 = t[1], z0 = t[2], x1 = t[3], y1 = t[4], z1 = t[5], x2 = t[6], y2 = t[7], z2 = t[8];
		double w = (x1 - x0) * (y2 - y0) - (y1 - y0) * (x2 - x0);
		if (fabs(w) < 1e-9)
			continue;
		int a0 = (int)floor(fmin(x0, fmin(x1, x2)) - 0.5), a1 = (int)ceil(fmax(x0, fmax(x1, x2)) - 0.5);
		int b0 = (int)floor(fmin(y0, fmin(y1, y2)) - 0.5), b1 = (int)ceil(fmax(y0, fmax(y1, y2)) - 0.5);
		if (a0 < 0) a0 = 0;
		if (b0 < 0) b0 = 0;
		if (a1 > N - 1) a1 = N - 1;
		if (b1 > N - 1) b1 = N - 1;
		for (int j = b0; j <= b1; j++)
			for (int i = a0; i <= a1; i++) {
				double X = i + 0.5, Y = j + 0.5;
				double a = ((x1 - X) * (y2 - Y) - (y1 - Y) * (x2 - X)) / w;
				double b = ((x2 - X) * (y0 - Y) - (y2 - Y) * (x0 - X)) / w;
				double c = 1 - a - b;
				if (a < 0 || b < 0 || c < 0)
					continue;
				double z = a * z0 + b * z1 + c * z2;
				if (z < depth[j * N + i]) {
					depth[j * N + i] = z;
					who[j * N + i] = k;
				}
			}
	}
}

/* n triangles on a grid of G x G x G cells: every way through one (+1 or -1 by its side), noted where
   along Z it is; summed up along Z that says what is inside */
void through(int n, const double *t, int G, float *diff)
{
	const double ox = 0.5137, oy = 0.50959;
	for (int k = 0; k < n; k++, t += 9) {
		double x0 = t[0], y0 = t[1], z0 = t[2], x1 = t[3], y1 = t[4], z1 = t[5], x2 = t[6], y2 = t[7], z2 = t[8];
		double w = (x1 - x0) * (y2 - y0) - (y1 - y0) * (x2 - x0);
		if (fabs(w) < 1e-9)
			continue;
		int a0 = (int)floor(fmin(x0, fmin(x1, x2)) - 0.6), a1 = (int)ceil(fmax(x0, fmax(x1, x2)) - 0.4);
		int b0 = (int)floor(fmin(y0, fmin(y1, y2)) - 0.6), b1 = (int)ceil(fmax(y0, fmax(y1, y2)) - 0.4);
		if (a0 < 0) a0 = 0;
		if (b0 < 0) b0 = 0;
		if (a1 > G - 1) a1 = G - 1;
		if (b1 > G - 1) b1 = G - 1;
		for (int i = a0; i <= a1; i++)
			for (int j = b0; j <= b1; j++) {
				double X = i + ox, Y = j + oy;
				double a = ((x1 - X) * (y2 - Y) - (y1 - Y) * (x2 - X)) / w;
				double b = ((x2 - X) * (y0 - Y) - (y2 - Y) * (x0 - X)) / w;
				double c = 1 - a - b;
				if (a < 0 || b < 0 || c < 0)
					continue;
				int z = (int)ceil(a * z0 + b * z1 + c * z2 - 0.5);
				if (z < 0) z = 0;
				if (z > G) z = G;
				diff[(i * G + j) * (G + 1) + z] += w > 0 ? 1.0f : -1.0f;
			}
	}
}

/* ── solids, looked at along +Z ──────────────────────────────────────────────
   a solid is 16 numbers: its shape (0 block, 1 ball, 2 rod along X, 3 wedge, 4 corner wedge), its middle
   (3, in pixels), its half sizes (3, in pixels), its own X, Y, Z ways (3 x 3) in the picture's space */
typedef struct {
	double u[3], ux[3], uy[3], v[3]; /* where a ray starts and goes, in the solid's own box of half size 1 */
	double w[9], h[3];
	int shape, x0, x1, y0, y1;
} Ray;

static void aim(const double *s, int N, Ray *r)
{
	const double *c = s + 1, *h = s + 4, *a = s + 7;
	double ex = 0, ey = 0;
	r->shape = (int)s[0];
	for (int i = 0; i < 3; i++) {
		const double *w = a + 3 * i;
		r->u[i] = -(c[0] * w[0] + c[1] * w[1] + c[2] * w[2]) / h[i];
		r->ux[i] = w[0] / h[i];
		r->uy[i] = w[1] / h[i];
		r->v[i] = w[2] / h[i];
		r->h[i] = h[i];
		ex += fabs(w[0]) * h[i];
		ey += fabs(w[1]) * h[i];
		for (int k = 0; k < 3; k++)
			r->w[3 * i + k] = w[k];
	}
	r->x0 = (int)floor(c[0] - ex - 0.5);
	r->x1 = (int)ceil(c[0] + ex - 0.5);
	r->y0 = (int)floor(c[1] - ey - 0.5);
	r->y1 = (int)ceil(c[1] + ey - 0.5);
	if (r->x0 < 0) r->x0 = 0;
	if (r->y0 < 0) r->y0 = 0;
	if (r->x1 > N - 1) r->x1 = N - 1;
	if (r->y1 > N - 1) r->y1 = N - 1;
}

static const double BLOCK[6][4] = { { 1, 0, 0, 1 }, { -1, 0, 0, 1 }, { 0, 1, 0, 1 }, { 0, -1, 0, 1 }, { 0, 0, 1, 1 }, { 0, 0, -1, 1 } };
static const double WEDGE[5][4] = { { 1, 0, 0, 1 }, { -1, 0, 0, 1 }, { 0, -1, 0, 1 }, { 0, 0, 1, 1 }, { 0, 1, -1, 0 } };
static const double CORNER[5][4] = { { 0, -1, 0, 1 }, { 1, 0, 0, 1 }, { 0, 0, -1, 1 }, { -1, 1, 0, 0 }, { 0, 1, 1, 0 } };

/* the first point of it on the ray through a pixel: how far, and which way its skin looks there */
static int hit(const Ray *r, double x, double y, double *t, double *n)
{
	double u[3], m[3] = { 0, 0, 0 };
	const double *v = r->v;
	double in = -1e18, out = 1e18;
	for (int i = 0; i < 3; i++)
		u[i] = r->u[i] + x * r->ux[i] + y * r->uy[i];
	if (r->shape == 1 || r->shape == 2) {
		int k = r->shape == 2 ? 1 : 0;
		double A = 0, B = 0, C = -1;
		for (int i = k; i < 3; i++) {
			A += v[i] * v[i];
			B += u[i] * v[i];
			C += u[i] * u[i];
		}
		if (A < 1e-18) {
			if (C > 0)
				return 0;
		} else {
			double d = B * B - A * C;
			if (d <= 0)
				return 0;
			d = sqrt(d);
			in = (-B - d) / A;
			out = (-B + d) / A;
			for (int i = k; i < 3; i++)
				m[i] = u[i] + in * v[i];
		}
		if (k) {
			if (fabs(v[0]) < 1e-12) {
				if (fabs(u[0]) > 1)
					return 0;
			} else {
				double a = (-1 - u[0]) / v[0], b = (1 - u[0]) / v[0], s = v[0] > 0 ? -1 : 1;
				if (a > b) {
					double q = a;
					a = b;
					b = q;
				}
				if (a > in) {
					in = a;
					m[0] = s;
					m[1] = m[2] = 0;
				}
				if (b < out)
					out = b;
			}
		}
	} else {
		const double(*P)[4] = r->shape == 0 ? BLOCK : r->shape == 3 ? WEDGE : CORNER;
		int c = r->shape == 0 ? 6 : 5, at = -1;
		for (int i = 0; i < c; i++) {
			double nv = P[i][0] * v[0] + P[i][1] * v[1] + P[i][2] * v[2];
			double d = P[i][3] - (P[i][0] * u[0] + P[i][1] * u[1] + P[i][2] * u[2]);
			if (fabs(nv) < 1e-12) {
				if (d < 0)
					return 0;
			} else if (nv < 0) {
				if (d / nv > in) {
					in = d / nv;
					at = i;
				}
			} else if (d / nv < out)
				out = d / nv;
		}
		if (at >= 0)
			for (int i = 0; i < 3; i++)
				m[i] = P[at][i];
	}
	if (in >= out)
		return 0;
	*t = in;
	double l = 0;
	for (int k = 0; k < 3; k++) {
		n[k] = m[0] / r->h[0] * r->w[k] + m[1] / r->h[1] * r->w[3 + k] + m[2] / r->h[2] * r->w[6 + k];
		l += n[k] * n[k];
	}
	l = l > 0 ? 1 / sqrt(l) : 0;
	for (int k = 0; k < 3; k++)
		n[k] *= l;
	return 1;
}

/* how unlike a lump some solids are, in V pictures of N x N: on (over 0: the lump is there, and how bad it is to
   miss it; under 0: it isn't, and how bad it is to be there), nrm (its skin's way, 3 a pixel), w (a picture's
   weight), s (n solids for each picture, one picture after another). 0: just like it */
double unlike(int V, int N, const float *on, const float *nrm, const double *w, int n, const double *s, double *depth, float *way)
{
	double sum = 0, all = 0;
	for (int v = 0; v < V; v++, on += N * N, nrm += 3 * N * N, s += 16 * n) {
		double bad = 0, mask = 0;
		for (int i = 0; i < N * N; i++)
			depth[i] = 1e17;
		for (int k = 0; k < n; k++) {
			Ray r;
			aim(s + 16 * k, N, &r);
			for (int y = r.y0; y <= r.y1; y++)
				for (int x = r.x0; x <= r.x1; x++) {
					double t, m[3];
					if (hit(&r, x + 0.5, y + 0.5, &t, m) && t < depth[y * N + x]) {
						depth[y * N + x] = t;
						for (int q = 0; q < 3; q++)
							way[3 * (y * N + x) + q] = (float)m[q];
					}
				}
		}
		for (int i = 0; i < N * N; i++) {
			int is = depth[i] < 1e16;
			mask += on[i] > 0;
			if (is != (on[i] > 0))
				bad += fabs(on[i]);
			else if (is) {
				double d = way[3 * i] * nrm[3 * i] + way[3 * i + 1] * nrm[3 * i + 1] + way[3 * i + 2] * nrm[3 * i + 2];
				bad += 0.3 * (1 - (d > 0 ? d : 0));
			}
		}
		sum += w[v] * bad;
		all += w[v] * mask;
	}
	return all > 0 ? sum / all : 1;
}

/* what a solid does to the whole picture: s one solid for each of V pictures, rgb its colour; is (0 nothing, 1
   the mesh), want (its colour, 3), nrm, weight, now (what each pixel is wrong by), depth (the nearest solid
   yet). Returns how much better it gets; put: it stays */
double better(int V, int N, const unsigned char *is, const float *want, const float *nrm, const float *weight, const double *w, const double *s, const double *rgb, float *now, double *depth, int put)
{
	double sum = 0;
	for (int v = 0; v < V; v++) {
		Ray r;
		double g = 0;
		aim(s + 16 * v, N, &r);
		for (int y = r.y0; y <= r.y1; y++)
			for (int x = r.x0; x <= r.x1; x++) {
				double t, m[3];
				int i = v * N * N + y * N + x;
				if (!hit(&r, x + 0.5, y + 0.5, &t, m) || t >= depth[i])
					continue;
				double c;
				if (!is[i])
					c = 0.9;
				else {
					double d = 0, k = m[0] * nrm[3 * i] + m[1] * nrm[3 * i + 1] + m[2] * nrm[3 * i + 2];
					for (int q = 0; q < 3; q++)
						d += (rgb[q] - want[3 * i + q]) * (rgb[q] - want[3 * i + q]);
					d = sqrt(d) / 130;
					c = (d > 1 ? 1 : d) * 0.8 + 0.15 * (1 - (k > 0 ? k : 0));
					c *= weight[i];
				}
				g += now[i] - c;
				if (put) {
					now[i] = (float)c;
					depth[i] = t;
				}
			}
		sum += g * w[v];
	}
	return sum;
}

/* what fills one side of a lump best. np points U (in a box of half size 1.16), F ways to lay a box round it:
   R (9 each: the columns are the box's own ways), lo and hi (3 each, along those ways). solid: the lump's inside,
   G x G x G cells of size `cell` from glo along the rows of ax. cuts: nc of (n, d), it lies where n . p <= d.
   masks: nm shapes that don't depend on proportions, a byte a point. out: for each way nm + 9 + 6 scores: those,
   the rods (3 ways x 0.94 1 1.06 thick), the leaned corner wedges (3 ways x up, down) */
void tries(int np, const double *U, int F, const double *R, const double *lo, const double *hi, const unsigned char *solid, int G, const double *ax, const double *glo, const double *cell, int nc, const double *cuts, int nm, const unsigned char *masks, double *out, int *mine)
{
	static unsigned char in[4096], other[4096];
	const int T = nm + 15;
	for (int f = 0; f < F; f++, R += 9, lo += 3, hi += 3, out += T) {
		double h[3], m[3], c[3], B[9], b[3];
		for (int i = 0; i < 3; i++) {
			h[i] = (hi[i] - lo[i]) / 2;
			if (h[i] < 1e-4) h[i] = 1e-4;
			m[i] = (hi[i] + lo[i]) / 2;
		}
		for (int i = 0; i < 3; i++)
			c[i] = R[3 * i] * m[0] + R[3 * i + 1] * m[1] + R[3 * i + 2] * m[2];
		/* (a point's cell, straight from its place in the box) */
		for (int i = 0; i < 3; i++) {
			const double *a = ax + 3 * i;
			b[i] = (a[0] * c[0] + a[1] * c[1] + a[2] * c[2] - glo[i]) / cell[i];
			for (int k = 0; k < 3; k++)
				B[3 * i + k] = (a[0] * R[k] + a[1] * R[3 + k] + a[2] * R[6 + k]) * h[k] / cell[i];
		}
		int n = 0;
		for (int p = 0; p < np; p++) {
			const double *u = U + 3 * p;
			double g[3];
			int ok = 1;
			for (int i = 0; i < 3 && ok; i++) {
				g[i] = b[i] + B[3 * i] * u[0] + B[3 * i + 1] * u[1] + B[3 * i + 2] * u[2];
				ok = g[i] >= 0 && g[i] < G;
			}
			ok = ok && solid[((int)g[0] * G + (int)g[1]) * G + (int)g[2]];
			int own = ok;
			if (ok && nc) {
				double w[3];
				for (int i = 0; i < 3; i++)
					w[i] = c[i] + R[3 * i] * h[0] * u[0] + R[3 * i + 1] * h[1] * u[1] + R[3 * i + 2] * h[2] * u[2];
				for (int k = 0; k < nc && own; k++)
					own = cuts[4 * k] * w[0] + cuts[4 * k + 1] * w[1] + cuts[4 * k + 2] * w[2] <= cuts[4 * k + 3];
			}
			in[p] = (unsigned char)own;
			other[p] = (unsigned char)(ok && !own);
			n += own;
		}
		mine[f] = n;
		for (int k = 0; k < T; k++)
			out[k] = 0;
		if (n < 6)
			continue;
		for (int k = 0; k < nm; k++) {
			const unsigned char *q = masks + k * np;
			int x = 0, a = 0;
			for (int p = 0; p < np; p++) {
				x += q[p] & in[p];
				a += q[p] & !other[p];
			}
			out[k] = (double)x / (a + n - x);
		}
		for (int a = 0; a < 3; a++) {
			int i1 = (a + 1) % 3, i2 = (a + 2) % 3;
			double lo_ = h[i1] < h[i2] ? h[i1] : h[i2], hi_ = h[i1] < h[i2] ? h[i2] : h[i1];
			if (lo_ < 0.62 * hi_)
				continue;
			double r0 = h[i1] * h[i2];
			for (int q = 0; q < 3; q++) {
				double k = q == 0 ? 0.94 : q == 1 ? 1.0 : 1.06, r2 = r0 * k * k;
				int x = 0, s = 0;
				for (int p = 0; p < np; p++) {
					const double *u = U + 3 * p;
					if (fabs(u[a]) > 1 || u[i1] * u[i1] * h[i1] * h[i1] + u[i2] * u[i2] * h[i2] * h[i2] > r2)
						continue;
					x += in[p];
					s += !other[p];
				}
				out[nm + 3 * a + q] = (double)x / (s + n - x);
			}
			if (h[a] < 1.1 * hi_)
				continue;
			for (int e = 0; e < 2; e++) {
				double sa = e ? -1 : 1;
				int end = 0, foot = 0;
				for (int p = 0; p < np; p++)
					if (in[p]) {
						double k = U[3 * p + a] * sa;
						end += k > 0.45;
						foot += k < -0.45;
					}
				if (foot < 4 || end > 0.42 * foot)
					continue;
				out[nm + 9 + 2 * a + e] = 1; /* (worth trying: fit_solids.py lays it) */
			}
		}
	}
}

/* one shape given by its middle, turn (columns) and half sizes: how well it fills that side (as in tries) */
double fills(int np, const double *U, const double *R, const double *lo, const double *hi, const unsigned char *solid, int G, const double *ax, const double *glo, const double *cell, int nc, const double *cuts, int shape, const double *c2, const double *R2, const double *h2)
{
	double h[3], m[3], c[3];
	int n = 0, x = 0, s = 0;
	for (int i = 0; i < 3; i++) {
		h[i] = (hi[i] - lo[i]) / 2;
		if (h[i] < 1e-4) h[i] = 1e-4;
		m[i] = (hi[i] + lo[i]) / 2;
	}
	for (int i = 0; i < 3; i++)
		c[i] = R[3 * i] * m[0] + R[3 * i + 1] * m[1] + R[3 * i + 2] * m[2];
	for (int p = 0; p < np; p++) {
		const double *u = U + 3 * p;
		double w[3], l[3];
		int ok = 1, g[3];
		for (int i = 0; i < 3; i++)
			w[i] = c[i] + R[3 * i] * h[0] * u[0] + R[3 * i + 1] * h[1] * u[1] + R[3 * i + 2] * h[2] * u[2];
		for (int i = 0; i < 3 && ok; i++) {
			double k = (ax[3 * i] * w[0] + ax[3 * i + 1] * w[1] + ax[3 * i + 2] * w[2] - glo[i]) / cell[i];
			ok = k >= 0 && k < G;
			g[i] = (int)k;
		}
		ok = ok && solid[(g[0] * G + g[1]) * G + g[2]];
		int own = ok;
		for (int k = 0; k < nc && own; k++)
			own = cuts[4 * k] * w[0] + cuts[4 * k + 1] * w[1] + cuts[4 * k + 2] * w[2] <= cuts[4 * k + 3];
		n += own;
		for (int i = 0; i < 3; i++)
			l[i] = (R2[i] * (w[0] - c2[0]) + R2[3 + i] * (w[1] - c2[1]) + R2[6 + i] * (w[2] - c2[2])) / h2[i];
		if (fabs(l[0]) > 1 || fabs(l[1]) > 1 || fabs(l[2]) > 1)
			continue;
		if (shape == 4 && (l[0] < l[1] || l[2] > -l[1]))
			continue;
		x += own;
		s += !(ok && !own);
	}
	return n > 0 ? (double)x / (s + n - x) : 0;
}
