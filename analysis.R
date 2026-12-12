# ============================================================
# CANADIAN WAGE GROWTH AND PURCHASING POWER ANALYSIS
# Author: Estella Li
# Study Period: 2015-2025
#
# Data Sources:
# Statistics Canada Table 14-10-0064-01
# Statistics Canada Table 18-10-0005-01
# ============================================================


# ============================================================
# 1. INSTALL AND LOAD PACKAGES
# ============================================================

packages <- c("tidyverse", "scales", "janitor")

for (pkg in packages) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    install.packages(pkg)
  }
}

library(tidyverse)
library(scales)
library(janitor)

options(timeout = 600)


# ============================================================
# 2. CREATE PROJECT FOLDERS
# ============================================================

dir.create("data", showWarnings = FALSE)
dir.create("figures", showWarnings = FALSE)
dir.create("results", showWarnings = FALSE)


# ============================================================
# 3. DOWNLOAD STATISTICS CANADA DATASETS
# ============================================================

# Employee wages by industry, annual
wage_url <- paste0(
  "https://www150.statcan.gc.ca/n1/tbl/csv/",
  "14100064-eng.zip"
)

# Consumer Price Index, annual average
cpi_url <- paste0(
  "https://www150.statcan.gc.ca/n1/tbl/csv/",
  "18100005-eng.zip"
)

# Download and extract wage dataset
if (!file.exists("data/14100064.csv")) {
  
  download.file(
    wage_url,
    destfile = "data/wages.zip",
    mode = "wb"
  )
  
  unzip(
    "data/wages.zip",
    exdir = "data"
  )
}

# Download and extract CPI dataset
if (!file.exists("data/18100005.csv")) {
  
  download.file(
    cpi_url,
    destfile = "data/cpi.zip",
    mode = "wb"
  )
  
  unzip(
    "data/cpi.zip",
    exdir = "data"
  )
}

print(list.files("data"))


# ============================================================
# 4. IMPORT RAW DATASETS
# ============================================================

wages_raw <- read_csv(
  "data/14100064.csv",
  show_col_types = FALSE
) %>%
  clean_names()

cpi_raw <- read_csv(
  "data/18100005.csv",
  show_col_types = FALSE
) %>%
  clean_names()

# Inspect datasets
glimpse(wages_raw)
glimpse(cpi_raw)

print(names(wages_raw))
print(names(cpi_raw))


# ============================================================
# 5. CLEAN WAGE DATA
# ============================================================

# Identify industry classification column
industry_col <- grep(
  "industry|naics",
  names(wages_raw),
  value = TRUE
)[1]

# Inspect categories
print(unique(wages_raw$wages))
print(unique(wages_raw$gender))
print(unique(wages_raw$age_group))
print(unique(wages_raw$type_of_work))

# Filter relevant wage observations
wages <- wages_raw %>%
  filter(
    ref_date >= 2015,
    ref_date <= 2025,
    geo %in% c("Canada", "Alberta"),
    wages == "Average hourly wage rate",
    age_group == "15 years and over",
    str_detect(
      gender,
      regex(
        "total|both sexes|all genders",
        ignore_case = TRUE
      )
    ),
    str_detect(
      type_of_work,
      regex(
        "both|total",
        ignore_case = TRUE
      )
    )
  ) %>%
  transmute(
    year = as.integer(ref_date),
    geography = geo,
    industry = .data[[industry_col]],
    nominal_wage = value
  ) %>%
  drop_na(nominal_wage) %>%
  arrange(geography, industry, year)

# Validate wage data
stopifnot(nrow(wages) > 0)

stopifnot(
  !anyDuplicated(
    wages[c("year", "geography", "industry")]
  )
)

print(dim(wages))
print(unique(wages$industry))
print(head(wages))


# ============================================================
# 6. CLEAN CONSUMER PRICE INDEX DATA
# ============================================================

# Identify product classification column
product_col <- grep(
  "products_and_product_groups",
  names(cpi_raw),
  value = TRUE
)[1]

