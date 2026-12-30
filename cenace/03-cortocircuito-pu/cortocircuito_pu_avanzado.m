%% =========================================================================
%  CÁLCULO DE CORTOCIRCUITO TRIFÁSICO — MÉTODO POR UNIDAD (pu) | VERSIÓN AVANZADA
%  Ejemplo: red 1000 MVA / 23 kV, T1 500 kVA 23/0.48 kV,
%  2 motores de 100 HP alimentados con 100 m de cable 250 kcmil Cu.
%
%  Características:
%   * Datos organizados en estructuras (fácil de modificar / reutilizar)
%   * Librería NOM-001-SEDE-2012 Tabla 9 (Cu y Al, conduit PVC/Al/acero)
%   * Solución por matriz de impedancias de bus (Zbus = Ybus^-1):
%       -> corriente de falla en TODOS los buses con una sola inversión
%   * Aportaciones individuales de cada fuente (red, M1, M2)
%   * Tensiones residuales durante la falla
%   * Relación X/R, factor de pico kappa e Ip (IEC 60909)
%   * Validación contra el resultado del método manual
%   * Análisis de sensibilidad (longitud de cable, potencia de la red)
%   * Reporte paginado con formato tipo ETAP (HTML, imprimible a PDF)
%
%  Requiere MATLAB R2018b o superior (funciones locales, xline, sgtitle)
%  Nota: con X/R = Inf (como en la lámina) el factor kappa tiende a 2.0;
%        para un Ip realista, captura X/R reales de la red y del transformador.
%  CENACE | Diciembre 2026
% =========================================================================
clc; clear; close all;

%% ======================= 1. DATOS DE ENTRADA ============================
% --- Bases del sistema ---
sis.Sbase = 100;          % Potencia base [MVA]
sis.Vpre  = 1.0;          % Tensión prefalla [pu]
sis.f     = 60;           % Frecuencia [Hz]

% --- Red / compañía suministradora ---
red.nombre = 'Red CFE';
red.Scc    = 1000;        % Potencia de cortocircuito trifásica [MVA]
red.kV     = 23;          % Tensión nominal [kV]
red.XR     = Inf;         % Relación X/R (Inf = reactancia pura, como en el ejemplo)

% --- Transformador T1 ---
T1.nombre = 'T1';
T1.S      = 0.5;          % Potencia nominal [MVA]
T1.Zpct   = 5;            % Impedancia [%]
T1.kVp    = 23;           % Tensión primaria [kV]
T1.kVs    = 0.48;         % Tensión secundaria [kV]
T1.XR     = Inf;          % Relación X/R (Inf = reactancia pura)

% --- Motores de inducción (cada uno con su alimentador) ---
%            nombre  HP   kVA/HP  X"d[%]  X/R   calibre   L[m]  material  conduit
mot = struct( ...
    'nombre', {'M1',  'M2'}, ...
    'HP',     {100,   100}, ...
    'kVA_HP', {1.0,   1.0}, ...      % Aproximación práctica 1 HP ≈ 1 kVA
    'Xpct',   {25,    25}, ...       % Reactancia subtransitoria [%]
    'XR',     {Inf,   Inf}, ...
    'calibre',{'250', '250'}, ...
    'L',      {100,   100}, ...
    'material',{'Cu', 'Cu'}, ...
    'conduit',{'acero','acero'});

% --- Cargas estáticas (NO aportan corriente de cortocircuito) ---
cargas = {'Carga 10 kVA (alumbrado) - 100 m 600 kcmil', ...
          'T2 15 kVA + carga 10 kVA (alumbrado)'};

% --- Referencia del método manual (para validar) ---
ref.Icc_kA = 12.84;       % Resultado del cálculo a mano (lámina, pág. 14)

% --- Datos del reporte (encabezado estilo ETAP) ---
% Estos son los valores por defecto; al correr el código se abre una ventana
% para capturarlos (pon rep.pedirDatos = false para no mostrarla).
rep.pedirDatos = true;
rep.proyecto  = 'Cálculo de cortocircuito';
rep.empresa   = 'CENACE';
rep.ubicacion = '';
rep.ingeniero = '';
rep.archivo   = 'cortocircuito_pu_avanzado.m';
rep.caso      = 'Falla 3F';
rep.revision  = 'Base';
rep.config    = 'Normal';
rep.obs1      = 'Cálculo de cortocircuito trifásico por el método por unidad.';
rep.obs2      = 'Validación del método manual con matriz de impedancias de bus (Zbus).';
rep.carpeta   = fullfile(pwd, ['Reporte_Cortocircuito_' datestr(now,'yyyymmdd_HHMM')]);
rep.abrir     = true;                       % Abrir el reporte al terminar

% --- Ventana para capturar los datos del encabezado ---
if rep.pedirDatos
    rep = pedirDatosReporte(rep);
    if isempty(rep), disp('Cálculo cancelado por el usuario.'); return; end
end

%% ================ 2. LIBRERÍA NOM-001-SEDE-2012 TABLA 9 =================
tabla9 = tablaNOM9();

%% ===================== 3. IMPEDANCIAS EN POR UNIDAD =====================
Vb_AT = red.kV;                                 % Base zona 23 kV
Vb_BT = T1.kVs;                                 % Base zona 0.48 kV
Zb_BT = Vb_BT^2 / sis.Sbase;                    % [ohm]

