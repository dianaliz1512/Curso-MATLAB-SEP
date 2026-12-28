%% =========================================================================
%  EXPORTAR UNA FALLA A COMTRADE (IEEE C37.111-1999, formato ASCII)
%  Curso MATLAB para Sistemas Eléctricos de Potencia | CENACE
%
%  Calcula la falla con componentes simétricas (mismo sistema de 12.84 kA),
%  arma las formas de onda que ve un relevador en el SECUNDARIO DE T1
%  (prefalla -> falla -> interruptor abierto) y las guarda como COMTRADE:
%     <nombre>.cfg  (configuración)   y   <nombre>.dat  (muestras)
%
%  Esos dos archivos se abren en la maleta de pruebas (por ejemplo, OMICRON
%  Test Universe > Advanced TransPlay) y se reproducen en el relevador real.
%  Es el mismo flujo de una prueba HIL, pero sin simulador en tiempo real.
%
%  Supuestos: Z2 = Z1; X0 = X1 en red y T1; Z0 del cable = 3·Z1; motores sin
%  aterrizar; carga prefalla 80 % de T1 con FP 0.9; TP del lado de T1.
% =========================================================================
clc; clear; close all;

%% 1. CONFIGURACIÓN (lo único que hay que cambiar)
cfg.tipo    = 2;          % 1 = 3F | 2 = 1F (a-T) | 3 = 2F (b-c) | 4 = 2FT (b-c-T)
cfg.bus     = 2;          % 1 = Bus 23 kV | 2 = Bus 0.48 kV | 3 = Terminales M1
cfg.con     = 1;          % T1: 1 = Δ–Y aterrizado | 2 = Δ–Y sin aterrizar | 3 = Y–Y aterrizado
cfg.Rf      = 0;          % Resistencia de falla [ohm]
cfg.XR      = 15;         % X/R de red y T1 (Inf = como la lámina: la CD no decae)
cfg.ang     = 0;          % Ángulo de Va al iniciar la falla [°] (cambia la CD)
cfg.RTC     = [800 5];    % Relación del TC del relevador [A prim, A sec]
cfg.RTP     = [480 120];  % Relación del TP (entre fases) [V prim, V sec]
cfg.tPre    = 0.200;      % Duración de la prefalla [s]
cfg.tFalla  = 0.300;      % Duración de la falla, hasta que abre el interruptor [s]
cfg.tPost   = 0.100;      % Tiempo con el interruptor abierto [s]
cfg.fs      = 3840;       % Muestras por segundo (64 por ciclo a 60 Hz)
cfg.limite  = 32;         % Corriente máxima por canal de la maleta [A rms]
cfg.estacion = 'CENACE_CURSO_MATLAB';
cfg.nombre   = 'falla_comtrade';

%% 2. CÁLCULO DE LA FALLA (componentes simétricas)
f  = 60;  w = 2*pi*f;
kV = [23 0.48 0.48 0.48];  Zb = kV.^2/100;  Ib = 100./(sqrt(3)*kV);   % Ib en kA
zred = zComplejo(0.1, cfg.XR);   zT = zComplejo(10, cfg.XR);
zmot = 250i;                     zcab = 7.6823 + 7.4219i;
Iload = 0.8*0.5/100 * exp(-1i*acos(0.9));                             % carga [pu]

% Redes de secuencia [desde hacia z]; 1 = 23 kV, 2 = 0.48 kV, 3 y 4 = motores
r1 = [1 0 zred; 1 2 zT; 2 3 zcab; 2 4 zcab; 3 0 zmot; 4 0 zmot];
r2 = r1;
r0 = [1 0 zred; 2 3 3*zcab; 2 4 3*zcab];
if cfg.con == 1, r0 = [r0; 2 0 zT]; elseif cfg.con == 3, r0 = [r0; 1 2 zT]; end
Z1 = inv(armarYbus(r1, 4) + 1e-9*eye(4));
Z2 = inv(armarYbus(r2, 4) + 1e-9*eye(4));
Z0 = inv(armarYbus(r0, 4) + 1e-9*eye(4));

k = cfg.bus;  zf = cfg.Rf/Zb(k);
z1 = Z1(k,k);  z2 = Z2(k,k);  z0 = Z0(k,k);
switch cfg.tipo
    case 1, I1 = 1/(z1 + zf);             I012 = [0; I1; 0];      zl = z1 + zf;
    case 2, I0 = 1/(z1 + z2 + z0 + 3*zf); I012 = [I0; I0; I0];    zl = z1 + z2 + z0 + 3*zf;
    case 3, I1 = 1/(z1 + z2 + zf);        I012 = [0; I1; -I1];    zl = z1 + z2 + zf;
    case 4
        zz = z0 + 3*zf;  I1 = 1/(z1 + z2*zz/(z2 + zz));
        I012 = [-I1*z2/(z2 + zz); I1; -I1*zz/(z2 + zz)];          zl = z1 + z2*zz/(z2 + zz);
