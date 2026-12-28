%% =========================================================================
%  CÁLCULO DE CORTOCIRCUITO TRIFÁSICO POR EL MÉTODO POR UNIDAD (pu)
%  Versión sencilla — sigue paso a paso el método manual
%  CENACE
%  Falla trifásica en el bus de 0.48 kV
% =========================================================================
clc; clear; close all;

%% DATOS DEL REPORTE: ventana para capturarlos antes del cálculo
etiquetas = {'Nombre del proyecto:', 'Empresa:', 'Ingeniero:', 'Caso de estudio:', 'Revisión:'};
porDefecto = {'Cálculo de cortocircuito', 'CENACE', '', 'Falla 3F', 'Base'};
try
    resp = inputdlg(etiquetas, 'Datos del reporte', [1 60], porDefecto);
catch
    resp = porDefecto;          % Sin interfaz gráfica: valores por defecto
end
if isempty(resp)                % Se presionó "Cancelar"
    disp('Cálculo cancelado por el usuario.');
    return;
end
proyecto  = resp{1};
empresa   = resp{2};
ingeniero = resp{3};
caso      = resp{4};
revision  = resp{5};

%% PASO 1: Datos del sistema (diagrama unifilar)
% Las cargas de 10 kVA (luminarias) NO aportan corriente de cortocircuito,
% por lo que no se consideran en el cálculo.
Scc_red = 1000;      % Potencia de cortocircuito trifásica de la red [MVA]
V_red   = 23;        % Tensión de la red [kV]

S_T1 = 0.5;          % Transformador T1: 500 kVA = 0.5 MVA
Z_T1 = 5;            % Impedancia del transformador [%]
V_bus = 0.48;        % Tensión del bus de falla [kV]

P_motor = 0.1;       % Motor de 100 HP ≈ 100 kVA = 0.1 MVA (1 HP ≈ 1 kVA)
X_motor = 25;        % Reactancia del motor [%] (dato del fabricante)

% Cable 250 kcmil Cu en conduit de acero, NOM-001-SEDE-2012 Tabla 9
R_cable = 0.177;     % Resistencia [ohm/km]
X_cable = 0.171;     % Reactancia  [ohm/km]
L_cable = 100;       % Longitud [m]

%% PASO 2: Valores base
S_base = 100;                          % Potencia base [MVA]
V_base = V_red;                        % Tensión base lado de la red [kV]
I_base = S_base / (sqrt(3) * V_base);  % Corriente base [kA]

fprintf('PASO 2: Valores base\n');
fprintf('  S_base = %.0f MVA\n', S_base);
fprintf('  V_base = %.0f kV\n', V_base);
fprintf('  I_base = %.4f kA\n\n', I_base);

%% PASO 3 y 4: Impedancias en por unidad
% Red (compañía suministradora)
Zpu_red = S_base / Scc_red;

% Transformador T1
Zpu_T1 = (Z_T1/100) * S_base / S_T1;

% Motores (M1 = M2)
Zpu_motor = (X_motor/100) * S_base / P_motor;

% Cable de 100 m
Z_cable_ohm = (R_cable + 1i*X_cable) / 1000 * L_cable;   % [ohm]
Z_base_bus  = V_bus^2 / S_base;                           % [ohm] (kV^2/MVA)
Zpu_cable   = Z_cable_ohm / Z_base_bus;

fprintf('PASO 4: Impedancias en pu\n');
fprintf('  Z red         = j%.4f pu\n', Zpu_red);
fprintf('  Z T1          = j%.4f pu\n', Zpu_T1);
fprintf('  Z motor       = j%.4f pu\n', Zpu_motor);
fprintf('  Z cable       = %.4f ohm + j%.4f ohm\n', real(Z_cable_ohm), imag(Z_cable_ohm));
fprintf('  Z base (bus)  = %.6f ohm\n', Z_base_bus);
fprintf('  Z cable       = %.4f + j%.4f pu\n\n', real(Zpu_cable), imag(Zpu_cable));

%% PASO 5 y 6: Diagrama de impedancias y reducciones
% Z1: red + transformador en serie (reactancias puras)
Z1 = 1i*Zpu_red + 1i*Zpu_T1;

