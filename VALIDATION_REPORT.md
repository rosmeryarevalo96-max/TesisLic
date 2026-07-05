# Reporte de validación del paquete público

Fecha: 2026-07-05

## Alcance

Este reporte cubre únicamente la carpeta pública de dofiles. Verifica organización, portabilidad estática y diseño por etapas para que un lector pueda ejecutar los scripts en cualquier computadora con Stata y con los datos de encuesta ubicados en rutas relativas.

No afirma que las etapas pesadas de construcción de datos y estimación hayan sido ejecutadas de inicio a fin en esta revisión.

## Contexto de tesis

- Tesis: "Migración venezolana y oferta laboral: un estudio cuasi causal para el Perú desde 2015-2019".
- Autora: Br. Rosmery Arévalo Villegas.
- Institución: Universidad Nacional de Piura, Facultad de Economía, Escuela Profesional de Economía.
- Fuentes empíricas requeridas: ENAHO 2011-2024 y ENPOVE 2018/2022; deflactores ENAHO e insumo administrativo migratorio son complementarios según disponibilidad.
- Periodo principal reproducido para resultados de tesis: 2015-2019.

## Contenido validado

- 22 dofiles Stata:
  - 21 dofiles de procesamiento, estimación o gráficos.
  - 1 corredor maestro por etapas.
- 1 inventario operativo de dofiles.
- 1 tabla de trazabilidad para anexo.
- 1 nota de cobertura del anexo.
- 1 manifiesto SHA256.
- 1 verificador estático del paquete.
- 1 README con instrucciones de datos, ejecución y requisitos.
- 1 archivo `.gitignore` para excluir datos crudos y salidas generadas.

## Chequeos aprobados

El paquete fue revisado para detectar:

- rutas absolutas locales;
- nombres de usuario, máquina o espacio privado;
- referencias de procedencia no públicas;
- caracteres no ASCII en dofiles, PowerShell y tablas técnicas;
- barras invertidas dentro de dofiles Stata;
- dofiles heredados, temporales o de descarte;
- consistencia básica de la tabla pública de trazabilidad.

Resultado: no quedaron coincidencias luego de la limpieza.

El verificador se ejecuta con:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File checks/validate_public_package.ps1
```

Resultado esperado:

```text
PASS paquete publico
```

## Mapa de ejecución

Los dofiles están organizados en seis etapas:

1. `data_enaho`: construye la base analítica ENAHO desde módulos crudos 2011-2024.
2. `data_enpove`: importa ENPOVE, construye stock departamental migratorio y genera la serie `MDT_SHARE_CAL`.
3. `main_2015_2019`: reproduce los resultados principales de tesis para 2015-2019.
4. `figures_main`: genera gráficos desde las tablas principales.
5. `extended_anexo`: produce resultados extendidos y complementarios para anexo.
6. `pseudopanel_educ`: construye y estima ejercicios complementarios de pseudopanel educativo.

## Datos externos necesarios

Para una reproducción completa, el lector debe proveer:

- ENAHO 2011-2024 en `enaho/{año}/`;
- ENPOVE 2018 en `enaho/ENPOVE_2018/`;
- ENPOVE 2022 en `enaho/ENPOVE_2022/`;
- deflactores ENAHO en `deflactores/`, si desea reproducir ingresos reales con deflactación completa;
- `inputs/external/migraciones_stock_2017_2020.csv`, si se cuenta con el insumo administrativo migratorio complementario.

Los datos no se incluyen en el paquete público.

## Correcciones de portabilidad aplicadas

- Se reemplazaron rutas absolutas por rutas relativas.
- Se normalizaron rutas Stata con separador `/`.
- Se retiraron identificadores privados de los scripts públicos.
- Se mantuvieron los dofiles y scripts de chequeo en ASCII.
- Se permitió español con tildes en la documentación Markdown pública.
- Se agregó un corredor por etapas para evitar que el lector tenga que ejecutar todo el flujo en una sola sesión.

## Estado de ejecución

La validación realizada es estática y de estructura. La reproducción numérica completa queda pendiente hasta ejecutar Stata con los microdatos y archivos externos requeridos.

Ejecución recomendada:

```stata
do stata/00_master_replicate_results.do data_enaho
do stata/00_master_replicate_results.do data_enpove
do stata/00_master_replicate_results.do main_2015_2019
```

Después de cada etapa se deben revisar los logs y las salidas generadas antes de continuar.

## Límites conocidos

- Los microdatos y deflactores no están incluidos.
- Las salidas generadas se excluyen del paquete por diseño.
- La validación del paquete no sustituye una corrida completa en Stata.
- La comparación final de resultados debe hacerse contra los archivos generados en `outputs/audit/results_informe/` para el periodo principal 2015-2019.