# Select all-items CPI
cpi <- cpi_raw %>%
  filter(
    ref_date >= 2015,
    ref_date <= 2025,
    geo %in% c("Canada", "Alberta"),
    .data[[product_col]] == "All-items"
  ) %>%
  transmute(
    year = as.integer(ref_date),
    geography = geo,
    cpi = value
  ) %>%
  drop_na(cpi) %>%
  arrange(geography, year)

# Validate CPI data
stopifnot(nrow(cpi) == 22)

stopifnot(
  !anyDuplicated(cpi[c("year", "geography")])
)

stopifnot(all(cpi$cpi > 0))

print(cpi)


# ============================================================
# 7. MERGE WAGE AND CPI DATA
# ============================================================

economic_data <- wages %>%
  left_join(
    cpi,
    by = c("year", "geography")
  )

# Validate merged dataset
stopifnot(nrow(economic_data) > 0)
stopifnot(!anyNA(economic_data$cpi))

stopifnot(
  !anyDuplicated(
    economic_data[c(
      "year",
      "geography",
      "industry"
    )]
  )
)

print(head(economic_data))


# ============================================================
# 8. CALCULATE ECONOMIC INDICATORS
# ============================================================

# Use 2015 as the base year
base_cpi <- cpi %>%
  filter(year == 2015) %>%
  select(
    geography,
    base_cpi = cpi
  )

economic_data <- economic_data %>%
  left_join(
    base_cpi,
    by = "geography"
  ) %>%
  group_by(geography, industry) %>%
  arrange(year, .by_group = TRUE) %>%
  mutate(
    
    # Real hourly wage in 2015 dollars
    real_wage =
      nominal_wage * base_cpi / cpi,
    
    # Annual nominal wage growth (%)
    nominal_growth = if_else(
      year - lag(year) == 1,
      (nominal_wage / lag(nominal_wage) - 1) * 100,
      NA_real_
    ),
    
    # Annual inflation rate (%)
    inflation = if_else(
      year - lag(year) == 1,
      (cpi / lag(cpi) - 1) * 100,
      NA_real_
    ),
    
    # Annual real wage growth (%)
    real_growth = if_else(
      year - lag(year) == 1,
      (real_wage / lag(real_wage) - 1) * 100,
      NA_real_
    ),
    
    # Purchasing power index (2015 = 100)
    purchasing_power_index =
      real_wage / real_wage[match(2015, year)] * 100
    
  ) %>%
  ungroup()

# Export cleaned dataset
write_csv(
  economic_data,
  "results/economic_data.csv"
)

print(head(economic_data))


# ============================================================
# 9. EXTRACT AGGREGATE WAGE DATA
# ============================================================

overall <- economic_data %>%
  filter(
    str_detect(
      industry,
      regex(
        "^total.*industr|^all industries$",
        ignore_case = TRUE
      )
    )
  ) %>%
  arrange(geography, year)

# Validate aggregate observations
stopifnot(nrow(overall) == 22)

stopifnot(
  !anyDuplicated(
    overall[c("year", "geography")]
  )
)

canada <- overall %>%
  filter(geography == "Canada")

alberta <- overall %>%
  filter(geography == "Alberta")

print(overall)


# ============================================================
# 10. SUMMARY STATISTICS
# ============================================================

summary_stats <- overall %>%
  group_by(geography) %>%
  summarise(
    
    mean_nominal_wage =
      mean(nominal_wage),
    
    mean_real_wage =
      mean(real_wage),
    
    mean_annual_wage_growth =
      mean(nominal_growth, na.rm = TRUE),
    
    mean_annual_inflation =
      mean(inflation, na.rm = TRUE),
    
    mean_annual_real_growth =
      mean(real_growth, na.rm = TRUE),
    
    sd_real_growth =
      sd(real_growth, na.rm = TRUE),
    
    years_with_real_wage_decline =
      sum(real_growth < 0, na.rm = TRUE),
    
    .groups = "drop"
    
  ) %>%
  mutate(
    across(
      where(is.numeric),
      ~ round(.x, 2)
    )
  )

