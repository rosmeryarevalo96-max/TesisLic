* -*- coding: latin1 -*-
* 01_merge_MDT_2015_2019.do
* Clone de 3_Merge_MDT_with_ENAHO.do, adaptado a serie interpolada 2015-2019.

version 17.0
clear all
set more off
capture log close

global projectdir "."
cd "$projectdir"

capture mkdir "$projectdir/outputs/audit/results_informe"
capture mkdir "$projectdir/outputs/stata/results_informe"

log using "$projectdir/outputs/audit/results_informe/merge_mdt_2015_2019.log", replace text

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

*------------------------------------------------------------
* 1) Cargar serie MDT interpolada (departamento x anio)
*------------------------------------------------------------
use "$projectdir/outputs/stata/enpove/enpove_Mdt_department_year_interpolated.dta", clear
rename_upper
rename_first, target(YEAR) candidates("YEAR ANHO")
rename_first, target(DEPARTMENT) candidates("DEPARTMENT")
rename_first, target(MDT_SHARE_CAL) candidates("MDT_SHARE_CAL MDT_SHARE")
rename_first, target(MDT_SHARE_RAW) candidates("MDT_SHARE_RAW")
rename_first, target(MDT_SOURCE) candidates("MDT_SOURCE")
rename_first, target(OBSERVED_BOTH) candidates("OBSERVED_BOTH")
rename_first, target(POP_1564) candidates("POP_1564")

replace DEPARTMENT = upper(DEPARTMENT)

* Mapear codigo dpto (INEI) para merge con ENAHO
gen DPTO = .
replace DPTO =  2 if DEPARTMENT == "ANCASH"
replace DPTO =  4 if DEPARTMENT == "AREQUIPA"
replace DPTO =  8 if DEPARTMENT == "CUSCO"
replace DPTO = 11 if DEPARTMENT == "ICA"
replace DPTO = 13 if DEPARTMENT == "LA LIBERTAD"
replace DPTO = 14 if DEPARTMENT == "LAMBAYEQUE"
replace DPTO = 15 if inlist(DEPARTMENT, "LIMA", "LIMA-CALLAO")
replace DPTO = 20 if DEPARTMENT == "PIURA"
replace DPTO = 24 if DEPARTMENT == "TUMBES"

keep if inrange(YEAR, 2015, 2019)

tempfile mdt
save `mdt', replace

*------------------------------------------------------------
* 2) Cargar ENAHO micro y filtrar poblacion objetivo
*------------------------------------------------------------
use "$projectdir/outputs/stata/ENAHO_CS1124.dta", clear
rename_upper
rename_first, target(YEAR) candidates("YEAR ANHO")
rename_first, target(DPTO) candidates("DPTO")

keep if inrange(YEAR, 2015, 2019)
keep if inrange(EDAD, 15, 64)

*------------------------------------------------------------
* 3) Merge MDT (m:1 dpto-year) y filtrar
*------------------------------------------------------------
merge m:1 DPTO YEAR using `mdt'

tab _merge
keep if _merge == 3

drop _merge

*------------------------------------------------------------
* 4) Variables derivadas para estimacion (A)
*------------------------------------------------------------
* dummies principales
capture drop OCUPADO PEA POST

gen byte OCUPADO = (SITUAC_PET == 1) if !missing(SITUAC_PET)
label var OCUPADO "=1 si ocupado"

gen byte PEA = inlist(SITUAC_PET, 1, 2) if !missing(SITUAC_PET)
label var PEA "=1 si PEA (ocupado o desocupado)"

gen byte POST = (YEAR >= 2018)
label var POST "=1 si 2018-2019"

* logs
capture drop LN_HORASTRAB LN_ILA

gen LN_HORASTRAB = ln(HORASTRAB) if HORASTRAB > 0
label var LN_HORASTRAB "Log(horas trabajadas)"

gen LN_ILA = ln(ILA) if ILA > 0
label var LN_ILA "Log(ingreso laboral anual)"

* subgrupos
capture drop FEMALE ADULT45 EDUC_GRP

gen byte FEMALE = (SEXO == 1) if !missing(SEXO)
label var FEMALE "=1 mujer"

gen byte ADULT45 = (EDAD >= 45) if !missing(EDAD)
label var ADULT45 "=1 si edad >= 45"

gen byte EDUC_GRP = .
replace EDUC_GRP = 1 if EDUC <= 11 & !missing(EDUC)
replace EDUC_GRP = 2 if EDUC >= 12 & EDUC <= 15
replace EDUC_GRP = 3 if EDUC >= 16 & EDUC < .
label define EDUC_GRP 1 "baja" 2 "media" 3 "alta"
label values EDUC_GRP EDUC_GRP

label var MDT_SHARE_CAL "MDT share 15-64 (interpolado)"
label var OBSERVED_BOTH "Dept con ENPOVE 2018 y 2022"

*------------------------------------------------------------
* 5) Guardar dataset de trabajo (2015-2019)
*------------------------------------------------------------
compress
save "$projectdir/outputs/stata/results_informe/ENAHO_MDT_2015_2019.dta", replace

log close