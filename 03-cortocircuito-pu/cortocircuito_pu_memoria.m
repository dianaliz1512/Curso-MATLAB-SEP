%% =========================================================================
%  CÁLCULO DE CORTOCIRCUITO TRIFÁSICO — MÉTODO POR UNIDAD (pu)
%  VERSIÓN AVANZADA CON REPORTE TIPO MEMORIA DE CÁLCULO (FORMATO EPSOL)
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
%   * Memoria de cálculo con formato propio de EPSOL (HTML, imprimible a PDF):
%       portada, resumen con resultados clave, datos, impedancias, falla,
%       validación, sensibilidad y conclusiones
%
%  Requiere MATLAB R2016b o superior (funciones locales en scripts)
%  Nota: con X/R = Inf (como en la lámina) el factor kappa tiende a 2.0;
%        para un Ip realista, captura X/R reales de la red y del transformador.
%  EPSOL | Diciembre 2026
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

% --- Datos del reporte (portada y pie de página) ---
% Estos son los valores por defecto; al correr el código se abre una ventana
% para capturarlos (pon rep.pedirDatos = false para no mostrarla).
rep.pedirDatos = true;
rep.proyecto  = 'Cálculo de cortocircuito';
rep.empresa   = 'EPSOL';
rep.ubicacion = '';
rep.ingeniero = '';
rep.archivo   = 'cortocircuito_pu_memoria.m';
rep.caso      = 'Falla 3F';
rep.revision  = 'Base';
rep.obs1      = '';      % Nota opcional que aparece debajo del objetivo
rep.obs2      = '';
rep.carpeta   = fullfile(pwd, ['Memoria_Cortocircuito_' datestr(now,'yyyymmdd_HHMM')]);
rep.abrir     = true;                       % Abrir el reporte al terminar
rep.logo      = '';     % Ruta de una imagen del logo (PNG o JPG). Vacío = texto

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
% Colores EPSOL
col.verde  = [0.031 0.388 0.345];     % #086358
col.verde2 = [0.251 0.749 0.435];     % #40bf6f
col.gris   = [0.48 0.54 0.53];

fig = figure('Name','Cortocircuito por unidad','Color','w','Position',[100 100 1200 750]);
subplot(2,2,1); grafAportaciones(nombresFuente, abs(Iap)*IbF, col);
subplot(2,2,2); grafBuses(nombresBus, [res.Icc_kA], col);
subplot(2,2,3); grafCable(Lvec, IccL, IccL0, mot(1).L, col);
subplot(2,2,4); grafRed(SccVec, IccS, red.Scc, col);

%% ============== 10. MEMORIA DE CÁLCULO (FORMATO EPSOL) ===================
% Genera una carpeta con: la memoria en HTML (un solo archivo con las
% gráficas incluidas, se imprime a PDF desde el navegador), las gráficas
% en PNG y los resultados en Excel.
if ~exist(rep.carpeta, 'dir'), mkdir(rep.carpeta); end
archivoHTML = fullfile(rep.carpeta, 'Memoria_Cortocircuito.html');
try, print(fig, fullfile(rep.carpeta, 'graficas_cortocircuito.png'), '-dpng', '-r150'); catch, end

% Gráficas individuales para cada sección de la memoria
img.buses = exportarGrafica(rep.carpeta, 'graf_buses.png', ...
            @() grafBuses(nombresBus, [res.Icc_kA], col));
img.cable = exportarGrafica(rep.carpeta, 'graf_cable.png', ...
            @() grafCable(Lvec, IccL, IccL0, mot(1).L, col));
img.red   = exportarGrafica(rep.carpeta, 'graf_red.png', ...
            @() grafRed(SccVec, IccS, red.Scc, col));

