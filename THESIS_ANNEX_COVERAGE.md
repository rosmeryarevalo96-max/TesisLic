# Cobertura del Anexo 1 y trazabilidad de dofiles

Fecha: 2026-07-05

## Propósito

Este archivo explica cómo la carpeta pública de dofiles complementa la documentación metodológica y de anexos de la tesis de Rosmery Arévalo Villegas sobre migración venezolana y oferta laboral en el Perú.

El objetivo práctico es que cualquier lector pueda identificar:

- qué datos de encuesta necesita;
- en qué carpetas debe colocarlos;
- qué dofile ejecutar en cada etapa;
- qué salida produce cada etapa;
- qué resultados corresponden al periodo principal 2015-2019 y cuáles son complementarios.

## Relación con el Anexo 1 de la tesis

El Anexo 1 de la tesis ya documenta, a nivel metodológico, los elementos centrales de la base empírica:

- fuentes usadas para construir la base de análisis;
- módulos ENAHO utilizados;
- variables laborales y educativas construidas;
- insumos ENPOVE empleados para el tratamiento migratorio;
- secuencia de procesamiento y programas asociados;
- bases derivadas para el análisis.

La tabla `ANEXO1_DOFILES_TABLE.md` extiende esa documentación con una trazabilidad operativa: lista los dofiles públicos limpios, en orden de ejecución, desde los datos crudos hasta las tablas principales y anexos complementarios.

## Datos de encuesta cubiertos

| Fuente | Años o cortes | Uso en el paquete | Carpeta esperada |
| --- | --- | --- | --- |
| ENAHO | 2011-2024 | Construcción de base analítica, variables laborales, ingresos, educación, agregados departamentales y pseudopanel. | `enaho/{año}/` |
| ENPOVE | 2018 y 2022 | Construcción de stock migratorio por departamento y tratamiento `MDT_SHARE_CAL`. | `enaho/ENPOVE_2018/`; `enaho/ENPOVE_2022/` |
| Deflactores ENAHO | Según disponibilidad | Deflactación de ingresos y ajustes espaciales cuando los archivos están disponibles. | `deflactores/` |
| Insumo administrativo migratorio | 2017-2020, si está disponible | Complemento para la serie departamental de migración venezolana. | `inputs/external/` |

## Cobertura por elemento del anexo

| Elemento documentado | Cobertura en la carpeta pública | Dofiles principales |
| --- | --- | --- |
| Fuentes de datos | El README identifica ENAHO, ENPOVE, deflactores e insumos administrativos opcionales, con rutas relativas. | `stata/01_data_raw_to_stata/01_enaho_all_vars_and_years.do`; `stata/01_data_raw_to_stata/04_enpove_import_clean.do`; `stata/01_data_raw_to_stata/07_enpove_build_mdt.do` |
| Módulos ENAHO | El primer dofile procesa módulos 100, 200, 300, 400, 500 y `sumaria` por año. | `stata/01_data_raw_to_stata/01_enaho_all_vars_and_years.do` |
| Muestra y variables | El segundo dofile aplica filtros de residencia, construye resultados laborales, variables educativas, agregados y bases de pseudopanel. | `stata/01_data_raw_to_stata/02_enaho_vars_to_work_with.do` |
| Tratamiento ENPOVE | Los dofiles ENPOVE importan módulos, armonizan registros, calculan stock departamental y construyen la serie `MDT_SHARE_CAL`. | `stata/01_data_raw_to_stata/04_enpove_import_clean.do`; `stata/01_data_raw_to_stata/06_enpove_harmonize_stock.do`; `stata/01_data_raw_to_stata/07_enpove_build_mdt.do` |
| Secuencia de procesamiento | La tabla pública muestra el orden completo de ejecución. | `ANEXO1_DOFILES_TABLE.md`; `dofile_inventory.tsv` |
| Bases derivadas | El inventario identifica salidas `.dta`, tablas `.tsv`, logs y gráficos que se generan en cada etapa. | `dofile_inventory.tsv` |

## Cobertura por tipo de resultado

| Tipo de resultado | Salida esperada | Dofile público |
| --- | --- | --- |
| Estimaciones DiD principales 2015-2019 | `outputs/audit/results_informe/did_main_2015_2019.tsv` | `stata/02_results_main_2015_2019/02_estimation_main_2015_2019.do` |
| Diagnósticos event-study 2015-2019 | `outputs/audit/results_informe/event_study_2015_2019_*.tsv` | `stata/02_results_main_2015_2019/03_event_study_2015_2019.do` |
| Heterogeneidad 2015-2019 | `outputs/audit/results_informe/did_heterogeneity_2015_2019.tsv` | `stata/02_results_main_2015_2019/04_heterogeneity_subgroups_2015_2019.do` |
| Robustez 2015-2019 | `outputs/audit/results_informe/did_robustez_2015_2019.tsv` | `stata/02_results_main_2015_2019/05_robustness_2015_2019.do` |
| Gráficos principales | `outputs/figures/results_informe/*.png` | `stata/02_results_main_2015_2019/06_graphs_results_informe.do` |
| Estimaciones extendidas de anexo | `outputs/audit/guia/did_main_results.tsv` | `stata/03_results_extended_anexo/02_estimation_main_extended.do` |
| Robustez extendida | `outputs/audit/guia/did_robustness_results.tsv` | `stata/03_results_extended_anexo/03_estimation_robustness_extended.do` |
| Event-study extendido para Lima-Callao | `outputs/audit/guia/event_study_lima.tsv` | `stata/03_results_extended_anexo/04_event_study_lima_extended.do` |
| Pseudopanel educativo | `pseudopanel_educ/audit/did_pseudoEduc_results.tsv` | `stata/04_pseudopanel_educ/03_estimation_pseudoeduc.do` |
| Heterogeneidad educativa complementaria | `outputs/audit/guia/did_heterogeneity_educ.tsv` | `stata/03_results_extended_anexo/05_heterogeneity_educ_extended.do` |

## Uso recomendado en documentación pública

Use `README.md` como guía de ejecución para lectores externos.

Use `ANEXO1_DOFILES_TABLE.md` como tabla de trazabilidad si se desea añadir una tabla al anexo o al repositorio público. Esa tabla no introduce nuevos resultados; solo documenta qué script genera cada base o salida.

Use `dofile_inventory.tsv` como inventario técnico para revisión, auditoría o conversión a otros formatos.

## Límite de interpretación

La carpeta pública documenta y organiza la ejecución. La evidencia empírica surge únicamente cuando los dofiles se ejecutan con los microdatos requeridos y las salidas generadas se comparan contra los archivos oficiales de resultados.
