%% =========================================================================
%  FALLA TRIFÁSICA EN EL TIEMPO: DEL CÁLCULO EN P.U. A SIMULINK
%  Curso MATLAB para Sistemas Eléctricos de Potencia | CENACE
%
%  El mismo sistema del módulo 03 (red de 1000 MVA, T1 de 500 kVA y dos
%  motores de 100 HP), ahora en el tiempo y no en fasores.
%
%  Qué hace:
%    1. Toma los datos del módulo 03
%    2. Los pasa a ohms y henrys, que es lo que piden los bloques de Simscape
%    3. Simula la falla con paso fijo, igual que el powergui en modo discreto
%    4. Mide la corriente con Fourier (fasor de un ciclo) y el pico
%    5. Compara contra los 12.84 kA del cálculo en p.u. y contra la IEC 60909
%    6. Si ya corriste el modelo de Simulink, compara también su resultado
%    7. Grafica las tres fases
%
%  Corre en MATLAB y en GNU Octave. No necesita Simulink.
% =========================================================================
clc; close all;
clearvars -except out      % out guarda el resultado de Simulink, si ya corriste el modelo

%% 1. DATOS DEL SISTEMA (los mismos del módulo 03)
f       = 60;            % frecuencia [Hz]
Scc_red = 1000;          % cortocircuito de la red en 23 kV [MVA]
V_red   = 23;            % [kV]
S_T1    = 0.5;           % T1 de 500 kVA [MVA]
Z_T1    = 5;             % impedancia de T1 [%]
V_bus   = 0.48;          % bus de la falla [kV]
P_mot   = 0.1;           % cada motor de 100 HP ≈ 0.1 MVA
X_mot   = 25;            % reactancia subtransitoria del motor [%]
Z_cab   = (0.177 + 0.171i) * 100/1000;   % cable de 100 m [ohm]

XR_red = Inf;            % X/R de la red      (Inf = reactancia pura, como la lámina)
XR_T1  = Inf;            % X/R del transformador
Ron    = 1e-5;           % resistencia del bloque Three-Phase Fault [ohm]

% Impedancia compleja a partir de su magnitud y su X/R (XR = Inf da j*Zmag)
conImpedancia = @(Zmag, XR) Zmag * exp(1i*atan(XR));

%% 2. DE P.U. A OHMS Y HENRYS (referido a 0.48 kV)
w     = 2*pi*f;
Zb    = V_bus^2 / 100;                               % base del bus con 100 MVA [ohm]
Z_red = conImpedancia(Zb * 100/Scc_red, XR_red);     % red vista desde 0.48 kV [ohm]
Z_tr  = conImpedancia(Zb * (Z_T1/100) * 100/S_T1, XR_T1);
Z_m   = Z_cab + 1i * (X_mot/100) * V_bus^2/P_mot;    % cable + motor [ohm]

ramas = [Z_red + Z_tr, Z_m, Z_m];                    % las tres fuentes que alimentan la falla
R = max(real(ramas), 0);  L = imag(ramas)/w;        % lo que se escribe en los bloques
nombres = {'Red + T1', 'Motor 1', 'Motor 2'};

fprintf('PARÁMETROS PARA LOS BLOQUES (referidos a 0.48 kV)\n');
for k = 1:3
    fprintf('  %-9s R = %8.5f ohm   L = %8.4f mH\n', nombres{k}, R(k), L(k)*1e3);
end

Zth   = 1 / sum(1 ./ ramas) + Ron;                   % Thévenin en el bus, más la resistencia de la falla
E     = V_bus*1e3 / sqrt(3);                         % tensión de fase prefalla [V rms]
Icc   = E / abs(Zth) / 1e3;                          % corriente simétrica [kA]
XR    = imag(Zth) / max(real(Zth), eps);
kappa = 1.02 + 0.98*exp(-3/XR);                      % IEC 60909-0
ip    = kappa * sqrt(2) * Icc;
fprintf('\n  Zth = %.5f + j%.5f ohm   X/R = %.1f\n', real(Zth), imag(Zth), XR);
fprintf('  Icc fasorial = %.2f kA   ip IEC = %.2f kA (kappa = %.3f)\n\n', Icc, ip, kappa);