try, rep.version = ['MATLAB R' version('-release')]; catch, rep.version = 'MATLAB'; end
if strcmp(rep.version, 'MATLAB R'), rep.version = 'MATLAB'; end
rep.fecha = datestr(now, 'dd/mm/yyyy');
Ib_AT = sis.Sbase / (sqrt(3) * Vb_AT);
d2    = @(x) sprintf('%.2f', round(x*1e2)/1e2 + 0);    % "+ 0" evita imprimir -0.00
d3    = @(x) sprintf('%.3f', round(x*1e3)/1e3 + 0);
d4    = @(x) sprintf('%.4f', round(x*1e4)/1e4 + 0);
pct   = 100 * abs(Iap) / abs(If);                       % % de cada aportación
pctMot = sum(pct(2:end));
bus   = nombresBus{bF};

pags = {};    % cada página: {titulo de sección, contenido HTML}

% --------------------------- PORTADA -------------------------------------
if ~isempty(rep.logo) && exist(rep.logo, 'file')
    marca = sprintf('<img class="logo" src="%s" alt="%s">', imagenBase64(rep.logo), rep.empresa);
else
    marca = sprintf('<div class="logo-txt">%s</div>', rep.empresa);
end
filasPortada = {'Proyecto', rep.proyecto; 'Ubicación', rep.ubicacion; ...
                'Caso de estudio', rep.caso; 'Elaboró', rep.ingeniero; ...
                'Revisión', rep.revision; 'Fecha', rep.fecha};
dp = '';
for r = 1:size(filasPortada,1)
    if ~isempty(filasPortada{r,2})
        dp = [dp sprintf('<tr><th>%s</th><td>%s</td></tr>', filasPortada{r,:})]; %#ok<AGROW>
    end
end
portada = [ ...
    '<section class="pag portada"><div class="franja"></div>' marca ...
    '<p class="tipo">Memoria de cálculo</p>' ...
    '<h1>Estudio de cortocircuito trifásico</h1>' ...
    '<p class="sub">Método por unidad y matriz de impedancias de bus (Z<sub>bus</sub>)</p>' ...
    '<table class="datos">' dp '</table>' ...
    sprintf(['<div class="destacado"><span class="num">%s <small>kA</small></span>' ...
             '<span class="txt">Corriente de cortocircuito trifásico simétrica en el %s</span></div>'], ...
             d2(res(bF).Icc_kA), bus) ...
    sprintf('<p class="gen">Documento generado con %s · %s</p></section>', rep.version, rep.archivo)];

% ---------------------- 1–2. OBJETIVO Y RESULTADOS -----------------------
c = sprintf(['<h2><span>1</span>Objetivo y alcance</h2>' ...
    '<p>Determinar la corriente de cortocircuito trifásico en todos los buses del sistema, ' ...
    'con énfasis en el %s, para verificar la capacidad interruptiva de los equipos y ' ...
    'servir de base para el ajuste de las protecciones. El cálculo se hace por el método ' ...
    'por unidad sobre una base de %g MVA, armando la matriz de impedancias de bus (Z<sub>bus</sub>).</p>'], ...
    bus, sis.Sbase);
obs = strtrim([rep.obs1 ' ' rep.obs2]);
if ~isempty(strtrim(obs)), c = [c sprintf('<p class="nota">%s</p>', obs)]; end

c = [c '<h2><span>2</span>Resultados principales</h2><div class="kpis">' ...
    tarjeta(d2(res(bF).Icc_kA), 'kA', ['Corriente simétrica I"k<br>' bus]) ...
    tarjeta(d2(res(bF).Ip_kA),  'kA', sprintf('Corriente pico i<sub>p</sub><br>&kappa; = %.3f', res(bF).kappa)) ...
    tarjeta(d2(res(bF).Scc_MVA),'MVA', ['Potencia de cortocircuito<br>' bus]) ...
    tarjeta(sprintf('%.1f', pct(1)), '%', sprintf('Aportación de la red<br>motores: %.1f %%', pctMot)) ...
    '</div>'];

filas = cell(nB, 6);
for b = 1:nB
    if res(b).XR > 999, sXR = '&gt; 999'; else, sXR = sprintf('%.1f', res(b).XR); end
    filas(b,:) = {res(b).bus, d2(res(b).kV), d3(res(b).Icc_kA), d2(res(b).Scc_MVA), sXR, d3(res(b).Ip_kA)};