end
a = exp(2i*pi/3);  A = [1 1 1; 1 a^2 a; 1 a a^2];

% Tensiones de secuencia (bus 2 = donde está el TP del relevador)
V1 = 1 - Z1(:,k)*I012(2);  V2 = -Z2(:,k)*I012(3);  V0 = -Z0(:,k)*I012(1);

% Corriente por el secundario de T1 (hacia el bus de 0.48 kV), por secuencia
It = [0; (V1(1) - V1(2))/zT; (V2(1) - V2(2))/zT];
if cfg.con == 1, It(1) = -V0(2)/zT; elseif cfg.con == 3, It(1) = (V0(1) - V0(2))/zT; end
It = It + [0; Iload; 0];                                % falla + carga
Vs = [V0(2); V1(2); V2(2)];
if k == 1 && cfg.con <= 2                               % falla en 23 kV: Δ–Y desfasa 30°
    rot = [1; exp(-1i*pi/6); exp(1i*pi/6)];
    It = It .* rot;  Vs = Vs .* rot;
end

% Fasores en valores secundarios
kI = Ib(2)*1000 / (cfg.RTC(1)/cfg.RTC(2));            % pu -> A sec
kV_ = (480/sqrt(3)) * cfg.RTP(2)/cfg.RTP(1);          % pu -> V sec fase-neutro
IpreF = A*[0; Iload; 0] * kI;    VpreF = A*[0; 1; 0] * kV_;
IfalF = A*It * kI;               VfalF = A*Vs * kV_;
tau = (imag(zl)/max(real(zl), 1e-9)) / w;              % constante de tiempo de la CD

%% 3. FORMAS DE ONDA (prefalla -> falla -> interruptor abierto)
N  = round((cfg.tPre + cfg.tFalla + cfg.tPost)*cfg.fs);
t  = (0:N-1)' / cfg.fs;
t0 = (ceil(cfg.tPre*f) + cfg.ang/360) / f;             % inicio: Va en el ángulo elegido
t1 = t0 + cfg.tFalla;                                  % abre el interruptor
onda = @(F, tt) sqrt(2)*abs(F)*cos(w*tt + angle(F));

I = zeros(N, 3);  V = zeros(N, 3);
for x = 1:3
    pre  = onda(IpreF(x), t);
    fal  = onda(IfalF(x), t) - (onda(IfalF(x), t0) - onda(IpreF(x), t0)) * exp(-max(t - t0, 0)/tau);   % max(…,0): antes de t0 no hay decaimiento (evita Inf con tau ≈ 0)
    I(:,x) = pre.*(t < t0) + fal.*(t >= t0 & t < t1);              % después: 0 A
    V(:,x) = onda(VpreF(x), t).*(t < t0 | t >= t1) + onda(VfalF(x), t).*(t >= t0 & t < t1);
end
In = sum(I, 2);                                                    % 3I0 (neutro residual)
X  = [I In V];
nom = {'IA', 'IB', 'IC', 'IN', 'VA', 'VB', 'VC'};
fas = {'A', 'B', 'C', 'N', 'A', 'B', 'C'};
uni = {'A', 'A', 'A', 'A', 'V', 'V', 'V'};

%% 4. ESCRIBIR EL COMTRADE (.cfg + .dat)
ini = now;
stamp = @(d) [datestr(d, 'dd/mm/yyyy,HH:MM:SS.FFF') '000'];
escala = max(abs(X), [], 1) / 32767;                   % factor a de cada canal
escala(escala == 0) = 1;
D = round(X ./ escala);                                % enteros de -32767 a 32767

fid = fopen([cfg.nombre '.cfg'], 'w');
fprintf(fid, '%s,SIMULADOR_FALLAS,1999\r\n', cfg.estacion);
fprintf(fid, '7,7A,0D\r\n');
for c = 1:7
    if c <= 4, pr = cfg.RTC(1); se = cfg.RTC(2); else, pr = cfg.RTP(1)/sqrt(3); se = cfg.RTP(2)/sqrt(3); end
    fprintf(fid, '%d,%s,%s,RELEVADOR_T1,%s,%.9g,0,0,-32767,32767,%.6g,%.6g,S\r\n', ...
        c, nom{c}, fas{c}, uni{c}, escala(c), pr, se);
end
fprintf(fid, '%d\r\n1\r\n%d,%d\r\n', f, cfg.fs, N);
fprintf(fid, '%s\r\n', stamp(ini));                                 % primera muestra
fprintf(fid, '%s\r\n', stamp(ini + t0/86400));                      % disparo del registro
fprintf(fid, 'ASCII\r\n1\r\n');
fclose(fid);

