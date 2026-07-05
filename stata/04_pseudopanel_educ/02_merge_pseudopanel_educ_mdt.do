* -*- coding: latin1 -*-
* 5b_enpove_merge_enaho_educ.do
* Enlaza el pseudo-panel educativo con la serie M_{d,t}.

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

log using "$pplog/5b_enpove_merge_enaho_educ.log", replace text
set more off

local panel "$ppstata/ENAHO_CS1124_pseudopanelEduc.dta"
local treatment "$projectdir/outputs/stata/enpove/enpove_Mdt_department_year_interpolated.dta"

foreach f in "`panel'" "`treatment'" {
    capture confirm file "`f'"
    if (_rc) {
        di as error "No se encontro el archivo requerido: `f'"
        log close
        exit 601
    }
}

use "`panel'", clear
capture confirm variable YEAR
if (_rc) gen YEAR = anho
capture confirm variable DEPARTMENT
if (_rc) {
    di as error "El pseudo-panel no tiene la variable DEPARTMENT."
    log close
    exit 198
}
replace DEPARTMENT = upper(trim(DEPARTMENT))

merge m:1 DEPARTMENT YEAR using "`treatment'", keep(match master) nogen

save "$ppstata/ENAHO_CS1124_pseudopanelEduc_Mdt.dta", replace
export delimited using "$ppaudit/pseudopanelEduc_Mdt.tsv", replace delimiter(tab)

log close
