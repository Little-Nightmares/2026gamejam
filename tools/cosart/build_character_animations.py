#!/usr/bin/env python3
"""
Plan A — Full-body articulated 2.5D pixel-art character animation & OpenGL normal-map builder.
Replaces the frozen-torso/gray-stick traveler_proxy_motion.png and bottom-sheared city_motion atlases
with biomechanically grounded Contact->Down->Passing->Up cycles + paired OpenGL tangent-space normals.
"""
import glob
import math
import os
import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TRAVELER_PATH = os.path.join(ROOT, "art", "characters", "traveler_proxy_motion.png")
TRAVELER_NORM_PATH = os.path.join(ROOT, "art", "characters", "traveler_proxy_motion_normal.png")
CITIZENS_DIR = os.path.join(ROOT, "art", "cosart", "chr_npc_citizens")
CITY_MOTION_DIR = os.path.join(ROOT, "art", "city_motion")


def rotate_nearest(img: Image.Image, angle_deg: float, pivot: tuple[float, float]) -> tuple[Image.Image, tuple[int, int]]:
    """Rotate an RGBA sprite around pivot using nearest-neighbor (crisp pixel art)."""
    if abs(angle_deg) < 0.25:
        return img.copy(), (0, 0)
    w, h = img.size
    pad = max(w, h)
    canvas = Image.new("RGBA", (w + pad * 2, h + pad * 2), (0, 0, 0, 0))
    canvas.paste(img, (pad, pad))
    cx, cy = pivot[0] + pad, pivot[1] + pad
    rot = canvas.rotate(-angle_deg, resample=Image.Resampling.NEAREST, center=(cx, cy))
    return rot, (-pad, -pad)


def darken_rgba(img: Image.Image, factor: float) -> Image.Image:
    arr = np.array(img, dtype=np.float32)
    arr[..., :3] = np.clip(arr[..., :3] * factor, 0, 255)
    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def paste_alpha(dst: Image.Image, src: Image.Image, pos: tuple[int, int]) -> None:
    dst.alpha_composite(src, dest=pos)