end
c = [c '<h3>Falla trifásica en cada bus</h3>' ...
    tabla({'Bus','kV','I"k (kA)','S<sub>cc</sub> (MVA)','X/R','i<sub>p</sub> (kA)'}, filas, 1, bF)];
if ~isempty(img.buses), c = [c sprintf('<img class="graf" src="%s" alt="Corriente por bus">', img.buses)]; end
pags(end+1,:) = {'Resultados', c};

% --------------------- 3–5. DATOS, BASES E IMPEDANCIAS -------------------
filas = {red.nombre, 'Red de suministro', sprintf('%g MVA de cortocircuito en %g kV', red.Scc, red.kV); ...
         T1.nombre, 'Transformador', sprintf('%g kVA, %g / %g kV, Z = %g %%', T1.S*1000, T1.kVp, T1.kVs, T1.Zpct)};
for k = 1:nM
    filas(end+1,:) = {mot(k).nombre, 'Motor de inducción', ...
        sprintf('%g HP (≈ %g kVA), X"d = %g %%', mot(k).HP, mot(k).HP*mot(k).kVA_HP, mot(k).Xpct)}; %#ok<SAGROW>
    filas(end+1,:) = {['Cable ' mot(k).nombre], 'Alimentador', ...
        sprintf('%s kcmil %s, %g m, tubo de %s', mot(k).calibre, mot(k).material, mot(k).L, mot(k).conduit)}; %#ok<SAGROW>
end
c = ['<h2><span>3</span>Datos del sistema</h2>' tabla({'Equipo','Tipo','Datos'}, filas, 1:3) ...
     '<p class="nota">No se consideran por no aportar corriente de cortocircuito: ' strjoin(cargas, '; ') '.</p>'];

filas = {'Alta tensión', d2(Vb_AT), d4(Ib_AT), d4(Vb_AT^2/sis.Sbase); ...
         'Baja tensión', d2(Vb_BT), d4(IbF), sprintf('%.6f', Zb_BT)};
c = [c sprintf('<h2><span>4</span>Valores base</h2><p>S<sub>base</sub> = %g MVA en todo el sistema; tensión prefalla = %.2f pu.</p>', sis.Sbase, sis.Vpre) ...
     tabla({'Zona','V<sub>base</sub> (kV)','I<sub>base</sub> (kA)','Z<sub>base</sub> (&Omega;)'}, filas, 1)];

filas = {red.nombre, d4(real(z.red)), d4(imag(z.red)), d4(abs(z.red)); ...
         T1.nombre,  d4(real(z.T1)),  d4(imag(z.T1)),  d4(abs(z.T1))};
for k = 1:nM
    filas(end+1,:) = {['Cable ' mot(k).nombre], d4(real(z.cab(k))), d4(imag(z.cab(k))), d4(abs(z.cab(k)))}; %#ok<SAGROW>
    filas(end+1,:) = {mot(k).nombre, d4(real(z.mot(k))), d4(imag(z.mot(k))), d4(abs(z.mot(k)))}; %#ok<SAGROW>
end
c = [c sprintf('<h2><span>5</span>Impedancias en por unidad</h2><p>Todas referidas a %g MVA y a la tensión base de su zona.</p>', sis.Sbase) ...
     tabla({'Elemento','R (pu)','X (pu)','|Z| (pu)'}, filas, 1) ...
     '<p class="nota">R y X de los cables: Tabla 9 de la NOM-001-SEDE-2012 (600 V, 60 Hz, 75 &deg;C).</p>'];
pags(end+1,:) = {'Datos del sistema', c};

