* -*- coding: latin1 -*-
* 4_enpove_mdt.do
* Construye la serie M_{d,t} (stock y shares) y genera interpolaciones
* y extrapolaciones para 2019-2024.

version 17.0
capture log close

global projectdir "."
cd "$projectdir"

capture mkdir "$projectdir/outputs"
capture mkdir "$projectdir/outputs/audit"
capture mkdir "$projectdir/outputs/audit/guia"
capture mkdir "$projectdir/outputs/stata"

log using "$projectdir/outputs/audit/guia/enpove_mdt.log", replace text

set more off

global outdata "$projectdir/outputs/stata/enpove"

*---------------------------------------------------------------------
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
        if "`cand'" == "" exit
        if "`cand'" == "`target'" continue
        capture confirm variable `cand'
        if (_rc == 0) {
            rename `cand' `target'
            exit
        }
    }
end

*---------------------------------------------------------------------
* 1. Leer stock departamental
*---------------------------------------------------------------------
use "$outdata/enpove_stock_by_depto.dta", clear
rename_upper
rename_first, target(DEPARTMENT) candidates("DEPARTMENT")
rename_first, target(YEAR) candidates("YEAR ANHO")

replace DEPARTMENT = trim(upper(DEPARTMENT))
replace DEPARTMENT = "LIMA-CALLAO" if inlist(DEPARTMENT, "LIMA", "CALLAO", "LIMA-CALLAO", "15", "07")
keep if inlist(DEPARTMENT, ///
    "ANCASH", "AREQUIPA", "CUSCO", "ICA", "LA LIBERTAD", "LAMBAYEQUE", "PIURA", "TUMBES", "LIMA-CALLAO")

gen double MDT_RAW = WEIGHT
gen double MDT_CAL = MDT_RAW

scalar cal22 = 0.9408764600904351
replace MDT_CAL = MDT_RAW * cal22 if YEAR == 2022

tempfile stock
save `stock', replace

*---------------------------------------------------------------------
* 2. Leer poblacion 15-64
*---------------------------------------------------------------------
import delimited using "$projectdir/outputs/audit/enaho_population_1564.tsv", ///
    varnames(1) encoding(latin1) clear
rename_upper
rename_first, target(DEPARTMENT) candidates("DEPARTMENT")
rename_first, target(YEAR) candidates("ANHO YEAR")
rename_first, target(POP_1564) candidates("POP_1564")

tempfile pop
save `pop', replace

*---------------------------------------------------------------------
* 3. Merge stock + poblacion
*---------------------------------------------------------------------
use `stock', clear
merge 1:1 DEPARTMENT YEAR using `pop', keep(match master) nogen

capture drop MDT_SHARE_RAW MDT_SHARE_CAL
gen double MDT_SHARE_RAW = MDT_RAW / POP_1564
gen double MDT_SHARE_CAL = MDT_CAL / POP_1564

gen str12 MDT_SOURCE = ""
replace MDT_SOURCE = "observado" if inlist(YEAR, 2018, 2022) & !missing(MDT_RAW)
replace MDT_SOURCE = "sin_dato" if MDT_SOURCE == ""

