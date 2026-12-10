function sim = simulate_rv7_mission(cfg,useMeasuredWind)
%SIMULATE_RV7_MISSION Time-march the assigned RV-7A mission.
% The engine and fixed-pitch propeller are solved at every time step.

if nargin < 2
    useMeasuredWind = true;
end

route.leg_nm = greatCircleNm(cfg.routeLat_deg(1:end-1), ...
    cfg.routeLon_deg(1:end-1),cfg.routeLat_deg(2:end),cfg.routeLon_deg(2:end));
route.cumulative_nm = [0;cumsum(route.leg_nm)];
route.total_nm = route.cumulative_nm(end);

% All propulsion calculations use pressure altitude. Plotting and mission
% targets use indicated altitude.
altCorrection_ft = (cfg.altimeter_inHg-29.92)*1000;
northPA_ft = cfg.northCruiseAltitude_ft-altCorrection_ft;
southPA_ft = cfg.southCruiseAltitude_ft-altCorrection_ft;
crepePA_ft = cfg.crepeAltitude_ft-altCorrection_ft;
ksbpPA_ft = cfg.routeAltitude_ft(1)-altCorrection_ft;
kkicPA_ft = cfg.routeAltitude_ft(5)-altCorrection_ft;

initialWeight_lb = cfg.emptyWeight_lb + cfg.pilotWeight_lb + ...
    cfg.initialFuel_gal*cfg.fuelDensity_lb_gal;
windForTOD = 0;
if useMeasuredWind
    windForTOD = cfg.legWind_kt(7);
end
[descentDistance_nm,estimatedROD_fpm] = estimateReturnTOD( ...
    initialWeight_lb,windForTOD,southPA_ft,crepePA_ft,cfg);
returnTOD_nm = route.cumulative_nm(8)-descentDistance_nm;

% Preallocate enough room for a 100-minute mission.
nMax = ceil(100*60/cfg.dt_s)+1;
time_s = nan(nMax,1); distance_nm = nan(nMax,1);
altitude_ft = nan(nMax,1); pressureAltitude_ft = nan(nMax,1);
IAS_kt = nan(nMax,1); TAS_kt = nan(nMax,1); GS_kt = nan(nMax,1);
MAP_inHg = nan(nMax,1); RPM = nan(nMax,1); ROC_fpm = nan(nMax,1);
fuel_gal = nan(nMax,1); fuelFlow_gph = nan(nMax,1);
weight_lb = nan(nMax,1); thrust_lb = nan(nMax,1); drag_lb = nan(nMax,1);
power_hp = nan(nMax,1); eta = nan(nMax,1); wind_kt = nan(nMax,1);
latitude_deg = nan(nMax,1); longitude_deg = nan(nMax,1);
phase = strings(nMax,1);

t = 0; s = 0; h = ksbpPA_ft; fuel = cfg.initialFuel_gal;
timeAfterKKIC_s = 0; passedKKIC = false; previousS = -inf;
trimCache = containers.Map('KeyType','char','ValueType','any');

