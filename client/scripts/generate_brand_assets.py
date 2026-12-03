"""Rasterize the original SVG branding for Android, iOS, and web.
Requires CairoSVG and ImageMagick's `convert`; runs from any directory.
"""
from pathlib import Path
import json
import subprocess
import cairosvg

ROOT = Path(__file__).resolve().parents[1]
BRAND = ROOT / 'assets' / 'brand'

def render(source, size, destination):
    destination.parent.mkdir(parents=True, exist_ok=True)
    cairosvg.svg2png(url=str(source), write_to=str(destination), output_width=size, output_height=size)
    if source.name == 'app-icon.svg':
        subprocess.run(['convert', str(destination), '-alpha', 'off', str(destination)], check=True)

render(BRAND / 'app-icon.svg', 1024, BRAND / 'app-icon.png')
render(BRAND / 'brain-mark.svg', 512, BRAND / 'brain-mark.png')
for density, scale in [('mdpi', 1), ('hdpi', 1.5), ('xhdpi', 2), ('xxhdpi', 3), ('xxxhdpi', 4)]:
    resources = ROOT / 'android/app/src/main/res'
    render(BRAND / 'app-icon.svg', round(48 * scale), resources / f'mipmap-{density}/ic_launcher.png')
    render(BRAND / 'brain-mark.svg', round(178 * scale), resources / f'drawable-{density}/mindcare_splash.png')
# Adaptive-icon safe zone: the brain occupies the inner portion of the foreground.
foreground = ROOT / 'android/app/src/main/res/drawable-nodpi/mindcare_foreground.png'
foreground.parent.mkdir(parents=True, exist_ok=True)
subprocess.run(['convert', str(BRAND / 'brain-mark.png'), '-resize', '300x300', '-gravity', 'center', '-background', 'none', '-extent', '432x432', str(foreground)], check=True)
icons = ROOT / 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
for entry in json.loads((icons / 'Contents.json').read_text())['images']:
    size = round(float(entry['size'].split('x')[0]) * float(entry['scale'].rstrip('x')))
    render(BRAND / 'app-icon.svg', size, icons / entry['filename'])
launch = ROOT / 'ios/Runner/Assets.xcassets/LaunchImage.imageset'
for scale, suffix in [(1, ''), (2, '@2x'), (3, '@3x')]:
    render(BRAND / 'brain-mark.svg', 178 * scale, launch / f'LaunchImage{suffix}.png')
render(BRAND / 'app-icon.svg', 64, ROOT / 'web/favicon.png')
for size in (192, 512):
    render(BRAND / 'app-icon.svg', size, ROOT / f'web/icons/Icon-{size}.png')
    # Maskable icons have deliberate platform-safe padding around the same mark.
    destination = ROOT / f'web/icons/Icon-maskable-{size}.png'
    subprocess.run(['convert', str(BRAND / 'brain-mark.png'), '-resize', f'{round(size * .76)}x{round(size * .76)}', '-gravity', 'center', '-background', '#DDF3C9', '-extent', f'{size}x{size}', str(destination)], check=True)
print('Updated Android, iOS, and web icon and splash assets.')
