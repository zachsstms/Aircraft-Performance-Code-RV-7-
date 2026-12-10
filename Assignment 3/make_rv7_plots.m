function make_rv7_plots(flight,sim,stillAir,summary,legs,cfg)
%MAKE_RV7_PLOTS Create report-ready mission and validation figures.

if ~exist(cfg.figureFolder,'dir'), mkdir(cfg.figureFolder); end
set(groot,'defaultAxesFontName','Arial');
set(groot,'defaultAxesFontSize',10.5);
set(groot,'defaultLineLineWidth',1.6);

H = sim.history;
Hs = stillAir.history;

%% 1. Route overview
lat0 = mean(cfg.routeLat_deg);
lon0 = mean(cfg.routeLon_deg);
toXY = @(lat,lon) deal((lon-lon0).*60.*cosd(lat0),(lat-lat0).*60);
[xFlight,yFlight] = toXY(flight.latitude_deg,flight.longitude_deg);
[xRoute,yRoute] = toXY(cfg.routeLat_deg,cfg.routeLon_deg);
skip = 1:80:numel(flight.time_s);

f = figure('Color','w','Position',[80 80 980 680]);
scatter(xFlight(skip),yFlight(skip),13,flight.altitude_ft(skip),'filled', ...
    'MarkerFaceAlpha',0.72); hold on
plot(xRoute,yRoute,'--','Color',[0.12 0.12 0.12],'LineWidth',1.5)
scatter(xRoute,yRoute,52,'w','filled','MarkerEdgeColor',[0.08 0.08 0.08], ...
    'LineWidth',1.1)
[uniqueName,ia] = unique(cfg.routeName,'stable'); %#ok<ASGLU>
for k = reshape(ia,1,[])
    text(xRoute(k)+0.8,yRoute(k)+0.5,cfg.routeName(k),'FontWeight','bold', ...
        'FontSize',9,'Color',[0.08 0.08 0.08]);
end
axis equal; grid on; box on
xlabel('East-west offset (nmi)'); ylabel('North-south offset (nmi)')
title('RV-7A mission route and recorded flight track','FontWeight','bold')
subtitle(sprintf('Recorded track %.1f nmi; planned great-circle route %.1f nmi', ...
    flight.distance_nm(end),sim.route.total_nm))
cb = colorbar; cb.Label.String = 'Indicated altitude (ft)';
colormap(turbo)
legend('Flight-test track','Planned route','Waypoints','Location','southwest')
exportgraphics(f,fullfile(cfg.figureFolder,'01_route_overview.png'),'Resolution',300)

%% 2. Mission histories
f = figure('Color','w','Position',[60 40 1080 820]);
tiledlayout(4,1,'TileSpacing','compact','Padding','compact')

nexttile
plot(flight.time_s/60,flight.altitude_ft,'Color',cfg.color.flight); hold on
plot(H.Time_s/60,H.Altitude_ft,'Color',cfg.color.model)
plot(Hs.Time_s/60,Hs.Altitude_ft,'--','Color',cfg.color.still)
ylabel('Altitude (ft)'); grid on; box on
title('Mission history: flight test and physics-based model','FontWeight','bold')
legend('Flight test','Model + measured wind','Still-air model', ...
    'Location','best','NumColumns',3)

nexttile
plot(flight.time_s/60,flight.IAS_kt,'Color',cfg.color.flight); hold on
plot(flight.time_s/60,flight.GS_kt,':','Color',cfg.color.gray)
plot(H.Time_s/60,H.IAS_kt,'Color',cfg.color.model)
plot(H.Time_s/60,H.GS_kt,'--','Color',cfg.color.model)
ylabel('Speed (kt)'); grid on; box on
legend('Flight IAS','Flight GS','Model IAS','Model GS','Location','best','NumColumns',4)

nexttile
plot(flight.time_s/60,movmedian(flight.MAP_inHg,81),'Color',cfg.color.flight); hold on
stairs(H.Time_s/60,H.MAP_inHg,'Color',cfg.color.map)
ylabel('MAP (inHg)'); ylim([10 31]); grid on; box on
legend('Flight test','Model command','Location','best')

