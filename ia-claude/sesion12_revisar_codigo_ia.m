%% =========================================================================
%  SESIÓN 12 · REVISIÓN DE CÓDIGO GENERADO CON IA
%  Curso MATLAB para Sistemas Eléctricos de Potencia | EPSOL
%
%  Pruebas de propiedades a la Ybus (simetría y suma de renglones) y dos
%  versiones con error de una falla trifásica contra la referencia del
%  módulo 03 (12.84 kA). verificar() deja la comparación en el script.
%  Regla: no se cargan datos de CENACE ni de clientes en la IA. Se trabaja
%  con un sistema de ejemplo y el código revisado se corre en local.
% =========================================================================
clc; clear; close all;

%% 1. DATOS DEL SISTEMA DE EJEMPLO (módulo 03, Sbase = 100 MVA)
Ib   = 100/(sqrt(3)*0.48);        % corriente base en 0.48 kV [kA]
zred = 0.1i;  zT = 10i;  zmot = 250i;  zcab = 7.6823 + 7.4219i;
% Nodos: 1 = 23 kV | 2 = 0.48 kV | 3 y 4 = terminales de los motores
ramas = [1 0 zred; 1 2 zT; 2 3 zcab; 2 4 zcab; 3 0 zmot; 4 0 zmot];
Iref  = 12.84;                    % kA, resultado del módulo 03

%% 2. PRUEBAS DE PROPIEDADES A LA YBUS
% Propiedades de cualquier Ybus correcta, sin importar cómo se armó
Yok  = armarYbus(ramas, 4);       % la función del curso
Ymal = ybusIA(ramas, 4);          % la versión con el error
fprintf('=== Pruebas a la Ybus ===\n');
pruebasYbus(Yok,  ramas, 'armarYbus del curso');
pruebasYbus(Ymal, ramas, 'versión de la IA');

%% 3. FALLA TRIFÁSICA: LA VERSIÓN DE LA IA CONTRA LA REFERENCIA
fprintf('\n=== Falla trifásica en el bus de 0.48 kV ===\n');
Ia1 = fallaIA(zred, zT);                           % versión 1 de la IA
verificar(Ia1, Iref, 0.01, 'IA versión 1 (sin motores)');
Ia2 = fallaIA_kV(ramas);                           % versión 2 de la IA
verificar(Ia2, Iref, 0.01, 'IA versión 2 (base en 23 kV)');
Z   = inv(Yok);                                    % versión corregida
Iok = abs(1/Z(2,2))*Ib;
verificar(Iok, Iref, 0.01, 'versión corregida');

%% ======================= FUNCIONES LOCALES ==============================
function Y = armarYbus(ramas, n)
% Ybus del curso: tabla [desde hacia z], hacia = 0 es tierra
    Y = zeros(n);
    for r = 1:size(ramas, 1)
        i = real(ramas(r,1));  j = real(ramas(r,2));  y = 1/ramas(r,3);
        Y(i,i) = Y(i,i) + y;
        if j > 0
            Y(j,j) = Y(j,j) + y;  Y(i,j) = Y(i,j) - y;  Y(j,i) = Y(j,i) - y;
        end
    end
end

function Y = ybusIA(ramas, n)
% Versión de la IA: suma la impedancia z en lugar de la admitancia 1/z
    Y = zeros(n);
    for r = 1:size(ramas, 1)
        i = real(ramas(r,1));  j = real(ramas(r,2));  y = ramas(r,3);   % <-- error
        Y(i,i) = Y(i,i) + y;
        if j > 0
            Y(j,j) = Y(j,j) + y;  Y(i,j) = Y(i,j) - y;  Y(j,i) = Y(j,i) - y;
        end
    end
end

function pruebasYbus(Y, ramas, nombre)
% 1) Y debe ser simétrica (sin transformadores desfasadores)
% 2) La suma de cada renglón debe dar las admitancias a tierra de ese nodo
% 3) Con Y*V = I: si todos los nodos están a 1 pu, solo circula corriente a tierra
    n = size(Y,1);  aTierra = zeros(n,1);
    for r = 1:size(ramas,1)
        if real(ramas(r,2)) == 0
            k = real(ramas(r,1));  aTierra(k) = aTierra(k) + 1/ramas(r,3);
        end
    end
    simetrica = max(abs(Y(:) - reshape(Y.', [], 1))) < 1e-12;
    sumaOK    = max(abs(sum(Y,2) - aTierra)) < 1e-9;
    fprintf('%-22s  simétrica: %-3s   suma de renglones = tierra: %s\n', nombre, ...
            siNo(simetrica), siNo(sumaOK));
end

function I = fallaIA(zred, zT)
% Versión 1 de la IA: red y transformador, sin aporte de los motores
    Ib = 100/(sqrt(3)*0.48);
    I  = abs(1/(zred + zT))*Ib;
end

function I = fallaIA_kV(ramas)
% Versión 2 de la IA: red completa, corriente base calculada en 23 kV
    Y  = zeros(4);
    for r = 1:size(ramas,1)
        i = real(ramas(r,1)); j = real(ramas(r,2)); y = 1/ramas(r,3);
        Y(i,i) = Y(i,i) + y;
        if j > 0, Y(j,j) = Y(j,j) + y; Y(i,j) = Y(i,j) - y; Y(j,i) = Y(j,i) - y; end
    end
    Z  = inv(Y);
    Ib = 100/(sqrt(3)*23);                         % <-- error: el bus fallado es de 0.48 kV
    I  = abs(1/Z(2,2))*Ib;
end

function verificar(valor, ref, tol, nombre)
% Compara un resultado contra una referencia con tolerancia relativa
    err = abs(valor - ref)/abs(ref);
    if err <= tol
        fprintf('  OK     %-30s %8.3f kA  (error %.2f %%)\n', nombre, valor, 100*err);
    else
        fprintf('  REVISA %-30s %8.3f kA  (error %.1f %% contra %.2f kA)\n', nombre, valor, 100*err, ref);
    end
end

function t = siNo(b)
    if b, t = 'sí'; else, t = 'no'; end
end