% ------------------------ 6. FALLA EN EL BUS -----------------------------
c = sprintf(['<h2><span>6</span>Falla trifásica en el %s</h2><div class="ficha">' ...
    '<div><b>Z<sub>eq</sub> (Thévenin)</b><span>%s pu = %.4f &ang; %.2f&deg;</span></div>' ...
    '<div><b>Corriente de falla</b><span>%.4f pu &times; %.2f kA = <strong>%.2f kA</strong></span></div>' ...
    '<div><b>Corriente pico</b><span>&kappa; = %.3f (X/R = %.1f) &rarr; i<sub>p</sub> = %.2f kA</span></div></div>'], ...
    bus, fz(Zbus(bF,bF)), abs(Zbus(bF,bF)), rad2deg(angle(Zbus(bF,bF))), ...
    abs(If), IbF, abs(If)*IbF, res(bF).kappa, res(bF).XR, res(bF).Ip_kA);

filas = '';
for s = 1:numel(fuentes)
    filas = [filas barra(nombresFuente{s}, pct(s), sprintf('%.2f kA', abs(Iap(s))*IbF), sprintf('%.1f %%', pct(s)))]; %#ok<AGROW>
end
c = [c '<h3>¿De dónde viene la corriente?</h3><div class="barras">' filas '</div>' ...
     sprintf('<p class="nota">Corrientes referidas a %g kV. La suma da %.2f kA.</p>', Vb_BT, abs(sum(Iap))*IbF)];

filas = '';
for b = 1:nB
    filas = [filas barra(nombresBus{b}, 100*abs(Vfal(b)), sprintf('%.3f kV', abs(Vfal(b))*kVbus(b)), ...
                         sprintf('%.1f %%', 100*abs(Vfal(b))))]; %#ok<AGROW>
end
c = [c '<h3>Tensión en cada bus durante la falla</h3><div class="barras tension">' filas '</div>' ...
     '<p class="nota">Porcentaje de la tensión nominal de cada bus.</p>'];
pags(end+1,:) = {'Falla en el bus', c};

% ------------------- 7–8. VALIDACIÓN Y SENSIBILIDAD ----------------------
dZ = abs(Zbus(bF,bF) - reduccionManual(z));
c = sprintf(['<h2><span>7</span>Validación</h2><div class="compara">' ...
    '<div><small>Cálculo a mano</small><b>%.2f kA</b></div>' ...
    '<div><small>Este programa</small><b>%.3f kA</b></div>' ...
    '<div><small>Diferencia</small><b>%+.2f %%</b></div></div>' ...
    '<p>La diferencia se debe solo al redondeo del cálculo a mano. Además, la Z<sub>bus</sub> ' ...
    'coincide con la reducción serie-paralelo: |&Delta;Z| = %.2e pu.</p>'], ...
    ref.Icc_kA, res(bF).Icc_kA, err, dZ);

c = [c '<h2><span>8</span>Sensibilidad</h2>' ...
     sprintf(['<p><b>Longitud del alimentador.</b> Con motores, la corriente va de %.2f kA (%g m) a %.2f kA (%g m); ' ...
              'sin motores se queda en %.2f kA.</p>'], IccL(1), Lvec(1), IccL(end), Lvec(end), IccL0(1))];
if ~isempty(img.cable), c = [c sprintf('<img class="graf media" src="%s" alt="Sensibilidad al cable">', img.cable)]; end
c = [c sprintf(['<p><b>Potencia de cortocircuito de la red.</b> De %.2f kA con %g MVA a %.2f kA con %g MVA. ' ...
                'El transformador es el que limita la corriente.</p>'], IccS(1), SccVec(1), IccS(end), SccVec(end))];
if ~isempty(img.red), c = [c sprintf('<img class="graf media" src="%s" alt="Sensibilidad a la red">', img.red)]; end
pags(end+1,:) = {'Validación y sensibilidad', c};

% -------------------- 9–10. CONSIDERACIONES Y CONCLUSIONES ---------------
c = ['<h2><span>9</span>Consideraciones</h2><ul>' ...
     sprintf('<li>Método por unidad con S<sub>base</sub> = %g MVA y tensión prefalla de %.2f pu.</li>', sis.Sbase, sis.Vpre) ...
     '<li>Las cargas estáticas (alumbrado) no aportan corriente de cortocircuito.</li>' ...
     '<li>Potencia de los motores aproximada como 1 HP &asymp; 1 kVA, con su reactancia subtransitoria.</li>' ...
     '<li>Factor de pico &kappa; = 1.02 + 0.98&middot;e<sup>&minus;3/(X/R)</sup> (IEC 60909-0).</li>'];
