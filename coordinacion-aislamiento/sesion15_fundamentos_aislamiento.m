%% =========================================================================
%  SESIÓN 15 · COORDINACIÓN DE AISLAMIENTO: LAS PIEZAS DEL CÁLCULO
%  Curso MATLAB para Sistemas Eléctricos de Potencia | EPSOL
%
%  1. Ondas normalizadas 1.2/50 µs y 250/2500 µs como doble exponencial
%  2. Factor de falla a tierra k a partir de Z0/Z1 (secuencias, módulo 04)
%  3. Corrección por altitud: Puebla contra otras ciudades
%  4. Distancia de fuga por nivel de contaminación
%
%  Referencias: procedimiento CFE L0000-06, edición de octubre de 2019
%  (sigue el método de la IEC 60071-1/-2). La altitud sale del inciso 4.4.2
%  y la distancia de fuga de las tablas 7 y 8 de esa edición.
% =========================================================================
clc; clear; close all;

%% 1. ONDAS NORMALIZADAS
%  v(t) = A·(e^(-a·t) - e^(-b·t)). Buscamos a y b para que el frente y la
%  cola den los tiempos de la norma. fzero halla los cruces y fminsearch
%  ajusta a y b (las dos vienen en MATLAB base).
ondas = struct('nombre', {'Rayo 1.2/50 µs', 'Maniobra 250/2500 µs'}, ...
               'T1', {1.2e-6, 250e-6}, 'T2', {50e-6, 2500e-6});
for k = 1:2
    o = ondas(k);
    if k == 1   % rayo: el frente se mide con 30 % y 90 % (T1 = 1.67·(t90 - t30))
        tiempos = @(ab) tiemposRayo(ab(1), ab(2));
    else        % maniobra: tiempo a la cresta y tiempo al 50 % de la cola
        tiempos = @(ab) tiemposManiobra(ab(1), ab(2));
    end
    error_ = @(x) sum((log(tiempos(sort(exp(x)))./[o.T1 o.T2])).^2);
    x0 = log([0.7/o.T2, 2.5/o.T1]);                     % arranque razonable
    x = fminsearch(error_, x0, optimset('TolX', 1e-10, 'TolFun', 1e-14, 'MaxFunEvals', 4000));
    ab = sort(exp(x));  tt = tiempos(ab);               % a es la constante lenta
    A = 1/picoDobleExp(ab(1), ab(2));                    % para que la cresta valga 1
    ondas(k).a = ab(1);  ondas(k).b = ab(2);  ondas(k).A = A;
    fprintf('%-22s a = %.4g 1/s   b = %.4g 1/s   A = %.4f\n', o.nombre, ab(1), ab(2), A);
    fprintf('%-22s frente %.3g µs, cola %.4g µs\n', '', tt(1)*1e6, tt(2)*1e6);
end

figure('Name', 'Ondas normalizadas', 'Color', 'w');
for k = 1:2
    o = ondas(k);  t = linspace(0, 2*o.T2, 2000);
    subplot(1,2,k); plot(t*1e6, o.A*(exp(-o.a*t) - exp(-o.b*t)));
    xlabel('t (µs)'); ylabel('v (pu)'); title(o.nombre); grid on;
end

%% 2. FACTOR DE FALLA A TIERRA k
%  Falla de fase A a tierra (Rf = 0): la tensión que sube es la de las
%  fases sanas B y C. Es el mismo álgebra de componentes simétricas del módulo 04.
fprintf('\nFactor de falla a tierra (R1 = R2 = 0, X2 = X1):\n');
for X0X1 = [1 2 3 5]
    fprintf('  X0/X1 = %d, R0/X1 = 0   ->  k = %.3f\n', X0X1, factorK(1j, 1j*X0X1));
end
fprintf('  X0/X1 = 3, R0/X1 = 1   ->  k = %.3f\n', factorK(1j, 1 + 3j));
% Barrido para la gráfica
r0 = [0 1 2];  x0 = linspace(0.5, 8, 80);  K = zeros(numel(r0), numel(x0));
for i = 1:numel(r0)
    for j = 1:numel(x0), K(i,j) = factorK(1j, r0(i) + 1j*x0(j)); end
