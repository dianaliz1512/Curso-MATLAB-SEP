%% =========================================================================
%  SESIÓN 11 · POWERWORLD: VALORES DE REFERENCIA Y COMPARACIÓN EN MATLAB
%  Curso MATLAB para Sistemas Eléctricos de Potencia | EPSOL
%
%  PowerWorld Simulator corre en Windows. Este script hace la otra mitad:
%  1. Calcula en MATLAB el flujo de carga del IEEE 9 buses (los mismos datos
%     que se capturan en PowerWorld) y la falla trifásica en cada bus
%  2. Calcula la falla monofásica en el bus 5 con componentes simétricas
%  3. Si existe el archivo powerworld_buses.csv (exportado desde PowerWorld),
%     lo lee y compara bus por bus
%
%  Supuestos de las fallas: X" de los generadores en la base de 100 MVA
%  (G1 0.0608, G2 0.1198, G3 0.1813), X2 = X1, transformadores elevadores
%  Δ–Yg (aterrizados del lado de 345 kV), líneas con Z0 = 3·Z1, cargas como
%  impedancia constante y tensiones de prefalla del flujo de carga.
% =========================================================================
clc; clear; close all;

%% 1. FLUJO DE CARGA DE REFERENCIA
mpc = caso9();
r   = nrCurso(mpc);
fprintf('=== Flujo de carga IEEE 9 buses (referencia MATLAB) ===\n');
fprintf(' Bus   |V| (pu)    Ángulo\n');
for i = 1:9, fprintf('  %d    %.4f   %8.4f°\n', i, abs(r.V(i)), rad2deg(angle(r.V(i)))); end
fprintf('Generador 1 (slack): %.2f MW, %.2f Mvar\n', real(r.S(1)), imag(r.S(1)));
fprintf('Pérdidas: %.3f MW\n\n', real(r.perd));

%% 2. FALLA TRIFÁSICA EN CADA BUS (Zbus con generadores y cargas)
Sb  = mpc.baseMVA;   kV = 345;   Ib = Sb/(sqrt(3)*kV);          % kA base en 345 kV
Xg  = [0.0608 0.1198 0.1813];                                    % X" en pu
Y1  = armarYbus(mpc);
for g = 1:3, k = mpc.gen(g,1); Y1(k,k) = Y1(k,k) + 1/(1j*Xg(g)); end
Ycarga = (mpc.bus(:,3) - 1j*mpc.bus(:,4))/Sb ./ abs(r.V).^2;    % carga como admitancia
Y1  = Y1 + diag(Ycarga);
Z1  = inv(Y1);
fprintf('=== Falla trifásica franca, prefalla del flujo de carga ===\n');
fprintf(' Bus   |Zkk| (pu)   If (pu)    If (kA)   Scc (MVA)\n');
I3 = zeros(9,1);
for k = 1:9
    I3(k) = abs(r.V(k)/Z1(k,k));
    fprintf('  %d    %.4f      %6.3f     %6.3f    %7.1f\n', k, abs(Z1(k,k)), I3(k), I3(k)*Ib, I3(k)*Sb);
end
fprintf('\n');

%% 3. FALLA MONOFÁSICA EN EL BUS 5
% Secuencia cero: líneas con 3·Z1 (sin capacitancia), transformadores Δ–Yg
% conectan su bus de 345 kV a tierra con su reactancia; los generadores
% quedan del lado Δ y no aportan corriente de secuencia cero.
Y0 = zeros(9);
for kr = 1:size(mpc.branch,1)
    br = mpc.branch(kr,:);  i = br(1);  j = br(2);
    if br(3) == 0                                  % transformador elevador
        alta = max(i,j);                           % los buses 4, 6 y 8 son de 345 kV
        Y0(alta,alta) = Y0(alta,alta) + 1/(1j*br(4));
    else
        y = 1/(3*(br(3) + 1j*br(4)));
        Y0(i,i) = Y0(i,i) + y;  Y0(j,j) = Y0(j,j) + y;  Y0(i,j) = Y0(i,j) - y;  Y0(j,i) = Y0(j,i) - y;
    end
end
% Las cargas se toman sin aterrizar: no entran en la red de secuencia cero
alta = 4:9;                                         % los buses 1 a 3 quedan del lado Δ
Z0 = zeros(9);  Z0(alta,alta) = inv(Y0(alta,alta));
Z2 = Z1;                                            % X2 = X1
k = 5;   a = exp(1j*2*pi/3);   A = [1 1 1; 1 a^2 a; 1 a a^2];
I0 = r.V(k)/(Z1(k,k) + Z2(k,k) + Z0(k,k));
Iabc = A*[I0; I0; I0];
fprintf('=== Falla monofásica a-T en el bus 5 ===\n');
fprintf('Z1 = %.4f%+.4fj   Z0 = %.4f%+.4fj  (pu)\n', real(Z1(k,k)), imag(Z1(k,k)), real(Z0(k,k)), imag(Z0(k,k)));
fprintf('Ia = %.3f pu = %.3f kA   (la trifásica en el bus 5 da %.3f kA)\n\n', abs(Iabc(1)), abs(Iabc(1))*Ib, I3(5)*Ib);

