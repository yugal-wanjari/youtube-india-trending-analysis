# What Trends on YouTube in India

An analysis of **6.1 million rows** of YouTube trending data using **Google BigQuery (SQL)** and **Power BI**.

![Dashboard](dashboard.png)

---

## The question

**What kind of videos trend on YouTube in India, and how long do they stay trending?**

## The data

| | |
|---|---|
| Rows | 6,105,075 |
| Different videos | 671,279 |
| Countries | 113 |
| Time period | October 2023 to October 2026 |
| File size | 8 GB (CSV) |

Source: a public YouTube trending dataset from Kaggle. Each row is one video on one country's trending list on one day.

## Tools

- **Google BigQuery** – to store and query the 8GB file (too big for Excel, which stops at about 1 million rows)
- **SQL** – GROUP BY, WHERE, COUNT DISTINCT, CTEs, window functions (ROW_NUMBER, LAG), CASE WHEN, SAFE_CAST
- **Power BI** – to build the dashboard

---

## Key findings

**1. Half of India's trending videos last only 1 day.**
51% of videos trend for just 1 day, 77% are gone within 2 days, and only 3% last 5 days or more. The average is 1.8 days. For creators and brands, the first 48 hours decide everything.

**2. Hindi and English are almost tied.**
Hindi has 9,120 trending videos and English has 8,135. At first, English looked half as big as Hindi. That was because English was split into codes like `en`, `en-IN` and `en-US`. After combining them, the real picture appeared.

**3. Tamil TV channels lead Indian trending.**
Vijay Television (1,038 videos), Sun TV (488) and Zee Tamil (354) are in the top 4 channels. A few big TV channels upload shows every day, so they keep getting on the trending list.

**4. Movie trailers stay trending the longest.**
The Dhurandhar trailer stayed trending in India for 10 days, the longest of any video. Pushpa 2 and The Raja Saab trailers stayed 8 days each.

---

## Problems I faced and how I fixed them

**1. The data was in the wrong columns.**
After loading, video titles were showing under `channel_name`. I found the schema was missing a `title` column, so every column had shifted by one. I fixed the schema to 18 columns.

**2. Numbers were stored as text.**
I loaded every column as text so the messy file would load without errors. Then I used `SAFE_CAST` to change views, likes and dates into proper numbers and dates. The clean table went from 8GB to 1.19GB.

**3. The same video appeared many times.**
Each video appears about 9 times (once for each day and country it trended). My first "top 10 videos" showed one video 10 times. I fixed it with `GROUP BY` and later with `ROW_NUMBER()` to keep only the latest row per video.

**4. Two methods gave different answers.**
`MAX(view_count)` said one video had 1.4 billion views, but its latest row showed 3.4 million. I checked the video day by day and found many countries showing about 1.4 billion on 2–4 April 2024, then 3.4 million by 13 April. Because many countries agreed, it was likely a real change in YouTube's count (possibly ad views being corrected), not a broken row. I then used `LAG()` to check all videos: only 36 out of 671,279 (0.005%) had views drop by more than half. So I used the latest value for rankings.

**5. A column turned out to be useless.**
I planned to compare Shorts and long videos using the `kind` column, but it had only one value (`youtube#video`) for every row, so I dropped that idea.

---

## Files in this project

| File | What it is |
|---|---|
| `queries.sql` | All SQL queries, with comments and results |
| `dashboard.png` | Screenshot of the Power BI dashboard |
| `YouTube_India_Dashboard.pbix` | The Power BI file |
| `india_days_trending.csv` | Videos by number of days trending (India) |
| `india_languages.csv` | Trending videos by language (India) |
| `india_top_channels.csv` | Top 10 channels (India) |
| `top_countries.csv` | Top 10 countries by different trending videos |

## Limits of this analysis

- The language is what the uploader set, so it can be wrong. About 1 in 9 Indian trending videos had no language set.
- The data shows which videos trended, not why. Reasons like "TV shows upload daily" are likely explanations, not proven.
