%% =========================================================================
%  FLUJOS DE CARGA: GAUSS-SEIDEL Y NEWTON-RAPHSON
%  Curso MATLAB para Sistemas Eléctricos de Potencia | CENACE
%
%  Sistema de 3 buses (ejemplo clásico de libro, Sbase = 100 MVA):
%    Bus 1: compensador (slack)  V = 1.05 ∠ 0°
%    Bus 2: carga (PQ)           Pd = 400 MW, Qd = 250 Mvar
%    Bus 3: generador (PV)       Pg = 200 MW, V = 1.04
%    Líneas: 1-2 (0.02 + j0.04), 1-3 (0.01 + j0.03), 2-3 (0.0125 + j0.025) pu
%
%  Qué hace:
%    1. Arma la Ybus (misma función de las sesiones anteriores)
%    2. Resuelve el flujo con Gauss-Seidel y con Newton-Raphson
%    3. Compara iteraciones y convergencia de los dos métodos
%    4. Calcula la potencia del compensador, los flujos y las pérdidas
%    5. (Opcional) valida contra MATPOWER si está instalado
% =========================================================================
clc; clear; close all;

%% 1. DATOS
Sb = 100;                                  % MVA base
% bus: [número  tipo  |V|   ángulo(°)  Pg(MW)  Qg(Mvar)  Pd(MW)  Qd(Mvar)]
% tipo: 1 = compensador (slack), 2 = PV (generador), 3 = PQ (carga)
bus = [1  1  1.05  0    0    0    0    0;
       2  3  1.00  0    0    0  400  250;
       3  2  1.04  0  200    0    0    0];
% líneas: [desde  hacia  R  X]  (pu)
linea = [1 2 0.02   0.04;
         1 3 0.01   0.03;
         2 3 0.0125 0.025];

tol = 1e-6;  maxIt = 100;
n    = size(bus, 1);
tipo = bus(:,2);
pv   = find(tipo == 2);   pq = find(tipo == 3);   pvpq = [pv; pq];
Pesp = (bus(:,5) - bus(:,7)) / Sb;         % potencia neta especificada (pu)
Qesp = (bus(:,6) - bus(:,8)) / Sb;
V0   = bus(:,3) .* exp(1j*deg2rad(bus(:,4)));   % arranque: perfil plano + V de PV y slack

%% 2. YBUS
Y = armarYbus(linea, n);
disp('Ybus (pu) ='); disp(Y);

%% 3. GAUSS-SEIDEL
V = V0;  errGS = [];  alfa = 1.0;          % alfa > 1 acelera (factor de aceleración)
for it = 1:maxIt
    Vant = V;
    for i = 2:n                            % el bus 1 (slack) no se calcula
        if tipo(i) == 2                    % bus PV: primero se calcula su Q
            Qesp(i) = -imag(conj(V(i)) * (Y(i,:)*V));
        end
        Vi = ((Pesp(i) - 1j*Qesp(i))/conj(V(i)) - (Y(i,:)*V - Y(i,i)*V(i))) / Y(i,i);
        V(i) = V(i) + alfa*(Vi - V(i));
        if tipo(i) == 2                    % bus PV: se respeta su |V| y se queda el ángulo
            V(i) = abs(V0(i)) * exp(1j*angle(V(i)));
        end
    end
    errGS(end+1) = max(abs(V - Vant));     %#ok<SAGROW>
    if errGS(end) < tol, break; end
end
Vgs = V;  itGS = it;
fprintf('\nGauss-Seidel convergió en %d iteraciones\n', itGS);

%% 4. NEWTON-RAPHSON (forma polar)
V = V0;  errNR = [];
Pesp = (bus(:,5) - bus(:,7)) / Sb;  Qesp = (bus(:,6) - bus(:,8)) / Sb;
for it = 1:maxIt
    S  = V .* conj(Y*V);                   % potencia calculada en cada bus
    dP = Pesp(pvpq) - real(S(pvpq));       % desajustes de P (buses PV y PQ)
    dQ = Qesp(pq)   - imag(S(pq));         % desajustes de Q (solo PQ)
    F  = [dP; dQ];
    errNR(end+1) = max(abs(F));            %#ok<SAGROW>
    if errNR(end) < tol, break; end
    % Jacobiano: derivadas de S respecto al ángulo y a la magnitud de V
    I   = Y*V;
    dVa = 1j*diag(V)*conj(diag(I) - Y*diag(V));
    dVm = diag(V)*conj(Y*diag(V./abs(V))) + conj(diag(I))*diag(V./abs(V));
    J = [real(dVa(pvpq,pvpq))  real(dVm(pvpq,pq));
         imag(dVa(pq,pvpq))    imag(dVm(pq,pq))];
    dx = J \ F;                            % se resuelve con \ (no con inv)
    th = angle(V);  Vm = abs(V);
    th(pvpq) = th(pvpq) + dx(1:numel(pvpq));
    Vm(pq)   = Vm(pq)   + dx(numel(pvpq)+1:end);
    V = Vm .* exp(1j*th);
