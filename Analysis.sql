-- Creating database

CREATE DATABASE spotify_ab_test;
USE spotify_ab_test;

-- Users Table Create

CREATE TABLE users_experiment_map (
    User_ID VARCHAR(20) PRIMARY KEY,
    Variant VARCHAR(20),
    Region VARCHAR(50),
    Premium_Status VARCHAR(20),
    Account_Age_Days INT
);

-- Step 2: Activity Table Create

CREATE TABLE daily_user_activity (
    Date DATE,
    User_ID VARCHAR(20),
    Podcast_Minutes_Listened DECIMAL(10,2),
    Music_Minutes_Listened DECIMAL(10,2),
    Discovery_Feed_Clicks INT,
    App_Crashes INT
);

DESCRIBE users_experiment_map;

SHOW GLOBAL VARIABLES LIKE 'local_infile';

SET GLOBAL local_infile = 1;

DESCRIBE daily_user_activity;

-- Importing data into the table 1

LOAD DATA LOCAL INFILE 'C:/Users/Mahakal Enterprises/Downloads/8f36ed1a3e12cc1c2dd80816c1684de6/users_experiment_map.csv'
INTO TABLE users_experiment_map
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

-- Importing data into the table 2

LOAD DATA LOCAL INFILE 'C:/Users/Mahakal Enterprises/Downloads/8f36ed1a3e12cc1c2dd80816c1684de6/daily_user_activity.csv'
INTO TABLE daily_user_activity
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;


SELECT COUNT(*) AS total_users
FROM users_experiment_map;

SELECT COUNT(*) AS total_activity_records
FROM daily_user_activity;

-- Data Cleaning Process started 

-- Checking duplicates

SELECT 
User_ID, Date, COUNT(*) AS duplicate_count
FROM daily_user_activity
GROUP BY User_ID, Date
HAVING COUNT(*) > 1;

-- Checking duplicates By Row number

WITH duplicate_check AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY User_ID, Date
            ORDER BY User_ID) AS rn
    FROM daily_user_activity)
SELECT *
FROM duplicate_check
WHERE rn > 1;

-- Deleting duplicates by Row_Number

WITH duplicate_check AS (
    SELECT *,
        ROW_NUMBER() OVER (PARTITION BY User_ID, Date
            ORDER BY User_ID ) AS rn
    FROM daily_user_activity)
DELETE d
FROM daily_user_activity AS d
JOIN duplicate_check AS c
    ON d.User_ID = c.User_ID
    AND d.Date = c.Date
    AND c.rn > 1;

-- Inspecting The orphan User ID

SELECT COUNT(*) AS orphan_records
FROM daily_user_activity AS d
LEFT JOIN users_experiment_map AS u
    ON d.User_ID = u.User_ID
WHERE u.User_ID IS NULL;

-- 20

SELECT d.*
FROM daily_user_activity AS d
LEFT JOIN users_experiment_map AS u
    ON d.User_ID = u.User_ID
WHERE u.User_ID IS NULL;

-- Deleting Orphan User_ID

DELETE d
FROM daily_user_activity AS d
LEFT JOIN users_experiment_map AS u
    ON d.User_ID = u.User_ID
WHERE u.User_ID IS NULL;

-- Inspecting all Outliers in Podcast_Minutes_Listened

SELECT 
    COUNT(*) AS invalid_records
FROM daily_user_activity
WHERE Podcast_Minutes_Listened > 1440;

SELECT *
FROM daily_user_activity
WHERE Podcast_Minutes_Listened > 1440;

-- Deleting all outliers from Podcast_Minutes_Listened column

DELETE FROM daily_user_activity
WHERE Podcast_Minutes_Listened > 1440;

SELECT
    COUNT(*) AS total_records,
    SUM(CASE WHEN Podcast_Minutes_Listened IS NULL THEN 1 ELSE 0 END) AS null_podcast_minutes,
    SUM(CASE WHEN Music_Minutes_Listened IS NULL THEN 1 ELSE 0 END) AS null_music_minutes,
    SUM(CASE WHEN Discovery_Feed_Clicks IS NULL THEN 1 ELSE 0 END) AS null_feed_clicks,
    SUM(CASE WHEN App_Crashes IS NULL THEN 1 ELSE 0 END) AS null_app_crashes
FROM daily_user_activity;

-- Standardize Region 

SELECT Region,COUNT(*) AS total_users
FROM users_experiment_map
GROUP BY Region
ORDER BY Region;

-- Updating Region to Upper and Trim 
 
UPDATE users_experiment_map
SET Region = UPPER(TRIM(Region));

SELECT Region, COUNT(*) AS total_users
FROM users_experiment_map
GROUP BY Region;

-- Region, total_users
-- LATAM	      303
-- APAC	          344
-- EUROPE	      598
-- NORTH AMERICA  633
-- MEA	          122


