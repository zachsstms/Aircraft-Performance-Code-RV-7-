# RV-7A mission-performance analysis

This project simulates the assigned route

`KSBP-DOBRA-PRB-BONIT-KKIC-BONIT-PRB-CREPE-KSBP`

and compares the result with the supplied Dynon flight-test data. The model uses the supplied Lycoming O-360 and fixed-pitch propeller decks, the measured drag polar, the assigned MAP/airspeed schedule, fuel-weight depletion, altitude-dependent density, and optional measured along-track wind.

## Run

1. Open this folder in MATLAB.
2. Run `run_rv7_mission.m`.
3. Find PNG figures in `figures/` and numerical tables in `results/`.

No Mapping Toolbox is required. The code uses `tiledlayout`, `exportgraphics`, and local functions, so MATLAB R2020b or newer is recommended.

## File guide

- `run_rv7_mission.m` — one-click analysis.
- `rv7_config.m` — all editable aircraft, mission, route, and plot inputs.
- `load_rv7_flight_data.m` — channel extraction, airborne-interval detection, waypoint matching, and flight-data reduction.
- `simulate_rv7_mission.m` — mission state machine and equations of motion.
- `build_comparison_tables.m` — validation metrics and route-leg comparisons.
- `make_rv7_plots.m` — five report-ready figures.
- `engine_O360.m`, `propeller.m`, `engine_propeller.m` — supplied propulsion software.
- `data/aquisicao.mat` — supplied flight-test acquisition file.

## Governing calculation

At a prescribed indicated airspeed, the model calculates true airspeed from density and evaluates

```text
q  = 0.5 rho V^2
CL = W/(q S)
CD = 0.024292 + 1.6647e-9 CL + 0.071696 CL^2
D  = q S CD
ROC = (T-D)V/W
```

The engine/propeller solver returns thrust, shaft power, RPM, propeller efficiency, and fuel flow. Level-cruise TAS is the high-speed root of `T-D = 0`. Fuel is removed at the modeled gallons-per-hour rate, and aircraft weight is updated at every time step.

## Important assumptions

- The report loading is used: 1,100-lb empty weight, 270-lb pilot, and 40 US gal at dispatch. This gives an initial modeled weight of 1,610.3 lb—not the 1,800-lb MTOW used in the older scripts.
- The propulsion model uses pressure altitude. Assigned indicated altitudes are converted with the 30.03-inHg setting.
- WOT MAP is ambient pressure minus a 0.65-inHg induction loss. After the available MAP falls below 23 inHg, the normal-climb phase automatically becomes WOT, matching the flight description.
- MAP alone does not uniquely define a descent. The model therefore uses 133 KIAS during 17-inHg descents, matching the stable value in the flight data. Change `cfg.descentKIAS` for a sensitivity study.
- Measured along-track wind is `ground speed - true airspeed`. A still-air case is run separately so wind effects are not confused with propulsion/aerodynamic error.
- The flight-test airborne interval is the continuous section with GS above 35 kt. This includes the KKIC touch-and-go and excludes taxi/ground operation.

## What the comparison should show

The recorded airborne interval is about 71.3 min and 158.2 nmi, while the straight waypoint route is 149.5 nmi. The extra track is primarily associated with the touch-and-go and terminal maneuvering. The uncalibrated physics model is expected to complete the planned route in roughly 64 min and burn about 9.4 US gal.

The largest model-quality issues are expected to be:

1. **Climb rate is too high.** The supplied model predicts roughly 860–900 ft/min in the 23-inHg climb, while the flight generally produces about 650–800 ft/min. A difference in actual weight, propeller performance, mixture, engine condition, or the drag polar under climb conditions could cause this.
2. **Cruise fuel flow is high.** At 20 inHg the engine deck predicts about 9.6–10.0 gal/hr, while the flight data is near 7.5–7.7 gal/hr. Mixture treatment is the likely first item to investigate because the engine deck has no explicit mixture control.
3. **Cruise speed is comparatively good.** The 20-inHg equilibrium speed is close to the measured 150–154 KTAS, indicating that the combined drag/thrust balance is much better than the fuel-flow prediction.
4. **Route geometry matters.** A direct planned-route model cannot reproduce the additional 8.7 nmi flown during real maneuvering. This explains several minutes of time discrepancy without implying an aerodynamic error.

These are validation results, not reasons to tune the model to this one flight. Keep the measured-wind and still-air cases, and only calibrate a parameter when an independent physical basis or additional flights support the change.
