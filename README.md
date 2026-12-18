# Curso MATLAB para Sistemas Eléctricos de Potencia · EPSOL

Material completo del curso: páginas de retroalimentación y ejercicios, códigos de MATLAB y ejemplos, organizado por módulo. La página principal es `index.html`.

## Módulos

| Carpeta | Tema | Contenido |
|---|---|---|
| `01-fundamentos` | Fundamentos de MATLAB | Retro de la sesión 1, Práctica 1 y su código |
| `02-matrices-ybus-zbus` | Matrices, Ybus y Zbus | Retro y 5 ejercicios (diapositivas 42 a 61) |
| `03-cortocircuito-pu` | Cortocircuito trifásico en p.u. | Retro y códigos básico, avanzado y memoria de cálculo |
| `04-fallas-asimetricas` | Fallas asimétricas | Retro, código paso a paso y dos simuladores |
| `05-comtrade` | De MATLAB a COMTRADE | Explicación, exportador y COMTRADE de ejemplo |
| `06-proteccion-51` | Protección 51 / 51N | Explicación y código de coordinación |
| `07-flujos-de-carga` | Flujos de carga | Explicación y código de Gauss-Seidel y Newton-Raphson |
| `08-simulink` | Simulink y Simscape Electrical | Explicación con simulador de la falla en el tiempo y su código |
| `09-rtlab-hil` | De Simulink a RT-LAB / OPAL-RT | Explicación con presupuesto de tiempo, lazo HIL y su código |

## Cómo publicarlo con GitHub Pages

1. Crea un repositorio nuevo en GitHub, por ejemplo `curso-matlab-sep`.
2. Sube todo el contenido de esta carpeta (con **Add file → Upload files** o con `git push`).
3. En el repositorio, entra a **Settings → Pages**.
4. En **Build and deployment**, elige **Deploy from a branch**, rama `main` y carpeta `/ (root)`. Guarda.
5. En uno o dos minutos la página queda en `https://<tu-usuario>.github.io/curso-matlab-sep/`.

Si el repositorio es privado, GitHub Pages necesita un plan de pago; con un repositorio público funciona gratis.

## Cómo agregar una sesión nueva

1. Crea la carpeta del módulo (por ejemplo `07-flujos-de-carga`) y copia ahí sus `.m` y páginas `.html`.
2. En `index.html`, busca la lista `MODULOS`, cambia el módulo a `estado: 'visto'` y agrega sus recursos en `rec`.
3. Sube los cambios. La página se actualiza sola.

## Requisitos de los códigos

- MATLAB con licencia (se usa la de la BUAP). Los scripts también corren en GNU Octave, excepto las ventanas de los simuladores.
- Los simuladores `simulador_fallas_*.m` piden MATLAB R2021a o más reciente.