write_csv(
  summary_stats,
  "results/summary_statistics.csv"
)

print(summary_stats, width = Inf)


# ============================================================
# 11. CUMULATIVE ECONOMIC GROWTH
# ============================================================

cumulative_growth <- overall %>%
  group_by(geography) %>%
  arrange(year, .by_group = TRUE) %>%
  summarise(
    
    wage_2015 = first(nominal_wage),
    
    wage_2025 = last(nominal_wage),
    
    real_wage_2025 = last(real_wage),
    
    nominal_wage_growth =
      (last(nominal_wage) /
         first(nominal_wage) - 1) * 100,
    
    cumulative_inflation =
      (last(cpi) /
         first(cpi) - 1) * 100,
    
    cumulative_real_growth =
      (last(real_wage) /
         first(real_wage) - 1) * 100,
    
    annualized_real_growth =
      ((last(real_wage) /
          first(real_wage))^(1 / 10) - 1) * 100,
    
    .groups = "drop"
    
  ) %>%
  mutate(
    across(
      where(is.numeric),
      ~ round(.x, 2)
    )
  )

write_csv(
  cumulative_growth,
  "results/cumulative_growth.csv"
)

print(cumulative_growth, width = Inf)


# ============================================================
# 12. ECONOMIC PERIOD ANALYSIS
# ============================================================

period_analysis <- overall %>%
  filter(year >= 2016) %>%
  mutate(
    
    period = case_when(
      year <= 2019 ~ "Pre-pandemic",
      year <= 2021 ~ "Pandemic",
      TRUE ~ "Post-pandemic"
    ),
    
    period = factor(
      period,
      levels = c(
        "Pre-pandemic",
        "Pandemic",
        "Post-pandemic"
      )
    )
    
  ) %>%
  group_by(geography, period) %>%
  summarise(
    
    avg_wage_growth =
      mean(nominal_growth, na.rm = TRUE),
    
    avg_inflation =
      mean(inflation, na.rm = TRUE),
    
    avg_real_growth =
      mean(real_growth, na.rm = TRUE),
    
    .groups = "drop"
    
  ) %>%
  mutate(
    across(
      where(is.numeric),
      ~ round(.x, 2)
    )
  )

write_csv(
  period_analysis,
  "results/period_analysis.csv"
)

print(period_analysis, width = Inf)


# ============================================================
# 13. INDUSTRY-LEVEL ANALYSIS
# ============================================================

# Select major industry groups to reduce overlapping
# industry classifications.

major_industries <- c(
  "Agriculture",
  "Forestry, fishing, mining, quarrying, oil and gas",
  "Utilities",
  "Construction",
  "Manufacturing",
  "Wholesale and retail trade",
  "Transportation and warehousing",
  "Finance, insurance, real estate, rental and leasing",
  "Professional, scientific and technical services",
  "Business, building and other support services",
  "Educational services",
  "Health care and social assistance",
  "Information, culture and recreation",
  "Accommodation and food services",
  "Other services",
  "Public administration"
)

industry_pattern <- paste0(
  "^(",
  paste(major_industries, collapse = "|"),
  ")($|\\s|\\[|\\()"
)

industry_growth <- economic_data %>%
  filter(
    geography == "Canada",
    year %in% c(2015, 2025),
    str_detect(
      industry,
      regex(
        industry_pattern,
        ignore_case = TRUE
      )
    )
  ) %>%
  select(
    industry,
    year,
    nominal_wage,
    real_wage
  ) %>%
  pivot_wider(
    names_from = year,
    values_from = c(
      nominal_wage,
      real_wage
    )
  ) %>%
  drop_na() %>%
  mutate(
    
    nominal_growth_pct =
      (nominal_wage_2025 /
         nominal_wage_2015 - 1) * 100,
    
    real_growth_pct =
      (real_wage_2025 /
         real_wage_2015 - 1) * 100,
    
    direction = if_else(
      real_growth_pct >= 0,
      "Increase",
      "Decrease"
    )
    
  ) %>%
  arrange(desc(real_growth_pct))

