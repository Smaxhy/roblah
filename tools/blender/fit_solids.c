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
