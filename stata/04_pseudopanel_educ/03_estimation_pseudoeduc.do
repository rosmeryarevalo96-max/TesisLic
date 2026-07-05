* -*- coding: latin1 -*-
* 9_estimation_pseudoEduc.do
* Estimaciones DiD continuas sobre el pseudo-panel educativo.

version 17.0
capture log close

global projectdir "."
global ppdir "$projectdir/pseudopanel_educ"
global pplog "$ppdir/logs"
global ppstata "$ppdir/stata"
global ppaudit "$ppdir/audit"

capture mkdir "$ppdir"
capture mkdir "$pplog"
capture mkdir "$ppstata"
capture mkdir "$ppaudit"

log using "$pplog/9_estimation_pseudoEduc.log", replace text
set more off

local panel "$ppstata/ENAHO_CS1124_pseudopanelEduc_Mdt.dta"
capture confirm file "`panel'"
if (_rc) {
    di as error "No se encontro el pseudo-panel enlazado: `panel'"
    log close
    exit 601
}

use "`panel'", clear

capture confirm variable YEAR
if (_rc) {
    di as error "La base no contiene la variable YEAR."
    log close
    exit 198
}

keep if inlist(YEAR, 2018, 2022)
capture confirm variable KEEP_CELL
if (_rc==0) keep if KEEP_CELL

encode DEPARTMENT, gen(DEPT_ID)
capture drop EDU_DPT
egen EDU_DPT = group(educ_grp DEPT_ID)

tempname handle
tempfile results
postfile `handle' str20 sample str12 outcome str15 treatment double beta double se double p_asym double nobs using `results', replace

local treat_list "MDT_SHARE_CAL MDT_SHARE_RAW MDT_CAL MDT_RAW"
local outcomes "ILA HORASTRAB ASALARIADO CONTRATO"

foreach tvar of local treat_list {
    capture confirm variable `tvar'
    if (_rc) continue
    local coefname "2022.YEAR#c.`tvar'"

    foreach yvar of local outcomes {
        capture confirm variable `yvar'
        if (_rc) continue
        capture noisily areg `yvar' c.`tvar'##i.YEAR, absorb(EDU_DPT) vce(cluster EDU_DPT)
        if (_rc==0) {
            scalar beta = .
            scalar se = .
            scalar p_asym = .
            capture scalar beta = _b[`coefname']
            if (_rc==0) {
                capture scalar se = _se[`coefname']
                if (_rc==0 & se > 0) scalar p_asym = 2 * ttail(e(df_r), abs(beta / se))
            }
            scalar nobs = e(N)
            local b = beta
            local s = se
            local p = p_asym
            local n = nobs
            post `handle' ("overall") ("`yvar'") ("`tvar'") (`b') (`s') (`p') (`n')
        }
    }

    forvalues g = 1/3 {
        foreach yvar of local outcomes {
            capture confirm variable `yvar'
            if (_rc) continue
            capture noisily areg `yvar' c.`tvar'##i.YEAR if educ_grp==`g', absorb(DEPT_ID) vce(cluster DEPT_ID)
            if (_rc==0) {
                scalar beta = .
                scalar se = .
                scalar p_asym = .
                capture scalar beta = _b[`coefname']
                if (_rc==0) {
                    capture scalar se = _se[`coefname']
                    if (_rc==0 & se > 0) scalar p_asym = 2 * ttail(e(df_r), abs(beta / se))
                }
                scalar nobs = e(N)
                local sample_name = "educ`g'"
                local b = beta
                local s = se
                local p = p_asym
                local n = nobs
                post `handle' ("`sample_name'") ("`yvar'") ("`tvar'") (`b') (`s') (`p') (`n')
            }
        }
    }
}

postclose `handle'
use `results', clear
export delimited using "$ppaudit/did_pseudoEduc_results.tsv", replace delimiter(tab)
save "$ppaudit/did_pseudoEduc_results.dta", replace

log close
