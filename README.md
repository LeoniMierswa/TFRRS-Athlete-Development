# Beyond the Stopwatch
### Benchmarking Athlete Development in NCAA Division I Track & Field

**Leoni Mierswa | STAT 6341 | Final Project | December 2026**

[**Live Shiny dashboard**](https://01a261de-7e4c-2037-752d-c0e2b8091279.share.connect.posit.cloud/) · **Data Source:** https://tf.tfrrs.org/

## Project overview

How fast an athlete runs does not necessarily tell us how much they have developed during their time at a university. As a former NCAA Division I athlete and current graduate assistant, I wanted to give coaches another way to evaluate their programs beyond performance rankings.

This project examines historical athlete improvement while accounting for starting performance, event, gender, recorded seasons and entry timing. The goal is to help NCAA Division I track and field coaches identify development strengths and benchmark their programs against other universities.

## Final Presentation

- [PowerPoint Presentation](Beyond_the_Stopwatch.pptx)
- [YouTube Presentation Recording](https://youtu.be/zAvCWvy_koE)

## Interactive dashboard

The [published Shiny app](https://01a261de-7e4c-2037-752d-c0e2b8091279.share.connect.posit.cloud/) answers three coaching questions:

| Tab | Coaching question |
| --- | --- |
| My Program | Where are my athletes developing above or below expectations? |
| National Benchmarking | How does my program compare nationally or within its current conference? |
| Compare Programs | How does my program compare with specific peer universities? |

Coaches can filter by university, team, training group, event, conference and sample size where applicable, and explore interactive plots and tables. Positive adjusted development indicates more improvement than expected; negative values indicate less. Confidence intervals communicate uncertainty rather than establishing definitive rankings.

## Data

- **Source:** [Track & Field Results Reporting System (TFRRS)](https://tf.tfrrs.org/)
- **Period:** 2016–2026, indoor and outdoor NCAA Division I running events
- **Final modeling sample:** 155,628 athlete–university–event observations, 61,188 athletes, 361 universities and 23 events
- **Outcome:** First-to-best percentage improvement within the same university and event

`Improvement (%) = 100 × (first recorded season-best time − best recorded time) / first recorded season-best time`

The analysis requires at least two recorded seasons, valid running times, at least two initial-season marks for sprints and hurdles, and at least 50 athletes and 10 universities per event-gender combination.

## Statistical methodology

| Model | Approach |
| --- | --- |
| M0 | Baseline: event-gender mean improvement |
| M1 | Linear regression without university (benchmark reference) |
| M2 | Linear regression with university |
| M3 | Mixed-effects regression with athlete and university random intercepts |
| M4 | Event-gender-specific Lasso |
| M5 | Pretraining with the Lasso across event-gender groups |

Validation includes an 80/20 athlete-level split, five athlete-grouped cross-validation folds for model evaluation or tuning, and a temporal holdout using earlier records ending by 2022 and later records beginning in 2023 or afterward, without athlete overlap. M4 and M5 use grouped tuning rather than independent outer CV estimates.

University benchmarks use out-of-fold predictions from M1. Adjusted development is the mean observed minus expected improvement, expressed in percentage points. Uncertainty is estimated using 1,000 athlete-level bootstrap samples, conditional on reference predictions.

## Main findings

| Model | Athlete test RMSE | Temporal test RMSE |
| --- | ---: | ---: |
| M0 | 2.392 | 2.288 |
| M1 | 2.093 | **2.029** |
| M2 | 2.074 | 2.037 |
| M3 | 2.106 | 2.122 |
| M4 | **2.054** | 2.074 |
| M5 | 2.070 | 2.055 |

RMSE is measured in percentage points of improvement; lower is better. All fitted models outperform the baseline on both holdouts. M4 performs best on the athlete holdout, while M1 performs best on the temporal holdout. M1 is used for benchmarking because it provides a school-independent expectation. M4 and M5 differ in their predictors, so their comparison does not isolate the effect of pretraining.

## Repository guide

The following is the intended organization of the final project files. Analysis is provided as editable Quarto source and rendered HTML reports.

| File or folder | Contents |
| --- | --- |
| `01_Data_Cleaning.qmd` / `.html` | Data cleaning and validation |
| `02_Exploratory_Data_Analysis.qmd` / `.html` | Exploratory analysis and visualizations |
| `03_Model_comparison.qmd` / `.html` | Statistical models, validation and benchmarking |
| `data/` | Original and cleaned datasets |
| `model_outputs/` | Exported university benchmarks and model comparison |
| `CoachDashboard2/` | Shiny source code and dashboard CSV files |
| `Beyond_the_Stopwatch_14_slides.pptx` | Final presentation slides |

## Run the dashboard locally

Install the required R packages:

```r
install.packages(c("shiny", "dplyr", "ggplot2", "plotly", "DT"))
```

Open R in the repository root and run:

```r
shiny::runApp("CoachDashboard2")
```

The dashboard folder must contain `app.R`, `university_results.csv`, `university_event_results.csv` and `university_conferences.csv`. Models are fitted separately in the Quarto analysis; the dashboard displays exported results and does not refit them.

To reproduce the analysis, run the cleaning, exploratory and modeling Quarto files in order, adjusting input paths to your local data directory if necessary.

## Limitations and future work

- Historical associations, not causal estimates of coaching quality or individual forecasts.
- Unequal follow-up, selection of athletes with multiple seasons and regression to the mean.
- Unobserved factors such as injuries, training and reasons for transferring.
- Small samples and uncertainty in university estimates; bootstrap intervals are not simultaneous or pairwise tests.
- Current conference affiliations applied to historical results; some affiliations may require verification.

Future work includes fixed follow-up windows, year-by-year development models, external validation and feedback from coaches.

## References

Craig, E., et al. (2024). *Pretraining and the lasso*. arXiv. https://doi.org/10.48550/arXiv.2401.12911

Haugen, T. A., Solberg, P. A., Foster, C., Morán-Navarro, R., Breitschädel, F., & Hopkins, W. G. (2018). Peak age and performance progression in world-class track-and-field athletes. *International Journal of Sports Physiology and Performance, 13*(9), 1122–1129. https://doi.org/10.1123/ijspp.2017-0682

NCSA College Recruiting. (2024, October 17). Best men's track and field colleges. https://www.ncsasports.org/best-colleges/best-mens-track-and-field-colleges

Preferred Recruit. (2026, November 16). Which college track programs develop athletes best? Track & Field Standards. https://trackandfieldstandards.com/guides/college-track-programs-that-develop-athletes-best.html

Track & Field Results Reporting System. (n.d.). 2026–2027 NCAA Division I indoor list. Retrieved December 10, 2026, from https://tf.tfrrs.org/lists/5894/2026_2027_NCAA_Division_I_Indoor_List?gender=f
<img width="3614" height="204" alt="image" src="https://github.com/user-attachments/assets/65769e57-5b5e-4433-9543-489b6397540c" />

Track & Field Results Reporting System. (n.d.). *TFRRS*. https://tf.tfrrs.org/