% Cada rama de motor: cable + motor en serie
Z_rama_motor = Zpu_cable + 1i*Zpu_motor;

% Z2: las dos ramas de motor en paralelo
Z2 = 1 / (1/Z_rama_motor + 1/Z_rama_motor);

% ZT: Z1 en paralelo con Z2 (impedancia equivalente de Thévenin)
ZT = 1 / (1/Z1 + 1/Z2);

fprintf('PASO 6: Reducciones\n');
fprintf('  Z1 = %.4f + j%.4f pu\n', real(Z1), imag(Z1));
fprintf('  Z rama motor = %.4f + j%.4f pu\n', real(Z_rama_motor), imag(Z_rama_motor));
fprintf('  Z2 = %.4f + j%.4f pu\n', real(Z2), imag(Z2));
fprintf('  ZT = %.4f + j%.4f pu\n', real(ZT), imag(ZT));
fprintf('  Zeq (polar) = %.4f ∠ %.2f°\n\n', abs(ZT), angle(ZT)*180/pi);

%% PASO 7: Corriente de cortocircuito
Icc_pu = 1 / abs(ZT);                          % V prefalla = 1 pu
I_base_bus = S_base / (sqrt(3)*V_bus);        % [kA] (MVA / kV = kA)
Icc_real = Icc_pu * I_base_bus;                % [kA]

fprintf('PASO 7: Corriente de cortocircuito\n');
fprintf('  Icc        = %.4f pu\n', Icc_pu);
fprintf('  I_base bus = %.4f kA\n', I_base_bus);
fprintf('  ==> Icc real = %.2f kA\n', Icc_real);

%% REPORTE (formato tipo ETAP, texto ASCII)
archivo   = 'cortocircuito_pu_sencillo.m';
fecha     = datestr(now, 'dd-mm-yyyy');

I_base_AT = I_base;                        % [kA] lado 23 kV
Z_base_AT = V_base^2 / S_base;             % [ohm] lado 23 kV
doble = repmat('=', 1, 90);
linea = repmat('-', 1, 90);
L = {};                                    % Cada celda es un renglón del reporte

% --- Encabezado ---
L{end+1} = doble;
L{end+1} = sprintf(' %-10s %-38s %-22s %-9s %s', 'Proyecto :', proyecto,  '       MATLAB', 'Página  :', '1 de 1');
L{end+1} = sprintf(' %-10s %-38s %-22s %-9s %s', 'Empresa  :', empresa, '', 'Fecha   :', fecha);
L{end+1} = sprintf(' %-10s %-38s %-22s %-9s %s', 'Ingeniero:', ingeniero, '', 'Método  :', 'pu manual');
L{end+1} = sprintf(' %-10s %-38s %-22s %-9s %s', 'Archivo  :', archivo, ['Caso: ' caso], 'Revisión:', revision);
L{end+1} = linea;
L{end+1} = ' Cálculo de cortocircuito trifásico por el método por unidad.';
L{end+1} = doble;
L{end+1} = '';
L{end+1} = sprintf('%55s', 'SHORT-CIRCUIT REPORT');
L{end+1} = sprintf('%55s', '--------------------');
L{end+1} = '';
L{end+1} = sprintf(' Falla en bus: %s', 'Bus 0.48 kV');
L{end+1} = sprintf(' Tensión prefalla = %.3f kV   = 100.00 %% de kV nominal del bus (%.3f kV)', V_bus, V_bus);
L{end+1} = sprintf('                               = 100.00 %% de kV base (%.3f kV)', V_bus);
L{end+1} = '';

% --- Valores base ---
L{end+1} = ' VALORES BASE';
L{end+1} = linea;
L{end+1} = sprintf('   %-16s %14s %14s %14s %16s', 'Zona', 'S base (MVA)', 'V base (kV)', 'I base (kA)', 'Z base (ohm)');
L{end+1} = linea;
L{end+1} = sprintf('   %-16s %14.2f %14.3f %14.4f %16.4f', 'Alta tensión', S_base, V_base, I_base_AT, Z_base_AT);
L{end+1} = sprintf('   %-16s %14.2f %14.3f %14.4f %16.6f', 'Baja tensión', S_base, V_bus,  I_base_bus, Z_base_bus);
L{end+1} = '';

