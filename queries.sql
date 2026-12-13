-- =====================================================================
-- What Trends on YouTube in India
-- All SQL queries used in this project (Google BigQuery)
-- Data: 6.1 million rows of YouTube trending data, Oct 2023 - Oct 2026
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. CHECK THE FULL FILE LOADED
-- Counts rows, videos, countries and dates in the 8GB raw table.
-- Result: 6,105,075 rows | 671,279 videos | 113 countries
--         2023-10-26 to 2026-10-22 | 0 broken view counts
-- ---------------------------------------------------------------------
SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT video_id) AS unique_videos,
  COUNT(DISTINCT country) AS countries,
  MIN(snapshot_date) AS first_date,
  MAX(snapshot_date) AS last_date,
  COUNTIF(SAFE_CAST(view_count AS INT64) IS NULL) AS bad_view_counts
FROM `youtube-portfolio-db.media_metrics.global_youtube_raw`;


-- ---------------------------------------------------------------------
-- 2. CREATE A CLEAN TABLE
-- Keeps only the useful columns and changes text into numbers and dates.
-- Result: table went from 8GB to 1.19GB, with all 6.1M rows kept.
-- ---------------------------------------------------------------------
CREATE TABLE `youtube-portfolio-db.media_metrics.youtube_clean` AS
SELECT
  video_id,
  title,
  channel_name,
  channel_id,
  country,
  kind,
  language,
  publish_date,
  SAFE_CAST(snapshot_date AS DATE)  AS snapshot_date,
  SAFE_CAST(daily_rank AS INT64)    AS daily_rank,
  SAFE_CAST(view_count AS INT64)    AS view_count,
  SAFE_CAST(like_count AS INT64)    AS like_count,
  SAFE_CAST(comment_count AS INT64) AS comment_count
FROM `youtube-portfolio-db.media_metrics.global_youtube_raw`;


-- ---------------------------------------------------------------------
-- 3. TOP 10 VIDEOS - REMOVING DUPLICATES WITH ROW_NUMBER
-- Each video appears about 9 times (once per day and country).
-- This keeps only the latest row for each video.
-- ---------------------------------------------------------------------
WITH ranked AS (
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY video_id
      ORDER BY snapshot_date DESC, view_count DESC
    ) AS rn
  FROM `youtube-portfolio-db.media_metrics.youtube_clean`
)
SELECT video_id, title, channel_name, snapshot_date, view_count, like_count
FROM ranked
WHERE rn = 1
ORDER BY view_count DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- 4. INVESTIGATE ONE STRANGE VIDEO
-- MAX(view_count) showed 1.4 billion views, but the latest row showed
-- 3.4 million. This shows the video's views by date.
-- Result: ~1.4B on 2-4 Apr 2024 in many countries, then 3.4M by 13 Apr.
-- ---------------------------------------------------------------------
SELECT snapshot_date, country, view_count
FROM `youtube-portfolio-db.media_metrics.youtube_clean`
WHERE video_id = 'cc2-4ci4G84'
ORDER BY view_count DESC
LIMIT 20;


-- ---------------------------------------------------------------------
-- 5. DATA QUALITY CHECK WITH LAG
-- How many videos had their views fall by more than half from one day
-- to the next?
-- Result: 36 out of 671,279 videos (0.005%) - very rare.
-- ---------------------------------------------------------------------
WITH daily AS (
  SELECT video_id, snapshot_date, MAX(view_count) AS views
  FROM `youtube-portfolio-db.media_metrics.youtube_clean`
  GROUP BY video_id, snapshot_date
),
changes AS (
  SELECT
    video_id,
    snapshot_date,
    views,
    LAG(views) OVER (PARTITION BY video_id ORDER BY snapshot_date) AS prev_views
  FROM daily
)
SELECT COUNT(DISTINCT video_id) AS videos_with_big_drop
FROM changes
WHERE views < prev_views * 0.5;


-- ---------------------------------------------------------------------
-- 6. TOP CHANNELS IN INDIA
-- Result: Vijay Television (1,038), Sun TV (488), Sourav Joshi Vlogs (479)
-- ---------------------------------------------------------------------
SELECT
  channel_name,
  COUNT(DISTINCT video_id) AS total_videos
FROM `youtube-portfolio-db.media_metrics.youtube_clean`
WHERE country = 'IN'
GROUP BY channel_name
ORDER BY total_videos DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- 7. TOP 10 COUNTRIES BY DIFFERENT TRENDING VIDEOS
-- Result: India is #9.
-- ---------------------------------------------------------------------
SELECT
  country,
  COUNT(DISTINCT video_id) AS total_videos
FROM `youtube-portfolio-db.media_metrics.youtube_clean`
GROUP BY country
ORDER BY total_videos DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- 8. LANGUAGES IN INDIA (CLEANED + READABLE NAMES)
-- English was split into en, en-IN, en-US, en-GB. SPLIT combines them,
-- COALESCE labels blanks, and CASE WHEN turns codes into names.
-- Result: Hindi 9,120 | English 8,135 | Not set 3,358 | Tamil 2,830
-- ---------------------------------------------------------------------
WITH lang AS (
  SELECT
    video_id,
    COALESCE(NULLIF(SPLIT(language, '-')[SAFE_OFFSET(0)], ''), 'unknown') AS code
  FROM `youtube-portfolio-db.media_metrics.youtube_clean`
  WHERE country = 'IN'
)
SELECT
  CASE code
    WHEN 'hi' THEN 'Hindi'
    WHEN 'en' THEN 'English'
    WHEN 'ta' THEN 'Tamil'
    WHEN 'te' THEN 'Telugu'
    WHEN 'ml' THEN 'Malayalam'
    WHEN 'bh' THEN 'Bhojpuri'
    WHEN 'kn' THEN 'Kannada'
    WHEN 'or' THEN 'Odia'
    WHEN 'zxx' THEN 'No speech'
    WHEN 'unknown' THEN 'Not set'
    ELSE code
  END AS language_group,
  COUNT(DISTINCT video_id) AS total_videos
FROM lang
GROUP BY language_group
ORDER BY total_videos DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- 9. AVERAGE DAYS A VIDEO STAYS TRENDING IN INDIA
-- Result: average 1.8 days, longest 10 days (Dhurandhar trailer)
-- ---------------------------------------------------------------------
WITH video_days AS (
  SELECT
    video_id,
    COUNT(DISTINCT snapshot_date) AS days_trending
  FROM `youtube-portfolio-db.media_metrics.youtube_clean`
  WHERE country = 'IN'
  GROUP BY video_id
)
SELECT
  ROUND(AVG(days_trending), 1) AS avg_days,
  MAX(days_trending) AS max_days
FROM video_days;


-- ---------------------------------------------------------------------
-- 10. HOW MANY VIDEOS TREND FOR 1 DAY, 2 DAYS, 3 DAYS...
-- Result: 51% last 1 day | 77% gone within 2 days | only 3% last 5+ days
-- ---------------------------------------------------------------------
WITH video_days AS (
  SELECT
    video_id,
    COUNT(DISTINCT snapshot_date) AS days_trending
  FROM `youtube-portfolio-db.media_metrics.youtube_clean`
  WHERE country = 'IN'
  GROUP BY video_id
)
SELECT
  days_trending,
  COUNT(*) AS total_videos
FROM video_days
GROUP BY days_trending
ORDER BY days_trending;
