function cfg = rv7_config()
%RV7_CONFIG Inputs for the KSBP-KKIC-KSBP mission analysis.
% Keep all assumptions in this one file so trade studies are easy.

root = fileparts(mfilename('fullpath'));
cfg.flightDataFile = fullfile(root,'data','aquisicao.mat');
cfg.figureFolder = fullfile(root,'figures');
cfg.resultFolder = fullfile(root,'results');

%% Aircraft and loading
cfg.wingArea_ft2 = 121;
cfg.emptyWeight_lb = 1100;
cfg.pilotWeight_lb = 270;
cfg.initialFuel_gal = 40;
cfg.fuelDensity_lb_gal = 6.008;
cfg.CD = @(CL) 0.024292 + 1.6647e-9.*CL + 0.071696.*CL.^2;

%% Atmosphere and numerical settings
cfg.altimeter_inHg = 30.03;
cfg.deltaISA_C = 2.5;       % Approximate offset observed in the flight data
cfg.inductionLoss_inHg = 0.65;
cfg.dt_s = 5;

%% Assigned operating schedule
cfg.northCruiseAltitude_ft = 8500; % indicated altitude
cfg.southCruiseAltitude_ft = 7500; % indicated altitude
cfg.crepeAltitude_ft = 3500;       % indicated altitude
cfg.WOTclimbTime_s = 120;
cfg.WOTclimbKIAS = 95;
cfg.normalClimbKIAS = 115;
cfg.normalClimbMAP_inHg = 23;
cfg.cruiseMAP_inHg = 20;
cfg.descentMAP_inHg = 17;

% MAP by itself does not define a descent operating point. 133 KIAS is
% used because it is the stable value observed during both test descents.
cfg.descentKIAS = 133;

%% Route
% Coordinates are decimal degrees. PRB is the VORTAC, not the airport.
cfg.routeName = ["KSBP";"DOBRA";"PRB";"BONIT";"KKIC"; ...
                 "BONIT";"PRB";"CREPE";"KSBP"];
cfg.routeLat_deg = [35.236833;35.298731;35.672464;35.789025;36.228417; ...
                    35.789025;35.672464;35.364144;35.236833];
cfg.routeLon_deg = [-120.641861;-120.748947;-120.627106;-120.637114;-121.121306; ...
                    -120.637114;-120.627106;-120.864408;-120.641861];
cfg.routeAltitude_ft = [212;NaN;NaN;NaN;370;NaN;NaN;3500;212];

% Median (ground speed - true airspeed) measured on each test-flight leg.
% Positive values are tailwind. Run both measured-wind and still-air cases.
cfg.legWind_kt = [7.9;10.4;9.3;7.0;-2.9;-9.9;-11.7;-5.3];

%% Plot style
cfg.color.flight = [0.12 0.19 0.29];
cfg.color.model = [0.00 0.45 0.70];
cfg.color.still = [0.93 0.53 0.18];
cfg.color.fuel = [0.00 0.62 0.45];
cfg.color.map = [0.80 0.20 0.22];
cfg.color.gray = [0.45 0.48 0.52];
end
