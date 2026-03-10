#!/usr/bin/env python3
"""Generate Reclaim app icon - a modern shield with lock motif."""

import math
import os
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont, ImageFilter

def draw_icon(size: int) -> Image.Image:
    """Draw the Reclaim icon at the given pixel size."""
    scale = size / 1024.0
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    cx, cy = size / 2, size / 2

    # --- Background: rounded square (macOS style) ---
    margin = int(40 * scale)
    r = int(180 * scale)  # corner radius
    bg_rect = [margin, margin, size - margin, size - margin]

    # Gradient-like background: dark charcoal base
    base_color = (30, 30, 35)
    draw.rounded_rectangle(bg_rect, radius=r, fill=base_color)

    # Subtle inner glow ring
    inner_margin = int(60 * scale)
    inner_r = int(165 * scale)
    inner_rect = [inner_margin, inner_margin, size - inner_margin, size - inner_margin]
    draw.rounded_rectangle(inner_rect, radius=inner_r, fill=(38, 38, 44), outline=(50, 50, 58), width=int(2 * scale))

    # --- Shield shape ---
    shield_w = int(420 * scale)
    shield_h = int(500 * scale)
    shield_cx = cx
    shield_top = cy - int(250 * scale)

    # Shield path points (simplified)
    def shield_polygon():
        pts = []
        # Top left curve to center
        top_y = shield_top
        bot_y = shield_top + shield_h
        mid_y = shield_top + shield_h * 0.65
        left_x = shield_cx - shield_w / 2
        right_x = shield_cx + shield_w / 2

        # Top edge with slight curve
        steps = 30
        for i in range(steps + 1):
            t = i / steps
            x = left_x + t * (right_x - left_x)
            # Slight upward curve at top
            curve = -math.sin(t * math.pi) * 15 * scale
            pts.append((x, top_y + curve))

        # Right side going down
        for i in range(1, steps + 1):
            t = i / steps
            y = top_y + t * (mid_y - top_y)
            # Slight inward curve
            shrink = (t ** 1.5) * 40 * scale
            pts.append((right_x - shrink, y))

        # Bottom point
        for i in range(1, steps + 1):
            t = i / steps
            y = mid_y + t * (bot_y - mid_y)
            start_x = right_x - 40 * scale
            pts.append((start_x + (shield_cx - start_x) * t, y))

        # Left side going back up
        for i in range(1, steps + 1):
            t = i / steps
            y = bot_y - t * (bot_y - mid_y)
            end_x = left_x + 40 * scale
            pts.append((shield_cx + (end_x - shield_cx) * t, y))

        for i in range(1, steps):
            t = i / steps
            y = mid_y - t * (mid_y - top_y)
            shrink = ((1 - t) ** 1.5) * 40 * scale
            pts.append((left_x + shrink, y))

        return pts

    shield_pts = shield_polygon()

    # Shield fill: warm orange gradient effect (solid for simplicity, with highlight)
    orange_primary = (255, 149, 0)  # macOS orange
    orange_dark = (220, 120, 0)
    draw.polygon(shield_pts, fill=orange_primary)

    # Shield inner highlight (smaller shield)
    highlight_pts = []
    for (px, py) in shield_pts:
        dx = px - shield_cx
        dy = py - (shield_top + shield_h * 0.4)
        highlight_pts.append((shield_cx + dx * 0.92, shield_top + shield_h * 0.4 + dy * 0.92))

    # Subtle lighter overlay on top half
    overlay = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    overlay_draw = ImageDraw.Draw(overlay)
    overlay_draw.polygon(highlight_pts, fill=(255, 180, 50, 40))
    img = Image.alpha_composite(img, overlay)
    draw = ImageDraw.Draw(img)

    # --- Lock icon in center of shield ---
    lock_cx = shield_cx
    lock_cy = shield_top + shield_h * 0.45

    # Lock body (rounded rect)
    lock_w = int(140 * scale)
    lock_h = int(110 * scale)
    lock_top = lock_cy - int(10 * scale)
    lock_r = int(18 * scale)
    lock_rect = [
        lock_cx - lock_w / 2, lock_top,
        lock_cx + lock_w / 2, lock_top + lock_h
    ]
    draw.rounded_rectangle(lock_rect, radius=lock_r, fill=(20, 20, 25))

    # Lock shackle (arc)
    shackle_w = int(90 * scale)
    shackle_h = int(80 * scale)
    shackle_thickness = int(18 * scale)
    shackle_top = lock_top - shackle_h + int(10 * scale)

    # Draw shackle as thick arc
    arc_bbox = [
        lock_cx - shackle_w / 2, shackle_top,
        lock_cx + shackle_w / 2, shackle_top + shackle_h * 2
    ]
    draw.arc(arc_bbox, 180, 360, fill=(20, 20, 25), width=shackle_thickness)

    # Keyhole
    keyhole_r = int(14 * scale)
    keyhole_cx = lock_cx
    keyhole_cy = lock_top + lock_h * 0.38
    draw.ellipse(
        [keyhole_cx - keyhole_r, keyhole_cy - keyhole_r,
         keyhole_cx + keyhole_r, keyhole_cy + keyhole_r],
        fill=orange_primary
    )
    # Keyhole slot
    slot_w = int(8 * scale)
    slot_h = int(22 * scale)
    draw.rectangle(
        [keyhole_cx - slot_w / 2, keyhole_cy + keyhole_r * 0.3,
         keyhole_cx + slot_w / 2, keyhole_cy + keyhole_r * 0.3 + slot_h],
        fill=orange_primary
    )

    # --- "RECLAIM" text at bottom of shield ---
    text_y = shield_top + shield_h * 0.72
    font_size = int(52 * scale)
    try:
        font = ImageFont.truetype("/System/Library/Fonts/SFCompact.ttf", font_size)
    except (OSError, IOError):
        try:
            font = ImageFont.truetype("/System/Library/Fonts/Helvetica.ttc", font_size)
        except (OSError, IOError):
            font = ImageFont.load_default()

    text = "RECLAIM"
    bbox = draw.textbbox((0, 0), text, font=font)
    tw = bbox[2] - bbox[0]
    draw.text((cx - tw / 2, text_y), text, fill=(20, 20, 25), font=font)

    return img