z.red = zComplejo(sis.Sbase / red.Scc, red.XR);
z.T1  = zComplejo((T1.Zpct/100) * sis.Sbase / T1.S, T1.XR);

nM = numel(mot);
z.cab = zeros(1,nM);  z.mot = zeros(1,nM);  Zcab_ohm = zeros(1,nM);
for k = 1:nM
    [R, X]      = buscarCable(tabla9, mot(k).calibre, mot(k).material, mot(k).conduit);
    Zcab_ohm(k) = (R + 1i*X) * mot(k).L / 1000;          % [ohm]
    z.cab(k)    = Zcab_ohm(k) / Zb_BT;                   % [pu]
    Smot        = mot(k).HP * mot(k).kVA_HP / 1000;      % [MVA]
    z.mot(k)    = zComplejo((mot(k).Xpct/100) * sis.Sbase / Smot, mot(k).XR);
end

%% ================== 4. RED NODAL: Ybus -> Zbus ==========================
% Nodos:  1 = Bus 23 kV | 2 = Bus 0.48 kV (falla) | 2+k = terminales motor k
% Ramas:  [desde  hacia  z]   (hacia = 0 -> tierra / fuente)
ramas = [1 0 z.red;            % Fuente equivalente de la red
         1 2 z.T1];            % Transformador T1
nombresBus = {'Bus 23 kV', 'Bus 0.48 kV'};
kVbus      = [Vb_AT, Vb_BT];
for k = 1:nM
    nodo  = 2 + k;
    ramas = [ramas; 2 nodo z.cab(k); nodo 0 z.mot(k)]; %#ok<AGROW>
    nombresBus{end+1} = sprintf('Terminales %s', mot(k).nombre); %#ok<SAGROW>
    kVbus(end+1)      = Vb_BT; %#ok<SAGROW>
end
fuentes = [1, 2 + (1:nM)];                      % Nodos con fuente detrás
nombresFuente = [{red.nombre}, {mot.nombre}];
zFuente = [z.red, z.mot];

Ybus = armarYbus(ramas, numel(nombresBus));
Zbus = inv(Ybus);

%% ===================== 5. FALLA EN TODOS LOS BUSES ======================
nB = numel(nombresBus);
res = struct('bus',{},'kV',{},'Zth',{},'Icc_pu',{},'Ib_kA',{},'Icc_kA',{}, ...
             'Scc_MVA',{},'XR',{},'kappa',{},'Ip_kA',{});
for b = 1:nB
    Zth    = Zbus(b,b);
    If_pu  = sis.Vpre / Zth;
    Ib_kA  = sis.Sbase / (sqrt(3) * kVbus(b));
    XR     = imag(Zth) / max(real(Zth), eps);
    kappa  = 1.02 + 0.98 * exp(-3 / XR);        % IEC 60909-0, ec. (55)
    res(b) = struct('bus', nombresBus{b}, 'kV', kVbus(b), 'Zth', Zth, ...
        'Icc_pu', abs(If_pu), 'Ib_kA', Ib_kA, 'Icc_kA', abs(If_pu)*Ib_kA, ...
        'Scc_MVA', abs(If_pu)*sis.Sbase, 'XR', XR, 'kappa', kappa, ...
        'Ip_kA', kappa*sqrt(2)*abs(If_pu)*Ib_kA);
end

%% =========== 6. FALLA EN BUS 0.48 kV: APORTACIONES Y TENSIONES ==========
bF    = 2;                                       % Bus fallado
If    = sis.Vpre / Zbus(bF,bF);                  % Corriente de falla [pu]
Vfal  = sis.Vpre - Zbus(:,bF) * If;              % Tensiones durante la falla [pu]
Iap   = (sis.Vpre - Vfal(fuentes)).' ./ zFuente; % Aportación de cada fuente [pu]
IbF   = res(bF).Ib_kA;

%% ============================ 7. REPORTE ================================
linea = repmat('=', 1, 74);
fprintf('%s\n  ESTUDIO DE CORTOCIRCUITO TRIFÁSICO — MÉTODO POR UNIDAD\n%s\n', linea, linea);
fprintf('  Sbase = %g MVA | Vbase AT = %g kV | Vbase BT = %g kV | Vpre = %.2f pu\n', ...
        sis.Sbase, Vb_AT, Vb_BT, sis.Vpre);
fprintf('  Ibase AT = %.4f kA | Ibase BT = %.4f kA | Zbase BT = %.6f ohm\n\n', ...
        sis.Sbase/(sqrt(3)*Vb_AT), IbF, Zb_BT);

fprintf('  Cargas excluidas (no aportan Icc):\n');
fprintf('    - %s\n', cargas{:});

fprintf('\n  IMPEDANCIAS EN POR UNIDAD (base %g MVA)\n  %s\n', sis.Sbase, repmat('-',1,70));
imprimirZ(red.nombre, z.red);
imprimirZ(sprintf('%s (%g kVA, %g%%)', T1.nombre, T1.S*1000, T1.Zpct), z.T1);
for k = 1:nM
    imprimirZ(sprintf('Cable %s (%s kcmil %s, %g m, %s)', mot(k).nombre, ...
        mot(k).calibre, mot(k).material, mot(k).L, mot(k).conduit), z.cab(k));
    fprintf('      -> %.4f + j%.4f ohm\n', real(Zcab_ohm(k)), imag(Zcab_ohm(k)));
    imprimirZ(sprintf('Motor %s (%g HP, X"=%g%%)', mot(k).nombre, mot(k).HP, mot(k).Xpct), z.mot(k));
