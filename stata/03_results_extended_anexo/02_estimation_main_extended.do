* -*- coding: latin1 -*-
* 7_estimation_main.do
* Especificacion principal (DiD N=4) y sensibilidad sin Lima-Callao.

version 17.0
capture log close

global projectdir "."
cd "$projectdir"

capture mkdir "$projectdir/outputs"
capture mkdir "$projectdir/outputs/audit"
capture mkdir "$projectdir/outputs/audit/guia"

log using "$projectdir/outputs/audit/guia/estimation_main.log", replace text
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

use "$projectdir/outputs/stata/ENAHO_CS1124_dep_agg_Mdt.dta", clear
rename_upper
rename_first, target(YEAR) candidates("YEAR ANHO")
rename_first, target(DEPARTMENT) candidates("DEPARTMENT")
rename_first, target(MDT_SHARE_CAL) candidates("MDT_SHARE_CAL")
rename_first, target(ILA) candidates("ILA")

capture confirm variable OBSERVED_BOTH
if (_rc) {
    di as error "OBSERVED_BOTH no esta disponible. Ejecuta 4_enpove_mdt.do nuevamente."
    log close
    exit 498
}

keep if inrange(YEAR, 2011, 2024)
keep if OBSERVED_BOTH == 1
drop if missing(MDT_SHARE_CAL) | missing(ILA)

encode DEPARTMENT, gen(DEPT_ID)
label var DEPT_ID "Identificador departamental"

tempname handle
tempfile results
postfile `handle' str40 especificacion double beta double se double p_asym double p_wild using `results', replace

reghdfe ILA MDT_SHARE_CAL i.YEAR, absorb(DEPT_ID) vce(cluster DEPT_ID)
estimates store did_main
scalar beta = _b[MDT_SHARE_CAL]
scalar se = _se[MDT_SHARE_CAL]
scalar p_asym = 2 * ttail(e(df_r), abs(beta / se))
boottest MDT_SHARE_CAL, cluster(DEPT_ID) weight(webb) reps(9999) seed(123456)
scalar p_wild = r(p)
post `handle' ("principal") (beta) (se) (p_asym) (p_wild)

reghdfe ILA MDT_SHARE_CAL i.YEAR if DEPARTMENT != "LIMA-CALLAO", absorb(DEPT_ID) vce(cluster DEPT_ID)
estimates store did_no_lima
scalar beta = _b[MDT_SHARE_CAL]
scalar se = _se[MDT_SHARE_CAL]
scalar p_asym = 2 * ttail(e(df_r), abs(beta / se))
boottest MDT_SHARE_CAL, cluster(DEPT_ID) weight(webb) reps(9999) seed(123456)
scalar p_wild = r(p)
post `handle' ("sin_Lima") (beta) (se) (p_asym) (p_wild)

*---------------------------------------------------------------------
* Variante 2: Recortar a 2011-2022 (excluye extrapolados)
*---------------------------------------------------------------------
preserve
    keep if inrange(YEAR, 2011, 2022)

    reghdfe ILA MDT_SHARE_CAL i.YEAR, absorb(DEPT_ID) vce(cluster DEPT_ID)
    estimates store did_main_1122
    scalar beta = _b[MDT_SHARE_CAL]
    scalar se = _se[MDT_SHARE_CAL]
    scalar p_asym = 2 * ttail(e(df_r), abs(beta / se))
    boottest MDT_SHARE_CAL, cluster(DEPT_ID) weight(webb) reps(9999) seed(654321)
    scalar p_wild = r(p)
    post `handle' ("principal_1122") (beta) (se) (p_asym) (p_wild)

    reghdfe ILA MDT_SHARE_CAL i.YEAR if DEPARTMENT != "LIMA-CALLAO", absorb(DEPT_ID) vce(cluster DEPT_ID)
    estimates store did_no_lima_1122
    scalar beta = _b[MDT_SHARE_CAL]
    scalar se = _se[MDT_SHARE_CAL]
    scalar p_asym = 2 * ttail(e(df_r), abs(beta / se))
    boottest MDT_SHARE_CAL, cluster(DEPT_ID) weight(webb) reps(9999) seed(654321)
    scalar p_wild = r(p)
    post `handle' ("sin_Lima_1122") (beta) (se) (p_asym) (p_wild)
restore

*---------------------------------------------------------------------
* Variante 3: 2011-2022 con dummy COVID y tendencias por departamento
*---------------------------------------------------------------------
preserve
    keep if inrange(YEAR, 2011, 2022)
    gen byte COVID = inlist(YEAR, 2020, 2021)

    reghdfe ILA c.MDT_SHARE_CAL##i.COVID i.YEAR c.YEAR#i.DEPT_ID, ///
        absorb(DEPT_ID) vce(cluster DEPT_ID)
    estimates store did_main_covidtrend
    scalar beta = _b[MDT_SHARE_CAL]
    scalar se = _se[MDT_SHARE_CAL]
    scalar p_asym = 2 * ttail(e(df_r), abs(beta / se))
    boottest MDT_SHARE_CAL, cluster(DEPT_ID) weight(webb) reps(9999) seed(987654)
    scalar p_wild = r(p)
    post `handle' ("principal_covid_trend") (beta) (se) (p_asym) (p_wild)

    capture scalar beta_ct = _b[1.COVID#c.MDT_SHARE_CAL]
    if (_rc == 0) {
        scalar se_ct = _se[1.COVID#c.MDT_SHARE_CAL]
        scalar p_asym_ct = 2 * ttail(e(df_r), abs(beta_ct / se_ct))
        boottest 1.COVID#c.MDT_SHARE_CAL, cluster(DEPT_ID) weight(webb) reps(9999) seed(987654)
        scalar p_wild_ct = r(p)
        post `handle' ("principal_covid_trend_COVID_effect") (beta_ct) (se_ct) (p_asym_ct) (p_wild_ct)
    }

    reghdfe ILA c.MDT_SHARE_CAL##i.COVID i.YEAR c.YEAR#i.DEPT_ID ///
        if DEPARTMENT != "LIMA-CALLAO", absorb(DEPT_ID) vce(cluster DEPT_ID)
    estimates store did_no_lima_covidtrend
    scalar beta = _b[MDT_SHARE_CAL]
    scalar se = _se[MDT_SHARE_CAL]
    scalar p_asym = 2 * ttail(e(df_r), abs(beta / se))
    boottest MDT_SHARE_CAL, cluster(DEPT_ID) weight(webb) reps(9999) seed(192837)
    scalar p_wild = r(p)
    post `handle' ("sin_Lima_covid_trend") (beta) (se) (p_asym) (p_wild)

    capture scalar beta_ct = _b[1.COVID#c.MDT_SHARE_CAL]
    if (_rc == 0) {
        scalar se_ct = _se[1.COVID#c.MDT_SHARE_CAL]
        scalar p_asym_ct = 2 * ttail(e(df_r), abs(beta_ct / se_ct))
        boottest 1.COVID#c.MDT_SHARE_CAL, cluster(DEPT_ID) weight(webb) reps(9999) seed(192837)
        scalar p_wild_ct = r(p)
        post `handle' ("sin_Lima_covid_trend_COVID_effect") (beta_ct) (se_ct) (p_asym_ct) (p_wild_ct)
    }
restore

postclose `handle'
use `results', clear
export delimited using "$projectdir/outputs/audit/guia/did_main_results.tsv", replace delimiter(tab)
save "$projectdir/outputs/audit/guia/did_main_results.dta", replace

log close
