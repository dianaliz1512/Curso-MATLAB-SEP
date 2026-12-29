%% =========================================================================
%  SESIÓN 16 · MEMORIA DE CÁLCULO: SUBESTACIÓN DE 115 kV EN PUEBLA
%  Curso MATLAB para Sistemas Eléctricos de Potencia | EPSOL
%
%  1. Datos y apartarrayos de ejemplo
%  2. Ondas viajeras: tensión en el transformador según la distancia al
%     apartarrayos (método de Bergeron, el mismo que usan EMTP y RSCAD)
%  3. Pasos de la CFE L0000-06 (octubre 2019, que sigue a la IEC 60071):
%     sobretensiones representativas -> Ucw -> Urw -> valores normalizados
%  4. Márgenes de protección y distancia máxima apartarrayos–transformador
%
%  El apartarrayos es un EJEMPLO, no de catálogo: usa la ficha del que se
%  vaya a comprar. Los factores son los de la CFE L0000-06, edición de
%  octubre de 2019 (en vigor desde el 30 de diciembre de 2019); cada uno
%  lleva el inciso o la tabla de donde sale. Los factores de conversión de
%  la maniobra (sección 3.4) no vienen en la L0000-06: son de la IEC 60071-2.
% =========================================================================
clc; clear; close all;

%% 1. DATOS
d.Vn   = 115;      d.Vd = 123;      % kV entre fases (nominal y máxima de diseño)
d.H    = 2135;                      % m sobre el nivel del mar (Puebla)
d.k    = 1.25;                      % factor de falla a tierra (X0/X1 = 3, sesión 15)
d.Kc   = 1.10;                      % coordinación, sobretensión temporal (L0000-06, 5.2.2)
d.Kcd  = 1.10;                      % coordinación, maniobra (L0000-06, 5.2.3)
d.Kcr  = 1.10;                      % coordinación, rayo (L0000-06, 5.2.3)
d.KsI  = 1.15;                      % seguridad, aislamiento interno (L0000-06, tabla 10)
d.KsE  = 1.02;                      % seguridad, aislamiento externo (L0000-06, tabla 10)
d.S    = 500;                       % kV/µs, pendiente del frente de rayo que llega
d.v    = 300;                       % m/µs, velocidad de la onda en la línea aérea
d.dist = 15;                        % m, apartarrayos -> boquilla del transformador
% Apartarrayos de ejemplo (óxido de zinc, clase de estación)
pr.MCOV = 76;      % kV rms, tensión de operación continua
pr.Upl  = 240;     % kV cresta, nivel de protección al rayo (10 kA, 8/20 µs)
pr.Ups  = 195;     % kV cresta, nivel de protección a maniobra
% Niveles normalizados para Vd = 123 kV (L0000-06, tabla 4): [frecuencia del sistema, rayo]
normal = [185 450; 230 550];

%% 2. ONDA VIAJERA HACIA EL TRANSFORMADOR
[tt, VA, VT] = bergeron(d.dist, d.v, d.S, pr.Upl, 450);
fprintf('Rayo de %d kV/µs, apartarrayos a %d m del transformador:\n', d.S, d.dist);
fprintf('  en el apartarrayos %.0f kV, en el transformador %.0f kV\n', max(VA), max(VT));
fprintf('  fórmula rápida Upl + 2·S·d/v = %.0f kV\n\n', pr.Upl + 2*d.S*d.dist/d.v);
figure('Name', 'Onda viajera', 'Color', 'w');
plot(tt, VA, tt, VT); yline(pr.Upl, 'k:'); xlabel('t (µs)'); ylabel('kV');
legend('apartarrayos', 'transformador', 'U_{pl}'); grid on;

%% 3. MEMORIA DE CÁLCULO
Ka  = exp(d.H/8150);                       % L0000-06, 4.4.2; m = 1 para rayo y 60 Hz (4.4.3 y 4.4.5)
Uf  = d.Vd/sqrt(3);                        % kV rms de fase
% 3.1 Sobretensiones representativas
Urp_t  = d.k*Uf;                           % temporal, kV rms
Urp_m  = pr.Ups;                           % maniobra, limitada por el apartarrayos, kV cresta
Urp_r  = max(VT);                          % rayo en el transformador, kV cresta
% 3.2 Tensión soportada de coordinación
Ucw_t = d.Kc*Urp_t;   Ucw_m = d.Kcd*Urp_m;   Ucw_r = d.Kcr*Urp_r;
% 3.3 Tensión soportada requerida (interno sin altitud, externo con Ka)
Urw.tI = Ucw_t*d.KsI;        Urw.tE = Ucw_t*d.KsE*Ka;
Urw.mI = Ucw_m*d.KsI;        Urw.mE = Ucw_m*d.KsE*Ka;
Urw.rI = Ucw_r*d.KsI;        Urw.rE = Ucw_r*d.KsE*Ka;
% 3.4 En la categoría I (Vd <= 245 kV) la maniobra se pasa a 60 Hz y a rayo (IEC 60071-2)
conv.mI_f = 0.5;               conv.mI_r = 1.10;               % interno en aceite
conv.mE_f = 0.6 + Urw.mE/8500; conv.mE_r = 1.05 + Urw.mE/6000; % externo, en seco
reqF = max([Urw.tI, Urw.tE, Urw.mI*conv.mI_f, Urw.mE*conv.mE_f]);  % kV rms (el factor ya da rms)
reqR = max([Urw.rI, Urw.rE, Urw.mI*conv.mI_r,          Urw.mE*conv.mE_r]);          % kV cresta
fila = find(normal(:,1) >= reqF & normal(:,2) >= reqR, 1);
if isempty(fila)
    fprintf('Ningún valor de la tabla alcanza (se piden %.1f kV rms y %.1f kV al rayo).\n', reqF, reqR);
    fprintf('Acerca el apartarrayos al transformador o revisa los datos.\n');
    return
