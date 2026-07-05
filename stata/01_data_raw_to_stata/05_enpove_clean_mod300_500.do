* -*- coding: latin1 -*-
* 2_enpove_mod300_500.do
* Limpieza y armonizacion basica de los modulos 300 (migracion) y 500 (educacion)
* de ENPOVE 2018 y 2022, preparando identificadores consistentes para etapais posteriores.

version 17.0
capture log close

global projectdir "."
cd "$projectdir"

capture mkdir "$projectdir/outputs"
capture mkdir "$projectdir/outputs/audit"
capture mkdir "$projectdir/outputs/audit/guia"
capture mkdir "$projectdir/outputs/stata"

log using "$projectdir/outputs/audit/guia/enpove_mod300_500.log", replace text

set more off

global outdata "$projectdir/outputs/stata/enpove"
capture mkdir "$outdata"

*---------------------------------------------------------------------
* Utilitarios
*---------------------------------------------------------------------
capture program drop rename_upper
program define rename_upper
    syntax
    capture noisily rename *, upper
end

capture program drop rename_first
program define rename_first
    syntax , TARGET(string) CANDIDATES(string)

    capture confirm variable `target'
    if (_rc == 0) exit

    local list "`candidates'"
    while "`list'" != "" {
        gettoken cand list : list
        if "`cand'" == "" exit
        if "`cand'" == "`target'" continue
        capture confirm variable `cand'
        if (_rc == 0) {
            rename `cand' `target'
            exit
        }
    }
end

capture program drop armonizar_ids
program define armonizar_ids, rclass
    syntax

    local bom = uchar(65279)

    rename_first, target(CCDD) candidates("`bom'CCDD CCDD")

    rename_first, target(CONGLOMERADO) candidates("CONGLOMERADO CONGLOMERA")
    capture confirm variable CONGLOMERADO
    if (_rc != 0) {
        di as error "No se encontro CONGLOMERADO tras los intentos de renombrar."
        exit 111
    }

    rename_first, target(VIVIENDA) candidates("VIVIENDA vivienda")
    capture confirm variable VIVIENDA
    if (_rc != 0) {
        di as error "No se encontro VIVIENDA tras los intentos de renombrar."
        exit 111
    }

    rename_first, target(THOGAR) candidates("THOGAR HOGAR")
    capture confirm variable THOGAR
    if (_rc != 0) egen long THOGAR = group(CONGLOMERADO VIVIENDA), label

    rename_first, target(NHOGAR) candidates("NHOGAR nhogar")
    capture confirm variable NHOGAR
    if (_rc != 0) gen NHOGAR = .

    rename_first, target(P200_N) candidates("P200_N P200 CODPERSO CODIGO_PER CODIGO_PERSONA")
    capture confirm variable P200_N
    if (_rc != 0) egen long P200_N = group(CONGLOMERADO VIVIENDA THOGAR), label

    capture confirm variable WEIGHT
    if (_rc != 0) {
        capture confirm numeric variable FACTOR_DE
        if (_rc == 0) gen double WEIGHT = FACTOR_DE
        else {
            capture confirm numeric variable FACTORFINAL
            if (_rc == 0) gen double WEIGHT = FACTORFINAL
        }
    }
    capture confirm variable WEIGHT
    if (_rc != 0) {
        di as error "No se pudo crear el peso WEIGHT."
        exit 111
    }

    label var CONGLOMERADO "Conglomerado ENPOVE"
    label var VIVIENDA     "Codigo vivienda"
    label var THOGAR       "Identificador hogar"
    label var NHOGAR       "Numero hogar en vivienda"
    label var P200_N       "Identificador persona"
    label var WEIGHT       "Factor de expansion ENPOVE"
end

*---------------------------------------------------------------------
*  A. Modulo 300 - Migracion
*---------------------------------------------------------------------
foreach year in 2018 2022 {
    if `year' == 2018 local raw "$outdata/enpove2018_cap300.dta"
    if `year' == 2022 local raw "$outdata/enpove2022_cap300.dta"
    use "`raw'", clear

    local bom = uchar(65279)

    rename_upper

    rename_first, target(DEPT_SOURCE) candidates("DEPARTAMENTO departamento NOMBDEPA nombdepa `bom'NOMBDEPA `bom'nombdepa")
    capture confirm variable DEPT_SOURCE
    if (_rc != 0) {
        di as error "No se encontro variable departamental en modulo 300 (year `year')."
        exit 111
    }

    rename_first, target(P303_M) candidates("P303_M P303_MES p303_m p303_mes")
    rename_first, target(P303_A) candidates("P303_A P303_ANIO p303_a p303_anio")
    rename_first, target(P307_A) candidates("P307_A P307A p307_a p307a")
    rename_first, target(P309_TRANSP) candidates("P309_TRANSP P309TRANSP p309_transp p309transp")
    rename_first, target(P309_1) candidates("P309_1 p309_1 P3091 p3091")

    gen YEAR = `year'
    gen DEPARTMENT = upper(DEPT_SOURCE)

    armonizar_ids
    rename_upper

    compress
    order YEAR DEPARTMENT CONGLOMERADO VIVIENDA THOGAR NHOGAR P200_N WEIGHT, first
    sort YEAR DEPARTMENT CONGLOMERADO VIVIENDA THOGAR P200_N

    save "$outdata/enpove`year'_cap300_limpio.dta", replace
}

*---------------------------------------------------------------------
*  B. Modulo 500 - Educacion
*---------------------------------------------------------------------
foreach year in 2018 2022 {
    if `year' == 2018 local raw "$outdata/enpove2018_cap500.dta"
    if `year' == 2022 local raw "$outdata/enpove2022_cap500.dta"
    use "`raw'", clear

    local bom = uchar(65279)

    rename_upper

    rename_first, target(DEPT_SOURCE) candidates("DEPARTAMENTO departamento NOMBDEPA nombdepa `bom'NOMBDEPA `bom'nombdepa")
    capture confirm variable DEPT_SOURCE
    if (_rc != 0) {
        di as error "No se encontro variable departamental en modulo 500 (year `year')."
        exit 111
    }

    rename_first, target(P501) candidates("P501 P501A P501B p501 p501a p501b")
    rename_first, target(P503) candidates("P503 p503")
    rename_first, target(P504_1) candidates("P504_1 p504_1")
    rename_first, target(P504_2) candidates("P504_2 p504_2")
    rename_first, target(P504_3) candidates("P504_3 p504_3")
    rename_first, target(P504_4) candidates("P504_4 p504_4")
    rename_first, target(P505) candidates("P505 p505")

    gen YEAR = `year'
    gen DEPARTMENT = upper(DEPT_SOURCE)

    armonizar_ids
    rename_upper

    compress
    order YEAR DEPARTMENT CONGLOMERADO VIVIENDA THOGAR NHOGAR P200_N WEIGHT, first
    sort YEAR DEPARTMENT CONGLOMERADO VIVIENDA THOGAR P200_N

    save "$outdata/enpove`year'_cap500_limpio.dta", replace
}

log close