end

fprintf('\n  MATRIZ Zbus [pu]\n');
disp(Zbus);

fprintf('  RESULTADOS DE FALLA TRIFÁSICA EN CADA BUS\n  %s\n', repmat('-',1,70));
fprintf('  %-18s %6s %20s %8s %9s %9s %7s %8s\n', 'Bus','kV','Zth [pu]','Icc[pu]', ...
        'Icc[kA]','Scc[MVA]','X/R','Ip[kA]');
for b = 1:nB
    if res(b).XR > 999, sXR = '>999'; else, sXR = sprintf('%.1f', res(b).XR); end
    fprintf('  %-18s %6.2f %9.4f+j%9.4f %8.4f %9.3f %9.2f %7s %8.2f\n', res(b).bus, ...
        res(b).kV, real(res(b).Zth), imag(res(b).Zth), res(b).Icc_pu, ...
        res(b).Icc_kA, res(b).Scc_MVA, sXR, res(b).Ip_kA);
end

fprintf('\n  FALLA EN %s — DETALLE\n  %s\n', upper(nombresBus{bF}), repmat('-',1,70));
fprintf('  Zeq  = %.4f + j%.4f pu = %.4f ∠ %.2f° pu\n', real(Zbus(bF,bF)), ...
        imag(Zbus(bF,bF)), abs(Zbus(bF,bF)), rad2deg(angle(Zbus(bF,bF))));
fprintf('  Icc  = %.4f pu  ->  %.3f kA  ∠ %.2f°\n', abs(If), abs(If)*IbF, rad2deg(angle(If)));
fprintf('  Ip   = %.2f kA (kappa = %.3f)\n\n', res(bF).Ip_kA, res(bF).kappa);
fprintf('  Aportaciones:\n');
for s = 1:numel(fuentes)
    fprintf('    %-10s %8.4f pu  %8.3f kA  (%5.1f %%)\n', nombresFuente{s}, ...
        abs(Iap(s)), abs(Iap(s))*IbF, 100*abs(Iap(s))/abs(If));
end
fprintf('    %-10s %8.4f pu  %8.3f kA\n', 'TOTAL', abs(sum(Iap)), abs(sum(Iap))*IbF);
fprintf('\n  Tensiones durante la falla:\n');
for b = 1:nB
    fprintf('    %-18s %.4f pu  (%.3f kV)\n', nombresBus{b}, abs(Vfal(b)), abs(Vfal(b))*kVbus(b));
end

% --- Validación contra el método manual ---
err = 100 * (res(bF).Icc_kA - ref.Icc_kA) / ref.Icc_kA;
fprintf('\n  VALIDACIÓN\n  %s\n', repmat('-',1,70));
fprintf('  Método manual (lámina)  : %.2f kA\n', ref.Icc_kA);
fprintf('  Este programa (Zbus)    : %.2f kA\n', res(bF).Icc_kA);
fprintf('  Diferencia              : %+.2f %%  (la lámina redondea a dos decimales)\n', err);
fprintf('  Comprobación Zbus vs reducción serie-paralelo: |dZ| = %.2e pu\n', ...
        abs(Zbus(bF,bF) - reduccionManual(z)));
fprintf('%s\n', linea);

%% ===================== 8. ANÁLISIS DE SENSIBILIDAD ======================
Lvec   = 10:10:500;                              % Longitud de alimentador [m]
SccVec = linspace(100, 3000, 60);                % Potencia de cc de la red [MVA]
IccL   = zeros(size(Lvec));  IccL0 = zeros(size(Lvec));
IccS   = zeros(size(SccVec));

[Rc, Xc] = buscarCable(tabla9, mot(1).calibre, mot(1).material, mot(1).conduit);
for i = 1:numel(Lvec)
    zc  = (Rc + 1i*Xc) * Lvec(i)/1000 / Zb_BT;
    zr  = 1/sum(1 ./ (zc + z.mot));              % motores en paralelo
    IccL(i)  = abs(sis.Vpre / par(z.red + z.T1, zr)) * IbF;
    IccL0(i) = abs(sis.Vpre / (z.red + z.T1)) * IbF;   % sin motores
end
for i = 1:numel(SccVec)
    zred    = zComplejo(sis.Sbase / SccVec(i), red.XR);
    IccS(i) = abs(sis.Vpre / par(zred + z.T1, 1/sum(1./(z.cab + z.mot)))) * IbF;
end

%% ============================ 9. GRÁFICAS ===============================
fig = figure('Name','Cortocircuito por unidad','Color','w','Position',[100 100 1200 750]);

subplot(2,2,1);
bar(categorical(nombresFuente), abs(Iap)*IbF, 'FaceColor', [0.15 0.35 0.65]);
ylabel('Corriente [kA]'); grid on;
title(sprintf('Aportaciones a la falla en %s (total %.2f kA)', nombresBus{bF}, abs(If)*IbF));

subplot(2,2,2);
barh(categorical(nombresBus), [res.Icc_kA], 'FaceColor', [0.80 0.30 0.20]);
xlabel('I_{cc} simétrica [kA]'); grid on; title('Corriente de falla por bus');

