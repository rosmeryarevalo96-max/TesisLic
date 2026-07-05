* -*- coding: latin1 -*-
* 3_enpove_harmonize.do
* Consolida ENPOVE 2018/2022 (modulo 200) para generar el stock departamental.

version 17.0
capture log close

global projectdir "."
cd "$projectdir"

capture mkdir "$projectdir/outputs"
capture mkdir "$projectdir/outputs/audit"
capture mkdir "$projectdir/outputs/audit/guia"
capture mkdir "$projectdir/outputs/stata"

log using "$projectdir/outputs/audit/guia/enpove_harmonize.log", replace text

set more off

global outdata "$projectdir/outputs/stata/enpove"

*---------------------------------------------------------------------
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

capture program drop preparar_cap200
program define preparar_cap200
    syntax , YEAR(integer)

    local bom = uchar(65279)

    rename_first, target(DEPARTMENT) candidates("DEPARTMENT department Departamento departamento `bom'DEPARTAMENTO `bom'departamento NOMBDEPA nombdepa `bom'NOMBDEPA `bom'nombdepa")
    capture confirm variable DEPARTMENT
    if (_rc != 0) {
        di as error "No se encontro columna departamental en modulo 200 (year `year')."
        exit 111
    }
    replace DEPARTMENT = upper(trim(DEPARTMENT))

    rename_first, target(WEIGHT) candidates("WEIGHT weight WEIGHT`year' weight`year' WEIGHT2018 WEIGHT2022 weight2018 weight2022 FACTOR_DE factor_de FACTORFINAL factorfinal")
    capture confirm variable WEIGHT
    if (_rc != 0) {
        di as error "No se encontro peso en modulo 200 (year `year')."
        exit 111
    }

    capture confirm numeric variable WEIGHT
    if (_rc != 0) destring WEIGHT, replace force

    gen YEAR = `year'
    keep YEAR DEPARTMENT WEIGHT
    sort YEAR DEPARTMENT
end

*---------------------------------------------------------------------
* Procesar 2018
*---------------------------------------------------------------------
use "$outdata/enpove2018_cap200_limpio.dta", clear
preparar_cap200, year(2018)
tempfile cap2018
save `cap2018', replace

*---------------------------------------------------------------------
* Procesar 2022
*---------------------------------------------------------------------
use "$outdata/enpove2022_cap200_limpio.dta", clear
preparar_cap200, year(2022)
tempfile cap2022
save `cap2022', replace

*---------------------------------------------------------------------
* Apilar y armonizar geografia
*---------------------------------------------------------------------
use `cap2018', clear
append using `cap2022'

replace DEPARTMENT = subinstr(DEPARTMENT, "-", " ", .)
replace DEPARTMENT = upper(trim(DEPARTMENT))
replace DEPARTMENT = "LIMA-CALLAO" if inlist(DEPARTMENT, "LIMA", "CALLAO", "LIMA-CALLAO", "LIMA CALLAO")

*---------------------------------------------------------------------
* Colapsar stock total
*---------------------------------------------------------------------
collapse (sum) WEIGHT, by(DEPARTMENT YEAR)
sort DEPARTMENT YEAR

save "$outdata/enpove_stock_by_depto.dta", replace
export delimited using "$projectdir/outputs/audit/guia/enpove_stock_by_depto.tsv", ///
    replace delimiter(tab)

log close
