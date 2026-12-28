function simulador_fallas_sencillo()
%% =========================================================================
%  SIMULADOR DE FALLAS ASIMÉTRICAS — VERSIÓN SENCILLA
%  Curso MATLAB para Sistemas Eléctricos de Potencia | CENACE
%
%  Mismo sistema del ejemplo de 12.84 kA:
%    Red 1000 MVA / 23 kV -> T1 500 kVA, 5 % -> 2 motores de 100 HP con cable
%
%  Eliges el tipo de falla, el bus, la conexión de T1 y la resistencia de
%  falla, y el programa muestra:
%    * cómo se conectan las redes de secuencia
%    * los fasores de corriente y de tensión
%    * la comparación contra la falla trifásica
%    * las corrientes que ve un relevador en el secundario de T1
%
%  Supuestos: Z2 = Z1; X0 = X1 en red y T1; Z0 del cable = 3·Z1;
%             motores sin aterrizar.
%  Requiere MATLAB R2021a o superior.
% =========================================================================

    C = colores();
    fig = uifigure('Name', 'Simulador de fallas · CENACE', 'Position', [40 40 1360 800], 'Color', C.fondo);
    try, fig.WindowState = 'maximized'; catch, end
    g = uigridlayout(fig, [2 1], 'RowHeight', {54, '1x'}, 'Padding', [0 0 0 0], ...
        'RowSpacing', 0, 'BackgroundColor', C.fondo);

    % ---------------- Encabezado
    hp = uipanel(g, 'BackgroundColor', C.azul, 'BorderType', 'none');
    hp.Layout.Row = 1;
    hg = uigridlayout(hp, [1 2], 'ColumnWidth', {'1x', 200}, 'Padding', [20 6 20 6], 'BackgroundColor', C.azul);
    uilabel(hg, 'Text', 'Simulador de fallas asimétricas', 'FontSize', 22, 'FontWeight', 'bold', 'FontColor', 'w');
    uilabel(hg, 'Text', 'CENACE', 'FontSize', 24, 'FontWeight', 'bold', 'FontColor', 'w', 'HorizontalAlignment', 'right');

    body = uigridlayout(g, [1 2], 'ColumnWidth', {300, '1x'}, 'Padding', [10 10 10 10], ...
        'ColumnSpacing', 10, 'BackgroundColor', C.fondo);
    body.Layout.Row = 2;

    % ---------------- Panel izquierdo: controles y resultados
    lp = uipanel(body, 'BackgroundColor', 'w', 'BorderType', 'none');
    L = uigridlayout(lp, [13 1], 'Padding', [16 12 16 12], 'RowSpacing', 6, 'BackgroundColor', 'w', ...
        'RowHeight', {22, 34, 22, 26, 22, 26, 22, 40, 12, 22, 120, 22, '1x'});

    titulo(L, C, 'Tipo de falla');
    U.grupo = uibuttongroup(L, 'BorderType', 'none', 'BackgroundColor', 'w');
    et = {'3F', '1F', '2F', '2FT'};
    for t = 1:4
        U.bt(t) = uitogglebutton(U.grupo, 'Text', et{t}, 'Tag', num2str(t), ...
            'FontSize', 13, 'FontWeight', 'bold', 'Position', [(t-1)*67 1 62 30]);
    end
    U.grupo.SelectedObject = U.bt(2);

    titulo(L, C, 'Bus fallado');
    U.bus = uidropdown(L, 'Items', {'Bus 23 kV', 'Bus 0.48 kV', 'Terminales del motor'}, ...
        'ItemsData', 1:3, 'Value', 2);

    titulo(L, C, 'Conexión del transformador T1');
    U.con = uidropdown(L, 'Items', {'Δ–Y aterrizado', 'Δ–Y sin aterrizar', 'Y–Y aterrizado'}, ...
        'ItemsData', 1:3, 'Value', 1);

    U.rfTxt = titulo(L, C, 'Resistencia de falla: 0.000 Ω');
    U.rf = uislider(L, 'Limits', [0 0.05], 'Value', 0, 'MajorTicks', 0:0.01:0.05);

    uilabel(L, 'Text', '');                                          % separador
    titulo(L, C, 'Resultado');
    U.res = uilabel(L, 'Text', '', 'FontSize', 13, 'VerticalAlignment', 'top', ...
        'WordWrap', 'on', 'FontColor', C.texto);
    titulo(L, C, 'Relevador en el secundario de T1 (RTC 800/5)');
    U.tab = uitable(L, 'ColumnName', {'Señal', 'A sec.', 'Ángulo'}, 'RowName', {}, 'FontSize', 12);

    % ---------------- Panel derecho: gráficas y explicación
    rg = uigridlayout(body, [3 2], 'RowHeight', {'1x', '1x', 70}, 'Padding', [10 10 10 10], ...
        'BackgroundColor', 'w');
    U.axRed = uiaxes(rg);  U.axRed.Layout.Row = 1;  U.axRed.Layout.Column = 1;
    U.axI   = uiaxes(rg);  U.axI.Layout.Row   = 1;  U.axI.Layout.Column   = 2;
    U.axBar = uiaxes(rg);  U.axBar.Layout.Row = 2;  U.axBar.Layout.Column = 1;
    U.axV   = uiaxes(rg);  U.axV.Layout.Row   = 2;  U.axV.Layout.Column   = 2;
    U.exp = uitextarea(rg, 'Editable', 'off', 'FontSize', 13, 'BackgroundColor', C.suave);
    U.exp.Layout.Row = 3;  U.exp.Layout.Column = [1 2];
    try, disableDefaultInteractivity(U.axRed); U.axRed.Toolbar.Visible = 'off'; catch, end

    % ---------------- Callbacks: cualquier cambio vuelve a calcular
    U.C = C;
    setappdata(fig, 'U', U);
    cb = @(s, e) actualizar(fig);
    U.grupo.SelectionChangedFcn = cb;
    U.bus.ValueChangedFcn = cb;
    U.con.ValueChangedFcn = cb;
    U.rf.ValueChangedFcn  = cb;
    U.rf.ValueChangingFcn = @(s, e) set(U.rfTxt, 'Text', sprintf('Resistencia de falla: %.3f Ω', e.Value));
    actualizar(fig);