end
NBAI = normal(fila, 2);   Uf_n = normal(fila, 1);

fprintf('MEMORIA DE CÁLCULO · Subestación %d kV, %d msnm\n', d.Vn, d.H);
fprintf('Corrección por altitud Ka = %.3f\n', Ka);
fprintf('                         Urp        Ucw     Urw int   Urw ext\n');
fprintf('Temporal (kV rms)    %7.1f    %7.1f    %7.1f   %7.1f\n', Urp_t, Ucw_t, Urw.tI, Urw.tE);
fprintf('Maniobra (kV cresta) %7.1f    %7.1f    %7.1f   %7.1f\n', Urp_m, Ucw_m, Urw.mI, Urw.mE);
fprintf('Rayo (kV cresta)     %7.1f    %7.1f    %7.1f   %7.1f\n', Urp_r, Ucw_r, Urw.rI, Urw.rE);
fprintf('Maniobra pasada a frecuencia industrial: int %.1f, ext %.1f kV rms\n', ...
        Urw.mI*conv.mI_f, Urw.mE*conv.mE_f);
fprintf('Maniobra pasada a rayo:                  int %.1f, ext %.1f kV cresta\n', ...
        Urw.mI*conv.mI_r, Urw.mE*conv.mE_r);
fprintf('Requerido: %.1f kV rms a frecuencia industrial y %.1f kV al rayo\n', reqF, reqR);
fprintf('Se elige: %d kV a frecuencia industrial / NBAI %d kV\n\n', Uf_n, NBAI);

%% 4. MÁRGENES Y DISTANCIA MÁXIMA
fprintf('Apartarrayos: MCOV %d kV >= 1.05·Vd/raíz(3) = %.1f kV: %s\n', ...
        pr.MCOV, 1.05*Uf, siNo(pr.MCOV >= 1.05*Uf));
NBM = 0.83*NBAI;                              % soportado a maniobra del aislamiento en aceite
mR  = (NBAI/max(VT) - 1)*100;   mM = (NBM/pr.Ups - 1)*100;
% Márgenes mínimos de la L0000-06, tabla 10: 20 % frente rápido, 15 % frente lento
fprintf('Margen al rayo (en el transformador): %.0f %%  (mínimo 20 %%: %s)\n', mR, siNo(mR >= 20));
fprintf('Margen a maniobra:                    %.0f %%  (mínimo 15 %%: %s)\n', mM, siNo(mM >= 15));
dd = 0:1:80;  Vt = zeros(size(dd));
for i = 1:numel(dd)
    [~, ~, VTi] = bergeron(dd(i), d.v, d.S, pr.Upl, 450);  Vt(i) = max(VTi);
end
% El NBAI elegido aguanta mientras la cresta cumpla las tres condiciones al rayo
[limV, cual] = min([NBAI/1.20, NBAI/(d.Kcr*d.KsI), NBAI/(d.Kcr*d.KsE*Ka)]);
manda = {'el margen de 20 %', 'el aislamiento interno', 'el aislamiento externo con Ka'};
dmax = dd(find(Vt <= limV, 1, 'last'));
fprintf('Distancia máxima apartarrayos–transformador con NBAI %d kV: %d m\n', NBAI, dmax);
fprintf('  (la cresta no debe pasar de %.0f kV; manda %s)\n', limV, manda{cual});
figure('Name', 'Distancia al apartarrayos', 'Color', 'w');
plot(dd, Vt); yline(limV, 'r--'); xline(dmax, 'k:');
xlabel('Distancia apartarrayos–transformador (m)'); ylabel('Cresta en el transformador (kV)'); grid on;

%% ======================= FUNCIONES LOCALES ==============================
function [t, VA, VT] = bergeron(dist, v, S, Upl, Vmax)
% Rampa de pendiente S (kV/µs) hasta Vmax que llega por una línea larga al
% nodo del apartarrayos (A). De A sale un tramo de 'dist' metros al
% transformador (T), visto como extremo abierto. Apartarrayos ideal: recorta en Upl.
    if dist == 0, dist = 0.01; end
    tau = dist/v;  n = 20;  dt = tau/n;  t = 0:dt:6;     % µs
    vin = min(S*t, Vmax);                                % onda que llega a A
    Z = 1;                                               % solo importa la relación entre ondas
    VA = zeros(size(t));  VT = zeros(size(t));  iAT = zeros(size(t));
    for k = 1:numel(t)
        if k > n, hA = VT(k-n)/Z;  hT = VA(k-n)/Z + iAT(k-n);
        else,     hA = 0;          hT = 0; end
        VA(k) = min(vin(k) + Z*hA/2, Upl);               % A sin apartarrayos o recortado
        iAT(k) = VA(k)/Z - hA;                           % corriente que entra al tramo A–T
        VT(k) = Z*hT;                                    % extremo abierto: corriente cero
    end
end

function txt = siNo(b)
    if b, txt = 'sí'; else, txt = 'no'; end
end