for n = 1:nMax
    leg = find(s < route.cumulative_nm(2:end),1,'first');
    if isempty(leg), leg = numel(route.leg_nm); end
    thisWind_kt = 0;
    if useMeasuredWind, thisWind_kt = cfg.legWind_kt(leg); end
    W = cfg.emptyWeight_lb + cfg.pilotWeight_lb + ...
        fuel*cfg.fuelDensity_lb_gal;

    if s < route.cumulative_nm(5) % Northbound through KKIC
        if t < cfg.WOTclimbTime_s && h < northPA_ft
            thisPhase = "WOT climb north";
            thisMAP = availableWOTmap(h,cfg);
            cond = performanceAtKIAS(cfg.WOTclimbKIAS,thisMAP,h,W,cfg);
        elseif h < northPA_ft && s < route.cumulative_nm(4)
            thisPhase = "23 inHg climb north";
            thisMAP = min(cfg.normalClimbMAP_inHg,availableWOTmap(h,cfg));
            cond = performanceAtKIAS(cfg.normalClimbKIAS,thisMAP,h,W,cfg);
        elseif s < route.cumulative_nm(4)
            thisPhase = "20 inHg cruise north";
            h = northPA_ft;
            thisMAP = cfg.cruiseMAP_inHg;
            key = sprintf('north_%d',round(W/5));
            if isKey(trimCache,key)
                cond = trimCache(key);
            else
                cond = levelCondition(thisMAP,h,W,cfg,153);
                trimCache(key) = cond;
            end
        else
            thisPhase = "17 inHg descent to KKIC";
            thisMAP = cfg.descentMAP_inHg;
            cond = performanceAtKIAS(cfg.descentKIAS,thisMAP,h,W,cfg);
        end
    else % Southbound after the touch-and-go
        if ~passedKKIC
            passedKKIC = true;
            h = kkicPA_ft;
            timeAfterKKIC_s = 0;
        end

        if s >= route.cumulative_nm(8)
            if previousS < route.cumulative_nm(8)
                h = crepePA_ft; % Enforce the assigned CREPE crossing altitude.
            end
            thisPhase = "17 inHg final descent";
            thisMAP = cfg.descentMAP_inHg;
            cond = performanceAtKIAS(cfg.descentKIAS,thisMAP,h,W,cfg);
        elseif s >= returnTOD_nm
            thisPhase = "17 inHg descent to CREPE";
            thisMAP = cfg.descentMAP_inHg;
            cond = performanceAtKIAS(cfg.descentKIAS,thisMAP,h,W,cfg);
        elseif timeAfterKKIC_s < cfg.WOTclimbTime_s && h < southPA_ft
            thisPhase = "WOT climb south";
            thisMAP = availableWOTmap(h,cfg);
            cond = performanceAtKIAS(cfg.WOTclimbKIAS,thisMAP,h,W,cfg);
        elseif h < southPA_ft
            thisPhase = "23 inHg climb south";
            thisMAP = min(cfg.normalClimbMAP_inHg,availableWOTmap(h,cfg));
            cond = performanceAtKIAS(cfg.normalClimbKIAS,thisMAP,h,W,cfg);
        else
            thisPhase = "20 inHg cruise south";
            h = southPA_ft;
            thisMAP = cfg.cruiseMAP_inHg;
            key = sprintf('south_%d',round(W/5));
            if isKey(trimCache,key)
                cond = trimCache(key);
            else
                cond = levelCondition(thisMAP,h,W,cfg,150);
                trimCache(key) = cond;
            end
        end
    end

    thisGS_kt = max(30,cond.TAS_kt+thisWind_kt);
    latitude = interp1(route.cumulative_nm,cfg.routeLat_deg,s,'linear');
    longitude = interp1(route.cumulative_nm,cfg.routeLon_deg,s,'linear');

    time_s(n) = t; distance_nm(n) = s;
    altitude_ft(n) = h+altCorrection_ft;
    pressureAltitude_ft(n) = h;
    IAS_kt(n) = cond.IAS_kt; TAS_kt(n) = cond.TAS_kt; GS_kt(n) = thisGS_kt;
    MAP_inHg(n) = thisMAP; RPM(n) = cond.RPM; ROC_fpm(n) = cond.ROC_fpm;
    fuel_gal(n) = fuel; fuelFlow_gph(n) = cond.fuelFlow_gph;
    weight_lb(n) = W; thrust_lb(n) = cond.thrust_lb; drag_lb(n) = cond.drag_lb;
    power_hp(n) = cond.power_hp; eta(n) = cond.eta; wind_kt(n) = thisWind_kt;
    latitude_deg(n) = latitude; longitude_deg(n) = longitude;
    phase(n) = thisPhase;

    % Advance the state.
    dh = cond.ROC_fpm*cfg.dt_s/60;
    if contains(thisPhase,"climb north")
        h = min(northPA_ft,h+dh);
    elseif contains(thisPhase,"climb south")
        h = min(southPA_ft,h+dh);
    elseif thisPhase == "17 inHg descent to KKIC"
        h = max(kkicPA_ft,h+dh);
    elseif thisPhase == "17 inHg final descent"
        h = max(ksbpPA_ft,h+dh);
    else
        h = max(0,h+dh);
    end
    previousS = s;
    s = s+thisGS_kt*cfg.dt_s/3600;
    fuel = fuel-cond.fuelFlow_gph*cfg.dt_s/3600;
    t = t+cfg.dt_s;
    if passedKKIC, timeAfterKKIC_s = timeAfterKKIC_s+cfg.dt_s; end

    if s >= route.total_nm, break; end
end

assert(n < nMax,'Mission exceeded the 100-minute allocation.');
keep = 1:n;
sim.history = table(time_s(keep),distance_nm(keep),altitude_ft(keep), ...
    pressureAltitude_ft(keep),IAS_kt(keep),TAS_kt(keep),GS_kt(keep), ...
    MAP_inHg(keep),RPM(keep),ROC_fpm(keep),fuel_gal(keep),fuelFlow_gph(keep), ...
    weight_lb(keep),thrust_lb(keep),drag_lb(keep),power_hp(keep),eta(keep), ...
    wind_kt(keep),latitude_deg(keep),longitude_deg(keep),phase(keep), ...
    'VariableNames',{'Time_s','Distance_nm','Altitude_ft','PressureAltitude_ft', ...
    'IAS_kt','TAS_kt','GS_kt','MAP_inHg','RPM','ROC_fpm','Fuel_gal', ...
    'FuelFlow_gph','Weight_lb','Thrust_lb','Drag_lb','Power_hp','Eta', ...
    'Wind_kt','Latitude_deg','Longitude_deg','Phase'});
