# DESIGN.md · Curso MATLAB para SEP

Dirección: **hoja técnica de ingeniería**. El sitio debe sentirse como un buen
plano o una memoria de cálculo bien hecha: líneas finas, números en monoespaciada,
etiquetas tipo cuadro de títulos y nada de efectos de plantilla. La portada
oscura con el atardecer es la única parte "escénica"; las páginas de módulo son
papel claro y ordenado.

Esta dirección sale de la paleta de Canva del curso y de las dos referencias de
TikTok. No se comparó con una biblioteca de sitios reales.

## Color

| Token | Valor | Uso |
|---|---|---|
| `--marino` | #021A3A | Portada, simuladores, barra oscura, botones de pestaña activos |
| `--papel` | #F7F5F0 | Fondo de las páginas de módulo |
| `--tinta` | #0E1E33 | Texto principal sobre papel |
| `--gris` | #5A6878 | Texto secundario, etiquetas |
| `--linea` | #DCE3EA | Bordes finos, separadores, cuadrícula |
| `--cian` | #1FA0C8 | Acento principal: buses, enlaces, palabra destacada del título |
| `--cian-claro` | #7FD3EC | Acento sobre fondo marino |
| `--verde` | #18A08B | Estado correcto, "visto", coordinación que cumple |
| `--naranja` | #F7891E | Acción principal (botón), falla, relevador. Solo una acción naranja por pantalla |
| `--naranja-2` | #D96F0A | Etiquetas naranjas sobre papel (contraste 4.5:1) |

Sin degradados en texto. Los degradados solo se usan en el cielo del paisaje y
en barras de progreso.

## Tipografía

- Títulos: Bricolage Grotesque 700/800, interletrado negativo.
- Texto: IBM Plex Sans 400/500/600, 17 px, interlineado 1.65, líneas de 42em como máximo.
- Datos, etiquetas y código: JetBrains Mono 500/600. Toda cifra que el alumno compara
  (kA, MW, pu, s) va en monoespaciada.
- Escala: 13 · 15 · 17 · 21 · 28–40 · 40–76 · 46–92 px.

## Espacio y forma

- Base de 4 px. Separación entre secciones: 64 px en módulo, 90 px en portada.
- Ancho de contenido: 1240 px.
- Radios: `--r-s` 8 px (pestañas, etiquetas, botones), `--radio` 12 px (tarjetas, código),
  16 px solo para simuladores.
- Sombra: ninguna flotante. Las tarjetas se separan del papel con un borde de 1 px
  (`--sombra` es un anillo de 1 px más una sombra mínima).

## Componentes

- **Botón principal:** naranja con texto marino, radio 8 px, sin resplandor. Hover: un tono más oscuro.
- **Botón secundario:** contorno de 1.5 px del color del texto.
- **Etiqueta (antetítulo):** monoespaciada mayúscula precedida de una raya corta.
- **Ficha técnica del módulo:** franja con celdas separadas por líneas finas (código, prueba, Drive), no pastillas sueltas.
- **Bloque de código:** encabezado con nombre de archivo y la etiqueta MATLAB o SALIDA. Sin los tres puntos de ventana de Mac.
- **Simulador:** panel marino con cuadrícula de plano muy tenue.
- **Pestañas y filtros:** rectángulos de radio 8 px; el activo en marino.

## Imagen e íconos

- Íconos de línea de 2 px, trazo redondeado, dibujados a mano para cada tema (unifilar, rayo, onda, curva).
- Diagramas en SVG propios: unifilares, redes de secuencia y curvas. Sin fotos de banco ni ilustraciones genéricas.
- El paisaje de la portada es propio; no se usa la imagen de referencia.

## Movimiento

- Entradas al hacer scroll de 0.8 s y transiciones entre páginas.
- Animación solo cuando explica algo (el flujo de potencia, la falla, la rueda). Todo se detiene con "reducir movimiento".
