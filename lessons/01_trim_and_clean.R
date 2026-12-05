# =============================================================================
# LESSON 1 - Trimming a date range, then cleaning the data
# StatCan 14-10-0287-01 (Labour force characteristics)
#
# HOW TO USE THIS FILE
#   1. Open an R terminal:  VS Code -> Terminal -> type  R  -> Enter
#   2. Put your cursor on a line below and press Cmd+Enter.
#      That sends the line to R and runs it. Work DOWN the file.
#   3. Read every piece of output before moving on. If you don't understand
#      a result, that is the interesting part - stop and poke at it.
#
# Nothing in this file modifies your CSV. It is safe to run and re-run.
# =============================================================================


# -----------------------------------------------------------------------------
# 0. THE FIVE PIECES OF R SYNTAX YOU NEED TODAY
# -----------------------------------------------------------------------------
# x <- 5          "<-" is assignment. It means: store 5 in a name called x.
#                 (Most languages use "=". R uses "<-". Both work; use "<-".)
# f(a, b)         Call a function f with arguments a and b.
# c(1, 2, 3)      "c" = combine. Makes a vector (a list of values).
# library(pkg)    Load an installed package so you can use its functions.
# ?mean           Opens help for "mean". Your most important habit.
#
# Try these three lines now:
x <- 5
x * 2
c("Alberta", "Canada")


# -----------------------------------------------------------------------------
# 1. LOADING THE DATA
# -----------------------------------------------------------------------------
library(data.table)

# We use data.table instead of base R because your file has >1 million rows.
# fread() = "fast read". It is dramatically faster than read.csv().
setwd("/Users/sima/Documents/AB_CAN_unemployment_analysis")
d <- fread("statscan_14-10-0287-01.csv")

# ALWAYS do these four things to a dataset you have just loaded:
dim(d)        # how many rows, how many columns?
names(d)      # what are the columns called?
str(d)        # what TYPE is each column? (character, numeric, Date...)
head(d, 3)    # show me the first 3 rows

# Rename the awkward columns. Spaces in names force you to write
# backticks forever, so get rid of them immediately.
setnames(d,
  old = c("Labour force characteristics", "Age group", "Statistics", "Data type"),
  new = c("LFC", "Age", "Stat", "DType"))
names(d)


# -----------------------------------------------------------------------------
# 2. THE ONE IDEA THAT MAKES data.table MAKE SENSE
# -----------------------------------------------------------------------------
# Every data.table operation has the shape:
#
#            DT[ i , j , by ]
#              WHERE WHAT GROUPED-BY
#
#   i  = which ROWS do I want?      (filter)
#   j  = what COLUMNS / calculation? (select or compute)
#   by = split the calculation by which group?
#
# Read it as a sentence: "take DT, keep rows where i, compute j, for each by."
# Almost everything below is a variation on this. Examples:

d[GEO == "Alberta"]                       # i only: filter rows
d[, .(GEO, VALUE)]                        # j only: pick 2 columns (.() = list)
d[GEO == "Alberta", mean(VALUE, na.rm = TRUE)]        # i + j
d[, .N, by = GEO]                         # .N = "number of rows", per group
d[, .N, by = .(GEO, Stat)]                # group by two things


# -----------------------------------------------------------------------------
# 3. STEP ONE - KEEPING ONLY THE LAST 10 YEARS
# -----------------------------------------------------------------------------
# NOTE: your CSV has ALREADY been trimmed to 2016+. So the filter below will
# not remove anything from it. That is fine - the point is to learn the
# pattern. Practise it by cutting to the last 5 years instead, which WILL
# change the row count, so you can see it working.

# 3a. First: is the date column actually a date?
class(d$REF_DATE)       # "$" means "the column named ..." of a table

# fread usually detects it. If it says "character", convert it:
d[, REF_DATE := as.IDate(REF_DATE)]
class(d$REF_DATE)

# ---- ":=" IS THE OTHER THING YOU MUST KNOW -----------------------------------
# "=" compares or names an argument. "<-" assigns to a NAME.
# ":=" adds or changes a COLUMN, in place, inside a data.table.
#
#   d[, NewCol := something]           add/overwrite a column
#   d[GEO == "Alberta", Flag := TRUE]  only on the rows matching i
# -----------------------------------------------------------------------------

# 3b. Find the most recent month in the data (never hardcode a date you
#     can compute - next month's download would silently break it).
latest <- max(d$REF_DATE)
latest

# 3c. Build the cutoff. Three ways, from clearest to cleverest:

# Way 1 - an explicit calendar cutoff. Simple, readable, fine most of the time.
cutoff <- as.IDate("2016-01-01")

