# Why is Alberta's unemployment rate higher than the rest of Canada's?

Alberta averaged **7.2% unemployment in 2025 against 6.9% nationally** — while creating jobs
faster than any other province. This repository works out how both can be true.

The short answer: **people joined Alberta's labour force faster than even a strong job market
could hire them.** Not weak demand — a queue.

![Alberta created jobs faster than anywhere in Canada. People arrived faster still.](docs/alberta-people-vs-jobs.png)

> **Figure 1 — the two speeds.** The orange line is how fast the working-age population grew
> over the previous twelve months; the green line is how fast employment grew. Where orange is
> on top, people are arriving faster than jobs appear and unemployment rises; where green is on
> top, hiring is outrunning arrivals. Alberta spent 2024–25 with a wide orange gap, then
> crossed over during 2026. The rest of Canada never crossed — its two lines simply sank
> toward zero together. Note the vertical scale: Alberta's *jobs* line sits where most
> provinces' *population* line does.

---

## How the analysis got there, step by step

Each step below answered one question and, in answering it, created the next one. That chain
is the actual argument; the figures are just where it became visible.

### Step 1 — Establish that the gap is real, and get trustworthy data

**Why.** Before explaining a gap, confirm it exists and that the data can carry the weight.

**What we did.** Pulled Statistics Canada's Labour Force Survey table directly through the
`statcanR` package rather than a downloaded file, then ran explicit checks: duplicate keys,
impossible values, suppressed observations, and whether the published components actually add
up (employment + unemployment = labour force, and unemployment ÷ labour force = the published
rate).

**What it gave us.** The 2025 averages reproduced exactly — Alberta 7.23%, Canada 6.86%. The
consistency checks failed only within one rounding step, meaning the data is sound and a
strict equality test would have been the bug, not the data. We could now trust every number
downstream.

### Step 2 — Rule out the obvious explanation

**Why.** The intuitive reading of a high unemployment rate is weak job creation. If that were
true here, the investigation would end immediately.

**What we did.** Compared population growth, labour force growth and employment growth for
Alberta against **the rest of Canada** — Canada minus Alberta, since Alberta is ~11% of the
national figure and would otherwise be partly compared against itself.

**What it gave us.** The opposite of weak. Alberta's employment grew **3.3% in 2026 against
0.1% in the rest of Canada**, and a larger share of Albertans hold jobs (**64.3%** vs 60.2%).
Its population aged 15+ grew **8.9% from January 2024 to October 2026, against 4.3%** — about
341,000 additional working-age people. That is Figure 1, and it forced the real question:
if the jobs are there, why are so many people still looking?

### Step 3 — Ask where in the queue the extra unemployment sits

**Why.** "More people looking" has two very different versions. Either Alberta has a pool of
people who cannot find work at all, or it has a flow of people who are between arriving and
being hired. Unemployment duration separates them.

**What we did.** Brought in the duration-of-unemployment table and split Alberta's excess
unemployment by how long each person had been searching. Crucially, we measured it as *rates
on a common denominator* rather than as shares — the share composition is nearly identical
between regions and would have made us drop the hypothesis incorrectly.

