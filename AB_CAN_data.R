options(timeout = 600)
# Install statcanR if not already installed
if (!requireNamespace("statcanR", quietly = TRUE)) {
  install.packages("statcanR")
}

library(statcanR)

# Example: Fetch a Statistics Canada table by Product ID (PID)
# You can find PIDs from Statistics Canada's website or WDS documentation.
# For example, PID "14100287" is a labour force survey table.
pid <- "14-10-0287-01"

# Try fetching the table
tryCatch({
  data <- statcan_data(pid, "eng")
  
  # Display first few rows
  print(head(data))
  
  # Save to CSV for later use
  write.csv(data, file = paste0("statscan_", pid, ".csv"), row.names = FALSE)
  
  cat("Data successfully fetched and saved.\n")
}, error = function(e) {
  cat("Error fetching data: ", e$message, "\n")
})
