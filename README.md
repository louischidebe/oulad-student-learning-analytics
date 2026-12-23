# Student Learning Analytics with SQL & Power BI

An end-to-end analytics project using the Open University Learning Analytics Dataset (OULAD) to examine student outcomes, engagement, assessment performance, and potential areas for additional support.

I loaded seven related tables into MySQL, used SQL to investigate patterns across 32,593 course registrations, and built an interactive four-page Power BI dashboard designed to communicate findings to a non-technical programme team.

**Stack:** MySQL · DBeaver · Power BI

---

## Summary

OULAD records 32,593 course registrations (about 28.8K distinct students) across 22 course runs, with demographics, assessment results and more than 10 million daily click records from the online learning platform. 31.2% of registrations ended in withdrawal, and 52.8% ended in withdrawal or failure.

| | |
|---|---|
| **Registrations** | 32,593 (Pass 12,361 · Withdrawn 10,156 · Fail 7,052 · Distinction 3,024) |
| **Withdrawal rate** | 31.2% overall, from 6.9% to 46.4% across course runs |
| **Click data** | 10,655,280 rows, aggregated in SQL before going into Power BI |
| **Dashboard** | 4 pages: Outcomes, Engagement, Assessments, Support |

---

## Dashboard

**1. Outcomes.** Registrations, withdrawals and withdrawal rate, with withdrawal rate and registrations by course run, registrations by age band, final result and region.

![Outcomes page](images/outcomes.jpg)

**2. Engagement.** When students withdraw, how early engagement relates to withdrawal, and weekly clicks by outcome.

![Engagement page](images/engagement.jpg)

**3. Assessments.** Submission rate and average score by outcome and by course run.

![Assessments page](images/assessments.jpg)

**4. Support.** Which student groups have the most students who withdrew or failed.

![Support page](images/support.jpg)

Module and presentation slicers are synced across pages 1-3, and each page has a reset button. The cards on the first three pages show whether the current selection is above or below the all-course figure.

---

## Questions and findings

**Which courses have the highest withdrawal rates?**
CCC-2014B (46.4%), CCC-2014J (43.1%) and DDD-2014B (39.9%) are highest. GGG-2013J (6.9%) and GGG-2014B (12.0%) are lowest.

**At what stage of a course do students withdraw?**
Withdrawals build up in the weeks before the course starts and peak just after it begins (week counts are measured from the course start). 685 withdrawals fall before week -8 or after week 34 and are not shown in the chart.

**Are students with lower early engagement more likely to withdraw?**
Yes, they are associated. Among students still registered after four weeks, the withdrawal rate falls from 24.3% for students with no clicks in the first four weeks to 12.9% for those with 500 or more clicks. The decline is not perfectly smooth across the bands.

**How do assessment submissions and scores relate to outcomes?**

| Outcome | Share of due assessments submitted | Average score |
|---|---|---|
| Distinction | 96.9% | 88.5 |
| Pass | 95.5% | 77.2 |
| Fail | 43.4% | 65.4 |
| Withdrawn | 57.4% | 64.9 |

*Non-exam assessments due before the student left.* Fail students submitted a smaller share of their assessments than withdrawn students did.

Course runs rank differently on submission and on score: the AAA runs have the highest submission rates (92.7% and 91.4%) but low average scores (69.4 and 68.6), while EEE-2014J has the highest score (82.5) with an 83.6% submission rate. CCC-2014B has the lowest submission rate (66.1%) and BBB-2014J the lowest score (65.9).

**Which student groups might need additional support?**
Using "struggling" to mean withdrawn or failed (52.8% overall), I ranked groups by how many more struggling students they have than the overall rate would predict. Groups under 200 registrations are excluded.

| Group | Registrations | Struggling | Extra struggling students |
|---|---|---|---|
| Education lower than A level | 13,158 | 61.2% | 1,099 |
| Age 0-35 | 22,944 | 55.0% | 498 |
| One previous attempt | 3,299 | 65.4% | 417 |
| Module CCC | 4,434 | 62.2% | 415 |
| Most deprived band (IMD 0-10%) | 3,311 | 64.8% | 399 |

Small groups can have very high rates but little reach, such as two previous attempts (675 registrations, 71.6%) and no formal qualifications (347, 70.3%).

Clicks also differ by outcome: Distinction and Pass students click more per active student than Fail and Withdrawn students in nearly every week.

---

## Data

