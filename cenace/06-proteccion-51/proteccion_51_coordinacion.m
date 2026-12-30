%% =========================================================================
%  PROTECCIÓN DE SOBRECORRIENTE 51 / 51N — CURVAS Y COORDINACIÓN
%  Curso MATLAB para Sistemas Eléctricos de Potencia | CENACE
%
%  Usa las MISMAS corrientes de falla de las sesiones anteriores (12.84 kA)
%  para ajustar y coordinar dos relevadores del transformador T1:
%     R1 = 51/51N en el secundario de T1 (interruptor principal de 0.48 kV)
%     R2 = 50/51  en el primario de T1 (23 kV), respaldo de R1
%
%  Qué hace:
%    1. Calcula, con componentes simétricas, la corriente que pasa por T1
%       (lado 0.48 kV y lado 23 kV) para fallas 3F, 2F y 1F en el bus de 0.48 kV
%    2. Calcula el tiempo de operación de cada relevador (curvas IEC / IEEE)
%    3. Revisa el margen de coordinación entre R1 y R2 en cada falla
%    4. Dibuja las curvas tiempo-corriente (TCC) referidas a 0.48 kV
%    5. Da los puntos de prueba de la curva para la maleta
% =========================================================================
clc; clear; close all;

%% 1. AJUSTES DE LOS RELEVADORES (lo que se cambia en clase)
R1.nombre = 'R1 · 51 secundario T1';
R1.RTC    = 800/5;      % TC 800/5
R1.Is     = 4.5;        % arranque [A sec]  -> 720 A primarios (1.2 × In de T1)
R1.curva  = 'IEC-VI';   % IEC-NI, IEC-VI, IEC-EI, IEEE-MI, IEEE-VI, IEEE-EI
R1.TMS    = 0.10;       % dial (TMS en IEC, TD en IEEE)

R1N.nombre = 'R1 · 51N secundario T1';
R1N.RTC    = 800/5;
R1N.Is     = 1.0;       % arranque [A sec]  -> 160 A primarios
R1N.curva  = 'IEC-NI';
R1N.TMS    = 0.05;

R2.nombre = 'R2 · 51 primario T1';
R2.RTC    = 50/5;       % TC 50/5
R2.Is     = 1.6;        % arranque [A sec]  -> 16 A primarios (1.27 × In de T1)
R2.curva  = 'IEC-VI';
R2.TMS    = 0.45;
R2.I50    = 33;         % instantáneo 50 [A sec] -> 330 A primarios (0 = sin 50)

CTI = 0.30;             % margen de coordinación mínimo [s]

%% 2. CORRIENTES DE FALLA QUE PASAN POR T1 (componentes simétricas)
kV = [23 0.48];  Ib = 100./(sqrt(3)*kV) * 1000;     % corriente base [A]
zred = 0.1i;  zT = 10i;  zmot = 250i;  zcab = 7.6823 + 7.4219i;
r1 = [1 0 zred; 1 2 zT; 2 3 zcab; 2 4 zcab; 3 0 zmot; 4 0 zmot];   % positiva
r0 = [1 0 zred; 2 3 3*zcab; 2 4 3*zcab; 2 0 zT];                  % cero (Δ–Yg)
Z1 = inv(armarYbus(r1, 4));  Z2 = Z1;  Z0 = inv(armarYbus(r0, 4));
a = exp(2i*pi/3);  A = [1 1 1; 1 a^2 a; 1 a a^2];

k = 2;  z1 = Z1(k,k);  z2 = Z2(k,k);  z0 = Z0(k,k);     % falla en el bus de 0.48 kV
tipos = {'3F', '2F', '1F'};
F = struct();
for f = 1:3
    switch f
        case 1, I1 = 1/z1;            I012 = [0; I1; 0];
        case 2, I1 = 1/(z1 + z2);     I012 = [0; I1; -I1];
        case 3, I0 = 1/(z1 + z2 + z0); I012 = [I0; I0; I0];
    end
    V1 = 1 - Z1(:,k)*I012(2);  V2 = -Z2(:,k)*I012(3);  V0 = -Z0(:,k)*I012(1);
    It = [-V0(2)/zT; (V1(1) - V1(2))/zT; (V2(1) - V2(2))/zT];   % por T1, lado 0.48 kV
    Ibt = A*It * Ib(2);                                          % fases lado 0.48 kV [A]
    Iat = A*([0; It(2)*exp(1i*pi/6); It(3)*exp(-1i*pi/6)]) * Ib(1);  % lado 23 kV [A] (Δ: sin I0)
    F(f).nombre = tipos{f};
    F(f).Ifalla = max(abs(A*I012)) * Ib(2);     % corriente total en la falla
    F(f).I_R1   = max(abs(Ibt));                % máxima de fase que ve R1
    F(f).I_R1N  = abs(3*It(1)) * Ib(2);         % 3I0 que ve R1N
    F(f).I_R2   = max(abs(Iat));                % máxima de fase que ve R2 (23 kV)
