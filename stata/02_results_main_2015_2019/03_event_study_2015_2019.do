* -*- coding: latin1 -*-
* 03_event_study_2015_2019.do
* Event-study 2015-2019 (tratamiento binario Lima) para pre-tendencias.

version 17.0
capture log close

global projectdir "."
cd "$projectdir"

capture mkdir "$projectdir/outputs/audit/results_informe"
log using "$projectdir/outputs/audit/results_informe/event_study_2015_2019.log", replace text

set more off

capture which reghdfe
if (_rc) {
    di as error "reghdfe no esta instalado. Ejecuta: ssc install reghdfe"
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
        if ("`cand'" == "`target'" ) continue
        capture confirm variable `cand'
        if (_rc == 0) {
            rename `cand' `target'
            exit
        }
    }
end

use "$projectdir/outputs/stata/results_informe/ENAHO_MDT_2015_2019.dta", clear
rename_upper
rename_first, target(YEAR) candidates("YEAR ANHO")
rename_first, target(DPTO) candidates("DPTO")

keep if inrange(YEAR, 2015, 2019)
keep if inrange(EDAD, 15, 64)

capture confirm variable OBSERVED_BOTH
if (_rc == 0) keep if OBSERVED_BOTH == 1

gen byte TREATED = (DPTO == 15)
label var TREATED "Indicador Lima-Callao"

gen rel_year = YEAR - 2018
keep if inrange(rel_year, -3, 1)
label var rel_year "Anio relativo a 2018"

gen rel_idx = rel_year + 4
label define rel_lab 1 "-3" 2 "-2" 3 "-1" 4 "0" 5 "1"
label values rel_idx rel_lab
fvset base 3 rel_idx

local outcomes "HORASTRAB OCUPADO ILA"

foreach y of local outcomes {
    preserve
        if inlist("`y'", "HORASTRAB", "ILA") {
            keep if OCUPADO == 1
        }
        drop if missing(`y')

        reghdfe `y' i.rel_idx##i.TREATED [aw=FACTOR07], absorb(DPTO YEAR) vce(cluster DPTO)

        tempfile results
        capture postutil clear
        postfile handle str20 outcome double rel_year double coef double se double t_stat double p_value using `results'

        local rel_list "-3 -2 0 1"
        foreach r of local rel_list {
            local idx = `r' + 4
            local coefname "`idx'.rel_idx#1.TREATED"
            capture scalar bval = _b[`coefname']
            if (!_rc) {
                scalar seval = _se[`coefname']
                scalar tval = bval / seval
                scalar pval = 2 * ttail(e(df_r), abs(tval))
                post handle ("`y'") (`r') (bval) (seval) (tval) (pval)
            }
        }
        postclose handle

        use `results', clear
        sort rel_year
        save "$projectdir/outputs/audit/results_informe/event_study_2015_2019_`y'.dta", replace
        export delimited using "$projectdir/outputs/audit/results_informe/event_study_2015_2019_`y'.tsv", replace delimiter(tab)
    restore
}

log close