def main():
    script_dir = os.path.dirname(os.path.abspath(__file__))
    project_dir = os.path.dirname(script_dir)
    resources_dir = os.path.join(project_dir, "Resources")
    iconset_dir = os.path.join(resources_dir, "AppIcon.iconset")

    os.makedirs(iconset_dir, exist_ok=True)

    # macOS icon sizes: name -> (pixel_size)
    icon_sizes = {
        "icon_16x16.png": 16,
        "icon_16x16@2x.png": 32,
        "icon_32x32.png": 32,
        "icon_32x32@2x.png": 64,
        "icon_128x128.png": 128,
        "icon_128x128@2x.png": 256,
        "icon_256x256.png": 256,
        "icon_256x256@2x.png": 512,
        "icon_512x512.png": 512,
        "icon_512x512@2x.png": 1024,
    }

    print("Generating icon images...")
    # Generate at max resolution and downscale
    master = draw_icon(1024)

    for name, px in icon_sizes.items():
        resized = master.resize((px, px), Image.LANCZOS)
        path = os.path.join(iconset_dir, name)
        resized.save(path, "PNG")
        print(f"  {name} ({px}x{px})")

    # Convert to .icns
    icns_path = os.path.join(resources_dir, "AppIcon.icns")
    print(f"Converting to {icns_path}...")
    result = subprocess.run(
        ["iconutil", "-c", "icns", iconset_dir, "-o", icns_path],
        capture_output=True, text=True
    )
    if result.returncode != 0:
        print(f"Error: {result.stderr}")
        sys.exit(1)

    print(f"Icon generated: {icns_path}")

    # Also save a preview PNG
    preview_path = os.path.join(resources_dir, "AppIcon_preview.png")
    master.save(preview_path, "PNG")
    print(f"Preview saved: {preview_path}")


if __name__ == "__main__":
    main()
