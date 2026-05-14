
# DESCRIPTION

# In the two datasets freMTPL2freq, freMTPL2sev, risk features are collected 
# for 677,991 motor third-part liability policies (observed mostly on one year). 
# In addition, we have claim numbers by policy as well as the corresponding 
# claim amounts. freMTPL2freq contains the risk features and the claim number 
# while freMTPL2sev contains the claim amount and the corresponding policy ID.
# Some claim amounts of freMTPL2sev are fixed claim amounts based on the French 
# IRSA-IDA claim convention, 
# see e.g.~https://www.index-assurance.fr/pratique/sinistre/convention-irsa.

# install.packages("tidyverse")
library(tidyverse)

# Loading data sets
claim_freq <- read.csv("data/freMTPL2freq.csv")
claim_sev <- read.csv("data/freMTPL2sev.csv")

# Claim frequency
glimpse(claim_freq)

# Checking missing values
colSums(is.na(claim_freq))
# No missing values found

# Claim frequency distribution
table(claim_freq$ClaimNb)

Claim_Table <- cbind(claim_freq,
                     Claim_Rate = claim_freq$ClaimNb/claim_freq$Exposure)

glimpse(Claim_Table)
summary(Claim_Table)

# Taking a sample of 20000 data from the data set because 600,000+ is a huge
# amount of data to plot
sampled_Claims <- 
  Claim_Table |> 
  sample_n(20000)


# By Driver Age
sampled_Claims |>
  ggplot(aes(x = DrivAge, y = Claim_Rate)) +
  geom_smooth(method = "loess", se = TRUE, color = "steelblue") +
  labs(title = "Claim Rate by Driver Age",
       x = "Driver Age", y = "Claim Rate") +
  theme_minimal()


# By Bonus Malus

# As per the description of the data set:
# BonusMalus Bonus/malus, between 50 and 350: <100 means bonus, >100 means malus
# in France.

# So, we need to differentiate the data set in less than, equal and more than
# 100 of range.

Claim_Table |>
  mutate(
    BonusMalusGroup = case_when(
      BonusMalus < 100 ~ "Bonus (<100)",
      BonusMalus == 100 ~ "Neutral (100)",
      BonusMalus > 100 ~ "Malus (>100)"
    ),
    BonusMalusGroup = factor(BonusMalusGroup,
                             levels = c("Bonus (<100)",
                                        "Neutral (100)",
                                        "Malus (>100)")
                             )
  ) |>
  group_by(BonusMalusGroup) |>
  summarise(AvgClaimRate = mean(Claim_Rate)) |>
  ggplot(aes(x = BonusMalusGroup, y = AvgClaimRate, fill = BonusMalusGroup)) +
  geom_col() +
  labs(title = "Average Claim Rate by Bonus Malus Group",
       x = "Bonus Malus Group", y = "Average Claim Rate") +
  theme_minimal() +
  theme(legend.position = "none")


# By Vehicle Power

sampled_Claims |>
  ggplot(aes(x = VehPower, y = Claim_Rate)) +
  geom_smooth(method = "loess", se = TRUE, color = "steelblue") +
  labs(title = "Claim Rate by Vehicle's Power",
       x = "Vehicle Power", y = "Claim Rate") +
  theme_minimal()
# Leaving it for now, doesn't seem like a good criteria to work with in our 
# model