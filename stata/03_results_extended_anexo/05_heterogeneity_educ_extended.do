* -*- coding: latin1 -*-
* 10_heterogeneity_educ.do
* Estima DiD continuo por estratos educativos (baja / media / alta).

version 17.0
capture log close

global projectdir "."
cd "$projectdir"

capture mkdir "$projectdir/outputs/audit/guia"
log using "$projectdir/outputs/audit/guia/heterogeneity_educ.log", replace text
set more off

capture which reghdfe
if (_rc) {
    di as error "Instala reghdfe (ssc install reghdfe)."
    exit 499
}

capture which boottest
if (_rc) {
    di as error "Instala boottest (ssc install boottest)."
    exit 499
}

use "$projectdir/pseudopanel_educ/stata/ENAHO_CS1124_pseudopanelEduc_Mdt.dta", clear

keep if inrange(YEAR, 2011, 2022)
capture confirm variable KEEP_CELL
if (_rc == 0) keep if KEEP_CELL == 1
encode DEPARTMENT, gen(DEPT_ID)

levelsof educ_grp, local(groups)

tempname handle
tempfile results
postfile `handle' str20 grupo double beta double se double p_asym double p_wild using `results', replace

foreach g of local groups {
    preserve
        keep if educ_grp == `g'
        drop if missing(MDT_SHARE_CAL) | missing(ILA)
        if (_N == 0) continue

        reghdfe ILA MDT_SHARE_CAL i.YEAR, absorb(DEPT_ID) vce(cluster DEPT_ID)
        scalar beta = _b[MDT_SHARE_CAL]
        scalar se = _se[MDT_SHARE_CAL]
        scalar p_asym = 2 * ttail(e(df_r), abs(beta / se))
        boottest MDT_SHARE_CAL, cluster(DEPT_ID) weight(webb) reps(9999) seed(13579)
        scalar p_wild = r(p)
        local label : label (educ_grp) `g'
        post `handle' ("`label'") (beta) (se) (p_asym) (p_wild)
    restore
}

postclose `handle'
use `results', clear
save "$projectdir/outputs/audit/guia/did_heterogeneity_educ.dta", replace
export delimited using "$projectdir/outputs/audit/guia/did_heterogeneity_educ.tsv", replace delimiter(tab)

log close
