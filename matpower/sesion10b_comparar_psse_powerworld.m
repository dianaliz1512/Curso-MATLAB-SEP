%% =========================================================================
%  SESIÓN 10b · MATPOWER CONTRA PSS/E Y POWERWORLD
%  Curso MATLAB para Sistemas Eléctricos de Potencia | EPSOL
%
%  IEEE 14 buses: flujo de carga contra PSS/E y PowerWorld; contingencias
%  N-1 en 230 kV contra el informe ACCC de PSS/E. Sistema de 9 barras de
%  Anderson y Fouad (datos del curso BUAP) contra case9, y 9 buses del libro
%  contra el caso resuelto de PowerWorld.
%  Entrada: case14 y case9 de MATPOWER; resultados de referencia abajo
%  Salida:  tablas de diferencias por bus y sobrecargas por contingencia
%  Ref.:    BUAP, Sistemas de prueba para flujos de potencia (2026);
%           Zamora y col., Simulación de sistemas eléctricos, caps. 4 y 5
%           (resultados_por_bus.DAT, informe_sobrecarga_tension.DAT,
%           ieee14.pwb, Ejemplo 4_1.pwb)
%  Nota:    PSS/E imprime |V| con 4 decimales y el ángulo con 1. Los
%           valores de PowerWorld son los que quedaron guardados en el .pwb.
%           Requiere MATPOWER.
% =========================================================================
clc; clear; close all;

%% 1. MATPOWER
if exist('runpf', 'file') ~= 2
    error('Esta parte necesita MATPOWER: descomprímelo y corre install_matpower.');
end
mpopt = mpoption('pf.alg', 'NR', 'pf.tol', 1e-8, 'verbose', 0, 'out.all', 0);

%% 2. RESULTADOS DE REFERENCIA, IEEE 14
% PSS/E: Zamora, cap. 5, ejemplo 1 (resultados_por_bus.DAT)
Vpsse = [1.0600 1.0450 1.0100 1.0177 1.0195 1.0700 1.0615 1.0900 1.0559 1.0510 1.0569 1.0552 1.0504 1.0355]';
Apsse = [0 -5.0 -12.7 -10.3 -8.8 -14.2 -13.4 -13.4 -14.9 -15.1 -14.8 -15.1 -15.2 -16.0]';
Qpsse = [-16.5 43.6 25.1 12.7 17.6]';        % Mvar en buses 1, 2, 3, 6 y 8
% PowerWorld: Zamora, cap. 4 (ieee14.pwb, caso resuelto)
Vpw = [1.06000 1.04500 1.01000 1.01767 1.01951 1.07000 1.06152 1.09000 1.05593 1.05098 1.05691 1.05519 1.05038 1.03553]';
Apw = [0 -4.9826 -12.7251 -10.3129 -8.7738 -14.2209 -13.3596 -13.3596 -14.9385 -15.0973 -14.7906 -15.0756 -15.1563 -16.0336]';

%% 3. IEEE 14: FLUJO DE CARGA EN LOS TRES PROGRAMAS
m14 = loadcase('case14');
r14 = runpf(m14, mpopt);
V = r14.bus(:,8);  A = r14.bus(:,9);
fprintf('=== IEEE 14 buses: MATPOWER, PSS/E y PowerWorld ===\n');
fprintf(' Bus  |V| MATPOWER   PSS/E   PowerWorld   Áng MATPOWER   PSS/E   PowerWorld\n');
for i = 1:14
    fprintf(' %2d     %.4f     %.4f    %.5f     %9.4f°   %6.1f°   %9.4f°\n', ...
            i, V(i), Vpsse(i), Vpw(i), A(i), Apsse(i), Apw(i));
end
fprintf('Diferencia máxima contra PSS/E:      %.1e pu y %.3f°\n', max(abs(V - Vpsse)), max(abs(A - Apsse)));
fprintf('Diferencia máxima contra PowerWorld: %.1e pu y %.1e°\n', max(abs(V - Vpw)), max(abs(A - Apw)));
fprintf('Q de generadores (Mvar), buses 1 2 3 6 8\n');
fprintf('  MATPOWER: %s\n', sprintf('%7.2f', r14.gen(:,3)));
fprintf('  PSS/E:    %s\n', sprintf('%7.1f', Qpsse));
[loss, fchg, tchg] = get_losses(r14);
fprintf('Pérdidas: %.3f MW y %.3f Mvar (PSS/E: 13.4 MW y 54.5 Mvar)\n', sum(real(loss)), sum(imag(loss)));
fprintf('Carga capacitiva de las líneas: %.3f Mvar (PSS/E: 24.4 Mvar)\n\n', sum(fchg + tchg));

