# RV-7A mission simulation: results and discussion

## Method

The test flight was reduced from the continuous interval with ground speed above 35 kt, which captures liftoff through landing while retaining the KKIC touch-and-go. The model used the supplied O-360 engine and fixed-pitch propeller routines, a 121-ft² wing, and

\[
C_D=0.024292+1.6647\times10^{-9}C_L+0.071696C_L^2.
\]

At each 5-s time step, the model updated density, true airspeed, drag, propeller thrust, rate of climb, fuel remaining, and aircraft weight. Cruise speed was found from the high-speed solution of \(T-D=0\). Climb and descent used

\[
\dot h=\frac{(T-D)V}{W}.
\]

The assigned 95-KIAS WOT climb was applied for two minutes after each takeoff, followed by 115 KIAS at a maximum of 23 inHg. Available WOT MAP decreased with ambient pressure and included a 0.65-inHg induction loss. Cruise used 20 inHg. Because MAP alone does not define a unique descent operating point, the 17-inHg descent was evaluated at 133 KIAS, the stable value observed in the flight data.

Two cases were run: a still-air model and a measured-wind model. Along-track wind was calculated as ground speed minus true airspeed and reduced to a median value for each route leg.

## Key results

| Metric | Flight test | Model | Error |
|---|---:|---:|---:|
| Airborne time | 71.26 min | 64.17 min | -9.95% |
| Airborne fuel burn | 9.00 US gal | 9.45 US gal | +5.01% |
| Northbound cruise TAS | 150.8 kt | 152.9 kt | +1.38% |
| Southbound cruise TAS | 153.4 kt | 150.3 kt | -2.03% |
| Normal-climb rate | 737 ft/min | 880 ft/min | +19.35% |
| Descent rate | 491 ft/min | 482 ft/min | -1.82% |
| Fuel flow at 20 inHg | 7.60 US gal/hr | 9.74 US gal/hr | +28.13% |

The flight-data fuel channel reads approximately 39.5 US gal at liftoff and 30.5 US gal at landing, giving a 9.0-gal airborne burn. If the reported 40-gal dispatch quantity is used instead, dispatch-to-landing burn is 9.5 gal. The distinction matters: the modeled 9.45-gal burn is 5.0% above the airborne data-channel burn but nearly identical to dispatch-to-landing burn.

## Quality of the result

The strongest result is cruise speed. Errors of +1.4% northbound and -2.0% southbound indicate that the combined thrust/drag balance at 20 inHg is credible. The descent prediction is also strong: a -1.8% rate-of-descent error is small compared with normal flight-path and atmospheric variability.

The model underpredicts total flight time by about 7.1 minutes. This is not one single aerodynamic failure:

- The planned straight-line route is 149.52 nmi, while the recorded flight track is 158.15 nmi. The 8.63-nmi difference is 5.8% of the planned route and accounts for roughly four minutes at cruise speed.
- The CREPE-KSBP leg is 13.32 nmi by the planned geometry but 19.75 nmi in the recorded flight. This 6.44-nmi terminal-path extension is the largest geometric difference.
- The modeled normal-climb rate is 19.3% high. The airplane therefore reaches both cruise altitudes too early, accounting for most of the remaining time discrepancy.

The engine model overpredicts 20-inHg fuel flow by 28.1%, even though cruise speed is accurate. This combination suggests that the main issue is fuel-consumption modeling rather than the thrust required for cruise. The supplied engine deck has no explicit mixture-control state, yet the test flight may have been leaned during cruise. Before altering the drag polar or propeller efficiency, mixture and fuel-flow modeling should be investigated.

## Likely discrepancy sources

1. **Mixture setting.** The engine deck maps power to fuel flow without a mixture input. Full-rich and leaned cruise operation can have similar power but materially different fuel flow.
2. **Climb drag and propeller performance.** The drag polar is treated as configuration-independent and the propeller table is interpolated from idealized coefficient data. Cooling drag, trim drag, surface condition, and off-design blade performance can all reduce actual climb excess power.
3. **Aircraft weight uncertainty.** The simulation uses the report values: 1,100-lb empty weight, 270-lb pilot, and fuel at 6.008 lb/gal. Any unreported equipment, baggage, or oil would reduce climb rate.
4. **Atmospheric variation.** A single +2.5 °C ISA offset and leg-average along-track winds cannot reproduce turbulence, vertical air motion, or short-duration wind changes.
5. **Flight-path geometry.** The planned model follows straight waypoint legs. The test includes runway alignment, the KKIC touch-and-go turn, and an extended KSBP terminal path.
6. **Instrumentation and phase selection.** Fuel remaining is quantized, vertical speed is filtered, and the pressure/indicated altitude distinction depends on the altimeter setting. Median phase statistics reduce but do not remove these effects.

## Recommended next steps

- Add mixture state or calibrate a fuel-flow correction using several independent steady cruise points, not the total mission burn.
- Validate climb with additional flights at known weight and repeat the 95/115-KIAS schedule in both directions.
- Replace scalar \(GS-TAS\) wind with a horizontal wind vector derived from heading, track, TAS, and GS.
- Add explicit takeoff, approach, and maneuver segments if total block or airborne time is the desired prediction. Keep the direct-route result as the baseline so route geometry is not mistaken for an aerodynamic calibration.
- Plot residuals against altitude, MAP, RPM, and advance ratio to determine whether errors are systematic or confined to certain propeller operating regions.