# Way 2 - a rolling window relative to the latest month (self-updating).
cutoff_rolling <- seq(as.Date(latest), by = "-120 months", length.out = 2)[2]

# Way 3 - by year number only, when you want whole calendar years.
d[, yr := year(REF_DATE)]
cutoff_year <- max(d$yr) - 9        # 10 calendar years including the latest

c(fixed = format(cutoff), rolling = format(cutoff_rolling), year = cutoff_year)

# 3d. Apply the filter. This is just "i" - a row condition.
recent <- d[REF_DATE >= cutoff]
nrow(d)        # before
nrow(recent)   # after

# >>> YOUR TURN (A): make a table holding only the last 5 YEARS.
#     Copy the two lines above, change the cutoff, and check nrow().
#     Expected: clearly fewer rows than nrow(d).


# 3e. HOW TO WRITE THE TRIMMED DATA BACK TO DISK
#     Only do this when you are sure. Overwriting is not undoable.
#
#     SAFE pattern - write to a NEW file first, inspect it, then replace:
#       fwrite(recent, "statscan_trimmed.csv")
#       # ...open it, check nrow, check the date range...
#       # only then, if you really want to replace the original:
#       # file.rename("statscan_trimmed.csv", "statscan_14-10-0287-01.csv")
#
#     Rule of thumb: never let the only copy of a slow download be the thing
#     you overwrite. Your original took a long time to fetch; AB_CAN_data.R
#     is the only way to get it back.


# -----------------------------------------------------------------------------
# 4. STEP TWO - CLEANING
# -----------------------------------------------------------------------------
# "Clean the data" is four separate questions. Do them in this order:
#   4a. MISSING      - where are the holes, and why?
#   4b. DUPLICATES   - is any row repeated?
#   4c. INCORRECT    - are any values impossible?
#   4d. INCONSISTENT - do numbers that should agree, agree?


# ---- 4a. MISSING VALUES -----------------------------------------------------
# NA is R's "missing". It is contagious: NA + 1 is NA. That is deliberate.
2 + NA
mean(c(1, 2, NA))                  # NA - the mean is unknowable
mean(c(1, 2, NA), na.rm = TRUE)    # 1.5 - "na.rm" = remove NAs first

# How many missing values per column? Learn this one-liner, you'll reuse it:
colSums(is.na(d))

#   is.na(d)   -> a TRUE/FALSE grid the same shape as d
#   colSums()  -> add up each column. TRUE counts as 1, FALSE as 0.
#   So: "how many TRUEs per column" = "how many NAs per column".

# Missing is never random. Always ask WHERE it is concentrated:
d[is.na(VALUE), .N, by = .(GEO)][order(-N)]
d[is.na(VALUE), .N, by = .(LFC)][order(-N)]

# This dataset TELLS you why a value is missing - the STATUS column:
d[, .N, by = STATUS]
#   ""  = a real published number
#   "x" = suppressed by StatCan (too few survey respondents to be safe)
#   ".." = not available for that period
#
# >>> YOUR TURN (B): cross-tabulate STATUS against GEO for the missing rows.
#     Hint: d[is.na(VALUE), .N, by = .(STATUS, GEO)]
#     Then answer: which TWO provinces hold almost all the suppressed values,
#     and why would small provinces be the ones affected?
#
# The lesson: do NOT fill these in, and do NOT drop them blindly. A suppressed
# value is "a real number we're not allowed to see", which is different from
# "no data". Dropping rows silently changes what your averages mean.


# ---- 4b. DUPLICATES ---------------------------------------------------------
# First decide: what makes a row UNIQUE? That set of columns is the "key".
# Here, one row should exist per combination of all six dimensions + month.
key <- c("REF_DATE", "GEO", "LFC", "Gender", "Age", "Stat", "DType")

sum(duplicated(d, by = key))    # how many rows repeat an existing key?
sum(duplicated(d))              # fully identical rows (every column)

# If you ever DO find duplicates, these are the tools:
#   unique(d, by = key)                     keep the first of each key
#   d[duplicated(d, by = key)]              LOOK at them before deleting
#   d[, .N, by = key][N > 1]                which keys appear more than once
#
# >>> YOUR TURN (C): run the two sum() lines. You should get 0 and 0.
#     Then deliberately break it and prove your check works:
#       fake <- rbind(d[1:5], d[1:5])
#       sum(duplicated(fake, by = key))     # should be 5
#     ALWAYS test a check against known-bad data. A check that never fires
#     is indistinguishable from a check that is broken.