sim.route = route;
sim.useMeasuredWind = useMeasuredWind;
sim.returnTOD_nm = returnTOD_nm;
sim.estimatedReturnROD_fpm = estimatedROD_fpm;
sim.arrivalAltitude_ft = h+altCorrection_ft;
sim.totalTime_s = t;
sim.finalFuel_gal = fuel;
sim.totalFuelBurn_gal = cfg.initialFuel_gal-fuel;
end


function cond = performanceAtKIAS(IAS_kt,MAP_inHg,h_ft,W_lb,cfg)
[rho_slug_ft3,tempF] = atmosphere(h_ft,cfg.deltaISA_C);
rho0 = 0.0023769;
TAS_kt = IAS_kt*sqrt(rho0/rho_slug_ft3);
V_ft_s = TAS_kt*1.68781;
q_psf = 0.5*rho_slug_ft3*V_ft_s^2;
CL = W_lb/(q_psf*cfg.wingArea_ft2);
CD = cfg.CD(CL);
drag_lb = q_psf*cfg.wingArea_ft2*CD;
engine = engine_propeller(MAP_inHg,TAS_kt,h_ft,tempF);

cond.IAS_kt = IAS_kt;
cond.TAS_kt = TAS_kt;
cond.thrust_lb = engine.Thrust;
cond.drag_lb = drag_lb;
cond.ROC_fpm = (engine.Thrust-drag_lb)*V_ft_s/W_lb*60;
cond.power_hp = engine.Power;
cond.RPM = engine.RPM;
cond.fuelFlow_gph = engine.FuelConsumption;
cond.eta = engine.Eta;
end


function cond = levelCondition(MAP_inHg,h_ft,W_lb,cfg,TASguess_kt)
% Select the high-speed T-D=0 root, which is the stable cruise solution.
grid = 70:2:190;
balance = arrayfun(@(v) forceBalance(v,MAP_inHg,h_ft,W_lb,cfg),grid);
crossing = find(balance(1:end-1).*balance(2:end)<=0,1,'last');
if isempty(crossing)
    [~,crossing] = min(abs(balance));
    TAS_kt = grid(crossing);
else
    TAS_kt = fzero(@(v) forceBalance(v,MAP_inHg,h_ft,W_lb,cfg), ...
        grid(crossing:crossing+1));
end
[rho,~] = atmosphere(h_ft,cfg.deltaISA_C);
IAS_kt = TAS_kt*sqrt(rho/0.0023769);
cond = performanceAtKIAS(IAS_kt,MAP_inHg,h_ft,W_lb,cfg);
cond.ROC_fpm = 0;
end


function difference_lb = forceBalance(TAS_kt,MAP_inHg,h_ft,W_lb,cfg)
[rho,tempF] = atmosphere(h_ft,cfg.deltaISA_C);
V_ft_s = TAS_kt*1.68781;
q = 0.5*rho*V_ft_s^2;
CL = W_lb/(q*cfg.wingArea_ft2);
drag = q*cfg.wingArea_ft2*cfg.CD(CL);
engine = engine_propeller(MAP_inHg,TAS_kt,h_ft,tempF);
difference_lb = engine.Thrust-drag;
end


function MAP_inHg = availableWOTmap(h_ft,cfg)
delta = (1-6.87535e-6*h_ft)^5.2561;
MAP_inHg = min(29.3,max(13.5,29.92*delta-cfg.inductionLoss_inHg));
end


function [distance_nm,ROD_fpm] = estimateReturnTOD(W_lb,wind_kt,h1_ft,h2_ft,cfg)
c1 = performanceAtKIAS(cfg.descentKIAS,cfg.descentMAP_inHg,h1_ft,W_lb,cfg);
c2 = performanceAtKIAS(cfg.descentKIAS,cfg.descentMAP_inHg,h2_ft,W_lb,cfg);
ROD_fpm = -0.5*(c1.ROC_fpm+c2.ROC_fpm);
GS_kt = 0.5*(c1.TAS_kt+c2.TAS_kt)+wind_kt;
distance_nm = (h1_ft-h2_ft)/ROD_fpm*GS_kt/60;
end


function [rho_slug_ft3,tempF] = atmosphere(h_ft,deltaISA_C)
h_m = h_ft*0.3048;
Tstd_K = 288.15-0.0065*h_m;
P_Pa = 101325*(Tstd_K/288.15)^5.2558797;
Tactual_K = Tstd_K+deltaISA_C;
rho_kg_m3 = P_Pa/(287.05287*Tactual_K);
rho_slug_ft3 = rho_kg_m3/515.378819;
tempF = Tactual_K*9/5-459.67;
end


function d_nm = greatCircleNm(lat1,lon1,lat2,lon2)
lat1 = deg2rad(lat1); lon1 = deg2rad(lon1);
lat2 = deg2rad(lat2); lon2 = deg2rad(lon2);
a = sin((lat2-lat1)./2).^2 + cos(lat1).*cos(lat2).*sin((lon2-lon1)./2).^2;
d_nm = 3440.065.*2.*asin(min(1,sqrt(a)));
end
