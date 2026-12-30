%% =========================================================================
%  DE SIMULINK A RT-LAB: PRESUPUESTO DE TIEMPO Y PRUEBA HIL DEL RELEVADOR R1
%  Curso MATLAB para Sistemas Eléctricos de Potencia | CENACE
%
%  Antes de mandar el modelo del módulo 08 al simulador en tiempo real
%  conviene responder tres preguntas con números:
%    1. ¿Alcanza el paso de 50 us para calcular la red a tiempo?
%    2. ¿Cabe la corriente de cada falla en la salida analógica y en el
%       amplificador que alimenta al relevador?
%    3. ¿Cuánto debe tardar R1 en disparar y qué banda se acepta?
%  Al final, si tienes Simulink y el modelo para RT-LAB, revisa que esté
%  organizado como lo pide RT-LAB (SM_, SS_, SC_).
%
%  Las secciones 1 a 5 corren en MATLAB y en GNU Octave.
%  Los datos del amplificador y de la salida analógica son de EJEMPLO:
%  cámbialos por los de la hoja de datos de tu equipo.
% =========================================================================
clc; clear; close all;

%% 1. DATOS
f      = 60;          % frecuencia [Hz]
Ts     = 50e-6;       % paso del powergui y del simulador [s]
t_calc = 18e-6;       % tiempo que tarda el núcleo en calcular un paso [s]
                      % (EJEMPLO: RT-LAB lo reporta al correr el modelo)

% Corrientes primarias que pasan por el TC de R1, del módulo 06 [A]
fallas = {'3F', '2F', '1F'};
I_R1   = [11909.0, 10313.5, 11950.5];      % fase
I_R1N  = [0, 0, 12559.2];                  % 3I0, solo en la falla a tierra

% Ajustes de R1 (los mismos del módulo 06)
R1.RTC = 800/5;  R1.Is = 4.5;  R1.TMS = 0.10;     % IEC muy inversa
R1N.RTC = 800/5; R1N.Is = 1.0; R1N.TMS = 0.05;    % IEC normal inversa
t_VI = @(M, TMS) TMS * 13.5 ./ (M - 1);
t_NI = @(M, TMS) TMS * 0.14 ./ (M.^0.02 - 1);

% Cadena de salida (EJEMPLO, cambiar por tu equipo)
amp.K    = 10;        % ganancia del amplificador de corriente [A por V]
amp.Imax = 32;        % corriente máxima del amplificador [A rms]
ao.Vmax  = 10;        % salida analógica del simulador [+-V]
kappa    = 2.0;       % peor pico con CD (el módulo 08 dio 1.992)

%% 2. PRESUPUESTO DE TIEMPO
N      = 1/(f*Ts);                  % muestras por ciclo
h_max  = floor(1/(2*Ts)/f);         % armónico más alto que se puede representar (Nyquist)
uso    = t_calc/Ts*100;             % uso del núcleo [%]
fprintf('PRESUPUESTO DE TIEMPO\n');
fprintf('  Ts = %g us   %.1f muestras por ciclo   hasta el armónico %d\n', Ts*1e6, N, h_max);
fprintf('  Cálculo por paso %g us = %.0f %% del paso', t_calc*1e6, uso);
if t_calc > Ts
    fprintf('   -> OVERRUN: el paso no termina a tiempo\n');
elseif uso > 70
    fprintf('   -> muy justo, deja poco margen\n');
else
    fprintf('   -> con margen\n');
end

%% 3. LO QUE LLEGA AL RELEVADOR EN CADA FALLA
Isec  = I_R1 / R1.RTC;              % [A rms secundarios]
Ipico = kappa * sqrt(2) * Isec;     % peor pico con CD [A]
Vpico = Ipico / amp.K;              % lo que tiene que dar la salida analógica [V]
cabe  = Isec <= amp.Imax & Vpico <= ao.Vmax;