stopifnot(nrow(industry_growth) > 0)

write_csv(
  industry_growth,
  "results/industry_growth.csv"
)

print(industry_growth, width = Inf)


# ============================================================
# 14. ESTABLISH VISUALIZATION THEME
# ============================================================

navy <- "#17365D"
teal <- "#008F83"
orange <- "#D97706"
red <- "#B91C1C"

theme_econ <- theme_minimal(base_size = 12) +
  theme(
    plot.title = element_text(
      face = "bold",
      size = 17
    ),
    plot.subtitle = element_text(
      size = 11,
      color = "grey40"
    ),
    plot.caption = element_text(
      size = 9,
      color = "grey45",
      hjust = 0
    ),
    panel.grid.minor = element_blank(),
    legend.position = "bottom",
    axis.title = element_text(size = 11),
    plot.title.position = "plot",
    plot.margin = margin(15, 20, 15, 20),
    plot.background = element_rect(
      fill = "white",
      color = NA
    )
  )

source_note <- paste(
  "Source: Statistics Canada,",
  "Tables 14-10-0064-01 and 18-10-0005-01.",
  "Author's calculations."
)


# ============================================================
# 15. FIGURE 1: NOMINAL VS REAL HOURLY WAGES
# ============================================================

fig1 <- canada %>%
  select(
    year,
    nominal_wage,
    real_wage
  ) %>%
  pivot_longer(
    cols = c(nominal_wage, real_wage),
    names_to = "measure",
    values_to = "wage"
  ) %>%
  mutate(
    measure = recode(
      measure,
      nominal_wage = "Nominal wage",
      real_wage = "Real wage (2015 dollars)"
    )
  ) %>%
  ggplot(
    aes(
      x = year,
      y = wage,
      color = measure
    )
  ) +
  geom_line(linewidth = 1.2) +
  geom_point(size = 2.5) +
  scale_color_manual(
    values = c(
      "Nominal wage" = navy,
      "Real wage (2015 dollars)" = teal
    )
  ) +
  scale_y_continuous(
    labels = label_dollar()
  ) +
  scale_x_continuous(
    breaks = seq(2015, 2025, 2)
  ) +
  labs(
    title = "Are Canadians Actually Earning More?",
    subtitle = paste(
      "Nominal and inflation-adjusted",
      "hourly wages, 2015-2025"
    ),
    x = NULL,
    y = "Average hourly wage",
    color = NULL,
    caption = source_note
  ) +
  theme_econ

print(fig1)

ggsave(
  "figures/01_nominal_vs_real_wages.png",
  plot = fig1,
  width = 10,
  height = 6,
  dpi = 300,
  bg = "white"
)


# ============================================================
# 16. FIGURE 2: WAGE GROWTH VS INFLATION
# ============================================================

fig2 <- canada %>%
  filter(year > 2015) %>%
  select(
    year,
    nominal_growth,
    inflation
  ) %>%
  pivot_longer(
    cols = c(nominal_growth, inflation),
    names_to = "measure",
    values_to = "rate"
  ) %>%
  mutate(
    measure = recode(
      measure,
      nominal_growth = "Wage growth",
      inflation = "Inflation"
    )
  ) %>%
  ggplot(
    aes(
      x = factor(year),
      y = rate,
      fill = measure
    )
  ) +
  geom_col(
    position = "dodge",
    width = 0.75
  ) +
  geom_hline(
    yintercept = 0,
    color = "grey50"
  ) +
  scale_fill_manual(
    values = c(
      "Inflation" = orange,
      "Wage growth" = navy
    )
  ) +
  scale_y_continuous(
    labels = label_number(suffix = "%")
  ) +
  labs(
    title = "Did Wage Growth Keep Pace with Inflation?",
    subtitle = paste(
      "Annual wage growth and",
      "consumer price inflation in Canada"
    ),
    x = NULL,
    y = "Annual percentage change",
    fill = NULL,
    caption = source_note
  ) +
  theme_econ