nexttile
plot(flight.time_s/60,flight.fuelRemaining_gal,'Color',cfg.color.flight); hold on
plot(H.Time_s/60,H.Fuel_gal,'Color',cfg.color.fuel)
plot(Hs.Time_s/60,Hs.Fuel_gal,'--','Color',cfg.color.still)
xlabel('Airborne time (min)'); ylabel('Fuel remaining (US gal)')
grid on; box on
legend('Flight test','Model + measured wind','Still-air model','Location','best')
exportgraphics(f,fullfile(cfg.figureFolder,'02_mission_histories.png'),'Resolution',300)

%% 3. Performance along the route
f = figure('Color','w','Position',[60 40 1080 800]);
tiledlayout(2,2,'TileSpacing','compact','Padding','compact')

nexttile
plot(flight.distance_nm,flight.altitude_ft,'Color',cfg.color.flight); hold on
plot(H.Distance_nm,H.Altitude_ft,'Color',cfg.color.model)
xlabel('Distance traveled (nmi)'); ylabel('Altitude (ft)'); grid on; box on
title('Vertical profile')
legend('Flight-test track distance','Model planned distance','Location','best')

nexttile
flightROC = movmedian(flight.verticalSpeed_fpm,321);
plot(flight.distance_nm,flightROC,'Color',cfg.color.flight); hold on
plot(H.Distance_nm,H.ROC_fpm,'Color',cfg.color.model)
yline(0,'k:'); xlabel('Distance traveled (nmi)'); ylabel('Vertical speed (ft/min)')
grid on; box on; title('Climb and descent performance')

nexttile
plot(flight.time_s/60,movmedian(flight.fuelFlow_gph,481),'Color',cfg.color.flight); hold on
plot(H.Time_s/60,H.FuelFlow_gph,'Color',cfg.color.fuel)
xlabel('Airborne time (min)'); ylabel('Fuel flow (US gal/hr)')
grid on; box on; title('Fuel-flow prediction')
legend('Flight test, 30-s median','Model','Location','best')

nexttile
plot(flight.time_s/60,movmedian(flight.windAlong_kt,481),'Color',cfg.color.flight); hold on
stairs(H.Time_s/60,H.Wind_kt,'Color',cfg.color.model)
yline(0,'k:'); xlabel('Airborne time (min)'); ylabel('GS - TAS (kt)')
grid on; box on; title('Along-track wind used by wind-corrected model')
legend('Flight test, 30-s median','Legwise model input','Location','best')
exportgraphics(f,fullfile(cfg.figureFolder,'03_performance_comparison.png'),'Resolution',300)

%% 4. Error summary
f = figure('Color','w','Position',[120 100 940 520]);
metricCategory = categorical(summary.Metric,flip(summary.Metric));
b = barh(metricCategory,summary.Error_percent, ...
    'FaceColor',cfg.color.model,'EdgeColor','none'); hold on
xline(0,'k-','LineWidth',1); grid on; box on
xlabel('Model error relative to flight test (%)')
title('Model validation summary','FontWeight','bold')
for k = 1:height(summary)
    x = summary.Error_percent(k);
    align = 'left'; offset = 0.8;
    text(x+offset,b.YEndPoints(k),sprintf('%+.1f%%',x),'HorizontalAlignment',align, ...
        'VerticalAlignment','middle','FontWeight','bold')
end
exportgraphics(f,fullfile(cfg.figureFolder,'04_model_error_summary.png'),'Resolution',300)

%% 5. Leg-level comparison
f = figure('Color','w','Position',[80 60 1080 720]);
tiledlayout(2,1,'TileSpacing','compact','Padding','compact')
nexttile
bar(categorical(legs.Leg,legs.Leg),[legs.FlightTime_min legs.ModelTime_min])
ylabel('Time (min)'); grid on; box on; title('Time by route leg')
legend('Flight test','Model','Location','northwest','NumColumns',2)
nexttile
bar(categorical(legs.Leg,legs.Leg), ...
    [legs.PlannedDistance_nm legs.FlightTrackDistance_nm])
ylabel('Distance (nmi)'); grid on; box on; title('Planned versus recorded track distance')
legend('Planned great-circle leg','Recorded track','Location','northwest','NumColumns',2)
exportgraphics(f,fullfile(cfg.figureFolder,'05_leg_comparison.png'),'Resolution',300)
end
