* -*- coding: latin1 -*-
* 1_enpove_inventario_limpieza.do
* Objetivo: inventariar ENPOVE 2018/2022 y producir versiones .dta limpias de los modulos clave.

capture log close
set more off

* ----------------------------------------------------------------------
* 1. Preparacion de rutas
* ----------------------------------------------------------------------
global projectdir "."
cd "$projectdir"
global enpove2018 "$projectdir/enaho/ENPOVE_2018"
global enpove2022 "$projectdir/enaho/ENPOVE_2022"
global outdata "$projectdir/outputs/stata/enpove"
global outaudit "$projectdir/outputs/audit/guia"

capture mkdir "$projectdir/outputs"
capture mkdir "$projectdir/outputs/stata"
capture mkdir "$outdata"

capture which usespss
local has_usespss = (_rc == 0)

* ----------------------------------------------------------------------
* 2. Inventario ENPOVE 2018 (.sav.dbf)
* ----------------------------------------------------------------------
* Capitulo 200
capture confirm file "$enpove2018/ENPOVE_Capitulo_200_Residentes_Hogar.sav"
if (_rc == 0) {
    if (`has_usespss') {
        usespss using "$enpove2018/ENPOVE_Capitulo_200_Residentes_Hogar.sav", clear
    }
    else {
        import spss using "$enpove2018/ENPOVE_Capitulo_200_Residentes_Hogar.sav", clear encoding(latin1)
    }
}
else {
    capture confirm file "$enpove2018/ENPOVE_Capitulo_200_Residentes_Hogar.sav.dbf"
    if (_rc == 0) {
        import dbase using "$enpove2018/ENPOVE_Capitulo_200_Residentes_Hogar.sav.dbf", clear
    }
    else {
        di as error "No se encontro ENPOVE_Capitulo_200_Residentes_Hogar (.sav o .sav.dbf)"
        exit 601
    }
}
describe
save "$outdata/enpove2018_cap200.dta", replace

* Capitulo 300
capture confirm file "$enpove2018/ENPOVE_Capitulo_300_Migracion.sav"
if (_rc == 0) {
    if (`has_usespss') {
        usespss using "$enpove2018/ENPOVE_Capitulo_300_Migracion.sav", clear
    }
    else {
        import spss using "$enpove2018/ENPOVE_Capitulo_300_Migracion.sav", clear encoding(latin1)
    }
}
else {
    capture confirm file "$enpove2018/ENPOVE_Capitulo_300_Migracion.sav.dbf"
    if (_rc == 0) {
        import dbase using "$enpove2018/ENPOVE_Capitulo_300_Migracion.sav.dbf", clear
    }
    else {
        capture confirm file "$enpove2018/ENPOVE_Capitulo_300_Situacion_Migratoria_Persona.sav"
        if (_rc == 0) {
            if (`has_usespss') {
                usespss using "$enpove2018/ENPOVE_Capitulo_300_Situacion_Migratoria_Persona.sav", clear
            }
            else {
                import spss using "$enpove2018/ENPOVE_Capitulo_300_Situacion_Migratoria_Persona.sav", clear encoding(latin1)
            }
        }
        else {
            capture confirm file "$enpove2018/ENPOVE_Capitulo_300_Situacion_Migratoria_Persona.sav.dbf"
            if (_rc == 0) {
                import dbase using "$enpove2018/ENPOVE_Capitulo_300_Situacion_Migratoria_Persona.sav.dbf", clear
            }
            else {
                di as error "No se encontro un archivo de capitulo 300 (.sav o .sav.dbf)"
                exit 601
            }
        }
    }
}
describe
save "$outdata/enpove2018_cap300.dta", replace

* Capitulo 500
capture confirm file "$enpove2018/ENPOVE_Capitulo_500_Educacion.sav"
if (_rc == 0) {
    if (`has_usespss') {
        usespss using "$enpove2018/ENPOVE_Capitulo_500_Educacion.sav", clear
    }
    else {
        import spss using "$enpove2018/ENPOVE_Capitulo_500_Educacion.sav", clear encoding(latin1)
    }
}
else {
    capture confirm file "$enpove2018/ENPOVE_Capitulo_500_Educacion.sav.dbf"
    if (_rc == 0) {
        import dbase using "$enpove2018/ENPOVE_Capitulo_500_Educacion.sav.dbf", clear
    }
    else {
        di as error "No se encontro ENPOVE_Capitulo_500_Educacion (.sav o .sav.dbf)"
        exit 601
    }
}
describe
save "$outdata/enpove2018_cap500.dta", replace

* Capitulo 600
capture confirm file "$enpove2018/ENPOVE_Capitulo_600_Empleo.sav"
if (_rc == 0) {
    if (`has_usespss') {
        usespss using "$enpove2018/ENPOVE_Capitulo_600_Empleo.sav", clear
    }
    else {
        import spss using "$enpove2018/ENPOVE_Capitulo_600_Empleo.sav", clear encoding(latin1)
    }
}
else {
    capture confirm file "$enpove2018/ENPOVE_Capitulo_600_Empleo.sav.dbf"
    if (_rc == 0) {
        import dbase using "$enpove2018/ENPOVE_Capitulo_600_Empleo.sav.dbf", clear
    }
    else {
        di as error "No se encontro ENPOVE_Capitulo_600_Empleo (.sav o .sav.dbf)"
        exit 601
    }
}
describe
save "$outdata/enpove2018_cap600.dta", replace

* ----------------------------------------------------------------------
* 3. Inventario ENPOVE 2022 (.csv)
* ----------------------------------------------------------------------
* Capitulo 200
import delimited using "$enpove2022/ENPOVE_Capitulo_200_Residentes_Hogar.csv", ///
    varnames(1) encoding(latin1) clear
compress
describe
save "$outdata/enpove2022_cap200.dta", replace

* Capitulo 300
import delimited using "$enpove2022/Modulo 3 ENPOVE 2022_V_300_MigracionI.csv", ///
    varnames(1) encoding(latin1) clear
compress
describe
save "$outdata/enpove2022_cap300.dta", replace

* Capitulo 500
import delimited using "$enpove2022/ENPOVE_Capitulo_500_Educacion.csv", ///
    varnames(1) encoding(latin1) clear
compress
describe
save "$outdata/enpove2022_cap500.dta", replace

* Capitulo 600
import delimited using "$enpove2022/ENPOVE_Capitulo_600_Empleo.sav.csv", ///
    varnames(1) encoding(latin1) clear
compress
describe
save "$outdata/enpove2022_cap600.dta", replace

* ----------------------------------------------------------------------
* 4. Limpieza basica modulo 200 (pesos)
* ----------------------------------------------------------------------
* 2018: migrantes y pesos
use "$outdata/enpove2018_cap200.dta", clear
gen department = upper(NOMBDEPA)
capture confirm numeric variable FACTOR_DE
if (_rc == 0) {
    gen double weight2018 = FACTOR_DE
}
else {
    gen double weight2018 = real(FACTOR_DE)
}
keep if P207 == 1
capture confirm variable THOGAR
if (_rc != 0) {
    capture confirm variable HOGAR
    if (_rc == 0) rename HOGAR THOGAR
}
capture confirm variable NHOGAR
if (_rc != 0) gen NHOGAR = .
capture confirm variable P200_N
if (_rc != 0) {
    capture confirm variable P200
    if (_rc == 0) rename P200 P200_N
    else {
        capture confirm variable CODIGO_PER
        if (_rc == 0) rename CODIGO_PER P200_N
        else {
            capture confirm variable CODPERSO
            if (_rc == 0) rename CODPERSO P200_N
        }
    }
}
capture confirm variable VIVIENDA
if (_rc != 0) {
    capture confirm variable vivienda
    if (_rc == 0) rename vivienda VIVIENDA
}
capture confirm variable CONGLOMERADO
if (_rc != 0) {
    capture confirm variable CONGLOMERA
    if (_rc == 0) rename CONGLOMERA CONGLOMERADO
}
capture confirm variable P200_N
if (_rc != 0) {
    egen long P200_N = group(CONGLOMERADO VIVIENDA THOGAR)
}
keep CONGLOMERADO VIVIENDA THOGAR NHOGAR P200_N department weight2018
compress
save "$outdata/enpove2018_cap200_limpio.dta", replace

* 2022: entrevistas completas
use "$outdata/enpove2022_cap200.dta", clear
capture rename ccdd CCDD
capture rename departamento DEPARTAMENTO
capture rename ccpp CCPP
capture rename provincia PROVINCIA
capture rename ccdi CCDI
capture rename distrito DISTRITO
capture rename ciudad CIUDAD
capture rename conglomerado CONGLOMERADO
capture rename nselv NSELV
capture rename vivienda VIVIENDA
capture rename thogar THOGAR
capture rename nhogar NHOGAR
capture rename estrato ESTRATO
capture rename vresfin VRESFIN
capture rename resfin RESFIN
gen department = upper(DEPARTAMENTO)
gen status = substr(RESFIN,1,1)
keep if status == "1"
capture confirm numeric variable factorfinal
if (_rc == 0) {
    gen double weight2022 = factorfinal
}
else {
    gen double weight2022 = real(factorfinal)
}
capture confirm variable P200_N
if (_rc != 0) {
    capture confirm variable p200_n
    if (_rc == 0) rename p200_n P200_N
    else {
        capture confirm variable P200
        if (_rc == 0) rename P200 P200_N
    }
}
capture confirm variable P200_N
if (_rc != 0) {
    egen long P200_N = group(CONGLOMERADO VIVIENDA THOGAR NHOGAR)
}
keep CONGLOMERADO VIVIENDA THOGAR NHOGAR P200_N department weight2022
compress
save "$outdata/enpove2022_cap200_limpio.dta", replace

* ----------------------------------------------------------------------
* 5. Limpieza basica modulo 600 (empleo)
* ----------------------------------------------------------------------
use "$outdata/enpove2018_cap600.dta", clear
gen department = upper(NOMBDEPA)
compress
save "$outdata/enpove2018_cap600_limpio.dta", replace

use "$outdata/enpove2022_cap600.dta", clear
capture rename ccdd CCDD
capture rename departamento DEPARTAMENTO
capture rename ccpp CCPP
capture rename provincia PROVINCIA
capture rename ccdi CCDI
capture rename distrito DISTRITO
capture rename ciudad CIUDAD
capture rename conglomerado CONGLOMERADO
gen department = upper(DEPARTAMENTO)
compress
save "$outdata/enpove2022_cap600_limpio.dta", replace

display "Inventario y limpieza basica completados."