end

%% 3. TIEMPOS DE OPERACIÓN Y MARGEN DE COORDINACIÓN
fprintf('FALLAS EN EL BUS DE 0.48 kV · corrientes primarias\n');
fprintf('%-4s %9s | %9s %7s | %9s %7s | %9s %7s | %7s  %s\n', 'Tipo', 'Falla(A)', ...
    'R1 (A)', 't (s)', 'R1N (A)', 't (s)', 'R2 (A)', 't (s)', 'Margen', 'Coordina');
for f = 1:3
    t1  = tiempo51(F(f).I_R1/R1.RTC, R1);
    t1n = tiempo51(F(f).I_R1N/R1N.RTC, R1N);
    t2  = tiempo51(F(f).I_R2/R2.RTC, R2);
    tR1 = min(t1, t1n);                          % la primera función de R1 que opere
    m   = t2 - tR1;
    F(f).t = [t1 t1n t2];
    if m >= CTI, ok = 'SÍ'; else, ok = 'REVISAR'; end
    fprintf('%-4s %9.0f | %9.0f %7s | %9.0f %7s | %9.1f %7s | %7s  %s\n', F(f).nombre, F(f).Ifalla, ...
        F(f).I_R1, ft(t1), F(f).I_R1N, ft(t1n), F(f).I_R2, ft(t2), ft(m), ok);
end
fprintf('\nObserva el lado de 23 kV: en la 2F, R2 ve %.0f %% de lo que ve en la 3F; en la 1F, solo %.0f %%.\n', ...
    100*F(2).I_R2/F(1).I_R2, 100*F(3).I_R2/F(1).I_R2);
fprintf('Del lado de 0.48 kV, R1 ve %.0f %% en la 2F. Por eso la 2F es la que más acerca a los relevadores.\n\n', ...
    100*F(2).I_R1/F(1).I_R1);

% Dial mínimo de R2 para cumplir el margen en la 3F
t1 = tiempo51(F(1).I_R1/R1.RTC, R1);
R2u = R2;  R2u.TMS = 1;  R2u.I50 = 0;
fprintf('Dial mínimo de R2 para tener %.2f s de margen en la 3F: TMS = %.3f\n\n', ...
    CTI, (t1 + CTI)/tiempo51(F(1).I_R2/R2.RTC, R2u));

%% 4. PUNTOS DE PRUEBA DE LA CURVA DE R1 (para la maleta)
fprintf('PUNTOS DE PRUEBA · %s (%s, dial %.2f, arranque %.2f A sec)\n', R1.nombre, R1.curva, R1.TMS, R1.Is);
fprintf('%8s %12s %12s %20s\n', 'Múltiplo', 'I inyectar', 't esperado', 'Banda ±5 % / ±40 ms');
for M = [2 3 4 5 7]                 % hasta 7× = 31.5 A, dentro de los 32 A de la maleta
    t = tiempo51(M*R1.Is, R1);
    tol = max(0.05*t, 0.04);
    fprintf('%7.0f× %9.2f A %10.3f s %10.3f a %.3f s\n', M, M*R1.Is, t, t - tol, t + tol);
end

%% 5. CURVAS TIEMPO-CORRIENTE (TCC), TODO REFERIDO A 0.48 kV
rel = 23/0.48;                                   % para pasar corrientes de 23 kV a 0.48 kV
I = logspace(log10(150), log10(40000), 600);     % corriente referida a 0.48 kV [A]
figure('Name', 'Coordinación 51 / 51N', 'Color', 'w', 'Position', [60 60 1000 680]);
loglog(I, curva(I/R1.RTC, R1), 'Color', [0.10 0.36 0.85], 'LineWidth', 2.2);  hold on;
loglog(I, curva(I/R1N.RTC, R1N), '--', 'Color', [0.13 0.62 0.36], 'LineWidth', 1.8);
loglog(I, curva(I/rel/R2.RTC, R2), 'Color', [0.84 0.16 0.18], 'LineWidth', 2.2);

% Curva de daño de T1 (IEEE C57.109, categoría I: t = 1250 / I²) e inrush
In = 500/(sqrt(3)*0.48);                         % corriente nominal de T1 en 0.48 kV
Ipu = linspace(2, 1/0.05, 100);
loglog(Ipu*In, 1250./Ipu.^2, 'k-', 'LineWidth', 1.5);
loglog(12*In, 0.1, 'kp', 'MarkerFaceColor', [1 0.75 0.1], 'MarkerSize', 12);
loglog([In In], [0.01 1000], ':', 'Color', [0.5 0.5 0.5]);

