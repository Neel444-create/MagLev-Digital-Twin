# CAD_ASSUMPTIONS

PRELIMINARY CONCEPT.

## Frame
mm; +Z up; XY at Z=0 = coil-top plane; origin = centre of four-coil array. Magnet axis and intended magnetisation: +Z (geometry does not validate polarity).

## Verified inputs
arrayRadius 20; nominalHeight 35 (CANDIDATE from MATLAB point-dipole screen with ZERO source offset; not validated); magnetRadius 10; magnetHeight 20; coils at (+-20,0),(0,+-20) on cardinal axes.

## Provisional dimensions
Winding envelope: r 6 to 11, h 10, top at Z=0 (extends to Z=-10). Former: bore r 5.5; tube wall r 5.5 to 6 over full height; lower flange r 5.5 to 12, thickness flangeThickness=1 (ASSUMED), Z -11 to -10. Single lower flange only; no upper flange. Base 80x80x6, top at Z=-11 (ASSUMED, under former flange), four through-holes r 5.5 at coil axes (ASSUMED). Sensors: 5 mm dia cylindrical markers at radius 20 mm, 45/135/225/315 deg, top at Z=-1, sensing axis assumed +Z. Jig: guide ring r 12 to 15 (2 mm clearance, 3 mm wall), height 30, centred at nominalHeight + jigVerticalOffset; post r 4 at x=-50 from base-bottom Z; arm 6 mm wide, 4 mm thick. Jig is separate from Magnet and has no contact with it.

## Equivalent radius vs physical radius
coilEffectiveRadius=12 mm is the equivalent radius of the preliminary magnetic model. It is not used in geometry. Physical winding outer radius is windingOuterRadius=11 mm. (formerOuterRadius=12 mm is coincidentally equal; it is the former flange radius.)

## Source-centre offset
coilSourceOffset=windingHeight/2=5 mm below Z=0 (geometric midpoint of envelope). Parameter only; not used by geometry. Geometric centre is an approximation of the effective magnetic source location and must be checked. Prior MATLAB screen used 0.

## Parametric limits
Coil_n, sensor and jig post/arm positions are static transforms or sketch coordinates; changing arrayRadius, sensorRadius, jigPostX, jigArmWidth does not move them. Radii, heights, base size, magnet size and Z levels are parameter-driven.

## Materials
Magnet: custom NdFeB_assumed_7500 (density 7500 kg/m3 ASSUMED). Base/Former/Sensor/Jig: library ABS Plastic as nonmagnetic placeholder. Windings: no material assigned deliberately (default Steel from Fusion remains on the body and must not be used); no winding mass, inertia, wire gauge, fill, resistance, inductance, current or thermal data are implied.

## Checks performed
Bounding boxes of all 15 solid bodies read in global coordinates: coil axes at required coordinates, windings Z -10 to 0, formers Z -11 to 0, magnet Z 25 to 45 (centre 35), base Z -17 to -11, all as intended. Winding volume 2670.354 mm3 matches pi(11^2-6^2)10. Interference analysis (volume): 0 interferences among all bodies; 12 face-contact pairs only (winding/former, former/base, base/sensor). Adjacent winding envelopes: axis spacing 28.28 mm > 22 mm. Sensor/jig: no overlap. Magnet CAD mass 0.04712389 kg (expected 0.04712389); principal moments about COM 2.748894e-06, 2.748893e-06, 2.356194e-06 kg m2. Timeline: no unhealthy features. STEP exports re-read for solid names; no duplicates.

## Not performed / unavailable
Fusion drawing and config_sheet.pdf: Fusion API exposes no drawing creation. Cloud save to Fusion project failed to resolve (activeProject error); native design exported locally as .f3d instead. Per-part STEP coordinate range not independently re-imported; parts exported from staged copies at identity so global placement is intended.

## Unresolved specifications
Wire gauge, turns, fill, former material/dimensions, core (air-core assumed), base fasteners/interfaces, Hall sensor part, positions, axes, mounting, jig test method and adjustment mechanism, magnet grade and magnetisation.

## Next validation
MATLAB: set source offset to effective value (initially 0.005 m), rerun Gate 1, recompute equilibrium current and stiffness, confirm 35 mm candidate. Maxwell: import fem_geometry.step, set magnetisation +Z, validate force, sensor field and coupling, then update sensors.


## Addendum (revision 2)
- Magnet.step re-exported with origin at the magnet centre (centre of mass); use it for the Simscape 6-DOF joint. All other parts keep world-frame placement.
- mass_properties.csv now holds the full inertia tensor about each centre of mass in world axes (kg m2), with a frame check against Fusion principal moments.
- Aliases a, z0, R_m, h_m added for parameters.json key names where accepted. Other keys not mapped (parameters.json not inspected).
- Winding bodies carry placeholder material Winding_effective_PLACEHOLDER (Copper copy, density NOT specified); mass invalid until effective density is set.
- config_sheet.pdf is a generated schematic (Fusion API cannot create drawings), saved in 02_cad and 01_config.
- maglev.f3d exported from the trial.f3d session.


