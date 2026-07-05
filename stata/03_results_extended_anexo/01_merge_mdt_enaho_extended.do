* -*- coding: latin1 -*-
* 5_enpove_merge_enaho.do
* Integra M_{d,t} con los productos ENAHO (agregados departamentales y pseudo-panel).

version 17.0
capture log close

global projectdir "."
cd "$projectdir"

capture mkdir "$projectdir/outputs"
capture mkdir "$projectdir/outputs/audit"
capture mkdir "$projectdir/outputs/audit/guia"
capture mkdir "$projectdir/outputs/stata"

log using "$projectdir/outputs/audit/guia/enpove_merge_enaho.log", replace text

set more off

global outstata "$projectdir/outputs/stata"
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
        capture confirm variable `cand'
        if (_rc == 0) {
            rename `cand' `target'
            exit
        }
    }
end

capture program drop preparar_enaho_dep
program define preparar_enaho_dep
    syntax , YEARVAR(string) DEPTVAR(string)

    capture noisily rename *, upper

    rename_first, target(YEAR) candidates("`yearvar'")
    rename_first, target(DEPARTMENT) candidates("`deptvar'")

    capture confirm numeric variable YEAR
    if (_rc != 0) destring YEAR, replace force

    capture confirm numeric variable DEPARTMENT
    if (_rc == 0) {
        local lbl : value label DEPARTMENT
        if ("`lbl'" != "") {
            decode DEPARTMENT, gen(__dept)
            drop DEPARTMENT
            rename __dept DEPARTMENT
        }
        else {
            tostring DEPARTMENT, replace format(%02.0f)
        }
    }

    replace DEPARTMENT = trim(upper(DEPARTMENT))
    replace DEPARTMENT = "LIMA-CALLAO" if inlist(DEPARTMENT, "LIMA", "CALLAO", "LIMA-CALLAO", "15", "07")
end

capture program drop preparar_mdt
program define preparar_mdt
    syntax
    rename_first, target(YEAR) candidates("YEAR ANHO")
    rename_first, target(DEPARTMENT) candidates("DEPARTMENT")
    rename_first, target(MDT_RAW) candidates("MDT_RAW MIGRANTS")
    rename_first, target(MDT_CAL) candidates("MDT_CAL MIGRANTS_CALIBRATED")
    rename_first, target(POP_1564) candidates("POP_1564")

    capture confirm numeric variable YEAR
    if (_rc != 0) destring YEAR, replace force
    replace DEPARTMENT = trim(upper(DEPARTMENT))
end

*---------------------------------------------------------------------
* Merge con ENAHO agregados departamentales
*---------------------------------------------------------------------
use "$projectdir/outputs/stata/ENAHO_CS1124_dep_agg.dta", clear
preparar_enaho_dep, yearvar("ANHO") deptvar("DPTO")

tempfile enaho_dep
save `enaho_dep', replace

use "$outdata/enpove_Mdt_department_year_interpolated.dta", clear
preparar_mdt

merge 1:1 DEPARTMENT YEAR using `enaho_dep', nogen keep(match master) keepusing(*)

order YEAR DEPARTMENT MDT_RAW MDT_CAL POP_1564, first
save "$projectdir/outputs/stata/ENAHO_CS1124_dep_agg_Mdt.dta", replace
export delimited using "$projectdir/outputs/audit/guia/dep_agg_dashboard.tsv", replace delimiter(tab)

*---------------------------------------------------------------------
* Merge con ENAHO pseudo-panel
*---------------------------------------------------------------------
use "$projectdir/outputs/stata/ENAHO_CS1124_pseudopanel.dta", clear
preparar_enaho_dep, yearvar("ANHO") deptvar("DPTO")

tempfile enaho_panel
save `enaho_panel', replace

use "$outdata/enpove_Mdt_department_year_interpolated.dta", clear
preparar_mdt

merge 1:m DEPARTMENT YEAR using `enaho_panel', nogen keep(match master) keepusing(*)

order YEAR DEPARTMENT MDT_RAW MDT_CAL POP_1564, first
save "$projectdir/outputs/stata/ENAHO_CS1124_pseudopanel_Mdt.dta", replace

log close