# ---- 4c. INCORRECT / IMPOSSIBLE VALUES --------------------------------------
# Think about what is physically possible, then test it.
# A percentage must be 0-100. A count of people cannot be negative.

d[UOM == "Percent" & !is.na(VALUE), range(VALUE)]
d[UOM == "Persons in thousands" & !is.na(VALUE), range(VALUE)]

# range() returns the min and max - the fastest way to spot a nonsense value.
# Count violations explicitly:
d[UOM == "Percent" & !is.na(VALUE) & (VALUE < 0 | VALUE > 100), .N]
d[UOM == "Persons in thousands" & !is.na(VALUE) & VALUE < 0, .N]

#   "&" = AND,  "|" = OR,  "!" = NOT

# Also check the CATEGORY columns for typos / stray spellings.
# A dimension column should have a small, fixed set of values:
d[, .N, by = GEO]
d[, .N, by = Gender]
d[, .N, by = DType]
#
# >>> YOUR TURN (D): run the three lines above. Confirm GEO has exactly 11
#     values with no "Alberta " (trailing space) or "alberta" variant.
#     In messy real-world data this is where most errors hide. The fixes:
#       trimws(x)  removes leading/trailing spaces
#       toupper(x) / tolower(x)  normalises capitalisation


# ---- 4d. INCONSISTENCIES (the subtle one) -----------------------------------
# Some numbers must agree with each other by definition:
#     Employment + Unemployment      = Labour force
#     Full-time   + Part-time        = Employment
#     Unemployment / Labour force*100 = Unemployment rate
#
# To compare values that live in DIFFERENT ROWS, you must first reshape the
# data so they sit in the same row. That is what dcast() does: long -> wide.

e <- d[Stat == "Estimate" & DType == "Seasonally adjusted"]
w <- dcast(e, REF_DATE + GEO + Gender + Age ~ LFC, value.var = "VALUE")

#   left of "~"  = columns that stay as identifying columns (one row each)
#   right of "~" = the column whose VALUES become new column names
#   value.var    = the column to fill those new cells with
head(w, 3)
names(w)

# Column names now contain spaces and hyphens. make.names() makes them legal:
setnames(w, make.names(names(w)))
names(w)

# Now the identities are simple arithmetic on one row:
w[, chk_lf := Employment + Unemployment - Labour.force]
summary(w$chk_lf)      # we want this to be 0 everywhere

# >>> READ THIS CAREFULLY - it is the real lesson of this section.
# You will see min = -0.1 and max = 0.1, not 0. Thousands of rows "fail".
# Are they errors? NO. StatCan publishes to one decimal place in thousands,
# so each number is rounded independently, and rounded parts need not sum to
# the rounded total. The data is correct; the naive check is too strict.
#
# NEVER test floating-point numbers with "==". Test with a TOLERANCE:
w[abs(chk_lf) > 0.05, .N]     # rows off by more than half a rounding step
w[abs(chk_lf) > 0.5,  .N]     # rows off by more than 5 rounding steps <- real errors
#
# abs() = absolute value, so it catches being too high OR too low.
#
# >>> YOUR TURN (E): build the same check for Full-time + Part-time = Employment.
#     w[, chk_emp := Full.time.employment + Part.time.employment - Employment]
#     summary(w$chk_emp)
#     Then explain the NAs you see. (Hint: are full-time/part-time published
#     for every age group? Check with:
#       d[LFC == "Full-time employment", .N, by = Age] )
#
# >>> YOUR TURN (F): recompute the unemployment rate yourself and compare it
#     to the published one:
#       w[, my_rate := round(100 * Unemployment / Labour.force, 1)]
#       w[, chk_rate := my_rate - Unemployment.rate]
#       w[abs(chk_rate) > 0.1, .N]
#     You should find a very small number of rows. Look at them:
#       w[abs(chk_rate) > 0.1][1:5]
#     Ask yourself: are these errors, or tiny provinces where rounding a
#     small Labour.force swings the rate? (Look at the Labour.force values.)


# -----------------------------------------------------------------------------
# 5. THE HABIT TO TAKE AWAY
# -----------------------------------------------------------------------------
# Cleaning is NOT "delete the bad rows". It is:
#     1. State what you EXPECT to be true.
#     2. Write a line of code that would FAIL if it weren't.
#     3. Look at what fails - with your eyes, at actual rows.
#     4. Decide: real error, or is my expectation wrong?
#        (In 4d, your expectation was wrong. That is the common case.)
#     5. Only then change anything - and never in place on your only copy.
#
# Write your conclusions down as comments in your script. In three weeks you
# will not remember why you dropped those 180 rows.