%% 4. COMPARAR CONTRA LO QUE EXPORTA POWERWORLD
% En PowerWorld: Case Information > Buses, clic derecho > Save As > CSV.
% Deja las columnas Number, PU Volt y Angle (Deg) en ese orden.
archivo = 'powerworld_buses.csv';
if exist(archivo, 'file')
    pw = dlmread(archivo, ',', 2, 0);              % PowerWorld pone 2 renglones de encabezado
    pw = sortrows(pw(:,1:3), 1);
    dV = pw(:,2) - abs(r.V);   dA = pw(:,3) - rad2deg(angle(r.V));
    fprintf('=== MATLAB contra PowerWorld ===\n Bus   ΔV (pu)     Δángulo (°)\n');
    for i = 1:9, fprintf('  %d    %+.5f    %+.4f\n', pw(i,1), dV(i), dA(i)); end
    if max(abs(dV)) < 1e-3, fprintf('Coinciden: diferencia máxima %.1e pu\n', max(abs(dV)));
    else, fprintf('Revisa datos: hay diferencias mayores a 0.001 pu\n'); end
else
    fprintf('No encontré %s. Exporta los buses desde PowerWorld y vuelve a correr.\n', archivo);
end

%% ======================= DATOS Y FUNCIONES ==============================
function mpc = caso9()
% IEEE 9 buses, mismos datos que case9.m de MATPOWER (lo que se captura en PowerWorld)
mpc.baseMVA = 100;
mpc.bus = [1 3 0 0 0 0 1 1 0 345 1 1.1 0.9;  2 2 0 0 0 0 1 1 0 345 1 1.1 0.9;
           3 2 0 0 0 0 1 1 0 345 1 1.1 0.9;  4 1 0 0 0 0 1 1 0 345 1 1.1 0.9;
           5 1 90 30 0 0 1 1 0 345 1 1.1 0.9; 6 1 0 0 0 0 1 1 0 345 1 1.1 0.9;
           7 1 100 35 0 0 1 1 0 345 1 1.1 0.9; 8 1 0 0 0 0 1 1 0 345 1 1.1 0.9;
           9 1 125 50 0 0 1 1 0 345 1 1.1 0.9];
mpc.gen = [1 0 0 300 -300 1 100 1 250 10;  2 163 0 300 -300 1 100 1 300 10;
           3 85 0 300 -300 1 100 1 270 10];
mpc.branch = [1 4 0 0.0576 0 250 250 250 0 0 1 -360 360;
              4 5 0.017 0.092 0.158 250 250 250 0 0 1 -360 360;
              5 6 0.039 0.17 0.358 150 150 150 0 0 1 -360 360;
              3 6 0 0.0586 0 300 300 300 0 0 1 -360 360;
              6 7 0.0119 0.1008 0.209 150 150 150 0 0 1 -360 360;
              7 8 0.0085 0.072 0.149 250 250 250 0 0 1 -360 360;
              8 2 0 0.0625 0 250 250 250 0 0 1 -360 360;
              8 9 0.032 0.161 0.306 250 250 250 0 0 1 -360 360;
              9 4 0.01 0.085 0.176 250 250 250 0 0 1 -360 360];
end

function Y = armarYbus(mpc)
    n = size(mpc.bus, 1);  Y = zeros(n);
    for r = 1:size(mpc.branch, 1)
        br = mpc.branch(r,:);  if br(11) == 0, continue, end
        i = br(1);  j = br(2);  ys = 1/(br(3) + 1j*br(4));  bc = br(5);
        Y(i,i) = Y(i,i) + ys + 1j*bc/2;   Y(j,j) = Y(j,j) + ys + 1j*bc/2;
        Y(i,j) = Y(i,j) - ys;             Y(j,i) = Y(j,i) - ys;
    end
end

function r = nrCurso(mpc)
% Newton-Raphson del módulo 07 con los datos de una estructura mpc
    Sb = mpc.baseMVA;  n = size(mpc.bus, 1);  Y = armarYbus(mpc);
    tipo = mpc.bus(:,2);  pv = find(tipo == 2);  pq = find(tipo == 1);  pvpq = [pv; pq];
    Pg = accumarray(mpc.gen(:,1), mpc.gen(:,2), [n 1]);
    Vm = ones(n,1);  Vm(mpc.gen(:,1)) = mpc.gen(:,6);  V = Vm;
    Pesp = (Pg - mpc.bus(:,3))/Sb;  Qesp = -mpc.bus(:,4)/Sb;
    for it = 1:30
        S = V .* conj(Y*V);
        F = [Pesp(pvpq) - real(S(pvpq)); Qesp(pq) - imag(S(pq))];
        if max(abs(F)) < 1e-8, break, end
        I = Y*V;
        dVa = 1j*diag(V)*conj(diag(I) - Y*diag(V));
        dVm = diag(V)*conj(Y*diag(V./abs(V))) + conj(diag(I))*diag(V./abs(V));
        J = [real(dVa(pvpq,pvpq)) real(dVm(pvpq,pq)); imag(dVa(pq,pvpq)) imag(dVm(pq,pq))];
        dx = J \ F;  th = angle(V);  m = abs(V);
        th(pvpq) = th(pvpq) + dx(1:numel(pvpq));  m(pq) = m(pq) + dx(numel(pvpq)+1:end);
        V = m .* exp(1j*th);
    end
    r.V = V;  S = V .* conj(Y*V);  r.S = S*Sb + (mpc.bus(:,3) + 1j*mpc.bus(:,4));
    r.perd = sum(S)*Sb;
end
