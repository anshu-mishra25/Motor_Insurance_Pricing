
# install.packages("tidyverse")
library(tidyverse)
library(speedglm)



# FREQUENCY MODEL ---------------------------------------------------------


# Load the data
claim_freq <- read.csv("data/freMTPL2freq.csv")

# Preparing the data set
freq_data <- claim_freq |>
  mutate(
    VehBrand = as.factor(VehBrand),
    VehGas   = as.factor(VehGas),
    Region   = as.factor(Region),
    Area     = as.factor(Area),
    BonusMalusGroup = as.factor( # Since it is more of a grouped data
      ifelse(BonusMalus < 100, "Bonus",
             ifelse(BonusMalus > 100, "Malus", "Neutral")
             )
      )
  )

glimpse(freq_data)

saveRDS(freq_data, "data/Claim_Table.rds")

# Full Model (All covariates included)
Freq_Model1 <- speedglm(
  ClaimNb ~ VehPower + VehAge + VehBrand + VehGas + DrivAge + BonusMalusGroup +
    Area + Density + Region,
  data = freq_data,
  family = poisson(link = "log"),
  offset = log(Exposure)
  )

summary(Freq_Model1)

# Updated Model 2
Freq_Model2 <- speedglm(
  ClaimNb ~ VehAge + VehBrand + VehGas + 
    DrivAge + BonusMalusGroup + Area + Region,
  data   = freq_data,
  family = poisson(link = "log"),
  offset = log(Exposure)
  )

summary(Freq_Model2)

Freq_Model1$aic   # original
Freq_Model2$aic  # reduced

# Even though the AIC doesn't reduce, the increase is very minimal, so the 
# reduced factors model is better anyway.

saveRDS(Freq_Model2, "models/freq_model.rds")



# SEVERITY MODEL ----------------------------------------------------------


# Load the data
claim_sev <- read.csv("data/freMTPL2sev.csv")

glimpse(claim_sev)

sev_data <- claim_sev |>
  group_by(IDpol) |>
  summarise(TotalClaim = sum(ClaimAmount)) |>
  inner_join(Claim_Table, by = "IDpol") |>
  filter(ClaimNb > 0)

glimpse(sev_data)

nrow(sev_data)
summary(sev_data$TotalClaim)
# Mean is more than the Median, justifies the use of Gamma distribution instead
# of normal distribution

saveRDS(sev_data, "data/Claim_Table.")

Sev_Model1 <- speedglm(
  TotalClaim ~ VehAge + VehBrand + VehGas + 
    DrivAge + BonusMalusGroup + Area + Region,
  data   = sev_data,
  family = Gamma(link = "log") # using log instead of inverse because
  # we don't want TotalClaim to go negative
  )

summary(Sev_Model)
# Almost nothing is significant except:
# -> BonusMalusGroupNeutral — strongly significant (***)
# -> VehBrandB11 — significant (**)
# -> RegionChampagne-Ardenne — marginally significant (.)
# Everything else including VehAge, DrivAge, VehGas, Area, and almost all Region
#  levels are insignificant.

Sev_Model2 <- speedglm(
  TotalClaim ~ BonusMalusGroup + VehBrand,
  data   = sev_data,
  family = Gamma(link = "log")
  )

summary(Sev_Model2)

Sev_Model$aic
Sev_Model2$aic

# Finding the outliers
sev_data |>
  arrange(desc(TotalClaim)) |>
  select(IDpol, TotalClaim) |>
  head(10)

# The cap at 99%ile
cap <- quantile(sev_data$TotalClaim, 0.99); cap

# Winsorization of data
sev_data <- sev_data %>%
  mutate(TotalClaim = pmin(TotalClaim, cap))

# Capped Model
Sev_Model_Capped <- speedglm(
  TotalClaim ~ VehAge + VehBrand + VehGas + 
    DrivAge + BonusMalusGroup + Area + Region,
  data   = sev_data,
  family = Gamma(link = "log")
  )
summary(Sev_Model_Capped)

Sev_Model$aic
Sev_Model_Capped$aic # SIGNIFICANTLY BETTER



# PURE PREMIUM PREDICTION -------------------------------------------------


# Load models if starting fresh
freq_model <- readRDS("models/freq_model.rds")
sev_model  <- readRDS("models/sev_model.rds")
Claim_Table <- readRDS("data/Claim_Table.rds")

# Finding most common values for these covariates as they are not going to be
# used 
table(Claim_Table$VehGas) |>
  sort(decreasing = TRUE) |>
  head()
table(Claim_Table$Area) |>
  sort(decreasing = TRUE) |>
  head()



# Create a new profile to predict on {Factors chosen by choice}
new_policy <- data.frame(
  VehAge          = 5,
  VehBrand        = factor("B1",
                           levels = levels(Claim_Table$VehBrand)),
  VehGas          = factor("Regular",
                           levels = levels(Claim_Table$VehGas)),
  DrivAge         = 35,
  BonusMalusGroup = factor("Neutral",
                           levels = levels(Claim_Table$BonusMalusGroup)),
  Area            = factor("C", levels = levels(Claim_Table$Area)),
  Region          = factor("Centre",
                           levels = levels(Claim_Table$Region)),
  Exposure        = 1
  )

# Predict
freq_pred <- predict(freq_model, newdata = new_policy, type = "response")
sev_pred  <- predict(sev_model,  newdata = new_policy, type = "response")

# Pure Premium
pure_premium <- freq_pred * sev_pred

cat("Expected Claim Frequency:", round(freq_pred, 4), "\n")
cat("Expected Claim Severity: €", round(sev_pred, 2), "\n")
cat("Pure Premium:            €", round(pure_premium, 2), "\n")

