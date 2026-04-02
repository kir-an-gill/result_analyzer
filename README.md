# Result Analyzer

A **Rails 8** app that receives student test scores from an external system (MSM), stores each result, then rolls them up into **daily summaries** and, on a specific schedule, **monthly averages**.

---

## What you get (in plain English)

1. **Ingestion** — An HTTP API accepts JSON (`student_name`, `subject`, `marks`, `timestamp`). Each request saves one row in the database.
2. **Daily roll-up** — Once per day (scheduled), the app groups results by **subject** and **calendar day** (in **UTC**) and stores: lowest mark, highest mark, and how many results that day.
3. **Monthly roll-up** — On a **particular Monday each month** (defined by a calendar rule), the app looks at recent daily summaries per subject, walks backward in time until it has “enough” results (see assumptions below), and saves average low, average high, and total count.

---

## Words that might be new

| Term | Meaning here |
|------|----------------|
| **UTC** | All “which day is it?” logic uses the app timezone, set to **UTC**. Put `Z` on your JSON times (e.g. `2026-04-10T14:00:00Z`) so you do not get surprise day boundaries. |
| **EOD** | “End of day” — the **daily** summary job. |
| **Solid Queue** | Rails’ background-job database. Jobs can run on a schedule (like cron) or when you trigger them manually. |
| **Puma** | The web server used in development (`bin/dev`). Here it can also **run** Solid Queue so you do not need a second terminal for jobs on your laptop. |
| **Cron** | A time pattern like `0 18 * * *` means “every day at 18:00”. The app uses **UTC**. |
| **No-op** | “Does nothing” — the monthly job still **runs** on most Mondays, but **exits early** unless that Monday is the special one for the month. |
| **422** | HTTP status meaning “the server understood the request but the data was invalid” (validation error). |

---

## Assumptions (how the code behaves)

- **One day = UTC midnight to midnight** for grouping daily stats.
- JSON field **`timestamp`** is saved as **`occurred_at`** in the database (we avoid naming a column `timestamp` in SQL).
- **Daily job schedule:** every day at **18:00 UTC** (`0 18 * * *`).
- **Monthly rule:** the job only applies business logic when the run date is the **Monday of the week that contains the third Wednesday** of that month. Example: **April 2026** → third Wednesday is **April 15** → that week’s Monday is **April 13**. The recurring task is set to **Mondays 18:15 UTC**; on other Mondays it still runs but **skips** the calculation.
- **Monthly “enough data” rule:** start with the **5 most recent** daily-summary days for that subject. Add **older** days one at a time until the **sum of `result_count`** is at least **200**, or you run out of history. Averages are **simple means** of each day’s `daily_low` and `daily_high` (not weighted by how many students were in that day).

---

## Prerequisites

- Use the **Ruby version** in `.ruby-version` (for example `ruby-3.4.2`). A version manager (`rbenv`, `rvm`, `asdf`) helps.
- Open a terminal and go to the **project folder** (the same folder that contains `bin/rails`):

```bash
cd /path/to/result_analyzer
```

Replace `/path/to/result_analyzer` with your real path everywhere below.

---

## First-time setup

### Option A (easiest)

This installs gems, creates folders, creates SQLite files, and prepares databases:

```bash
bin/setup --skip-server
```

Run **`bin/setup`** without `--skip-server` if you want it to start **`bin/dev`** when it finishes.

### Option B (by hand)

```bash
bundle install
mkdir -p storage tmp/pids
bin/rails db:prepare
RAILS_ENV=test bin/rails db:prepare
```

### Why two SQLite files in development?

- **`storage/development.sqlite3`** — your app data (test results, daily stats, monthly stats).
- **`storage/development_queue.sqlite3`** — **only** Solid Queue tables (job queue, recurring schedules).

`config/database.yml` tells Rails **not** to run normal migrations on the queue file. **`db/queue_schema.rb`** must stay **only** the Solid Queue schema. If someone copies **`db/schema.rb`** into **`db/queue_schema.rb`**, jobs will break.