SELECT
    COUNT(*) AS total_users,
    SUM(CASE WHEN Account_Age_Days IS NULL THEN 1 ELSE 0 END) AS missing_account_age
FROM users_experiment_map;


SELECT Variant,
    COUNT(*) AS total_users,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM users_experiment_map),2) AS percentage
FROM users_experiment_map
GROUP BY Variant;

-- Variant, total_users, percentage
-- Control	 1015	     50.75
-- Treatment  985	     49.25

SELECT
    2000 AS total_users,
    985 AS treatment_users,
    1015 AS control_users,
    ROUND(
        POW(985 - 1000, 2) / 1000 +
        POW(1015 - 1000, 2) / 1000,
        4
    ) AS chi_square_statistic;
    
-- total_users, treatment_users, control_users, chi_square_statistic
-- 2000      	985	             1015	        0.45

SELECT Region,
    SUM(CASE WHEN Variant = 'Control' THEN 1 ELSE 0 END) AS Control_Users,
    SUM(CASE WHEN Variant = 'Treatment' THEN 1 ELSE 0 END) AS Treatment_Users
FROM users_experiment_map
GROUP BY Region
ORDER BY Region;

-- Region, Control_Users, Treatment_Users
-- APAC	           155	      189
-- EUROPE	       307        291
-- LATAM	       173   	  130
-- MEA	           55	      67
-- NORTH AMERICA   325	      308


SELECT
    Premium_Status,
    SUM(CASE WHEN Variant = 'Control' THEN 1 ELSE 0 END) AS Control_Users,
    SUM(CASE WHEN Variant = 'Treatment' THEN 1 ELSE 0 END) AS Treatment_Users
FROM users_experiment_map
GROUP BY Premium_Status
ORDER BY Premium_Status;

-- Premium_Status, Control_Users, Treatment_Users
-- Free         	560	           541
-- Premium	        455	           444

SELECT Variant,
    COUNT(*) AS Total_Users,
    ROUND(AVG(Account_Age_Days), 2) AS Avg_Account_Age,
    MIN(Account_Age_Days) AS Min_Account_Age,
    MAX(Account_Age_Days) AS Max_Account_Age
FROM users_experiment_map
GROUP BY Variant;

-- Variant, Total_Users, Avg_Account_Age, Min_Account_Age, Max_Account_Age
-- Treatment	985	      797.55	       0	            4000
-- Control	    1015	  830.32	       0	            3425

SELECT
    (SELECT COUNT(*) FROM users_experiment_map) AS total_users,
    (SELECT COUNT(*) FROM daily_user_activity) AS activity_records;
    
    SELECT
    MIN(Date) AS experiment_start_date,
    MAX(Date) AS experiment_end_date,
    COUNT(DISTINCT Date) AS total_experiment_days
FROM daily_user_activity;

-- experiment_start_date, experiment_end_date, total_experiment_days
-- 2025-03-03	           2025-03-16	        14

-- Creating A New (user_level_analysis) Table to join These two tables 

CREATE TABLE user_level_analysis AS
SELECT
    u.User_ID,
    u.Variant,
    u.Region,
    u.Premium_Status,
    u.Account_Age_Days,

    COALESCE(SUM(d.Podcast_Minutes_Listened), 0) AS Total_Podcast_Minutes,
    COALESCE(SUM(d.Music_Minutes_Listened), 0) AS Total_Music_Minutes,
    COALESCE(SUM(d.Discovery_Feed_Clicks), 0) AS Total_Feed_Clicks,
    COALESCE(SUM(d.App_Crashes), 0) AS Total_App_Crashes,
    COUNT(DISTINCT d.Date) AS Active_Days

FROM users_experiment_map u
LEFT JOIN daily_user_activity d
    ON u.User_ID = d.User_ID
GROUP BY
    u.User_ID,
    u.Variant,
    u.Region,
    u.Premium_Status,
    u.Account_Age_Days;

-- Checking the table

SELECT * FROM user_level_analysis;

SELECT COUNT(*) AS zero_activity_users
FROM user_level_analysis
WHERE Active_Days = 0;


SELECT Variant,
    COUNT(*) AS Total_Users,
    ROUND(AVG(Total_Podcast_Minutes / 14.0), 2) AS Avg_Daily_Podcast_Minutes
FROM user_level_analysis
GROUP BY Variant;

-- Variant,     Total_Users, Avg_Daily_Podcast_Minutes
-- Treatment	 985	       11.39
-- Control	     1015	       10.32

SELECT Variant,
    ROUND(STDDEV_SAMP(Total_Podcast_Minutes / 14.0), 2) AS Std_Dev
FROM user_level_analysis
GROUP BY Variant;

-- Variant,   Std_Dev
-- Treatment   10.69
-- Control	    8.91
