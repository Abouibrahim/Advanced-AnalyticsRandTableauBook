## AI-Powered Insight Generation
## Automated narrative insights from data patterns

library(tidyverse)
library(logger)
library(gt)
library(ggiraph)
library(plotly)

#' Generate Automated Insights
#'
#' Creates narrative insights from data and model results
#' @param data Feature data
#' @param model Trained model
#' @param metrics Model metrics
#' @return List of insights
#' @export
generate_insights <- function(data, model, metrics) {
  log_info("Generating automated insights from data patterns")

  insights <- list()

  ## 1. Churn Rate Analysis
  churn_rate <- mean(data$churn) * 100
  insights$churn_overview <- glue::glue(
    "Overall churn rate is {round(churn_rate, 1)}%. ",
    "This means {round(sum(data$churn))} out of {nrow(data)} customers ",
    "have churned."
  )

  ## 2. High-Risk Segments
  segment_risk <- data |>
    group_by(customer_segment) |>
    summarise(
      churn_rate = mean(churn) * 100,
      count = n(),
      .groups = "drop"
    ) |>
    arrange(desc(churn_rate))

  highest_risk_segment <- segment_risk$customer_segment[1]
  highest_risk_rate <- segment_risk$churn_rate[1]

  insights$segment_risk <- glue::glue(
    "The '{highest_risk_segment}' segment shows the highest churn rate ",
    "at {round(highest_risk_rate, 1)}%, indicating a need for targeted ",
    "retention strategies in this group."
  )

  ## 3. Satisfaction Impact
  satisfaction_impact <- data |>
    group_by(satisfaction_score) |>
    summarise(churn_rate = mean(churn) * 100, .groups = "drop")

  insights$satisfaction <- glue::glue(
    "Customers with satisfaction scores of 1-2 have a churn rate of ",
    "{round(mean(data$churn[data$satisfaction_score <= 2]) * 100, 1)}%, ",
    "compared to {round(mean(data$churn[data$satisfaction_score >= 4]) * 100, 1)}% ",
    "for highly satisfied customers (4-5 rating)."
  )

  ## 4. Product Engagement
  product_analysis <- data |>
    group_by(num_products) |>
    summarise(
      churn_rate = mean(churn) * 100,
      avg_balance = mean(account_balance),
      count = n(),
      .groups = "drop"
    )

  optimal_products <- product_analysis |>
    filter(churn_rate == min(churn_rate)) |>
    pull(num_products)

  insights$product_engagement <- glue::glue(
    "Customers with {optimal_products} products show the lowest churn rate. ",
    "Cross-selling opportunities exist for customers with fewer products."
  )

  ## 5. Tenure Patterns
  avg_tenure_churned <- mean(data$tenure_months[data$churn == 1])
  avg_tenure_retained <- mean(data$tenure_months[data$churn == 0])

  insights$tenure <- glue::glue(
    "Churned customers have an average tenure of {round(avg_tenure_churned, 1)} months, ",
    "while retained customers average {round(avg_tenure_retained, 1)} months. ",
    "Early intervention programs are critical in the first year."
  )

  ## 6. Geography Insights
  geo_churn <- data |>
    group_by(geography) |>
    summarise(churn_rate = mean(churn) * 100, .groups = "drop") |>
    arrange(desc(churn_rate))

  insights$geography <- glue::glue(
    "Geographic analysis reveals that {geo_churn$geography[1]} has the highest ",
    "churn rate ({round(geo_churn$churn_rate[1], 1)}%), while ",
    "{geo_churn$geography[nrow(geo_churn)]} has the lowest ",
    "({round(geo_churn$churn_rate[nrow(geo_churn)], 1)}%)."
  )

  ## 7. Model Performance Insight
  if (!is.null(metrics)) {
    roc_auc <- metrics$metrics |>
      filter(.metric == "roc_auc") |>
      pull(.estimate)

    insights$model_performance <- glue::glue(
      "The predictive model achieves an ROC AUC of {round(roc_auc, 3)}, ",
      "indicating {if(roc_auc > 0.8) 'strong' else 'moderate'} predictive power. ",
      "This enables proactive identification of at-risk customers."
    )
  }

  ## 8. Action Recommendations
  insights$recommendations <- c(
    "1. Launch targeted retention campaign for customers with satisfaction scores below 3",
    "2. Implement early warning system for customers in first 6 months",
    "3. Develop cross-sell programs to increase product adoption",
    glue::glue("4. Focus retention efforts on '{highest_risk_segment}' segment"),
    "5. Investigate root causes of dissatisfaction in high-churn geographies"
  )

  log_info("Generated {length(insights)} automated insights")

  insights
}

