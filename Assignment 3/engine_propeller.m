function y = engine_propeller(MAP,TAS,h,temp)
%ENGINE_PROPELLER Trim engine RPM to match propeller power demand.
%   Y = ENGINE_PROPELLER(MAP,TAS,H,TEMP) finds the engine speed (RPM) at
%   which the power delivered by the Lycoming O-360-A engine (see
%   engine_O360.m) equals the power absorbed by the propeller (see
%   propeller.m), for the given manifold pressure, true airspeed, altitude
%   and temperature.
%
%   Inputs:
%       MAP  - Manifold absolute pressure [inHg] (valid range approx. 13.5-32 inHg)
%       TAS  - True airspeed [kts]
%       h    - Pressure altitude [ft]
%       temp - Outside air temperature [deg F]
%
%   Output, Y - struct with fields:
%       Power           - Engine brake power [hp]
%       Thrust          - Propeller thrust [lbf]
%       Eta             - Propeller efficiency [0 to 1]
%       RPM             - Converged engine/prop speed [rpm]
%       FuelConsumption - Fuel consumption [US gal/hr]
%       BSFC            - Brake specific fuel consumption [lb/hr/hp]
%
%   Example:
%       y = engine_propeller(23.25,120,1700,13)

% Iterate on RPM until the engine power output matches the power the
% propeller demands (simple proportional fixed-point search).
error = 10;
rpm = 2500;
k = 1;
while(error > 1 && k < 35)
    [power_eng,consumption] = engine_O360(rpm,MAP,h,temp,0);
    [~, ~, thrust, power_prop, eta] = propeller(rpm,TAS,h,temp,0);
    error = power_eng-power_prop;
    rpm = rpm + 1*error;
%     rpm = min([rpm 3000]);
%     figure (1000)
%     plot(k,rpm,'o');
%     hold on
    k = k + 1;
    error = abs(error);
%     figure (100)
%     plot(power_eng,rpm,'.r'); hold on
%     plot(power_prop,rpm,'.b');
end


y.Power = power_eng;
y.Thrust = thrust;
y.Eta = eta/100;
y.RPM = rpm;
y.FuelConsumption = consumption;
y.BSFC = y.FuelConsumption*6.008/power_eng; % Convert fuel flow from US gal/hr to lb/hr using 6.008 lb/US gal.
end
