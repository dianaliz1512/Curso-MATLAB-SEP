%% =========================================================================
%  SESIÓN 10 · MATPOWER: FLUJOS DE CARGA CON UNA HERRAMIENTA DE REFERENCIA
%  Curso MATLAB para Sistemas Eléctricos de Potencia | EPSOL
%
%  1. Revisa si MATPOWER está instalado (si no, usa el Newton-Raphson del curso)
%  2. Pasa el sistema de 3 buses del módulo 07 al formato de MATPOWER (mpc)
%  3. Resuelve el 3 buses y lo compara contra el NR programado a mano
%  4. Resuelve el IEEE 9 buses (case9) e imprime tensiones, flujos y pérdidas
%  5. Compara makeYbus contra la función armarYbus del curso
%  6. Contingencias N-1: saca cada línea con un for y revisa tensiones y carga
%
%  MATPOWER es gratuito: https://matpower.org  (se descomprime y se corre
%  install_matpower una sola vez). Sin MATPOWER el script corre completo con
%  el NR del curso y los datos de case9 escritos aquí mismo.
% =========================================================================
clc; clear; close all;

%% 1. ¿TENEMOS MATPOWER?
hayMP = exist('runpf', 'file') == 2;
if hayMP
    mpopt = mpoption('pf.alg', 'NR', 'pf.tol', 1e-8, 'verbose', 0, 'out.all', 0);
    fprintf('MATPOWER encontrado: se compara runpf contra el NR del curso.\n\n');
else
    fprintf('MATPOWER no está en el path: se usa solo el NR del curso.\n');
    fprintf('Para instalarlo: descomprime matpower y corre install_matpower.\n\n');
end

%% 2. EL SISTEMA DE 3 BUSES DEL MÓDULO 07 EN FORMATO MATPOWER
mpc3 = caso3buses();

%% 3. 3 BUSES: NR DEL CURSO CONTRA runpf
r3 = nrCurso(mpc3);
fprintf('=== Sistema de 3 buses (módulo 07) ===\n');
fprintf('NR del curso: %d iteraciones\n', r3.it);
imprimirBuses(r3);
if hayMP
    m3 = runpf(mpc3, mpopt);
    dV = max(abs(m3.bus(:,8) - abs(r3.V)));
    fprintf('Diferencia máxima de |V| contra runpf: %.1e pu\n', dV);
end
fprintf('\n');

%% 4. IEEE 9 BUSES (case9)
if hayMP, mpc9 = loadcase('case9'); else, mpc9 = caso9(); end
r9 = nrCurso(mpc9);
fprintf('=== IEEE 9 buses (case9) ===\n');
fprintf('NR del curso: %d iteraciones\n', r9.it);
imprimirBuses(r9);
imprimirRamas(r9);
if hayMP
    m9 = runpf(mpc9, mpopt);
    fprintf('Diferencia máxima de |V| contra runpf: %.1e pu\n', max(abs(m9.bus(:,8) - abs(r9.V))));
    [loss, fchg, tchg] = get_losses(m9);              % pérdidas serie y carga capacitiva
    fprintf('get_losses de MATPOWER: %.3f MW y %.3f Mvar de pérdidas, %.3f Mvar de las líneas\n', ...
            sum(real(loss)), sum(imag(loss)), sum(fchg + tchg));
end
fprintf('\n');

%% 5. makeYbus CONTRA armarYbus
Ycurso = armarYbus(mpc9);
if hayMP
    Ymp = full(makeYbus(ext2int(mpc9)));
    fprintf('Diferencia máxima entre makeYbus y armarYbus: %.1e\n', max(abs(Ymp(:) - Ycurso(:))));
end
fprintf('Y(5,5) de case9 = %.4f %+.4fj pu (incluye la mitad de la B de las líneas 4-5 y 5-6)\n\n', ...
        real(Ycurso(5,5)), imag(Ycurso(5,5)));

