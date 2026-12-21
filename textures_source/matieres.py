"""Textures peintes par l'utilisateur -> prototype/images/matieres : raccords repris, et relief déduit des ombres.
python matieres.py   (puis godot --headless --path ../prototype --import)"""
import os, numpy as np
from PIL import Image, ImageFilter
ICI = os.path.dirname(os.path.abspath(__file__)); O = ICI + '/../prototype/images/matieres/'
def couture(a, axe):
    """Saut de couleur au raccord, comparé au saut moyen entre deux lignes voisines."""
    a = np.moveaxis(a, axe, 0); return float(np.abs(a[0] - a[-1]).mean() / np.abs(np.diff(a, axis=0)).mean())
def raccorde(a, axe, m=70):
    """Fond le bord de fin dans ce qui précède le bord de début."""
    a = np.moveaxis(a, axe, 0).copy(); n = len(a); k = np.linspace(0, 1, m)[:, None, None]; k = k * k * (3 - 2 * k)
    b = a[m // 2:n - m // 2].copy(); c = np.roll(a, n // 2, 0)
    d = (a[0] + a[-1]) / 2; w = np.clip(1 - np.arange(n) / m, 0, 1)[:, None, None] ** 2
    a = a + w * (d - a[0]) + w[::-1] * (d - a[-1]); return np.moveaxis(a, 0, axe)
def flou(g, r):
    f = np.fft.fftfreq(len(g)); k = np.exp(-2 * (np.pi * r) ** 2 * (f[:, None] ** 2 + f[None] ** 2)); return np.fft.ifft2(np.fft.fft2(g) * k).real
for n, fort in (('pierre_claire', 5), ('pierre_noire', 9), ('bois', 5), ('tuiles', 6), ('paves', 6), ('roche', 5), ('herbe', 2), ('terre', 3)):
    a = np.asarray(Image.open(f'{ICI}/tex_{n}.png').convert('RGB'), float); c = [couture(a, x) for x in (0, 1)]
    for x in (0, 1):
        if c[x] > 1.6: a = raccorde(a, x)
    g = a.mean(2) / 255; doux = np.repeat(flou(g, 170)[..., None], 3, 2); a = np.clip(a * (g.mean() / doux) ** .7, 0, 255)      # pas de taches larges, qui trahiraient la répétition
    h = .6 * flou(g, 1.2) + .9 * flou(g, 4); dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * fort * 4; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * fort * 4
    v = np.stack([-dx, dy, np.ones_like(h)], -1); v /= np.linalg.norm(v, axis=2, keepdims=True)
    Image.fromarray(a.astype('uint8')).save(f'{O}{n}.png'); Image.fromarray(((v * .5 + .5) * 255).astype('uint8')).save(f'{O}{n}_relief.png')
    m = (a / 255) ** 2.2; print(f'{n:14} raccord avant {c[0]:.1f} {c[1]:.1f}  après {couture(a, 0):.1f} {couture(a, 1):.1f}  moyenne', [round(float(x), 4) for x in m.mean((0, 1))])