subplot(2,2,3);
plot(Lvec, IccL, 'LineWidth', 1.8); hold on;
plot(Lvec, IccL0, '--', 'LineWidth', 1.5);
xline(mot(1).L, ':k', sprintf('%g m', mot(1).L));
xlabel('Longitud del alimentador de motores [m]'); ylabel('I_{cc} [kA]');
legend('Con motores', 'Sin motores', 'Location', 'best'); grid on;
title('Sensibilidad: longitud del cable');

subplot(2,2,4);
plot(SccVec, IccS, 'LineWidth', 1.8); hold on;
xline(red.Scc, ':k', sprintf('%g MVA', red.Scc));
xlabel('S_{cc} de la red [MVA]'); ylabel('I_{cc} en bus 0.48 kV [kA]'); grid on;
title('Sensibilidad: potencia de cortocircuito de la red');

sgtitle('Estudio de cortocircuito trifásico — método por unidad');

%% ===================== 10. REPORTE (FORMATO TIPO ETAP) ==================
% Genera una carpeta con: reporte HTML paginado estilo ETAP (un solo archivo,
% gráficas incluidas), imagen PNG de las gráficas y resultados en Excel.
if ~exist(rep.carpeta, 'dir'), mkdir(rep.carpeta); end
archivoPNG  = fullfile(rep.carpeta, 'graficas_cortocircuito.png');
archivoHTML = fullfile(rep.carpeta, 'Reporte_Cortocircuito.html');

try
    print(fig, archivoPNG, '-dpng', '-r150');
    imgSrc = imagenBase64(archivoPNG);
catch
    imgSrc = '';
end
try, rep.version = ['MATLAB R' version('-release')]; catch, rep.version = ''; end
if strcmp(rep.version, 'MATLAB R'), rep.version = ''; end
rep.fecha = datestr(now, 'dd-mm-yyyy');
Ib_AT  = sis.Sbase / (sqrt(3) * Vb_AT);
nPag   = 3 + ~isempty(imgSrc);
d2     = @(x) sprintf('%.2f', round(x*1e2)/1e2 + 0);   % "+ 0" evita imprimir -0.00
d3     = @(x) sprintf('%.3f', round(x*1e3)/1e3 + 0);
d4     = @(x) sprintf('%.4f', round(x*1e4)/1e4 + 0);
ang    = @(x) sprintf('%.1f', (abs(x) > 1e-9) * round(rad2deg(angle(x))*10)/10 + 0);

h = {};
h{end+1} = ['<!DOCTYPE html><html lang="es"><head><meta charset="UTF-8">' ...
    '<title>Short-Circuit Report - ' rep.proyecto '</title><style>' estiloReporte() '</style></head><body>'];

% ------------------------- PÁGINA 1: DATOS DE ENTRADA --------------------
h{end+1} = encabezadoETAP(rep, 1, nPag);
h{end+1} = '<h1>DATOS DE ENTRADA</h1>';

h{end+1} = '<h2>Datos de buses</h2>';
filas = cell(nB, 5);
for b = 1:nB
    filas(b,:) = {nombresBus{b}, d3(kVbus(b)), d3(kVbus(b)), d2(100*sis.Vpre), '0.0'};
end
h{end+1} = tablaETAP(['<tr><th rowspan="2" class="l">Bus ID</th><th rowspan="2">kV nominal</th>' ...
    '<th rowspan="2">kV base</th><th colspan="2" class="g">Tensión prefalla</th></tr>' ...
    '<tr><th>% Mag.</th><th>Ang.</th></tr>'], filas);

h{end+1} = sprintf('<h2>Datos de ramas</h2><p class="nota">Impedancias en %% sobre base de %g MVA</p>', sis.Sbase);
filas = {T1.nombre, nombresBus{1}, nombresBus{2}, 'Transformador 2D', ...
         sprintf('%g kVA, %g/%g kV, Z = %g %%', T1.S*1000, T1.kVp, T1.kVs, T1.Zpct), ...
         d4(100*real(z.T1)), d4(100*imag(z.T1))};
for k = 1:nM
    filas(end+1,:) = {['Cable ' mot(k).nombre], nombresBus{2+k}, nombresBus{2}, 'Cable', ...
        sprintf('%s kcmil %s, %g m, conduit %s', mot(k).calibre, mot(k).material, mot(k).L, mot(k).conduit), ...
        d4(100*real(z.cab(k))), d4(100*imag(z.cab(k)))}; %#ok<SAGROW>
end
h{end+1} = tablaETAP(['<tr><th rowspan="2" class="l">ID</th><th colspan="2" class="g">Conexión</th>' ...
    '<th rowspan="2" class="l">Tipo</th><th rowspan="2" class="l">Datos</th>' ...
    '<th colspan="2" class="g">Impedancia (%)</th></tr>' ...
    '<tr><th class="l">From Bus</th><th class="l">To Bus</th><th>R</th><th>X</th></tr>'], filas, [1 2 3 4 5]);

h{end+1} = '<h2>Fuentes y máquinas</h2>';
filas = {red.nombre, nombresBus{1}, 'Red (Swing)', sprintf('%g MVAsc, %g kV', red.Scc, red.kV), ...
         d4(100*real(z.red)), d4(100*imag(z.red))};
for k = 1:nM
    filas(end+1,:) = {mot(k).nombre, nombresBus{2+k}, 'Motor de inducción', ...
        sprintf('%g HP (%g kVA), X"d = %g %%', mot(k).HP, mot(k).HP*mot(k).kVA_HP, mot(k).Xpct), ...
        d4(100*real(z.mot(k))), d4(100*imag(z.mot(k)))}; %#ok<SAGROW>