print(fig2)

ggsave(
  "figures/02_wage_growth_vs_inflation.png",
  plot = fig2,
  width = 10,
  height = 6,
  dpi = 300,
  bg = "white"
)


# ============================================================
# 17. FIGURE 3: CANADA VS ALBERTA PURCHASING POWER
# ============================================================

fig3 <- overall %>%
  ggplot(
    aes(
      x = year,
      y = purchasing_power_index,
      color = geography
    )
  ) +
  geom_hline(
    yintercept = 100,
    linetype = "dashed",
    color = "grey50"
  ) +
  geom_line(linewidth = 1.2) +
  geom_point(size = 2.5) +
  scale_color_manual(
    values = c(
      "Canada" = navy,
      "Alberta" = teal
    )
  ) +
  scale_x_continuous(
    breaks = seq(2015, 2025, 2)
  ) +
  labs(
    title = "Canada vs. Alberta: Purchasing Power",
    subtitle = "Real hourly wage index, 2015 = 100",
    x = NULL,
    y = "Purchasing power index",
    color = NULL,
    caption = source_note
  ) +
  theme_econ

print(fig3)

ggsave(
  "figures/03_canada_vs_alberta.png",
  plot = fig3,
  width = 10,
  height = 6,
  dpi = 300,
  bg = "white"
)


# ============================================================
# 18. FIGURE 4: REAL WAGE GROWTH BY INDUSTRY
# ============================================================

fig4 <- industry_growth %>%
  ggplot(
    aes(
      x = real_growth_pct,
      y = reorder(industry, real_growth_pct),
      fill = direction
    )
  ) +
  geom_col(width = 0.7) +
  geom_vline(
    xintercept = 0,
    color = "grey50"
  ) +
  scale_fill_manual(
    values = c(
      "Increase" = teal,
      "Decrease" = red
    )
  ) +
  scale_x_continuous(
    labels = label_number(suffix = "%")
  ) +
  scale_y_discrete(
    labels = function(x) {
      str_wrap(x, width = 38)
    }
  ) +
  labs(
    title = "Which Industries Gained Purchasing Power?",
    subtitle = paste(
      "Cumulative real hourly wage growth",
      "in Canada, 2015-2025"
    ),
    x = "Real wage growth",
    y = NULL,
    fill = NULL,
    caption = source_note
  ) +
  theme_econ

print(fig4)

ggsave(
  "figures/04_industry_real_wage_growth.png",
  plot = fig4,
  width = 12,
  height = max(
    8,
    nrow(industry_growth) * 0.4 + 2
  ),
  dpi = 300,
  bg = "white"
)


# ============================================================
# 19. FIGURE 5: ANNUAL REAL WAGE GROWTH
# ============================================================

fig5 <- canada %>%
  filter(!is.na(real_growth)) %>%
  mutate(
    direction = if_else(
      real_growth >= 0,
      "Increase",
      "Decrease"
    )
  ) %>%
  ggplot(
    aes(
      x = factor(year),
      y = real_growth,
      fill = direction
    )
  ) +
  geom_col(width = 0.65) +
  geom_hline(
    yintercept = 0,
    color = "grey50"
  ) +
  geom_text(
    aes(
      label = sprintf("%.1f%%", real_growth),
      vjust = if_else(
        real_growth >= 0,
        -0.5,
        1.5
      )
    ),
    size = 3.5
  ) +
  scale_fill_manual(
    values = c(
      "Increase" = teal,
      "Decrease" = red
    )
  ) +
  scale_y_continuous(
    labels = label_number(suffix = "%"),
    expand = expansion(
      mult = c(0.15, 0.15)
    )
  ) +
  labs(
    title = "When Did Canadians Lose Purchasing Power?",
    subtitle = paste(
      "Annual changes in real",
      "hourly wages, 2016-2025"
    ),
    x = NULL,
    y = "Annual real wage growth",
    fill = NULL,
    caption = source_note
  ) +
  theme_econ

