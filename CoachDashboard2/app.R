# 1. PACKAGES AND DATA -------------------------------------------------
# The models have already been fitted in the QMD. This app only displays results.
library(shiny)
library(dplyr)
library(ggplot2)
library(plotly)
library(DT)

groups <- read.csv("university_results.csv") |>
  rename(category = training_group)
events <- read.csv("university_event_results.csv") |>
  rename(category = event)
conferences <- read.csv("university_conferences.csv")

stopifnot(!anyDuplicated(conferences[c('school_name_clean', 'gender')]))
groups <- left_join(groups, conferences, by = c('school_name_clean', 'gender'))
events <- left_join(events, conferences, by = c('school_name_clean', 'gender'))
conference_choices <- c('All Division I', sort(unique(conferences$conference)))
schools <- sort(unique(c(groups$school_name_clean, events$school_name_clean)))
default_school <- if ('SMU' %in% schools) 'SMU' else schools[1]
teams <- c('Women' = 'f', 'Men' = 'm')
scopes <- c('Training group' = 'group', 'Individual event' = 'event')

# 2. SMALL REUSABLE FUNCTIONS
# Filter by the selected team. The argument team is not a column name.
get_data <- function(scope, team) {
  data <- if (scope == 'group') groups else events
  filter(data, gender == .env$team)
}
# Keep all schools nationally; only verified affiliations enter conference filters.
filter_conference <- function(data, selected) {
  if (selected == 'All Division I') return(data)
  filter(data, conference == .env$selected)
}

# A single athlete has no estimable between-athlete confidence interval.
prepare <- function(data) {
  data |> mutate(
    ci_lower = if_else(n_athletes == 1, NA_real_, ci_lower),
    ci_upper = if_else(n_athletes == 1, NA_real_, ci_upper),
    interpretation = case_when(
      n_athletes == 1 ~ 'Single athlete',
      n_athletes < 5 ~ 'Very small sample',
      is.na(ci_lower) | is.na(ci_upper) ~ 'Interval unavailable',
      ci_lower > 0 ~ 'Above expected',
      ci_upper < 0 ~ 'Below expected',
      TRUE ~ 'Uncertain'
    )
  )
}
groups <- prepare(groups)
events <- prepare(events)

# Expandable explanations keep the main screen uncluttered.
help_box <- function(title, text) tags$details(tags$summary(title), p(text))
card <- function(...) div(class = 'panelbox', ...)
metric <- function(label, value) div(class = 'metric', span(label), h2(value))
check_data <- function(data) validate(need(nrow(data) > 0, 'No eligible records for this selection. Check the selected team, category or sample size.'))

# One reusable chart: dots are adjusted development; lines are 95% intervals.
interval_chart <- function(data, labels) {
  check_data(data)
  data$label <- labels
  data$tip <- paste0(data$label, '<br>Athletes: ', data$n_athletes,
                     '<br>Observed: ', round(data$observed, 2), '%',
                     '<br>Expected: ', round(data$expected, 2), '%',
                     '<br>Difference: ', round(data$adjusted, 2), ' pp',
                     '<br>', data$interpretation)
  p <- ggplot(data, aes(x = reorder(label, adjusted), y = adjusted,
                        color = interpretation, text = tip)) +
    geom_hline(yintercept = 0, linetype = 'dashed', color = 'grey50') +
    geom_errorbar(aes(ymin = ci_lower, ymax = ci_upper), width = .15, na.rm = TRUE) +
    geom_point(size = 3) + coord_flip() +
    scale_color_manual(values = c('Above expected' = '#087F75', 'Below expected' = '#B34B48',
      'Uncertain' = '#68778A', 'Single athlete' = '#B47C23',
      'Very small sample' = '#B47C23', 'Interval unavailable' = '#68778A')) +
    labs(x = NULL, y = 'Observed minus expected (percentage points)', color = NULL) +
    theme_minimal(base_size = 13)
  ggplotly(p, tooltip = 'text') |> layout(legend = list(orientation = 'h', x = 0, y = -.22), margin = list(b = 110))
}

# One reusable table with sample sizes and uncertainty.
result_table <- function(data) {
  check_data(data)
  out <- data |> select(University = school_name_clean, Category = category, Conference = conference,
    Athletes = n_athletes, `Records` = n_observations, `Observed (%)` = observed,
    `Expected (%)` = expected, `Difference (pp)` = adjusted,
    `Lower 95%` = ci_lower, `Upper 95%` = ci_upper, Interpretation = interpretation)
  datatable(out, rownames = FALSE, options = list(pageLength = 10, scrollX = TRUE)) |>
    formatRound(c('Observed (%)', 'Expected (%)', 'Difference (pp)', 'Lower 95%', 'Upper 95%'), 2)
}

