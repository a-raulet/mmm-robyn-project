# =============================================================================
# 05_budget_allocator.R
# Projet 3 : MMM avec Robyn — Optimisation du budget marketing
# =============================================================================
#
# Rappel : le dataset ne contient pas de dépenses. "Budget" désigne ici un
# volume d'impressions, et le "ROI" est une réponse par impression.

# -----------------------------------------------------------------------------
# 1. SETUP
# -----------------------------------------------------------------------------

library(Robyn)
library(data.table)
library(ggplot2)
library(scales)

# Modèle sélectionné et exporté par 03_model_training.R
MODEL_JSON <- "outputs/robyn/RobynModel-1_114_4.json"

# Bornes par canal, en multiples du volume moyen actuel. Identiques pour tous
# les scénarios, sinon les lifts ne sont pas comparables.
# Un canal à coefficient nul (Affiliate) est exclu par Robyn et reçoit 0.
CONSTR_LOW <- 0.5
CONSTR_UP <- 2.0

OUTPUT_DIR <- "outputs/optimization"
APP_DATA_DIR <- "app_deploy/data"
dir.create(OUTPUT_DIR, recursive = TRUE, showWarnings = FALSE)

# -----------------------------------------------------------------------------
# 2. CHARGER LE MODÈLE SAUVEGARDÉ
# -----------------------------------------------------------------------------

if (!file.exists(MODEL_JSON)) {
  stop("Fichier JSON non trouvé. Exécute d'abord 03_model_training.R")
}

# Il faut le JSON d'un modèle exporté par robyn_write() : avec
# RobynModel-models.json, robyn_recreate() renvoie OutputCollect = NULL.
RobynModel <- robyn_recreate(json_file = MODEL_JSON)
InputCollect <- RobynModel$InputCollect
OutputCollect <- RobynModel$OutputCollect
select_model <- robyn_read(MODEL_JSON, quiet = TRUE)$ExportedModel$select_model

cat("Modèle chargé:", select_model, "\n")
cat("Période des données:",
    as.character(InputCollect$window_start), "à",
    as.character(InputCollect$window_end), "\n")

# -----------------------------------------------------------------------------
# 3. FONCTION D'ALLOCATION
# -----------------------------------------------------------------------------

# total_budget est le budget TOTAL sur toute la période (113 semaines), pas un
# budget hebdomadaire : Robyn le divise lui-même par le nombre de semaines.
# Avec un `name`, les fichiers vont dans un sous-dossier propre au scénario ;
# sinon les scénarios "max_response" s'écrasent entre eux.
run_allocator <- function(name = NULL, low = CONSTR_LOW, up = CONSTR_UP, ...) {
  result <- robyn_allocator(
    InputCollect = InputCollect,
    OutputCollect = OutputCollect,
    select_model = select_model,
    date_range = "all",
    scenario = "max_response",
    channel_constr_low = low,
    channel_constr_up = up,
    export = !is.null(name),
    plot_folder = OUTPUT_DIR,
    plot_folder_sub = name,
    ...
  )
  as.data.table(result$dt_optimOut)
}

# -----------------------------------------------------------------------------
# 4. SCÉNARIOS
# -----------------------------------------------------------------------------

cat("\n=== SCÉNARIO 1: MÊME BUDGET ===\n")
alloc_same <- run_allocator("same_budget")
print(alloc_same[, .(channels, initSpendShare, optmSpendShareUnit,
                     initResponseUnitShare, optmResponseUnitShare)])

budget_window <- unique(alloc_same$initSpendTotal)   # total sur la période
current_budget <- sum(alloc_same$initSpendUnit)      # moyenne hebdomadaire
initial_response <- sum(alloc_same$initResponseUnit)

cat("\n=== SCÉNARIO 2: BUDGET +20% ===\n")
alloc_increase <- run_allocator("budget_plus20", total_budget = budget_window * 1.20)

cat("\n=== SCÉNARIO 3: BUDGET -20% ===\n")
alloc_reduce <- run_allocator("budget_minus20", total_budget = budget_window * 0.80)

# Pas de scénario "ROI cible +10%" (target_efficiency) : l'optimiseur y reste
# bloqué sur les bornes basses sans atteindre la cible, déjà dépassée par le
# scénario 1 à budget constant.

