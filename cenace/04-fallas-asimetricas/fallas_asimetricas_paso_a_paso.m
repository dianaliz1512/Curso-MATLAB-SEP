%% =========================================================================
%  FALLAS ASIMÉTRICAS POR COMPONENTES SIMÉTRICAS — CÓDIGO PASO A PASO
%  Curso MATLAB para Sistemas Eléctricos de Potencia | CENACE
%
%  Mismo sistema del ejemplo de 12.84 kA. Falla en el bus de 0.48 kV.
%  Supuestos: Z2 = Z1; T1 Δ–Y sólidamente aterrizado (X0 = X1);
%             motores sin aterrizar; Z0 del cable = 3·Z1.
%  Para verlo en forma interactiva: simulador_fallas_asimetricas
% =========================================================================
clc; clear;

%% 1. Datos en pu (Sbase = 100 MVA), los mismos de la falla trifásica
Ib   = 100 / (sqrt(3)*0.48);      % Corriente base en 0.48 kV [kA]
zred = 0.1i;                      % Red 1000 MVA
zT   = 10i;                       % T1 500 kVA, 5 %
zmot = 250i;                      % Motor 100 HP, X" = 25 %
zcab = 7.6823 + 7.4219i;          % Cable 250 kcmil, 100 m

%% 2. Redes de secuencia: cada renglón es [desde hacia z] (hacia = 0 es tierra)
% Nodos: 1 = Bus 23 kV | 2 = Bus 0.48 kV | 3 y 4 = terminales de M1 y M2
ramas1 = [1 0 zred;  1 2 zT;  2 3 zcab;  2 4 zcab;  3 0 zmot;  4 0 zmot];
ramas2 = ramas1;                  % Negativa = positiva (sin fuente)
ramas0 = [1 0 zred;               % Red con X0 = X1
          2 0 zT;                 % Δ–Yg: T1 conecta el bus de 0.48 kV a tierra
          2 3 3*zcab;             %       y el bus de 23 kV queda separado
          2 4 3*zcab];            % Motores sin aterrizar: no van a tierra

%% 3. Zbus de cada secuencia con la misma función de la sesión anterior
Z1 = inv(armarYbus(ramas1, 4));
Z2 = inv(armarYbus(ramas2, 4));
Z0 = inv(armarYbus(ramas0, 4));

k  = 2;                           % Bus fallado: 0.48 kV
z1 = Z1(k,k);   z2 = Z2(k,k);   z0 = Z0(k,k);
fprintf('Impedancias de Thévenin en el bus de 0.48 kV (pu):\n');
fprintf('  Z1 = %.4f + j%.4f\n  Z2 = %.4f + j%.4f\n  Z0 = %.4f + j%.4f\n\n', ...
        real(z1), imag(z1), real(z2), imag(z2), real(z0), imag(z0));

%% 4. Matriz de Fortescue (sesión 1)
a = exp(1i*2*pi/3);
A = [1 1 1; 1 a^2 a; 1 a a^2];

%% 5. Falla trifásica (repaso): solo la red positiva
I3F = abs(1/z1) * Ib;
fprintf('Falla 3F:   I = %.2f kA\n', I3F);

%% 6. Falla monofásica a-T: las tres redes en serie
I0   = 1 / (z1 + z2 + z0);        % I0 = I1 = I2
Iabc = A * [I0; I0; I0] * Ib;     % kA
fprintf('Falla 1F:   Ia = %.2f kA   Ib = %.2f kA   Ic = %.2f kA   (%.1f %% de la 3F)\n', ...
        abs(Iabc), 100*abs(Iabc(1))/I3F);

% Tensiones en el bus durante la falla 1F
V012 = [-z0*I0; 1 - z1*I0; -z2*I0];
Vabc = A * V012;
fprintf('            |Va| = %.3f  |Vb| = %.3f  |Vc| = %.3f pu\n', abs(Vabc));

%% 7. Falla bifásica b-c (tarea): positiva y negativa en paralelo opuesto
I1    = 1 / (z1 + z2);
Iabc2 = A * [0; I1; -I1] * Ib;
fprintf('Falla 2F:   Ib = %.2f kA   ->  I2F / I3F = %.3f   (raíz(3)/2 = %.3f)\n', ...
        abs(Iabc2(2)), abs(Iabc2(2))/I3F, sqrt(3)/2);

%% 8. Falla bifásica a tierra b-c-T: negativa ∥ cero, en serie con la positiva
I1    = 1 / (z1 + z2*z0/(z2 + z0));
I012  = [-I1*z2/(z2 + z0); I1; -I1*z0/(z2 + z0)];
Iabc3 = A * I012 * Ib;
fprintf('Falla 2FT:  Ib = %.2f kA   Ic = %.2f kA   3I0 = %.2f kA\n', ...
        abs(Iabc3(2)), abs(Iabc3(3)), abs(3*I012(1))*Ib);

%% ======================= FUNCIÓN LOCAL ==================================
function Y = armarYbus(ramas, n)
% Arma la Ybus a partir de una tabla de ramas [desde hacia z]
    Y = zeros(n);
    for r = 1:size(ramas, 1)
        i = real(ramas(r,1));  j = real(ramas(r,2));  y = 1/ramas(r,3);
        if j == 0
            Y(i,i) = Y(i,i) + y;
        else
            Y(i,i) = Y(i,i) + y;   Y(j,j) = Y(j,j) + y;
            Y(i,j) = Y(i,j) - y;   Y(j,i) = Y(j,i) - y;
        end
    end
end