% --- Impedancias ---
L{end+1} = sprintf(' IMPEDANCIAS EN POR UNIDAD (base %g MVA)', S_base);
L{end+1} = linea;
L{end+1} = sprintf('   %-14s %-44s %12s %12s', 'ID', 'Datos', 'R (pu)', 'X (pu)');
L{end+1} = linea;
L{end+1} = sprintf('   %-14s %-44s %12.4f %12.4f', 'Red', sprintf('%g MVAcc, %g kV', Scc_red, V_red), 0, Zpu_red);
L{end+1} = sprintf('   %-14s %-44s %12.4f %12.4f', 'T1', sprintf('%g kVA, %g/%g kV, Z = %g %%', S_T1*1000, V_red, V_bus, Z_T1), 0, Zpu_T1);
L{end+1} = sprintf('   %-14s %-44s %12.4f %12.4f', 'Cable M1/M2', sprintf('250 kcmil Cu, %g m, conduit acero', L_cable), real(Zpu_cable), imag(Zpu_cable));
L{end+1} = sprintf('   %-14s %-44s %12.4f %12.4f', 'Motor M1/M2', sprintf('100 HP (%g kVA), X"d = %g %%', P_motor*1000, X_motor), 0, Zpu_motor);
L{end+1} = '';

% --- Reducción ---
L{end+1} = ' REDUCCIÓN DEL DIAGRAMA DE IMPEDANCIAS';
L{end+1} = linea;
L{end+1} = sprintf('   %-34s = %10.4f + j%10.4f pu', 'Z1   = Zred + ZT1        (serie)', real(Z1), imag(Z1));
L{end+1} = sprintf('   %-34s = %10.4f + j%10.4f pu', 'Zm   = Zcable + Zmotor   (serie)', real(Z_rama_motor), imag(Z_rama_motor));
L{end+1} = sprintf('   %-34s = %10.4f + j%10.4f pu', 'Z2   = Zm || Zm       (paralelo)', real(Z2), imag(Z2));
L{end+1} = sprintf('   %-34s = %10.4f + j%10.4f pu', 'Zeq  = Z1 || Z2       (paralelo)', real(ZT), imag(ZT));
L{end+1} = sprintf('   %-34s = %10.4f  /  %.2f grados', 'Zeq  (polar)', abs(ZT), angle(ZT)*180/pi);
L{end+1} = '';

% --- Resultado ---
L{end+1} = ' RESULTADO - FALLA TRIFÁSICA';
L{end+1} = linea;
L{end+1} = sprintf('   %-14s %8s %22s %11s %13s %13s', 'Bus ID', 'kV', 'Zeq (pu)', 'Icc (pu)', 'I base (kA)', 'Icc (kA)');
L{end+1} = linea;
L{end+1} = sprintf('   %-14s %8.3f %9.4f + j%9.4f %11.4f %13.4f %13.3f', 'Bus 0.48 kV', V_bus, ...
                   real(ZT), imag(ZT), Icc_pu, I_base_bus, Icc_real);
L{end+1} = linea;
L{end+1} = '';

% --- Consideraciones ---
L{end+1} = ' CONSIDERACIONES';
L{end+1} = '   1. Las cargas de 10 kVA (alumbrado) no aportan corriente de cortocircuito.';
L{end+1} = '   2. Motores: 1 HP aprox. 1 kVA, X"d = 25 % (dato del fabricante).';
L{end+1} = '   3. Cable: 250 kcmil Cu en conduit de acero, NOM-001-SEDE-2012 Tabla 9.';
L{end+1} = '   4. Tensión prefalla = 1.0 pu.';
L{end+1} = doble;

% --- Guardar y mostrar ---
archivoReporte = sprintf('Reporte_Cortocircuito_%s.txt', datestr(now, 'yyyymmdd_HHMM'));
fid = fopen(archivoReporte, 'w', 'n', 'UTF-8');
fprintf(fid, '%s\n', L{:});
fclose(fid);

fprintf('\n');
fprintf('%s\n', L{:});
fprintf('\nReporte guardado en: %s\n', fullfile(pwd, archivoReporte));