# 3. USER INTERFACE: layout, inputs and output placeholders
ui <- navbarPage('D1 | Development', id = 'nav', inverse = TRUE,
  header = tags$head(tags$style(HTML('
    body {background:#f4f6f9;color:#142b45;font-family:Arial,sans-serif;}
    .navbar-inverse {background:#142b45;border:0;}
    .navbar-inverse .navbar-brand,.navbar-inverse .navbar-nav>li>a {color:white;}
    .hero {background:#142b45;color:white;padding:40px;border-radius:12px;margin:20px 0;}
    .panelbox,.metric {background:white;border:1px solid #e0e5eb;border-radius:10px;padding:20px;margin:12px 0;}
    .metric h2 {color:#087F75;font-weight:bold;margin:8px 0;}
    .metric span {color:#536477;}
    .well {background:white;border:1px solid #e0e5eb;}
    .btn-primary {background:#087F75;border:0;}
    details {background:#eef3f7;border-radius:7px;padding:12px;margin:12px 0;}
    summary {cursor:pointer;font-weight:bold;}
    details p {margin:12px 0 0;}
  '))),
  tabPanel('Home',
    div(class = 'hero', h1('Beyond the stopwatch'), h3('NCAA Division I | 2016–2026'),
        p('A historical athlete development dashboard for track and field coaches.'),
        actionButton('start', 'Explore my program', class = 'btn-primary')),
    fluidRow(
      column(4, card(h3('01 | My Program'), p('Where are my athletes developing well?'))),
      column(4, card(h3('02 | National Benchmarking'), p('How do we compare nationally?'))),
      column(4, card(h3('03 | Compare Programs'), p('How do we compare with our peers?')))),
    help_box('Data, methods and limitations', 'Source: TFRRS seasonal bests. Development is first-to-best percentage improvement within a university and event, with at least two recorded seasons. Expected development uses a school-independent, athlete-cross-fitted regression accounting for starting performance, event, gender, recorded seasons and entry timing. Results are historical, observation-weighted associations, not causal coaching effects or forecasts. Follow-up length, selection and regression to the mean can affect results. Intervals are athlete-bootstrap intervals conditional on reference predictions; they are not simultaneous or pairwise tests.'),
    help_box('Conference coverage', 'Historical results are grouped using current 2026–27 TFRRS directory affiliations where verified. Only six conferences are currently verified. All Division I retains schools without a verified affiliation.'),
    help_box('Small samples', 'One athlete is descriptive only; no interval is shown. Two to four athletes have highly unstable intervals. All results below 20 athletes warrant caution. Public small-cell summaries may reveal individual performance information.')),
  tabPanel('My Program', sidebarLayout(
    sidebarPanel(selectInput('school', 'Your university', schools, default_school),
      radioButtons('gender', 'Team', teams), radioButtons('scope', 'View by', scopes)),
    mainPanel(h2(textOutput('mytitle', inline = TRUE)), uiOutput('mycards'),
      card(h3('Development by category'), plotlyOutput('myplot', height = '480px'),
        help_box('How to read this chart', 'Positive values indicate more improvement than expected. Intervals crossing zero indicate uncertainty. Small samples should not be treated as program ratings.')),
      card(h3('Program breakdown'), DTOutput('mytable'),
        help_box('Why are some events missing?', 'Only eligible records in the exported data are shown. Athletes may appear in multiple categories; counts should not be added.'))))),
  tabPanel('National Benchmarking', sidebarLayout(
    sidebarPanel(radioButtons('ngender', 'Team', teams), radioButtons('nscope', 'Compare by', scopes),
      selectInput('nconference', 'Current conference', conference_choices),
      uiOutput('ncategory'), selectInput('focus', 'Your university', schools, default_school),
      sliderInput('minn', 'Minimum athletes', min = 1, max = 100, value = 20),
      radioButtons('direction', 'Display', c('Highest estimates' = 'high', 'Lowest estimates' = 'low')),
      sliderInput('topn', 'Number of programs', 5, 25, 10), downloadButton('download', 'Download results')),
    mainPanel(uiOutput('national_summary'),
      card(h3('Development benchmarks'), plotlyOutput('nationalplot', height = '580px'),
        help_box('How to use this comparison', 'The asterisk marks your university. The chart orders point estimates, not statistically established ranks. Lower the sample threshold to explore smaller programs; estimates become less reliable.')),
      card(h3('All eligible programs'), DTOutput('nationaltable'))))),
  tabPanel('Compare Programs', sidebarLayout(
    sidebarPanel(radioButtons('cgender', 'Team', teams), radioButtons('cscope', 'Compare by', scopes),
      selectInput('cconference', 'Current conference', conference_choices),
      uiOutput('ccategory'), uiOutput('peer_choices')),
    mainPanel(uiOutput('peer_note'),
      card(h3('Actual vs. expected development'), plotlyOutput('peerbars')),
      card(h3('Development relative to expectations'), plotlyOutput('peerinterval', height = '420px'),
        help_box('What can I conclude?', 'Use these results to identify questions for staff review. Individual confidence intervals are not formal tests of differences between universities.')),
      card(h3('Comparison breakdown'), DTOutput('peertable')))))
)

# 4. SERVER: connect user inputs to filtered data and outputs
server <- function(input, output, session) {
  observeEvent(input$start, updateNavbarPage(session, 'nav', selected = 'My Program'))

  # TAB 1: My Program. Reactive data updates when an input changes.
  my <- reactive({
    get_data(input$scope, input$gender) |> filter(school_name_clean == input$school)
  })
  output$mytitle <- renderText({
    conf <- unique(na.omit(my()$conference))
    paste(input$school, if (length(conf)) paste('|', conf[1]) else '')
  })
  output$mycards <- renderUI({
    d <- my()
    fluidRow(column(4, metric('Available categories', nrow(d))),
      column(4, metric('Above expected', sum(d$interpretation == 'Above expected'))),
      column(4, metric('Below expected', sum(d$interpretation == 'Below expected'))))
  })
  output$myplot <- renderPlotly({ d <- my(); interval_chart(d, d$category) })
  output$mytable <- renderDT(result_table(my()))

  # TAB 2: National Benchmarking. Category choices depend on team and scope.
  output$ncategory <- renderUI({
    choices <- sort(unique(filter_conference(get_data(input$nscope, input$ngender), input$nconference)$category))
    selectInput('ncat', 'Category', choices, selected = if ('Middle Distance' %in% choices) 'Middle Distance' else choices[1])
  })
  national <- reactive({
    req(input$ncat)
    get_data(input$nscope, input$ngender) |>
      filter_conference(input$nconference) |>
      filter(category == input$ncat, n_athletes >= input$minn) |> arrange(desc(adjusted))
  })
  output$national_summary <- renderUI({
    d <- national()
    s <- filter(d, school_name_clean == input$focus)
    card(h2(input$ncat), p(input$nconference), fluidRow(
      column(4, metric('Eligible programs', nrow(d))),
      column(4, metric('Your program difference', if (nrow(s)) sprintf('%+.2f pp', s$adjusted[1]) else 'Unavailable')),
      column(4, metric('Your program athletes', if (nrow(s)) s$n_athletes[1] else 'Unavailable'))))
  })
  output$nationalplot <- renderPlotly({
    d <- national()
    shown <- if (input$direction == 'high') head(d, input$topn) else tail(d, input$topn)
    shown <- bind_rows(shown, filter(d, school_name_clean == input$focus)) |> distinct()
    labels <- paste0(shown$school_name_clean, ifelse(shown$school_name_clean == input$focus, ' *', ''))
    interval_chart(shown, labels)
  })
  output$nationaltable <- renderDT(result_table(national()))
  output$download <- downloadHandler(filename = function() 'national_benchmarks.csv',
    content = function(file) write.csv(national(), file, row.names = FALSE))

  # TAB 3: Compare Programs. Only offer schools with data for the selection.
  output$ccategory <- renderUI({
    choices <- sort(unique(filter_conference(get_data(input$cscope, input$cgender), input$cconference)$category))
    selectInput('ccat', 'Category', choices, selected = if ('Middle Distance' %in% choices) 'Middle Distance' else choices[1])
  })
  available_peers <- reactive({
    req(input$ccat)
    get_data(input$cscope, input$cgender) |> filter_conference(input$cconference) |> filter(category == input$ccat)
  })
  output$peer_choices <- renderUI({
    choices <- sort(unique(available_peers()$school_name_clean))
    selected <- intersect(c('SMU', 'TCU', 'Baylor', 'Texas'), choices)
    if (!length(selected)) selected <- head(choices, 3)
    selectizeInput('peers', 'Choose up to six eligible universities', choices,
      selected = selected, multiple = TRUE, options = list(maxItems = 6))
  })
  peers <- reactive({ available_peers() |> filter(school_name_clean %in% input$peers) })
  output$peer_note <- renderUI({
    card(h2(input$ccat), p(input$cconference), p(paste(nrow(available_peers()), 'universities have available results for this selection.')))
  })
  output$peerbars <- renderPlotly({
    d <- peers(); check_data(d)
    plot_ly(d, x = ~school_name_clean, y = ~observed, type = 'bar', name = 'Observed', marker = list(color = '#087F75')) |>
      add_trace(y = ~expected, name = 'Expected', marker = list(color = '#8292A5')) |>
      layout(barmode = 'group', xaxis = list(title = ''), yaxis = list(title = 'Improvement (%)'))
  })
  output$peerinterval <- renderPlotly({ d <- peers(); interval_chart(d, d$school_name_clean) })
  output$peertable <- renderDT(result_table(peers()))
}

# 5. LAUNCH THE APP
shinyApp(ui, server)