fprintf('\nCADENA DE INYECCIÓN (TC %d/5, amplificador de %g A/V, hasta %g A)\n', R1.RTC*5, amp.K, amp.Imax);
fprintf('  Falla   I primaria   I sec    pico con CD   salida     ¿cabe?\n');
for k = 1:numel(fallas)
    if cabe(k), txt = 'SÍ'; else, txt = 'NO'; end
    fprintf('  %-5s %10.1f A %7.2f A %10.1f A %8.2f V     %s\n', ...
        fallas{k}, I_R1(k), Isec(k), Ipico(k), Vpico(k), txt);
end

%% 4. TIEMPO ESPERADO DE DISPARO Y BANDA DE ACEPTACIÓN
fprintf('\nTIEMPO ESPERADO DE R1 (banda: el mayor entre 5 %% y 40 ms)\n');
for k = 1:numel(fallas)
    t = t_VI(Isec(k)/R1.Is, R1.TMS);
    if I_R1N(k) > 0
        t = min(t, t_NI(I_R1N(k)/R1N.RTC/R1N.Is, R1N.TMS));   % dispara la primera función
    end
    tol = max(0.05*t, 0.04);
    fprintf('  %-5s %7.4f s   se acepta de %.4f a %.4f s\n', fallas{k}, t, t - tol, t + tol);
end

% Puntos que sí caben: los múltiplos del módulo 06
fprintf('\nPUNTOS DE LA CURVA QUE SÍ CABEN EN EL AMPLIFICADOR\n');
fprintf('  Múltiplo   I sec    salida rms   t esperado   banda\n');
for M = [2 3 4 5 7]
    I = M*R1.Is;  t = t_VI(M, R1.TMS);  tol = max(0.05*t, 0.04);
    fprintf('  %5d× %9.2f A %9.2f V %10.3f s   %.3f a %.3f s\n', M, I, I/amp.K, t, t - tol, t + tol);
end

%% 5. LO QUE SUMA EL LAZO HIL AL TIEMPO MEDIDO
% El simulador ve el disparo en la primera muestra después de que cierra
% el contacto. Eso agrega hasta un paso, y el contacto tiene su propio retardo.
t_contacto = 5e-3;    % cierre del contacto de disparo (EJEMPLO, ver hoja de datos del relevador)
fprintf('\nEN EL LAZO HIL el tiempo medido es el del relevador más hasta %.0f us de muestreo\n', Ts*1e6);
fprintf('  y %.0f ms del contacto (si se mide en la entrada digital del simulador).\n', t_contacto*1e3);

%% 6. REVISIÓN DEL MODELO PARA RT-LAB (necesita Simulink)
% Pon el nombre de tu modelo reorganizado. Si no existe, esta sección no hace nada.
modelo = 'falla_3f_rtlab';
if exist([modelo '.slx'], 'file') && exist('load_system')
    try
        load_system(modelo);
        arriba = find_system(modelo, 'SearchDepth', 1, 'Type', 'Block');
        arriba = arriba(~strcmp(arriba, modelo));
        nombres = cellstr(get_param(arriba, 'Name'));   % cellstr: también funciona si hay un solo bloque
        nSM = sum(strncmp(nombres, 'SM_', 3));
        nSC = sum(strncmp(nombres, 'SC_', 3));
        otros = nombres(~(strncmp(nombres, 'SM_', 3) | strncmp(nombres, 'SS_', 3) | strncmp(nombres, 'SC_', 3)));
        fprintf('\nREVISIÓN DE %s\n', modelo);
        fprintf('  Subsistemas SM_: %d (debe ser 1)   SC_: %d (0 o 1)\n', nSM, nSC);
        if isempty(otros)
            fprintf('  Arriba solo hay subsistemas SM_, SS_ y SC_: bien\n');
        else
            fprintf('  Bloques que deben ir dentro de un subsistema: %s\n', strjoin(otros', ', '));
        end
        fprintf('  Solver: %s, paso %s\n', get_param(modelo, 'SolverType'), get_param(modelo, 'FixedStep'));
    catch err
        fprintf('\nNo pude revisar el modelo: %s\n', err.message);
    end
end