end
figure('Name', 'Factor k', 'Color', 'w'); plot(x0, K); yline(1.4, 'r--');
xlabel('X_0/X_1'); ylabel('k'); legend('R_0/X_1 = 0', 'R_0/X_1 = 1', 'R_0/X_1 = 2', 'k = 1.4'); grid on;

%% 3. CORRECCIÓN POR ALTITUD
%  Ka = e^(m·H/8150) (L0000-06, 4.4.2). El aire de arriba aísla menos,
%  así que el aislamiento externo se pide más alto. m = 1 para rayo y
%  para 60 Hz (4.4.3 y 4.4.5); para maniobra, m sale de la figura 6
%  (4.4.4). El interno (aceite, papel, SF6) no se corrige (4.5).
ciudades = {'Veracruz', 10; 'Monterrey', 540; 'Guadalajara', 1566; ...
            'Puebla', 2135; 'CDMX', 2240; 'Toluca', 2660};
fprintf('\nCorrección por altitud (m = 1):\n');
for c = 1:size(ciudades,1)
    H = ciudades{c,2};  Ka = exp(H/8150);
    fprintf('  %-17s %5d m   Ka = %.3f   (+%.0f %% de aislamiento externo)\n', ...
            ciudades{c,1}, H, Ka, (Ka-1)*100);
end

%% 4. DISTANCIA DE FUGA
%  df = Kfe · Vd · Kd (L0000-06). Kfe en mm/kV por nivel de contaminación
%  (tabla 7), Vd la tensión máxima de diseño entre fases y Kd el factor
%  por diámetro promedio del aislador (tabla 8).
Vd = 123;                         % kV, tensión máxima para un sistema de 115 kV
nivel = {'Ligera', 16; 'Media', 20; 'Alta', 25; 'Muy alta', 31};
Kd = 1.1;                         % tabla 8: 1.0 (< 300 mm), 1.1 (300 a 500 mm), 1.2 (> 500 mm)
fprintf('\nDistancia de fuga para Vd = %d kV, Kd = %.1f:\n', Vd, Kd);
for c = 1:size(nivel,1)
    fprintf('  %-9s %2d mm/kV  ->  %5.0f mm\n', nivel{c,1}, nivel{c,2}, nivel{c,2}*Vd*Kd);
end

%% ======================= FUNCIONES LOCALES ==============================
function tp = tPico(a, b)
    if abs(b - a) < 1e-9*b, b = a*(1 + 1e-6); end        % evita dividir entre cero
    tp = log(b/a)/(b - a);                               % derivada igual a cero
end
function vp = picoDobleExp(a, b)
    tp = tPico(a, b);  vp = exp(-a*tp) - exp(-b*tp);
end
function t = cruce(a, b, nivel, lado)
% Instante en que la onda (normalizada a 1) cruza 'nivel' antes o después de la cresta
    tp = tPico(a, b);  vp = picoDobleExp(a, b);
    f = @(t) (exp(-a*t) - exp(-b*t))/vp - nivel;
    if strcmp(lado, 'frente'), t = fzero(f, [0 tp]);
    else, t = fzero(f, [tp tp + 50/min(a, b)]); end
end
function tt = tiemposRayo(a, b)
    t30 = cruce(a, b, 0.3, 'frente');  t90 = cruce(a, b, 0.9, 'frente');
    t0 = t30 - (t90 - t30)*0.3/0.6;                      % origen virtual
    tt = [1.67*(t90 - t30), cruce(a, b, 0.5, 'cola') - t0];
end
function tt = tiemposManiobra(a, b)
    tt = [tPico(a, b), cruce(a, b, 0.5, 'cola')];
end
function k = factorK(Z1, Z0)
% Sobretensión de las fases sanas en pu de la tensión de fase (Z2 = Z1, E = 1)
    a = exp(1j*2*pi/3);  I = 1/(2*Z1 + Z0);
    V1 = 1 - Z1*I;  V2 = -Z1*I;  V0 = -Z0*I;
    Vb = V0 + a^2*V1 + a*V2;  Vc = V0 + a*V1 + a^2*V2;
    k = max(abs([Vb Vc]));
end
