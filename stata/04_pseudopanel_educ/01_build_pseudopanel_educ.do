* -*- coding: latin1 -*-
* 2b_enaho_pseudopanelEduc.do
* Construye el pseudo-panel educacional (educ_grp x dpto x ano).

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

log using "$pplog/2b_enaho_pseudopanelEduc.log", replace text
set more off

local source "$projectdir/outputs/stata/ENAHO_CS1124.dta"
capture confirm file "`source'"
if (_rc) {
    di as error "No se encontro el archivo base: `source'"
    log close
    exit 601
}

use "`source'", clear

capture confirm variable edad
if (_rc) {
    capture confirm variable p208a
    if (_rc==0) gen edad = p208a
}

*---------------------------------------------------------------
* 1. Filtros de muestra bsicos
*---------------------------------------------------------------
capture confirm variable result
if (_rc==0) keep if inlist(result, 1, 2)

capture confirm variable cntrl
if (_rc==0) keep if inlist(cntrl, 1, 2, 3)

capture confirm variable edad
if (_rc==0) keep if edad >= 15

capture confirm variable factor07
if (_rc) {
    di as error "No existe la variable factor07 requerida para ponderar."
    log close
    exit 198
}

keep if inrange(anho, 2011, 2024)

*---------------------------------------------------------------
* 2. Departamento y etiquetas
*---------------------------------------------------------------
capture confirm variable dpto
if (_rc) {
    capture drop dpto_str
    gen str2 dpto_str = substr(ubigeo, 1, 2)
    destring dpto_str, gen(dpto)
    drop dpto_str
}

capture label list dpto
if (_rc) {
    label define dpto 1 "AMAZONAS" 2 "ANCASH" 3 "APURIMAC" 4 "AREQUIPA" 5 "AYACUCHO" ///
        6 "CAJAMARCA" 7 "CALLAO" 8 "CUSCO" 9 "HUANCAVELICA" 10 "HUANUCO" ///
        11 "ICA" 12 "JUNIN" 13 "LA LIBERTAD" 14 "LAMBAYEQUE" 15 "LIMA" ///
        16 "LORETO" 17 "MADRE DE DIOS" 18 "MOQUEGUA" 19 "PASCO" 20 "PIURA" ///
        21 "PUNO" 22 "SAN MARTIN" 23 "TACNA" 24 "TUMBES" 25 "UCAYALI"
    label values dpto dpto
}

decode dpto, gen(DEPARTMENT)
replace DEPARTMENT = upper(trim(DEPARTMENT))
replace DEPARTMENT = "LIMA-CALLAO" if inlist(DEPARTMENT, "LIMA", "CALLAO", "LIMA-CALLAO", "LIMA METROPOLITANA")

*---------------------------------------------------------------
* 3. Estratos educativos
*---------------------------------------------------------------
capture confirm variable educ
if (_rc) {
    di as error "La base ENAHO_CS1124.dta no tiene la variable educ."
    log close
    exit 198
}
gen byte educ_grp = .
replace educ_grp = 1 if educ <= 11
replace educ_grp = 2 if inrange(educ, 12, 15)
replace educ_grp = 3 if educ >= 16
label define educ_grp 1 "baja (<=11)" 2 "media (12-15)" 3 "alta (>=16)", replace
label values educ_grp educ_grp
drop if missing(educ_grp)

gen YEAR = anho

*---------------------------------------------------------------
* 4. Collapse ponderado
*---------------------------------------------------------------
capture confirm variable ila
if (_rc) {
    capture confirm variable ip_m
    if (_rc) {
        di as error "No existen los componentes necesarios (ip_m, etc.) para generar ila."
        log close
        exit 198
    }
    egen ila_m = rsum(ip_m isd_m isi_m ie)
    replace ila_m = . if ip_m==. & isd_m==. & isi_m==. & ie==.
    egen ila_e = rsum(ipd_e ipi_e isd_e isi_e)
    replace ila_e = . if ipd_e==. & ipi_e==. & isd_e==. & isi_e==.
    egen ila = rsum(ila_m ila_e)
    replace ila = . if ila_m==. & ila_e==.
}

capture confirm variable horastrab
if (_rc) gen horastrab = .

capture confirm variable asalariado
if (_rc) gen asalariado = .

capture confirm variable contrato
if (_rc) gen contrato = .

collapse (mean) ILA=ila HORASTRAB=horastrab ASALARIADO=asalariado CONTRATO=contrato ///
         (mean) EDUC_PROM=educ EDAD_PROM=edad ///
         (sum)  SUM_FACTOR07=factor07 (count) N_OBS=ila [aw=factor07], ///
         by(YEAR DEPARTMENT educ_grp)

gen byte KEEP_CELL = (SUM_FACTOR07 >= 500)
egen EDU_DPT = group(educ_grp DEPARTMENT)
order YEAR DEPARTMENT educ_grp ILA HORASTRAB ASALARIADO CONTRATO SUM_FACTOR07 KEEP_CELL

save "$ppstata/ENAHO_CS1124_pseudopanelEduc.dta", replace
export delimited using "$ppaudit/pseudopanelEduc_summary.tsv", replace delimiter(tab)

log close
