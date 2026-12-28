%% =========================================================================
%  SESIÓN 14 · FALLAS DE ALTA IMPEDANCIA: UN DETECTOR POR 3.ER ARMÓNICO
%  Curso MATLAB para Sistemas Eléctricos de Potencia | EPSOL
%
%  1. Arma 10 s de 3I0 en la subestación: desbalance normal de la carga,
%     su 3.er armónico y, desde t = 2 s, una falla de alta impedancia que
%     se apaga y se vuelve a encender (modelo de dos diodos de la sesión 13)
%  2. Mide cada ciclo la fundamental y el 3.er armónico (DFT, módulo 08)
%  3. Detector: cambio del 3.er armónico contra su valor de referencia
%     (energía) + que ese cambio varíe de ciclo a ciclo (aleatoriedad)
%  4. Prueba de seguridad: un rectificador grande que entra en t = 2 s
%  5. Guarda la falla en COMTRADE (IEEE C37.111-1999) para la maleta
%
%  Los umbrales son didácticos. Los relevadores comerciales tienen
%  algoritmos propios y se ajustan con la guía de su fabricante.
% =========================================================================
clc; clear; close all;

%% 1. SEÑALES
f = 60;  w = 2*pi*f;  N = 64;  fs = N*f;  Ts = 1/fs;
T = 10;  t = (0:round(T*fs)-1)*Ts;  nc = numel(t)/N;
Vf = 23e3/sqrt(3);  v = sqrt(2)*Vf*sin(w*t);
rng(11);
% Desbalance normal: 8 A de fundamental y 1.2 A de 3.er armónico que cambian despacio
lenta = 1 + 0.05*sin(2*pi*0.1*t);
i_carga = lenta .* (sqrt(2)*8*sin(w*t - 0.5) + sqrt(2)*1.2*sin(3*w*t + 0.8));
% Falla de alta impedancia desde t = 2 s; el arco se apaga en 30 % de los ciclos
Vp = 5000; Vn = 6000; Rp = 450; Rn = 500;
semi = floor(t*2*f) + 1;   kp = 1 + 0.10*(2*rand(1, max(semi)) - 1);
ciclo = floor(t*f) + 1;    prende = rand(1, max(ciclo)) > 0.30;
i_aat = zeros(size(t));    pos = v > Vp;   neg = v < -Vn;
i_aat(pos) = (v(pos) - Vp)./(Rp*kp(semi(pos)));
i_aat(neg) = (v(neg) + Vn)./(Rn*kp(semi(neg)));
i_aat = i_aat .* (t >= 2) .* prende(ciclo);
% Rectificador de 6 pulsos visto en 3I0: 3.er armónico fijo de 2.5 A desde t = 2 s
i_rect = (t >= 2) .* sqrt(2)*2.5 .* sin(3*w*t + 1.9);

caso.falla = i_carga + i_aat;
caso.rectificador = i_carga + i_rect;

%% 2 y 3. DETECTOR CICLO A CICLO
p.umbral   = 1.0;     % A: cambio mínimo del 3.er armónico contra la referencia
p.alea     = 0.4;     % A: cambio mínimo entre un ciclo y el siguiente
p.ventana  = 60;      % ciclos (1 s) para contar
p.cuenta   = 15;      % ciclos que deben cumplir dentro de la ventana
p.memoria  = 180;     % ciclos (3 s) del promedio de referencia
p.IpN      = 60;      % arranque del 51N del alimentador, A primarios

nombres = fieldnames(caso);
for c = 1:numel(nombres)
    x = caso.(nombres{c});
    r = detectorAAT(x, N, p);
    fprintf('=== Caso: %s ===\n', nombres{c});
    fprintf('3I0 máximo por ciclo: %.1f A rms  (51N arranca en %.0f A: %s)\n', ...
            max(r.I1), p.IpN, siNo(max(r.I1) > p.IpN));
    if isnan(r.tSoloEnergia), fprintf('Solo energía:        no da alarma\n');
    else, fprintf('Solo energía:        alarma en t = %.2f s\n', r.tSoloEnergia); end
    if isnan(r.tAlarma), fprintf('Energía + aleatorio: no da alarma\n\n');
    else, fprintf('Energía + aleatorio: alarma en t = %.2f s\n\n', r.tAlarma); end
    res.(nombres{c}) = r;
end

