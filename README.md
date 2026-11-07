# Marketing Mix Modeling with Robyn

**Business problem.** A marketing director has to split a fixed media budget across Google, Facebook, affiliate and email without knowing each channel's incremental contribution or where it saturates. How should the budget be reallocated?

**Key result.** Holding total budget constant, the allocator applied to the selected Robyn model (1_119_7) increases expected response by 17.4%. Paid media explains a small share of sales: email 6.2%, Google 4.2%, Facebook 1.5%, affiliate 0%; baseline and trend carry the rest.

Limitations: the selected model does not generalize well (validation R² −0.12, test R² −0.42), the dataset records impressions rather than spend, so "ROI" is response per impression, and the +20% and −20% budget scenarios return identical responses, which points to an allocator configuration issue. Treat the reallocation figure as a method demonstration.

TODO(arnaud): keep, rephrase or replace with a refit model before publishing.

**Stack.** R, Meta Robyn (ridge regression, geometric adstock, Hill saturation, Prophet decomposition, Nevergrad optimizer), Shiny, renv.

**How to run.**
```r
renv::restore()
reticulate::virtualenv_create("r-reticulate")
reticulate::py_install("nevergrad", pip = TRUE)
source("02_data_exploration.R")
source("03_model_training.R")
source("05_budget_allocator.R")
shiny::runApp("app_deploy")
```

Live dashboard: https://arnaudraulet.shinyapps.io/mmm-robyn/

---

## 📊 Dashboard interactif

👉 **[Accéder au dashboard](https://arnaudraulet.shinyapps.io/mmm-robyn/)**

Le dashboard permet de :
- Visualiser la contribution de chaque canal aux ventes
- Analyser les courbes de saturation (rendements décroissants)
- Simuler différents scénarios budgétaires
- Obtenir des recommandations d'allocation optimale

## 🔬 Méthodologie

### Framework : Robyn (Meta)

[Robyn](https://facebookexperimental.github.io/Robyn/) est le package open-source de Meta pour le MMM. Il combine :

| Composant | Technique | Rôle |
|-----------|-----------|------|
| Régression | Ridge | Gère la multicolinéarité entre canaux |
| Décomposition temporelle | Prophet | Capture trend, saisonnalité, holidays |
| Optimisation | Nevergrad | Trouve les hyperparamètres optimaux |
| Adstock | Géométrique | Modélise l'effet carryover |
| Saturation | Logistique | Capture les rendements décroissants |

### Processus de modélisation

```
1. Data Collection     → Données marketing hebdomadaires
2. Feature Engineering → Adstock + Saturation transforms
3. Model Training      → Multi-objective optimization (NRMSE + DECOMP.RSSD)
4. Model Selection     → Front de Pareto + clustering
5. Budget Allocation   → Optimisation sous contraintes
```

## 📁 Structure du projet

```
mmm-robyn-project/
├── 01_SETUP_GUIDE.md          # Guide d'installation
├── 02_data_exploration.R      # Exploration des données
├── 03_model_training.R        # Entraînement Robyn
├── 04_model_selection.R       # Sélection du modèle
├── 05_budget_allocator.R      # Optimisation budget
├── app/                       
│   └── app.R                  # Dashboard Shiny
├── data/                      # Données (non versionnées)
├── outputs/                   
│   ├── exploration/           # Visualisations EDA
│   ├── robyn/                 # Résultats modèle
│   └── optimization/          # Scénarios budget
├── renv/                      # Environnement R
├── renv.lock                  # Lockfile
└── README.md
```

## 📈 Dataset

**Source** : [Sample Media Spends Data](https://www.kaggle.com/datasets/yugagrawal95/sample-media-spends-data) (Kaggle)

| Caractéristique | Valeur |
|-----------------|--------|
| Granularité | Hebdomadaire |
| Période | ~2 ans |
| Divisions | Multiple (A, B, C...) |
| Canaux | Google, Facebook, Affiliate, Email, Organic |
| Variable cible | Sales |

## 🚀 Résultats clés

*(À compléter après l'entraînement)*

| Métrique | Valeur |
|----------|--------|
| NRMSE (erreur prédiction) | X.XX |
| DECOMP.RSSD (erreur business) | X.XX |
| R² | X.XX |
| Lift potentiel (optimisation) | +XX% |

### Contributions par canal

```
Canal           | Share of Spend | Share of Effect | ROI
----------------|----------------|-----------------|------
Google          | XX%            | XX%             | X.XX
Facebook        | XX%            | XX%             | X.XX
Affiliate       | XX%            | XX%             | X.XX
```

## 🛠️ Installation

### Prérequis

- R ≥ 4.0
- Python ≥ 3.8 (pour Nevergrad)
- RStudio (recommandé)

### Setup

```r
# 1. Cloner le repo
git clone https://github.com/a-raulet/mmm-robyn-project.git
cd mmm-robyn-project

# 2. Installer les dépendances R
renv::restore()

# 3. Configurer Nevergrad (Python)
library(reticulate)
virtualenv_create("r-reticulate")
py_install("nevergrad", pip = TRUE)

# 4. Télécharger les données depuis Kaggle
# Placer le CSV dans data/

# 5. Exécuter les scripts dans l'ordre
source("02_data_exploration.R")
source("03_model_training.R")
source("05_budget_allocator.R")

# 6. Lancer le dashboard
shiny::runApp("app")
```

## 📚 Références

- [Robyn Documentation](https://facebookexperimental.github.io/Robyn/)
- [An Analyst's Guide to MMM](https://facebookexperimental.github.io/Robyn/docs/analysts-guide-to-MMM/)
- Jin et al. (2017). "Bayesian methods for media mix modeling with carryover and shape effects"
- [Robyn GitHub](https://github.com/facebookexperimental/Robyn)

## 👤 Auteur

**Arnaud** - Data Science Portfolio

- 🌐 [Portfolio](https://arnaudraulet.com)
- 💼 [LinkedIn](https://www.linkedin.com/in/arnaud-raulet-13308310/)
- 🐙 [GitHub](https://github.com/a-raulet)

---

*Ce projet fait partie d'un portfolio démontrant des compétences en data science appliquée au marketing analytics.*

## 📄 License

MIT License - voir [LICENSE](LICENSE) pour plus de détails.