end
h{end+1} = tablaETAP(['<tr><th rowspan="2" class="l">ID</th><th rowspan="2" class="l">Bus</th>' ...
    '<th rowspan="2" class="l">Tipo</th><th rowspan="2" class="l">Rating</th>' ...
    '<th colspan="2" class="g">Impedancia (%)</th></tr><tr><th>R</th><th>X</th></tr>'], filas, [1 2 3 4]);
h{end+1} = ['<p class="nota">Cargas excluidas (no aportan corriente de cortocircuito): ' ...
            strjoin(cargas, '; ') '.</p>'];
h{end+1} = sprintf(['<p class="nota">Tabla 9 NOM-001-SEDE-2012 (600 V, 3F, 60 Hz, 75 &deg;C). ' ...
    'Bases: %g MVA; %g kV (Z<sub>base</sub> = %.4f &Omega;); %g kV (Z<sub>base</sub> = %.6f &Omega;).</p></div>'], ...
    sis.Sbase, Vb_AT, Vb_AT^2/sis.Sbase, Vb_BT, Zb_BT);

% ------------------------ PÁGINA 2: REPORTE DE FALLA ---------------------
h{end+1} = encabezadoETAP(rep, 2, nPag);
h{end+1} = '<h1>SHORT-CIRCUIT REPORT</h1>';
h{end+1} = sprintf('<p class="falla">Falla en bus: <b>%s</b></p>', nombresBus{bF});
h{end+1} = sprintf(['<table class="pre"><tr><td>Tensión prefalla = %.3f kV</td>' ...
    '<td>= %.2f %% de kV nominal del bus (%.3f kV)</td></tr><tr><td></td>' ...
    '<td>= %.2f %% de kV base (%.3f kV)</td></tr></table>'], ...
    sis.Vpre*kVbus(bF), 100*sis.Vpre, kVbus(bF), 100*sis.Vpre, kVbus(bF));

% Contribuciones: total, ramas adyacentes y fuentes (kA referidos al From Bus)
cR = {nombresBus{bF}, 'Total', Vfal(bF), If, IbF};
I12 = (Vfal(1) - Vfal(2)) / z.T1;
cR(end+1,:) = {nombresBus{1}, nombresBus{2}, Vfal(1), I12, Ib_AT};
for k = 1:nM
    cR(end+1,:) = {nombresBus{2+k}, nombresBus{2}, Vfal(2+k), ...
        (Vfal(2+k) - Vfal(2)) / z.cab(k), IbF}; %#ok<SAGROW>
end
cR(end+1,:) = {red.nombre, nombresBus{1}, sis.Vpre, Iap(1), Ib_AT};
for k = 1:nM
    cR(end+1,:) = {mot(k).nombre, nombresBus{2+k}, sis.Vpre, Iap(1+k), IbF}; %#ok<SAGROW>
end
filas = cell(size(cR,1), 9);
for r = 1:size(cR,1)
    V = cR{r,3};  I = cR{r,4};  Ikv = I * cR{r,5};
    filas(r,:) = {cR{r,1}, cR{r,2}, d2(100*abs(V)), ang(V), d3(real(Ikv)), d3(imag(Ikv)), ...
                  d3(abs(Ikv)), ang(Ikv), sprintf('%.1f', 100*abs(I)/abs(If))};
end
h{end+1} = tablaETAP(['<tr><th colspan="2" class="g">Contribución</th><th colspan="7" class="g">Falla Trifásica</th></tr>' ...
    '<tr><th rowspan="2" class="l">From Bus<br>ID</th><th rowspan="2" class="l">To Bus<br>ID</th>' ...
    '<th colspan="2" class="g">% V From Bus</th><th colspan="4" class="g">Corriente en From Bus (kA)</th>' ...
    '<th rowspan="2">% del<br>total</th></tr>' ...
    '<tr><th>Mag.</th><th>Ang.</th><th>Real</th><th>Imag.</th><th>Mag.</th><th>Ang.</th></tr>'], ...
    filas, [1 2], 1);
h{end+1} = '<p class="nota">Corrientes en kA referidas a la tensión del From Bus. Ángulos en grados.</p>';

h{end+1} = '<table class="pre res">';
h{end+1} = sprintf('<tr><td>Z<sub>eq</sub> (Thévenin)</td><td>= %s pu</td><td>= %.4f &ang; %.2f&deg; pu</td></tr>', ...
    fz(Zbus(bF,bF)), abs(Zbus(bF,bF)), rad2deg(angle(Zbus(bF,bF))));
h{end+1} = sprintf('<tr><td>I"k simétrica</td><td>= %.4f pu</td><td>= <b>%.3f kA</b></td></tr>', abs(If), abs(If)*IbF);
h{end+1} = sprintf('<tr><td>S<sub>cc</sub></td><td>= %.2f MVA</td><td></td></tr>', res(bF).Scc_MVA);
h{end+1} = sprintf('<tr><td>X/R</td><td>= %.1f</td><td>&kappa; = %.3f</td></tr>', res(bF).XR, res(bF).kappa);
h{end+1} = sprintf('<tr><td>i<sub>p</sub> pico</td><td>= %.3f kA</td><td></td></tr></table></div>', res(bF).Ip_kA);

