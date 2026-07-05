* -*- coding: latin1 -*-
* 8_estimation_robustness.do
* Robusteces: (1) pseudopanel bound inferior, (2) corte transversal 2022.

version 17.0
capture log close

global projectdir "."
cd "$projectdir"

capture mkdir "$projectdir/outputs"
capture mkdir "$projectdir/outputs/audit"
capture mkdir "$projectdir/outputs/audit/guia"

log using "$projectdir/outputs/audit/guia/estimation_robustness.log", replace text
set more off

capture which reghdfe
if (_rc) {
    di as error "reghdfe no esta instalado. Ejecuta: ssc install reghdfe"
    log close
    exit 499
}

capture which boottest
if (_rc) {
    di as error "boottest no esta instalado. Ejecuta: ssc install boottest"
    log close
    exit 499
}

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
        if ("`cand'" == "") exit
        if ("`cand'" == "`target'") continue
        capture confirm variable `cand'
        if (_rc == 0) {
            rename `cand' `target'
            exit
        }
    }
end

tempname handle
tempfile results
postfile `handle' str20 especificacion double beta double se double p_asym double p_wild using `results', replace

*---------------------------------------------------------------------
* Robustez 1: pseudopanel (DiD continuo con interaccion)
*---------------------------------------------------------------------
use "$projectdir/outputs/stata/ENAHO_CS1124_pseudopanel_Mdt.dta", clear
rename_upper
rename_first, target(YEAR) candidates("YEAR ANHO")
rename_first, target(DEPARTMENT) candidates("DEPARTMENT")
rename_first, target(MDT_SHARE_CAL) candidates("MDT_SHARE_CAL")
rename_first, target(ILA) candidates("ILA")
rename_first, target(COHORT5) candidates("COHORT5 COHORT_5")
rename_first, target(KEEP_CELL) candidates("KEEP_CELL")

keep if inrange(YEAR, 2011, 2024)
capture confirm variable KEEP_CELL
if (_rc == 0) keep if KEEP_CELL == 1
drop if missing(MDT_SHARE_CAL) | missing(ILA)

encode DEPARTMENT, gen(DEPT_ID)
egen COHORT_DPTO = group(COHORT5 DEPT_ID)

reghdfe ILA MDT_SHARE_CAL, absorb(COHORT_DPTO YEAR) vce(cluster COHORT_DPTO)
estimates store pseudo_bound
capture scalar beta = _b[MDT_SHARE_CAL]
if (_rc) scalar beta = .
capture scalar se = _se[MDT_SHARE_CAL]
if (_rc) scalar se = .
scalar p_asym = .
if (beta < . & se < . & se > 0) scalar p_asym = 2 * ttail(e(df_r), abs(beta / se))
scalar p_wild = .
post `handle' ("pseudo_panel_inter") (beta) (se) (p_asym) (p_wild)

*---------------------------------------------------------------------
* Robustez 2: Corte transversal 2022 (variacion continua)
*---------------------------------------------------------------------
use "$projectdir/outputs/stata/ENAHO_CS1124_dep_agg_Mdt.dta", clear
rename_upper
rename_first, target(YEAR) candidates("YEAR ANHO")
rename_first, target(DEPARTMENT) candidates("DEPARTMENT")
rename_first, target(MDT_SHARE_CAL) candidates("MDT_SHARE_CAL")
rename_first, target(ILA) candidates("ILA")
rename_first, target(HORASTRAB) candidates("HORASTRAB")
rename_first, target(EDAD) candidates("EDAD")
rename_first, target(ASALARIADO) candidates("ASALARIADO")
rename_first, target(CONTRATO) candidates("CONTRATO")
rename_first, target(MDT_SOURCE) candidates("MDT_SOURCE")

keep if YEAR == 2022
capture confirm variable MDT_SOURCE
if (_rc == 0) keep if MDT_SOURCE == "observado"
drop if missing(MDT_SHARE_CAL) | missing(ILA)

regress ILA MDT_SHARE_CAL HORASTRAB EDAD ASALARIADO CONTRATO, vce(robust)
estimates store cross_2022
scalar beta = _b[MDT_SHARE_CAL]
scalar se = _se[MDT_SHARE_CAL]
scalar p_asym = 2 * ttail(e(df_r), abs(beta / se))
scalar p_wild = .
post `handle' ("cross_2022") (beta) (se) (p_asym) (p_wild)

postclose `handle'
use `results', clear
export delimited using "$projectdir/outputs/audit/guia/did_robustness_results.tsv", replace delimiter(tab)
save "$projectdir/outputs/audit/guia/did_robustness_results.dta", replace

log close
