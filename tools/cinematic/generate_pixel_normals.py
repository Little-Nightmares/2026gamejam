#!/usr/bin/env python3
"""Generate crisp Codixel-scale multi-frequency tangent-space normal maps for 《永昌刻痕》.

Godot 4 OpenGL tangent-space convention (verified against existing workshop_normal.png):
  R > 0.5 : normal tilts RIGHT (+X)
  R < 0.5 : normal tilts LEFT  (-X)
  G < 0.5 : normal tilts UP    (toward sky, -V in image coordinates)
  G > 0.5 : normal tilts DOWN  (toward ground, +V in image coordinates)
  B -> 1.0: normal faces OUT   (toward camera, +Z)
"""

from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]


def to_luma(rgba: np.ndarray) -> np.ndarray:
	return (0.299 * rgba[..., 0] + 0.587 * rgba[..., 1] + 0.114 * rgba[..., 2]) / 255.0


def box_blur(arr: np.ndarray, radius: int) -> np.ndarray:
	if radius <= 0:
		return arr.copy()
	out = arr.astype(np.float32)
	# Separable box blur (fast and exact for small pixel-art images)
	pad = np.pad(out, ((0, 0), (radius, radius)), mode="edge")
	cs = np.cumsum(np.pad(pad, ((0, 0), (1, 0)), mode="constant"), axis=1)
	k = 2 * radius + 1
	tmp = (cs[:, k:] - cs[:, :-k]) / float(k)
	pad2 = np.pad(tmp, ((radius, radius), (0, 0)), mode="edge")
	cs2 = np.cumsum(np.pad(pad2, ((1, 0), (0, 0)), mode="constant"), axis=0)
	return (cs2[k:, :] - cs2[:-k, :]) / float(k)


