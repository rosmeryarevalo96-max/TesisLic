# Dofiles de replicación

Este paquete contiene los dofiles Stata necesarios para reproducir, desde los datos crudos de encuesta, la base de análisis, el tratamiento migratorio y las tablas principales y complementarias de la tesis.

Contexto académico mínimo:

- Tesis: "Migración venezolana y oferta laboral: un estudio cuasi causal para el Perú desde 2015-2019".
- Autora: Br. Rosmery Arévalo Villegas.
- Institución: Universidad Nacional de Piura, Facultad de Economía, Escuela Profesional de Economía.
- Línea: Economía y Negocios.
- Sublínea: Economía del Desarrollo y Movimientos Poblacionales.
- Periodo principal de estimación: 2015-2019.

## Qué contiene la carpeta

- `stata/00_master_replicate_results.do`: corredor por etapas. Permite ejecutar una parte del flujo sin lanzar todo el proceso en una sola corrida.
- `stata/01_data_raw_to_stata/`: lectura de ENAHO y ENPOVE, limpieza, construcción de denominadores y construcción del tratamiento `MDT_SHARE_CAL`.
- `stata/02_results_main_2015_2019/`: base y estimaciones principales 2015-2019, diagnósticos event-study, heterogeneidad, robustez y gráficos principales.
- `stata/03_results_extended_anexo/`: ejercicios extendidos o complementarios para anexo.
- `stata/04_pseudopanel_educ/`: construcción y estimación del pseudopanel educativo complementario.
- `dofile_inventory.tsv`: inventario operativo de dofiles, entradas, salidas y uso en la tesis.
- `ANEXO1_DOFILES_TABLE.md`: tabla lista para documentar la trazabilidad de scripts en un anexo.
- `THESIS_ANNEX_COVERAGE.md`: nota que conecta la carpeta pública con la documentación del Anexo 1.
- `FILE_MANIFEST_SHA256.tsv`: manifiesto de archivos con hashes SHA256.
- `checks/validate_public_package.ps1`: verificador estático ligero del paquete.

## Datos que debe preparar el lector

Los datos crudos no se incluyen en esta carpeta. Para ejecutar los scripts en cualquier computadora, copie o descargue las encuestas y colóquelas en estas rutas relativas, siempre desde la raíz del paquete público:

```text
enaho/
  2011/
  2012/
  ...
  2024/
  ENPOVE_2018/
  ENPOVE_2022/
deflactores/
inputs/
  external/
```

La carpeta `enaho/{año}/` debe contener los módulos anuales de ENAHO usados por los scripts, en especial:

- módulo 100: características de vivienda y hogar;
- módulo 200: características de miembros del hogar;
- módulo 300: educación;
- módulo 400: salud;
- módulo 500: empleo e ingresos;
- archivo `sumaria`.

Los nombres esperados por los dofiles siguen el patrón público de ENAHO, por ejemplo:

```text
enaho/2019/enaho01-2019-100.dta
enaho/2019/enaho01a-2019-500.dta
enaho/2019/sumaria-2019.dta
```

La carpeta `enaho/ENPOVE_2018/` debe contener los módulos crudos de ENPOVE 2018. El importador intenta leer archivos `.sav`; si no están disponibles, usa los respaldos `.sav.dbf` cuando existan. Los nombres buscados incluyen:

```text
ENPOVE_Capitulo_200_Residentes_Hogar.sav
ENPOVE_Capitulo_300_Migracion.sav
ENPOVE_Capitulo_300_Situacion_Migratoria_Persona.sav
ENPOVE_Capitulo_500_Educacion.sav
ENPOVE_Capitulo_600_Empleo.sav
```

La carpeta `enaho/ENPOVE_2022/` debe contener los archivos CSV de ENPOVE 2022 buscados por el dofile de importación:

```text
ENPOVE_Capitulo_200_Residentes_Hogar.csv
Modulo 3 ENPOVE 2022_V_300_MigracionI.csv
ENPOVE_Capitulo_500_Educacion.csv
ENPOVE_Capitulo_600_Empleo.sav.csv
```

La carpeta `deflactores/` es opcional, pero se recomienda incluirla si se quiere reproducir la construcción completa de ingresos reales. Los dofiles buscan:

```text
deflactores/deflactores_base2020_new.dta
deflactores/despacial_ldnew.dta
```

La carpeta `inputs/external/` también es opcional. Si existe el archivo siguiente, el tratamiento migratorio usa ese insumo administrativo como complemento:

```text
inputs/external/migraciones_stock_2017_2020.csv
```

Si ese archivo no existe, el dofile continúa con la información observada de ENPOVE y documenta el supuesto en las salidas generadas.

## Dónde se generan las salidas

Los dofiles crean las carpetas de salida automáticamente:

```text
outputs/stata/
outputs/audit/
outputs/audit/results_informe/
outputs/audit/guia/
outputs/figures/results_informe/
pseudopanel_educ/stata/
pseudopanel_educ/audit/
```

No edite manualmente los archivos generados en `outputs/` ni en `pseudopanel_educ/`. Para corregir o actualizar resultados, vuelva a ejecutar el dofile correspondiente.

## Requisitos de software

- Stata 17 o versión posterior.
- Paquetes Stata:
  - `reghdfe`;
  - `ftools`;
  - `boottest`;
  - `usespss` solo si se desea importar ENPOVE 2018 desde `.sav` con ese paquete.

Instalación sugerida dentro de Stata:

```stata
ssc install ftools, replace
ssc install reghdfe, replace
ssc install boottest, replace
ssc install usespss, replace
```

Si `usespss` no está instalado, el dofile de ENPOVE intenta usar `import spss` de Stata o archivos `.dbf` de respaldo cuando estén disponibles.

## Cómo ejecutar

Abra Stata en la raíz de esta carpeta pública. No cambie a una subcarpeta antes de correr los dofiles.

Primero revise que Stata esté ubicado en la raíz correcta:

```stata
pwd
dir
```

Debe ver las carpetas `stata/`, `enaho/`, `deflactores/` si corresponde e `inputs/` si corresponde.

Ejecución recomendada por etapas:

```stata
do stata/00_master_replicate_results.do data_enaho
do stata/00_master_replicate_results.do data_enpove
do stata/00_master_replicate_results.do main_2015_2019
do stata/00_master_replicate_results.do figures_main
do stata/00_master_replicate_results.do extended_anexo
do stata/00_master_replicate_results.do pseudopanel_educ
```

Para una computadora con recursos limitados, ejecute una sola etapa por sesión, cierre Stata al terminar y revise los logs antes de continuar. Las etapas más pesadas son `data_enaho` y `data_enpove`, porque leen encuestas crudas y generan bases intermedias.

También puede ejecutar todo el flujo en una sola llamada:

```stata
do stata/00_master_replicate_results.do all
```

Use esa opción solo si la computadora tiene memoria suficiente y si los datos crudos ya están organizados correctamente.

## Qué reproduce cada etapa

| Etapa | Qué hace | Salidas clave |
| --- | --- | --- |
| `data_enaho` | Lee ENAHO 2011-2024, arma la base analítica, construye variables laborales y calcula denominadores de población. | `outputs/stata/ENAHO_CS1124.dta`; `outputs/audit/enaho_population_1564.tsv` |
| `data_enpove` | Lee ENPOVE 2018 y 2022, armoniza stock migratorio y construye `MDT_SHARE_CAL`. | `outputs/stata/enpove/enpove_Mdt_department_year_interpolated.dta` |
| `main_2015_2019` | Estima los modelos principales de la tesis para 2015-2019. | `outputs/audit/results_informe/did_main_2015_2019.tsv` |
| `figures_main` | Genera figuras desde las tablas principales. | `outputs/figures/results_informe/*.png` |
| `extended_anexo` | Genera resultados extendidos y comparativos para anexo. | `outputs/audit/guia/*.tsv` |
| `pseudopanel_educ` | Construye y estima ejercicios complementarios de pseudopanel educativo. | `pseudopanel_educ/audit/did_pseudoEduc_results.tsv` |

## Chequeo estático antes de publicar

Desde PowerShell, en la raíz del paquete público:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File checks/validate_public_package.ps1
```

Salida esperada:

```text
PASS paquete publico
```

Este chequeo revisa que el paquete no contenga rutas locales, identificadores privados, referencias de procedencia no públicas, barras invertidas en dofiles ni problemas básicos de estructura. No reemplaza la ejecución de Stata con los datos crudos.

## Límites de reproducción

- La carpeta no incluye microdatos ENAHO, ENPOVE, deflactores ni archivos administrativos externos.
- Los resultados principales de tesis corresponden al periodo 2015-2019.
- Los resultados 2011-2022 o 2011-2024 son complementarios y deben leerse como anexo, robustez o comparación histórica.
- La reproducción numérica completa exige ejecutar las etapas Stata con los datos de encuesta colocados en las rutas relativas indicadas.