end

%% =========================================================================
%  CÁLCULO
% =========================================================================
function R = calcularFalla(tipo, k, con, Rf)
    % Datos en pu (Sbase = 100 MVA)
    kV = [23 0.48 0.48];  Zb = kV.^2/100;  Ib = 100./(sqrt(3)*kV);   % Ib en kA
    zred = 0.1i;  zT = 10i;  zmot = 250i;  zcab = 7.6823 + 7.4219i;

    % Redes de secuencia [desde hacia z]
    % Nodos: 1 = Bus 23 kV, 2 = Bus 0.48 kV, 3 = terminales M1, 4 = terminales M2
    r1 = [1 0 zred; 1 2 zT; 2 3 zcab; 2 4 zcab; 3 0 zmot; 4 0 zmot];
    r2 = r1;                                % negativa = positiva (sin fuente)
    r0 = [1 0 zred; 2 3 3*zcab; 2 4 3*zcab];   % motores sin aterrizar
    switch con
        case 1, r0 = [r0; 2 0 zT];          % Δ–Yg: T1 aterriza el lado de 0.48 kV
        case 2                              % sin aterrizar: no hay camino para I0
        case 3, r0 = [r0; 1 2 zT];          % Yg–Yg: I0 pasa entre los dos lados
    end
    Z1 = inv(armarYbus(r1, 4) + 1e-9*eye(4));    % 1e-9: evita matriz singular
    Z2 = inv(armarYbus(r2, 4) + 1e-9*eye(4));    % si un nodo queda sin tierra
    Z0 = inv(armarYbus(r0, 4) + 1e-9*eye(4));
    z1 = Z1(k,k);  z2 = Z2(k,k);  z0 = Z0(k,k);  zf = Rf/Zb(k);

    % Corrientes de secuencia [I0; I1; I2]
    switch tipo
        case 1, I1 = 1/(z1 + zf);              I012 = [0; I1; 0];
        case 2, I0 = 1/(z1 + z2 + z0 + 3*zf);  I012 = [I0; I0; I0];
        case 3, I1 = 1/(z1 + z2 + zf);         I012 = [0; I1; -I1];
        case 4
            zz = z0 + 3*zf;  I1 = 1/(z1 + z2*zz/(z2 + zz));
            I012 = [-I1*z2/(z2 + zz); I1; -I1*zz/(z2 + zz)];
    end
    a = exp(2i*pi/3);  A = [1 1 1; 1 a^2 a; 1 a a^2];

    % Tensiones de secuencia en todos los buses y en el bus fallado
    V0 = -Z0(:,k)*I012(1);  V1 = 1 - Z1(:,k)*I012(2);  V2 = -Z2(:,k)*I012(3);

    % Corriente por el secundario de T1 (hacia el bus de 0.48 kV)
    It = [0; (V1(1) - V1(2))/zT; (V2(1) - V2(2))/zT];
    if con == 1, It(1) = -V0(2)/zT; elseif con == 3, It(1) = (V0(1) - V0(2))/zT; end
    if k == 1 && con <= 2                   % falla en 23 kV: el Δ–Y desfasa 30°
        It = It .* [1; exp(-1i*pi/6); exp(1i*pi/6)];
    end
    Irel = A*It * Ib(2)*1000 / (800/5);     % A secundarios, RTC 800/5

    R.tipo = tipo;  R.k = k;  R.con = con;  R.Rf = Rf;  R.z = [z0 z1 z2];
    R.I012 = I012;  R.IkA = A*I012*Ib(k);  R.If = max(abs(R.IkA));
    R.Vabc = A*[V0(k); V1(k); V2(k)];
    R.Irel = Irel;  R.I3I0 = 3*It(1)*Ib(2)*1000/(800/5);
