"""Sebat logosu: iç içe iki sekiz köşeli yıldız + kehribar baklava. Ölçüler marka sayfasından (dış uç yarıçapı 32 birim)."""
import math, sys
R2 = math.sqrt(2)
EMERALD, CREAM, AMBER = '#065F46', '#FBF5E6', '#F59E0B'
W = 4.4          # çizgi kalınlığı
OUTER, INNER = 19.8, 9.0   # yıldızların orta çizgi kare yarı-genişliği
CENTER = 5.1     # merkez baklava uç yarıçapı

def star(h):
    r = h * R2
    pts = []
    for k in range(4):
        a = k * math.pi / 2
        for x, y in [(0, -r), (r - h, -h), (h, -h), (h, -(r - h))]:
            pts.append((x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)))
    return pts

def diamond(r):
    return [(0, -r), (r, 0), (0, r), (-r, 0)]

def d(poly):
    return 'M' + 'L'.join(f'{x:.2f},{y:.2f}' for x, y in poly) + 'Z'

def ring(h):
    return d(star(h + W / 2)) + d(star(h - W / 2))

def glyph(cream=CREAM, amber=AMBER):
    s = f'<path fill-rule="evenodd" fill="{cream}" d="{ring(OUTER)}{ring(INNER)}"/>'
    return s + f'<path fill="{amber}" d="{d(diamond(CENTER))}"/>'

def svg(view, body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{view}">{body}</svg>\n'

out = sys.argv[1]
# Renkli ikon (karo)
open(f'{out}/logo.svg', 'w').write(svg('-54 -54 108 108', f'<rect x="-54" y="-54" width="108" height="108" rx="24" fill="{EMERALD}"/><g transform="scale(1.3)">' + glyph() + '</g>'))
# Kenarlara kadar karo (eski Android ikonları, köşeyi sistem keser)
open(f'{out}/full.svg', 'w').write(svg('-48 -48 96 96', f'<rect x="-48" y="-48" width="96" height="96" fill="{EMERALD}"/><g transform="scale(1.15)">' + glyph() + '</g>'))
# Uyarlanabilir ikon ön planı: %16 içeri alınınca güvenli bölgeye (çap 66) sığar
open(f'{out}/foreground.svg', 'w').write(svg('-37.2 -37.2 74.4 74.4', glyph()))
open(f'{out}/monochrome.svg', 'w').write(svg('-37.2 -37.2 74.4 74.4', glyph('#FFFFFF', '#FFFFFF')))
# Bildirim: tek renk, kenara kadar
open(f'{out}/notification.svg', 'w').write(svg('-33 -33 66 66', glyph('#FFFFFF', '#FFFFFF')))
# Yatay logo: işaret + yazı
open(f'{out}/logo-lockup.svg', 'w').write(svg('-54 -54 330 108',
    f'<rect x="-54" y="-54" width="108" height="108" rx="24" fill="{EMERALD}"/><g transform="scale(1.3)">' + glyph() + '</g>' +
    f'<text x="72" y="22" font-family="Nunito, \'Varela Round\', \'Arial Rounded MT Bold\', sans-serif" '
    f'font-weight="900" font-size="64" fill="{EMERALD}">Sebat</text>'))
# Koyu zemin (GitHub koyu tema) için krem yazılı yatay logo
open(f'{out}/logo-lockup-dark.svg', 'w').write(svg('-54 -54 330 108',
    f'<rect x="-54" y="-54" width="108" height="108" rx="24" fill="{EMERALD}"/><g transform="scale(1.3)">' + glyph() + '</g>' +
    f'<text x="72" y="22" font-family="Nunito, \'Varela Round\', \'Arial Rounded MT Bold\', sans-serif" '
    f'font-weight="900" font-size="64" fill="{CREAM}">Sebat</text>'))
# Android vektörü (bildirim ikonu) için yollar
open(f'{out}/android_paths.txt', 'w').write(f'{ring(OUTER)}{ring(INNER)}\n{d(diamond(CENTER))}\n')
