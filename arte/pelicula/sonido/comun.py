"""Herramientas de mezcla compartidas."""
import numpy as np, soundfile as sf
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt, sosfiltfilt
R, DURA = 48000, 39.5
N = int(DURA * R)
def db(x): return 10 ** (x / 20)
def filtro(x, f, tipo, orden=2): return sosfilt(butter(orden, f, tipo, fs=R, output='sos'), x, axis=0)
def campana(x, f, q, ganancia):
    a = db(ganancia / 2); w = 2 * np.pi * f / R; al = np.sin(w) / (2 * q); c = np.cos(w)
    b = np.array([1 + al * a, -2 * c, 1 - al * a]); d = np.array([1 + al / a, -2 * c, 1 - al / a])
    return sosfilt(np.concatenate([b, d])[None] / d[0], x, axis=0)
def lee(f):
    x, r = sf.read(f, always_2d=True); assert r == R, f
    return x if x.shape[1] == 2 else np.repeat(x, 2, 1)
def rms(x, ms): n = int(ms * R / 1000); return np.sqrt(np.maximum(0, np.convolve((x ** 2).sum(1), np.ones(n) / n, 'same')))
def bordes(x, entra, sale):
    a, z = min(len(x) // 2, int(entra * R)), min(len(x) // 2, int(sale * R))
    if a: x[:a] *= np.sin(np.linspace(0, np.pi / 2, a))[:, None] ** 2
    if z: x[-z:] *= np.cos(np.linspace(0, np.pi / 2, z))[:, None] ** 2
    return x
def pon(bus, x, t):
    i = int(round(t * R))
    if i < 0: x, i = x[-i:], 0
    n = min(len(x), len(bus) - i)
    if n > 0: bus[i:i + n] += x[:n]
def satura(x, g): return np.tanh(x * g) / g
def ancho(x, k):
    m, s = x.mean(1), (x[:, 0] - x[:, 1]) / 2 * k
    return np.stack([m + s, m - s], 1)
def grave_mono(x, f=130):
    m, s = x.mean(1), (x[:, 0] - x[:, 1]) / 2
    s = sosfiltfilt(butter(2, f, 'high', fs=R, output='sos'), s)
    return np.stack([m + s, m - s], 1)
def sala(dura, brillo, semilla, previo=.012):
    """Respuesta de una sala oscura: ruido que decae, más deprisa cuanto más agudo, distinto en cada lado."""
    g = np.random.default_rng(semilla); n = int(dura * 1.3 * R); t = np.arange(n) / R; y = np.zeros((n, 2))
    for a, b, k in [(90, 400, 1.), (400, 1500, .8), (1500, brillo, .5)]:
        y += filtro(g.standard_normal((n, 2)), [a, b], 'band') * np.exp(-6.9 * t / (dura * k))[:, None]
    y = np.concatenate([np.zeros((int(previo * R), 2)), y * np.minimum(1, t / .02)[:, None]])
    return y / np.sqrt((y ** 2).sum(0))
def reverbera(x, ir):
    return np.stack([fftconvolve(x[:, c], ir[:, c])[:len(x)] for c in (0, 1)], 1)
def comprime(x, umbral, razon, ataque=15, suelta=180):
    e = 20 * np.log10(rms(x, 10)[::48] + 1e-9); g = np.minimum(0, (umbral - e) * (1 - 1 / razon)); y = np.zeros_like(g); v = 0.
    ka, ks = np.exp(-1 / ataque), np.exp(-1 / suelta)
    for i, u in enumerate(g): k = ka if u < v else ks; v = k * v + (1 - k) * u; y[i] = v
    return x * db(np.interp(np.arange(len(x)), np.arange(len(y)) * 48, y))[:, None]
def curva(puntos):
    t, v = zip(*puntos); return np.interp(np.arange(N) / R, t, v)