if isinf(red.XR) && isinf(T1.XR)
    c = [c '<li>Red y transformador como reactancias puras (X/R = &infin;): la corriente pico es conservadora.</li>'];
end
c = [c '</ul><h2><span>10</span>Conclusiones</h2><ol class="concl">' ...
     sprintf('<li>La corriente de cortocircuito trifásico en el %s es de <b>%.2f kA</b> simétricos y %.2f kA pico.</li>', ...
             bus, res(bF).Icc_kA, res(bF).Ip_kA) ...
     sprintf('<li>La red aporta el %.1f %% de la corriente y los motores el %.1f %%.</li>', pct(1), pctMot) ...
     sprintf('<li>Los equipos de protección del %s deben tener una capacidad interruptiva mayor a %.2f kA.</li>', ...
             bus, res(bF).Icc_kA) ...
     sprintf('<li>El resultado coincide con el cálculo a mano (diferencia de %+.2f %%).</li>', err) ...
     '</ol>'];
pags(end+1,:) = {'Conclusiones', c};

% ------------------------- ARMAR EL DOCUMENTO ----------------------------
N = size(pags,1) + 1;            % + portada
h = {['<!DOCTYPE html><html lang="es"><head><meta charset="UTF-8"><title>Memoria de cálculo - ' ...
      rep.proyecto '</title><style>' estiloMemoria() '</style></head><body>'], portada};
for p = 1:size(pags,1)
    h{end+1} = sprintf(['<section class="pag"><header class="top"><span class="marca">%s</span>' ...
        '<span class="sec">%s</span></header><div class="cuerpo">%s</div>' ...
        '<footer class="pie"><span>%s</span><span>Rev. %s · %s</span><span>Pág. %d de %d</span></footer></section>'], ...
        rep.empresa, pags{p,1}, pags{p,2}, rep.proyecto, rep.revision, rep.fecha, p+1, N); %#ok<SAGROW>
end
h{end+1} = '</body></html>';

fid = fopen(archivoHTML, 'w', 'n', 'UTF-8');
fprintf(fid, '%s', strjoin(h, char(10)));
fclose(fid);

% --- Resultados en Excel (opcional) ---
try
    T = struct2table(rmfield(res, 'Zth'));
    writetable(T, fullfile(rep.carpeta, 'Resultados_Cortocircuito.xlsx'));
catch
end

fprintf('\n  MEMORIA DE CÁLCULO GENERADA en:\n    %s\n', rep.carpeta);
if rep.abrir
    try, web(archivoHTML, '-browser'); catch, end
end


%% ====================== FUNCIONES LOCALES ===============================
function rep = pedirDatosReporte(rep)
% Abre una ventana para capturar los datos de la portada de la memoria.
% Si el usuario presiona "Cancelar", devuelve [] y el cálculo se detiene.
    campos = {'proyecto','empresa','ubicacion','ingeniero','caso','revision','obs1','obs2'};
    etiquetas = {'Nombre del proyecto:', 'Empresa:', 'Ubicación:', 'Elaboró:', ...
                 'Caso de estudio:', 'Revisión:', ...
                 'Nota (renglón 1):', 'Nota (renglón 2):'};
    valores = cellfun(@(c) rep.(c), campos, 'UniformOutput', false);
    try
        opts.Resize = 'on';  opts.WindowStyle = 'normal';
        resp = inputdlg(etiquetas, 'Datos de la memoria de cálculo', [1 70], valores, opts);
    catch
        resp = valores;       % Sin interfaz gráfica: se usan los valores por defecto
    end
    if isempty(resp), rep = []; return; end
    for k = 1:numel(campos)
        rep.(campos{k}) = escHTML(strtrim(resp{k}));
    end
end