% --------------------- PÁGINA 3: REPORTE RESUMEN -------------------------
h{end+1} = encabezadoETAP(rep, 3, nPag);
h{end+1} = '<h1>SHORT-CIRCUIT SUMMARY REPORT</h1>';
h{end+1} = '<p class="falla"><b>Corrientes de falla trifásica en todos los buses</b></p>';
filas = cell(nB, 9);
for b = 1:nB
    if res(b).XR > 999, sXR = '&gt;999'; else, sXR = sprintf('%.1f', res(b).XR); end
    filas(b,:) = {res(b).bus, d3(res(b).kV), d4(real(res(b).Zth)), d4(imag(res(b).Zth)), ...
        d3(res(b).Icc_kA), d2(res(b).Scc_MVA), sXR, d3(res(b).kappa), d3(res(b).Ip_kA)};
end
h{end+1} = tablaETAP(['<tr><th colspan="2" class="g">Bus</th><th colspan="2" class="g">Z<sub>th</sub> (pu)</th>' ...
    '<th colspan="5" class="g">Falla Trifásica</th></tr>' ...
    '<tr><th class="l">ID</th><th>kV</th><th>R</th><th>X</th><th>I"k (kA)</th><th>S<sub>cc</sub> (MVA)</th>' ...
    '<th>X/R</th><th>&kappa;</th><th>i<sub>p</sub> (kA)</th></tr>'], filas, 1);
h{end+1} = '<p class="nota">I"k: corriente simétrica inicial. i<sub>p</sub> = &kappa;&middot;&radic;2&middot;I"k, &kappa; = 1.02 + 0.98&middot;e<sup>-3R/X</sup> (IEC 60909-0).</p>';

h{end+1} = '<h2>Validación contra el método manual</h2><table class="pre">';
h{end+1} = sprintf('<tr><td>Método manual (lámina)</td><td>= %.2f kA</td></tr>', ref.Icc_kA);
h{end+1} = sprintf('<tr><td>Este programa (Z<sub>bus</sub>)</td><td>= %.2f kA</td></tr>', res(bF).Icc_kA);
h{end+1} = sprintf('<tr><td>Diferencia</td><td>= %+.2f %% (la lámina redondea a dos decimales)</td></tr>', err);
h{end+1} = sprintf('<tr><td>|Z<sub>bus</sub> &minus; Z<sub>serie-paralelo</sub>|</td><td>= %.2e pu</td></tr></table>', ...
    abs(Zbus(bF,bF) - reduccionManual(z)));

h{end+1} = '<h2>Consideraciones</h2><ol>';
h{end+1} = sprintf('<li>Método por unidad, S<sub>base</sub> = %g MVA, tensión prefalla %.2f pu.</li>', sis.Sbase, sis.Vpre);
h{end+1} = '<li>Las cargas estáticas (alumbrado) no aportan corriente de cortocircuito.</li>';
h{end+1} = '<li>Potencia de motores aproximada como 1 HP &asymp; 1 kVA; X"d según fabricante.</li>';
if isinf(red.XR) && isinf(T1.XR)
    h{end+1} = '<li>Red y transformador como reactancias puras (X/R = &infin;): &kappa; &rarr; 2.0, i<sub>p</sub> conservador.</li>';
end
h{end+1} = '</ol></div>';

% ---------------------------- PÁGINA 4: GRÁFICAS -------------------------
if ~isempty(imgSrc)
    h{end+1} = encabezadoETAP(rep, 4, nPag);
    h{end+1} = '<h1>GRÁFICAS</h1>';
    h{end+1} = sprintf('<img src="%s" alt="Gráficas de cortocircuito"></div>', imgSrc);
end
h{end+1} = '</body></html>';

fid = fopen(archivoHTML, 'w', 'n', 'UTF-8');
fprintf(fid, '%s', strjoin(h, char(10)));
fclose(fid);

% --- Resultados en Excel (opcional, solo MATLAB) ---
try
    T = struct2table(rmfield(res, 'Zth'));
    writetable(T, fullfile(rep.carpeta, 'Resultados_Cortocircuito.xlsx'));
catch
end

fprintf('\n  REPORTE GENERADO en:\n    %s\n', rep.carpeta);
if rep.abrir
    try, web(archivoHTML, '-browser'); catch, end
end


%% ====================== FUNCIONES LOCALES ===============================
function z = zComplejo(Zmag, XR)
% Impedancia compleja a partir de su magnitud y relación X/R.
% XR = Inf -> reactancia pura (j*Zmag).
    th = atan(XR);
    z  = Zmag * (cos(th) + 1i*sin(th));
    if isinf(XR), z = 1i*Zmag; end
end

function zp = par(za, zb)
% Paralelo de dos impedancias.
    zp = (za .* zb) ./ (za + zb);
end

function Y = armarYbus(ramas, n)
% Arma la matriz de admitancias nodal. ramas = [desde hacia z], hacia=0 es tierra.
    Y = zeros(n);
    for r = 1:size(ramas,1)
        i = real(ramas(r,1));  j = real(ramas(r,2));  y = 1/ramas(r,3);
        Y(i,i) = Y(i,i) + y;
        if j > 0
            Y(j,j) = Y(j,j) + y;
            Y(i,j) = Y(i,j) - y;
            Y(j,i) = Y(j,i) - y;
        end
    end
end