end

function Y = armarYbus(ramas, n)
    Y = zeros(n);
    for r = 1:size(ramas, 1)
        i = real(ramas(r,1));  j = real(ramas(r,2));  y = 1/ramas(r,3);
        Y(i,i) = Y(i,i) + y;
        if j > 0
            Y(j,j) = Y(j,j) + y;  Y(i,j) = Y(i,j) - y;  Y(j,i) = Y(j,i) - y;
        end
    end
end

%% =========================================================================
%  ACTUALIZACIÓN DE LA PANTALLA
% =========================================================================
function actualizar(fig)
    U = getappdata(fig, 'U');  C = U.C;
    tipo = str2double(U.grupo.SelectedObject.Tag);
    k = U.bus.Value;  con = U.con.Value;  Rf = U.rf.Value;
    U.rfTxt.Text = sprintf('Resistencia de falla: %.3f Ω', Rf);

    R = calcularFalla(tipo, k, con, Rf);
    comp = zeros(1, 4);
    for t = 1:4, Rt = calcularFalla(t, k, con, Rf); comp(t) = Rt.If; end

    % Resultado
    if R.If >= 1, txtI = sprintf('%.2f kA', R.If); else, txtI = sprintf('%.1f A', R.If*1000); end
    U.res.Text = {sprintf('Corriente de falla: %s', txtI), ...
                  sprintf('Respecto a la trifásica: %.1f %%', 100*R.If/comp(1)), '', ...
                  sprintf('I0 = %.4f pu', abs(R.I012(1))), ...
                  sprintf('I1 = %.4f pu', abs(R.I012(2))), ...
                  sprintf('I2 = %.4f pu', abs(R.I012(3)))};
    nom = {'Ia'; 'Ib'; 'Ic'; '3I0'};  val = [R.Irel; R.I3I0];
    U.tab.Data = [nom, arrayfun(@(v) sprintf('%.2f', abs(v)), val, 'UniformOutput', false), ...
                  arrayfun(@(v) sprintf('%.1f°', angulo(v)), val, 'UniformOutput', false)];

    dibujarRedes(U.axRed, C, R);
    dibujarFasores(U.axI, C, R.IkA,  false, 'Corrientes en la falla (kA)', {'I_a', 'I_b', 'I_c'});
    dibujarFasores(U.axV, C, R.Vabc, true,  'Tensiones en el bus fallado (pu)', {'V_a', 'V_b', 'V_c'});
    dibujarBarras(U.axBar, C, comp, tipo);
    U.exp.Value = explicacion(R, comp);
end