figure('Name', 'Detector de alta impedancia', 'Color', 'w');
tc = (1:nc)/f;
subplot(3,1,1); plot(t, caso.falla); ylabel('3I0 (A)'); title('Falla de alta impedancia desde t = 2 s'); grid on;
subplot(3,1,2); plot(tc, res.falla.dI3, tc, res.rectificador.dI3); yline(p.umbral, 'r--');
ylabel('|ΔI_3| (A)'); legend('falla', 'rectificador'); grid on;
subplot(3,1,3); plot(tc, res.falla.n, tc, res.rectificador.n); yline(p.cuenta, 'r--');
ylabel('Cuenta en 1 s'); xlabel('t (s)'); grid on;

%% 5. COMTRADE DE LA FALLA (canales: Va y 3I0, en primario)
guardarComtrade('aat_23kV', t, [v; caso.falla], {'VA', '3I0'}, {'V', 'A'}, fs);
fprintf('Se guardaron aat_23kV.cfg y aat_23kV.dat (%d muestras, %d por ciclo)\n', numel(t), N);

%% ======================= FUNCIONES LOCALES ==============================
function r = detectorAAT(x, N, p)
% Mide fundamental y 3.er armónico de cada ciclo y aplica la lógica de conteo
    nc = floor(numel(x)/N);  n = 0:N-1;
    e1 = exp(-1j*2*pi*n/N);  e3 = exp(-1j*2*pi*3*n/N);
    I1 = zeros(1,nc);  I3 = zeros(1,nc);
    for k = 1:nc
        s = x((k-1)*N + (1:N));
        I1(k) = abs(2/N*sum(s.*e1))/sqrt(2);          % rms de la fundamental
        I3(k) = 2/N*sum(s.*e3)/sqrt(2);               % fasor rms del 3.er armónico
    end
    ref = zeros(1,nc);  dI3 = zeros(1,nc);  ok = false(1,nc);  okE = false(1,nc);
    ref(1) = I3(1);
    for k = 2:nc
        dI3(k) = abs(I3(k) - ref(k-1));                % cambio vectorial contra la referencia
        energia = dI3(k) > p.umbral;
        aleat   = abs(dI3(k) - dI3(k-1)) > p.alea;
        okE(k) = energia;   ok(k) = energia && aleat;
        a = 1/p.memoria;                               % la referencia sigue despacio a la carga
        if ~energia, ref(k) = (1-a)*ref(k-1) + a*I3(k); else, ref(k) = ref(k-1); end
    end
    n  = movsum_(ok,  p.ventana);  nE = movsum_(okE, p.ventana);
    r.I1 = I1;  r.dI3 = dI3;  r.n = n;
    r.tAlarma      = primerTiempo(n  >= p.cuenta);
    r.tSoloEnergia = primerTiempo(nE >= p.cuenta);
end

function s = movsum_(x, m)
% Suma de los últimos m valores (como movsum(x, [m-1 0]))
    c = cumsum([0 x]);  k = 1:numel(x);
    s = c(k+1) - c(max(k-m+1, 1));
end

function tt = primerTiempo(cond)
    k = find(cond, 1);
    if isempty(k), tt = NaN; else, tt = k/60; end
end

function guardarComtrade(nombre, t, datos, canales, unidades, fs)
% COMTRADE ASCII (IEEE C37.111-1999), la misma estructura del módulo 05
    nCh = size(datos,1);  ns = numel(t);
    a = max(abs(datos), [], 2)/32000;  a(a == 0) = 1;   % factor de escala por canal
    fid = fopen([nombre '.cfg'], 'w');
    fprintf(fid, 'EPSOL_CURSO_MATLAB,AAT,1999\n%d,%dA,0D\n', nCh, nCh);
    for k = 1:nCh
        fprintf(fid, '%d,%s,,,%s,%.9g,0,0,-32767,32767,1,1,P\n', k, canales{k}, unidades{k}, a(k));
    end
    fprintf(fid, '60\n1\n%g,%d\n', fs, ns);
    fprintf(fid, '01/01/2026,00:00:00.000000\n01/01/2026,00:00:02.000000\nASCII\n1\n');
    fclose(fid);
    M = [(1:ns)' round(t(:)*1e6) round(datos'./a')];
    dlmwrite([nombre '.dat'], M, 'precision', '%d');
end

function txt = siNo(b)
    if b, txt = 'sí'; else, txt = 'no'; end
end
