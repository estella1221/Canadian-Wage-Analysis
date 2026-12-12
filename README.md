# Real Wage Growth and Regional Disparities in Canada, 2015–2025

**Estella Li | Independent economic research project**

This study examines whether average hourly wages kept pace with inflation in Canada and Alberta, and how real wage growth varied across 16 major Canadian industries. The analysis combines annual Labour Force Survey wage estimates and Consumer Price Index data published by Statistics Canada.

[Read the research paper (PDF)](Research_Paper.pdf) · [R analysis](analysis.R) · [LaTeX source](main.tex)

## Key findings

| Indicator, 2015–2025 | Canada | Alberta |
|---|---:|---:|
| Nominal hourly wage growth | 40.70% | 24.87% |
| Cumulative inflation | 29.70% | 28.80% |
| Real hourly wage growth | 8.48% | -3.04% |

- Canada's cumulative real wage growth exceeded Alberta's by 11.52 percentage points.
- Real wages declined in both regions in 2021 and 2022.
- Business, building and other support services experienced the highest real wage growth among the 16 national industry groups examined; educational services experienced a small decline.

## Regional purchasing power

![Real hourly wage indices for Canada and Alberta](figures/03_canada_vs_alberta.png)

## National wage trends

![Nominal and real hourly wages](figures/01_nominal_vs_real_wages.png)

## Industry comparisons

![Cumulative real wage growth by industry](figures/04_industry_real_wage_growth.png)

Additional figures: [annual wage growth and inflation](figures/02_wage_growth_vs_inflation.png) and [annual real wage growth](figures/05_annual_real_wage_growth.png).

## Data and methods

- [Statistics Canada: Employee wages by industry, annual (14-10-0064-01)](https://www150.statcan.gc.ca/t1/tbl1/en/tv.action?pid=1410006401)
- [Statistics Canada: Consumer Price Index, annual average (18-10-0005-01)](https://www150.statcan.gc.ca/t1/tbl1/en/tv.action?pid=1810000501)

The merged dataset contains 418 annual wage and price observations. Real hourly wages are expressed in 2015 dollars using the ratio of base-year CPI to current CPI. The purchasing power index sets each series' 2015 real wage to 100. Aggregate wage estimates come directly from Statistics Canada rather than an unweighted average of industries.

## Reproduce the analysis

1. Clone or download this repository and open it in RStudio.
2. Set the working directory to the repository root.
3. Run `source("analysis.R")`. The script installs missing packages, downloads the original datasets, and generates figures and result tables.
4. To compile the paper, run pdfLaTeX on `main.tex` twice from the repository root, or upload `main.tex` and the `figures/` folder to Overleaf.

The original analysis was run using R 4.5.2. Internet access is required to download the raw data; subsequent Statistics Canada revisions may affect exact replication.

## Repository structure

```text
analysis.R          R analysis
main.tex            LaTeX manuscript
Research_Paper.pdf  Compiled research paper
figures/            Five visualizations
results/            Cleaned dataset and summary tables
```

## Limitations

The analysis is descriptive and does not establish causality or statistical significance. Average hourly wages may change with employment composition. CPI measures price changes rather than absolute differences in regional living costs; it does not represent every household's spending patterns. Canada includes Alberta, so the geographical comparisons are not independent.