def make_normal_map(rgba: Image.Image, cell_w: int, cell_h: int) -> Image.Image:
    """Generate OpenGL tangent-space normal map (G < 0.5 = UP for Godot QuadMesh/Sprite3D) per cell."""
    arr = np.array(rgba, dtype=np.float32) / 255.0
    H, W, _ = arr.shape
    out = np.zeros((H, W, 4), dtype=np.uint8)
    out[..., 0] = 128
    out[..., 1] = 128
    out[..., 2] = 255
    out[..., 3] = 0

    for y0 in range(0, H, cell_h):
        for x0 in range(0, W, cell_w):
            cell = arr[y0 : y0 + cell_h, x0 : x0 + cell_w]
            a = cell[..., 3]
            mask = a > 0.45
            if not np.any(mask):
                continue
            luma = 0.299 * cell[..., 0] + 0.587 * cell[..., 1] + 0.114 * cell[..., 2]

            # Horizontal cylindrical silhouette inflation from per-row opaque span
            nx_cyl = np.zeros_like(a)
            ny_cyl = np.zeros_like(a)
            ys = np.where(mask.any(axis=1))[0]
            y_min, y_max = ys[0], ys[-1]
            span_y = max(1.0, float(y_max - y_min))
            for r in ys:
                xs = np.where(mask[r])[0]
                xc = 0.5 * (xs[0] + xs[-1])
                half = max(2.5, 0.5 * (xs[-1] - xs[0]))
                nx_cyl[r, xs] = np.clip((xs - xc) / half, -1.0, 1.0) * 0.58
                # Top of head/shoulders faces slightly up (ny < 0 in UV-down space -> G < 0.5)
                ny_cyl[r, xs] = ((r - y_min) / span_y - 0.42) * 0.32

            # Crisp Sobel fold detail
            pad_l = np.pad(luma, 1, mode="edge")
            gx = (
                -pad_l[:-2, :-2] + pad_l[:-2, 2:]
                - 2.0 * pad_l[1:-1, :-2] + 2.0 * pad_l[1:-1, 2:]
                - pad_l[2:, :-2] + pad_l[2:, 2:]
            )
            gy = (
                -pad_l[:-2, :-2] - 2.0 * pad_l[:-2, 1:-1] - pad_l[:-2, 2:]
                + pad_l[2:, :-2] + 2.0 * pad_l[2:, 1:-1] + pad_l[2:, 2:]
            )

            nx = nx_cyl - gx * 0.55
            ny = ny_cyl + gy * 0.55  # Godot QuadMesh UV.y down -> upward slope has negative ny (G < 0.5)
            nz = np.ones_like(nx) * 1.15
            length = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
            nx /= length
            ny /= length
            nz /= length

            cell_out = np.zeros((cell_h, cell_w, 4), dtype=np.uint8)
            cell_out[..., 0] = np.clip((nx * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
            cell_out[..., 1] = np.clip((ny * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
            cell_out[..., 2] = np.clip((nz * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
            cell_out[..., 3] = (mask * 255).astype(np.uint8)
            out[y0 : y0 + cell_h, x0 : x0 + cell_w] = cell_out

    return Image.fromarray(out, "RGBA")


def draw_pixel_limb(
    canvas: Image.Image,
    p0: tuple[float, float],
    p1: tuple[float, float],
    w0: float,
    w1: float,
    col_main: tuple[int, int, int, int],
    col_hi: tuple[int, int, int, int],
    col_dark: tuple[int, int, int, int],
    outline: tuple[int, int, int, int] = (24, 20, 18, 255),
) -> None:
    """Draw a shaded 2-tone pixel-art limb segment with crisp dark outline."""
    x0, y0 = p0
    x1, y1 = p1
    dx, dy = x1 - x0, y1 - y0
    dist = max(1.0, math.hypot(dx, dy))
    nx, ny = -dy / dist, dx / dist
    steps = int(math.ceil(dist * 1.5)) + 1
    draw = ImageDraw.Draw(canvas)
    pts = []
    for i in range(steps + 1):
        t = i / float(steps)
        cx = x0 + dx * t
        cy = y0 + dy * t
        rad = (w0 * (1.0 - t) + w1 * t) * 0.5
        pts.append((cx, cy, rad))

    # Outline pass
    for cx, cy, rad in pts:
        r = rad + 1.0
        draw.ellipse((round(cx - r), round(cy - r), round(cx + r), round(cy + r)), fill=outline)
    # Main fill pass
    for cx, cy, rad in pts:
        draw.ellipse((round(cx - rad), round(cy - rad), round(cx + rad), round(cy + rad)), fill=col_main)
    # Directional front highlight + rear shade
    for cx, cy, rad in pts:
        if rad >= 1.5:
            hx, hy = cx + nx * (rad * 0.35), cy + ny * (rad * 0.35)
            sx, sy = cx - nx * (rad * 0.35), cy - ny * (rad * 0.35)
            draw.point((round(hx), round(hy)), fill=col_hi)
            draw.point((round(sx), round(sy)), fill=col_dark)


def draw_pixel_boot(
    canvas: Image.Image,
    ankle: tuple[float, float],
    angle_deg: float,
    is_back: bool,
    col_boot: tuple[int, int, int, int],
    col_hi: tuple[int, int, int, int],
    outline: tuple[int, int, int, int] = (22, 18, 16, 255),
) -> None:
    """Draw an articulated pixel-art leather boot with heel & toe."""
    rad = math.radians(angle_deg)
    ca, sa = math.cos(rad), math.sin(rad)
    ax, ay = ankle
    heel = (ax - ca * 2.5 - sa * 3.0, ay - sa * 2.5 + ca * 3.0)
    toe = (ax + ca * 7.5 - sa * 2.5, ay + sa * 7.5 + ca * 2.5)
    c_main = tuple(int(c * (0.76 if is_back else 1.0)) for c in col_boot[:3]) + (255,)
    c_hi = tuple(int(c * (0.76 if is_back else 1.0)) for c in col_hi[:3]) + (255,)
    draw_pixel_limb(canvas, heel, toe, 5.2, 3.8, c_main, c_hi, outline, outline)


def build_traveler() -> None:
    """Rebuild traveler_proxy_motion.png (1280x960) with true full-body articulated animation."""
    src_sheet = Image.open(TRAVELER_PATH).convert("RGBA")
    idle0 = src_sheet.crop((0, 0, 160, 192))

    # Sample authentic palette directly from idle0 (trousers, coat, boots, ochre scarf)
    arr = np.array(idle0)
    # Extract clean upper body from head down to coat hem (y=28..118), removing legs below y=118
    upper = Image.new("RGBA", (160, 192), (0, 0, 0, 0))
    upper.paste(idle0.crop((0, 0, 160, 118)), (0, 0))

    # Extract head+scarf (y=28..72) for subtle counter-bob & breathing
    head_block = Image.new("RGBA", (160, 192), (0, 0, 0, 0))
    head_block.paste(idle0.crop((0, 0, 160, 68)), (0, 0))
    torso_block = Image.new("RGBA", (160, 192), (0, 0, 0, 0))
    torso_block.paste(idle0.crop((0, 68, 160, 118)), (0, 68))

    # Palette matched directly to traveler's dark-umber trousers, leather boots, charcoal-teal coat & ochre scarf
    TROUSER_MAIN = (68, 52, 46, 255)
    TROUSER_HI = (94, 74, 65, 255)
    TROUSER_DARK = (46, 35, 31, 255)
    BOOT_MAIN = (54, 40, 34, 255)
    BOOT_HI = (86, 65, 54, 255)
    COAT_MAIN = (68, 72, 66, 255)
    COAT_HI = (98, 102, 92, 255)
    COAT_DARK = (44, 48, 44, 255)
    SCARF_MAIN = (176, 128, 66, 255)
    SCARF_HI = (212, 166, 98, 255)
    SCARF_DARK = (122, 84, 42, 255)
    SKIN = (214, 174, 144, 255)

    hip_x, hip_y = 79.0, 113.0
    sh_x, sh_y = 79.0, 74.0
    thigh_len = 26.0
    shin_len = 25.0
    uarm_len = 16.0
    farm_len = 14.0

    def render_pose(
        hip_bob: float,
        torso_lean: float,
        l_hip_deg: float,
        l_knee_deg: float,
        r_hip_deg: float,
        r_knee_deg: float,
        f_arm_deg: float,
        b_arm_deg: float,
        scarf_wave: float,
        coat_flare: float,
        x_scale: float = 1.0,
    ) -> Image.Image:
        cell = Image.new("RGBA", (160, 192), (0, 0, 0, 0))
        hx = hip_x
        hy = hip_y + hip_bob

        def leg_joints(h_deg: float, k_deg: float):
            hr = math.radians(h_deg)
            kx = hx + math.sin(hr) * thigh_len
            ky = hy + math.cos(hr) * thigh_len
            sr = math.radians(h_deg - k_deg)
            ax = kx + math.sin(sr) * shin_len
            ay = ky + math.cos(sr) * shin_len
            foot_ang = max(-22.0, min(28.0, (h_deg - k_deg) * 0.45))
            return (kx, ky), (ax, ay), foot_ang

        # Compute both legs and ground-clamp lowest boot to y=166 so feet never float!
        lk, la, lf = leg_joints(l_hip_deg, l_knee_deg)
        rk, ra, rf = leg_joints(r_hip_deg, r_knee_deg)
        lowest_y = max(la[1], ra[1]) + 3.0
        ground_shift = 166.0 - lowest_y
        hy += ground_shift
        lk = (lk[0], lk[1] + ground_shift)
        la = (la[0], la[1] + ground_shift)
        rk = (rk[0], rk[1] + ground_shift)
        ra = (ra[0], ra[1] + ground_shift)

        # Shoulder position shifted by torso lean
        lr = math.radians(torso_lean)
        sx = hx + math.sin(lr) * (hip_y - sh_y)
        sy = hy - math.cos(lr) * (hip_y - sh_y)

        # 1. Back Arm (darkened slightly for depth)
        bar = math.radians(b_arm_deg)
        be = (sx + math.sin(bar) * uarm_len, sy + math.cos(bar) * uarm_len)
        bf_r = math.radians(b_arm_deg + 24.0)
        bh = (be[0] + math.sin(bf_r) * farm_len, be[1] + math.cos(bf_r) * farm_len)
        b_coat = tuple(int(c * 0.72) for c in COAT_MAIN[:3]) + (255,)
        b_hi = tuple(int(c * 0.72) for c in COAT_HI[:3]) + (255,)
        draw_pixel_limb(cell, (sx - 2, sy), be, 6.0, 5.2, b_coat, b_hi, COAT_DARK)
        draw_pixel_limb(cell, be, bh, 5.0, 4.2, b_coat, b_hi, COAT_DARK)

        # 2. Flowing Scarf Tail behind neck
        sc0 = (sx - 4, sy - 6)
        sc1 = (sc0[0] - 8 - abs(torso_lean) * 0.7, sc0[1] + 5 + scarf_wave)
        sc2 = (sc1[0] - 7 - abs(torso_lean) * 0.6, sc1[1] + 5 - scarf_wave * 0.8)
        draw_pixel_limb(cell, sc0, sc1, 5.5, 4.5, SCARF_MAIN, SCARF_HI, SCARF_DARK)
        draw_pixel_limb(cell, sc1, sc2, 4.5, 3.0, SCARF_MAIN, SCARF_HI, SCARF_DARK)

        # 3. Back Leg (left leg = rear)
        bt_m = tuple(int(c * 0.75) for c in TROUSER_MAIN[:3]) + (255,)
        bt_h = tuple(int(c * 0.75) for c in TROUSER_HI[:3]) + (255,)
        draw_pixel_limb(cell, (hx - 1, hy), lk, 7.6, 6.2, bt_m, bt_h, TROUSER_DARK)
        draw_pixel_limb(cell, lk, la, 6.0, 4.8, bt_m, bt_h, TROUSER_DARK)
        draw_pixel_boot(cell, la, lf, True, BOOT_MAIN, BOOT_HI)

        # 4. Front Leg (right leg = foreground)
        draw_pixel_limb(cell, (hx + 1, hy), rk, 8.0, 6.4, TROUSER_MAIN, TROUSER_HI, TROUSER_DARK)
        draw_pixel_limb(cell, rk, ra, 6.2, 5.0, TROUSER_MAIN, TROUSER_HI, TROUSER_DARK)
        draw_pixel_boot(cell, ra, rf, False, BOOT_MAIN, BOOT_HI)

        # 5. Coat Hem flare (bridges upper coat seamlessly over moving hips)
        hem_back = (hx - 9 - coat_flare * 0.8, hy + 8)
        hem_front = (hx + 7 + coat_flare * 0.4, hy + 7)
        draw_pixel_limb(cell, (hx - 4, hy - 5), hem_back, 6.8, 5.5, COAT_MAIN, COAT_HI, COAT_DARK)
        draw_pixel_limb(cell, (hx + 2, hy - 5), hem_front, 6.2, 4.8, COAT_MAIN, COAT_HI, COAT_DARK)

        # 6. Articulated Original Upper Body (rotated cleanly by torso_lean + vertical bob)
        dy_body = round(hy - hip_y)
        rot_upper, (ox, oy) = rotate_nearest(upper, torso_lean, (hip_x, hip_y))
        paste_alpha(cell, rot_upper, (ox, oy + dy_body))

        # 7. Front Arm (swings opposite front leg, holding lantern position cleanly)
        far = math.radians(f_arm_deg)
        fe = (sx + 1 + math.sin(far) * uarm_len, sy + 1 + math.cos(far) * uarm_len)
        ff_r = math.radians(f_arm_deg + 28.0)
        fh = (fe[0] + math.sin(ff_r) * farm_len, fe[1] + math.cos(ff_r) * farm_len)
        draw_pixel_limb(cell, (sx + 1, sy + 1), fe, 6.2, 5.4, COAT_MAIN, COAT_HI, COAT_DARK)
        draw_pixel_limb(cell, fe, fh, 5.2, 4.4, COAT_MAIN, COAT_HI, COAT_DARK)
        d = ImageDraw.Draw(cell)
        d.ellipse((round(fh[0] - 2), round(fh[1] - 2), round(fh[0] + 2), round(fh[1] + 2)), fill=SKIN)

        # Optional horizontal scale for 3D turn pivot (still has full articulated legs!)
        if abs(x_scale - 1.0) > 0.02:
            nw = max(12, int(round(160 * abs(x_scale))))
            squished = cell.resize((nw, 192), resample=Image.Resampling.NEAREST)
            if x_scale < 0:
                squished = squished.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            out_c = Image.new("RGBA", (160, 192), (0, 0, 0, 0))
            out_c.paste(squished, ((160 - nw) // 2, 0))
            return out_c
        return cell

    out_sheet = Image.new("RGBA", (1280, 960), (0, 0, 0, 0))

    # Row 0: IDLE (4 breathing frames — preserves crisp original idle0 with subtle chest/scarf life!)
    for i in range(4):
        f = idle0.copy()
        dy = -1 if i in (2, 3) else 0
        if dy != 0:
            # Lift upper body 1px for gentle breathing while keeping boots planted
            base = Image.new("RGBA", (160, 192), (0, 0, 0, 0))
            base.paste(idle0.crop((0, 114, 160, 192)), (0, 114))
            base.alpha_composite(idle0.crop((0, 0, 160, 116)), dest=(0, dy))
            f = base
        # Tiny breeze on scarf tail
        draw_pixel_limb(
            f,
            (72, 68 + dy),
            (65 - (1 if i in (1, 2) else 0), 75 + dy + (1 if i == 2 else 0)),
            4.5,
            3.0,
            SCARF_MAIN,
            SCARF_HI,
            SCARF_DARK,
        )
        out_sheet.paste(f, (i * 160, 0))

    # Row 1: WALK (8 biomechanical frames: Contact, Down, Passing, Up x R/L)
    walk_keys = [
        # bob, lean, l_hip, l_knee, r_hip, r_knee, f_arm, b_arm, scarf, flare
        (0.5, 2.5, -24, 12, 26, 6, -18, 22, 0.5, 3.0),   # 0: R Contact
        (2.0, 3.0, -14, 24, 14, 14, -10, 14, 1.5, 2.2),  # 1: Down / Recoil
        (-1.5, 2.0, 4, 34, -4, 4, 4, -4, 0.0, 1.5),      # 2: Passing (Peak)
        (-0.5, 3.0, 22, 18, -20, 16, 16, -16, -1.2, 2.8),# 3: Up / Push-off
        (0.5, 2.5, 26, 6, -24, 12, 22, -18, -0.5, 3.0),  # 4: L Contact
        (2.0, 3.0, 14, 14, -14, 24, 14, -10, -1.5, 2.2), # 5: Down / Recoil
        (-1.5, 2.0, -4, 4, 4, 34, -4, 4, 0.0, 1.5),      # 6: Passing (Peak)
        (-0.5, 3.0, -20, 16, 22, 18, -16, 16, 1.2, 2.8), # 7: Up / Push-off
    ]
    for i, k in enumerate(walk_keys):
        out_sheet.paste(render_pose(*k), (i * 160, 192))

    # Row 2: SPRINT (8 energetic frames: forward lean 8 deg, high knee drive, streaming scarf!)
    sprint_keys = [
        (1.0, 8.0, -38, 24, 40, 14, -36, 40, 2.0, 6.0),
        (3.0, 9.0, -22, 48, 20, 26, -20, 26, 3.0, 5.0),
        (-2.5, 7.5, 10, 62, -10, 12, 8, -10, 0.5, 4.0),
        (-1.5, 8.5, 34, 32, -34, 36, 30, -32, -2.0, 5.8),
        (1.0, 8.0, 40, 14, -38, 24, 40, -36, -1.5, 6.0),
        (3.0, 9.0, 20, 26, -22, 48, 26, -20, -3.0, 5.0),
        (-2.5, 7.5, -10, 12, 10, 62, -10, 8, -0.5, 4.0),
        (-1.5, 8.5, -34, 36, 34, 32, -32, 30, 2.0, 5.8),
    ]
    for i, k in enumerate(sprint_keys):
        out_sheet.paste(render_pose(*k), (i * 160, 384))

    # Row 3: TURN (6 frames: staggered pivot step + torso twist)
    turn_keys = [
        (0.5, 1.5, -12, 10, 14, 8, -10, 12, 1.0, 2.5, 0.90),
        (1.0, 0.5, -6, 16, 10, 12, -4, 6, 2.0, 3.2, 0.72),
        (0.5, 0.0, 4, 18, -4, 14, 2, -2, 2.5, 3.8, 0.52),
        (0.5, 0.0, -4, 14, 4, 18, -2, 2, 2.0, 3.8, -0.52),
        (1.0, 0.5, 10, 12, -6, 16, 4, -6, 1.0, 3.0, -0.76),
        (0.5, 1.5, 14, 8, -12, 10, 10, -12, 0.5, 2.0, -0.94),
    ]
    for i, k in enumerate(turn_keys):
        out_sheet.paste(render_pose(*k), (i * 160, 576))

    # Row 4: SPRINT_BRAKE (6 frames: dramatic lean-back plant + coat whip!)
    brake_keys = [
        (2.5, -8.5, -24, 34, 38, 12, -28, 32, -3.5, 6.5),
        (3.0, -7.5, -20, 36, 34, 14, -22, 26, -3.0, 5.8),
        (2.0, -6.0, -14, 28, 26, 12, -16, 18, -2.0, 4.5),
        (1.5, -4.0, -10, 20, 18, 10, -10, 12, -1.0, 3.2),
        (0.5, -2.0, -6, 12, 10, 6, -5, 6, -0.5, 2.0),
        (0.0, 0.0, -2, 4, 4, 2, 0, 0, 0.0, 1.0),
    ]
    for i, k in enumerate(brake_keys):
        out_sheet.paste(render_pose(*k), (i * 160, 768))

    out_sheet.save(TRAVELER_PATH)
    norm_sheet = make_normal_map(out_sheet, 160, 192)
    norm_sheet.save(TRAVELER_NORM_PATH)
    print(f"TRAVELER_REBUILT albedo={TRAVELER_PATH} normal={TRAVELER_NORM_PATH} size={out_sheet.size}")


def build_npc_atlases(prefix="") -> None:
    """Rebuild all 31 NPC city_motion atlases (704x576, 4x3) with articulated gait + paired OpenGL normals."""
    targets = sorted(glob.glob(os.path.join(CITY_MOTION_DIR, "*.png")))
    targets = [p for p in targets if not p.endswith("_normal.png")]
    rebuilt = 0
    for dst_path in targets:
        fname = os.path.basename(dst_path)
        if not fname.startswith(prefix):
            continue
        src_path = os.path.join(CITIZENS_DIR, fname)
        if not os.path.exists(src_path):
            # Fallback: try idle counterpart
            idle_path = os.path.join(CITIZENS_DIR, fname.replace("_move", "_idle"))
            if os.path.exists(idle_path):
                src_path = idle_path
            else:
                continue

        raw = Image.open(src_path).convert("RGBA")
        bbox = raw.getbbox()
        if not bbox:
            continue

        # Normalize sprite into 176x192 cell with feet grounded at y=168 (matching city_life.gd sole=0.375)
        cropped = raw.crop(bbox)
        cw, ch = cropped.size
        target_h = 144
        scale = target_h / max(1, ch)
        nw = max(1, int(round(cw * scale)))
        nh = max(1, int(round(ch * scale)))
        sprite = cropped.resize((nw, nh), resample=Image.Resampling.NEAREST)

        cell_w, cell_h = 176, 192
        foot_y = 168
        base = Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
        bx = (cell_w - nw) // 2
        by = foot_y - nh
        base.paste(sprite, (bx, by))

        # Split at hip (~68% down the sprite height) and separate left/right halves cleanly (strictly 2 legs, never 4!)
        is_porter = fname.startswith("ancient_river_porter_")
        # Keep both baskets and their ropes on the upper-body layer.
        hip_y = by + int(nh * (0.73 if is_porter else 0.68))
        upper_img = Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
        upper_img.paste(base.crop((0, 0, cell_w, hip_y + 2)), (0, 0))
        lower_full = base.crop((0, hip_y, cell_w, foot_y))
        lb = lower_full.getbbox()
        mid_x = ((lb[0] + lb[2]) // 2) if lb else (cell_w // 2)
        left_leg = Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
        left_leg.paste(darken_rgba(lower_full.crop((0, 0, mid_x + 1, foot_y - hip_y)), 0.80), (0, hip_y))
        right_leg = Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
        right_leg.paste(lower_full.crop((mid_x - 1, 0, cell_w, foot_y - hip_y)), (mid_x - 1, hip_y))

        atlas = Image.new("RGBA", (cell_w * 4, cell_h * 3), (0, 0, 0, 0))
        is_wheelchair = ("wheelchair" in fname) or ("delegate" in fname)

        for f in range(12):
            phase = (f / 12.0) * math.tau
            cell = Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
            if is_wheelchair:
                bob = int(round(math.sin(phase * 2.0) * 1.0))
                paste_alpha(cell, base, (0, bob))
            else:
                bob = int(round(-abs(math.cos(phase)) * (1.25 if is_porter else 2.5) + 1.2))
                lean = math.sin(phase) * (0.9 if is_porter else 2.2)
                f_swing = math.sin(phase) * (11.0 if is_porter else 14.0)
                b_swing = -f_swing
                f_lift = max(0.0, -math.cos(phase)) * 3.0
                b_lift = max(0.0, math.cos(phase)) * 3.0

                bl_rot, (ox, oy) = rotate_nearest(left_leg, b_swing, (mid_x, hip_y))
                paste_alpha(cell, bl_rot, (ox + int(round(-math.sin(phase) * 2.0)), oy + int(round(bob - b_lift))))

                fl_rot, (ox2, oy2) = rotate_nearest(right_leg, f_swing, (mid_x, hip_y))
                paste_alpha(cell, fl_rot, (ox2 + int(round(math.sin(phase) * 2.0)), oy2 + int(round(bob - f_lift))))

                up_rot, (ox3, oy3) = rotate_nearest(upper_img, lean, (mid_x, hip_y))
                paste_alpha(cell, up_rot, (ox3, oy3 + bob))

                cb = cell.getbbox()
                if cb and cb[3] != foot_y:
                    shift_y = foot_y - cb[3]
                    grounded = Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
                    grounded.paste(cell, (0, shift_y))
                    cell = grounded

            col = f % 4
            row = f // 4
            atlas.paste(cell, (col * cell_w, row * cell_h))

        atlas.save(dst_path)
        norm_path = os.path.splitext(dst_path)[0] + "_normal.png"
        make_normal_map(atlas, cell_w, cell_h).save(norm_path)
        rebuilt += 1

    print(f"CITY_MOTION_REBUILT count={rebuilt} (with paired _normal.png)")


if __name__ == "__main__":
    import sys
    if "--porter-only" in sys.argv:
        build_npc_atlases("ancient_river_porter_")
    else:
        build_traveler()
        build_npc_atlases()