%% 3. SIMULACIÓN CON PASO FIJO (regla trapezoidal, como el powergui discreto)
Ts    = 50e-6;                          % paso de integración [s]
alfa  = 0;                              % ángulo de la tensión de la fase A al fallar [°]
nf    = round((2/f + alfa/360/f) / Ts); % la falla cae en una muestra, como en Simulink
tf    = nf*Ts;                          % instante de la falla [s]
t     = 0:Ts:tf + 8/f;                  % 2 ciclos antes y 8 después
fase  = [0 -120 120] * pi/180;          % fases A, B, C
e     = sqrt(2)*E * sin(w*t' + fase);   % tensión de cada fuente [V], una columna por fase

a  = 2*L(:)/Ts;  Rk = R(:);             % una fila por rama
x  = zeros(3, 3);                       % corriente de cada rama (fila) en cada fase (columna) [A]
i  = zeros(numel(t), 3);                % corriente total en la falla, por fase [A]
v0 = zeros(1, 3);                       % tensión del bus en falla = Ron * corriente total
for n = nf+2 : numel(t)                 % nf+1 es la muestra de t = tf, con corriente cero
    c  = ((a - Rk).*x + e(n,:) + e(n-1,:) - v0) ./ (a + Rk);
    v1 = Ron*sum(c, 1) / (1 + Ron*sum(1 ./ (a + Rk)));
    x  = c - v1 ./ (a + Rk);
    i(n,:) = sum(x, 1);
    v0 = v1;
end
i = i / 1e3;                            % [kA]

%% 4. LECTURA COMO LA HARÍA UN RELEVADOR: FASOR DE UN CICLO Y PICO
N   = round(1/f/Ts);                    % muestras por ciclo
ult = numel(t)-N+1 : numel(t);          % el último ciclo
for p = 1:3
    X(p) = 2/N * sum(i(ult,p) .* exp(-1i*w*t(ult)'));   % DFT de la fundamental
end
Irms = abs(X) / sqrt(2);                % magnitud del fasor [kA rms]
[pico, fp] = max(max(abs(i)));
fprintf('SIMULACIÓN  Ts = %g us (%d puntos por ciclo), falla con alfa = %g°\n', Ts*1e6, N, alfa);
fprintf('  Fase      A        B        C\n');
fprintf('  Irms  %8.2f %8.2f %8.2f kA   (Fourier del último ciclo)\n', Irms);
fases = 'ABC';
fprintf('  Pico máximo %.2f kA en la fase %s\n', pico, fases(fp));

%% 5. COMPARACIÓN
fprintf('\nCOMPARACIÓN\n');
fprintf('  Módulo 03 (p.u.)      12.84 kA\n');
fprintf('  Fasor de este script  %5.2f kA   diferencia %+.2f %%\n', Icc, (Icc/12.84 - 1)*100);
fprintf('  Simulación (fase A)   %5.2f kA   diferencia %+.2f %%\n', Irms(1), (Irms(1)/Icc - 1)*100);
fprintf('  Pico simulado         %5.2f kA   contra ip IEC %.2f kA\n', pico, ip);

%% 6. SI YA CORRISTE EL MODELO DE SIMULINK
% En el modelo, guarda la corriente de la falla con un bloque To Workspace
% llamado Iabc (formato Timeseries) y corre este script después.
if exist('out', 'var')
    try
        Isl = out.Iabc.Data / 1e3;  tsl = out.Iabc.Time;
        Nsl = round(1/f/mean(diff(tsl)));
        u   = numel(tsl)-Nsl+1 : numel(tsl);
        Xsl = 2/Nsl * sum(Isl(u,1) .* exp(-1i*w*tsl(u)));
        fprintf('  Simulink (fase A)     %5.2f kA   diferencia %+.2f %%\n', ...
            abs(Xsl)/sqrt(2), (abs(Xsl)/sqrt(2)/Icc - 1)*100);
        fprintf('  Pico en Simulink      %5.2f kA\n', max(abs(Isl(:))));
    catch
        disp('  Hay una variable out, pero sin out.Iabc: revisa el nombre del bloque To Workspace.');
    end
end

%% 7. GRÁFICA
figure('Color', 'w', 'Name', 'Falla trifásica en el tiempo');
plot(t*1e3, i, 'LineWidth', 1.3); hold on; grid on;
plot([tf tf]*1e3, [-1 1]*1.1*pico, 'k--');
yline_ = @(y) plot(t([1 end])*1e3, [y y], ':', 'Color', [.4 .4 .4]);
yline_(sqrt(2)*Icc); yline_(-sqrt(2)*Icc);
xlabel('Tiempo [ms]'); ylabel('Corriente en la falla [kA]');
title(sprintf('Falla 3F en 0.48 kV: %.2f kA rms, pico %.2f kA', Irms(1), pico));
legend('Fase A', 'Fase B', 'Fase C', 'Instante de la falla', 'Location', 'southeast');
