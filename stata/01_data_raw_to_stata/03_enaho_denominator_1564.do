* -*- coding: latin1 -*-
* 0_enaho_denominador.do
* Calcuala la poblacion ponderada 15-64 por departamento y anio usando ENAHO CS1524.

version 17.0
capture log close

global projectdir "."
cd "$projectdir"

capture mkdir "$projectdir/outputs"
capture mkdir "$projectdir/outputs/audit"
capture mkdir "$projectdir/outputs/audit/guia"

log using "$projectdir/outputs/audit/guia/enaho_denominador.log", replace text

set more off

local micro "$projectdir/outputs/stata/ENAHO_CS1124.dta"

capture confirm file "`micro'"
if (_rc != 0) {
    di as error "No se encontro `micro'. Ejecuta primero los do-files de preparacion ENAHO."
    exit 601
}

use "`micro'", clear

capture confirm variable ANHO
capture confirm variable anho
if (_rc == 0) {
    rename anho YEAR
}
else {
    rename ANHO YEAR
}

capture confirm numeric variable YEAR
if (_rc != 0) destring YEAR, replace force

capture confirm variable DPTO
capture confirm variable dpto
if (_rc == 0) {
    rename dpto DEPARTMENT
}
else {
    rename DPTO DEPARTMENT
}

capture confirm numeric variable DEPARTMENT
if (_rc != 0) destring DEPARTMENT, replace force

capture confirm variable EDAD
capture confirm variable edad
if (_rc == 0) {
    rename edad AGE
}
else {
    rename EDAD AGE
}

capture confirm variable FACTOR07
capture confirm variable factor07
if (_rc == 0) {
    rename factor07 WEIGHT
}
else {
    rename FACTOR07 WEIGHT
}

keep if AGE >= 15 & AGE <= 64

capture confirm numeric variable WEIGHT
if (_rc != 0) destring WEIGHT, replace force

collapse (sum) POP_1564 = WEIGHT, by(DEPARTMENT YEAR)
sort DEPARTMENT YEAR

* Decodificar departamento si tiene etiqueta
capture local dep_label : value label DEPARTMENT
if ("`dep_label'" != "") {
    decode DEPARTMENT, gen(__dept)
    drop DEPARTMENT
    rename __dept DEPARTMENT
}
else {
    tostring DEPARTMENT, replace
}

replace DEPARTMENT = trim(upper(DEPARTMENT))
replace DEPARTMENT = "LIMA-CALLAO" if inlist(DEPARTMENT, "LIMA", "CALLAO", "LIMA-CALLAO", "15", "07")

collapse (sum) POP_1564, by(YEAR DEPARTMENT)
sort DEPARTMENT YEAR
format POP_1564 %15.8f

save "$projectdir/outputs/audit/enaho_population_1564.dta", replace
export delimited using "$projectdir/outputs/audit/enaho_population_1564.tsv", replace delimiter(tab)

log close