%% 6. CONTINGENCIAS N-1 EN case9
fprintf('=== Contingencias N-1 (case9) ===\n');
fprintf(' Rama   ¿Isla?   Vmín (bus)      Carga máx (rama)\n');
nl = size(mpc9.branch, 1);
for k = 1:nl
    c = mpc9;  c.branch(k, 11) = 0;                    % columna 11 = BR_STATUS
    de = c.branch(k,1);  a = c.branch(k,2);
    if ~conectado(c)
        fprintf(' %d-%d    sí       (un generador queda aislado: no se resuelve)\n', de, a);
        continue
    end
    if hayMP, s = runpf(c, mpopt); V = s.bus(:,8); carga = cargaRamas(s); ok = s.success;
    else,     s = nrCurso(c);      V = abs(s.V);   carga = s.carga;      ok = s.ok;
    end
    if ~ok
        fprintf(' %d-%d    no       (el flujo no converge: revisar el caso)\n', de, a);
        continue
    end
    [vmin, bmin] = min(V);  [cmax, rmax] = max(carga);
    aviso = '';
    if vmin < 0.95, aviso = '  <-- tensión baja'; end
    if cmax > 100,  aviso = [aviso '  <-- sobrecarga']; end
    fprintf(' %d-%d    no       %.4f (%d)    %5.1f %% (%d-%d)%s\n', de, a, vmin, bmin, ...
            cmax, c.branch(rmax,1), c.branch(rmax,2), aviso);
end

%% ======================= DATOS =========================================
function mpc = caso3buses()
% Sistema del módulo 07 en formato MATPOWER (versión 2)
mpc.version = '2';  mpc.baseMVA = 100;
%            bus tipo  Pd   Qd  Gs Bs área  Vm    Va  baseKV zona Vmax Vmin
mpc.bus = [   1   3     0    0  0  0  1   1.05   0   230    1   1.1  0.9;
              2   1   400  250  0  0  1   1.00   0   230    1   1.1  0.9;
              3   2     0    0  0  0  1   1.04   0   230    1   1.1  0.9];
%            bus  Pg  Qg  Qmax  Qmin   Vg   mBase st  Pmax Pmin
mpc.gen = [   1    0   0   999  -999  1.05  100   1   999   0;
              3  200   0   999  -999  1.04  100   1   999   0];
%           de a   r       x      b  rateA rateB rateC tap ang st angmin angmax
mpc.branch = [1 2 0.02   0.04    0   0 0 0  0  0  1 -360 360;
              1 3 0.01   0.03    0   0 0 0  0  0  1 -360 360;
              2 3 0.0125 0.025   0   0 0 0  0  0  1 -360 360];
end

function mpc = caso9()
% IEEE 9 buses, mismos datos que case9.m de MATPOWER
mpc.version = '2';  mpc.baseMVA = 100;
mpc.bus = [1 3   0  0 0 0 1 1 0 345 1 1.1 0.9;
           2 2   0  0 0 0 1 1 0 345 1 1.1 0.9;
           3 2   0  0 0 0 1 1 0 345 1 1.1 0.9;
           4 1   0  0 0 0 1 1 0 345 1 1.1 0.9;
           5 1  90 30 0 0 1 1 0 345 1 1.1 0.9;
           6 1   0  0 0 0 1 1 0 345 1 1.1 0.9;
           7 1 100 35 0 0 1 1 0 345 1 1.1 0.9;
           8 1   0  0 0 0 1 1 0 345 1 1.1 0.9;
           9 1 125 50 0 0 1 1 0 345 1 1.1 0.9];
%           bus  Pg     Qg    Qmax  Qmin   Vg    mBase st Pmax Pmin
mpc.gen = [1   72.3  27.03  300  -300  1.04   100  1  250  10;
           2  163     6.54  300  -300  1.025  100  1  300  10;
           3   85   -10.95  300  -300  1.025  100  1  270  10];
