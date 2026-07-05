* -*- coding: latin1 -*-
* 9_event_study_lima.do
* Event-study (tratamiento binario Lima) para diagnosticar tendencias paralelas.

version 17.0
capture log close

global projectdir "."
cd "$projectdir"

capture mkdir "$projectdir/outputs/audit/guia"
log using "$projectdir/outputs/audit/guia/event_study_lima.log", replace text

set more off

use "$projectdir/outputs/stata/ENAHO_CS1124_dep_agg_Mdt.dta", clear
rename YEAR year

keep if OBSERVED_BOTH == 1
keep if inrange(year, 2011, 2022)

gen byte treated = (DEPARTMENT == "LIMA-CALLAO")
label var treated "Indicador Lima-Callao"

gen rel_year = year - 2018
keep if inrange(rel_year, -6, 4)
label var rel_year "Anos respecto al choque 2018"

gen rel_idx = rel_year + 7
label define rel_lab ///
    1 "-6" 2 "-5" 3 "-4" 4 "-3" 5 "-2" 6 "-1" 7 "0" 8 "1" 9 "2" 10 "3" 11 "4"
label values rel_idx rel_lab
fvset base 6 rel_idx

encode DEPARTMENT, gen(DEPT_ID)

reghdfe ILA i.rel_idx##i.treated, absorb(DEPT_ID year) vce(cluster DEPT_ID)
estimates store event_lima

tempfile results
capture postutil clear
postfile handle double rel_year double coef double se double t_stat double p_value using `results'

local rel_list "-6 -5 -4 -3 -2 0 1 2 3 4"
foreach r of local rel_list {
    local idx = `r' + 7
    local coefname "`idx'.rel_idx#1.treated"
    capture scalar bval = _b[`coefname']
    if (!_rc) {
        scalar seval = _se[`coefname']
        scalar tval = bval / seval
        scalar pval = 2 * ttail(e(df_r), abs(tval))
        post handle (`r') (bval) (seval) (tval) (pval)
    }
}
postclose handle

use `results', clear
sort rel_year
save "$projectdir/outputs/audit/guia/event_study_lima.dta", replace
export delimited using "$projectdir/outputs/audit/guia/event_study_lima.tsv", replace delimiter(tab)

log close
