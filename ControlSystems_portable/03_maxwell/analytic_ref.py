
import numpy as np
def analytic_force(px, py, pz, coil_xy=(0.02, 0.0)):
    """Force (N) on the magnet from coil 1 at +1 A, repelling (CW) sense. Coil: uniform-J ring of filaments. Magnet: lateral sheet current K=Br/mu0 (uniform +z magnetisation). Inputs mm."""
    mu0 = 4e-7 * np.pi
    NI = 1053.0
    Br = 1.2
    ri, ro, z0, z1 = 3e-3, 12.5e-3, -25e-3, 0.0
    nr, nz, nth = 8, 14, 120
    rs = ri + (np.arange(nr) + 0.5) * (ro - ri) / nr
    zs = z0 + (np.arange(nz) + 0.5) * (z1 - z0) / nz
    th = (np.arange(nth) + 0.5) * 2 * np.pi / nth
    R, Z, T = np.meshgrid(rs, zs, th, indexing="ij")
    P = np.stack([coil_xy[0] + R * np.cos(T), coil_xy[1] + R * np.sin(T), Z], -1).reshape(-1, 3)
    dl = np.stack([-R * np.sin(T) * (2 * np.pi / nth), R * np.cos(T) * (2 * np.pi / nth), np.zeros_like(R)], -1).reshape(-1, 3)
    If = NI / (nr * nz)
    Rm, h = 10e-3, 20e-3
    nzm, nthm = 24, 96
    zm = pz * 1e-3 + (np.arange(nzm) + 0.5) * h / nzm - h / 2
    thm = (np.arange(nthm) + 0.5) * 2 * np.pi / nthm
    ZM, TM = np.meshgrid(zm, thm, indexing="ij")
    Q = np.stack([px * 1e-3 + Rm * np.cos(TM), py * 1e-3 + Rm * np.sin(TM), ZM], -1).reshape(-1, 3)
    dlm = np.stack([-Rm * np.sin(TM) * (2 * np.pi / nthm), Rm * np.cos(TM) * (2 * np.pi / nthm), np.zeros_like(TM)], -1).reshape(-1, 3)
    Im = (Br / mu0) * (h / nzm)
    F = np.zeros(3)
    for i0 in range(0, len(Q), 128):
        q = Q[i0:i0 + 128]
        r = q[:, None, :] - P[None, :, :]
        d3 = (np.sum(r * r, -1)) ** 1.5
        cr = np.cross(dl[None, :, :], r)
        Bf = (mu0 / (4 * np.pi)) * If * np.sum(cr / d3[..., None], axis=1)
        F += np.sum(np.cross(Im * dlm[i0:i0 + 128], Bf), axis=0)
    return -F  # CCW field computed above; CW (repelling) sense is the negative