## Addendum (revision 3): parameters.json cross-check (file not modified)
- Matches: array_radius_m 0.02, nominal_height_m 0.035, magnet_radius_m 0.01, magnet_height_m 0.02, coil_effective_radius_m 0.012, magnet density 7500 kg/m3. Magnet mass 0.04712389 kg.
- MISMATCH by design: coil_effective_center_below_top_m = 0.0 in parameters.json (zero-offset screen), CAD coilSourceOffset = 5 mm provisional. Update the MATLAB-side value only after Gate 1 is rerun; parameters.json left unchanged.
- Fusion aliases created for these keys (value in mm): array_radius, nominal_height, magnet_radius, magnet_height, coil_effective_radius, coil_effective_center_below_top.
- Not in CAD: remanence_T 1.2, turns_per_coil 1000, screening_current_limit_A 5.0, sample_time_s (Maxwell/MATLAB inputs). 1000 turns in the 85 mm2 winding envelope implies wire and fill not yet specified.


## Addendum (revision 4): Gate 1 rerun with 5 mm source offset (MATLAB, user-run)
- Result: PASS at z0=35 mm: I0 0.6347 A, Fz(Imax) 3.6417 N, Kxx=Kyy=8.09, Kzz=-16.18 N/m (trace 0), pmax*Td 0.1175, peak LQR current 3.21 A (limit 3.85 A). CAD geometry unchanged; coilSourceOffset=5 mm stays.
- FLAG 1: the screen uses coil moment 0.4524 A m2/A = N*pi*(12 mm)^2 with N=1000. The physical winding envelope (Ri 6, Ro 11) gives N*pi*(Ri^2+Ro^2)/2 = 0.2466 A m2/A at best (ratio 1.83). Current demand would scale roughly by that ratio (peak about 5.9 A, above the 5 A limit) unless turns rise to about 1830 or the effective moment is reduced in MATLAB. Coil spacing (28.28 mm) limits Ro to about 14 mm, so an equivalent radius of 12 mm is not physically reachable.
- FLAG 2: winding section is 5 mm x 10 mm = 50 mm2 (earlier note of 85 mm2 was wrong). 1000 turns gives 12.7 A/mm2 at I0 and 64 A/mm2 at 3.2 A, far above continuous copper limits (about 3 to 6 A/mm2) even at 100 percent fill. Thermal and wire feasibility unresolved.
- Conclusion: Gate 1 passes only for the assumed equivalent coil. Do not freeze CAD. Next: rerun Gate 1 with coil moment per amp from the physical winding (0.2466 for N=1000 or N chosen for fill and thermal limits), then Gate 3 in Maxwell.


## Addendum (revision 5): winding redesign, FINAL Gate 1 values (analytical, Python port of RUN_GATE1; not hardware or FEM validated)
- Reason: original 6/11/10 mm winding at N=1000 needed about 23 A/mm2 at I0 and a moment (0.2466 A m2/A) below the screen assumption.
- New geometry (parameters): windingInnerRadius 3, windingOuterRadius 12.5, windingHeight 25, formerInnerRadius 2.5, formerOuterRadius 12.5 (flange flush with winding), nominalHeight 26 mm, coilSourceOffset 12.5 mm (parameter, windingHeight/2), coilEffectiveRadius 9.09 mm = sqrt((Ri^2+Ro^2)/2), coilTurns 1053 (assumed).
- Gate 1 rerun: Fz(Imax) 2.31 N, I0 1.000 A, Kxx=Kyy 6.918, Kzz -13.836 N/m (trace 0), ctrb 10/10, pmax*Td 0.118, LQR R=5, 10/10 recovery, peak requested 3.57 A (limit 3.846 A), closed-loop max pole 0.9964.
- Wire (assumed 0.6 fill): dia about 0.415 mm, R about 6.5 ohm/coil, P(I0) about 6.5 W/coil (26 W total), J(I0) 7.4 A/mm2, J(peak) 26 A/mm2 transient. Exceeds natural-convection limit (about 3-6 A/mm2): forced-air cooling and thermal test required.
- New parameters.json values for MATLAB/Maxwell (do not overwrite the original): nominal_height_m 0.026, coil_effective_radius_m 0.00909, coil_effective_center_below_top_m 0.0125, turns_per_coil 1053.
- Dipole validity: magnet bottom is 16 mm above the 25 mm tall coils; point-dipole is approximate. Gate 3 Maxwell comparison decides.
- Sensors at radius 20 mm at 45 deg clear the 12.5 mm coils by 0.3 mm only; relocate after field analysis.
- All STEP, mass, PDF and f3d outputs regenerated. Magnet.step origin at magnet centre.