M = [(1:N)', round(t*1e6), D];
fid = fopen([cfg.nombre '.dat'], 'w');
fprintf(fid, [repmat('%d,', 1, 8) '%d\r\n'], M.');
fclose(fid);

%% 5. COMPROBACIÓN: se lee el .dat y se compara contra las ondas originales
L = dlmread([cfg.nombre '.dat'], ',');
Xr = L(:, 3:9) .* escala;
err = max(abs(Xr - X), [], 1) ./ max(max(abs(X), [], 1), eps) * 100;

%% 6. RESUMEN
tiposTxt = {'3F', '1F (a-T)', '2F (b-c)', '2FT (b-c-T)'};
busTxt   = {'Bus 23 kV', 'Bus 0.48 kV', 'Terminales M1'};
fprintf('COMTRADE generado: %s.cfg y %s.dat  (%d muestras, %.0f ms)\n', cfg.nombre, cfg.nombre, N, t(end)*1000);
fprintf('Falla %s en %s · Rf = %.3f ohm · ángulo de incidencia = %g°\n', ...
    tiposTxt{cfg.tipo}, busTxt{k}, cfg.Rf, cfg.ang);
fprintf('Relevador en el secundario de T1 · TC %g/%g · TP %g/%g V\n\n', cfg.RTC, cfg.RTP);
fprintf('%-6s %12s %10s %12s %10s\n', 'Canal', 'Prefalla', 'Ángulo', 'Falla', 'Ángulo');
Fp = [IpreF; sum(IpreF); VpreF];  Ff = [IfalF; sum(IfalF); VfalF];
for c = 1:7
    fprintf('%-6s %9.3f %-2s %9.1f° %9.3f %-2s %9.1f°\n', nom{c}, abs(Fp(c)), uni{c}, angulo(Fp(c)), ...
        abs(Ff(c)), uni{c}, angulo(Ff(c)));
end
fprintf('\nError al leer el archivo de vuelta: %.4f %% máximo (solo redondeo a enteros)\n', max(err));
if max(abs(IfalF)) > cfg.limite
    fprintf(['\nOJO: la falla da %.1f A sec y la maleta entrega hasta %g A por canal.\n' ...
             'Usa un TC de mayor relación, agrega Rf, o reproduce con escala en TransPlay.\n'], ...
             max(abs(IfalF)), cfg.limite);
end

%% 7. GRÁFICA DE LO QUE SE VA A REPRODUCIR
col = [0.91 0.40 0.05; 0.13 0.62 0.36; 0.10 0.36 0.85];
figure('Name', 'COMTRADE generado', 'Color', 'w', 'Position', [80 80 1100 620]);
subplot(2,1,1);  hold on;
for x = 1:3, plot(t*1000, I(:,x), 'Color', col(x,:), 'LineWidth', 1.2); end
plot(t*1000, In, 'k--', 'LineWidth', 1);
xline_(t0*1000, 'falla');  xline_(t1*1000, 'abre interruptor');
ylabel('A secundarios');  grid on;  box on;
legend({'IA', 'IB', 'IC', 'IN = 3I0'}, 'Location', 'eastoutside');
title(sprintf('Corrientes · falla %s en %s', tiposTxt{cfg.tipo}, busTxt{k}), 'Color', [0.047 0.161 0.322]);
subplot(2,1,2);  hold on;
for x = 1:3, plot(t*1000, V(:,x), 'Color', col(x,:), 'LineWidth', 1.2); end
xline_(t0*1000, '');  xline_(t1*1000, '');
xlabel('Tiempo (ms)');  ylabel('V secundarios (fase-neutro)');  grid on;  box on;
legend({'VA', 'VB', 'VC'}, 'Location', 'eastoutside');
title('Tensiones en el TP del relevador', 'Color', [0.047 0.161 0.322]);

%% ======================= FUNCIONES LOCALES ==============================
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

function z = zComplejo(Zmag, XR)
% Impedancia a partir de su magnitud y X/R (Inf = reactancia pura)
    if isinf(XR), z = 1i*Zmag; else, th = atan(XR); z = Zmag*(cos(th) + 1i*sin(th)); end
end

function g = angulo(z)
    if abs(z) < 1e-9, g = 0; else, g = rad2deg(angle(z)); end
end

function xline_(x, txt)
% Línea vertical (funciona en cualquier versión de MATLAB)
    yl = ylim;
    plot([x x], yl, '-', 'Color', [0.84 0.16 0.18], 'LineWidth', 1.1, 'HandleVisibility', 'off');
    if ~isempty(txt)
        text(x, yl(2)*0.9, ['  ' txt], 'Color', [0.84 0.16 0.18], 'FontSize', 9);
    end
end