capture assert (MDT_SHARE_RAW >= 0 & MDT_SHARE_RAW <= 1) if !missing(MDT_SHARE_RAW)
capture assert (MDT_SHARE_CAL >= 0 & MDT_SHARE_CAL <= 1) if !missing(MDT_SHARE_CAL)
*---------------------------------------------------------------------
* 3b. Integrar datos administrativos PTP (2017-2020) si existen
*---------------------------------------------------------------------
capture confirm file "$projectdir/inputs/external/migraciones_stock_2017_2020.csv"
if !_rc {
    preserve
    import delimited using "$projectdir/inputs/external/migraciones_stock_2017_2020.csv", ///
        varnames(1) encoding(latin1) clear
    rename year YEAR
    rename department DEPARTMENT
    rename ptp_count MDT_RAW
    replace DEPARTMENT = trim(upper(DEPARTMENT))
    replace DEPARTMENT = "LIMA-CALLAO" if inlist(DEPARTMENT, "LIMA", "CALLAO", "LIMA-CALLAO")
    keep if inlist(DEPARTMENT, ///
        "ANCASH", "AREQUIPA", "CUSCO", "ICA", "LA LIBERTAD", "LAMBAYEQUE", "PIURA", "TUMBES", "LIMA-CALLAO")
    gen double MDT_CAL = MDT_RAW
    merge m:1 DEPARTMENT YEAR using `pop', keep(match) nogen
    gen double MDT_SHARE_RAW = MDT_RAW / POP_1564
    gen double MDT_SHARE_CAL = MDT_CAL / POP_1564
    gen str12 MDT_SOURCE = "migraciones_ptp"
    gen byte OBSERVED_BOTH = 0
    tempfile ptp
    save `ptp', replace
    restore
    append using `ptp'
    gen byte __priority = 0
    replace __priority = 1 if MDT_SOURCE == "migraciones_ptp"
    replace __priority = 2 if MDT_SOURCE == "observado"
    gsort DEPARTMENT YEAR -__priority
    by DEPARTMENT YEAR: keep if _n == 1
    drop __priority
}

capture drop OBSERVED_BOTH
bys DEPARTMENT: egen byte HAS2018 = max(YEAR==2018 & MDT_SOURCE == "observado")
bys DEPARTMENT: egen byte HAS2022 = max(YEAR==2022 & MDT_SOURCE == "observado")
gen byte OBSERVED_BOTH = (HAS2018 & HAS2022)
drop HAS2018 HAS2022

tempfile deptflags
preserve
keep DEPARTMENT OBSERVED_BOTH
duplicates drop
save `deptflags', replace
restore

save "$outdata/enpove_Mdt_department_year.dta", replace
export delimited using "$projectdir/outputs/audit/guia/enpove_Mdt_department_year.tsv", ///
    replace delimiter(tab)

capture drop MDT_SHARE_RAW MDT_SHARE_CAL
*---------------------------------------------------------------------
* 4. Extender a 2011-2024
*---------------------------------------------------------------------
tempfile base
save `base', replace

preserve
use `base', clear
capture drop MDT_SHARE_RAW MDT_SHARE_CAL
keep DEPARTMENT
duplicates drop
tempfile deptlist
save `deptlist', replace
restore

local start_year = 2011
local end_year   = 2024
local n_years = `end_year' - `start_year' + 1

clear
set obs `n_years'
gen YEAR = `start_year' + _n - 1
tempfile yearlist
save `yearlist', replace

use `deptlist', clear
cross using `yearlist'
sort DEPARTMENT YEAR
keep if inlist(DEPARTMENT, ///
    "ANCASH", "AREQUIPA", "CUSCO", "ICA", "LA LIBERTAD", "LAMBAYEQUE", "PIURA", "TUMBES", "LIMA-CALLAO")

merge 1:1 DEPARTMENT YEAR using `base'
drop if _merge == 2
drop _merge
capture drop OBSERVED_BOTH
merge m:1 DEPARTMENT using `deptflags'
drop if _merge == 2
replace OBSERVED_BOTH = 0 if missing(OBSERVED_BOTH)
drop _merge
merge m:1 DEPARTMENT YEAR using `pop', update
drop if _merge == 2
drop _merge
sort DEPARTMENT YEAR

*---------------------------------------------------------------------
* Guardar serie base (2011-2024) con ceros en anos sin dato
*---------------------------------------------------------------------
preserve
    replace MDT_RAW = 0 if missing(MDT_RAW)
    replace MDT_CAL = 0 if missing(MDT_CAL)
    gen double MDT_SHARE_RAW = MDT_RAW / POP_1564
    gen double MDT_SHARE_CAL = MDT_CAL / POP_1564
    replace MDT_SOURCE = "" if missing(MDT_SOURCE)
    replace MDT_SOURCE = "sin_dato" if MDT_SOURCE == ""
    keep DEPARTMENT YEAR MDT_RAW MDT_CAL POP_1564 MDT_SHARE_RAW MDT_SHARE_CAL MDT_SOURCE OBSERVED_BOTH
    sort DEPARTMENT YEAR
    save "$outdata/enpove_Mdt_department_year.dta", replace
    export delimited using "$projectdir/outputs/audit/guia/enpove_Mdt_department_year.tsv", ///
        replace delimiter(tab)
restore

*---------------------------------------------------------------------
* Interpolar/extrapolar poblacion 15-64
*---------------------------------------------------------------------
bys DEPARTMENT: ipolate POP_1564 YEAR, gen(__pop) epolate
replace POP_1564 = __pop if missing(POP_1564)
drop __pop

*---------------------------------------------------------------------
* Interpolar/extrapolar MDT_RAW y MDT_CAL
*---------------------------------------------------------------------
bys DEPARTMENT: ipolate MDT_RAW YEAR, gen(__raw) epolate
replace MDT_RAW = __raw
drop __raw
replace MDT_RAW = 0 if YEAR < 2017

bys DEPARTMENT: ipolate MDT_CAL YEAR, gen(__cal) epolate
replace MDT_CAL = __cal
drop __cal
replace MDT_CAL = 0 if YEAR < 2017

*---------------------------------------------------------------------
* Recalcualar shares
*---------------------------------------------------------------------
gen double MDT_SHARE_RAW = MDT_RAW / POP_1564
gen double MDT_SHARE_CAL = MDT_CAL / POP_1564
replace MDT_SHARE_RAW = 0 if MDT_SHARE_RAW < 0
replace MDT_SHARE_CAL = 0 if MDT_SHARE_CAL < 0

replace MDT_SOURCE = "" if missing(MDT_SOURCE)
replace MDT_SOURCE = "sin_dato" if MDT_SOURCE == ""
replace MDT_SOURCE = "interpolado" if inrange(YEAR, 2019, 2021) & MDT_SOURCE == "sin_dato"
replace MDT_SOURCE = "extrapolado" if YEAR >= 2023 & MDT_SOURCE == "sin_dato"
replace MDT_SOURCE = "sin_dato" if YEAR < 2017

capture assert (MDT_SHARE_RAW >= 0 & MDT_SHARE_RAW <= 1) if !missing(MDT_SHARE_RAW)
capture assert (MDT_SHARE_CAL >= 0 & MDT_SHARE_CAL <= 1) if !missing(MDT_SHARE_CAL)

keep DEPARTMENT YEAR MDT_RAW MDT_CAL POP_1564 MDT_SHARE_RAW MDT_SHARE_CAL MDT_SOURCE OBSERVED_BOTH
sort DEPARTMENT YEAR

save "$outdata/enpove_Mdt_department_year_interpolated.dta", replace
export delimited using "$projectdir/outputs/audit/guia/enpove_Mdt_department_year_interpolated.tsv", ///
    replace delimiter(tab)

log close
