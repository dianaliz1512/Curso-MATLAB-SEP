%% PRACTICA 1. ANALISIS DE UN SISTEMA ELECTRICO
% MATLAB - Simulink y SimPowerSystems
% Ejemplo de calculo de corrientes y potencia de cortocircuito

clc;
clear;
close all;
format short g

%% 1. DATOS DEL SISTEMA
V1 = 115;           % Tension primaria (kV)
V2 = 13.8;          % Tension secundaria (kV)
S = 30;             % Potencia del transformador (MVA)
Icc = [5 10 20];    % Corrientes de cortocircuito (kA)

%% 2. CALCULO DE CORRIENTES NOMINALES
In1 = S/(sqrt(3)*V1);   % MVA / kV = kA
In2 = S/(sqrt(3)*V2);   % MVA / kV = kA

%% 3. CALCULO DE POTENCIA DE CORTOCIRCUITO
Scc = sqrt(3).*V2.*Icc;     % kV * kA = MVA

%% 4. CALCULO DE IMPEDANCIA EQUIVALENTE
Zeq = V2./(sqrt(3).*Icc);   % kV / kA = ohm

%% 5. RESULTADOS
disp('======================================')
disp('       ANALISIS DEL SISTEMA ELECTRICO')
disp('======================================')

fprintf('\nTension primaria: %.2f kV\n',V1);
fprintf('Tension secundaria: %.2f kV\n',V2);
fprintf('Potencia nominal: %.2f MVA\n',S);

fprintf('\n--- CORRIENTES NOMINALES ---\n')
fprintf('Corriente primaria: %.4f kA\n',In1);
fprintf('Corriente secundaria: %.4f kA\n',In2);

fprintf('\n--- CORTOCIRCUITO ---\n')
for k = 1:length(Icc)
    fprintf('\nCorriente Icc: %.2f kA\n',Icc(k));
    fprintf('Potencia Scc: %.2f MVA\n',Scc(k));
    fprintf('Impedancia Zeq: %.4f ohm\n',Zeq(k));
end

%% 6. GRAFICA DE POTENCIA DE CORTOCIRCUITO
figure;
bar(Icc,Scc);
title('Potencia de cortocircuito');
xlabel('Corriente de cortocircuito (kA)');
ylabel('Potencia (MVA)');
grid on;

%% 7. FIN DEL PROGRAMA
disp(' ')
disp('Calculos finalizados correctamente.')