# -----------------------------------------------------------------------------
# 5. SYNTHÈSE (moyennes hebdomadaires)
# -----------------------------------------------------------------------------

summarise_scenario <- function(label, dt) {
  data.table(scenario = label,
             total_budget = sum(dt$optmSpendUnit),
             expected_response = sum(dt$optmResponseUnit))
}

summary_report <- rbind(
  data.table(scenario = "Actuel", total_budget = current_budget,
             expected_response = initial_response),
  summarise_scenario("Optimisé (même budget)", alloc_same),
  summarise_scenario("+20% budget", alloc_increase),
  summarise_scenario("-20% budget", alloc_reduce)
)

# Le budget réellement alloué doit correspondre au budget demandé
stopifnot(all.equal(summary_report$total_budget / current_budget,
                    c(1, 1, 1.2, 0.8), tolerance = 1e-3))

summary_report[, roi := expected_response / total_budget]
summary_report[, lift_vs_current := (expected_response / initial_response - 1) * 100]

cat("\n--- RAPPORT DE SYNTHÈSE ---\n")
print(summary_report)

# -----------------------------------------------------------------------------
# 6. SENSIBILITÉ AUX BORNES
# -----------------------------------------------------------------------------

# L'optimum bute sur les bornes : le lift dépend donc directement de leur choix.
bounds <- data.table(constr_low = c(0.8, 0.7, 0.5, 0.3),
                     constr_up = c(1.2, 1.5, 2.0, 3.0))

bounds_sensitivity <- rbindlist(lapply(seq_len(nrow(bounds)), function(i) {
  dt <- run_allocator(low = bounds$constr_low[i], up = bounds$constr_up[i])
  used <- dt[optmSpendUnit > 0]
  at_upper <- used[optmSpendUnit >= 0.999 * bounds$constr_up[i] * initSpendUnit, channels]
  data.table(bounds[i],
             lift_vs_current = (sum(dt$optmResponseUnit) / initial_response - 1) * 100,
             channels_at_upper_bound = paste(at_upper, collapse = ", "))
}))

cat("\n--- SENSIBILITÉ AUX BORNES (même budget) ---\n")
print(bounds_sensitivity)

# -----------------------------------------------------------------------------
# 7. SAUVEGARDE (outputs + données du dashboard)
# -----------------------------------------------------------------------------

for (dir in c(OUTPUT_DIR, APP_DATA_DIR)) {
  fwrite(summary_report, file.path(dir, "budget_scenarios_summary.csv"))
  fwrite(bounds_sensitivity, file.path(dir, "bounds_sensitivity.csv"))
}
fwrite(alloc_same, file.path(APP_DATA_DIR, "allocation_results.csv"))

# -----------------------------------------------------------------------------
# 8. VISUALISATION
# -----------------------------------------------------------------------------

expected_lift <- summary_report$lift_vs_current[2]
allocation_comparison <- rbind(
  alloc_same[, .(channel = channels, spend = initSpendUnit, type = "Initial")],
  alloc_same[, .(channel = channels, spend = optmSpendUnit, type = "Optimal")]
)

p_allocation <- ggplot(allocation_comparison,
                       aes(x = reorder(channel, spend), y = spend, fill = type)) +
  geom_col(position = "dodge") +
  coord_flip() +
  scale_y_continuous(labels = comma) +
  labs(
    title = "Allocation des impressions : Initial vs Optimal",
    subtitle = paste0("Lift modélisé des canaux payants : +", round(expected_lift, 1),
                      "% (bornes ", CONSTR_LOW, "x à ", CONSTR_UP, "x par canal)"),
    x = "Canal",
    y = "Impressions par semaine",
    fill = "Scénario"
  ) +
  theme_minimal() +
  scale_fill_manual(values = c("Initial" = "gray60", "Optimal" = "steelblue"))

ggsave(file.path(OUTPUT_DIR, "allocation_comparison.png"), p_allocation, width = 10, height = 6)

cat("\n=== OPTIMISATION TERMINÉE ===\n")
cat("Résultats dans", OUTPUT_DIR, "et", APP_DATA_DIR, "\n")