![Alberta's excess unemployment is short-duration, and it is fading](docs/alberta-excess-unemployment.png)

> **Figure 2 — where the extra unemployment lives.** Each bar is Alberta minus the rest of
> Canada for one duration band, in percentage points of the labour force; the three bars in a
> year sum to that year's total gap. In 2025, when Alberta ran 0.47pp above the rest of the
> country, **0.40pp — about 85% — was people unemployed for under 14 weeks**, while the
> long-term (27+ weeks) excess was 0.04pp. By 2026 the whole structure has nearly vanished.
> Alberta did not have more people stuck out of work. It had more people *currently looking*.

**What it gave us.** Strong support for the flow story, and a new question: if people are
flowing through, how long does the passage take?

### Step 4 — Measure the delay

**Why.** "It takes a while" is not an answer. A number is.

**What we did.** Two ways. First, directly: track everyone who joined Alberta's labour force
against how many of them found work, and read the horizontal distance between the two.

![Alberta's queue is long, but it moves. The rest of Canada's barely does.](docs/alberta-hiring-lag.png)

> **Figure 3 — the delay, drawn.** Orange is everyone who joined the labour force since
> January 2023; green is how many of them found work, both as a share of the January 2023
> labour force so the regions share a scale. Read **vertically**, the gap is the backlog.
> Read **horizontally**, the arrow is the delay — how long ago the labour force stood where
> employment stands now. The vertical gaps are similar (1.6–1.8% of the labour force). The
> horizontal ones are not: **Alberta is about 9 months behind, the rest of Canada about 25.**
> Alberta's queue is long but moving fast; the rest of the country's is the same length and
> nearly stationary. (Because the arrow is measured in time, it also reflects how fast the
> labour force is currently growing — the rest of Canada's has almost stopped, which stretches
> a modest backlog across many months.)

**What it gave us.** A first estimate of roughly a year at the aggregate level — but from a
single episode, which is not evidence of a pattern. Hence the next step.

### Step 5 — Test it against fifty years, not one episode

**Why.** One wave could be a coincidence. Alberta has had migration waves since the 1970s, and
a real mechanism should show up in all of them.

**What we did.** Widened the history to 1976–2026 and added actual migration counts —
interprovincial and international — rather than inferring arrivals from population growth.
This immediately exposed a serious problem, which is worth seeing before any result.

![Alberta: arrivals and the unemployment gap, 1976-2026](docs/alberta-50-years.png)

> **Figure 4 — why the naive answer is wrong.** Orange is Alberta's net arrival rate; blue is
> its unemployment rate relative to the rest of Canada. For most of this history the blue line
> is deeply **negative** — through the 1970s and early 80s Alberta ran 3–4 points *below* the
> rest of the country while absorbing the largest inflows in its history. People move to
> Alberta *because* it is booming, so a naive correlation says arrivals *reduce* unemployment
> (it is negative at every horizon out to three years). Today's positive gap is historically
> unusual. Any analysis that regresses one on the other without handling this is measuring the
> oil cycle.

**What we did about it.** Worked in changes from a pre-surge baseline rather than levels, and
split unemployment by duration so that long-term unemployment — which rises in a bust — could
serve as both a control and a placebo.

![Arrivals reach job-search unemployment after about a year](docs/arrival-response-profile.png)

> **Figure 5 — the timing, estimated.** How much a one-point increase in the arrival rate
> moves short-duration unemployment, at each horizon, across 202 quarters with Newey-West
> standard errors. The response is **flat for the first two quarters** and only becomes
> statistically significant at **15–18 months** (filled dots; the shaded band is the 95%
> interval). The dashed line is the placebo — the same regression on *long-term* unemployment,
> which would also move if this were simply the oil cycle. It does not; at short horizons it
> is significantly **negative**, which is the boom showing through.

**What it gave us.** The one-episode estimate held up across six episodes and five decades.
Applied to the 2022–24 surge, the historical coefficient predicts a 0.27pp short-duration
premium against the 0.40pp actually measured for 2025 — it under-predicts by a third, but it
is the right sign and magnitude from a relationship fitted mostly on the 1980s and 2000s.

### Step 6 — Check the calendar

**Why.** If this is really about arrival and search, it should leave a fingerprint within the
year, not just across years.

**What we did.** Used *unadjusted* data — seasonally adjusted series have the seasonal pattern
removed by construction — to ask when people arrive and when they are hired.

**What it gave us.** Arrivals peak in **April–June** (32% of the year's total since 2015;
historically it was July–September). Hiring peaks in **May and June**. Alberta's excess pool
of recent job seekers peaks in **April–June** and is gone by **July–September**, bottoming out
in October. So within a year: arrive in spring, search through early summer, hired by late
summer. **One quarter** — which is the same "under 14 weeks" finding as Step 3, seen from a
different angle.

### Step 7 — Test the explanation itself

**Why.** By this point the story was coherent enough to be dangerous. Everything pointed to
"the lag causes Alberta's higher unemployment rate", and that sentence deserved a test rather
than a victory lap.

**What we did.** A queue has exactly two inputs: how many people join, and how long each
waits. These have opposite implications, and the data separates them.

![Alberta's unemployment gap is more people joining the queue, not a longer wait](docs/alberta-queue-vs-wait.png)

> **Figure 6 — the decisive test.** Left: how many people enter unemployment each month, as a
> share of the labour force. Right: how long the average person stays. **Only the left panel
> separates.** In 2025, Alberta's entry rate ran **16% above** the rest of Canada while the
> average search was **21.0 weeks against 21.8** — almost a week *shorter*. Albertans were not
> taking longer to find work. There were simply more of them looking at once.

---

## So does the lag drive the higher unemployment rate?

**Yes — as the mechanism, not as the difference.** The distinction matters, and getting it
backwards is the easiest mistake to make with this data.

**The lag is necessary.** If people found work the instant they joined the labour force,
Alberta could have absorbed any number of arrivals with no effect on its unemployment rate
whatsoever. It is precisely *because* job search takes a couple of months that a fast inflow
registers as measured unemployment. Remove the lag and the entire effect disappears.

**But the lag is not what makes Alberta different.** Alberta's search takes the same time as
everyone else's — in 2025, slightly less. What differs is how many people join the queue each
month.

So the defensible version is:

> A normal job-search lag, combined with an unusually fast inflow into the labour force,
> produces an unemployment rate above the national average — without anything being wrong with
> the labour market underneath it.

The natural shorthand — *"Alberta's unemployment is higher because it takes longer to find work
there"* — is contradicted by the data in Figure 6.

This also explains why the gap closed on its own. Nothing had to improve about Alberta's
hiring. The inflow slowed to the national pace, and the measured gap went with it: Alberta's
premium fell from **0.78pp in 2024 to 0.16pp in 2026.**

---

## Reproducing it

Everything is in [`AB_CAN_analysis.ipynb`](AB_CAN_analysis.ipynb). It is self-contained: no
data files are committed, and the notebook pulls what it needs from Statistics Canada on first
run.

**Requirements** — R 4.x with a Jupyter R kernel, plus `data.table` and `statcanR` (the setup
cell installs them if missing):

```r
install.packages("IRkernel"); IRkernel::installspec()
```

Then run the notebook top to bottom. The first run pulls the four source tables — several more
than once, for different slices — and caches trimmed copies in `cache/`, which is gitignored.
Budget about five minutes on a cold cache; later runs take seconds. Every window is relative
to the latest published month, so the analysis re-dates itself as new data is released.

The figures on this page are written by the notebook's final cell from the same functions that
draw them inline, so the published images cannot drift from the analysis.

**Data** — all from Statistics Canada via
[`statcanR`](https://cran.r-project.org/package=statcanR):

| Table | Contents |
|---|---|
| [14-10-0287-01](https://doi.org/10.25318/1410028701-eng) | Labour force characteristics, monthly |
| [14-10-0342-01](https://doi.org/10.25318/1410034201-eng) | Duration of unemployment, monthly |
| [17-10-0020-01](https://doi.org/10.25318/1710002001-eng) | Interprovincial migration, quarterly |
| [17-10-0040-01](https://doi.org/10.25318/1710004001-eng) | International migration components, quarterly |

## What's in the repository

```
AB_CAN_analysis.ipynb   the analysis, in six parts
AB_CAN_data.R           one-off bulk download to CSV
AB_CAN_analysis.R       the headline figures as a standalone script
AB_CAN_explore.R        wider data profiling
lessons/                an annotated walkthrough of the cleaning steps
docs/                   the figures used on this page
```

## Limitations

Worth reading before quoting any of this.

- **No individual-level data.** The public tables have no "months since arrival" field, so
  every statement about newcomers is inferred from aggregates. Confirming it properly needs
  Labour Force Survey microdata.
- **Migration is not random.** People move to Alberta *because* it is booming (Figure 4). The
  estimates here work in changes and control for long-term unemployment, which makes them
  defensible — not causal.
- **Six episodes, three followed by oil crashes.** Estimates beyond about two years are
  contaminated by the 1982, 2008 and 2015 downturns, which is why the 15–18 month window is
  the one quoted.
- **Alberta's industry mix produces short job searches anyway.** Energy and construction turn
  over faster than other sectors, and this analysis cannot fully separate a newcomer searching
  from a tradesperson between contracts.
- **The composition of arrivals changed.** The 1970s inflows were overwhelmingly
  interprovincial; the 2022–24 surge was heavily international and non-permanent residents,
  facing different credential and work-permit frictions. Pooling the eras assumes the
  absorption process is the same — the likeliest reason the historical coefficient
  under-predicts 2025.

## License

[MIT](LICENSE). Statistics Canada data is reproduced and distributed on an "as is" basis with
the permission of Statistics Canada.
