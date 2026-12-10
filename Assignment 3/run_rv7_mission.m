%% RV-7A KSBP-KKIC-KSBP mission analysis
% This script runs the assigned mission, compares it with the flight test,
% writes numerical tables, and exports report-ready figures.

clear; close all; clc
root = fileparts(mfilename('fullpath'));
addpath(root)

cfg = rv7_config();
if ~exist(cfg.resultFolder,'dir'), mkdir(cfg.resultFolder); end

fprintf('Loading and reducing flight-test data...\n')
flight = load_rv7_flight_data(cfg.flightDataFile,cfg);

fprintf('Running measured-wind mission model...\n')
sim = simulate_rv7_mission(cfg,true);

fprintf('Running still-air reference case...\n')
stillAir = simulate_rv7_mission(cfg,false);

[summary,legs] = build_comparison_tables(flight,sim,cfg);
writetable(summary,fullfile(cfg.resultFolder,'mission_summary.csv'))
writetable(legs,fullfile(cfg.resultFolder,'leg_comparison.csv'))
save(fullfile(cfg.resultFolder,'rv7_mission_results.mat'), ...
    'flight','sim','stillAir','summary','legs','cfg')

fprintf('Creating figures...\n')
make_rv7_plots(flight,sim,stillAir,summary,legs,cfg)

fprintf('\nMISSION RESULTS\n')
fprintf('  Planned route distance:       %6.1f nmi\n',sim.route.total_nm)
fprintf('  Recorded flight-track length: %6.1f nmi\n',flight.distance_nm(end))
fprintf('  Flight-test airborne time:    %6.1f min\n',flight.time_s(end)/60)
fprintf('  Modeled airborne time:        %6.1f min\n',sim.totalTime_s/60)
fprintf('  Flight-data airborne burn:    %6.2f US gal\n', ...
    flight.fuelRemaining_gal(1)-flight.fuelRemaining_gal(end))
fprintf('  Dispatch-to-landing burn:     %6.2f US gal\n', ...
    cfg.initialFuel_gal-flight.fuelRemaining_gal(end))
fprintf('  Modeled fuel burn:            %6.2f US gal\n',sim.totalFuelBurn_gal)
fprintf('  Modeled fuel remaining:       %6.2f US gal\n',sim.finalFuel_gal)
fprintf('\n')
disp(summary)
fprintf('Figures: %s\n',cfg.figureFolder)
fprintf('Tables:  %s\n',cfg.resultFolder)
