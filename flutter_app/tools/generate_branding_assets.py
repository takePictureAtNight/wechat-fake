from __future__ import annotations

from pathlib import Path


def _hex(c: str) -> tuple[int, int, int]:
    c = c.strip().lstrip("#")
    return int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16)


def _lerp(a: int, b: int, t: float) -> int:
    return int(round(a + (b - a) * t))


def _lerp_rgb(a: tuple[int, int, int], b: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    return _lerp(a[0], b[0], t), _lerp(a[1], b[1], t), _lerp(a[2], b[2], t)


def generate_app_icon(out_path: Path) -> None:
    from PIL import Image, ImageDraw

    # ui-ux-pro-max design system colors
    ROSE = _hex("#E11D48")
    CTA_BLUE = _hex("#2563EB")
    WHITE = (255, 255, 255)

    size = 1024
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    # Rounded square base
    pad = 96
    r = 220
    d.rounded_rectangle((pad, pad, size - pad, size - pad), radius=r, fill=(*ROSE, 255))

    # Subtle inner highlight
    highlight_pad = pad + 28
    d.rounded_rectangle(
        (highlight_pad, highlight_pad, size - highlight_pad, size - highlight_pad),
        radius=r - 40,
        fill=(*_lerp_rgb(ROSE, WHITE, 0.08), 255),
    )

    # Chat bubble (white)
    bubble = (250, 280, 770, 690)
    d.rounded_rectangle(bubble, radius=140, fill=(*WHITE, 255))
    # Tail
    tail = [(360, 680), (470, 820), (520, 680)]
    d.polygon(tail, fill=(*WHITE, 255))

    # Dots
    dot_y = 490
    for cx in (430, 510, 590):
        d.ellipse((cx - 34, dot_y - 34, cx + 34, dot_y + 34), fill=(*ROSE, 255))

    # Small badge top-right
    badge_r = 92
    badge_cx, badge_cy = 780, 300
    d.ellipse(
        (badge_cx - badge_r, badge_cy - badge_r, badge_cx + badge_r, badge_cy + badge_r),
        fill=(*CTA_BLUE, 255),
    )
    # Plus sign
    plus_w = 18
    plus_len = 88
    d.rounded_rectangle(
        (badge_cx - plus_len // 2, badge_cy - plus_w // 2, badge_cx + plus_len // 2, badge_cy + plus_w // 2),
        radius=10,
        fill=(*WHITE, 255),
    )
    d.rounded_rectangle(
        (badge_cx - plus_w // 2, badge_cy - plus_len // 2, badge_cx + plus_w // 2, badge_cy + plus_len // 2),
        radius=10,
        fill=(*WHITE, 255),
    )

    out_path.parent.mkdir(parents=True, exist_ok=True)
    im.save(out_path, format="PNG")


def generate_login_cover(out_path: Path) -> None:
    from PIL import Image, ImageDraw

    BG_TOP = _hex("#FFF1F2")
    BG_BOTTOM = _hex("#F9FBFF")
    ROSE = _hex("#E11D48")
    CTA_BLUE = _hex("#2563EB")
    TEXT = _hex("#881337")
    WHITE = (255, 255, 255)

    w, h = 1920, 1080
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    # Vertical gradient background
    for y in range(h):
        t = y / (h - 1)
        r, g, b = _lerp_rgb(BG_TOP, BG_BOTTOM, t)
        d.line((0, y, w, y), fill=(r, g, b, 255))

    def rr(x0, y0, x1, y1, radius, fill, alpha=255):
        d.rounded_rectangle((x0, y0, x1, y1), radius=radius, fill=(*fill, alpha))

    # Soft blocks (vibrant block-based)
    rr(120, 140, 760, 520, 46, _lerp_rgb(BG_TOP, WHITE, 0.25), 255)
    rr(980, 160, 1740, 460, 52, _lerp_rgb(BG_BOTTOM, WHITE, 0.15), 255)
    rr(220, 640, 820, 940, 56, _lerp_rgb(BG_BOTTOM, WHITE, 0.05), 255)
    rr(1050, 600, 1780, 980, 60, _lerp_rgb(BG_TOP, WHITE, 0.18), 255)

    # Central illustration: outline chat bubble + group icon (no text)
    # Chat bubble outline
    stroke = 12
    bubble = (780, 290, 1320, 700)
    d.rounded_rectangle(bubble, radius=110, outline=(*TEXT, 255), width=stroke)
    # Tail outline
    tail = [(920, 690), (1000, 820), (1080, 690)]
    d.line([tail[0], tail[1], tail[2]], fill=(*TEXT, 255), width=stroke, joint="curve")
    d.line([tail[2], tail[0]], fill=(*TEXT, 255), width=stroke, joint="curve")

    # Dots inside bubble (filled)
    dot_y = 500
    for cx, col in ((930, ROSE), (1050, CTA_BLUE), (1170, ROSE)):
        d.ellipse((cx - 28, dot_y - 28, cx + 28, dot_y + 28), fill=(*col, 255))

    # Small "people" motif (two circles + shoulders) on right
    # Heads
    d.ellipse((1420, 360, 1500, 440), outline=(*CTA_BLUE, 255), width=stroke)
    d.ellipse((1525, 380, 1595, 450), outline=(*ROSE, 255), width=stroke)
    # Shoulders arcs (simplified)
    d.arc((1385, 410, 1540, 560), start=200, end=340, fill=(*CTA_BLUE, 255), width=stroke)
    d.arc((1505, 430, 1655, 570), start=200, end=340, fill=(*ROSE, 255), width=stroke)

    # Notification dots
    for (cx, cy, r0, col) in [
        (600, 220, 16, CTA_BLUE),
        (1550, 250, 14, ROSE),
        (360, 760, 18, ROSE),
        (1650, 780, 16, CTA_BLUE),
    ]:
        d.ellipse((cx - r0, cy - r0, cx + r0, cy + r0), fill=(*col, 255))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    im.save(out_path, format="PNG")


def generate_login_page_mockup(out_path: Path) -> None:
    """
    Generate a simple 1080x1920 login page mockup image that matches the
    ui-ux-pro-max "vibrant & block-based" design direction used in code.
    """
    from PIL import Image, ImageDraw, ImageFont

    BG_TOP = _hex("#FFF1F2")
    BG_BOTTOM = _hex("#F9FBFF")
    ROSE = _hex("#E11D48")
    CTA_BLUE = _hex("#2563EB")
    TEXT = _hex("#881337")
    WHITE = (255, 255, 255)

    w, h = 1080, 1920
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    # Background gradient
    for y in range(h):
        t = y / (h - 1)
        r, g, b = _lerp_rgb(BG_TOP, BG_BOTTOM, t)
        d.line((0, y, w, y), fill=(r, g, b, 255))

    def rr(x0, y0, x1, y1, radius, fill, alpha=255):
        d.rounded_rectangle((x0, y0, x1, y1), radius=radius, fill=(*fill, alpha))

    # Soft blocks
    rr(60, 140, 520, 420, 44, _lerp_rgb(BG_TOP, WHITE, 0.25), 255)
    rr(560, 160, 1020, 420, 44, _lerp_rgb(BG_BOTTOM, WHITE, 0.15), 255)
    rr(80, 560, 1000, 820, 56, _lerp_rgb(BG_BOTTOM, WHITE, 0.08), 255)

    # Brand header
    rr(80, 68, 168, 156, 28, ROSE, 255)
    # chat icon (simple)
    d.rounded_rectangle((104, 96, 152, 136), radius=14, fill=(*WHITE, 255))
    d.polygon([(116, 132), (124, 156), (136, 132)], fill=(*WHITE, 255))
    # Title text
    try:
        font_title = ImageFont.truetype("Arial.ttf", 44)
        font_sub = ImageFont.truetype("Arial.ttf", 28)
        font_label = ImageFont.truetype("Arial.ttf", 26)
    except Exception:
        font_title = ImageFont.load_default()
        font_sub = ImageFont.load_default()
        font_label = ImageFont.load_default()
    d.text((190, 86), "WX Social", fill=(*TEXT, 255), font=font_title)
    d.text((190, 142), "开始新的对话", fill=(*TEXT, 200), font=font_sub)

    # Cover banner area
    rr(80, 240, 1000, 520, 60, WHITE, 255)
    rr(120, 280, 960, 480, 52, _lerp_rgb(BG_TOP, WHITE, 0.1), 255)
    # Center chat bubble outline in banner
    d.rounded_rectangle((420, 314, 660, 444), radius=36, outline=(*TEXT, 255), width=8)
    d.polygon([(500, 444), (540, 508), (580, 444)], outline=None, fill=(0, 0, 0, 0))
    d.line([(500, 444), (540, 508), (580, 444), (500, 444)], fill=(*TEXT, 255), width=8)
    for cx, col in ((480, ROSE), (540, CTA_BLUE), (600, ROSE)):
        d.ellipse((cx - 12, 378 - 12, cx + 12, 378 + 12), fill=(*col, 255))

    # Form card
    rr(80, 600, 1000, 1320, 64, WHITE, 255)
    # Fields
    rr(130, 700, 950, 820, 28, _lerp_rgb(BG_BOTTOM, WHITE, 0.0), 255)
    rr(130, 860, 950, 980, 28, _lerp_rgb(BG_BOTTOM, WHITE, 0.0), 255)
    d.text((160, 730), "用户名", fill=(*TEXT, 180), font=font_label)
    d.text((160, 890), "密码", fill=(*TEXT, 180), font=font_label)

    # CTA button
    rr(130, 1050, 950, 1180, 34, CTA_BLUE, 255)
    d.text((440, 1088), "登录并开始聊天", fill=(*WHITE, 255), font=font_sub)
    d.text((380, 1210), "没有账号？注册新号", fill=(*CTA_BLUE, 220), font=font_label)

    # Footer note
    d.text((220, 1500), "默认管理员：admin / admin123", fill=(120, 120, 120, 255), font=font_label)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    im.save(out_path, format="PNG")


def main() -> None:
    root = Path(__file__).resolve().parents[1]  # flutter_app/
    repo_root = root.parent
    icon_path = root / "assets" / "icons" / "app_icon_1024.png"
    cover_path = root / "assets" / "branding" / "login_cover.png"
    mock_path = repo_root / "design" / "pic" / "login_page_mockup_1080x1920.png"
    repo_icon_path = repo_root / "design" / "pic" / "app_icon_1024.png"
    repo_cover_path = repo_root / "design" / "pic" / "login_cover_1920x1080.png"

    generate_app_icon(icon_path)
    generate_login_cover(cover_path)
    generate_login_page_mockup(mock_path)

    repo_icon_path.parent.mkdir(parents=True, exist_ok=True)
    # Copy the generated assets for design review
    repo_icon_path.write_bytes(icon_path.read_bytes())
    repo_cover_path.write_bytes(cover_path.read_bytes())

    print(f"Generated:\n- {icon_path}\n- {cover_path}")
    print(f"Design copies:\n- {repo_icon_path}\n- {repo_cover_path}\n- {mock_path}")


if __name__ == "__main__":
    main()