- **Source:** Open University Learning Analytics Dataset (OULAD), https://analyse.kmi.open.ac.uk/open_dataset, released under CC BY 4.0. It contains data from 2013 and 2014 presentations.
- **Seven CSV files**, linked by course (`code_module` + `code_presentation`), student (`id_student`), assessment (`id_assessment`) and learning material (`id_site`):

| Table | Rows (per the dataset documentation) |
|---|---|
| `courses` | 22 |
| `assessments` | 206 |
| `studentInfo` | 32,593 |
| `studentRegistration` | 32,593 |
| `studentAssessment` | 173,912 |
| `vle` | 6,364 |
| `studentVle` | 10,655,280 |

**Data checks**
- `id_student` repeats across rows (about 28.8K distinct IDs for 32.5K registrations), so students are identified by module + presentation + student, and the dashboard counts **registrations**, not people.
- 93 withdrawn registrations have no unregistration date, and 9 registrations with a Fail result have one.
- 1,111 `imd_band` values are blank and were kept as blank.

---

## Approach

**SQL (MySQL)**
- Loaded each CSV with `LOAD DATA LOCAL INFILE`. The files use quoted values and Windows line endings, and blank values were converted to `NULL` with `NULLIF`.
- Used CTEs, `LEFT JOIN`s with date filters in the join condition, conditional aggregation (`SUM(final_result = 'Withdrawn')`), `CASE` bucketing, `UNION ALL` to compare many groupings in one query, and window functions.
- Aggregated the 10.7 million click rows in SQL, then exported small tables to CSV for Power BI.

**Analysis decisions**

| Decision | Why |
|---|---|
| Early engagement counts clicks in days 0-27, for students still registered at day 28 | Students who left early would otherwise look "less engaged" only because they were gone |
| Assessment metrics count only non-exam assessments due before the student left | Exam results are mostly missing, and withdrawn students shouldn't be penalised for assessments after they left |
| Rates are kept as counts in the exports and computed in Power BI | Averaging pre-computed rates gives the wrong answer when slicers change the selection |
| February (B) and October (J) presentations are kept separate by course key | The dataset authors recommend analysing them separately |

**Power BI**
- `courses` is the central table, linked one-to-many (single direction) to each export table, so the module and presentation slicers filter everything.
- Average scores are calculated using submitted assessments with recorded scores. Missing scores are excluded rather than treated as zero. Submission rates are calculated using the number of recorded submissions against the number of eligible assessments due.
- Rates are measures such as withdrawal rate = withdrawals ÷ registrations. Comparisons with the overall figure remove filters, for example:

```
Submission rate diff = [Submission rate] - CALCULATE([Submission rate], REMOVEFILTERS())
```
![Filtering](images/filtering.png)

---

## Population differs by page

Each page's numbers come from a different slice of the data, so totals don't match across pages:

| Page | Covers |
|---|---|
| Outcomes | All 32,593 registrations |
| Engagement (withdrawal timing) | Withdrawn registrations with a recorded unregistration date |
| Engagement (early engagement) | Registrations still registered at day 28 |
| Assessments | Registrations with at least one non-exam assessment due before they left |
| Support | All registrations; groups under 200 excluded; slicers don't apply |

---

## Limitations

- **Associations, not causes.** Groups overlap (age, education, previous attempts and deprivation move together), so no table here separates their effects.
- **Registrations, not students.** One student can appear in several course runs.
- **Weekly clicks are per active student.** Students who stop clicking drop out of the average, so later weeks describe the students who stayed.
- **Anonymised data.** Age and deprivation are provided as bands.
- **One institution.** The data comes from a single distance-learning university, so the patterns describe this dataset, not students in general.

---

## Reproduce

1. Download the dataset from the link above and create a MySQL database.
2. Create the tables and load the CSVs with the scripts in `sql/` (update the file paths).
3. Run the export queries, saving each result as CSV.
4. Open the Power BI file in `powerbi/`.

```
oulad-student-learning-analytics/
│
├── README.md
│
├── sql/
│   └── oulad_analysis.sql
│
├── powerbi/
│   └── student_learning_analytics.pbix
│
└── images/
    ├── outcomes.jpg
    ├── engagement.jpg
    ├── assessments.jpg
    ├── support.jpg
    └── filtering.png
```

## Credits

Kuzilek, J., Hlosta, M. and Zdrahal, Z. (2017). *Open University Learning Analytics dataset.* Scientific Data 4:170171. https://doi.org/10.1038/sdata.2017.171