mpc.branch = [1 4 0      0.0576 0     250 250 250 0 0 1 -360 360;
              4 5 0.017  0.092  0.158 250 250 250 0 0 1 -360 360;
              5 6 0.039  0.17   0.358 150 150 150 0 0 1 -360 360;
              3 6 0      0.0586 0     300 300 300 0 0 1 -360 360;
              6 7 0.0119 0.1008 0.209 150 150 150 0 0 1 -360 360;
              7 8 0.0085 0.072  0.149 250 250 250 0 0 1 -360 360;
              8 2 0      0.0625 0     250 250 250 0 0 1 -360 360;
              8 9 0.032  0.161  0.306 250 250 250 0 0 1 -360 360;
              9 4 0.01   0.085  0.176 250 250 250 0 0 1 -360 360];
end

%% ======================= FUNCIONES LOCALES ==============================
function Y = armarYbus(mpc)
% Ybus con modelo π y tap del lado "de" (misma convención que MATPOWER)
    n = size(mpc.bus, 1);  Y = zeros(n);
    for r = 1:size(mpc.branch, 1)
        br = mpc.branch(r,:);
        if br(11) == 0, continue, end                 % rama fuera de servicio
        i = br(1);  j = br(2);
        ys = 1/(br(3) + 1j*br(4));  bc = br(5);
        t = br(9);  if t == 0, t = 1; end
        t = t*exp(1j*deg2rad(br(10)));
        Y(i,i) = Y(i,i) + (ys + 1j*bc/2)/abs(t)^2;
        Y(j,j) = Y(j,j) +  ys + 1j*bc/2;
        Y(i,j) = Y(i,j) - ys/conj(t);
        Y(j,i) = Y(j,i) - ys/t;
    end
    Y = Y + diag((mpc.bus(:,5) + 1j*mpc.bus(:,6))/mpc.baseMVA);   % Gs y Bs
end

function r = nrCurso(mpc)
% Newton-Raphson del módulo 07, leyendo los datos de una estructura mpc
    Sb = mpc.baseMVA;  n = size(mpc.bus, 1);  Y = armarYbus(mpc);
    tipo = mpc.bus(:,2);  pv = find(tipo == 2);  pq = find(tipo == 1);  pvpq = [pv; pq];
    g = mpc.gen(mpc.gen(:,8) == 1, :);
    Pg = accumarray(g(:,1), g(:,2), [n 1]);
    Vm = mpc.bus(:,8);  Vm(g(:,1)) = g(:,6);           % los generadores fijan su |V|
    V  = Vm .* exp(1j*deg2rad(mpc.bus(:,9)));
    Pesp = (Pg - mpc.bus(:,3))/Sb;  Qesp = -mpc.bus(:,4)/Sb;
    for it = 1:30
        S  = V .* conj(Y*V);
        F  = [Pesp(pvpq) - real(S(pvpq)); Qesp(pq) - imag(S(pq))];
        if max(abs(F)) < 1e-8, break, end
        I   = Y*V;
        dVa = 1j*diag(V)*conj(diag(I) - Y*diag(V));
        dVm = diag(V)*conj(Y*diag(V./abs(V))) + conj(diag(I))*diag(V./abs(V));
        J = [real(dVa(pvpq,pvpq)) real(dVm(pvpq,pq)); imag(dVa(pq,pvpq)) imag(dVm(pq,pq))];
        dx = J \ F;
        th = angle(V);  m = abs(V);
        th(pvpq) = th(pvpq) + dx(1:numel(pvpq));
        m(pq)    = m(pq)    + dx(numel(pvpq)+1:end);
        V = m .* exp(1j*th);
    end
    r.ok = max(abs(F)) < 1e-8;  r.it = it - 1;  r.V = V;  r.S = V .* conj(Y*V) * Sb + (mpc.bus(:,3) + 1j*mpc.bus(:,4));
    % Flujos por rama, en MVA, medidos en cada extremo
    nl = size(mpc.branch, 1);  r.Sde = zeros(nl,1);  r.Sa = zeros(nl,1);  r.carga = zeros(nl,1);
    r.Sser = zeros(nl,1);  r.Qcap = zeros(nl,1);
    for k = 1:nl
        br = mpc.branch(k,:);  if br(11) == 0, continue, end
        i = br(1); j = br(2);  ys = 1/(br(3) + 1j*br(4));  bc = br(5);
        t = br(9); if t == 0, t = 1; end;  t = t*exp(1j*deg2rad(br(10)));
        Iij = (V(i)/t - V(j))*ys/conj(t) + 1j*bc/2*V(i)/abs(t)^2;
        Iji = (V(j) - V(i)/t)*ys + 1j*bc/2*V(j);
        r.Sde(k) = V(i)*conj(Iij)*Sb;  r.Sa(k) = V(j)*conj(Iji)*Sb;
        Is = (V(i)/t - V(j))*ys;                       % corriente por la impedancia serie
        r.Sser(k) = abs(Is)^2/ys*Sb;                   % I²R + jI²X: pérdidas de la rama
        r.Qcap(k) = bc/2*(abs(V(i)/t)^2 + abs(V(j))^2)*Sb;   % Mvar que genera la B de la línea
        if br(6) > 0, r.carga(k) = 100*max(abs([r.Sde(k) r.Sa(k)]))/br(6); end
    end
    r.perd = sum(r.Sde + r.Sa);  r.mpc = mpc;