function Zeq = reduccionManual(z)
% Reducción serie-paralelo idéntica a la lámina (para comprobar Zbus).
    Z1  = z.red + z.T1;                          % Serie red + T1
    Z2  = 1 / sum(1 ./ (z.cab + z.mot));         % Ramas de motor en paralelo
    Zeq = par(Z1, Z2);
end

function rep = pedirDatosReporte(rep)
% Abre una ventana para capturar los datos del encabezado del reporte.
% Si el usuario presiona "Cancelar", devuelve [] y el cálculo se detiene.
    campos = {'proyecto','empresa','ubicacion','ingeniero','caso','revision','config','obs1','obs2'};
    etiquetas = {'Nombre del proyecto:', 'Empresa:', 'Ubicación:', 'Ingeniero:', ...
                 'Caso de estudio:', 'Revisión:', 'Configuración:', ...
                 'Observación (renglón 1):', 'Observación (renglón 2):'};
    valores = cellfun(@(c) rep.(c), campos, 'UniformOutput', false);
    try
        opts.Resize = 'on';  opts.WindowStyle = 'normal';
        resp = inputdlg(etiquetas, 'Datos del reporte de cortocircuito', [1 70], valores, opts);
    catch
        resp = valores;       % Sin interfaz gráfica: se usan los valores por defecto
    end
    if isempty(resp), rep = []; return; end
    for k = 1:numel(campos)
        rep.(campos{k}) = escHTML(strtrim(resp{k}));
    end
end

function s = escHTML(s)
% Evita que caracteres como & < > rompan el formato del reporte HTML.
    s = strrep(s, '&', '&amp;');  s = strrep(s, '<', '&lt;');  s = strrep(s, '>', '&gt;');
end

function s = fz(z)
% Formato de número complejo para el reporte: a + jb
    if imag(z) < 0, sg = '&minus;'; else, sg = '+'; end
    s = sprintf('%.4f %s j%.4f', real(z), sg, abs(imag(z)));
end

function s = encabezadoETAP(rep, pag, nPag)
% Bloque de encabezado de cada página, al estilo de los reportes de ETAP.
    s = sprintf(['<div class="page"><table class="hdr"><tr>' ...
        '<td class="lab">Proyecto:<br>Empresa:<br>Ubicación:<br>Ingeniero:<br>Archivo:</td>' ...
        '<td class="val">%s<br>%s<br>%s<br>%s<br>%s</td>' ...
        '<td class="mid"><span class="sw">MATLAB</span><br><span class="ver">%s</span>' ...
        '<br><br>Caso de estudio: &nbsp;%s</td>' ...
        '<td class="lab">Página:<br>Fecha:<br>Método:<br>Revisión:<br>Config.:</td>' ...
        '<td class="val">%d de %d<br>%s<br>Zbus (pu)<br>%s<br>%s</td></tr></table>' ...
        '<div class="obs">%s<br>%s</div>'], ...
        rep.proyecto, rep.empresa, rep.ubicacion, rep.ingeniero, rep.archivo, ...
        rep.version, rep.caso, pag, nPag, rep.fecha, rep.revision, rep.config, rep.obs1, rep.obs2);
end

function s = tablaETAP(thead, celdas, colsIzq, filasNegritas)
% Tabla con encabezado agrupado (HTML de thead) y celdas de texto.
% colsIzq: columnas alineadas a la izquierda (el resto, a la derecha).
    if nargin < 3, colsIzq = 1; end
    if nargin < 4, filasNegritas = []; end
    s = ['<table class="dat"><thead>' thead '</thead><tbody>'];
    for r = 1:size(celdas,1)
        if any(r == filasNegritas), s = [s '<tr class="tot">']; else, s = [s '<tr>']; end %#ok<AGROW>
        for c = 1:size(celdas,2)
            if any(c == colsIzq), cl = ' class="l"'; else, cl = ''; end
            s = [s sprintf('<td%s>%s</td>', cl, celdas{r,c})]; %#ok<AGROW>
        end
        s = [s '</tr>']; %#ok<AGROW>
    end
    s = [s '</tbody></table>'];
end

function src = imagenBase64(archivo)
% Incrusta la imagen en el HTML para que el reporte sea un solo archivo.
    fid = fopen(archivo, 'rb');  bytes = fread(fid, Inf, '*uint8');  fclose(fid);
    try
        src = ['data:image/png;base64,' char(matlab.net.base64encode(bytes))];
    catch
        [~, n, e] = fileparts(archivo);  src = [n e];   % Respaldo: imagen junto al HTML
    end
end

