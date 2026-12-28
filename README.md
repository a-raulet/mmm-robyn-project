# Marketing Mix Modeling with Robyn

**Business problem.** A marketing director has to split a fixed media budget across Google, Facebook and affiliate without knowing each channel's incremental contribution or where it saturates. How should the budget be reallocated?

**Key result.** In the selected Robyn model (1_114_4, test R² 0.72), Google explains 21.4% of sales, email 14.3%, Facebook 8.3% and affiliate 0%; the baseline carries most of the rest. Holding total impressions constant, the allocator shifts volume from Google to Facebook. The size of the modeled gain in paid-media response depends directly on how far each channel is allowed to move: +6.5% within 0.8x–1.2x, +42.5% within 0.5x–2x.

**Limitations.**
- Facebook hits its upper bound in every setting tested, so the gain reflects the chosen bounds as much as the data. It is a method demonstration, not a forecast.
- Validation R² is only 0.15 (train 0.90, test 0.72), on 113 weeks of a single division (A).
- The dataset records impressions, not spend: "budget" means impression volume and "ROI" is response per impression.
- Email is modeled as an organic channel, so it is not part of the reallocation.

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
- Comparer les scénarios budgétaires (même volume, +20 %, −20 %)
- Voir l'allocation proposée et sa sensibilité aux bornes

## 🔬 Méthodologie

### Framework : Robyn (Meta)

[Robyn](https://facebookexperimental.github.io/Robyn/) est le package open-source de Meta pour le MMM. Il combine :

| Composant | Technique | Rôle |
|-----------|-----------|------|
| Régression | Ridge | Gère la multicolinéarité entre canaux |
| Décomposition temporelle | Prophet | Capture trend, saisonnalité, holidays |
| Optimisation | Nevergrad | Trouve les hyperparamètres optimaux |
| Adstock | Géométrique | Modélise l'effet carryover |
| Saturation | Hill | Capture les rendements décroissants |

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
├── 03_model_training.R        # Entraînement Robyn et sélection du modèle
├── 05_budget_allocator.R      # Optimisation budget
├── app_deploy/
│   ├── app.R                  # Dashboard Shiny
│   └── data/                  # Données lues par le dashboard
├── data/                      # Dataset Kaggle (CSV)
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
| Divisions | 26 (A à Z) ; seule la division A est modélisée |
| Canaux | Google, Facebook, Affiliate, Email, Organic |
| Variable cible | Sales |

## 🚀 Résultats clés

### Choix du modèle

Robyn propose un modèle par cluster. Le modèle retenu est celui dont l'erreur de validation (NRMSE) est la plus faible.

| Modèle | NRMSE validation | R² train | R² validation | R² test | DECOMP.RSSD |
|--------|------------------|----------|---------------|---------|-------------|
| **1_114_4** | **0,186** | 0,90 | 0,15 | 0,72 | 0,059 |
| 1_119_7 | 0,214 | 0,13 | −0,12 | −0,42 | 0,029 |
| 1_121_6 | 0,256 | 0,67 | −0,62 | 0,48 | 0,020 |

### Contributions par canal

| Canal | Part des impressions payantes | Part de l'effet payant | Part des ventes | Réponse par impression |
|-------|------|------|------|------|
| Google | 74,3 % | 72,0 % | 21,4 % | 0,044 |
| Facebook | 24,5 % | 28,0 % | 8,3 % | 0,052 |
| Affiliate | 1,2 % | 0 % | 0 % | 0 |
| Email (organique) | – | – | 14,3 % | – |

### Scénarios d'allocation

Bornes de 0,5x à 2x par canal. Le lift porte sur la réponse des canaux payants, pas sur les ventes totales.

| Scénario | Lift modélisé |
|----------|------|
| Même volume d'impressions | +42,5 % |
| +20 % | +57,8 % |
| −20 % | +15,8 % |

Sensibilité aux bornes, à volume constant :

| Bornes par canal | Lift modélisé |
|------------------|------|
| 0,8x à 1,2x | +6,5 % |
| 0,7x à 1,5x | +19,6 % |
| 0,5x à 2x | +42,5 % |
| 0,3x à 3x | +71,9 % |

## 🛠️ Installation

### Prérequis

- R ≥ 4.4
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

# 4. Exécuter les scripts dans l'ordre (entraînement : une dizaine de minutes sur 15 cœurs)
source("02_data_exploration.R")
source("03_model_training.R")
source("05_budget_allocator.R")

# 5. Lancer le dashboard
shiny::runApp("app_deploy")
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
