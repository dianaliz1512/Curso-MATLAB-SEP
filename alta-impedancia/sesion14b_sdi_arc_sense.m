%% =========================================================================
%  SESIÓN 14 (b) · LA IDEA DE ARC SENSE: SUMA DE CORRIENTE DIFERENCIA (SDI)
%  Curso MATLAB para Sistemas Eléctricos de Potencia | EPSOL
%
%  Ejemplo sencillo, en el estilo del folleto de SEL "Arc Sense Technology
%  (AST), High-Impedance Fault Detection" (PF00160, 2022):
%  1. Usa las mismas señales de la sesión 14, pero con 32 muestras por ciclo
%  2. Corriente diferencia: cada muestra menos la del ciclo anterior
%  3. SDI: suma de esas diferencias (en valor absoluto) en los últimos 2 ciclos
%  4. Referencia con un promedio IIR que no deja que un pico lo jale
%  5. Margen que se aprende de la carga normal, conteo y alarma
%
%  rng(11) da otra secuencia en Octave que en MATLAB: la alarma de la falla
%  sale cerca de 2.2 s en los dos (2.23 s en MATLAB, 2.18 s en Octave).
%
%  No es el algoritmo de SEL: los pasos siguen la idea del folleto, pero los
%  números (margen, filtro, conteos) son didácticos y los elegimos nosotros.
% =========================================================================
clc; clear; close all;

%% 1. SEÑALES (las de la sesión 14, a 32 muestras por ciclo)
f = 60;  w = 2*pi*f;  N = 32;  fs = N*f;  Ts = 1/fs;
T = 10;  t = (0:round(T*fs)-1)*Ts;  nc = numel(t)/N;
Vf = 23e3/sqrt(3);  v = sqrt(2)*Vf*sin(w*t);
rng(11);
lenta = 1 + 0.05*sin(2*pi*0.1*t);
i_carga = lenta .* (sqrt(2)*8*sin(w*t - 0.5) + sqrt(2)*1.2*sin(3*w*t + 0.8));
Vp = 5000; Vn = 6000; Rp = 450; Rn = 500;
semi = floor(t*2*f) + 1;   kp = 1 + 0.10*(2*rand(1, max(semi)) - 1);
ciclo = floor(t*f) + 1;    prende = rand(1, max(ciclo)) > 0.30;
i_aat = zeros(size(t));    pos = v > Vp;   neg = v < -Vn;
i_aat(pos) = (v(pos) - Vp)./(Rp*kp(semi(pos)));
i_aat(neg) = (v(neg) + Vn)./(Rn*kp(semi(neg)));
i_aat = i_aat .* (t >= 2) .* prende(ciclo);
i_rect = (t >= 2) .* sqrt(2)*2.5 .* sin(3*w*t + 1.9);

caso.falla = i_carga + i_aat;
caso.rectificador = i_carga + i_rect;

%% 2 a 5. SDI, REFERENCIA, MARGEN Y CONTEO
p.aprende  = 90;     % ciclos (1.5 s) para aprender la carga normal
p.kMargen  = 4;      % el margen es 4 veces lo que varía el SDI normal
p.margMin  = 2;      % A: margen mínimo
p.alfa     = 1/120;  % peso del promedio IIR (unos 2 s de memoria)
p.limite   = 1.0;    % A: lo más que puede subir la referencia en un ciclo
p.ventana  = 60;     % ciclos (1 s) para contar
p.cuenta   = 10;     % ciclos sobre el margen para dar alarma

nombres = fieldnames(caso);
for c = 1:numel(nombres)
    r = sdiArcSense(caso.(nombres{c}), N, p);
    fprintf('=== Caso: %s ===\n', nombres{c});
    fprintf('SDI con la carga normal: %.2f A (margen aprendido: %.2f A)\n', r.sdiNormal, r.margen);
    fprintf('SDI máximo después de t = 2 s: %.1f A\n', max(r.sdi(121:end)));
    fprintf('Ciclos sobre el margen: %d\n', sum(r.sobre));
    if isnan(r.tAlarma), fprintf('No da alarma\n\n');
    else, fprintf('Alarma en t = %.2f s\n\n', r.tAlarma); end
    res.(nombres{c}) = r;
end

figure('Name', 'SDI estilo Arc Sense', 'Color', 'w');
tc = (1:nc)/f;
titulos = {'Falla: SDI y referencia + margen', 'Rectificador: SDI y referencia + margen'};
for c = 1:numel(nombres)
    r = res.(nombres{c});
    subplot(2,1,c); plot(tc, r.sdi, tc, r.ref + r.margen, 'r--');
    ylim([0, 1.15*max([r.sdi, r.ref + r.margen])]);   % que se vea el pico completo
    ylabel('SDI (A)'); title(titulos{c}); grid on;
end
xlabel('t (s)');

%% ======================= FUNCIONES LOCALES ==============================
function r = sdiArcSense(x, N, p)
% SDI ciclo a ciclo, referencia IIR con límite, margen aprendido y conteo
    di  = [zeros(1,N), x(N+1:end) - x(1:end-N)];   % corriente diferencia
    nc  = floor(numel(x)/N);
    sdi = zeros(1,nc);
    for k = 3:nc                                     % 2 ciclos = 2N muestras
        sdi(k) = sum(abs(di((k-2)*N + 1 : k*N)));
    end
    sdi = sdi / N;                                   % en A por muestra, más fácil de leer
    % Margen: se aprende de la carga normal (ciclos 3 a p.aprende)
    base = sdi(3:p.aprende);
    r.sdiNormal = mean(base);
    r.margen = max(p.margMin, p.kMargen*std(base));
    % Referencia IIR: sigue despacio al SDI, pero un pico no la jala
    ref = zeros(1,nc);  ref(1:p.aprende) = r.sdiNormal;
    for k = p.aprende+1:nc
        entrada = min(sdi(k), ref(k-1) + p.limite);  % limita lo que entra al promedio
        ref(k) = (1 - p.alfa)*ref(k-1) + p.alfa*entrada;
    end
    sobre = sdi > ref + r.margen;  sobre(1:p.aprende) = false;
    c = cumsum([0 sobre]);  k = 1:nc;
    n = c(k+1) - c(max(k - p.ventana + 1, 1));       % ciclos sobre el margen en 1 s
    r.sdi = sdi;  r.ref = ref;  r.sobre = sobre;  r.n = n;
    kA = find(n >= p.cuenta, 1);
    if isempty(kA), r.tAlarma = NaN; else, r.tAlarma = kA/60; end
end