end
Vnr = V;  itNR = it - 1;
fprintf('Newton-Raphson convergió en %d iteraciones\n\n', itNR);

%% 5. RESULTADOS
S = Vnr .* conj(Y*Vnr) * Sb;               % MVA inyectados en cada bus
fprintf('%4s %10s %10s %12s %12s\n', 'Bus', '|V| (pu)', 'Ángulo', 'P iny (MW)', 'Q iny (Mvar)');
for i = 1:n
    fprintf('%4d %10.4f %9.4f° %12.2f %12.2f\n', i, abs(Vnr(i)), rad2deg(angle(Vnr(i))), real(S(i)), imag(S(i)));
end
fprintf('\nCompensador (bus 1): P = %.2f MW, Q = %.2f Mvar\n', real(S(1)), imag(S(1)));
fprintf('Generador PV (bus 3): Q necesaria para sostener %.2f pu = %.2f Mvar\n', bus(3,3), imag(S(3)));
fprintf('Diferencia máxima entre GS y NR: %.2e pu\n\n', max(abs(Vgs - Vnr)));

fprintf('%9s %14s %14s %14s\n', 'Línea', 'S envío (MVA)', 'S recibo (MVA)', 'Pérdidas (MVA)');
Ptot = 0;  Qtot = 0;
for k = 1:size(linea, 1)
    i = linea(k,1);  j = linea(k,2);  y = 1/(linea(k,3) + 1j*linea(k,4));
    Sij = Vnr(i)*conj((Vnr(i) - Vnr(j))*y) * Sb;
    Sji = Vnr(j)*conj((Vnr(j) - Vnr(i))*y) * Sb;
    fprintf('%5d-%-3d %7.1f%+7.1fj %7.1f%+7.1fj %7.2f%+7.2fj\n', i, j, real(Sij), imag(Sij), ...
        real(Sji), imag(Sji), real(Sij+Sji), imag(Sij+Sji));
    Ptot = Ptot + real(Sij + Sji);  Qtot = Qtot + imag(Sij + Sji);
end
fprintf('Pérdidas totales: %.2f MW y %.2f Mvar\n', Ptot, Qtot);

%% 6. CONVERGENCIA DE LOS DOS MÉTODOS
figure('Name', 'Convergencia', 'Color', 'w');
semilogy(1:numel(errGS), errGS, 'o-', 'Color', [0.10 0.36 0.85], 'LineWidth', 1.6);  hold on;
semilogy(1:numel(errNR), errNR, 's-', 'Color', [0.91 0.40 0.05], 'LineWidth', 1.8);
semilogy([1 numel(errGS)], [tol tol], 'k:');
grid on;  xlabel('Iteración');  ylabel('Error (pu)');
legend({sprintf('Gauss-Seidel (%d iteraciones)', itGS), sprintf('Newton-Raphson (%d iteraciones)', itNR), 'Tolerancia'});
title('Gauss-Seidel contra Newton-Raphson');

%% 7. (OPCIONAL) VALIDACIÓN CON MATPOWER
if exist('runpf', 'file') == 2
    mpc.version = '2';  mpc.baseMVA = Sb;
    mpc.bus = [1 3 0 0 0 0 1 1.05 0 230 1 1.1 0.9;
               2 1 400 250 0 0 1 1 0 230 1 1.1 0.9;
               3 2 0 0 0 0 1 1.04 0 230 1 1.1 0.9];
    mpc.gen = [1 0 0 999 -999 1.05 100 1 999 0;
               3 200 0 999 -999 1.04 100 1 999 0];
    mpc.branch = [linea(:,1:4) zeros(3,1) zeros(3,3) zeros(3,2) ones(3,1) -360*ones(3,1) 360*ones(3,1)];
    r = runpf(mpc, mpoption('verbose', 0, 'out.all', 0));
    Vmp = r.bus(:,8) .* exp(1j*deg2rad(r.bus(:,9)));
    fprintf('\nMATPOWER: diferencia máxima con nuestro NR = %.2e pu\n', max(abs(Vmp - Vnr)));
else
    fprintf('\n(MATPOWER no está instalado: se omite la validación)\n');
end

%% ======================= FUNCIÓN LOCAL ==================================
function Y = armarYbus(ramas, n)
    Y = zeros(n);
    for r = 1:size(ramas, 1)
        i = ramas(r,1);  j = ramas(r,2);  y = 1/(ramas(r,3) + 1j*ramas(r,4));
        Y(i,i) = Y(i,i) + y;   Y(j,j) = Y(j,j) + y;
        Y(i,j) = Y(i,j) - y;   Y(j,i) = Y(j,i) - y;
    end
end