#' Create Interactive Visualizations
#'
#' Modern interactive plots with ggiraph and plotly
#' @param data Feature data
#' @param model Trained model
#' @return List of plot objects
#' @export
create_interactive_plots <- function(data, model = NULL) {
  log_info("Creating interactive visualizations")

  plots <- list()

  ## 1. Interactive Churn by Segment (ggiraph)
  p1 <- data |>
    count(customer_segment, churn) |>
    group_by(customer_segment) |>
    mutate(pct = n / sum(n) * 100) |>
    filter(churn == 1) |>
    ggplot(aes(x = reorder(customer_segment, pct), y = pct)) +
    geom_col_interactive(
      aes(
        fill = customer_segment,
        tooltip = paste0(customer_segment, ": ", round(pct, 1), "% churn"),
        data_id = customer_segment
      ),
      width = 0.7
    ) +
    coord_flip() +
    scale_fill_viridis_d(option = "plasma") +
    labs(
      title = "Churn Rate by Customer Segment",
      subtitle = "Hover for details",
      x = "Segment",
      y = "Churn Rate (%)"
    ) +
    theme_minimal(base_size = 14) +
    theme(legend.position = "none")

  plots$churn_by_segment <- girafe(ggobj = p1)

  ## 2. Satisfaction vs Churn (plotly)
  p2 <- data |>
    count(satisfaction_score, churn) |>
    group_by(satisfaction_score) |>
    mutate(pct = n / sum(n) * 100) |>
    filter(churn == 1) |>
    plot_ly(
      x = ~satisfaction_score,
      y = ~pct,
      type = "bar",
      text = ~paste0("Score: ", satisfaction_score, "<br>Churn: ", round(pct, 1), "%"),
      hoverinfo = "text",
      marker = list(
        color = ~pct,
        colorscale = "Reds",
        showscale = TRUE,
        colorbar = list(title = "Churn %")
      )
    ) |>
    layout(
      title = "Churn Rate by Satisfaction Score",
      xaxis = list(title = "Satisfaction Score"),
      yaxis = list(title = "Churn Rate (%)"),
      hovermode = "closest"
    )

  plots$satisfaction_churn <- p2

  ## 3. Customer Lifetime Value Distribution (plotly)
  p3 <- plot_ly(
    data = data,
    x = ~estimated_clv,
    color = ~as.factor(churn),
    colors = c("#2ecc71", "#e74c3c"),
    type = "histogram",
    alpha = 0.6,
    nbinsx = 50
  ) |>
    layout(
      title = "Customer Lifetime Value Distribution",
      xaxis = list(title = "Estimated CLV ($)"),
      yaxis = list(title = "Count"),
      barmode = "overlay",
      legend = list(title = list(text = "Churned"))
    )

  plots$clv_distribution <- p3

  ## 4. Feature Correlation Heatmap
  numeric_cols <- data |>
    select(where(is.numeric)) |>
    select(-matches("customer_id|churn")) |>
    cor(use = "complete.obs")

  p4 <- plot_ly(
    z = numeric_cols,
    x = colnames(numeric_cols),
    y = colnames(numeric_cols),
    type = "heatmap",
    colorscale = "RdBu",
    zmid = 0
  ) |>
    layout(
      title = "Feature Correlation Matrix",
      xaxis = list(tickangle = -45),
      yaxis = list(autorange = "reversed")
    )

  plots$correlation_matrix <- p4

  ## 5. Engagement Score vs Churn
  p5 <- data |>
    sample_n(min(1000, nrow(data))) |>  # Sample for performance
    ggplot(aes(x = engagement_score, y = estimated_clv, color = as.factor(churn))) +
    geom_point_interactive(
      aes(
        tooltip = paste0(
          "Engagement: ", round(engagement_score, 1),
          "\nCLV: $", round(estimated_clv, 0),
          "\nChurned: ", ifelse(churn == 1, "Yes", "No")
        ),
        data_id = customer_id
      ),
      alpha = 0.6,
      size = 2
    ) +
    scale_color_manual(
      values = c("0" = "#2ecc71", "1" = "#e74c3c"),
      labels = c("Retained", "Churned")
    ) +
    labs(
      title = "Engagement Score vs Customer Lifetime Value",
      subtitle = "Interactive scatter plot (hover for details)",
      x = "Engagement Score",
      y = "Estimated CLV ($)",
      color = "Status"
    ) +
    theme_minimal(base_size = 14) +
    theme(legend.position = "bottom")

  plots$engagement_clv <- girafe(ggobj = p5)

  log_info("Created {length(plots)} interactive visualizations")

  plots
}

#' Format Insights as HTML Report
#'
#' Create beautiful HTML output with gt
#' @param insights List of insights
#' @return gt table
#' @export
format_insights_report <- function(insights) {
  # Convert insights to tibble
  insight_df <- tibble(
    category = c(
      "Churn Overview",
      "High-Risk Segments",
      "Satisfaction Impact",
      "Product Engagement",
      "Tenure Patterns",
      "Geographic Trends"
    ),
    insight = c(
      insights$churn_overview,
      insights$segment_risk,
      insights$satisfaction,
      insights$product_engagement,
      insights$tenure,
      insights$geography
    )
  )

  # Create gt table
  insight_df |>
    gt() |>
    tab_header(
      title = md("**AI-Powered Business Insights**"),
      subtitle = "Automated analysis of customer churn patterns"
    ) |>
    cols_label(
      category = "Category",
      insight = "Key Finding"
    ) |>
    tab_style(
      style = cell_text(weight = "bold"),
      locations = cells_body(columns = category)
    ) |>
    tab_style(
      style = cell_fill(color = "#f8f9fa"),
      locations = cells_body(rows = seq(2, nrow(insight_df), 2))
    ) |>
    tab_options(
      table.font.size = 13,
      heading.background.color = "#2c3e50",
      heading.title.font.size = 20,
      column_labels.font.weight = "bold"
    ) |>
    cols_width(
      category ~ px(180),
      insight ~ px(500)
    )
}