print(fig5)

ggsave(
  "figures/05_annual_real_wage_growth.png",
  plot = fig5,
  width = 10,
  height = 6,
  dpi = 300,
  bg = "white"
)


# ============================================================
# 20. IDENTIFY KEY ECONOMIC FINDINGS
# ============================================================

top_industries <- industry_growth %>%
  select(
    industry,
    nominal_growth_pct,
    real_growth_pct
  ) %>%
  slice_max(
    real_growth_pct,
    n = 5,
    with_ties = FALSE
  )

bottom_industries <- industry_growth %>%
  select(
    industry,
    nominal_growth_pct,
    real_growth_pct
  ) %>%
  slice_min(
    real_growth_pct,
    n = 5,
    with_ties = FALSE
  )

declining_years <- overall %>%
  filter(real_growth < 0) %>%
  select(
    geography,
    year,
    nominal_growth,
    inflation,
    real_growth
  )

# Export key findings
write_csv(
  top_industries,
  "results/top_industries.csv"
)

write_csv(
  bottom_industries,
  "results/bottom_industries.csv"
)

write_csv(
  declining_years,
  "results/declining_years.csv"
)


# ============================================================
# 21. PRINT FINAL RESULTS
# ============================================================

cat("\n")
cat("============================================\n")
cat(" CANADIAN WAGE AND PURCHASING POWER ANALYSIS\n")
cat("============================================\n")

cat("\n===== CUMULATIVE ECONOMIC GROWTH =====\n")
print(cumulative_growth, width = Inf)

cat("\n===== SUMMARY STATISTICS =====\n")
print(summary_stats, width = Inf)

cat("\n===== ECONOMIC PERIOD COMPARISON =====\n")
print(period_analysis, width = Inf)

cat("\n===== TOP 5 INDUSTRIES =====\n")
print(top_industries, width = Inf)

cat("\n===== BOTTOM 5 INDUSTRIES =====\n")
print(bottom_industries, width = Inf)

cat("\n===== YEARS OF DECLINING PURCHASING POWER =====\n")
print(declining_years, width = Inf)

cat("\n===== PROJECT FILES =====\n")
print(list.files("figures"))
print(list.files("results"))


# ============================================================
# 22. SAVE COMPLETE RESULTS TO TEXT FILE
# ============================================================

capture.output(
  {
    cat("CANADIAN WAGE AND PURCHASING POWER ANALYSIS\n")
    cat("Study Period: 2015-2025\n")
    
    cat("\n===== CUMULATIVE GROWTH =====\n")
    print(cumulative_growth, width = Inf)
    
    cat("\n===== SUMMARY STATISTICS =====\n")
    print(summary_stats, width = Inf)
    
    cat("\n===== ECONOMIC PERIOD COMPARISON =====\n")
    print(period_analysis, width = Inf)
    
    cat("\n===== TOP 5 INDUSTRIES =====\n")
    print(top_industries, width = Inf)
    
    cat("\n===== BOTTOM 5 INDUSTRIES =====\n")
    print(bottom_industries, width = Inf)
    
    cat("\n===== DECLINING YEARS =====\n")
    print(declining_years, width = Inf)
    
    cat("\n===== SESSION INFORMATION =====\n")
    print(sessionInfo())
  },
  file = "results/final_results.txt"
)


# ============================================================
# 23. COMPLETION MESSAGE
# ============================================================

cat("\n============================================\n")
cat("ANALYSIS COMPLETE!\n")
cat("============================================\n")
cat("Cleaned data saved in: results/\n")
cat("Visualizations saved in: figures/\n")
cat("Full report output: results/final_results.txt\n")
cat("============================================\n")