%% 4. IEEE 14 COMO ESTÁ EN PSS/E
% La línea 1-2 son dos circuitos en paralelo (2R, 2X, B/2 cada uno), como
% en el diagrama de la AEP; rateA del caso de PSS/E; límites de Q en los
% generadores, menos en el compensador.
c14 = m14;
b12 = c14.branch(1,:);  b12(3:4) = 2*b12(3:4);  b12(5) = b12(5)/2;
c14.branch = [b12; b12; c14.branch(2:end,:)];
c14.branch(:,6) = [67.5 67.5 150 90 67.5 67.5 37.5 90 75 75 75 75 90 90 30 75 45 90 60 90 52.5]';
c14.gen(1,4:5) = [9999 -9999];
mpoptQ = mpoption(mpopt, 'pf.enforce_q_lims', 1);

% Informe ACCC de PSS/E (informe_sobrecarga_tension.DAT): contingencia, de, a,
% circuito, % de carga. La contingencia 0 es el caso base.
accc = [0 1 2 1 110.6;  0 1 2 2 110.6;
        1 1 2 2 193.4;  2 1 2 1 193.4;
        3 1 2 1 168.4;  3 1 2 2 168.4;  3 2 4 1 119.3;  3 2 5 1 111.5;
        4 1 2 1 104.4;  4 1 2 2 104.4;  4 2 4 1 132.8;  4 3 4 1 270.3;  4 4 5 1 114.0;
        5 1 2 1 100.2;  5 1 2 2 100.2;  5 4 5 1 109.8;
        6 1 2 1 100.0;  6 1 2 2 100.0;  6 2 4 1 105.7;
        7 1 2 1 114.3;  7 1 2 2 114.3;  7 2 3 1 104.3;
        8 1 2 1 125.4;  8 1 2 2 125.4;  8 2 4 1 126.7];
sale = {'ninguna', '1-2 ckt 1', '1-2 ckt 2', '1-5', '2-3', '2-4', '2-5', '3-4', '4-5'};
ckt  = [1; 2; ones(19,1)];                        % circuito de cada rama de c14

fprintf('=== IEEE 14: N-1 en 230 kV contra el ACCC de PSS/E ===\n');
fprintf(' Sale        Rama       S (MVA)   %%I MATPOWER   %%I PSS/E\n');
for c = 0:8
    mc = c14;
    if c > 0, mc.branch(c, 11) = 0; end            % las ramas 1 a 8 son las de 230 kV
    s = runpf(mc, mpoptQ);
    Vb = s.bus(:,8);
    Sf = abs(s.branch(:,14) + 1j*s.branch(:,15));
    St = abs(s.branch(:,16) + 1j*s.branch(:,17));
    If = Sf ./ Vb(s.branch(:,1));                  % corriente en MVA a 1 pu
    It = St ./ Vb(s.branch(:,2));
    I  = max(If, It);  S = Sf;  S(It > If) = St(It > If);
    pc = 100*I ./ s.branch(:,6);  pc(s.branch(:,11) == 0) = 0;
    ref = accc(accc(:,1) == c, :);
    for k = find(pc > 100)'
        de = s.branch(k,1);  a = s.branch(k,2);
        q = find(ref(:,2) == de & ref(:,3) == a & ref(:,4) == ckt(k));
        if isempty(q), txt = '   (no sale en PSS/E)'; else, txt = sprintf('%10.1f', ref(q,5)); end
        fprintf(' %-10s  %d-%d ckt %d  %7.1f    %8.1f   %s\n', sale{c+1}, de, a, ckt(k), S(k), pc(k), txt);
    end
    if c == 4
        fprintf('             (con 2-3 fuera el condensador del bus 3 llega a su límite: Q = %.1f Mvar, V = %.4f pu)\n', ...
                s.gen(3,3), Vb(3));
    end
end

% La misma contingencia 2-3 sin respetar los límites de Q
mc = c14;  mc.branch(4, 11) = 0;
s = runpf(mc, mpopt);
Vb = s.bus(:,8);
I34 = max(abs(s.branch(7,14) + 1j*s.branch(7,15))/Vb(3), abs(s.branch(7,16) + 1j*s.branch(7,17))/Vb(4));
fprintf('Sin límites de Q, con 2-3 fuera: la 3-4 queda en %.1f %% y el bus 3 da %.1f Mvar\n\n', ...
        100*I34/s.branch(7,6), s.gen(3,3));

