# Beyond Nominal Wages
### Purchasing Power and Regional Wage Disparities in Canada (2015–2025)

**Author:** Estella Li  
**Tools:** R, tidyverse, ggplot2, janitor  
**Areas:** Applied economics, labour economics, statistical analysis

## Overview

This project investigates whether nominal hourly wage growth has kept pace with consumer price inflation in Canada, with particular attention to Alberta and differences across 16 major industry groups. It uses 418 merged annual wage and price observations, including industry aggregates.

[Read the revised LaTeX manuscript](main.tex). The compiled paper, original figures and R script have not yet been uploaded.

## Key findings

| Indicator, 2015–2025 | Canada | Alberta |
|---|---:|---:|
| Nominal hourly wage growth | 40.70% | 24.87% |
| Cumulative inflation | 29.70% | 28.80% |
| Real hourly wage growth | 8.48% | -3.04% |
| Annualized real wage growth | 0.82% | -0.31% |

- Alberta lagged Canada's real wage growth by **11.52 percentage points**, despite slightly lower cumulative inflation.
- In 2022, real hourly wages fell 2.44% nationally and 4.82% in Alberta.
- Business, building and other support services led national industry real wage growth (+17.56%), while educational services declined slightly (-0.69%).

## Regional purchasing power

*Figure: Canada and Alberta real wage indices (pending upload).*

## National wage trends

*Figure: Nominal and real wages (pending upload).*

## Industry comparisons

*Figure: Industry real wage growth (pending upload).*



## Data and methodology

- [Statistics Canada: Employee wages by industry, annual (14-10-0064-01)](https://www150.statcan.gc.ca/t1/tbl1/en/tv.action?pid=1410006401)
- [Statistics Canada: Consumer Price Index, annual average, not seasonally adjusted (18-10-0005-01)](https://www150.statcan.gc.ca/t1/tbl1/en/tv.action?pid=1810000501)

Annual average hourly wages for employees aged 15 and over are matched to each geography's all-items CPI. Real wages are calculated as `nominal wage * CPI_2015 / CPI_current`. The purchasing power index sets each series' 2015 real wage to 100. Annual and cumulative growth rates are calculated as percentage changes, and the national aggregate is taken directly from Statistics Canada rather than averaging industry means.

## Reproduce the analysis (once the R script is uploaded)

1. Install R and RStudio.
2. Download or clone this repository and open `analysis.R` with the working directory set to the repository root.
3. Run `source("analysis.R")` in the R console. The script installs missing packages, downloads and extracts the two raw datasets, and generates the tables and charts.
4. Review the `results/` and `figures/` directories.

The supplied outputs were generated with R 4.5.2. Future Statistics Canada revisions or category changes may affect exact replication. Raw data are not bundled; internet access is needed to download them.

## Intended repository structure

```text
analysis.R                     Reproducible R analysis
Research_Paper.pdf             Revised academic research paper
main.tex                       LaTeX source
figures/                       Five original visualizations
results/                       Cleaned data and summary tables
README.md                      Project documentation
```

## Limitations

This is a descriptive analysis of average employee hourly wages, not individual wage trajectories or causal effects. Workforce composition can change over time; CPI does not capture each household's specific cost increases or relative price levels between provinces. Hourly wages also exclude hours worked, taxes and other income. Canada includes Alberta. Survey uncertainty is not modeled.