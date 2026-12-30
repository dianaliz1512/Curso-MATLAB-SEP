function simulador_fallas_asimetricas()
%% =========================================================================
%  SIMULADOR INTERACTIVO DE FALLAS ASIMÉTRICAS — COMPONENTES SIMÉTRICAS
%  Curso MATLAB para Sistemas Eléctricos de Potencia | CENACE
%
%  Mismo sistema del ejemplo de cortocircuito en p.u. (12.84 kA):
%    Red 1000 MVA / 23 kV  ->  T1 500 kVA, 5 %, 23/0.48 kV
%    -> 2 motores de 100 HP (X" = 25 %) con 100 m de cable 250 kcmil Cu
%
%  Qué hace:
%    * Arma Zbus1, Zbus2 y Zbus0 con la misma función armarYbus
%    * Fallas 3F, 1F (a-T), 2F (b-c) y 2FT (b-c-T) en cualquier bus
%    * Diagrama unifilar: se hace clic en un bus para fallarlo
%    * Conexión de las redes de secuencia, fasores y comparación de fallas
%    * Lo que ve un relevador 51/51N en el primario o el secundario de T1:
%      forma de onda con componente de CD (según el ángulo de incidencia)
%      y la tabla de estados prefalla/falla para la maleta de pruebas
%    * Los deslizadores actualizan las gráficas mientras se arrastran
%
%  Supuestos (se cambian en la función datosSistema):
%    * Z2 = Z1 en todos los equipos (en el motor, X2 ≈ X")
%    * Red: X0 = X1  |  T1: X0 = X1  |  Cable: Z0 = 3·Z1
%    * Motores sin aterrizar (no aportan secuencia cero)
%    * T1 Δ–Y: el lado de 23 kV adelanta 30° (ANSI)
%    * Carga prefalla: 80 % de T1 con FP 0.9 (solo para relevador y onda)
%    * TP del relevador: 120 V entre fases (69.28 V fase-neutro)
%
%  Uso: escribir  simulador_fallas_asimetricas  en la ventana de comandos.
%  Requiere MATLAB R2021a o superior (interfaz con uifigure).
% =========================================================================

    C = colores();
    fig = uifigure('Name', 'Simulador de fallas asimétricas · CENACE', ...
        'Position', [20 40 1480 840], 'Color', C.fondo);
    try, fig.WindowState = 'maximized'; catch, end

    main = uigridlayout(fig, [2 1], 'RowHeight', {58, '1x'}, 'Padding', [0 0 0 0], ...
        'RowSpacing', 0, 'BackgroundColor', C.fondo);

    %% ------------------------------ Encabezado ----------------------------
    hp = uipanel(main, 'BackgroundColor', C.azul, 'BorderType', 'none');
    hp.Layout.Row = 1;
    hg = uigridlayout(hp, [2 2], 'RowHeight', {'1x', 16}, 'ColumnWidth', {'1x', 400}, ...
        'Padding', [20 5 20 7], 'RowSpacing', 0, 'BackgroundColor', C.azul);
    pos(uilabel(hg, 'Text', 'Simulador de fallas asimétricas', 'FontSize', 21, ...
        'FontWeight', 'bold', 'FontColor', 'w'), 1, 1);
    pos(uilabel(hg, 'Text', 'Componentes simétricas  ·  Zbus1, Zbus2, Zbus0  ·  Relevador 51 / 51N', ...
        'FontSize', 11, 'FontColor', C.azulTexto), 2, 1);
    pos(uilabel(hg, 'Text', 'CENACE', 'FontSize', 24, 'FontWeight', 'bold', 'FontColor', 'w', ...
        'HorizontalAlignment', 'right'), 1, 2);
    pos(uilabel(hg, 'Text', 'Curso MATLAB para Sistemas Eléctricos de Potencia', 'FontSize', 10, ...
        'FontColor', C.azulTexto, 'HorizontalAlignment', 'right'), 2, 2);

    body = uigridlayout(main, [1 2], 'ColumnWidth', {345, '1x'}, 'Padding', [10 10 10 10], ...
        'ColumnSpacing', 10, 'BackgroundColor', C.fondo);
    body.Layout.Row = 2;

    %% -------------------------- Panel de controles ------------------------
    lp = uipanel(body, 'BackgroundColor', 'w', 'BorderType', 'none');
    lp.Layout.Column = 1;
    L = uigridlayout(lp, [21 2], 'ColumnWidth', {'1x', '1x'}, 'Padding', [16 10 16 10], ...
        'RowSpacing', 6, 'ColumnSpacing', 10, 'BackgroundColor', 'w', ...
        'RowHeight', {22, 32, 24, 18, 38, 18, 38, 4, 22, 18, 24, 18, 38, 24, 4, 22, 24, 24, 24, 24, '1x'});
    try, L.Scrollable = 'on'; catch, end

    seccion(L, C, '1 · FALLA', 1);
    U.grupo = uibuttongroup(L, 'BorderType', 'none', 'BackgroundColor', 'w');
    U.grupo.Layout.Row = 2;  U.grupo.Layout.Column = [1 2];
    et = {'3F', '1F', '2F', '2FT'};
    for t = 1:4
        U.bt(t) = uitogglebutton(U.grupo, 'Text', et{t}, 'Tag', num2str(t), 'FontWeight', 'bold', ...
            'FontSize', 13, 'Position', [(t-1)*78 1 72 30]);
    end
    U.grupo.SelectedObject = U.bt(2);
    etiqueta(L, 'Bus fallado', 3);
    U.bus = pos(uidropdown(L, 'Items', {'Bus 23 kV', 'Bus 0.48 kV', 'Terminales M1', 'Terminales M2'}, ...
        'ItemsData', 1:4, 'Value', 2), 3, 2);
    etiqueta(L, 'Resistencia de falla Rf', 4);
    U.rfVal = pos(valor(L, C, '0.000 Ω'), 4, 2);
    U.rf = pos(uislider(L, 'Limits', [0 0.1], 'Value', 0, 'MajorTicks', 0:0.025:0.1, ...
        'MinorTicks', 0:0.005:0.1), 5, [1 2]);
    etiqueta(L, 'Ángulo de incidencia (Va)', 6);
    U.angVal = pos(valor(L, C, '0°'), 6, 2);
    U.ang = pos(uislider(L, 'Limits', [0 180], 'Value', 0, 'MajorTicks', 0:45:180), 7, [1 2]);

    seccion(L, C, '2 · SISTEMA', 9);
    pos(uilabel(L, 'Text', 'Conexión del transformador T1', 'FontColor', C.texto), 10, [1 2]);
    U.con = pos(uidropdown(L, 'Items', {'Δ–Y sólidamente aterrizado', ...
        'Δ–Y aterrizado por resistencia (Rn)', 'Δ–Y sin aterrizar', 'Y–Y ambos lados aterrizados'}, ...
        'ItemsData', 1:4, 'Value', 1), 11, [1 2]);
    etiqueta(L, 'Resistencia de neutro Rn', 12);
    U.rnVal = pos(valor(L, C, '55.4 Ω'), 12, 2);
    U.rn = pos(uislider(L, 'Limits', [0 60], 'Value', 55.4, 'MajorTicks', 0:15:60), 13, [1 2]);
    U.mot = pos(uicheckbox(L, 'Text', 'Motores M1 y M2', 'Value', true, 'FontColor', C.texto), 14, 1);
    U.xr = pos(uidropdown(L, 'Items', {'X/R = ∞ (lámina)', 'X/R = 30', 'X/R = 15', 'X/R = 8'}, ...
        'ItemsData', [Inf 30 15 8], 'Value', Inf), 14, 2);

    seccion(L, C, '3 · RELEVADOR 51 / 51N', 16);
    etiqueta(L, 'Ubicación', 17);
    U.loc = pos(uidropdown(L, 'Items', {'Secundario T1 (0.48 kV)', 'Primario T1 (23 kV)'}, ...
        'ItemsData', 1:2, 'Value', 1), 17, 2);
    etiqueta(L, 'RTC (A prim. / 5 A)', 18);
    U.rtc = pos(uieditfield(L, 'numeric', 'Value', 800, 'Limits', [5 Inf]), 18, 2);
    etiqueta(L, 'Arranque 51 (A sec.)', 19);
    U.pk51 = pos(uieditfield(L, 'numeric', 'Value', 4.5, 'Limits', [0.01 Inf]), 19, 2);
    etiqueta(L, 'Arranque 51N (A sec.)', 20);
    U.pk51n = pos(uieditfield(L, 'numeric', 'Value', 1.0, 'Limits', [0.01 Inf]), 20, 2);

    bg = uigridlayout(L, [3 2], 'RowHeight', {40, 38, '1x'}, 'ColumnWidth', {'1x', '1x'}, ...
        'Padding', [0 4 0 0], 'RowSpacing', 6, 'BackgroundColor', 'w');
    bg.Layout.Row = 21;  bg.Layout.Column = [1 2];
    [U.lamp51,  U.lamp51Txt]  = indicador(bg, C, '51', 1, 1);
    [U.lamp51n, U.lamp51nTxt] = indicador(bg, C, '51N', 1, 2);
    U.bAnim = pos(uibutton(bg, 'Text', '▶  Animar Rf', 'FontWeight', 'bold', 'FontSize', 13, ...
        'BackgroundColor', C.azul2, 'FontColor', 'w'), 2, 1);
    U.bReset = pos(uibutton(bg, 'Text', '↺  Restablecer', 'FontSize', 13, ...
        'BackgroundColor', C.azulClaro, 'FontColor', C.azul), 2, 2);
    U.estado = pos(uilabel(bg, 'Text', 'Tip: haz clic en un bus del diagrama unifilar.', ...
        'FontColor', [0.40 0.45 0.52], 'FontSize', 11, 'WordWrap', 'on', 'VerticalAlignment', 'top'), 3, [1 2]);

    %% --------------------- Tarjetas de resultados (KPI) -------------------
    rg = uigridlayout(body, [2 1], 'RowHeight', {84, '1x'}, 'Padding', [0 0 0 0], ...
        'RowSpacing', 10, 'BackgroundColor', C.fondo);
    rg.Layout.Column = 2;
    kg = uigridlayout(rg, [1 4], 'Padding', [0 0 0 0], 'ColumnSpacing', 10, 'BackgroundColor', C.fondo);
    kg.Layout.Row = 1;
    [U.k1, U.k1c] = tarjeta(kg, C, 1, 'Corriente de falla');
    [U.k2, U.k2c] = tarjeta(kg, C, 2, 'Respecto a la trifásica');
    [U.k3, U.k3c] = tarjeta(kg, C, 3, 'Relevador 51 · fase');
    [U.k4, U.k4c] = tarjeta(kg, C, 4, 'Relevador 51N · 3I0');

    %% -------------------------------- Pestañas ----------------------------
    tg = uitabgroup(rg);
    tg.Layout.Row = 2;

    % Pestaña 1: simulación
    t1 = uitab(tg, 'Title', '   Simulación   ', 'BackgroundColor', 'w');
    g1 = uigridlayout(t1, [3 4], 'RowHeight', {'1.15x', '1x', 70}, ...
        'ColumnWidth', {'0.85x', '1.3x', '1x', '1x'}, 'Padding', [8 8 8 8], ...
        'RowSpacing', 6, 'ColumnSpacing', 6, 'BackgroundColor', 'w');
    U.axUni = pos(uiaxes(g1), [1 2], 1);
    U.axRed = pos(uiaxes(g1), 1, 2);
    U.axI   = pos(uiaxes(g1), 1, 3);
    U.axV   = pos(uiaxes(g1), 1, 4);
    U.axBar = pos(uiaxes(g1), 2, 2);
    U.axOnd = pos(uiaxes(g1), 2, [3 4]);
    U.exp   = pos(uitextarea(g1, 'Editable', 'off', 'FontSize', 12, ...
        'BackgroundColor', C.azulSuave, 'FontColor', C.texto), 3, [1 4]);
    for ax = [U.axUni U.axRed U.axBar]
        try, disableDefaultInteractivity(ax); ax.Toolbar.Visible = 'off'; catch, end
    end

    % Pestaña 2: matrices Zbus y tensiones
    t2 = uitab(tg, 'Title', '   Matrices Zbus y tensiones   ', 'BackgroundColor', 'w');
    g2 = uigridlayout(t2, [4 3], 'RowHeight', {22, '1x', '1x', 38}, 'Padding', [12 12 12 12], ...
        'BackgroundColor', 'w');
    nb = {'Bus 23 kV', 'Bus 0.48 kV', 'Term. M1', 'Term. M2'};
    tit = {'Zbus1 · secuencia positiva (pu)', 'Zbus2 · secuencia negativa (pu)', 'Zbus0 · secuencia cero (pu)'};
    for m = 1:3
        pos(uilabel(g2, 'Text', tit{m}, 'FontWeight', 'bold', 'FontColor', C.azul2), 1, m);
        U.tZ(m) = pos(uitable(g2, 'ColumnName', nb, 'RowName', nb, 'FontSize', 11), 2, m);
    end
    U.tSeq = pos(uitable(g2, 'ColumnName', {'Secuencia', 'Zkk (pu)', '|I| (pu)', 'Ángulo', '|I| (kA)'}, ...
        'RowName', {}, 'FontSize', 11), 3, 1);
    U.tV = pos(uitable(g2, 'ColumnName', {'Bus', '|Va| pu', '|Vb| pu', '|Vc| pu', '|V1| pu', '|V2| pu', '|V0| pu'}, ...
        'RowName', {}, 'FontSize', 11), 3, [2 3]);
    pos(uilabel(g2, 'Text', 'El elemento Zkk de cada matriz es la impedancia de Thévenin vista desde el bus fallado. Las tensiones de 23 kV ya incluyen el desfasamiento de 30° del Δ–Y.', ...
        'FontColor', [0.4 0.45 0.5], 'WordWrap', 'on'), 4, [1 2]);
    U.bCons = pos(uibutton(g2, 'Text', 'Imprimir en la ventana de comandos', ...
        'BackgroundColor', C.azulClaro, 'FontColor', C.azul), 4, 3);

    % Pestaña 3: valores para la maleta de pruebas
    t3 = uitab(tg, 'Title', '   Maleta de pruebas   ', 'BackgroundColor', 'w');
    g3 = uigridlayout(t3, [3 2], 'RowHeight', {22, '1x', 40}, 'ColumnWidth', {'1.35x', '1x'}, ...
        'Padding', [12 12 12 12], 'BackgroundColor', 'w');
    U.malTit = pos(uilabel(g3, 'Text', 'Secuencia de estados para el relevador', 'FontWeight', 'bold', ...
        'FontColor', C.azul2), 1, 1);
    pos(uilabel(g3, 'Text', 'Cómo usar esta tabla', 'FontWeight', 'bold', 'FontColor', C.azul2), 1, 2);
    U.tMal = pos(uitable(g3, 'ColumnName', {'Señal', 'Estado 1: prefalla', 'Ángulo', ...
        'Estado 2: falla', 'Ángulo', 'Unidad'}, 'RowName', {}, 'FontSize', 12), 2, 1);
    U.txtMal = pos(uitextarea(g3, 'Editable', 'off', 'FontSize', 12, 'FontColor', C.texto), 2, 2);
    U.lblCsv = pos(uilabel(g3, 'Text', '', 'FontColor', [0.4 0.45 0.5]), 3, 1);
    U.bCsv = pos(uibutton(g3, 'Text', 'Exportar valores a CSV', 'FontWeight', 'bold', ...
        'BackgroundColor', C.azul2, 'FontColor', 'w', 'FontSize', 13), 3, 2);

    %% ---------------- Gráficas: se crean UNA vez y luego solo se actualizan
    U.C = C;
    U.G = crearGraficas(U, C, fig);

    %% ------------------------------- Callbacks ----------------------------
    completo = @(s, e) actualizar(fig, true);
    ctrls = {U.bus, U.con, U.mot, U.xr, U.rtc, U.pk51, U.pk51n, U.rf, U.rn, U.ang};
    for i = 1:numel(ctrls), ctrls{i}.ValueChangedFcn = completo; end
    U.grupo.SelectionChangedFcn = completo;
    % Mientras se arrastra un deslizador: actualización rápida (solo gráficas)
    U.rf.ValueChangingFcn  = @(s, e) enVivo(fig, 'Rf',  e.Value);
    U.rn.ValueChangingFcn  = @(s, e) enVivo(fig, 'Rn',  e.Value);
    U.ang.ValueChangingFcn = @(s, e) enVivo(fig, 'ang', e.Value);
    U.loc.ValueChangedFcn    = @(s, e) cambiarUbicacion(fig);
    U.bAnim.ButtonPushedFcn  = @(s, e) animarRf(fig);
    U.bReset.ButtonPushedFcn = @(s, e) restablecer(fig);
    U.bCons.ButtonPushedFcn  = @(s, e) imprimirConsola(fig);
    U.bCsv.ButtonPushedFcn   = @(s, e) exportarCSV(fig);

    setappdata(fig, 'U', U);
    setappdata(fig, 'animando', false);
    setappdata(fig, 'claveRed', []);
    setappdata(fig, 'tUlt', tic);
    actualizar(fig, true);
end

%% =========================================================================
%  DATOS DEL SISTEMA (impedancias de secuencia en pu, Sbase = 100 MVA)
% =========================================================================
function D = datosSistema(XR)
    D.Sb  = 100;                         % MVA
    D.f   = 60;                          % Hz
    D.kV  = [23 0.48 0.48 0.48];         % tensión base de cada nodo
    D.Zb  = D.kV.^2 / D.Sb;              % ohm
    D.Ib  = D.Sb ./ (sqrt(3) * D.kV);    % kA
    D.zona = [1 2 2 2];                  % 1 = 23 kV, 2 = 0.48 kV
    D.nombre = {'Bus 23 kV', 'Bus 0.48 kV', 'Terminales M1', 'Terminales M2'};

    D.zr1 = zComplejo(0.1, XR);          % Red: 100/1000
    D.zr0 = D.zr1;                       % Supuesto: X0 = X1 de la red
    D.zt1 = zComplejo(10, XR);           % T1: 0.05·100/0.5
    D.zt0 = D.zt1;                       % Supuesto: X0 = X1 del transformador
    D.zm  = 250i;                        % Motor: 0.25·100/0.1 (X2 ≈ X")
    D.zk1 = 7.6823 + 7.4219i;            % Cable 250 kcmil, 100 m (NOM Tabla 9)
    D.zk0 = 3 * D.zk1;                   % Supuesto: Z0 del cable = 3·Z1

    D.Iload = 0.8 * 0.5 / D.Sb * exp(-1i*acos(0.9));   % carga prefalla [pu]
    D.VTsec = 120 / sqrt(3);                           % TP: V fase-neutro sec.
end

%% =========================================================================
%  REDES DE SECUENCIA Y ZBUS (se arman una vez por actualización)
% =========================================================================
function N = redes(P)
    D = datosSistema(P.XR);
    n = 4;
    % Ramas de cada red: [desde hacia z] (hacia = 0 -> tierra)
    r1 = [1 0 D.zr1; 1 2 D.zt1; 2 3 D.zk1; 2 4 D.zk1];
    if P.motores, r1 = [r1; 3 0 D.zm; 4 0 D.zm]; end
    r2 = r1;                                           % Z2 = Z1
    r0 = [1 0 D.zr0; 2 3 D.zk0; 2 4 D.zk0];            % motores sin aterrizar
    zn = P.Rn / D.Zb(2);                               % Rn en pu (lado 0.48 kV)
    switch P.con
        case 1, r0 = [r0; 2 0 D.zt0];                  % Δ–Yg: T1 es camino a tierra solo en BT
        case 2, r0 = [r0; 2 0 D.zt0 + 3*zn];           % la Rn aparece como 3·Rn
        case 3                                         % Δ–Y sin aterrizar: no hay camino
        case 4, r0 = [r0; 1 2 D.zt0];                  % Yg–Yg: la secuencia cero pasa
    end
    % Pequeña admitancia a tierra (capacitancia) para que la matriz no sea
    % singular cuando un nodo queda flotando
    N.Z1 = inv(armarYbus(r1, n) + 1e-9*eye(n));
    N.Z2 = inv(armarYbus(r2, n) + 1e-9*eye(n));
    N.Z0 = inv(armarYbus(r0, n) + 1e-9*eye(n));
    N.zn = zn;  N.D = D;
end

%% =========================================================================
%  CÁLCULO DE LA FALLA (corazón del programa)
% =========================================================================
function R = calcularFalla(P, N)
    D = N.D;  Z1 = N.Z1;  Z2 = N.Z2;  Z0 = N.Z0;  zn = N.zn;  n = 4;
    k  = P.bus;
    zf = P.Rf / D.Zb(k);
    z1 = Z1(k,k);  z2 = Z2(k,k);  z0 = Z0(k,k);

    % --- Corrientes de secuencia en el punto de falla [I0; I1; I2] (Vf = 1 pu)
    switch P.tipo
        case 1      % 3F: solo red positiva
            I1 = 1/(z1 + zf);               I012 = [0; I1; 0];        zl = z1 + zf;
        case 2      % 1F: las tres redes en serie
            I0 = 1/(z1 + z2 + z0 + 3*zf);   I012 = [I0; I0; I0];      zl = z1 + z2 + z0 + 3*zf;
        case 3      % 2F: positiva y negativa en paralelo opuesto
            I1 = 1/(z1 + z2 + zf);          I012 = [0; I1; -I1];      zl = z1 + z2 + zf;
        case 4      % 2FT: negativa ∥ cero, en serie con la positiva
            zz = z0 + 3*zf;
            I1 = 1/(z1 + z2*zz/(z2 + zz));
            I012 = [-I1*z2/(z2 + zz); I1; -I1*zz/(z2 + zz)];          zl = z1 + z2*zz/(z2 + zz);
    end
    A = matrizA();
    Iabc = A * I012;                                   % pu

    % --- Tensiones de secuencia en todos los nodos (sin desfasamiento)
    V1 = 1 - Z1(:,k)*I012(2);
    V2 =   - Z2(:,k)*I012(3);
    V0 =   - Z0(:,k)*I012(1);

    % --- Corriente por T1 (de 23 kV hacia 0.48 kV), por secuencia
    It = [0; (V1(1)-V1(2))/D.zt1; (V2(1)-V2(2))/D.zt1];
    switch P.con
        case 1, It0bt = -V0(2)/D.zt0;          It0at = 0;
        case 2, It0bt = -V0(2)/(D.zt0 + 3*zn); It0at = 0;
        case 3, It0bt = 0;                      It0at = 0;
        case 4, It0bt = (V0(1)-V0(2))/D.zt0;    It0at = It0bt;
    end
    Itot = It + [0; D.Iload; 0];                       % falla + carga prefalla
    Ipre = [0; D.Iload; 0];

    % --- Desfasamiento de 30° del Δ–Y respecto a la zona de la falla
    dY  = P.con <= 3;
    sh  = @(zona) dY * 30 * ((zona ~= D.zona(k)) * (2*(D.zona(k) == 2) - 1));
    rot = @(s, ang) s .* [1; exp(1i*deg2rad(ang)); exp(-1i*deg2rad(ang))];

    Vabc = zeros(3, n);  Vseq = zeros(n, 3);
    for b = 1:n
        s = rot([V0(b); V1(b); V2(b)], sh(D.zona(b)));
        Vseq(b,:) = s.';
        Vabc(:,b) = A * s;
    end

    % --- Lo que mide el relevador
    if P.loc == 1, zr = 2; I0r = It0bt; else, zr = 1; I0r = It0at; end
    Iseq  = rot([I0r; Itot(2:3)], sh(zr));
    Ipseq = rot(Ipre, sh(zr));
    kA2s  = D.Ib(zr) * 1000 / (P.RTC / 5);             % pu -> A secundarios
    R.relI    = (A * Iseq)  * kA2s;
    R.relPre  = (A * Ipseq) * kA2s;
    R.rel3I0  = 3 * Iseq(1) * kA2s;
    R.relV    = Vabc(:, zr) * D.VTsec;                 % bus del relevador (1 o 2)
    R.relVpre = A * rot([0; 1; 0], sh(zr)) * D.VTsec;
    R.relZona = zr;

    R.D = D;  R.P = P;  R.k = k;
    R.Z1 = Z1;  R.Z2 = Z2;  R.Z0 = Z0;  R.z = [z0 z1 z2];
    R.I012 = I012;  R.Iabc = Iabc;  R.IkA = Iabc * D.Ib(k);
    R.If   = max(abs(R.IkA));
    R.Vabc = Vabc;  R.Vseq = Vseq;
    R.XR   = imag(zl) / max(real(zl), 1e-9);
end

function A = matrizA()
    a = exp(1i*2*pi/3);
    A = [1 1 1; 1 a^2 a; 1 a a^2];
end

function Y = armarYbus(ramas, n)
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

function z = zComplejo(Zmag, XR)
% Impedancia compleja a partir de su magnitud y relación X/R (Inf = reactancia pura)
    if isinf(XR), z = 1i*Zmag; else, th = atan(XR); z = Zmag*(cos(th) + 1i*sin(th)); end
end

%% =========================================================================
%  INTERFAZ: lectura de controles y actualización
% =========================================================================
function P = leerParametros(U)
    P.tipo    = str2double(U.grupo.SelectedObject.Tag);
    P.bus     = U.bus.Value;
    P.Rf      = U.rf.Value;
    P.ang     = U.ang.Value;
    P.con     = U.con.Value;
    P.Rn      = U.rn.Value;
    P.motores = logical(U.mot.Value);
    P.XR      = U.xr.Value;
    P.loc     = U.loc.Value;
    P.RTC     = U.rtc.Value;
    P.pk51    = U.pk51.Value;
    P.pk51n   = U.pk51n.Value;
end

function enVivo(fig, campo, v)
% Se llama muchas veces mientras se arrastra un deslizador: limita a ~25 cuadros/s
    if toc(getappdata(fig, 'tUlt')) < 0.04, return; end
    setappdata(fig, 'tUlt', tic);
    actualizar(fig, false, campo, v);
end

function actualizar(fig, completo, campo, v)
    if ~isvalid(fig), return; end
    U = getappdata(fig, 'U');
    P = leerParametros(U);
    if nargin > 2, P.(campo) = v; end

    N = redes(P);                                      % Zbus una sola vez
    R = calcularFalla(P, N);
    R.comp = zeros(1, 4);
    for t = 1:4
        Pt = P;  Pt.tipo = t;  Rt = calcularFalla(Pt, N);  R.comp(t) = Rt.If;
    end
    setappdata(fig, 'R', R);

    U.rfVal.Text  = sprintf('%.3f Ω', P.Rf);
    U.rnVal.Text  = sprintf('%.1f Ω', P.Rn);
    U.angVal.Text = sprintf('%.0f°', P.ang);
    if P.con == 2, U.rn.Enable = 'on'; else, U.rn.Enable = 'off'; end

    % El diagrama de redes solo se vuelve a dibujar si cambia la conexión
    clave = [P.tipo P.con];
    if ~isequal(clave, getappdata(fig, 'claveRed'))
        U.G.red = dibujarRedes(U.axRed, U.C, R);
        setappdata(fig, 'claveRed', clave);
        setappdata(fig, 'U', U);
    end
    textosRedes(U.G.red, R);
    actualizarUnifilar(U.G.uni, U.C, R);
    actualizarFasores(U.G, R);
    actualizarBarras(U.G, U.C, R);
    actualizarOnda(U.G, R);
    actualizarTarjetas(U, R);

    if completo                                        % lo pesado, solo al soltar
        actualizarTablas(U, R);
        U.exp.Value = explicacion(R);
    end
    drawnow limitrate;
end

function seleccionarBus(fig, k)
    U = getappdata(fig, 'U');
    U.bus.Value = k;
    nb = {'el bus de 23 kV', 'el bus de 0.48 kV', 'las terminales de M1', 'las terminales de M2'};
    U.estado.Text = ['Falla en ' nb{k} '.'];
    actualizar(fig, true);
end

function cambiarUbicacion(fig)
    U = getappdata(fig, 'U');
    if U.loc.Value == 1
        U.rtc.Value = 800;  U.pk51.Value = 4.5;  U.pk51n.Value = 1.0;
    else
        U.rtc.Value = 50;   U.pk51.Value = 1.6;  U.pk51n.Value = 0.5;
    end
    actualizar(fig, true);
end

function animarRf(fig)
    U = getappdata(fig, 'U');
    if getappdata(fig, 'animando')                     % segundo clic = detener
        setappdata(fig, 'animando', false);
        return
    end
    setappdata(fig, 'animando', true);
    U.bAnim.Text = '■  Detener';
    U.bAnim.BackgroundColor = U.C.rojo;
    U.estado.Text = 'Animando la resistencia de falla de 0 a 0.1 Ω...';
    for v = linspace(0, U.rf.Limits(2), 41)
        if ~isvalid(fig) || ~getappdata(fig, 'animando'), break; end
        U.rf.Value = v;
        actualizar(fig, false);
        pause(0.03);
    end
    if isvalid(fig)
        setappdata(fig, 'animando', false);
        U.bAnim.Text = '▶  Animar Rf';
        U.bAnim.BackgroundColor = U.C.azul2;
        U.estado.Text = 'Animación terminada. Mueve el deslizador de Rf para regresar.';
        actualizar(fig, true);
    end
end

function restablecer(fig)
    U = getappdata(fig, 'U');
    setappdata(fig, 'animando', false);
    U.grupo.SelectedObject = U.bt(2);
    U.bus.Value = 2;   U.rf.Value = 0;     U.ang.Value = 0;
    U.con.Value = 1;   U.rn.Value = 55.4;  U.mot.Value = true;  U.xr.Value = Inf;
    U.loc.Value = 1;   U.rtc.Value = 800;  U.pk51.Value = 4.5;  U.pk51n.Value = 1.0;
    U.estado.Text = 'Valores del ejemplo restablecidos.';
    actualizar(fig, true);
end

%% =========================================================================
%  CREACIÓN DE GRÁFICAS (una sola vez)
% =========================================================================
function G = crearGraficas(U, C, fig)
    % ---------------- Diagrama unifilar (clic en un bus para fallarlo)
    ax = U.axUni;
    set(ax, 'XLim', [0 10], 'YLim', [0 12.2]);  axis(ax, 'off');
    title(ax, 'Clic en un bus para fallarlo', 'FontSize', 11, 'Color', C.azul2);
    K = [0.20 0.24 0.30];
    circulo(ax, 5, 11.35, 0.45, K, [0.88 0.93 0.99]);
    text(5, 11.35, '~', 'Parent', ax, 'FontSize', 14, 'HorizontalAlignment', 'center', 'FontWeight', 'bold');
    text(5.65, 11.35, 'Red 1000 MVA', 'Parent', ax, 'FontSize', 9, 'Color', K);
    line([5 5], [10.9 10], 'Parent', ax, 'Color', K, 'LineWidth', 1.5);
    line([5 5], [10 8.9], 'Parent', ax, 'Color', K, 'LineWidth', 1.5);
    circulo(ax, 5, 8.45, 0.45, K, 'none');
    circulo(ax, 5, 7.80, 0.45, K, 'none');
    G.uni.t1 = text(5.75, 8.15, {'T1 500 kVA', 'Δ–Yg'}, 'Parent', ax, 'FontSize', 9, 'Color', K);
    line([5 5], [7.35 6.4], 'Parent', ax, 'Color', K, 'LineWidth', 1.5);
    for x = [3 7]
        line([x x], [6.4 4.0], 'Parent', ax, 'Color', K, 'LineWidth', 1.5);
        text(x + 0.2, 5.2, '100 m', 'Parent', ax, 'FontSize', 8, 'Color', [0.45 0.5 0.55]);
    end
    G.uni.mot = gobjects(1, 4);  G.uni.motl = gobjects(1, 2);
    for m = 1:2
        x = 3 + 4*(m-1);
        G.uni.motl(m) = line([x x], [4.0 3.0], 'Parent', ax, 'Color', K, 'LineWidth', 1.5);
        G.uni.mot(m) = circulo(ax, x, 2.5, 0.5, K, [0.88 0.93 0.99]);
        G.uni.mot(m+2) = text(x, 2.5, 'M', 'Parent', ax, 'FontSize', 11, 'FontWeight', 'bold', ...
            'HorizontalAlignment', 'center', 'Color', K);
        text(x, 1.55, sprintf('M%d 100 HP', m), 'Parent', ax, 'FontSize', 8.5, ...
            'HorizontalAlignment', 'center', 'Color', K);
        set([G.uni.mot(m) G.uni.mot(m+2)], 'ButtonDownFcn', @(s, e) seleccionarBus(fig, 2 + m));
    end
    bx = {[2.6 7.4], [1.4 8.6], [2.2 3.8], [6.2 7.8]};
    by = [10 6.4 4.0 4.0];
    G.uni.bx = [5 5 3 7];  G.uni.by = by;
    nomb = {'23 kV', '0.48 kV', '', ''};
    G.uni.bus = gobjects(1, 4);
    for b = 1:4
        G.uni.bus(b) = line(bx{b}, [by(b) by(b)], 'Parent', ax, 'Color', C.azul2, 'LineWidth', 7, ...
            'ButtonDownFcn', @(s, e) seleccionarBus(fig, b));
        if ~isempty(nomb{b})
            text(bx{b}(2) + 0.1, by(b) + 0.45, nomb{b}, 'Parent', ax, 'FontSize', 9, ...
                'FontWeight', 'bold', 'Color', C.azul, 'HorizontalAlignment', 'right');
        end
    end
    G.uni.rel  = line(5, 6.95, 'Parent', ax, 'Marker', 's', 'MarkerSize', 9, 'LineStyle', 'none', ...
        'MarkerFaceColor', [1 0.75 0.1], 'MarkerEdgeColor', K);
    G.uni.relT = text(4.6, 6.95, '51/51N', 'Parent', ax, 'FontSize', 8.5, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'right', 'Color', K);
    G.uni.falla  = line(5, 6.4, 'Parent', ax, 'Marker', 'p', 'MarkerSize', 22, 'LineStyle', 'none', ...
        'MarkerFaceColor', C.rojo, 'MarkerEdgeColor', [0.5 0 0], 'HitTest', 'off');
    G.uni.fallaT = text(5, 5.75, 'FALLA', 'Parent', ax, 'FontSize', 9, 'FontWeight', 'bold', ...
        'Color', C.rojo, 'HorizontalAlignment', 'center', 'HitTest', 'off');

    % ---------------- Fasores de corriente
    ax = U.axI;  ejesFasor(ax);
    cs = [0.35 0.40 0.48];
    G.fI = [nuevoFasor(ax, cs, 1, '--'), nuevoFasor(ax, cs, 1, '--'), nuevoFasor(ax, cs, 1, '--'), ...
            nuevoFasor(ax, C.fase(1,:), 2.4, '-'), nuevoFasor(ax, C.fase(2,:), 2.4, '-'), ...
            nuevoFasor(ax, C.fase(3,:), 2.4, '-')];
    G.tI = title(ax, '', 'FontSize', 11, 'Color', C.azul2);
    legend(ax, [G.fI(4).l G.fI(5).l G.fI(6).l G.fI(1).l], {'I_a', 'I_b', 'I_c', 'secuencias'}, ...
        'Location', 'southoutside', 'Orientation', 'horizontal', 'FontSize', 9, 'AutoUpdate', 'off');

    % ---------------- Fasores de tensión
    ax = U.axV;  ejesFasor(ax);
    th = linspace(0, 2*pi, 120);
    line(cos(th), sin(th), 'Parent', ax, 'LineStyle', ':', 'Color', [0.7 0.75 0.8]);
    Vpre = matrizA() * [0; 1; 0];
    for f = 1:3
        hf = nuevoFasor(ax, [0.80 0.84 0.88], 1, ':');
        setFasor(hf, Vpre(f), 1.3, '', 0);
    end
    G.fV = [nuevoFasor(ax, C.fase(1,:), 2.4, '-'), nuevoFasor(ax, C.fase(2,:), 2.4, '-'), ...
            nuevoFasor(ax, C.fase(3,:), 2.4, '-')];
    title(ax, 'Tensiones en el bus fallado (pu)', 'FontSize', 11, 'Color', C.azul2);
    legend(ax, [G.fV.l], {'V_a', 'V_b', 'V_c'}, 'Location', 'southoutside', ...
        'Orientation', 'horizontal', 'FontSize', 9, 'AutoUpdate', 'off');

    % ---------------- Barras de comparación
    ax = U.axBar;
    G.bar = gobjects(1, 4);  G.barT = gobjects(1, 4);
    for t = 1:4
        G.bar(t) = patch('XData', t + [-0.3 0.3 0.3 -0.3], 'YData', [0 0 1 1], 'FaceColor', C.barra, ...
            'EdgeColor', 'none', 'Parent', ax);
        G.barT(t) = text(t, 1, '', 'Parent', ax, 'HorizontalAlignment', 'center', ...
            'VerticalAlignment', 'bottom', 'FontSize', 9, 'Color', C.texto);
    end
    set(ax, 'XTick', 1:4, 'XTickLabel', {'3F', '1F', '2F', '2FT'}, 'FontSize', 9, 'XLim', [0.4 4.6]);
    ylabel(ax, 'kA');  grid(ax, 'on');  box(ax, 'on');
    title(ax, 'Corriente por tipo de falla (% de la 3F)', 'FontSize', 11, 'Color', C.azul2);

    % ---------------- Forma de onda en el relevador
    ax = U.axOnd;
    G.t = linspace(0, 6/60, 900);
    G.pre = patch('XData', [0 1 1 0], 'YData', [-1 -1 1 1], 'FaceColor', C.azulSuave, ...
        'EdgeColor', 'none', 'Parent', ax);
    for x = 1:3
        G.on(x) = line(G.t*1000, 0*G.t, 'Parent', ax, 'Color', C.fase(x,:), 'LineWidth', 1.4);
    end
    G.on(4) = line(G.t*1000, 0*G.t, 'Parent', ax, 'Color', [0.1 0.1 0.15], 'LineStyle', '--', 'LineWidth', 1.1);
    G.pk(1) = line([0 100], [1 1], 'Parent', ax, 'Color', [0.5 0.55 0.6], 'LineStyle', ':', 'LineWidth', 1.2);
    G.pk(2) = line([0 100], [-1 -1], 'Parent', ax, 'Color', [0.5 0.55 0.6], 'LineStyle', ':', 'LineWidth', 1.2);
    G.ini  = line([0 0], [-1 1], 'Parent', ax, 'Color', C.rojo, 'LineWidth', 1.3);
    G.preT = text(0, 0, 'prefalla', 'Parent', ax, 'FontSize', 9, 'Color', [0.4 0.45 0.5], ...
        'HorizontalAlignment', 'center');
    G.falT = text(0, 0, 'falla →', 'Parent', ax, 'FontSize', 9, 'Color', C.rojo);
    set(ax, 'XLim', [0 100], 'FontSize', 9);
    grid(ax, 'on');  box(ax, 'on');
    xlabel(ax, 'Tiempo (ms)');  ylabel(ax, 'A secundarios');
    legend(ax, [G.on G.pk(1)], {'i_a', 'i_b', 'i_c', '3i_0', '±\surd2·arranque 51'}, ...
        'Location', 'eastoutside', 'FontSize', 9, 'AutoUpdate', 'off');
    G.tO = title(ax, '', 'FontSize', 11, 'Color', C.azul2);

    G.red = struct();
end

function h = circulo(ax, x, y, r, ce, cf)
    th = linspace(0, 2*pi, 40);
    h = patch('XData', x + r*cos(th), 'YData', y + r*sin(th), 'FaceColor', cf, ...
        'EdgeColor', ce, 'LineWidth', 1.5, 'Parent', ax);
end

function ejesFasor(ax)
    set(ax, 'DataAspectRatio', [1 1 1], 'XLim', [-1 1], 'YLim', [-1 1], 'FontSize', 9);
    grid(ax, 'on');  box(ax, 'on');
    line([-1e4 1e4], [0 0], 'Parent', ax, 'Color', [0.82 0.85 0.88]);
    line([0 0], [-1e4 1e4], 'Parent', ax, 'Color', [0.82 0.85 0.88]);
end

function hf = nuevoFasor(ax, col, lw, ls)
    hf.l = line([0 0], [0 0], 'Parent', ax, 'Color', col, 'LineWidth', lw, 'LineStyle', ls);
    hf.p = patch('XData', [0 0 0], 'YData', [0 0 0], 'FaceColor', col, 'EdgeColor', col, 'Parent', ax);
    hf.t = text(0, 0, '', 'Parent', ax, 'Color', col, 'FontSize', 9, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center');
end

function setFasor(hf, z, lim, lbl, dy)
    set(hf.l, 'XData', [0 real(z)], 'YData', [0 imag(z)]);
    if abs(z) > lim*0.02
        u = z/abs(z);  hl = lim*0.07;  b = z - hl*u;
        pts = [z, b + 0.45*hl*1i*u, b - 0.45*hl*1i*u];
        set(hf.p, 'XData', real(pts), 'YData', imag(pts), 'Visible', 'on');
        set(hf.t, 'Position', [real(z*1.14), imag(z*1.14) + dy*0.09*lim, 0], 'String', lbl);
    else
        set(hf.p, 'Visible', 'off');
        set(hf.t, 'String', '');
    end
end

%% =========================================================================
%  ACTUALIZACIÓN RÁPIDA DE GRÁFICAS (solo cambia datos, no redibuja)
% =========================================================================
function actualizarUnifilar(H, C, R)
    P = R.P;
    for b = 1:4
        if b == R.k, set(H.bus(b), 'Color', C.rojo); else, set(H.bus(b), 'Color', C.azul2); end
    end
    set(H.falla,  'XData', H.bx(R.k), 'YData', H.by(R.k));
    set(H.fallaT, 'Position', [H.bx(R.k), H.by(R.k) - 0.65, 0]);
    cn = {'Δ–Yg', 'Δ–Y (Rn)', 'Δ–Y sin tierra', 'Yg–Yg'};
    set(H.t1, 'String', {'T1 500 kVA', cn{P.con}});
    if P.motores, cm = [0.88 0.93 0.99]; ct = [0.20 0.24 0.30]; else, cm = [0.96 0.96 0.96]; ct = [0.75 0.75 0.75]; end
    set(H.mot(1:2), 'FaceColor', cm, 'EdgeColor', ct);
    set(H.mot(3:4), 'Color', ct);
    set(H.motl, 'Color', ct);
    if P.loc == 1, yr = 6.95; else, yr = 9.45; end
    set(H.rel,  'YData', yr);
    set(H.relT, 'Position', [4.6, yr, 0]);
end

function actualizarFasores(G, R)
    I = R.IkA;  Is = R.I012 * R.D.Ib(R.k);
    lim = max([abs(I); abs(Is); 1e-3]) * 1.3;
    set(get(G.fI(1).l, 'Parent'), 'XLim', [-lim lim], 'YLim', [-lim lim]);
    setFasor(G.fI(1), Is(2), lim, '', 0);
    setFasor(G.fI(2), Is(3), lim, '', 0);
    setFasor(G.fI(3), Is(1), lim, '', 0);
    nom = {'I_a', 'I_b', 'I_c'};  dy = [0 -1 1];
    for f = 1:3, setFasor(G.fI(3+f), I(f), lim, nom{f}, dy(f)); end
    set(G.tI, 'String', sprintf('Corrientes en la falla (kA) · %s', R.D.nombre{R.k}));

    V = R.Vabc(:, R.k);
    lim = max([abs(V); 1]) * 1.3;
    set(get(G.fV(1).l, 'Parent'), 'XLim', [-lim lim], 'YLim', [-lim lim]);
    nom = {'V_a', 'V_b', 'V_c'};
    for f = 1:3, setFasor(G.fV(f), V(f), lim, sprintf('%s=%.2f', nom{f}, abs(V(f))), dy(f)); end
end

function actualizarBarras(G, C, R)
    c = R.comp;  ref = max(c(1), 1e-9);
    for t = 1:4
        if t == R.P.tipo, col = C.azul2; else, col = C.barra; end
        set(G.bar(t), 'YData', [0 0 c(t) c(t)], 'FaceColor', col);
        set(G.barT(t), 'Position', [t, c(t), 0], ...
            'String', {sprintf('%.2f kA', c(t)), sprintf('%.1f %%', 100*c(t)/ref)});
    end
    set(get(G.bar(1), 'Parent'), 'YLim', [0 max(c)*1.35 + eps]);
end

function actualizarOnda(G, R)
    f = R.D.f;  w = 2*pi*f;  t = G.t;
    t0 = (4*pi + deg2rad(R.P.ang)) / w;                % 2 ciclos de prefalla + ángulo
    tau = R.XR / w;
    I = R.relI;  Ip = R.relPre;
    on = zeros(4, numel(t));
    for x = 1:3
        pre  = sqrt(2)*abs(Ip(x))*cos(w*t + angle(Ip(x)));
        post = sqrt(2)*abs(I(x))*cos(w*t + angle(I(x)));
        salto = sqrt(2)*abs(I(x))*cos(w*t0 + angle(I(x))) - sqrt(2)*abs(Ip(x))*cos(w*t0 + angle(Ip(x)));
        post = post - salto*exp(-(t - t0)/tau);
        on(x,:) = pre .* (t < t0) + post .* (t >= t0);
    end
    on(4,:) = sum(on(1:3,:), 1);
    for x = 1:4, set(G.on(x), 'YData', on(x,:)); end
    pk = sqrt(2)*R.P.pk51;
    yl = max([max(abs(on(:))), pk, 1e-3]) * 1.15;
    set(G.pk(1), 'YData', [pk pk]);  set(G.pk(2), 'YData', -[pk pk]);
    set(G.pre, 'XData', [0 t0 t0 0]*1000, 'YData', [-yl -yl yl yl]);
    set(G.ini, 'XData', [t0 t0]*1000, 'YData', [-yl yl]);
    set(G.preT, 'Position', [t0*500, yl*0.85, 0]);
    set(G.falT, 'Position', [t0*1000 + 2, yl*0.85, 0]);
    set(get(G.on(1), 'Parent'), 'YLim', [-yl yl]);
    if R.relZona == 2, lugar = 'secundario de T1 (0.48 kV)'; else, lugar = 'primario de T1 (23 kV)'; end
    set(G.tO, 'String', sprintf('Lo que ve el relevador en el %s · RTC %g/5', lugar, R.P.RTC));
end

%% =========================================================================
%  DIAGRAMA DE REDES DE SECUENCIA (se redibuja solo si cambia la conexión)
% =========================================================================
function H = dibujarRedes(ax, C, R)
    cla(ax);
    set(ax, 'XLim', [0 10], 'YLim', [0 10.6]);  axis(ax, 'off');
    t = R.P.tipo;
    nom  = {'Red positiva (1)', 'Red negativa (2)', 'Red cero (0)'};
    usa  = [true, t ~= 1, t == 2 || t == 4];
    yt = [9.6 6.4 3.2];  x0 = 0.15;  x1 = 4.9;
    yF = yt - 0.55;  yN = yt - 2.05;
    H.z = gobjects(1, 3);  H.i = gobjects(1, 3);  H.usa = usa;
    for m = 1:3
        if usa(m), ce = C.azul2; cf = C.azulSuave; ct = C.texto; else, ce = C.gris; cf = [0.97 0.97 0.97]; ct = C.gris; end
        caja(ax, x0, yt(m)-2.6, x1-x0, 2.6, ce, cf);
        text(x0+0.2, yt(m)-0.45, nom{m}, 'Parent', ax, 'FontWeight', 'bold', 'Color', ce, 'FontSize', 9.5);
        H.z(m) = text(x0+0.2, yt(m)-1.05, '', 'Parent', ax, 'Color', ct, 'FontSize', 8.5);
        if m == 1, extra = 'con fuente V_f = 1 pu';
        elseif m == 2, extra = 'sin fuentes';
        else, extra = notaCero(R.P);
        end
        text(x0+0.2, yt(m)-1.62, extra, 'Parent', ax, 'Color', ct, 'FontSize', 8);
        H.i(m) = text(x0+0.2, yt(m)-2.22, '', 'Parent', ax, 'FontSize', 9, 'FontWeight', 'bold', 'Color', C.rojo);
        line(x1, yF(m), 'Parent', ax, 'Marker', 'o', 'MarkerFaceColor', ce, 'MarkerEdgeColor', ce, 'MarkerSize', 5);
        line(x1, yN(m), 'Parent', ax, 'Marker', 'o', 'MarkerFaceColor', ce, 'MarkerEdgeColor', ce, 'MarkerSize', 5);
        text(x1-0.15, yF(m), sprintf('F%d', mod(m,3)), 'Parent', ax, 'HorizontalAlignment', 'right', 'FontSize', 8, 'Color', ce);
        text(x1-0.15, yN(m), sprintf('N%d', mod(m,3)), 'Parent', ax, 'HorizontalAlignment', 'right', 'FontSize', 8, 'Color', ce);
    end
    K = [0.10 0.12 0.18];
    L = @(x, y) line(x, y, 'Parent', ax, 'Color', K, 'LineWidth', 1.5);
    nodo = @(x, y) line(x, y, 'Parent', ax, 'Marker', 'o', 'MarkerFaceColor', K, 'MarkerEdgeColor', K, 'MarkerSize', 4);
    switch t
        case 1
            L([x1 6.2 6.2], [yF(1) yF(1) yN(1)]);  L([6.2 x1], [yN(1) yN(1)]);
            resistencia(ax, 6.2, mean([yF(1) yN(1)]), 'Z_f');
            tt = 'Trifásica: solo la red positiva';
        case 2
            L([x1 5.7 5.7 x1], [yN(1) yN(1) yF(2) yF(2)]);
            L([x1 5.7 5.7 x1], [yN(2) yN(2) yF(3) yF(3)]);
            L([x1 7.4 7.4 x1], [yN(3) yN(3) yF(1) yF(1)]);
            resistencia(ax, 7.4, 4.6, '3Z_f');
            tt = 'Monofásica: las tres redes en serie';
        case 3
            L([x1 6.6 6.6 x1], [yF(1) yF(1) yF(2) yF(2)]);
            L([x1 5.7 5.7 x1], [yN(1) yN(1) yN(2) yN(2)]);
            resistencia(ax, 6.6, mean([yF(1) yF(2)]), 'Z_f');
            nodo(5.7, yN(1));  nodo(5.7, yN(2));
            tt = 'Bifásica: positiva y negativa en paralelo';
        case 4
            L([x1 5.7 5.7], [yF(1) yF(1) yF(3)]);  L([x1 5.7], [yF(2) yF(2)]);
            L([x1 5.7], [yF(3) yF(3)]);
            L([x1 7.4 7.4], [yN(1) yN(1) yN(3)]);  L([x1 7.4], [yN(2) yN(2)]);  L([x1 7.4], [yN(3) yN(3)]);
            resistencia(ax, 5.7, mean([yN(2) yF(3)]), '3Z_f');
            nodo(5.7, yF(1)); nodo(5.7, yF(2)); nodo(7.4, yN(1)); nodo(7.4, yN(2)); nodo(7.4, yN(3));
            tt = 'Bifásica a tierra: negativa ∥ cero';
    end
    title(ax, tt, 'FontSize', 11, 'Color', C.azul2);
end

function textosRedes(H, R)
    if ~isfield(H, 'z'), return; end
    zs = R.z([2 3 1]);  Is = R.I012([2 3 1]);
    for m = 1:3
        set(H.z(m), 'String', ['Z_{kk} = ' fzc(zs(m))]);
        if H.usa(m), set(H.i(m), 'String', sprintf('I_%d = %.4f pu', mod(m,3), abs(Is(m))));
        else, set(H.i(m), 'String', ''); end
    end
end

function caja(ax, x, y, w, h, ce, cf)
% Rectángulo con esquinas redondeadas (con patch, funciona en uiaxes)
    r = 0.25;  th = linspace(0, pi/2, 8);
    cx = [x+w-r, x+r, x+r, x+w-r];  cy = [y+h-r, y+h-r, y+r, y+r];
    X = [cx(1)+r*cos(th), cx(2)+r*cos(th+pi/2), cx(3)+r*cos(th+pi), cx(4)+r*cos(th+3*pi/2)];
    Y = [cy(1)+r*sin(th), cy(2)+r*sin(th+pi/2), cy(3)+r*sin(th+pi), cy(4)+r*sin(th+3*pi/2)];
    patch('XData', X, 'YData', Y, 'FaceColor', cf, 'EdgeColor', ce, 'LineWidth', 1.6, 'Parent', ax);
end

function s = notaCero(P)
    switch P.con
        case 1, s = 'Δ–Yg: Z0 de T1 solo hacia 0.48 kV';
        case 2, s = 'Rn aparece como 3·Rn';
        case 3, s = 'sin neutro: Z0 \approx \infty';
        case 4, s = 'Yg–Yg: I0 pasa a 23 kV';
    end
end

function resistencia(ax, x, y, lbl)
    patch('XData', x + [-0.22 0.22 0.22 -0.22], 'YData', y + [-0.55 -0.55 0.55 0.55], ...
        'FaceColor', 'w', 'EdgeColor', 'k', 'LineWidth', 1.3, 'Parent', ax);
    text(x+0.35, y, lbl, 'Parent', ax, 'FontSize', 9);
end

%% =========================================================================
%  RESULTADOS: tarjetas, tablas y explicación
% =========================================================================
function actualizarTarjetas(U, R)
    P = R.P;  C = U.C;
    a51  = max(abs(R.relI)) >= P.pk51;
    a51n = abs(R.rel3I0) >= P.pk51n;
    et = {'3F', '1F (a-T)', '2F (b-c)', '2FT (b-c-T)'};

    if R.If >= 1, U.k1.Text = sprintf('%.2f kA', R.If); else, U.k1.Text = sprintf('%.1f A', R.If*1000); end
    U.k1c.Text = sprintf('Falla %s en %s', et{P.tipo}, R.D.nombre{R.k});
    U.k2.Text  = sprintf('%.1f %%', 100*R.If/max(R.comp(1), 1e-9));
    U.k2c.Text = sprintf('de la trifásica (%.2f kA)', R.comp(1));
    U.k3.Text  = sprintf('%.2f A', max(abs(R.relI)));
    U.k3c.Text = sprintf('sec. · arranque %.2f A · %s', P.pk51, ternario(a51, 'ARRANCA', 'no arranca'));
    U.k4.Text  = sprintf('%.2f A', abs(R.rel3I0));
    U.k4c.Text = sprintf('sec. · arranque %.2f A · %s', P.pk51n, ternario(a51n, 'ARRANCA', 'no arranca'));
    U.k3.FontColor = ternario(a51,  C.rojo, C.azul2);
    U.k4.FontColor = ternario(a51n, C.rojo, C.azul2);

    U.lamp51.Color  = ternario(a51,  C.rojo, C.verdeLamp);
    U.lamp51n.Color = ternario(a51n, C.rojo, C.verdeLamp);
    U.lamp51Txt.Text  = sprintf('51 · %s', ternario(a51,  'ARRANCA', 'no arranca'));
    U.lamp51nTxt.Text = sprintf('51N · %s', ternario(a51n, 'ARRANCA', 'no arranca'));
end

function actualizarTablas(U, R)
    D = R.D;
    Zs = {R.Z1, R.Z2, R.Z0};
    for m = 1:3
        T = cell(4);
        for i = 1:4
            for j = 1:4, T{i,j} = fzs(Zs{m}(i,j)); end
        end
        U.tZ(m).Data = T;
    end
    sq = {'Positiva (1)', 'Negativa (2)', 'Cero (0)'};  id = [2 3 1];
    T = cell(3, 5);
    for m = 1:3
        I = R.I012(id(m));
        T(m,:) = {sq{m}, fzs(R.z(id(m))), sprintf('%.5f', abs(I)), sprintf('%.1f°', angulo(I)), ...
                  sprintf('%.3f', abs(I)*D.Ib(R.k))};
    end
    U.tSeq.Data = T;
    T = cell(4, 7);
    for b = 1:4
        T(b,:) = [D.nombre(b), arrayfun(@(v) sprintf('%.4f', v), [abs(R.Vabc(:,b)).', abs(R.Vseq(b,[2 3 1]))], ...
                  'UniformOutput', false)];
    end
    U.tV.Data = T;

    % Maleta de pruebas: estado 1 (prefalla) y estado 2 (falla)
    nom = {'Ia', 'Ib', 'Ic', '3I0', 'Va', 'Vb', 'Vc'};
    pre = [R.relPre; 0; R.relVpre];
    fal = [R.relI; R.rel3I0; R.relV];
    un  = {'A sec', 'A sec', 'A sec', 'A sec', 'V sec', 'V sec', 'V sec'};
    T = cell(7, 6);
    for s = 1:7
        T(s,:) = {nom{s}, sprintf('%.3f', abs(pre(s))), sprintf('%.1f°', angulo(pre(s))), ...
                  sprintf('%.3f', abs(fal(s))), sprintf('%.1f°', angulo(fal(s))), un{s}};
    end
    U.tMal.Data = T;
    if R.relZona == 2, lugar = 'secundario de T1 (0.48 kV)'; else, lugar = 'primario de T1 (23 kV)'; end
    U.malTit.Text = sprintf('Secuencia de estados · relevador en el %s · RTC %g/5', lugar, R.P.RTC);
    U.txtMal.Value = { ...
        'Así se carga en la maleta de pruebas (por ejemplo, en el State Sequencer de una OMICRON CMC):', '', ...
        '1. Estado 1 · Prefalla: tensiones nominales y corriente de carga (80 % de T1, FP 0.9). Duración típica: 1 s.', ...
        '2. Estado 2 · Falla: los valores de la columna "falla". Duración: hasta que dispare el relevador o un tiempo máximo.', '', ...
        'Todos los ángulos están referidos a Va de prefalla = 0° en la zona de la falla.', ...
        'Las tensiones son fase-neutro con un TP de 120 V entre fases (69.28 V fase-neutro).', '', ...
        'Estos mismos valores son los que entrega el modelo en tiempo real a las tarjetas de salida en una prueba HIL con OPAL-RT.'};
end

function E = explicacion(R)
    P = R.P;  E = {};
    switch P.tipo
        case 1
            E{end+1} = '3F · Falla balanceada: solo existe la red de secuencia positiva. I1 = 1/(Z1 + Zf). Es el mismo cálculo de los 12.84 kA.';
        case 2
            E{end+1} = '1F · Las tres redes quedan en serie: I0 = I1 = I2 = 1/(Z1 + Z2 + Z0 + 3Rf) e Ia = 3·I0. Las fases b y c no llevan corriente de falla.';
            if P.con == 3
                E{end+1} = 'Sin neutro aterrizado no hay camino para I0: la corriente es prácticamente cero, pero las fases sanas suben a ≈1.73 pu. Por eso en sistemas no aterrizados se usa detección de tierra y no un 51N.';
            elseif P.con == 2
                E{end+1} = sprintf('La Rn de %.1f Ω limita la falla a tierra a unos %.1f A. Es el principio del aterrizamiento por alta resistencia: la planta sigue operando y solo se alarma.', P.Rn, R.If*1000);
            end
        case 3
            E{end+1} = sprintf('2F · Positiva y negativa en paralelo opuesto; la red cero no participa porque no hay tierra. Como Z1 = Z2, I2F = √3/2·I3F: %.2f / %.2f = %.3f (√3/2 = 0.866).', ...
                R.comp(3), R.comp(1), R.comp(3)/max(R.comp(1), 1e-9));
        case 4
            E{end+1} = '2FT · La red negativa y la cero quedan en paralelo, y ese paralelo en serie con la positiva. Si Z0 es muy grande (sistema sin aterrizar), se comporta como una 2F.';
    end
    if P.con <= 3 && P.tipo ~= 1 && R.k >= 2
        if P.loc == 2
            E{end+1} = 'Relevador en 23 kV: la I0 de una falla en 0.48 kV se queda atrapada en la delta de T1, así que el 51N del primario NO ve fallas a tierra del secundario (3I0 = 0). Además, las corrientes llegan desfasadas 30° y repartidas en otras fases.';
        else
            E{end+1} = 'Relevador en el secundario de T1: ve la I0 que regresa por el neutro del transformador, así que el 51N sí detecta la falla a tierra.';
        end
    end
    if P.Rf > 0 && P.tipo ~= 1
        E{end+1} = 'La resistencia de falla (arco) baja mucho la corriente en 0.48 kV porque 3Rf es grande comparada con Zbase = 0.0023 Ω. Usa «Animar Rf» y observa cuándo deja de arrancar el 51N.';
    end
    E{end+1} = 'Mueve el ángulo de incidencia: cambia la componente de CD de la onda (el primer pico), pero no el valor eficaz que mide el 51.';
end

function s = ternario(c, a, b)
    if c, s = a; else, s = b; end
end

function g = angulo(z)
    if abs(z) < 1e-9, g = 0; else, g = rad2deg(angle(z)); end
end

function s = fz(z)
    if abs(z) > 1e5, s = '≈ ∞ (abierta)'; return; end
    if imag(z) >= 0, sg = '+'; else, sg = '-'; end
    s = sprintf('%.4f %s j%.4f', real(z), sg, abs(imag(z)));
end

function s = fzs(z)
    if abs(z) > 1e5, s = '∞'; return; end
    if imag(z) >= 0, sg = '+'; else, sg = '−'; end
    s = sprintf('%.4f %s j%.4f', real(z), sg, abs(imag(z)));
end

function s = fzc(z)
    if abs(z) > 1e5, s = '\infty (abierta)'; return; end
    s = sprintf('%.3f + j%.3f pu', real(z), imag(z));
end

function s = fp(z)
    s = sprintf('%.2f, %6.1f°', abs(z), angulo(z));
end

%% =========================================================================
%  SALIDAS: ventana de comandos y CSV
% =========================================================================
function imprimirConsola(fig)
    R = getappdata(fig, 'R');  U = getappdata(fig, 'U');
    et = {'3F', '1F (a-T)', '2F (b-c)', '2FT (b-c-T)'};
    fprintf('\n================ FALLA %s en %s ================\n', et{R.P.tipo}, R.D.nombre{R.k});
    fprintf('Diagonal de Zbus1, Zbus2 y Zbus0 (pu):\n');
    for b = 1:4
        fprintf('  %-15s Z1 = %-22s Z2 = %-22s Z0 = %s\n', R.D.nombre{b}, fz(R.Z1(b,b)), fz(R.Z2(b,b)), fz(R.Z0(b,b)));
    end
    fprintf('Corrientes de secuencia: I0 = %s  I1 = %s  I2 = %s pu\n', fp(R.I012(1)), fp(R.I012(2)), fp(R.I012(3)));
    fprintf('Corrientes de fase:      Ia = %s  Ib = %s  Ic = %s kA\n', fp(R.IkA(1)), fp(R.IkA(2)), fp(R.IkA(3)));
    fprintf('Comparación (kA):  3F = %.3f | 1F = %.3f | 2F = %.3f | 2FT = %.3f\n', R.comp);
    fprintf('Relevador (A sec., RTC %g/5): Ia = %s  Ib = %s  Ic = %s  3I0 = %s\n\n', ...
        R.P.RTC, fp(R.relI(1)), fp(R.relI(2)), fp(R.relI(3)), fp(R.rel3I0));
    U.estado.Text = 'Resumen impreso en la ventana de comandos de MATLAB.';
    uialert(fig, 'El resumen quedó impreso en la ventana de comandos de MATLAB.', 'Listo', 'Icon', 'success');
end

function exportarCSV(fig)
    R = getappdata(fig, 'R');  U = getappdata(fig, 'U');
    [f, p] = uiputfile('*.csv', 'Guardar valores de prueba', 'valores_prueba_relevador.csv');
    try, figure(fig); catch, end                       % regresa el foco a la ventana
    if isequal(f, 0), return; end
    archivo = fullfile(p, f);
    fid = fopen(archivo, 'w');
    if fid < 0
        uialert(fig, sprintf('No se pudo escribir en:\n%s', archivo), 'Error');
        return
    end
    fprintf(fid, 'Señal,Prefalla magnitud,Prefalla ángulo (°),Falla magnitud,Falla ángulo (°),Unidad\n');
    nom = {'Ia', 'Ib', 'Ic', '3I0', 'Va', 'Vb', 'Vc'};
    pre = [R.relPre; 0; R.relVpre];
    fal = [R.relI; R.rel3I0; R.relV];
    for s = 1:7
        if s <= 4, un = 'A sec'; else, un = 'V sec'; end
        fprintf(fid, '%s,%.4f,%.2f,%.4f,%.2f,%s\n', nom{s}, abs(pre(s)), angulo(pre(s)), abs(fal(s)), angulo(fal(s)), un);
    end
    fclose(fid);
    U.lblCsv.Text = ['Guardado en: ' archivo];
    U.estado.Text = 'Valores de prueba exportados a CSV.';
    uialert(fig, sprintf('Archivo guardado:\n%s', archivo), 'Exportación lista', 'Icon', 'success');
end

%% =========================================================================
%  AUXILIARES DE LA INTERFAZ
% =========================================================================
function C = colores()
    C.azul      = [0.047 0.161 0.322];   % #0C2952 encabezado
    C.azul2     = [0.098 0.396 0.776];   % #1965C6 principal
    C.azulClaro = [0.851 0.910 0.980];   % #D9E8FA botones secundarios
    C.azulSuave = [0.937 0.961 0.992];   % #EFF5FD fondos suaves
    C.azulTexto = [0.749 0.839 0.949];   % #BFD6F2 texto sobre azul
    C.barra     = [0.733 0.824 0.941];   % barras no seleccionadas
    C.fondo     = [0.918 0.937 0.965];   % #EAEFF6
    C.gris      = [0.62 0.65 0.70];
    C.texto     = [0.12 0.16 0.22];
    C.rojo      = [0.84 0.16 0.18];
    C.verdeLamp = [0.18 0.72 0.42];
    C.fase      = [0.91 0.40 0.05;       % fase a
                   0.13 0.62 0.36;       % fase b
                   0.10 0.36 0.85];      % fase c
end

function h = pos(h, fila, col)
% Coloca un componente en la celda (fila, col) de su uigridlayout
    h.Layout.Row = fila;
    h.Layout.Column = col;
end

function h = valor(g, C, txt)
    h = uilabel(g, 'Text', txt, 'FontWeight', 'bold', 'FontColor', C.azul2, 'HorizontalAlignment', 'right');
end

function seccion(g, C, txt, fila)
    pos(uilabel(g, 'Text', txt, 'FontSize', 13, 'FontWeight', 'bold', 'FontColor', C.azul), fila, [1 2]);
end

function etiqueta(g, txt, fila)
    pos(uilabel(g, 'Text', txt, 'FontColor', [0.12 0.16 0.22]), fila, 1);
end

function [v, c] = tarjeta(g, C, col, titulo)
    p = uipanel(g, 'BackgroundColor', 'w', 'BorderType', 'none');
    p.Layout.Row = 1;  p.Layout.Column = col;
    pg = uigridlayout(p, [3 1], 'RowHeight', {16, '1x', 16}, 'Padding', [14 6 14 6], ...
        'RowSpacing', 0, 'BackgroundColor', 'w');
    pos(uilabel(pg, 'Text', upper(titulo), 'FontSize', 10, 'FontWeight', 'bold', 'FontColor', [0.45 0.50 0.58]), 1, 1);
    v = pos(uilabel(pg, 'Text', '—', 'FontSize', 24, 'FontWeight', 'bold', 'FontColor', C.azul2), 2, 1);
    c = pos(uilabel(pg, 'Text', '', 'FontSize', 10, 'FontColor', [0.45 0.50 0.58]), 3, 1);
end

function [lamp, txt] = indicador(g, C, nombre, fila, col)
    p = uipanel(g, 'BackgroundColor', C.azulSuave, 'BorderType', 'none');
    p.Layout.Row = fila;  p.Layout.Column = col;
    pg = uigridlayout(p, [1 2], 'ColumnWidth', {20, '1x'}, 'Padding', [10 6 6 6], ...
        'ColumnSpacing', 8, 'BackgroundColor', C.azulSuave);
    lamp = pos(uilamp(pg, 'Color', C.verdeLamp), 1, 1);
    txt  = pos(uilabel(pg, 'Text', nombre, 'FontWeight', 'bold', 'FontColor', C.texto), 1, 2);
end
