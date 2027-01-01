# Did Medicaid Expansion Help Low-Income Adults Get Health Insurance?

## Question
Some US states expanded Medicaid in 2014 and others did not.
Did the uninsured rate fall more in the states that expanded?

## Answer
Yes. Expansion was associated with an extra fall of 5.1 percentage points
(95% CI: 2.7 to 7.5; p < 0.001).

## Data
- US Census SAHIE, 2010 to 2019
- Adults 18 to 64, income at or below 138% of poverty
- 27 expansion states (including Washington, DC) and 17 comparison states
- 7 states that expanded from 2015 to 2019 were left out
- Expansion dates: KFF

## Method
Difference-in-differences in R, with standard errors clustered by state.

## Results
![Uninsured trends](charts/trends.png)

Expansion states fell 16.0 points on average, and comparison states 10.9.

![Effect by year](charts/yearly_effect.png)

The extra fall was 3.9 points in 2014 and 5.4 to 6.1 points from 2015 to 2019.

## Checks
- Placebo test (fake expansion in 2012): 0.36 points, p = 0.28.
- Trends before 2014 were similar, though 2011 showed a small difference (-0.84).

## Limitations
- The result is causal only if both groups would otherwise have followed similar trends.
- Some states already offered extra coverage before 2014.
- The uninsured rates are model-based estimates.
- Each state counts equally, whatever its population.