def sobel_grad(field: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
	p = np.pad(field.astype(np.float32), 1, mode="edge")
	gx = (
		-p[:-2, :-2] + p[:-2, 2:]
		- 2.0 * p[1:-1, :-2] + 2.0 * p[1:-1, 2:]
		- p[2:, :-2] + p[2:, 2:]
	) * 0.25
	gy = (
		-p[:-2, :-2] - 2.0 * p[:-2, 1:-1] - p[:-2, 2:]
		+ p[2:, :-2] + 2.0 * p[2:, 1:-1] + p[2:, 2:]
	) * 0.25
	return gx, gy


def alpha_distance_field(alpha_mask: np.ndarray, max_dist: float) -> np.ndarray:
	"""Approximate Euclidean distance inside opaque silhouette via iterative chamfer transform."""
	h, w = alpha_mask.shape
	dist = np.where(alpha_mask, max_dist, 0.0).astype(np.float32)
	# Forward pass
	for y in range(h):
		for x in range(w):
			if dist[y, x] == 0.0:
				continue
			best = dist[y, x]
			if x > 0:
				best = min(best, dist[y, x - 1] + 1.0)
			if y > 0:
				best = min(best, dist[y - 1, x] + 1.0)
				if x > 0:
					best = min(best, dist[y - 1, x - 1] + 1.414)
				if x + 1 < w:
					best = min(best, dist[y - 1, x + 1] + 1.414)
			dist[y, x] = best
	# Backward pass
	for y in range(h - 1, -1, -1):
		for x in range(w - 1, -1, -1):
			if dist[y, x] == 0.0:
				continue
			best = dist[y, x]
			if x + 1 < w:
				best = min(best, dist[y, x + 1] + 1.0)
			if y + 1 < h:
				best = min(best, dist[y + 1, x] + 1.0)
				if x > 0:
					best = min(best, dist[y + 1, x - 1] + 1.414)
				if x + 1 < w:
					best = min(best, dist[y + 1, x + 1] + 1.414)
			dist[y, x] = best
	return np.clip(dist / max(max_dist, 1.0), 0.0, 1.0)


def encode_normals(nx: np.ndarray, ny: np.ndarray, nz: np.ndarray, mask: np.ndarray) -> Image.Image:
	length = np.sqrt(nx * nx + ny * ny + nz * nz)
	length = np.maximum(length, 1e-5)
	nx = np.where(mask, nx / length, 0.0)
	ny = np.where(mask, ny / length, 0.0)
	nz = np.where(mask, nz / length, 1.0)
	rgb = np.stack([
		np.clip((nx * 0.5 + 0.5) * 255.0, 0, 255),
		np.clip((ny * 0.5 + 0.5) * 255.0, 0, 255),
		np.clip((nz * 0.5 + 0.5) * 255.0, 0, 255),
	], axis=-1).astype(np.uint8)
	return Image.fromarray(rgb, mode="RGB")


def bake_facade(rgba: np.ndarray, roof_ratio: float = 0.24, eave_px: float = 4.0) -> Image.Image:
	h, w, _ = rgba.shape
	mask = rgba[..., 3] > 120
	luma = to_luma(rgba)

	# 1) Multi-scale relief (mid-frequency architectural bevels + crisp pixel stone/timber detail)
	gx_fine, gy_fine = sobel_grad(luma)
	gx_mid, gy_mid = sobel_grad(box_blur(luma, 1))
	gx_broad, gy_broad = sobel_grad(box_blur(luma, 2))

	nx = -(gx_fine * 1.15 + gx_mid * 1.85 + gx_broad * 1.45)
	ny = -(gy_fine * 1.05 + gy_mid * 1.65 + gy_broad * 1.25)

	# 2) Macro roof pitch (+Y skyward -> ny < 0) and under-eave overhang (-Y downward -> ny > 0)
	roof_h = max(int(round(h * roof_ratio)), 4)
	for x in range(w):
		ys = np.where(mask[:, x])[0]
		if ys.size == 0:
			continue
		top_y = int(ys[0])
		# Roof pitch tilting upward toward midnight moonlight
		y_roof_end = min(h, top_y + roof_h)
		for y in range(top_y, y_roof_end):
			t = (y - top_y) / max(float(roof_h), 1.0)
			# Stronger upward tilt on upper slope, tapering gently toward eaves
			pitch = -0.62 * (1.0 - 0.45 * t)
			ny[y, x] += pitch
		# Under-eave overhang directly beneath roof edge catching warm lantern uplight
		y_eave_end = min(h, y_roof_end + int(round(eave_px)))
		for y in range(y_roof_end, y_eave_end):
			t = (y - y_roof_end) / max(eave_px, 1.0)
			ny[y, x] += 0.56 * (1.0 - t)
		# Lower stone plinth slight upward bevel
		plinth_start = max(y_eave_end, int(round(h * 0.84)))
		for y in range(plinth_start, h):
			t = (y - plinth_start) / max(float(h - plinth_start), 1.0)
			ny[y, x] -= 0.14 * (1.0 - t)

	# 3) Subtle silhouette wrap at outer vertical edges so building corners catch side light
	dist = alpha_distance_field(mask, max_dist=5.0)
	dgx, dgy = sobel_grad(box_blur(dist, 1))
	nx += -dgx * 0.95
	ny += -dgy * 0.55

	nz = np.full((h, w), 1.0, dtype=np.float32)
	return encode_normals(nx, ny, nz, mask)


def bake_prop(rgba: np.ndarray, mode: str = "dome") -> Image.Image:
	h, w, _ = rgba.shape
	mask = rgba[..., 3] > 120
	luma = to_luma(rgba)

	max_d = max(min(h, w) * 0.48, 3.0)
	dist = alpha_distance_field(mask, max_dist=max_d)

	if mode == "dome":
		# Spherical/cylindrical inflated dome (jars, crocks, sacks, rope, boat)
		profile = np.sqrt(np.clip(2.0 * dist - dist * dist, 0.0, 1.0))
		dgx, dgy = sobel_grad(box_blur(profile, 1))
		gx_l, gy_l = sobel_grad(luma)
		nx = -dgx * 3.4 - gx_l * 1.15
		ny = -dgy * 3.0 - gy_l * 1.05
	elif mode == "box":
		# Crisp chamfered bevel (crates, bench, wall)
		profile = np.clip(dist * 2.2, 0.0, 1.0)
		dgx, dgy = sobel_grad(profile)
		gx_l, gy_l = sobel_grad(luma)
		gx_m, gy_m = sobel_grad(box_blur(luma, 1))
		nx = -dgx * 2.4 - (gx_l * 1.05 + gx_m * 1.25)
		ny = -dgy * 2.4 - (gy_l * 1.05 + gy_m * 1.25)
	elif mode == "character":
		# Horizontal cylindrical body wrap + soft head/shoulder upward tilt
		nx = np.zeros((h, w), dtype=np.float32)
		ny = np.zeros((h, w), dtype=np.float32)
		for y in range(h):
			xs = np.where(mask[y, :])[0]
			if xs.size < 2:
				continue
			x0, x1 = float(xs[0]), float(xs[-1])
			span = max(x1 - x0, 1.0)
			mid = 0.5 * (x0 + x1)
			for x in xs:
				u = (float(x) - mid) / (0.5 * span)
				nx[y, x] = u * 0.72
		dist_c = alpha_distance_field(mask, max_dist=4.0)
		_, dgy = sobel_grad(box_blur(dist_c, 1))
		gx_l, gy_l = sobel_grad(luma)
		nx += -gx_l * 0.95
		ny += -dgy * 1.35 - gy_l * 0.85
	else:
		gx_l, gy_l = sobel_grad(luma)
		nx = -gx_l * 1.6
		ny = -gy_l * 1.6

	nz = np.full((h, w), 1.0, dtype=np.float32)
	return encode_normals(nx, ny, nz, mask)


def main() -> None:
	jobs = [
		("art/environment/riverbank_rebuild/street/connected_shops_186.png", "facade", {"roof_ratio": 0.22, "eave_px": 4.0}),
		("art/environment/riverbank_rebuild/street/canal_shops_codixel_style.png", "facade", {"roof_ratio": 0.25, "eave_px": 4.0}),
		("art/environment/riverbank_rebuild/opening/workshop.png", "facade", {"roof_ratio": 0.28, "eave_px": 4.0}),
		("art/environment/riverbank_rebuild/opening/watergate.png", "facade", {"roof_ratio": 0.30, "eave_px": 4.0}),
		("art/environment/riverbank_rebuild/opening/watergate_facade.png", "facade", {"roof_ratio": 0.30, "eave_px": 4.0}),
		("art/environment/riverbank_rebuild/opening/watergate_leaf.png", "box", {}),
		("art/environment/riverbank_rebuild/opening/passage.png", "facade", {"roof_ratio": 0.24, "eave_px": 3.5}),
		("art/environment/riverbank_rebuild/opening/jars.png", "dome", {}),
		("art/environment/riverbank_rebuild/opening/crocks.png", "dome", {}),
		("art/environment/riverbank_rebuild/opening/sacks.png", "dome", {}),
		("art/environment/riverbank_rebuild/opening/rope.png", "dome", {}),
		("art/environment/riverbank_rebuild/opening/boat.png", "dome", {}),
		("art/environment/riverbank_rebuild/opening/crates.png", "box", {}),
		("art/environment/riverbank_rebuild/opening/bench.png", "box", {}),
		("art/environment/riverbank_rebuild/opening/wall.png", "box", {}),
		("art/environment/riverbank_rebuild/opening/family.png", "character", {}),
	]
	for rel_path, mode, kwargs in jobs:
		src = ROOT / rel_path
		dst = src.with_name(src.stem + "_normal.png")
		rgba = np.array(Image.open(src).convert("RGBA"))
		if mode == "facade":
			out = bake_facade(rgba, **kwargs)
		else:
			out = bake_prop(rgba, mode=mode)
		out.save(dst)
		print(f"BAKED {dst.relative_to(ROOT)} ({out.size[0]}x{out.size[1]}, mode={mode})")


if __name__ == "__main__":
	main()