function s = tarjeta(valor, unidad, etiqueta)
% Tarjeta con un resultado clave (número grande + descripción).
    s = sprintf('<div class="kpi"><div class="v">%s <small>%s</small></div><div class="e">%s</div></div>', ...
                valor, unidad, etiqueta);
end

function s = barra(nombre, porcentaje, valor, etiqueta)
% Renglón con barra horizontal proporcional (0 a 100 %).
    w = max(0, min(100, porcentaje));
    s = sprintf(['<div class="fila"><span class="n">%s</span><span class="b"><i style="width:%.1f%%"></i></span>' ...
                 '<span class="x">%s</span><span class="p">%s</span></div>'], nombre, w, valor, etiqueta);
end

function s = tabla(enc, celdas, colsIzq, filaDestacada)
% Tabla sencilla. colsIzq: columnas alineadas a la izquierda.
    if nargin < 3, colsIzq = 1; end
    if nargin < 4, filaDestacada = []; end
    s = '<table class="t"><thead><tr>';
    for c = 1:numel(enc)
        if any(c == colsIzq), cl = ' class="l"'; else, cl = ''; end
        s = [s sprintf('<th%s>%s</th>', cl, enc{c})]; %#ok<AGROW>
    end
    s = [s '</tr></thead><tbody>'];
    for r = 1:size(celdas,1)
        if any(r == filaDestacada), s = [s '<tr class="dest">']; else, s = [s '<tr>']; end %#ok<AGROW>
        for c = 1:size(celdas,2)
            if any(c == colsIzq), cl = ' class="l"'; else, cl = ''; end
            s = [s sprintf('<td%s>%s</td>', cl, celdas{r,c})]; %#ok<AGROW>
        end
        s = [s '</tr>']; %#ok<AGROW>
    end
    s = [s '</tbody></table>'];
end

function src = exportarGrafica(carpeta, nombre, dibujar)
% Dibuja una gráfica en una figura oculta, la guarda en PNG y la devuelve
% lista para incrustarse en el HTML. Si algo falla, devuelve ''.
    src = '';
    try
        f = figure('Visible', 'off', 'Color', 'w', 'Position', [100 100 820 380]);
        dibujar();
        archivo = fullfile(carpeta, nombre);
        print(f, archivo, '-dpng', '-r150');
        close(f);
        src = imagenBase64(archivo);
    catch
        try, close(f); catch, end
    end
end

function grafAportaciones(nombres, I_kA, col)
    bar(1:numel(I_kA), I_kA, 0.55, 'FaceColor', col.verde, 'EdgeColor', 'none');
    set(gca, 'XTick', 1:numel(I_kA), 'XTickLabel', nombres, 'Box', 'off');
    ylim([0 1.15*max(I_kA)]); ylabel('Corriente [kA]'); grid on;
    for k = 1:numel(I_kA)
        text(k, I_kA(k), sprintf('%.2f kA', I_kA(k)), 'HorizontalAlignment', 'center', ...
             'VerticalAlignment', 'bottom');
    end
    title('Aportaciones a la falla');
end

function grafBuses(nombres, I_kA, col)
    barh(1:numel(I_kA), I_kA, 0.55, 'FaceColor', col.verde2, 'EdgeColor', 'none');
    set(gca, 'YTick', 1:numel(I_kA), 'YTickLabel', nombres, 'YDir', 'reverse', 'Box', 'off');
    xlim([0 1.18*max(I_kA)]); xlabel('I"k simétrica [kA]'); grid on;
    for k = 1:numel(I_kA)
        text(I_kA(k), k, sprintf('  %.2f kA', I_kA(k)), 'VerticalAlignment', 'middle');
    end
    title('Corriente de falla trifásica en cada bus');
end