%% 5. 9 BARRAS DE ANDERSON Y FOUAD CONTRA case9
% Datos del curso BUAP (tablas 4 a 7), con la numeración de Anderson y Fouad:
% cargas en 5, 6 y 8; transformadores 1-4, 2-7 y 3-9. Red en 230 kV.
af.version = '2';  af.baseMVA = 100;
%          bus tipo  Pd   Qd  Gs Bs área  Vm   Va  kV  zona Vmax Vmin
af.bus = [  1   3     0    0  0  0   1   1.040 0  16.5  1   1.1  0.9;
            2   2     0    0  0  0   1   1.025 0  18.0  1   1.1  0.9;
            3   2     0    0  0  0   1   1.025 0  13.8  1   1.1  0.9;
            4   1     0    0  0  0   1   1     0  230   1   1.1  0.9;
            5   1   125   50  0  0   1   1     0  230   1   1.1  0.9;
            6   1    90   30  0  0   1   1     0  230   1   1.1  0.9;
            7   1     0    0  0  0   1   1     0  230   1   1.1  0.9;
            8   1   100   35  0  0   1   1     0  230   1   1.1  0.9;
            9   1     0    0  0  0   1   1     0  230   1   1.1  0.9];
%          bus  Pg  Qg  Qmax Qmin   Vg   mBase st Pmax  Pmin
af.gen = [  1    0   0  300 -300  1.040  100   1  9999 -9999;
            2  163   0  100 -100  1.025  100   1  9999 -9999;
            3   85   0  100 -100  1.025  100   1  9999 -9999];
af.gen(:, 11:21) = 0;
%            de a     R       X       B     rA rB rC tap áng st
af.branch = [ 4  5  0.0100  0.0850  0.176  0  0  0  0   0  1;
              4  6  0.0170  0.0920  0.158  0  0  0  0   0  1;
              5  7  0.0320  0.1610  0.306  0  0  0  0   0  1;
              6  9  0.0390  0.1700  0.358  0  0  0  0   0  1;
              7  8  0.0085  0.0720  0.149  0  0  0  0   0  1;
              8  9  0.0119  0.1008  0.209  0  0  0  0   0  1;
              1  4  0       0.0576  0      0  0  0  0   0  1;
              2  7  0       0.0625  0      0  0  0  0   0  1;
              3  9  0       0.0586  0      0  0  0  0   0  1];
af.branch(:, 12:13) = repmat([-360 360], 9, 1);
raf = runpf(af, mpoptQ);
r9c = runpf(loadcase('case9'), mpopt);
mapa = [1 2 3 4 9 5 8 7 6];          % barra de Anderson y Fouad -> bus de case9
fprintf('=== 9 barras (Anderson y Fouad, datos BUAP) contra case9 ===\n');
fprintf(' Barra  Bus case9   |V| (pu)   Ángulo\n');
for k = 1:9
    fprintf('   %d       %d       %.4f   %8.4f°\n', k, mapa(k), raf.bus(k,8), raf.bus(k,9));
end
fprintf('Diferencia máxima contra case9: %.1e pu y %.1e°\n', ...
        max(abs(raf.bus(:,8) - r9c.bus(mapa,8))), max(abs(raf.bus(:,9) - r9c.bus(mapa,9))));
lossAF = get_losses(raf);
fprintf('Compensador: %.2f MW y %.2f Mvar; G2 %.2f Mvar; G3 %.2f Mvar; pérdidas %.3f MW\n\n', ...
        raf.gen(1,2), raf.gen(1,3), raf.gen(2,3), raf.gen(3,3), sum(real(lossAF)));

%% 6. SISTEMA DE 9 BUSES DEL LIBRO CONTRA POWERWORLD
% Mismas impedancias y cargas que case9; despacho y consignas de la tabla 4.5
m9 = loadcase('case9');
m9.gen(:,2) = [65; 165; 85];
m9.gen(:,6) = [1.03; 1.02; 1.02];
r9 = runpf(m9, mpopt);
Vpw9 = [1.03000 1.02000 1.02000 1.01633 1.00388 1.02620 1.00941 1.01942 0.98656]';
Apw9 = [0 9.6511 4.8370 -2.2009 -3.6691 2.1094 0.8987 3.9594 -3.9545]';
fprintf('=== 9 buses del libro (Ejemplo 4.1): MATPOWER y PowerWorld ===\n');
fprintf(' Bus  |V| MATPOWER  PowerWorld   Áng MATPOWER  PowerWorld\n');
for i = 1:9
    fprintf('  %d     %.5f     %.5f     %8.4f°   %8.4f°\n', i, r9.bus(i,8), Vpw9(i), r9.bus(i,9), Apw9(i));
end
fprintf('Diferencia máxima: %.1e pu y %.1e°\n', max(abs(r9.bus(:,8) - Vpw9)), max(abs(r9.bus(:,9) - Apw9)));
[loss9, f9, t9] = get_losses(r9);
fprintf('Compensador: %.2f MW y %.2f Mvar; pérdidas %.3f MW\n', r9.gen(1,2), r9.gen(1,3), sum(real(loss9)));
