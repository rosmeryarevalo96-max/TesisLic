* -*- coding: latin1 -*-
* 05_graphs_results_informe.do
* Graficos para resultados 2015-2019 (sin nuevos datos)
* NOTA: ejecutar desde la raiz del repo.

version 17.0
clear all
set more off

global projectdir "`c(pwd)'"
cd "$projectdir"

* Directorio de salida (generado por script)
capture mkdir "$projectdir/outputs/figures"
capture mkdir "$projectdir/outputs/figures/results_informe"
local figdir "$projectdir/outputs/figures/results_informe"

* =====================================================================
* 1) Coefplot principales (2015-2019)
* =====================================================================
import delimited using "$projectdir/outputs/audit/results_informe/did_main_2015_2019.tsv", ///
    clear delimiter(tab) varnames(1)
keep if muestra == "principal"
gen lb = beta - 1.96 * se
gen ub = beta + 1.96 * se

* Outcomes en escala similar (excluye ILA nivel)
preserve
    keep if inlist(outcome, "HORASTRAB", "OCUPADO", "PEA", "LN_ILA")
    gen outcome_id = .
    replace outcome_id = 1 if outcome == "HORASTRAB"
    replace outcome_id = 2 if outcome == "OCUPADO"
    replace outcome_id = 3 if outcome == "PEA"
    replace outcome_id = 4 if outcome == "LN_ILA"

    label define outcome_id 1 "Horas trabajadas" 2 "Ocupado" 3 "PEA" 4 "Log ILA"
    label values outcome_id outcome_id
    sort outcome_id

    twoway ///
        (rcap lb ub outcome_id, horizontal lcolor(navy) lwidth(medthick)) ///
        (scatter outcome_id beta, mcolor(navy) masymbol(D) masize(medlarge)), ///
        ylab(1/4, valuelabel angle(0)) ///
        xline(0, lpattern(dash)) ///
        xtitle("Efecto de MDT_SHARE_CAL") ///
        ytitle("") ///
        title("Efectos principales 2015-2019 (escala comparable)") ///
        graphregion(color(white)) plotregion(color(white))

    graph export "`figdir'/coef_main_2015_2019_rates.png", replace width(1600) height(900)
restore

* ILA nivel en grafico separado
preserve
    keep if outcome == "ILA"
    gen outcome_id = 1
    label define outcome_id 1 "ILA (nivel)"
    label values outcome_id outcome_id

    twoway ///
        (rcap lb ub outcome_id, horizontal lcolor(navy) lwidth(medthick)) ///
        (scatter outcome_id beta, mcolor(navy) masymbol(D) masize(medlarge)), ///
        ylab(1/1, valuelabel angle(0)) ///
        xline(0, lpattern(dash)) ///
        xtitle("Efecto de MDT_SHARE_CAL") ///
        ytitle("") ///
        title("Efecto principal sobre ILA (2015-2019)") ///
        graphregion(color(white)) plotregion(color(white))

    graph export "`figdir'/coef_main_2015_2019_ila.png", replace width(1600) height(900)
restore

* =====================================================================
* 2) Event-study (2015-2019)
* =====================================================================
local outcomes "OCUPADO ILA HORASTRAB"
foreach y of local outcomes {
    import delimited using "$projectdir/outputs/audit/results_informe/event_study_2015_2019_`y'.tsv", ///
        clear delimiter(tab) varnames(1)
    gen lb = coef - 1.96 * se
    gen ub = coef + 1.96 * se
    sort rel_year

    twoway ///
        (rcap ub lb rel_year, lcolor(navy) lwidth(medthick)) ///
        (line coef rel_year, lcolor(navy) lwidth(medthick) masymbol(O) mcolor(navy)), ///
        yline(0, lpattern(dash)) ///
        xtitle("Anio relativo") ///
        ytitle("Coeficiente") ///
        title("Event study 2015-2019: `y'") ///
        graphregion(color(white)) plotregion(color(white))

    graph export "`figdir'/event_study_2015_2019_`y'.png", replace width(1600) height(900)
}

* =====================================================================
* 3) Heterogeneidad por subgrupos (2015-2019)
* =====================================================================
import delimited using "$projectdir/outputs/audit/results_informe/did_heterogeneity_2015_2019.tsv", ///
    clear delimiter(tab) varnames(1)
gen lb = beta - 1.96 * se
gen ub = beta + 1.96 * se

* Graficos por outcome y tipo de grupo
local het_outcomes "OCUPADO PEA LN_ILA"
local het_groups "genero edad educacion"

foreach y of local het_outcomes {
    foreach g of local het_groups {
        preserve
            keep if outcome == "`y'" & grupo_tipo == "`g'"
            if _N == 0 {
                restore
                continue
            }

            gen subgroup_id = .
            if "`g'" == "genero" {
                replace subgroup_id = 1 if grupo == "sexo_0"
                replace subgroup_id = 2 if grupo == "sexo_1"
                label define subg 1 "hombre" 2 "mujer", replace
            }
            if "`g'" == "edad" {
                replace subgroup_id = 1 if grupo == "adult45_0"
                replace subgroup_id = 2 if grupo == "adult45_1"
                label define subg 1 "menor_45" 2 "adulto_45_mas", replace
            }
            if "`g'" == "educacion" {
                replace subgroup_id = 1 if grupo == "educ_1"
                replace subgroup_id = 2 if grupo == "educ_2"
                replace subgroup_id = 3 if grupo == "educ_3"
                label define subg 1 "educ_baja" 2 "educ_media" 3 "educ_alta", replace
            }
            label values subgroup_id subg
            sort subgroup_id
            quietly summarize subgroup_id, meanonly
            local max_id = r(max)

            twoway ///
                (rcap lb ub subgroup_id, horizontal lcolor(navy) lwidth(medthick)) ///
                (scatter subgroup_id beta, mcolor(navy) masymbol(D) masize(medlarge)), ///
                ylab(1/`max_id', valuelabel angle(0)) ///
                xline(0, lpattern(dash)) ///
                xtitle("Efecto de MDT_SHARE_CAL") ///
                ytitle("") ///
                title("Heterogeneidad `y' - `g' (2015-2019)") ///
                graphregion(color(white)) plotregion(color(white))

            graph export "`figdir'/hetero_`y'_`g'.png", replace width(1600) height(900)
        restore
    }
}