%% =========================================================================
%  GRÁFICAS
% =========================================================================
function dibujarRedes(ax, C, R)
    cla(ax);  hold(ax, 'on');
    axis(ax, [0 10 0 10.6]);  axis(ax, 'off');
    t = R.tipo;
    nom = {'Red positiva (1)', 'Red negativa (2)', 'Red cero (0)'};
    zs = R.z([2 3 1]);  Is = R.I012([2 3 1]);
    usa = [true, t ~= 1, t == 2 || t == 4];
    yt = [9.6 6.4 3.2];  x1 = 4.9;  yF = yt - 0.6;  yN = yt - 2.0;
    for m = 1:3
        if usa(m), ce = C.azul2; cf = C.suave; else, ce = [0.7 0.72 0.75]; cf = [0.97 0.97 0.97]; end
        patch('XData', [0.2 x1 x1 0.2], 'YData', [yt(m)-2.6 yt(m)-2.6 yt(m) yt(m)], ...
            'FaceColor', cf, 'EdgeColor', ce, 'LineWidth', 1.6, 'Parent', ax);
        text(0.45, yt(m)-0.5, nom{m}, 'Parent', ax, 'FontWeight', 'bold', 'Color', ce, 'FontSize', 10);
        if abs(zs(m)) > 1e5, zt = 'Z = \infty (abierta)'; else, zt = sprintf('Z = %.2f + j%.2f pu', real(zs(m)), imag(zs(m))); end
        text(0.45, yt(m)-1.25, zt, 'Parent', ax, 'Color', ce, 'FontSize', 9);
        if usa(m)
            text(0.45, yt(m)-2.0, sprintf('I = %.4f pu', abs(Is(m))), 'Parent', ax, ...
                'Color', C.rojo, 'FontWeight', 'bold', 'FontSize', 9.5);
        end
        plot(ax, [x1 x1], [yF(m) yN(m)], 'o', 'MarkerFaceColor', ce, 'MarkerEdgeColor', ce, 'MarkerSize', 5);
    end
    L = @(x, y) plot(ax, x, y, 'k', 'LineWidth', 1.5);
    switch t
        case 1
            L([x1 6.5 6.5 x1], [yF(1) yF(1) yN(1) yN(1)]);
            tt = 'Trifásica: solo la red positiva';
        case 2
            L([x1 5.8 5.8 x1], [yN(1) yN(1) yF(2) yF(2)]);
            L([x1 5.8 5.8 x1], [yN(2) yN(2) yF(3) yF(3)]);
            L([x1 7.2 7.2 x1], [yN(3) yN(3) yF(1) yF(1)]);
            tt = 'Monofásica: las tres redes en serie';
        case 3
            L([x1 6.8 6.8 x1], [yF(1) yF(1) yF(2) yF(2)]);
            L([x1 5.8 5.8 x1], [yN(1) yN(1) yN(2) yN(2)]);
            tt = 'Bifásica: positiva y negativa en paralelo';
        case 4
            L([x1 5.8 5.8], [yF(1) yF(1) yF(3)]);  L([x1 5.8], [yF(2) yF(2)]);  L([x1 5.8], [yF(3) yF(3)]);
            L([x1 7.2 7.2], [yN(1) yN(1) yN(3)]);  L([x1 7.2], [yN(2) yN(2)]);  L([x1 7.2], [yN(3) yN(3)]);
            tt = 'Bifásica a tierra: negativa y cero en paralelo';
    end
    title(ax, tt, 'FontSize', 12, 'Color', C.azul);
    hold(ax, 'off');
end

function dibujarFasores(ax, C, F, esTension, tt, nom)
    cla(ax);  hold(ax, 'on');
    lim = max([abs(F); 1e-3]) * 1.3;
    if esTension                                   % círculo de 1 pu de referencia
        lim = max(lim, 1.3);
        th = linspace(0, 2*pi, 100);
        plot(ax, cos(th), sin(th), ':', 'Color', [0.7 0.75 0.8]);
    end
    for f = 1:3
        flecha(ax, F(f), C.fase(f,:), lim, sprintf('%s = %.2f', nom{f}, abs(F(f))), f);
    end
    axis(ax, 'equal');  axis(ax, [-lim lim -lim lim]);
    grid(ax, 'on');  box(ax, 'on');
    title(ax, tt, 'FontSize', 12, 'Color', C.azul);
    hold(ax, 'off');