function grafCable(L, I, I0, Lref, col)
    plot(L, I, '-', 'Color', col.verde, 'LineWidth', 2); hold on;
    plot(L, I0, '--', 'Color', col.gris, 'LineWidth', 1.5);
    yl = [floor(min(I0)*10)/10 - 0.2, ceil(max(I)*10)/10 + 0.2]; ylim(yl);
    plot([Lref Lref], yl, ':', 'Color', [0.3 0.3 0.3]);
    text(Lref, yl(2), sprintf(' %g m', Lref), 'VerticalAlignment', 'top');
    xlabel('Longitud del alimentador de motores [m]'); ylabel('I_{cc} [kA]'); grid on;
    legend('Con motores', 'Sin motores', 'Location', 'east'); box off; hold off;
    title('Sensibilidad a la longitud del cable');
end

function grafRed(S, I, Sref, col)
    plot(S, I, '-', 'Color', col.verde, 'LineWidth', 2); hold on;
    yl = [floor(min(I)*10)/10 - 0.2, ceil(max(I)*10)/10 + 0.2]; ylim(yl);
    plot([Sref Sref], yl, ':', 'Color', [0.3 0.3 0.3]);
    text(Sref, yl(1), sprintf(' %g MVA', Sref), 'VerticalAlignment', 'bottom');
    xlabel('S_{cc} de la red [MVA]'); ylabel('I_{cc} en el bus de falla [kA]'); grid on; box off; hold off;
    title('Sensibilidad a la potencia de la red');
end

function src = imagenBase64(archivo)
% Incrusta una imagen (PNG o JPG) en el HTML para que la memoria sea un solo archivo.
    [~, n, e] = fileparts(archivo);
    if any(strcmpi(e, {'.jpg', '.jpeg'})), mime = 'image/jpeg'; else, mime = 'image/png'; end
    fid = fopen(archivo, 'rb');  bytes = fread(fid, Inf, '*uint8');  fclose(fid);
    try
        src = ['data:' mime ';base64,' char(matlab.net.base64encode(bytes))];
    catch
        src = [n e];          % Respaldo: la imagen queda junto al HTML
    end
end