end

function imprimirBuses(r)
    fprintf(' Bus   |V| (pu)   Ángulo    P gen (MW)  Q gen (Mvar)\n');
    for i = 1:numel(r.V)
        fprintf('  %d    %.4f   %8.4f°   %9.2f   %9.2f\n', i, abs(r.V(i)), rad2deg(angle(r.V(i))), ...
                real(r.S(i)), imag(r.S(i)));
    end
end

function imprimirRamas(r)
    b = r.mpc.branch;
    fprintf(' Rama   P de→a (MW)  Q de→a (Mvar)  Carga    Pérdidas (MW)\n');
    for k = 1:size(b,1)
        fprintf('  %d-%d   %9.2f    %9.2f     %5.1f %%   %7.3f\n', b(k,1), b(k,2), real(r.Sde(k)), ...
                imag(r.Sde(k)), r.carga(k), real(r.Sde(k) + r.Sa(k)));
    end
    fprintf('Pérdidas totales: %.3f MW y %.3f Mvar (I²R e I²X de las ramas)\n', ...
            real(sum(r.Sser)), imag(sum(r.Sser)));
    fprintf('Mvar que generan las líneas por su capacitancia: %.3f Mvar\n', sum(r.Qcap));
    fprintf('Balance de Q en las ramas: %.3f - %.3f = %.3f Mvar\n', ...
            imag(sum(r.Sser)), sum(r.Qcap), imag(r.perd));
end

function c = cargaRamas(s)
% Carga en % de rateA con los flujos que deja runpf (columnas 14 a 17)
    Smax = max(abs(s.branch(:,14) + 1j*s.branch(:,15)), abs(s.branch(:,16) + 1j*s.branch(:,17)));
    c = 100*Smax ./ s.branch(:,6);  c(s.branch(:,11) == 0) = 0;
end

function ok = conectado(mpc)
% Recorre la red desde el bus 1 y revisa que se llegue a todos los buses
    n = size(mpc.bus, 1);  b = mpc.branch(mpc.branch(:,11) == 1, 1:2);
    visto = false(n,1);  visto(1) = true;  pila = 1;
    while ~isempty(pila)
        k = pila(end);  pila(end) = [];
        vec = [b(b(:,1) == k, 2); b(b(:,2) == k, 1)];
        nuevos = vec(~visto(vec));  visto(nuevos) = true;  pila = [pila; nuevos(:)];
    end
    ok = all(visto);
end