end

function flecha(ax, z, col, lim, lbl, f)
    plot(ax, [0 real(z)], [0 imag(z)], 'Color', col, 'LineWidth', 2.5);
    if abs(z) > 0.02*lim
        u = z/abs(z);  h = 0.08*lim;  b = z - h*u;
        p = [z, b + 0.45*h*1i*u, b - 0.45*h*1i*u];
        patch('XData', real(p), 'YData', imag(p), 'FaceColor', col, 'EdgeColor', col, 'Parent', ax);
        text(real(z)*1.15, imag(z)*1.15 + (f-2)*0.08*lim, lbl, 'Parent', ax, 'Color', col, ...
            'FontWeight', 'bold', 'FontSize', 10, 'HorizontalAlignment', 'center');
    end
end

function dibujarBarras(ax, C, comp, tipo)
    cla(ax);  hold(ax, 'on');
    for t = 1:4
        if t == tipo, col = C.azul2; else, col = [0.75 0.84 0.95]; end
        patch('XData', t + [-0.3 0.3 0.3 -0.3], 'YData', [0 0 comp(t) comp(t)], ...
            'FaceColor', col, 'EdgeColor', 'none', 'Parent', ax);
        text(t, comp(t), {sprintf('%.2f kA', comp(t)), sprintf('%.1f %%', 100*comp(t)/comp(1))}, ...
            'Parent', ax, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontSize', 10);
    end
    set(ax, 'XTick', 1:4, 'XTickLabel', {'3F', '1F', '2F', '2FT'}, 'XLim', [0.4 4.6], ...
        'YLim', [0 max(comp)*1.35 + eps]);
    ylabel(ax, 'kA');  grid(ax, 'on');  box(ax, 'on');
    title(ax, 'Comparación de fallas (% de la trifásica)', 'FontSize', 12, 'Color', C.azul);
    hold(ax, 'off');
end

%% =========================================================================
%  TEXTO PARA LA CLASE
% =========================================================================
function E = explicacion(R, comp)
    switch R.tipo
        case 1, E = {'Trifásica: es balanceada, solo existe la red positiva. I = 1/Z1. Es el caso de los 12.84 kA.'};
        case 2, E = {'Monofásica: las tres redes van en serie, I0 = I1 = I2 = 1/(Z1 + Z2 + Z0 + 3Rf) e Ia = 3·I0.'};
        case 3, E = {sprintf('Bifásica: positiva y negativa en paralelo, sin red cero. Como Z1 = Z2, da √3/2 de la trifásica: %.2f / %.2f = %.3f.', comp(3), comp(1), comp(3)/comp(1))};
        case 4, E = {'Bifásica a tierra: la red negativa y la cero en paralelo, y eso en serie con la positiva.'};
    end
    if R.con == 2 && any(R.tipo == [2 4])
        E{end+1} = 'T1 sin aterrizar: no hay camino para la corriente de secuencia cero, así que la falla a tierra casi no tiene corriente.';
    elseif R.con == 1 && any(R.tipo == [2 4]) && R.k >= 2
        E{end+1} = 'T1 Δ–Y aterrizado: la secuencia cero solo circula del lado de 0.48 kV (por el neutro de T1). Un 51N en el secundario sí la ve.';
    end
end

%% =========================================================================
%  AUXILIARES
% =========================================================================
function C = colores()
    C.azul  = [0.047 0.161 0.322];
    C.azul2 = [0.098 0.396 0.776];
    C.suave = [0.937 0.961 0.992];
    C.fondo = [0.918 0.937 0.965];
    C.texto = [0.12 0.16 0.22];
    C.rojo  = [0.84 0.16 0.18];
    C.fase  = [0.91 0.40 0.05; 0.13 0.62 0.36; 0.10 0.36 0.85];   % fases a, b, c
end

function h = titulo(g, C, txt)
    h = uilabel(g, 'Text', txt, 'FontSize', 13, 'FontWeight', 'bold', 'FontColor', C.azul);
end

function g = angulo(z)
    if abs(z) < 1e-9, g = 0; else, g = rad2deg(angle(z)); end
end
