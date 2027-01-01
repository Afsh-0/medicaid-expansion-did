#ALL CODES

# Project: Medicaid expansion and health insurance

# 1. Setup
dir.create("data")
dir.create("charts")
print("Setup works!")



# 2. Downloading the data (2010 to 2019)
options(timeout = 600)

base <- "https://www2.census.gov/programs-surveys/sahie/datasets/time-series/estimates-acs/"

for (year in 2010:2019) {
  file <- paste0("sahie-", year, "-csv.zip")
  download.file(paste0(base, file), paste0("data/", file), mode = "wb")
  unzip(paste0("data/", file), exdir = "data")
}

list.files("data")


# 3. Load and filter the data
#What we're doing: each yearly file has states, counties and many groups of people. 
#We only want one number per state per year: the percentage of low-income adults without 
#health insurance.

all_years <- list()

for (year in 2010:2019) {
  path <- paste0("data/sahie_", year, ".csv")
  
  lines <- readLines(path)
  start <- grep("^year,", lines)
  
  raw <- read.csv(path, skip = start - 1, strip.white = TRUE)
  
  keep <- raw[raw$geocat == 40 & raw$agecat == 1 & raw$racecat == 0 &
                raw$sexcat == 0 & raw$iprcat == 3, ]
  
  all_years[[as.character(year)]] <- keep[, c("year", "state_name", "PCTUI")]
}

insurance <- do.call(rbind, all_years)
insurance$state_name <- trimws(insurance$state_name)
insurance$PCTUI <- as.numeric(insurance$PCTUI)

print(dim(insurance))
print(head(insurance))
print(sum(is.na(insurance$PCTUI)))
print(table(insurance$year))


# 4. Define the groups 
# What we're doing: to see whether the policy worked, 
#we compare states that expanded Medicaid in 2014 with states that didn't. States that expanded between 2015 and 2019 don't fit either group neatly, so we leave them out.
late <- c("Alaska", "Indiana", "Pennsylvania", "Montana",
          "Louisiana", "Virginia", "Maine")

comparison <- c("Alabama", "Florida", "Georgia", "Kansas", "Mississippi",
                "South Carolina", "Tennessee", "Texas", "Wisconsin", "Wyoming",
                "Idaho", "Utah", "Nebraska", "Oklahoma", "Missouri",
                "South Dakota", "North Carolina")

did_data <- insurance[!(insurance$state_name %in% late), ]

did_data$treated <- ifelse(did_data$state_name %in% comparison, 0, 1)
did_data$post <- ifelse(did_data$year >= 2014, 1, 0)

print(dim(did_data))
print(table(did_data$treated, did_data$post))


# 4. Define the groups
#What we're doing: to see whether the policy worked, 
#we compare states that expanded Medicaid in 2014 with states that didn't. 
#States that expanded between 2015 and 2019 don't fit either group neatly, 
#so we leave them out.

late <- c("Alaska", "Indiana", "Pennsylvania", "Montana",
          "Louisiana", "Virginia", "Maine")

comparison <- c("Alabama", "Florida", "Georgia", "Kansas", "Mississippi",
                "South Carolina", "Tennessee", "Texas", "Wisconsin", "Wyoming",
                "Idaho", "Utah", "Nebraska", "Oklahoma", "Missouri",
                "South Dakota", "North Carolina")

did_data <- insurance[!(insurance$state_name %in% late), ]

did_data$treated <- ifelse(did_data$state_name %in% comparison, 0, 1)
did_data$post <- ifelse(did_data$year >= 2014, 1, 0)

print(dim(did_data))
print(table(did_data$treated, did_data$post))

# 5. Chart the trends
#What we're doing: comparing the average uninsured rate in both groups each year. 
#We want to see whether the two lines moved in a similar way before 2014.
trends <- aggregate(PCTUI ~ year + treated, data = did_data, FUN = mean)
print(trends)

expanded <- trends[trends$treated == 1, ]
not_expanded <- trends[trends$treated == 0, ]

par(bg = "black", fg = "white", col.axis = "white",
    col.lab = "white", col.main = "white")

plot(expanded$year, expanded$PCTUI, type = "o", pch = 16, lwd = 3,
     col = "dodgerblue", ylim = c(0, max(trends$PCTUI) + 20),,
     main = "Uninsured low-income adults",
     xlab = "Year", ylab = "Average % uninsured")
lines(not_expanded$year, not_expanded$PCTUI, type = "o", pch = 16, lwd = 3, col = "white")
abline(v = 2013.5, lty = 2)
legend("topright", legend = c("Expanded in 2014", "Comparison"),
       col = c("dodgerblue", "white"), lwd = 3, bg = "black")

dev.copy(png, "charts/trends.png", width = 1000, height = 600)
dev.off()

#install.packages(c("sandwich", "lmtest"))
# 6. Difference-in-differences
library(sandwich)
library(lmtest)

model <- lm(PCTUI ~ treated * post, data = did_data)

result <- coeftest(model, vcov = vcovCL, cluster = ~state_name)
print(result)

# 7A. Placebo test (fake policy in 2012)
#What we're doing: we pretend the expansion happened in 2012, 
#using only data from before 2014. Nothing really changed then for our groups, 
#so we should find an effect close to zero.

before <- did_data[did_data$year < 2014, ]
before$fake_post <- ifelse(before$year >= 2012, 1, 0)

placebo <- lm(PCTUI ~ treated * fake_post, data = before)

print(coeftest(placebo, vcov = vcovCL, cluster = ~state_name))

# 7B. Year-by-year effect (compared with 2013)
#What we're doing: Step 6 gave one average effect. Now we measure the gap between the groups each year, 
#compared with 2013, the last year before expansion.

did_data$year_f <- relevel(factor(did_data$year), ref = "2013")

event <- lm(PCTUI ~ treated * year_f, data = did_data)
event_result <- coeftest(event, vcov = vcovCL, cluster = ~state_name)

rows <- grep("treated:year_f", rownames(event_result))
effects <- data.frame(
  year = c(2010:2012, 2014:2019),
  estimate = event_result[rows, 1],
  se = event_result[rows, 2]
)
effects$low <- effects$estimate - 1.96 * effects$se
effects$high <- effects$estimate + 1.96 * effects$se

print(effects)

par(bg = "black", fg = "white", col.axis = "white",
    col.lab = "white", col.main = "white")

plot(effects$year, effects$estimate, pch = 16, col = "dodgerblue", cex = 1.5,
     ylim = range(effects$low, effects$high, 0),
     main = "Effect by year (2013 = 0)",
     xlab = "Year", ylab = "Percentage points")
arrows(effects$year, effects$low, effects$year, effects$high,
       angle = 90, code = 3, length = 0.05, col = "dodgerblue")
points(2013, 0, pch = 16, cex = 1.5)
abline(h = 0, lty = 2)
abline(v = 2013.5, lty = 3)

dev.copy(png, "charts/yearly_effect.png", width = 1000, height = 600)
dev.off()