function css = estiloMemoria()
% Estilo de la memoria de cálculo con los colores de EPSOL (hoja tamaño carta).
    css = [ ...
     ':root{--v:#086358;--v2:#40bf6f;--t:#1d2b2a;--s:#5b6b68;--f:#eef4f2;--l:#d5e0dd}' ...
     '*{box-sizing:border-box}' ...
     'body{margin:0;padding:24px 0;background:#cfd8d6;font-family:"Segoe UI",Calibri,Arial,sans-serif;color:var(--t);font-size:13.5px;line-height:1.5}' ...
     '.pag{position:relative;background:#fff;width:8.5in;min-height:11in;margin:0 auto 26px;padding:0 .7in .9in;box-shadow:0 3px 14px rgba(0,0,0,.18)}' ...
     '.top{display:flex;justify-content:space-between;align-items:center;border-bottom:3px solid var(--v);padding:.45in 0 8px;margin-bottom:18px}' ...
     '.marca{font-weight:700;color:var(--v);letter-spacing:.5px}.sec{color:var(--s);font-size:12px}' ...
     '.pie{position:absolute;left:.7in;right:.7in;bottom:.4in;display:flex;justify-content:space-between;border-top:1px solid var(--l);padding-top:6px;font-size:11px;color:var(--s)}' ...
     'h2{display:flex;align-items:center;gap:10px;color:var(--v);font-size:17px;margin:22px 0 8px}' ...
     'h2 span{display:inline-flex;align-items:center;justify-content:center;width:26px;height:26px;border-radius:50%;background:var(--v);color:#fff;font-size:13px}' ...
     'h3{font-size:14px;color:var(--t);margin:18px 0 6px}p{margin:6px 0}.nota{font-size:12px;color:var(--s)}' ...
     '.portada{padding-top:1.4in}.franja{position:absolute;top:0;left:0;right:0;height:.35in;background:linear-gradient(90deg,var(--v),var(--v2))}' ...
     '.logo{max-height:70px;max-width:220px}.logo-txt{font-size:34px;font-weight:800;color:var(--v);letter-spacing:2px}' ...
     '.tipo{margin:1.1in 0 4px;color:var(--v2);font-weight:600;letter-spacing:1px;text-transform:uppercase;font-size:13px}' ...
     '.portada h1{font-size:34px;line-height:1.15;margin:0;color:var(--v)}.sub{color:var(--s);font-size:15px;margin-top:8px}' ...
     '.datos{margin-top:.6in;border-collapse:collapse;font-size:14px}.datos th{text-align:left;color:var(--s);font-weight:400;padding:4px 24px 4px 0}.datos td{padding:4px 0;font-weight:600}' ...
     '.destacado{display:flex;align-items:center;gap:18px;margin-top:.6in;padding:18px 22px;background:var(--f);border-left:5px solid var(--v2);border-radius:6px}' ...
     '.destacado .num{font-size:38px;font-weight:800;color:var(--v);white-space:nowrap}.destacado small{font-size:18px}.destacado .txt{color:var(--t)}' ...
     '.gen{position:absolute;bottom:.5in;left:.7in;font-size:11px;color:var(--s)}' ...
     '.kpis{display:grid;grid-template-columns:repeat(4,1fr);gap:10px;margin:8px 0 6px}' ...
     '.kpi{background:var(--f);border-radius:8px;padding:12px 12px 10px;border-top:4px solid var(--v2)}' ...
     '.kpi .v{font-size:24px;font-weight:800;color:var(--v);line-height:1.1}.kpi small{font-size:13px;font-weight:600}.kpi .e{font-size:11.5px;color:var(--s);margin-top:4px}' ...
     '.t{width:100%;border-collapse:collapse;margin:6px 0 4px;font-size:12.5px}' ...
     '.t th{background:var(--v);color:#fff;font-weight:600;padding:6px 8px;text-align:right}.t th:first-child{border-top-left-radius:5px}.t th:last-child{border-top-right-radius:5px}' ...
     '.t td{padding:5px 8px;text-align:right;border-bottom:1px solid var(--l)}.t .l{text-align:left}.t tbody tr:nth-child(even){background:#f7faf9}' ...
     '.t tr.dest td{background:#e3f4ea;font-weight:700}' ...
     '.graf{display:block;width:100%;margin:10px 0}.graf.media{width:86%;margin:6px auto 12px}' ...
     '.ficha{display:grid;gap:6px;background:var(--f);border-radius:8px;padding:12px 16px}.ficha div{display:flex;justify-content:space-between;gap:12px}.ficha b{color:var(--s);font-weight:600}.ficha strong{color:var(--v)}' ...
     '.barras{margin:6px 0}.fila{display:grid;grid-template-columns:150px 1fr 85px 60px;align-items:center;gap:10px;padding:5px 0;border-bottom:1px solid var(--l)}' ...
     '.fila .b{height:14px;background:var(--f);border-radius:7px;overflow:hidden}.fila i{display:block;height:100%;background:var(--v2);border-radius:7px}' ...
     '.tension .fila i{background:var(--v)}.fila .x,.fila .p{text-align:right;font-variant-numeric:tabular-nums}.fila .p{color:var(--s)}' ...
     '.compara{display:grid;grid-template-columns:repeat(3,1fr);gap:10px;margin:8px 0}.compara div{background:var(--f);border-radius:8px;padding:10px 14px}' ...
     '.compara small{display:block;color:var(--s)}.compara b{font-size:20px;color:var(--v)}' ...
     'ul,ol{margin:6px 0;padding-left:22px}li{margin:4px 0}.concl li{margin:8px 0}' ...
     '@media print{body{background:#fff;padding:0}.pag{box-shadow:none;margin:0;page-break-after:always;width:auto;min-height:10.9in}}'];
end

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

function s = escHTML(s)
% Evita que caracteres como & < > rompan el formato del reporte HTML.
    s = strrep(s, '&', '&amp;');  s = strrep(s, '<', '&lt;');  s = strrep(s, '>', '&gt;');
end

function s = fz(z)
% Formato de número complejo para el reporte: a + jb
    if imag(z) < 0, sg = '&minus;'; else, sg = '+'; end
    s = sprintf('%.4f %s j%.4f', real(z), sg, abs(imag(z)));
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