% Corrientes de falla y puntos de operación
col = [0.05 0.16 0.32; 0.55 0.35 0.75; 0.91 0.40 0.05];
for f = 1:3
    loglog([F(f).I_R1 F(f).I_R1], [0.01 1000], '-.', 'Color', col(f,:), 'LineWidth', 1);
    loglog(F(f).I_R1, F(f).t(1), 'o', 'MarkerFaceColor', [0.10 0.36 0.85], 'MarkerEdgeColor', 'k');
    loglog(F(f).I_R2*rel, F(f).t(3), 's', 'MarkerFaceColor', [0.84 0.16 0.18], 'MarkerEdgeColor', 'k');
    yt = [400 120 35];                               % alturas distintas para que no se enciman
    text(F(f).I_R1*1.04, yt(f), sprintf('%s %.1f kA', F(f).nombre, F(f).I_R1/1000), 'Color', col(f,:), ...
        'FontSize', 9, 'FontWeight', 'bold');
end
text(In*1.05, 600, 'In T1', 'Color', [0.4 0.4 0.4], 'FontSize', 9);
text(12*In*1.1, 0.1, 'inrush', 'FontSize', 9);
grid on;  box on;
axis([150 40000 0.01 1000]);
xlabel('Corriente referida a 0.48 kV (A)');  ylabel('Tiempo (s)');
title('Coordinación de T1: R1 (0.48 kV) contra R2 (23 kV)', 'Color', [0.05 0.16 0.32]);
legend({sprintf('R1 51  · %s · %.0f A · dial %.2f', R1.curva, R1.Is*R1.RTC, R1.TMS), ...
        sprintf('R1 51N · %s · %.0f A · dial %.2f', R1N.curva, R1N.Is*R1N.RTC, R1N.TMS), ...
        sprintf('R2 50/51 · %s · %.0f A (23 kV) · dial %.2f', R2.curva, R2.Is*R2.RTC, R2.TMS), ...
        'Daño de T1 (IEEE C57.109)', 'Inrush 12×In, 0.1 s'}, 'Location', 'southwest', 'FontSize', 9);

%% 6. COMPARACIÓN DE TIPOS DE CURVA (mismo dial, mismo arranque)
figure('Name', 'Tipos de curva', 'Color', 'w', 'Position', [120 120 760 520]);
M = logspace(log10(1.1), log10(30), 300);
nom = {'IEC-NI', 'IEC-VI', 'IEC-EI', 'IEEE-MI', 'IEEE-VI', 'IEEE-EI'};
est = {'-', '-', '-', '--', '--', '--'};
cc  = [0.10 0.36 0.85; 0.84 0.16 0.18; 0.13 0.62 0.36; 0.10 0.36 0.85; 0.84 0.16 0.18; 0.13 0.62 0.36];
for c = 1:6
    Rx = struct('Is', 1, 'curva', nom{c}, 'TMS', 0.1, 'I50', 0);
    loglog(M, curva(M, Rx), est{c}, 'Color', cc(c,:), 'LineWidth', 1.8);  hold on;
end
grid on;  box on;  axis([1 30 0.01 100]);
xlabel('Múltiplo del arranque (I / Is)');  ylabel('Tiempo (s)');
title('Familias de curvas con dial 0.1', 'Color', [0.05 0.16 0.32]);
legend(nom, 'Location', 'northeast');

%% ======================= FUNCIONES LOCALES ==============================
function t = curva(Isec, R)
% Tiempo de operación de un 51 para un vector de corrientes secundarias
    M = Isec / R.Is;                               % múltiplo del arranque
    switch R.curva                                 % IEC 60255-151 / IEEE C37.112
        case 'IEC-NI',  t = R.TMS * 0.14  ./ (M.^0.02 - 1);
        case 'IEC-VI',  t = R.TMS * 13.5  ./ (M - 1);
        case 'IEC-EI',  t = R.TMS * 80    ./ (M.^2 - 1);
        case 'IEEE-MI', t = R.TMS * (0.0515 ./ (M.^0.02 - 1) + 0.114);
        case 'IEEE-VI', t = R.TMS * (19.61  ./ (M.^2 - 1)    + 0.491);
        case 'IEEE-EI', t = R.TMS * (28.2   ./ (M.^2 - 1)    + 0.1217);
    end
    t(M <= 1) = NaN;                               % por debajo del arranque no opera
    if isfield(R, 'I50') && R.I50 > 0
        t(Isec >= R.I50) = 0.05;                   % instantáneo (tiempo del relevador)
    end
end

function t = tiempo51(Isec, R)
    t = curva(Isec, R);
    if isnan(t), t = Inf; end
end

function s = ft(t)
    if isinf(t), s = 'no op.'; else, s = sprintf('%.3f', t); end
end

function Y = armarYbus(ramas, n)
    Y = zeros(n);
    for r = 1:size(ramas, 1)
        i = real(ramas(r,1));  j = real(ramas(r,2));  y = 1/ramas(r,3);
        Y(i,i) = Y(i,i) + y;
        if j > 0
            Y(j,j) = Y(j,j) + y;  Y(i,j) = Y(i,j) - y;  Y(j,i) = Y(j,i) - y;
        end
    end
end