function css = estiloReporte()
% Estilo de hoja tipo visor de reportes de ETAP (Times, páginas tamaño carta).
    css = [ ...
     'body{background:#9a9a9a;margin:0;padding:20px 0;font-family:"Times New Roman",Times,serif;color:#000;font-size:13px}' ...
     '.page{background:#fff;width:8.5in;min-height:11in;margin:0 auto 24px;padding:.45in .5in;box-sizing:border-box;box-shadow:0 2px 8px rgba(0,0,0,.4)}' ...
     '.hdr{width:100%;border-collapse:collapse;font-size:13px}.hdr td{vertical-align:top;line-height:1.75}' ...
     '.hdr .lab{color:#000;white-space:nowrap;padding-right:10px;width:1%}.hdr .val{color:#1f2f9a;width:28%}' ...
     '.hdr .mid{text-align:center;color:#000;white-space:nowrap}.sw{color:#8b0000;font-weight:bold;font-size:15px}.ver{color:#8b0000}' ...
     '.obs{border-top:1px solid #000;border-bottom:2px solid #1f2f9a;margin:10px -0.5in 18px;padding:6px .5in;line-height:1.5}' ...
     'h1{text-align:center;color:#1f2f9a;font-size:15px;text-decoration:underline;margin:18px 0 22px;letter-spacing:.3px}' ...
     'h2{font-size:13px;color:#1f2f9a;margin:20px 0 4px;font-weight:bold}' ...
     '.falla{margin:4px 0}.pre{border-collapse:collapse;margin:6px 0 14px}.pre td{padding:1px 30px 1px 0;color:#1f2f9a}' ...
     '.pre td:first-child{color:#000}.res{margin-top:16px}' ...
     '.dat{width:100%;border-collapse:collapse;margin:6px 0;font-size:12px}' ...
     '.dat th{font-weight:normal;padding:2px 5px;text-align:right;border-bottom:1px solid #000;vertical-align:bottom}' ...
     '.dat th.g{text-align:center;color:#1f2f9a}.dat th.l,.dat td.l{text-align:left}' ...
     '.dat thead tr:first-child th{border-top:1px solid #000}' ...
     '.dat td{padding:3px 5px;text-align:right;white-space:nowrap}.dat tbody tr:first-child td{padding-top:8px}' ...
     '.dat tr.tot td{border-bottom:1px solid #bbb;padding-bottom:6px}' ...
     '.nota{font-size:11.5px;color:#333;margin:4px 0}ol{margin:4px 0;padding-left:20px}li{margin:2px 0}' ...
     'img{width:100%;border:1px solid #999}' ...
     '@media print{body{background:#fff;padding:0}.page{box-shadow:none;margin:0;page-break-after:always;width:auto;min-height:auto}}'];
end

function imprimirZ(nombre, z)
    fprintf('    %-48s %9.4f + j%9.4f pu\n', nombre, real(z), imag(z));
end

function [R, X] = buscarCable(t, calibre, material, conduit)
% Devuelve R y XL [ohm/km] de la Tabla 9 NOM-001-SEDE-2012.
    idx = find(strcmp(t.calibre, calibre), 1);
    if isempty(idx), error('Calibre "%s" no encontrado en Tabla 9.', calibre); end
    c = lower(conduit);
    switch c
        case {'pvc','aluminio'}, X = t.XL(idx,1);
        case 'acero',            X = t.XL(idx,2);
        otherwise, error('Conduit "%s" no válido (pvc | aluminio | acero).', conduit);
    end
    col = find(strcmp({'pvc','aluminio','acero'}, c));
    switch lower(material)
        case 'cu', R = t.R_Cu(idx,col);
        case 'al', R = t.R_Al(idx,col);
        otherwise, error('Material "%s" no válido (Cu | Al).', material);
    end
    if isnan(R), error('Sin dato de R para %s %s en Tabla 9.', calibre, material); end
end

function t = tablaNOM9()
% NOM-001-SEDE-2012, Tabla 9: R y XL en c.a., 600 V, 3F, 60 Hz, 75 °C.
% Tres conductores individuales en tubo conduit. Valores en ohm/km al neutro.
% Columnas XL: [PVC/Aluminio, Acero]  | Columnas R: [PVC, Aluminio, Acero]
    t.calibre = {'14','12','10','8','6','4','3','2','1','1/0','2/0','3/0','4/0', ...
                 '250','300','350','400','500','600','750','1000'};
    t.XL = [0.190 0.240; 0.177 0.223; 0.164 0.207; 0.171 0.213; 0.167 0.210;
            0.157 0.197; 0.154 0.194; 0.148 0.187; 0.151 0.187; 0.144 0.180;
            0.141 0.177; 0.138 0.171; 0.135 0.167; 0.135 0.171; 0.135 0.167;
            0.131 0.164; 0.131 0.161; 0.128 0.157; 0.128 0.157; 0.125 0.157;
            0.121 0.151];
    t.R_Cu = [10.2 10.2 10.2; 6.6 6.6 6.6; 3.9 3.9 3.9; 2.56 2.56 2.56;
              1.61 1.61 1.61; 1.02 1.02 1.02; 0.82 0.82 0.82; 0.62 0.66 0.66;
              0.49 0.52 0.52; 0.39 0.43 0.39; 0.33 0.33 0.33; 0.253 0.269 0.259;
              0.203 0.220 0.207; 0.171 0.187 0.177; 0.144 0.161 0.148;
              0.125 0.141 0.128; 0.108 0.125 0.115; 0.089 0.105 0.095;
              0.075 0.092 0.082; 0.062 0.079 0.069; 0.049 0.062 0.059];
    t.R_Al = [NaN NaN NaN; NaN NaN NaN; NaN NaN NaN; NaN NaN NaN;
              2.66 2.66 2.66; 1.67 1.67 1.67; 1.31 1.35 1.31; 1.05 1.05 1.05;
              0.82 0.85 0.82; 0.66 0.69 0.66; 0.52 0.52 0.52; 0.43 0.43 0.43;
              0.33 0.36 0.33; 0.279 0.295 0.282; 0.233 0.249 0.236;
              0.200 0.217 0.207; 0.177 0.194 0.180; 0.141 0.157 0.148;
              0.118 0.135 0.125; 0.095 0.112 0.102; 0.075 0.089 0.082];
end
