function flight = load_rv7_flight_data(fileName,cfg)
%LOAD_RV7_FLIGHT_DATA Read and reduce the Dynon acquisition structure.

raw = load(fileName);
assert(isfield(raw,'aquisicao'), ...
    'Expected a variable named aquisicao in %s.',fileName);
C = raw.aquisicao.Calculadas;
names = string(C.nome(:));

% Read only the channels needed by this analysis.
flight.time_s = getChannel(C,names,"Session Time");
flight.latitude_deg = getChannel(C,names,"Latitude");
flight.longitude_deg = getChannel(C,names,"Longitude");
flight.pressureAltitude_ft = getChannel(C,names,"Pressure Altitude");
flight.IAS_kt = getChannel(C,names,"Indicated Airspeed");
flight.TAS_kt = getChannel(C,names,"True Airspeed");
flight.GS_kt = getChannel(C,names,"Ground Speed");
flight.verticalSpeed_fpm = getChannel(C,names,"Vertical Speed");
flight.MAP_inHg = getChannel(C,names,"Manifold Pressure");
flight.RPM = getChannel(C,names,"RPM L");
flight.fuelFlow_gph = getChannel(C,names,"Fuel Flow 1");
flight.fuelRemaining_gal = getChannel(C,names,"Fuel Remaining");
flight.OAT_C = getChannel(C,names,"OAT");
flight.barometer_inHg = getChannel(C,names,"Barometer Setting");
flight.roll_deg = getChannel(C,names,"Roll");

% The first-to-last sustained GS > 35 kt interval exactly captures the
% airborne portion, including the KKIC touch-and-go.
airborne = flight.GS_kt > 35 & flight.TAS_kt > 40;
i0 = find(airborne,1,'first');
i1 = find(airborne,1,'last');
assert(~isempty(i0), 'No airborne interval was found in the data.');

fields = fieldnames(flight);
for k = 1:numel(fields)
    value = flight.(fields{k});
    if isnumeric(value) && numel(value) == numel(airborne)
        flight.(fields{k}) = value(i0:i1);
    end
end
flight.time_s = flight.time_s - flight.time_s(1);

% Convert pressure altitude to indicated altitude using the recorded
% altimeter setting. This makes the 8,500/7,500/3,500-ft targets visible.
flight.altitude_ft = flight.pressureAltitude_ft + ...
    (flight.barometer_inHg - 29.92).*1000;
flight.distance_nm = cumtrapz(flight.time_s,flight.GS_kt)./3600;
flight.windAlong_kt = flight.GS_kt - flight.TAS_kt;

% Locate route events sequentially. A time window prevents repeated
% waypoints (BONIT, PRB, and KSBP) from being matched to the wrong pass.
route = buildRoute(cfg);
nEvent = numel(cfg.routeName);
eventTime = zeros(nEvent,1);
eventIndex = ones(nEvent,1);
eventMiss = zeros(nEvent,1);
eventIndex(end) = numel(flight.time_s);
eventTime(end) = flight.time_s(end);

for k = 2:nEvent-1
    expectedTime = flight.time_s(end)*route.cumulative_nm(k)/route.total_nm;
    candidate = find(abs(flight.time_s-expectedTime) <= 8*60 & ...
        flight.latitude_deg > 0 & flight.longitude_deg < 0);
    d = greatCircleNm(flight.latitude_deg(candidate), ...
        flight.longitude_deg(candidate),cfg.routeLat_deg(k),cfg.routeLon_deg(k));
    [eventMiss(k),j] = min(d);
    eventIndex(k) = candidate(j);
    eventTime(k) = flight.time_s(eventIndex(k));
end

flight.events = table(cfg.routeName,eventTime,eventIndex,eventMiss, ...
    flight.altitude_ft(eventIndex),flight.fuelRemaining_gal(eventIndex), ...
    'VariableNames',{'Waypoint','Time_s','Index','MissDistance_nm', ...
                     'Altitude_ft','FuelRemaining_gal'});

% Build a leg-by-leg test-flight table.
flight.legs = table(cfg.routeName(1:end-1)+"-"+cfg.routeName(2:end), ...
    diff(eventTime)./60,diff(flight.distance_nm(eventIndex)), ...
    -diff(flight.fuelRemaining_gal(eventIndex)),zeros(nEvent-1,1), ...
    'VariableNames',{'Leg','Time_min','TrackDistance_nm','FuelBurn_gal', ...
                     'MedianWind_kt'});
for k = 1:nEvent-1
    ii = eventIndex(k):eventIndex(k+1);
    clean = flight.TAS_kt(ii)>40 & abs(flight.roll_deg(ii))<10;
    flight.legs.MedianWind_kt(k) = median(flight.windAlong_kt(ii(clean)),'omitnan');
end
end


function x = getChannel(C,names,wanted)
idx = find(strcmpi(strtrim(names),wanted),1);
assert(~isempty(idx),'Required channel "%s" was not found.',wanted);
if iscell(C.dados)
    x = double(C.dados{idx}(:));
else
    x = double(C.dados(:,idx));
end
end


function route = buildRoute(cfg)
route.leg_nm = greatCircleNm(cfg.routeLat_deg(1:end-1), ...
    cfg.routeLon_deg(1:end-1),cfg.routeLat_deg(2:end),cfg.routeLon_deg(2:end));
route.cumulative_nm = [0;cumsum(route.leg_nm)];
route.total_nm = route.cumulative_nm(end);
end


function d_nm = greatCircleNm(lat1,lon1,lat2,lon2)
lat1 = deg2rad(lat1); lon1 = deg2rad(lon1);
lat2 = deg2rad(lat2); lon2 = deg2rad(lon2);
a = sin((lat2-lat1)./2).^2 + cos(lat1).*cos(lat2).*sin((lon2-lon1)./2).^2;
d_nm = 3440.065.*2.*asin(min(1,sqrt(a)));
end