**`bin/dev`** turns on **`SOLID_QUEUE_IN_PUMA=1`** so the web server process can run the job worker too — good for local testing.

---

## How to verify everything (copy this checklist)

Do the steps in order. Use **two terminals**: one for **`bin/dev`**, one for **curl** and **bin/rails** commands.

### Step 1 — Run the automated tests

```bash
cd /path/to/result_analyzer
bin/rails test
```

You want **no failures** and **no errors**. The summary line shows how many tests ran (for example **22**). If that number changes after new tests are added, that is fine — **zero failures** is what matters.

Optional: wipe the test database and run tests again:

```bash
bin/rails test:db
```

---

### Step 2 — Start the app locally

Terminal 1:

```bash
cd /path/to/result_analyzer
bin/dev
```

You should be able to open **http://localhost:3000** (default port).

---

### Step 3 — Health check

Terminal 2:

```bash
curl -s -o /dev/null -w "HTTP %{http_code}\n" http://localhost:3000/up
```

You want **`HTTP 200`**.

See the ingest route:

```bash
bin/rails routes -g test_result
```

You should see **`POST /api/test_results`**.

---

### Step 4 — Test the ingest API (MSM-style JSON)

Keep **`bin/dev`** running.

**4a — Good request → 201**

```bash
curl -s -w "\nHTTP %{http_code}\n" -X POST http://localhost:3000/api/test_results \
  -H "Content-Type: application/json" \
  -d '{"student_name":"Ada","subject":"Math","marks":88,"timestamp":"2026-04-10T14:00:00Z"}'
```

You should see **`"id"`** in the body and **`HTTP 201`**.

**4b — Bad fields → 422**

```bash
curl -s -w "\nHTTP %{http_code}\n" -X POST http://localhost:3000/api/test_results \
  -H "Content-Type: application/json" \
  -d '{"student_name":"","subject":"","marks":null,"timestamp":null}'
```

You should see **`HTTP 422`** and error details.

**4c — Bad timestamp → 422**

```bash
curl -s -w "\nHTTP %{http_code}\n" -X POST http://localhost:3000/api/test_results \
  -H "Content-Type: application/json" \
  -d '{"student_name":"Ada","subject":"Math","marks":10,"timestamp":"not-a-time"}'
```

You should see **`HTTP 422`**.

**4d — Optional: print the last saved result**

```bash
cd /path/to/result_analyzer
bin/rails runner "puts TestResult.order(:id).last.inspect"
```

---

### Step 5 — Test daily summaries (EOD)

Daily rows are **per subject** and **per UTC calendar day**.

**5a — Send two scores for the same subject and same day**

```bash
curl -s -X POST http://localhost:3000/api/test_results \
  -H "Content-Type: application/json" \
  -d '{"student_name":"A","subject":"Math","marks":40,"timestamp":"2026-04-10T10:00:00Z"}'

curl -s -X POST http://localhost:3000/api/test_results \
  -H "Content-Type: application/json" \
  -d '{"student_name":"B","subject":"Math","marks":95,"timestamp":"2026-04-10T11:00:00Z"}'
```

**5b — Run the daily job for that calendar day**

```bash
cd /path/to/result_analyzer
bin/rails runner "DailyResultStatisticsJob.perform_now(Date.new(2026, 4, 10))"
```

**5c — Check the stored summary**

```bash
bin/rails runner "d = DailyResultStatistic.find_by!(stat_date: Date.new(2026, 4, 10), subject: 'Math'); puts [d.daily_low, d.daily_high, d.result_count].inspect"
```

With the two scores above you should see **`[40, 95, 2]`** = lowest, highest, number of results.

---

### Step 6 — Test monthly averages

This only “counts” on the **special Monday** for that month. For **April 2026** that is **`2026-04-13`**.

**6a — Create fake daily summaries (Physics)**

This makes five recent days with 39 results each (total 195), then adds one older day with 10 more (total 205), so the code must **go back more than five days** to pass the 200 bar.

