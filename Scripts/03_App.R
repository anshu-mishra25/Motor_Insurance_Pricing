library(shiny)
library(tidyverse)
library(speedglm)
library(bslib)

# Load models and data
freq_model  <- readRDS("models/freq_model.rds")
sev_model   <- readRDS("models/sev_model.rds")
Claim_Table <- readRDS("data/freMTPL2freq_clean.rds")

# Custom theme
app_theme <- bs_theme(
  bg        = "#f8f9fa",
  fg        = "#1a1a2e",
  primary   = "#1d3557",
  secondary = "#457b9d",
  base_font = font_google("IBM Plex Sans"),
  heading_font = font_google("IBM Plex Sans"),
  bootswatch = "flatly"
)

ui <- fluidPage(
  theme = app_theme,
  
  # Custom CSS
  tags$style(HTML("
    .app-header {
      background: linear-gradient(135deg, #1d3557 0%, #457b9d 100%);
      color: white;
      padding: 24px 32px;
      margin-bottom: 28px;
      border-radius: 0 0 12px 12px;
    }
    .app-header h2 { 
      margin: 0; 
      font-weight: 700; 
      font-size: 1.8rem;
    }
    .app-header p  { 
      margin: 4px 0 0; 
      opacity: 0.85; 
      font-size: 0.95rem;
    }
    .input-card {
      background: white;
      border-radius: 12px;
      padding: 24px;
      box-shadow: 0 2px 12px rgba(0,0,0,0.07);
    }
    .result-card {
      background: white;
      border-radius: 12px;
      padding: 28px;
      box-shadow: 0 2px 12px rgba(0,0,0,0.07);
      margin-bottom: 20px;
    }
    .premium-display {
      background: linear-gradient(135deg, #1d3557 0%, #457b9d 100%);
      color: white;
      border-radius: 12px;
      padding: 32px;
      text-align: center;
      box-shadow: 0 4px 20px rgba(29,53,87,0.3);
      margin-bottom: 20px;
    }
    .premium-display .label {
      font-size: 0.9rem;
      opacity: 0.85;
      text-transform: uppercase;
      letter-spacing: 1.5px;
      margin-bottom: 8px;
    }
    .premium-display .amount {
      font-size: 3rem;
      font-weight: 700;
      line-height: 1;
    }
    .metric-row {
      display: flex;
      justify-content: space-between;
      align-items: center;
      padding: 14px 0;
      border-bottom: 1px solid #f0f0f0;
    }
    .metric-row:last-child { border-bottom: none; }
    .metric-label {
      color: #6c757d;
      font-size: 0.9rem;
      font-weight: 500;
    }
    .metric-value {
      font-weight: 600;
      color: #1d3557;
      font-size: 1rem;
    }
    .section-title {
      font-size: 0.75rem;
      text-transform: uppercase;
      letter-spacing: 1.5px;
      color: #6c757d;
      font-weight: 600;
      margin-bottom: 16px;
    }
    .btn-primary {
      width: 100%;
      padding: 12px;
      font-weight: 600;
      font-size: 1rem;
      border-radius: 8px;
      margin-top: 8px;
    }
  ")),
  
  # Header
  div(class = "app-header",
      h2("Motor Insurance Premium Estimator"),
      p("Estimating an annual pure premium using a Frequency-Severity GLM model")
  ),
  
  
  # Main layout
  div(style = "padding: 0 24px 24px;",
      fluidRow(
        
        # Left — Inputs
        column(4,
               div(class = "input-card",
                   p(class = "section-title", "Policy Details"),
                   
                   sliderInput("driv_age", "Driver Age",
                               min = 18, max = 90, value = 35),
                   
                   sliderInput("veh_age", "Vehicle Age (years)",
                               min = 0, max = 20, value = 5),
                   
                   selectInput("veh_brand", "Vehicle Brand",
                               choices = c("Brand 1"  = "B1",  "Brand 2"  = "B2",
                                           "Brand 3"  = "B3",  "Brand 4"  = "B4",
                                           "Brand 5"  = "B5",  "Brand 6"  = "B6",
                                           "Brand 10" = "B10", "Brand 11" = "B11",
                                           "Brand 12" = "B12", "Brand 13" = "B13",
                                           "Brand 14" = "B14")),
                   
                   selectInput("veh_gas", "Fuel Type",
                               choices = c("Regular", "Diesel")),
                   
                   selectInput("region", "Region",
                               choices = levels(Claim_Table$Region)),
                   
                   selectInput("bonus_malus", "Bonus Malus",
                               choices = c("Bonus", "Neutral", "Malus")),
                   
                   actionButton("calc", "Estimate Premium",
                                class = "btn-primary btn-block")
               )
        ),
        
        # Right — Outputs
        column(8,
               uiOutput("results_ui")
        )
      )
  ),
  
  # Footer
  tags$hr(style = "margin: 8px 24px; border-color: #e0e0e0;"),
  div(style = "padding: 12px 24px 24px; color: #6c757d; font-size: 0.85rem;",
      fluidRow(
        column(6,
               p(tags$strong("Dataset: "), 
                 "French Motor Third-Party Liability (MTPL) — ",
                 tags$a("CASdatasets", 
                        href   = "http://cas.uqam.ca/pub/R/", 
                        target = "_blank")),
               p(tags$strong("Methodology: "), 
                 "Poisson GLM (claim frequency) × Gamma GLM (claim severity)"),
               p(tags$em("Pure premium estimates are for educational purposes only."))
        ),
        column(6, style = "text-align: right;",
               p(tags$strong("Built by: "), "Anshu Mishra"),
               p(tags$a(icon("linkedin"), " LinkedIn", 
                        href   = "https://www.linkedin.com/in/anshu-mishra-b06176287/", 
                        target = "_blank",
                        style  = "margin-right: 16px; color: #0077b5;"
               ),
               tags$a(icon("github"), " GitHub", 
                      href   = "https://github.com/yourrepo",  # replace
                      target = "_blank",
                      style  = "color: #1d3557;"
               )
               )
        )
      )
  )
)

server <- function(input, output) {
  result <- eventReactive(input$calc, {
    new_policy <- data.frame(
      DrivAge         = input$driv_age,
      VehAge          = input$veh_age,
      VehBrand        = factor(input$veh_brand,
                               levels = levels(Claim_Table$VehBrand)),
      VehGas          = factor(input$veh_gas,
                               levels = levels(Claim_Table$VehGas)),
      Region          = factor(input$region,
                               levels = levels(Claim_Table$Region)),
      BonusMalusGroup = factor(input$bonus_malus,
                               levels = levels(Claim_Table$BonusMalusGroup)),
      Area            = factor("C",
                               levels = levels(Claim_Table$Area)),
      Exposure        = 1
    )
    
    freq_pred    <- predict(freq_model, newdata = new_policy, type = "response")
    sev_pred     <- predict(sev_model,  newdata = new_policy, type = "response")
    pure_premium <- freq_pred * sev_pred
    
    list(freq = freq_pred, sev = sev_pred, premium = pure_premium)
  })
  
  output$results_ui <- renderUI({
    req(result())
    r <- result()
    
    tagList(
      # Pure Premium card
      div(class = "premium-display",
          div(class = "label", "Estimated Annual Pure Premium"),
          div(class = "amount", paste0("€", format(round(r$premium, 2),
                                                   big.mark = ",")))
      ),
      
      # Breakdown card
      div(class = "result-card",
          p(class = "section-title", "Premium Breakdown"),
          
          div(class = "metric-row",
              span(class = "metric-label", "Expected Claim Frequency"),
              span(class = "metric-value", round(r$freq, 4))
          ),
          div(class = "metric-row",
              span(class = "metric-label", "Expected Claim Severity"),
              span(class = "metric-value", paste0("€",
                                                  format(round(r$sev, 2),
                                                              big.mark = ",")))
          ),
          div(class = "metric-row",
              span(class = "metric-label", "Expected Pure Premium (Freq × Sev)"),
              span(class = "metric-value", paste0("€",
                                                  format(round(r$premium, 2),
                                                              big.mark = ",")))
          )
      )
    )
  })
}

shinyApp(ui, server)
