import glob, os, sys, wave, struct
import numpy as np
from scipy.signal import hilbert, spectrogram

def load(p):
    w = wave.open(p); n = w.getnframes(); ch = w.getnchannels(); sr = w.getframerate()
    d = np.frombuffer(w.readframes(n), dtype='<i2').astype(np.float64) / 32768.0
    w.close()
    if ch > 1: d = d.reshape(-1, ch).mean(axis=1)
    return d, sr

def analyse(p):
    x, sr = load(p)
    dur = len(x) / sr
    # trim leading/trailing silence so stats describe the SOUND, not the padding
    env0 = np.abs(hilbert(x)) if len(x) < 3_000_000 else np.abs(x)
    thr = env0.max() * 0.05
    idx = np.where(env0 > thr)[0]
    if len(idx) > sr // 10:
        x = x[idx[0]:idx[-1]]
    f, t, S = spectrogram(x, sr, nperseg=2048, noverlap=1024)
    P = S + 1e-12
    Pn = P / P.sum(axis=0, keepdims=True)
    centroid = float((f[:, None] * Pn).sum(axis=0).mean())
    # spectral flatness: geometric/arithmetic mean. ~0 = pure tone, ~1 = noise
    flat = float(np.exp(np.log(P).mean(axis=0)).mean() / P.mean(axis=0).mean())
    # where the energy actually lives
    tot = P.sum(axis=1); tot /= tot.sum()
    cum = np.cumsum(tot)
    lo = float(f[np.searchsorted(cum, 0.10)])
    hi = float(f[np.searchsorted(cum, 0.90)])
    frac_sub300 = float(tot[f < 300].sum())
    frac_over1k = float(tot[f > 1000].sum())
    # dominant partial per frame -> pitch trajectory and its sweep range
    peak = f[np.argmax(P, axis=0)]
    voiced = peak[peak > 20]
    p_lo, p_hi = (float(np.percentile(voiced, 5)), float(np.percentile(voiced, 95))) if len(voiced) else (0, 0)
    # amplitude modulation: FFT the envelope, find the strongest 0.5-30 Hz rate
    env = np.abs(hilbert(x[:sr * 8])) if len(x) > sr else np.abs(x)
    env = env - env.mean()
    if len(env) > 1024:
        E = np.abs(np.fft.rfft(env * np.hanning(len(env))))
        ef = np.fft.rfftfreq(len(env), 1 / sr)
        band = (ef > 0.5) & (ef < 30)
        am_hz = float(ef[band][np.argmax(E[band])])
        am_str = float(E[band].max() / (E[band].mean() + 1e-12))
    else:
        am_hz, am_str = 0.0, 0.0
    return dict(name=os.path.basename(p), dur=dur, centroid=centroid, flat=flat,
                lo=lo, hi=hi, sub300=frac_sub300, over1k=frac_over1k,
                p_lo=p_lo, p_hi=p_hi, am_hz=am_hz, am_str=am_str)

print("%-46s %5s %7s %6s %14s %6s %6s %13s %8s" %
      ("file", "secs", "centr", "flat", "80%% band Hz", "<300", ">1k", "pitch sweep", "AM Hz"))
print("-" * 132)
for group in sys.argv[1:]:
    for p in sorted(glob.glob(group)):
        r = analyse(p)
        print("%-46s %5.1f %6.0fHz %6.3f %6.0f-%-7.0f %5.0f%% %5.0f%% %5.0f-%-7.0f %5.1f x%.0f" %
              (r['name'][:46], r['dur'], r['centroid'], r['flat'], r['lo'], r['hi'],
               r['sub300'] * 100, r['over1k'] * 100, r['p_lo'], r['p_hi'], r['am_hz'], r['am_str']))
    print()
