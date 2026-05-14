# 🚗 Motor Insurance Premium Estimator

A Frequency-Severity GLM pricing model built in R, deployed as an interactive Shiny web application. Users can input driver and vehicle details to receive a real-time pure premium estimate based on models trained on the French Motor Third-Party Liability (MTPL) dataset.

**[🔗 Live App](https://anshu-mishra.shinyapps.io/motor-insurance-pricing/)** &nbsp;|&nbsp; **[LinkedIn](https://www.linkedin.com/in/anshu-mishra-b06176287/)** &nbsp;|&nbsp; **[GitHub](https://github.com/anshu-mishra25/Motor_Insurance_Pricing)**

---

## 📊 Project Overview

Insurance pricing GLMs are the industry standard for estimating risk-based premiums. This project implements the **Frequency-Severity method** — the same framework used by actuaries in real motor insurance pricing:

```
Pure Premium = Claim Frequency × Claim Severity
```

- **Claim Frequency** — how likely a policyholder is to make a claim (Poisson GLM)
- **Claim Severity** — how much a claim is expected to cost if one occurs (Gamma GLM)
- **Pure Premium** — the minimum premium the insurer must collect to break even on claims

---

## 🗂️ Project Structure

```
Motor_Insurance_Pricing/
├── data/
│   ├── freMTPL2freq.csv        # Claim frequency data (678k policies)
│   └── freMTPL2sev.csv         # Claim severity data (individual claim amounts)
├── models/
│   ├── freq_model.rds          # Trained Poisson GLM
│   └── sev_model.rds           # Trained Gamma GLM
├── Scripts/
│   ├── 01_EDA.R                # Exploratory data analysis
│   ├── 02_model.R              # Model fitting and validation
│   └── 03_App.R                # Shiny application
└── README.md
```

---

## 📦 Dataset

**French Motor Third-Party Liability (MTPL)** — `freMTPL2freq` and `freMTPL2sev` from the [`CASdatasets`](http://cas.uqam.ca/pub/R/) R package.

| Variable | Description |
|---|---|
| `Exposure` | Years the policy was active |
| `ClaimNb` | Number of claims made |
| `VehPower` | Vehicle engine power |
| `VehAge` | Age of vehicle (years) |
| `DrivAge` | Age of driver |
| `BonusMalus` | No-claims bonus/penalty score (<100 bonus, >100 malus) |
| `VehBrand` | Vehicle brand (anonymised B1–B14) |
| `VehGas` | Fuel type (Regular / Diesel) |
| `Region` | Region in France |
| `Area` | Urban/rural area code |
| `Density` | Population density of area |

---

## 🔧 Methodology

### Frequency Model — Poisson GLM
Models the expected number of claims per policy per year.

- **Response:** `ClaimNb` (count variable)
- **Family:** `poisson(link = "log")`
- **Offset:** `log(Exposure)` — adjusts for policy duration
- **Predictors:** `VehAge`, `VehBrand`, `VehGas`, `DrivAge`, `BonusMalusGroup`, `Area`, `Region`

### Severity Model — Gamma GLM
Models the expected claim cost, trained only on policies where a claim occurred.

- **Response:** `TotalClaim` (winsorised at 99th percentile to reduce outlier influence)
- **Family:** `Gamma(link = "log")`
- **Predictors:** `VehAge`, `VehBrand`, `VehGas`, `DrivAge`, `BonusMalusGroup`, `Area`, `Region`

### Variable Selection
AIC-based variable selection was used to reduce model complexity. `VehPower` and `Density` were dropped from the frequency model as they contributed no meaningful improvement (ΔAIC < 3).

### Outlier Treatment
Claim amounts were winsorised at the 99th percentile (€18,278) before fitting the severity model. This reduced the severity model AIC by over 12,000 units.

---

## 📈 Model Performance

| Model | AIC |
|---|---|
| Frequency (Poisson GLM) | 288,408 |
| Severity (Gamma GLM, winsorised) | 420,095 |

---

## 🖥️ Shiny App

The app allows users to input a driver/vehicle profile and receive an instant pure premium estimate.

**Inputs:**
- Driver Age
- Vehicle Age
- Vehicle Brand
- Fuel Type
- Region
- Bonus Malus status

**Outputs:**
- Estimated Claim Frequency
- Expected Claim Severity
- **Estimated Annual Pure Premium**

---

## 🚀 Running Locally

```r
# Install dependencies
install.packages(c("shiny", "tidyverse", "speedglm", "bslib"))

# Clone the repo and open the project
# Then run:
shiny::runApp("app")
```

---

## ⚠️ Disclaimer

Pure premium estimates are for **educational purposes only** and do not represent actual insurance pricing. Real premiums include additional loadings for expenses, profit margin, reinsurance, and tax.

---

## 👤 Author

**Anshu Mishra**
[LinkedIn](https://www.linkedin.com/in/anshu-mishra-b06176287/) · [GitHub](https://github.com/anshu-mishra25/Motor_Insurance_Pricing)
