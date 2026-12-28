%% =========================================================================
%  SESIÓN 13 · FALLAS DE ALTA IMPEDANCIA: POR QUÉ EL 51N NO LAS VE
%  Curso MATLAB para Sistemas Eléctricos de Potencia | EPSOL
%
%  1. Alimentador de 23 kV que sale del bus de 23 kV del curso (red de 1000 MVA)
%  2. Barrido de la resistencia de falla Rf con componentes simétricas
%     (módulo 04) y el límite donde el 51N del alimentador deja de arrancar
%  3. Modelo de arco de dos diodos: la corriente de un conductor caído
%     sobre tierra seca, con asimetría y variación de ciclo a ciclo
%  4. Contenido armónico de cada ciclo (DFT, como en el módulo 08):
%     fundamental, 3.er armónico y su ángulo contra la tensión
%
%  Datos del alimentador: valores típicos de un ACSR 336 en estructura de
%  distribución. Para un estudio real se usan los del circuito.
% =========================================================================
clc; clear; close all;

%% 1. DATOS
f = 60;  w = 2*pi*f;
kV = 23;  Vf = kV*1e3/sqrt(3);                % tensión de fase [V]
Zb = kV^2/100;                                % ohms base en 23 kV (100 MVA)
Zred1 = 0.1i*Zb;   Zred0 = Zred1;              % red de 1000 MVA, X0 = X1
L  = 10;                                       % km hasta el punto de falla
z1 = (0.19 + 0.39i)*L;   z0 = (0.44 + 1.48i)*L;   % ohms del alimentador
Z1 = Zred1 + z1;  Z2 = Z1;  Z0 = Zred0 + z0;  % Thévenin al final del alimentador
RTC = 400/5;   IsN = 0.75;                     % 51N: TC 400/5, arranque 0.75 A sec
IpN = IsN*RTC;                                 % = 60 A primarios
fprintf('Thévenin al final de %d km: Z1 = %.2f%+.2fj Ω, Z0 = %.2f%+.2fj Ω\n', L, ...
        real(Z1), imag(Z1), real(Z0), imag(Z0));
fprintf('Arranque del 51N: %.0f A primarios\n\n', IpN);

%% 2. BARRIDO DE LA RESISTENCIA DE FALLA (falla monofásica a-T)
Rf  = [0 10 50 100 200 300 500 1000];
I3I0 = 3*Vf ./ abs(Z1 + Z2 + Z0 + 3*Rf);       % 3I0 = Ia en una falla 1F
fprintf(' Rf (Ω)   3I0 (A)   Múltiplo del arranque   ¿Arranca el 51N?\n');
for k = 1:numel(Rf)
    m = I3I0(k)/IpN;
    if m > 1, t = 'sí'; else, t = 'NO'; end
    fprintf('  %5.0f   %7.1f        %6.2f                %s\n', Rf(k), I3I0(k), m, t);
end
RfLim = fzero(@(R) 3*Vf/abs(Z1 + Z2 + Z0 + 3*R) - IpN, [0 2000]);
fprintf('El 51N deja de arrancar arriba de Rf = %.0f Ω\n\n', RfLim);

figure('Name', 'Barrido de Rf', 'Color', 'w');
R = linspace(0, 1000, 400);
semilogy(R, 3*Vf./abs(Z1 + Z2 + Z0 + 3*R), 'LineWidth', 2); hold on;
yline(IpN, 'r--', 'Arranque 51N (60 A)');
xline(RfLim, ':', sprintf('%.0f Ω', RfLim));
xlabel('Resistencia de falla R_f (Ω)'); ylabel('3I_0 (A)'); grid on;
title('Corriente de falla a tierra contra R_f');

%% 3. MODELO DE ARCO DE DOS DIODOS (Emanuel et al., 1990)
% Semiciclo positivo: conduce cuando v > Vp, con i = (v - Vp)/Rp
% Semiciclo negativo: conduce cuando v < -Vn, con i = (v + Vn)/Rn
% Vp ≠ Vn y Rp ≠ Rn dan la asimetría; variar Rp y Rn cada semiciclo da
% la aleatoriedad del arco sobre el suelo.
Vp = 5000;  Vn = 6000;  Rp = 450;  Rn = 500;  dR = 0.10;   % ±10 % por semiciclo
fs = 64*f;  Ts = 1/fs;  nc = 10;  t = (0:nc*64-1)*Ts;
v  = sqrt(2)*Vf*sin(w*t);                       % tensión en el punto de falla
rng(7);                                          % misma secuencia aleatoria cada corrida
semi = floor(t*2*f) + 1;                         % número de semiciclo de cada muestra
kp = 1 + dR*(2*rand(1, max(semi)) - 1);         % factor aleatorio por semiciclo
i_arco = zeros(size(t));
pos = v > Vp;   neg = v < -Vn;
i_arco(pos) = (v(pos) - Vp) ./ (Rp*kp(semi(pos)));
i_arco(neg) = (v(neg) + Vn) ./ (Rn*kp(semi(neg)));

%% 4. ARMÓNICOS DE CADA CICLO (DFT a 1, 2, 3 y 5 veces la fundamental)
N = 64;  n = 0:N-1;
fprintf(' Ciclo  I1 (A rms)  I3/I1 (%%)  I2/I1 (%%)  ∠I3 − 3∠V1 (°)\n');
H = zeros(nc, 4);
for c = 1:nc
    idx = (c-1)*N + (1:N);
    x = i_arco(idx);  vv = v(idx);
    F  = @(h, s) 2/N*sum(s .* exp(-1j*2*pi*h*n/N));
    I1 = F(1,x); I2 = F(2,x); I3 = F(3,x); V1 = F(1,vv);
    ang = wrapTo180_(rad2deg(angle(I3) - 3*angle(V1)));   % 3.er armónico referido a V
    H(c,:) = [abs(I1)/sqrt(2), 100*abs(I3)/abs(I1), 100*abs(I2)/abs(I1), ang];
    fprintf('  %2d     %6.2f      %5.1f      %5.1f      %7.1f\n', c, H(c,:));
end
fprintf('Promedio: I1 = %.1f A rms, I3/I1 = %.1f %%  (la falla franca da 0 %% de 3.er armónico)\n', ...
        mean(H(:,1)), mean(H(:,2)));
fprintf('Con Rf equivalente = %.0f Ω, la falla queda %.1f veces abajo del arranque del 51N\n', ...
        Vf/mean(H(:,1)), IpN/(mean(H(:,1))));

figure('Name', 'Corriente de alta impedancia', 'Color', 'w');
subplot(2,1,1);
yyaxis left;  plot(t*1e3, v/1e3, 'Color', [.6 .6 .6]); ylabel('v (kV)');
yyaxis right; plot(t*1e3, i_arco, 'LineWidth', 1.6); ylabel('i (A)');
xlabel('t (ms)'); title('Modelo de arco: conduce solo arriba de Vp y abajo de -Vn'); grid on;
subplot(2,1,2);
X = abs(fft(i_arco))/numel(t)*2;  fr = (0:numel(t)-1)*fs/numel(t);
stem(fr(fr <= 600), X(fr <= 600), 'filled'); xlabel('f (Hz)'); ylabel('A pico');
title('Espectro: aparecen 120, 180, 300 Hz…'); grid on;

function a = wrapTo180_(a)
% Lleva un ángulo a −180…180° (wrapTo180 es del Mapping Toolbox)
    a = mod(a + 180, 360) - 180;
end
