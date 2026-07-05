* -*- coding: utf-8 -*-
* 00_master_replicate_results.do
* Stage runner for the public replication dofiles.

version 17.0
capture log close
clear all
set more off

args stage
if "`stage'" == "" local stage "help"

global projectdir "`c(pwd)'"
cd "$projectdir"

capture mkdir "$projectdir/outputs"
capture mkdir "$projectdir/outputs/audit"
capture mkdir "$projectdir/outputs/audit/results_informe"
capture mkdir "$projectdir/outputs/audit/guia"
capture mkdir "$projectdir/outputs/stata"

if "`stage'" == "help" {
    di as text "Usage:"
    di as text "  do stata/00_master_replicate_results.do data_enaho"
    di as text "  do stata/00_master_replicate_results.do data_enpove"
    di as text "  do stata/00_master_replicate_results.do main_2015_2019"
    di as text "  do stata/00_master_replicate_results.do figures_main"
    di as text "  do stata/00_master_replicate_results.do extended_anexo"
    di as text "  do stata/00_master_replicate_results.do pseudopanel_educ"
    di as text "  do stata/00_master_replicate_results.do all"
    exit
}

capture program drop run_stage_script
program define run_stage_script
    syntax , SCRIPT(string)

    capture confirm file "`script'"
    if (_rc) {
        di as error "Missing script: `script'"
        exit 601
    }

    di as text ">>> Running `script'"
    capture noisily do "`script'"
    if (_rc) {
        di as error "Error running `script' (_rc=`=_rc')"
        exit _rc
    }
end

if inlist("`stage'", "data_enaho", "all") {
    run_stage_script, script("stata/01_data_raw_to_stata/01_enaho_all_vars_and_years.do")
    run_stage_script, script("stata/01_data_raw_to_stata/02_enaho_vars_to_work_with.do")
    run_stage_script, script("stata/01_data_raw_to_stata/03_enaho_denominator_1564.do")
}

if inlist("`stage'", "data_enpove", "all") {
    run_stage_script, script("stata/01_data_raw_to_stata/04_enpove_import_clean.do")
    run_stage_script, script("stata/01_data_raw_to_stata/05_enpove_clean_mod300_500.do")
    run_stage_script, script("stata/01_data_raw_to_stata/06_enpove_harmonize_stock.do")
    run_stage_script, script("stata/01_data_raw_to_stata/07_enpove_build_mdt.do")
}

if inlist("`stage'", "main_2015_2019", "all") {
    run_stage_script, script("stata/02_results_main_2015_2019/01_merge_mdt_enaho_2015_2019.do")
    run_stage_script, script("stata/02_results_main_2015_2019/02_estimation_main_2015_2019.do")
    run_stage_script, script("stata/02_results_main_2015_2019/03_event_study_2015_2019.do")
    run_stage_script, script("stata/02_results_main_2015_2019/04_heterogeneity_subgroups_2015_2019.do")
    run_stage_script, script("stata/02_results_main_2015_2019/05_robustness_2015_2019.do")
}

if inlist("`stage'", "figures_main", "all") {
    run_stage_script, script("stata/02_results_main_2015_2019/06_graphs_results_informe.do")
}

if inlist("`stage'", "extended_anexo", "all") {
    run_stage_script, script("stata/03_results_extended_anexo/01_merge_mdt_enaho_extended.do")
    run_stage_script, script("stata/03_results_extended_anexo/02_estimation_main_extended.do")
    run_stage_script, script("stata/03_results_extended_anexo/03_estimation_robustness_extended.do")
    run_stage_script, script("stata/03_results_extended_anexo/04_event_study_lima_extended.do")
}

if inlist("`stage'", "pseudopanel_educ", "all") {
    run_stage_script, script("stata/04_pseudopanel_educ/01_build_pseudopanel_educ.do")
    run_stage_script, script("stata/04_pseudopanel_educ/02_merge_pseudopanel_educ_mdt.do")
    run_stage_script, script("stata/04_pseudopanel_educ/03_estimation_pseudoeduc.do")
    run_stage_script, script("stata/03_results_extended_anexo/05_heterogeneity_educ_extended.do")
}

if !inlist("`stage'", "data_enaho", "data_enpove", "main_2015_2019", "figures_main", "extended_anexo", "pseudopanel_educ", "all") {
    di as error "Unknown stage: `stage'"
    exit 198
}

di as text "Stage completed: `stage'"