```bash
cd /path/to/result_analyzer
bin/rails runner "
DailyResultStatistic.delete_all
MonthlyResultAverage.delete_all
[10, 9, 8, 7, 6, 5].each_with_index do |day, idx|
  DailyResultStatistic.create!(
    stat_date: Date.new(2026, 4, day),
    subject: 'Physics',
    daily_low: idx,
    daily_high: idx + 100,
    result_count: idx == 5 ? 10 : 39
  )
end
puts 'Seeded daily stats for Physics'
"
```

**6b — Run the monthly job on the correct Monday**

```bash
bin/rails runner "MonthlyResultAveragesJob.perform_now(Date.new(2026, 4, 13))"
```

**6c — Check the saved monthly row**

```bash
bin/rails runner "
m = MonthlyResultAverage.find_by!(reference_month: Date.new(2026, 4, 1), subject: 'Physics')
puts({ days_in_window: m.days_in_window, total_result_count: m.total_result_count, avg_low: m.avg_daily_low.to_f, avg_high: m.avg_daily_high.to_f }.inspect)
"
```

You want **`days_in_window` = 6**, **`total_result_count` ≥ 200**, and averages that match the simple average of those six days’ lows and highs.

**6d — Wrong Monday should skip**

```bash
bin/rails runner "puts MonthlyAveragesCalculator.new(reference_month: Date.new(2026, 4, 1), run_date: Date.new(2026, 4, 6)).call.inspect"
```

You should see **`skipped: true`** and **`:not_scheduled_run_day`** (the job refuses to compute for that date).

---

### Step 7 — Real schedules (optional)

Settings live in **`config/recurring.yml`**:

| What | Which job | When (UTC) |
|------|-----------|------------|
| Daily roll-up | `DailyResultStatisticsJob` | Every day **18:00** (`0 18 * * *`) |
| Monthly check | `MonthlyResultAveragesJob` | Every **Monday 18:15** (`15 18 * * 1`) — only the “special” Monday does real work |

Locally, keep **`bin/dev`** running so Solid Queue can fire. In production you normally run something like **`bin/jobs`** alongside the web server.

Waiting for real clock time is slow — **Steps 5b and 6** are the practical way to prove behavior.

---

## Quick reviewer table

| What to prove | What to do | Pass if |
|---------------|------------|--------|
| Tests green | `bin/rails test` | Zero failures |
| Server up | `bin/dev` then visit localhost:3000 | Page loads |
| Load balancer probe | `curl … /up` | HTTP 200 |
| Ingest works | POST valid JSON | HTTP 201 + `id` |
| Validation works | POST bad JSON / bad time | HTTP 422 |
| Daily math | Job for a date + query row | Low / high / count match data |
| Monthly math | Seed + job on **2026-04-13** | `MonthlyResultAverage` row exists |
| Date guard | Calculator with **2026-04-06** | `skipped: true` |

---

## If something goes wrong

- **`bundle: command not found`** — Install Ruby and Bundler, or use the version in `.ruby-version`.
- **`could not connect to database`** — Run `bin/rails db:prepare` from the project root.
- **Daily stats empty** — Check that `timestamp` values fall on the **same UTC day** you pass to `DailyResultStatisticsJob.perform_now`.
- **Monthly row missing** — You must use the **special Monday** (for April 2026: **April 13**), not “any” Monday.
- **Weird errors after editing `db/queue_schema.rb`** — Restore it to **Solid Queue tables only** (see [Solid Queue install](https://github.com/rails/solid_queue)); do not paste `schema.rb` there.

---

## Where the code lives

| Area | Path |
|------|------|
| HTTP ingest | `app/controllers/api/test_results_controller.rb` — `POST /api/test_results` |
| Models | `app/models/test_result.rb`, `daily_result_statistic.rb`, `monthly_result_average.rb` |
| Business logic | `app/services/daily_statistics_aggregator.rb`, `monthly_averages_calculator.rb`, `calendar_rules.rb` |
| Background jobs | `app/jobs/daily_result_statistics_job.rb`, `monthly_result_averages_job.rb` |
| Tests | `test/models/`, `test/services/`, `test/integration/api/`, `test/jobs/` |
