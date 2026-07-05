* -*- coding: latin1 -*-
* 04_heterogeneity_subgrupos_2015_2019.do
* Heterogeneidad por genero, edad y educacion (A).

version 17.0
capture log close

global projectdir "."
cd "$projectdir"

capture mkdir "$projectdir/outputs/audit/results_informe"
log using "$projectdir/outputs/audit/results_informe/heterogeneity_2015_2019.log", replace text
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
rename_first, target(MDT_SHARE_CAL) candidates("MDT_SHARE_CAL")

keep if inrange(YEAR, 2015, 2019)
keep if inrange(EDAD, 15, 64)

capture confirm variable OBSERVED_BOTH
if (_rc == 0) keep if OBSERVED_BOTH == 1

* Asegurar subgrupos si no existen
capture confirm variable FEMALE
if (_rc) gen byte FEMALE = (SEXO == 1) if !missing(SEXO)

capture confirm variable ADULT45
if (_rc) gen byte ADULT45 = (EDAD >= 45) if !missing(EDAD)

capture confirm variable EDUC_GRP
if (_rc) {
    gen byte EDUC_GRP = .
    replace EDUC_GRP = 1 if EDUC <= 11 & !missing(EDUC)
    replace EDUC_GRP = 2 if EDUC >= 12 & EDUC <= 15
    replace EDUC_GRP = 3 if EDUC >= 16 & EDUC < .
}

label define EDUC_GRP 1 "baja" 2 "media" 3 "alta", modify
label values EDUC_GRP EDUC_GRP

local outcomes "HORASTRAB OCUPADO PEA ILA LN_ILA"

tempname handle
tempfile results
postfile `handle' str20 outcome str20 grupo_tipo str30 grupo double beta double se double p_asym double p_wild long N using `results', replace

foreach y of local outcomes {
    * -------- Genero --------
    foreach g in 0 1 {
        preserve
            if inlist("`y'", "HORASTRAB", "ILA", "LN_ILA") keep if OCUPADO == 1
            keep if FEMALE == `g'
            drop if missing(`y') | missing(MDT_SHARE_CAL)
            if (_N == 0) {
                post `handle' ("`y'") ("genero") ("sexo_`g'") (.) (.) (.) (.) (0)
                restore
                continue
            }
            reghdfe `y' MDT_SHARE_CAL i.YEAR [aw=FACTOR07], absorb(DPTO) vce(cluster DPTO)
            scalar beta = _b[MDT_SHARE_CAL]
            scalar se = _se[MDT_SHARE_CAL]
            scalar p_asym = 2 * ttail(e(df_r), abs(beta / se))
            boottest MDT_SHARE_CAL, cluster(DPTO) weight(webb) reps(9999) seed(13579)
            scalar p_wild = r(p)
            post `handle' ("`y'") ("genero") ("sexo_`g'") (beta) (se) (p_asym) (p_wild) (e(N))
        restore
    }

    * -------- Edad --------
    foreach g in 0 1 {
        preserve
            if inlist("`y'", "HORASTRAB", "ILA", "LN_ILA") keep if OCUPADO == 1
            keep if ADULT45 == `g'
            drop if missing(`y') | missing(MDT_SHARE_CAL)
            if (_N == 0) {
                post `handle' ("`y'") ("edad") ("adult45_`g'") (.) (.) (.) (.) (0)
                restore
                continue
            }
            reghdfe `y' MDT_SHARE_CAL i.YEAR [aw=FACTOR07], absorb(DPTO) vce(cluster DPTO)
            scalar beta = _b[MDT_SHARE_CAL]
            scalar se = _se[MDT_SHARE_CAL]
            scalar p_asym = 2 * ttail(e(df_r), abs(beta / se))
            boottest MDT_SHARE_CAL, cluster(DPTO) weight(webb) reps(9999) seed(24680)
            scalar p_wild = r(p)
            post `handle' ("`y'") ("edad") ("adult45_`g'") (beta) (se) (p_asym) (p_wild) (e(N))
        restore
    }

    * -------- Educacion --------
    foreach g in 1 2 3 {
        preserve
            if inlist("`y'", "HORASTRAB", "ILA", "LN_ILA") keep if OCUPADO == 1
            keep if EDUC_GRP == `g'
            drop if missing(`y') | missing(MDT_SHARE_CAL)
            if (_N == 0) {
                post `handle' ("`y'") ("educacion") ("educ_`g'") (.) (.) (.) (.) (0)
                restore
                continue
            }
            reghdfe `y' MDT_SHARE_CAL i.YEAR [aw=FACTOR07], absorb(DPTO) vce(cluster DPTO)
            scalar beta = _b[MDT_SHARE_CAL]
            scalar se = _se[MDT_SHARE_CAL]
            scalar p_asym = 2 * ttail(e(df_r), abs(beta / se))
            boottest MDT_SHARE_CAL, cluster(DPTO) weight(webb) reps(9999) seed(11223)
            scalar p_wild = r(p)
            post `handle' ("`y'") ("educacion") ("educ_`g'") (beta) (se) (p_asym) (p_wild) (e(N))
        restore
    }
}

postclose `handle'
use `results', clear
export delimited using "$projectdir/outputs/audit/results_informe/did_heterogeneity_2015_2019.tsv", replace delimiter(tab)
save "$projectdir/outputs/audit/results_informe/did_heterogeneity_2015_2019.dta", replace

log close