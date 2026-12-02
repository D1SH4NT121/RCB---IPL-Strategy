/* =====================================================================
   RCB IPL STRATEGY — STUDENT ANSWER TEMPLATE
   Requires MySQL 8.0+ (uses CTEs and window functions).

   DATA NOTES (checked against ipl_dataset_.sql):
   - Match-level data (Matches / Ball_by_Ball) covers only seasons
     2013-2016 (Season_Id 6-9). "1st season" therefore = first season
     present in the data (2013); "last 4 seasons" = all four (2013-2016).
   - RCB = Team_Id 2 ('Royal Challengers Bangalore').
   - Batsman runs = Ball_by_Ball.Runs_Scored (excludes extras).
   - Balls faced exclude wides (Extra_Type_Id = 2).
   - Bowler-credited wickets exclude Kind_Out 3 (run out), 5 (retired hurt)
     and 9 (obstructing the field).
   ===================================================================== */

USE ipl;


/* =====================================================================
   OBJECTIVE QUESTIONS
   ===================================================================== */

-- O1.
-- List the different dtypes of columns in table "ball_by_ball" (using
-- information schema)

SELECT COLUMN_NAME, DATA_TYPE, IS_NULLABLE, COLUMN_KEY
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'ipl'
  AND LOWER(TABLE_NAME) = 'ball_by_ball'
ORDER BY ORDINAL_POSITION;



-- O2.
-- What is the total number of runs scored in 1st season by RCB (bonus: also
-- include the extra runs using the extra runs table)

SELECT bat.bat_runs,
       COALESCE(ex.extra_runs, 0)                 AS extra_runs,
       bat.bat_runs + COALESCE(ex.extra_runs, 0)  AS total_with_extras
FROM (SELECT SUM(b.Runs_Scored) AS bat_runs
      FROM Ball_by_Ball b
      JOIN Matches m ON m.Match_Id = b.Match_Id
      WHERE b.Team_Batting = 2
        AND m.Season_Id = (SELECT MIN(Season_Id) FROM Matches)) bat
CROSS JOIN
     (SELECT SUM(e.Extra_Runs) AS extra_runs
      FROM Extra_Runs e
      JOIN Ball_by_Ball b ON b.Match_Id = e.Match_Id AND b.Over_Id = e.Over_Id
                         AND b.Ball_Id = e.Ball_Id   AND b.Innings_No = e.Innings_No
      JOIN Matches m ON m.Match_Id = b.Match_Id
      WHERE b.Team_Batting = 2
        AND m.Season_Id = (SELECT MIN(Season_Id) FROM Matches)) ex;



-- O3.
-- How many players were more than the age of 25 during season 2014?

SELECT COUNT(*) AS players_over_25_in_2014
FROM Player p
WHERE p.Player_Id IN (SELECT pm.Player_Id
                      FROM Player_Match pm
                      JOIN Matches m ON m.Match_Id = pm.Match_Id
                      JOIN Season s  ON s.Season_Id = m.Season_Id
                      WHERE s.Season_Year = 2014)
  AND TIMESTAMPDIFF(YEAR, p.DOB,
        (SELECT MIN(m.Match_Date) FROM Matches m
         JOIN Season s ON s.Season_Id = m.Season_Id
         WHERE s.Season_Year = 2014)) > 25;



-- O4.
-- How many matches did RCB win in 2013?

SELECT COUNT(*) AS rcb_wins_2013
FROM Matches m
JOIN Season s ON s.Season_Id = m.Season_Id
WHERE s.Season_Year = 2013
  AND m.Match_Winner = 2;



-- O5.
-- List the top 10 players according to their strike rate in the last 4
-- seasons
-- (minimum 100 balls faced so tiny samples do not top the list)

SELECT p.Player_Name,
       SUM(b.Runs_Scored)                                   AS runs,
       SUM(CASE WHEN e.Extra_Type_Id = 2 THEN 0 ELSE 1 END) AS balls_faced,
       ROUND(SUM(b.Runs_Scored) * 100.0 /
             SUM(CASE WHEN e.Extra_Type_Id = 2 THEN 0 ELSE 1 END), 2) AS strike_rate
FROM Ball_by_Ball b
JOIN Matches m ON m.Match_Id = b.Match_Id
JOIN (SELECT Season_Id FROM Season ORDER BY Season_Year DESC LIMIT 4) ls
     ON ls.Season_Id = m.Season_Id
JOIN Player p ON p.Player_Id = b.Striker
LEFT JOIN Extra_Runs e ON e.Match_Id = b.Match_Id AND e.Over_Id = b.Over_Id
                      AND e.Ball_Id = b.Ball_Id   AND e.Innings_No = b.Innings_No
GROUP BY p.Player_Id, p.Player_Name
HAVING SUM(CASE WHEN e.Extra_Type_Id = 2 THEN 0 ELSE 1 END) >= 100
ORDER BY strike_rate DESC
LIMIT 10;



-- O6.
-- What are the average runs scored by each batsman considering all the
-- seasons?

SELECT p.Player_Name,
       SUM(b.Runs_Scored)                       AS total_runs,
       COUNT(DISTINCT b.Match_Id)               AS matches,
       ROUND(SUM(b.Runs_Scored) / COUNT(DISTINCT b.Match_Id), 2) AS avg_runs_per_match
FROM Ball_by_Ball b
JOIN Player p ON p.Player_Id = b.Striker
GROUP BY p.Player_Id, p.Player_Name
ORDER BY avg_runs_per_match DESC;



-- O7.
-- What are the average wickets taken by each bowler considering all the
-- seasons?

WITH bowled AS (
    SELECT Bowler, COUNT(DISTINCT Match_Id) AS matches
    FROM Ball_by_Ball
    GROUP BY Bowler
),
wk AS (
    SELECT b.Bowler, COUNT(*) AS total_wickets
    FROM Wicket_Taken w
    JOIN Ball_by_Ball b ON b.Match_Id = w.Match_Id AND b.Over_Id = w.Over_Id
                       AND b.Ball_Id = w.Ball_Id   AND b.Innings_No = w.Innings_No
    WHERE w.Kind_Out NOT IN (3, 5, 9)
    GROUP BY b.Bowler
)
SELECT p.Player_Name,
       wk.total_wickets,
       bowled.matches,
       ROUND(wk.total_wickets / bowled.matches, 2) AS avg_wickets_per_match
FROM wk
JOIN bowled ON bowled.Bowler = wk.Bowler
JOIN Player p ON p.Player_Id = wk.Bowler
ORDER BY avg_wickets_per_match DESC;



-- O8.
-- List all the players who have average runs scored greater than the overall
-- average and who have taken wickets greater than the overall average
-- (overall average = mean of the per-player averages from O6 and O7)

WITH bat AS (
    SELECT Striker AS Player_Id,
           SUM(Runs_Scored) / COUNT(DISTINCT Match_Id) AS avg_runs
    FROM Ball_by_Ball
    GROUP BY Striker
),
bowled AS (
    SELECT Bowler AS Player_Id, COUNT(DISTINCT Match_Id) AS matches
    FROM Ball_by_Ball
    GROUP BY Bowler
),
wk AS (
    SELECT b.Bowler AS Player_Id, COUNT(*) AS wkts
    FROM Wicket_Taken w
    JOIN Ball_by_Ball b ON b.Match_Id = w.Match_Id AND b.Over_Id = w.Over_Id
                       AND b.Ball_Id = w.Ball_Id   AND b.Innings_No = w.Innings_No
    WHERE w.Kind_Out NOT IN (3, 5, 9)
    GROUP BY b.Bowler
),
bowl AS (
    SELECT wk.Player_Id, wk.wkts / bowled.matches AS avg_wkts
    FROM wk JOIN bowled ON bowled.Player_Id = wk.Player_Id
)
SELECT p.Player_Name,
       ROUND(bat.avg_runs, 2)  AS avg_runs,
       ROUND(bowl.avg_wkts, 2) AS avg_wkts
FROM bat
JOIN bowl ON bowl.Player_Id = bat.Player_Id
JOIN Player p ON p.Player_Id = bat.Player_Id
WHERE bat.avg_runs  > (SELECT AVG(avg_runs) FROM bat)
  AND bowl.avg_wkts > (SELECT AVG(avg_wkts) FROM bowl)
ORDER BY bat.avg_runs DESC;



-- O9.
-- Create a table rcb_record table that shows the wins and losses of RCB in an
-- individual venue.

DROP TABLE IF EXISTS rcb_record;

CREATE TABLE rcb_record AS
SELECT v.Venue_Id,
       v.Venue_Name,
       SUM(CASE WHEN m.Match_Winner = 2 THEN 1 ELSE 0 END)                         AS wins,
       SUM(CASE WHEN m.Match_Winner IS NOT NULL AND m.Match_Winner <> 2 THEN 1 ELSE 0 END) AS losses
FROM Matches m
JOIN Venue v ON v.Venue_Id = m.Venue_Id
WHERE m.Team_1 = 2 OR m.Team_2 = 2
GROUP BY v.Venue_Id, v.Venue_Name;

SELECT * FROM rcb_record ORDER BY wins DESC;



-- O10.
-- What is the impact of bowling style on wickets taken?

SELECT bs.Bowling_skill                         AS bowling_style,
       COUNT(*)                                 AS total_wickets,
       COUNT(DISTINCT b.Bowler)                 AS num_bowlers,
       ROUND(COUNT(*) / COUNT(DISTINCT b.Bowler), 2) AS wickets_per_bowler
FROM Wicket_Taken w
JOIN Ball_by_Ball b ON b.Match_Id = w.Match_Id AND b.Over_Id = w.Over_Id
                   AND b.Ball_Id = w.Ball_Id   AND b.Innings_No = w.Innings_No
JOIN Player p ON p.Player_Id = b.Bowler
JOIN Bowling_Style bs ON bs.Bowling_Id = p.Bowling_skill
WHERE w.Kind_Out NOT IN (3, 5, 9)
GROUP BY bs.Bowling_Id, bs.Bowling_skill
ORDER BY total_wickets DESC;



-- O11.
-- Write the SQL query to provide a status of whether the performance of the
-- team is better than the previous year's performance on the basis of the
-- number of runs scored by the team in the season and the number of
-- wickets taken
-- (team = RCB; wkts = wickets taken by RCB bowlers)

WITH runs AS (
    SELECT m.Season_Id, SUM(b.Runs_Scored) AS runs
    FROM Ball_by_Ball b
    JOIN Matches m ON m.Match_Id = b.Match_Id
    WHERE b.Team_Batting = 2
    GROUP BY m.Season_Id
),
wkts AS (
    SELECT m.Season_Id, COUNT(*) AS wkts
    FROM Wicket_Taken w
    JOIN Ball_by_Ball b ON b.Match_Id = w.Match_Id AND b.Over_Id = w.Over_Id
                       AND b.Ball_Id = w.Ball_Id   AND b.Innings_No = w.Innings_No
    JOIN Matches m ON m.Match_Id = b.Match_Id
    WHERE b.Team_Bowling = 2 AND w.Kind_Out NOT IN (3, 5, 9)
    GROUP BY m.Season_Id
),
combined AS (
    SELECT s.Season_Year, runs.runs, wkts.wkts,
           runs.runs - LAG(runs.runs) OVER (ORDER BY s.Season_Year) AS runs_vs_prev,
           wkts.wkts - LAG(wkts.wkts) OVER (ORDER BY s.Season_Year) AS wkts_vs_prev
    FROM Season s
    JOIN runs ON runs.Season_Id = s.Season_Id
    JOIN wkts ON wkts.Season_Id = s.Season_Id
)
SELECT Season_Year, runs, wkts, runs_vs_prev, wkts_vs_prev,
       CASE WHEN runs_vs_prev IS NULL THEN 'Baseline (first season)'
            WHEN runs_vs_prev > 0 AND wkts_vs_prev > 0 THEN 'Better'
            WHEN runs_vs_prev < 0 AND wkts_vs_prev < 0 THEN 'Worse'
            ELSE 'Mixed'
       END AS performance_status
FROM combined
ORDER BY Season_Year;
-- NOTE: counts are season totals; RCB played different numbers of matches
-- per season (playoffs), so also compare per-match figures when presenting.



-- O12.
-- Can you derive more KPIs for the team strategy?

-- KPI 1: RCB win % by season
SELECT s.Season_Year,
       COUNT(*)                                                     AS played,
       SUM(CASE WHEN m.Match_Winner = 2 THEN 1 ELSE 0 END)          AS wins,
       ROUND(100.0 * SUM(CASE WHEN m.Match_Winner = 2 THEN 1 ELSE 0 END) / COUNT(*), 2) AS win_pct
FROM Matches m
JOIN Season s ON s.Season_Id = m.Season_Id
WHERE m.Team_1 = 2 OR m.Team_2 = 2
GROUP BY s.Season_Year
ORDER BY s.Season_Year;

-- KPI 2: Boundary reliance — % of RCB runs from 4s and 6s
SELECT ROUND(100.0 * SUM(CASE WHEN Runs_Scored IN (4, 6) THEN Runs_Scored ELSE 0 END)
             / SUM(Runs_Scored), 2) AS pct_runs_from_boundaries
FROM Ball_by_Ball
WHERE Team_Batting = 2;

-- KPI 3: Top 5 RCB run-scorers
SELECT p.Player_Name, SUM(b.Runs_Scored) AS runs
FROM Ball_by_Ball b
JOIN Player p ON p.Player_Id = b.Striker
WHERE b.Team_Batting = 2
GROUP BY p.Player_Id, p.Player_Name
ORDER BY runs DESC
LIMIT 5;



-- O13.
-- Using SQL, write a query to find out the average wickets taken by each
-- bowler in each venue. Also, rank bowlers within each venue based on their
-- average wickets.

WITH bowled AS (
    SELECT b.Bowler, m.Venue_Id, COUNT(DISTINCT b.Match_Id) AS matches
    FROM Ball_by_Ball b
    JOIN Matches m ON m.Match_Id = b.Match_Id
    GROUP BY b.Bowler, m.Venue_Id
),
wk AS (
    SELECT b.Bowler, m.Venue_Id, COUNT(*) AS wickets
    FROM Wicket_Taken w
    JOIN Ball_by_Ball b ON b.Match_Id = w.Match_Id AND b.Over_Id = w.Over_Id
                       AND b.Ball_Id = w.Ball_Id   AND b.Innings_No = w.Innings_No
    JOIN Matches m ON m.Match_Id = b.Match_Id
    WHERE w.Kind_Out NOT IN (3, 5, 9)
    GROUP BY b.Bowler, m.Venue_Id
)
SELECT v.Venue_Name,
       p.Player_Name,
       wk.wickets,
       ROUND(wk.wickets / bowled.matches, 2) AS avg_wickets,
       RANK() OVER (PARTITION BY wk.Venue_Id
                    ORDER BY wk.wickets / bowled.matches DESC) AS venue_rank
FROM wk
JOIN bowled ON bowled.Bowler = wk.Bowler AND bowled.Venue_Id = wk.Venue_Id
JOIN Player p ON p.Player_Id = wk.Bowler
JOIN Venue v  ON v.Venue_Id  = wk.Venue_Id
ORDER BY v.Venue_Name, venue_rank, p.Player_Name;



-- O14.
-- Which of the given players have consistently performed well in past
-- seasons? (will you use any visualization to solve the problem)
-- Consistent = batted in all 4 seasons, high average, low spread across seasons.
-- Visualization: bar chart of avg_runs_per_season with min-max range / error bars.

WITH season_runs AS (
    SELECT b.Striker AS Player_Id, m.Season_Id, SUM(b.Runs_Scored) AS runs
    FROM Ball_by_Ball b
    JOIN Matches m ON m.Match_Id = b.Match_Id
    GROUP BY b.Striker, m.Season_Id
)
SELECT p.Player_Name,
       COUNT(*)                    AS seasons_played,
       ROUND(AVG(sr.runs), 2)      AS avg_runs_per_season,
       MIN(sr.runs)                AS worst_season,
       MAX(sr.runs)                AS best_season,
       ROUND(STDDEV_POP(sr.runs), 2) AS runs_stddev
FROM season_runs sr
JOIN Player p ON p.Player_Id = sr.Player_Id
GROUP BY p.Player_Id, p.Player_Name
HAVING COUNT(*) = (SELECT COUNT(DISTINCT Season_Id) FROM Matches)
ORDER BY avg_runs_per_season DESC, runs_stddev ASC;



-- O15.
-- Are there players whose performance is more suited to specific venues or
-- conditions? (how would you present this using charts?)
-- (min 60 balls at the venue; chart idea: heat map player x venue on strike rate)

SELECT p.Player_Name,
       v.Venue_Name,
       SUM(b.Runs_Scored)                                   AS runs,
       SUM(CASE WHEN e.Extra_Type_Id = 2 THEN 0 ELSE 1 END) AS balls,
       ROUND(SUM(b.Runs_Scored) * 100.0 /
             SUM(CASE WHEN e.Extra_Type_Id = 2 THEN 0 ELSE 1 END), 2) AS strike_rate
FROM Ball_by_Ball b
JOIN Matches m ON m.Match_Id = b.Match_Id
JOIN Venue v   ON v.Venue_Id = m.Venue_Id
JOIN Player p  ON p.Player_Id = b.Striker
LEFT JOIN Extra_Runs e ON e.Match_Id = b.Match_Id AND e.Over_Id = b.Over_Id
                      AND e.Ball_Id = b.Ball_Id   AND e.Innings_No = b.Innings_No
GROUP BY p.Player_Id, p.Player_Name, v.Venue_Id, v.Venue_Name
HAVING SUM(CASE WHEN e.Extra_Type_Id = 2 THEN 0 ELSE 1 END) >= 60
ORDER BY strike_rate DESC
LIMIT 25;




/* =====================================================================
   SUBJECTIVE QUESTIONS
   (supporting queries — write the reasoning and charts in the .docx / .pptx)
   ===================================================================== */

-- S1.
-- How does the toss decision affect the result of the match? (which
-- visualizations could be used to present your answer better) And is the
-- impact limited to only specific venues?
-- Charts: stacked/clustered bar (bat vs field win %), venue-wise bar chart.

-- (a) overall: does the toss winner win the match?
SELECT COUNT(*) AS decided_matches,
       SUM(CASE WHEN Toss_Winner = Match_Winner THEN 1 ELSE 0 END) AS toss_winner_won,
       ROUND(100.0 * SUM(CASE WHEN Toss_Winner = Match_Winner THEN 1 ELSE 0 END) / COUNT(*), 2) AS toss_winner_win_pct
FROM Matches
WHERE Match_Winner IS NOT NULL;

-- (b) by toss decision (bat first vs field first)
SELECT td.Toss_Name AS toss_decision,
       COUNT(*)     AS matches,
       SUM(CASE WHEN m.Toss_Winner = m.Match_Winner THEN 1 ELSE 0 END) AS toss_winner_won,
       ROUND(100.0 * SUM(CASE WHEN m.Toss_Winner = m.Match_Winner THEN 1 ELSE 0 END) / COUNT(*), 2) AS win_pct
FROM Matches m
JOIN Toss_Decision td ON td.Toss_Id = m.Toss_Decide
WHERE m.Match_Winner IS NOT NULL
GROUP BY td.Toss_Name;

-- (c) by venue (venues with at least 5 decided matches)
SELECT v.Venue_Name,
       COUNT(*) AS matches,
       SUM(CASE WHEN m.Toss_Winner = m.Match_Winner THEN 1 ELSE 0 END) AS toss_winner_won,
       ROUND(100.0 * SUM(CASE WHEN m.Toss_Winner = m.Match_Winner THEN 1 ELSE 0 END) / COUNT(*), 2) AS toss_winner_win_pct,
       SUM(CASE WHEN m.Toss_Decide = 1 THEN 1 ELSE 0 END) AS chose_field
FROM Matches m
JOIN Venue v ON v.Venue_Id = m.Venue_Id
WHERE m.Match_Winner IS NOT NULL
GROUP BY v.Venue_Id, v.Venue_Name
HAVING COUNT(*) >= 5
ORDER BY toss_winner_win_pct DESC;

-- (d) by season (trend in captains' choice)
SELECT s.Season_Year,
       SUM(CASE WHEN m.Toss_Decide = 1 THEN 1 ELSE 0 END) AS chose_field,
       SUM(CASE WHEN m.Toss_Decide = 2 THEN 1 ELSE 0 END) AS chose_bat,
       ROUND(100.0 * SUM(CASE WHEN m.Toss_Winner = m.Match_Winner THEN 1 ELSE 0 END) / COUNT(*), 2) AS toss_winner_win_pct
FROM Matches m
JOIN Season s ON s.Season_Id = m.Season_Id
WHERE m.Match_Winner IS NOT NULL
GROUP BY s.Season_Year
ORDER BY s.Season_Year;



-- S2.
-- Suggest some of the players who would be best fit for the team.
-- Shortlist: batters (>=200 balls) ranked by runs, with strike rate & average.

SELECT p.Player_Name,
       SUM(b.Runs_Scored)                                   AS runs,
       SUM(CASE WHEN e.Extra_Type_Id = 2 THEN 0 ELSE 1 END) AS balls,
       ROUND(SUM(b.Runs_Scored) * 100.0 /
             SUM(CASE WHEN e.Extra_Type_Id = 2 THEN 0 ELSE 1 END), 2) AS strike_rate,
       COUNT(DISTINCT b.Match_Id)                           AS matches,
       ROUND(SUM(b.Runs_Scored) / COUNT(DISTINCT b.Match_Id), 2) AS avg_runs_per_match
FROM Ball_by_Ball b
JOIN Player p ON p.Player_Id = b.Striker
LEFT JOIN Extra_Runs e ON e.Match_Id = b.Match_Id AND e.Over_Id = b.Over_Id
                      AND e.Ball_Id = b.Ball_Id   AND e.Innings_No = b.Innings_No
GROUP BY p.Player_Id, p.Player_Name
HAVING balls >= 200
ORDER BY runs DESC
LIMIT 15;

-- Bowlers (>=200 legal balls) ranked by wickets with economy.
WITH bowl AS (
    SELECT b.Bowler,
           SUM(CASE WHEN e.Extra_Type_Id IN (2, 4) THEN 0 ELSE 1 END) AS legal_balls,
           SUM(b.Runs_Scored) + SUM(CASE WHEN e.Extra_Type_Id IN (2, 4) THEN e.Extra_Runs ELSE 0 END) AS runs_conceded
    FROM Ball_by_Ball b
    LEFT JOIN Extra_Runs e ON e.Match_Id = b.Match_Id AND e.Over_Id = b.Over_Id
                          AND e.Ball_Id = b.Ball_Id   AND e.Innings_No = b.Innings_No
    GROUP BY b.Bowler
),
wk AS (
    SELECT b.Bowler, COUNT(*) AS wickets
    FROM Wicket_Taken w
    JOIN Ball_by_Ball b ON b.Match_Id = w.Match_Id AND b.Over_Id = w.Over_Id
                       AND b.Ball_Id = w.Ball_Id   AND b.Innings_No = w.Innings_No
    WHERE w.Kind_Out NOT IN (3, 5, 9)
    GROUP BY b.Bowler
)
SELECT p.Player_Name, wk.wickets, bowl.legal_balls,
       ROUND(bowl.runs_conceded * 6.0 / bowl.legal_balls, 2) AS economy,
       ROUND(bowl.legal_balls * 1.0 / wk.wickets, 2)         AS balls_per_wicket
FROM bowl
JOIN wk ON wk.Bowler = bowl.Bowler
JOIN Player p ON p.Player_Id = bowl.Bowler
WHERE bowl.legal_balls >= 200
ORDER BY wk.wickets DESC
LIMIT 15;



-- S3.
-- What are some of the parameters that should be focused on while selecting
-- the players?
-- Player scorecard: the parameters (runs, SR, boundary %, wickets, MoM awards,
-- matches played, age) in one table so players can be compared on all of them.

WITH bat AS (
    SELECT b.Striker AS Player_Id,
           SUM(b.Runs_Scored) AS runs,
           SUM(CASE WHEN e.Extra_Type_Id = 2 THEN 0 ELSE 1 END) AS balls,
           SUM(CASE WHEN b.Runs_Scored IN (4, 6) THEN b.Runs_Scored ELSE 0 END) AS boundary_runs
    FROM Ball_by_Ball b
    LEFT JOIN Extra_Runs e ON e.Match_Id = b.Match_Id AND e.Over_Id = b.Over_Id
                          AND e.Ball_Id = b.Ball_Id   AND e.Innings_No = b.Innings_No
    GROUP BY b.Striker
),
wk AS (
    SELECT b.Bowler AS Player_Id, COUNT(*) AS wickets
    FROM Wicket_Taken w
    JOIN Ball_by_Ball b ON b.Match_Id = w.Match_Id AND b.Over_Id = w.Over_Id
                       AND b.Ball_Id = w.Ball_Id   AND b.Innings_No = w.Innings_No
    WHERE w.Kind_Out NOT IN (3, 5, 9)
    GROUP BY b.Bowler
),
mom AS (
    SELECT Man_of_the_Match AS Player_Id, COUNT(*) AS mom_awards
    FROM Matches GROUP BY Man_of_the_Match
),
played AS (
    SELECT Player_Id, COUNT(*) AS matches FROM Player_Match GROUP BY Player_Id
)
SELECT p.Player_Name,
       TIMESTAMPDIFF(YEAR, p.DOB, '2016-12-31')               AS age_2016,
       played.matches,
       COALESCE(bat.runs, 0)                                  AS runs,
       ROUND(bat.runs * 100.0 / bat.balls, 2)                 AS strike_rate,
       ROUND(100.0 * bat.boundary_runs / NULLIF(bat.runs, 0), 2) AS boundary_run_pct,
       COALESCE(wk.wickets, 0)                                AS wickets,
       COALESCE(mom.mom_awards, 0)                            AS mom_awards
FROM Player p
JOIN played ON played.Player_Id = p.Player_Id
LEFT JOIN bat ON bat.Player_Id = p.Player_Id
LEFT JOIN wk  ON wk.Player_Id  = p.Player_Id
LEFT JOIN mom ON mom.Player_Id = p.Player_Id
WHERE played.matches >= 20
ORDER BY runs DESC, wickets DESC
LIMIT 30;



-- S4.
-- Which players offer versatility in their skills and can contribute
-- effectively with both bat and ball? (can you visualize the data for the
-- same)
-- All-rounders: >= 300 runs AND >= 15 wickets. Chart: scatter (runs vs wickets).

WITH bat AS (
    SELECT Striker AS Player_Id, SUM(Runs_Scored) AS runs
    FROM Ball_by_Ball GROUP BY Striker
),
wk AS (
    SELECT b.Bowler AS Player_Id, COUNT(*) AS wickets
    FROM Wicket_Taken w
    JOIN Ball_by_Ball b ON b.Match_Id = w.Match_Id AND b.Over_Id = w.Over_Id
                       AND b.Ball_Id = w.Ball_Id   AND b.Innings_No = w.Innings_No
    WHERE w.Kind_Out NOT IN (3, 5, 9)
    GROUP BY b.Bowler
)
SELECT p.Player_Name, bat.runs, wk.wickets
FROM bat
JOIN wk ON wk.Player_Id = bat.Player_Id
JOIN Player p ON p.Player_Id = bat.Player_Id
WHERE bat.runs >= 300 AND wk.wickets >= 15
ORDER BY bat.runs + wk.wickets * 20 DESC;
-- (the "* 20" weights a wicket roughly like 20 runs of value)



-- S5.
-- Are there players whose presence positively influences the morale and
-- performance of the team? (justify your answer using visualization)
-- RCB win % when the player is in the XI vs when he is not (min 10 matches in).
-- Chart: bar chart of win_pct_with vs win_pct_without per player.

WITH rcb_matches AS (
    SELECT Match_Id, CASE WHEN Match_Winner = 2 THEN 1 ELSE 0 END AS won
    FROM Matches
    WHERE (Team_1 = 2 OR Team_2 = 2) AND Match_Winner IS NOT NULL
),
rcb_players AS (
    SELECT DISTINCT pm.Player_Id
    FROM Player_Match pm
    WHERE pm.Team_Id = 2
),
with_p AS (
    SELECT pm.Player_Id, COUNT(*) AS m_with, SUM(rm.won) AS w_with
    FROM Player_Match pm
    JOIN rcb_matches rm ON rm.Match_Id = pm.Match_Id
    WHERE pm.Team_Id = 2
    GROUP BY pm.Player_Id
)
SELECT p.Player_Name,
       wp.m_with                                   AS matches_with,
       ROUND(100.0 * wp.w_with / wp.m_with, 2)     AS win_pct_with,
       (SELECT COUNT(*) FROM rcb_matches) - wp.m_with AS matches_without,
       ROUND(100.0 * ((SELECT SUM(won) FROM rcb_matches) - wp.w_with)
             / NULLIF((SELECT COUNT(*) FROM rcb_matches) - wp.m_with, 0), 2) AS win_pct_without
FROM with_p wp
JOIN Player p ON p.Player_Id = wp.Player_Id
WHERE wp.m_with >= 10
ORDER BY win_pct_with DESC;

-- Man of the Match awards for RCB players (supporting evidence)
SELECT p.Player_Name, COUNT(*) AS mom_awards
FROM Matches m
JOIN Player_Match pm ON pm.Match_Id = m.Match_Id AND pm.Player_Id = m.Man_of_the_Match
JOIN Player p ON p.Player_Id = m.Man_of_the_Match
WHERE pm.Team_Id = 2
GROUP BY p.Player_Id, p.Player_Name
ORDER BY mom_awards DESC;



-- S6.
-- What would you suggest to RCB before going to the mega auction?
-- Evidence queries: (1) RCB phase weakness (see S9), (2) top performers who
-- are NOT RCB players, to target at auction.

WITH perf AS (
    SELECT b.Striker AS Player_Id, SUM(b.Runs_Scored) AS runs,
           SUM(CASE WHEN e.Extra_Type_Id = 2 THEN 0 ELSE 1 END) AS balls
    FROM Ball_by_Ball b
    LEFT JOIN Extra_Runs e ON e.Match_Id = b.Match_Id AND e.Over_Id = b.Over_Id
                          AND e.Ball_Id = b.Ball_Id   AND e.Innings_No = b.Innings_No
    GROUP BY b.Striker
    HAVING balls >= 200
)
SELECT p.Player_Name, perf.runs,
       ROUND(perf.runs * 100.0 / perf.balls, 2) AS strike_rate
FROM perf
JOIN Player p ON p.Player_Id = perf.Player_Id
WHERE perf.Player_Id NOT IN (SELECT DISTINCT Player_Id FROM Player_Match WHERE Team_Id = 2)
ORDER BY perf.runs DESC
LIMIT 15;



-- S7.
-- What do you think could be the factors contributing to the high-scoring
-- matches and the impact on viewership and team strategies
-- Venue-level scoring, boundary share and toss behaviour.

SELECT v.Venue_Name,
       COUNT(DISTINCT b.Match_Id)                                    AS matches,
       ROUND(SUM(b.Runs_Scored) / COUNT(DISTINCT b.Match_Id) / 2, 2) AS avg_runs_per_innings,
       ROUND(100.0 * SUM(CASE WHEN b.Runs_Scored IN (4, 6) THEN b.Runs_Scored ELSE 0 END)
             / SUM(b.Runs_Scored), 2)                                AS pct_runs_from_boundaries,
       SUM(CASE WHEN b.Runs_Scored = 6 THEN 1 ELSE 0 END)            AS sixes
FROM Ball_by_Ball b
JOIN Matches m ON m.Match_Id = b.Match_Id
JOIN Venue v   ON v.Venue_Id = m.Venue_Id
GROUP BY v.Venue_Id, v.Venue_Name
HAVING COUNT(DISTINCT b.Match_Id) >= 5
ORDER BY avg_runs_per_innings DESC;

-- 10 highest-scoring matches (bat runs only)
SELECT m.Match_Id, v.Venue_Name, s.Season_Year, SUM(b.Runs_Scored) AS match_runs
FROM Ball_by_Ball b
JOIN Matches m ON m.Match_Id = b.Match_Id
JOIN Venue v   ON v.Venue_Id = m.Venue_Id
JOIN Season s  ON s.Season_Id = m.Season_Id
GROUP BY m.Match_Id, v.Venue_Name, s.Season_Year
ORDER BY match_runs DESC
LIMIT 10;



-- S8.
-- Analyze the impact of home-ground advantage on team performance and
-- identify strategies to maximize this advantage for RCB.
-- Home ground = M Chinnaswamy Stadium (Venue_Id 1).

SELECT CASE WHEN m.Venue_Id = 1 THEN 'Home (Chinnaswamy)' ELSE 'Away / neutral' END AS ground,
       COUNT(*) AS played,
       SUM(CASE WHEN m.Match_Winner = 2 THEN 1 ELSE 0 END) AS wins,
       ROUND(100.0 * SUM(CASE WHEN m.Match_Winner = 2 THEN 1 ELSE 0 END) / COUNT(*), 2) AS win_pct
FROM Matches m
WHERE m.Team_1 = 2 OR m.Team_2 = 2
GROUP BY CASE WHEN m.Venue_Id = 1 THEN 'Home (Chinnaswamy)' ELSE 'Away / neutral' END;

-- RCB batting & bowling at home vs away
SELECT CASE WHEN m.Venue_Id = 1 THEN 'Home' ELSE 'Away' END AS ground,
       ROUND(SUM(CASE WHEN b.Team_Batting = 2 THEN b.Runs_Scored ELSE 0 END)
             / COUNT(DISTINCT m.Match_Id), 2)                AS rcb_runs_per_match,
       ROUND(SUM(CASE WHEN b.Team_Bowling = 2 THEN b.Runs_Scored ELSE 0 END)
             / COUNT(DISTINCT m.Match_Id), 2)                AS runs_conceded_per_match
FROM Ball_by_Ball b
JOIN Matches m ON m.Match_Id = b.Match_Id
WHERE b.Team_Batting = 2 OR b.Team_Bowling = 2
GROUP BY CASE WHEN m.Venue_Id = 1 THEN 'Home' ELSE 'Away' END;

-- Home win % by season and toss decision at Chinnaswamy
SELECT s.Season_Year, td.Toss_Name AS toss_decision, COUNT(*) AS matches,
       SUM(CASE WHEN m.Match_Winner = 2 THEN 1 ELSE 0 END) AS rcb_wins
FROM Matches m
JOIN Season s ON s.Season_Id = m.Season_Id
JOIN Toss_Decision td ON td.Toss_Id = m.Toss_Decide
WHERE m.Venue_Id = 1 AND (m.Team_1 = 2 OR m.Team_2 = 2)
GROUP BY s.Season_Year, td.Toss_Name
ORDER BY s.Season_Year;

-- Bowlers who take wickets at Chinnaswamy (min 5 matches bowled there)
WITH bowled AS (
    SELECT b.Bowler, COUNT(DISTINCT b.Match_Id) AS matches
    FROM Ball_by_Ball b
    JOIN Matches m ON m.Match_Id = b.Match_Id
    WHERE m.Venue_Id = 1
    GROUP BY b.Bowler
),
wk AS (
    SELECT b.Bowler, COUNT(*) AS wickets
    FROM Wicket_Taken w
    JOIN Ball_by_Ball b ON b.Match_Id = w.Match_Id AND b.Over_Id = w.Over_Id
                       AND b.Ball_Id = w.Ball_Id   AND b.Innings_No = w.Innings_No
    JOIN Matches m ON m.Match_Id = b.Match_Id
    WHERE m.Venue_Id = 1 AND w.Kind_Out NOT IN (3, 5, 9)
    GROUP BY b.Bowler
)
SELECT p.Player_Name, wk.wickets, bowled.matches,
       ROUND(wk.wickets / bowled.matches, 2) AS avg_wickets
FROM wk
JOIN bowled ON bowled.Bowler = wk.Bowler
JOIN Player p ON p.Player_Id = wk.Bowler
WHERE bowled.matches >= 5
ORDER BY avg_wickets DESC
LIMIT 8;



-- S9.
-- Come up with a visual and analytical analysis of the RCB's past season's
-- performance and potential reasons for them not winning a trophy.
-- (a) Season record
SELECT s.Season_Year,
       COUNT(*) AS played,
       SUM(CASE WHEN m.Match_Winner = 2 THEN 1 ELSE 0 END) AS wins,
       SUM(CASE WHEN m.Match_Winner IS NOT NULL AND m.Match_Winner <> 2 THEN 1 ELSE 0 END) AS losses,
       ROUND(100.0 * SUM(CASE WHEN m.Match_Winner = 2 THEN 1 ELSE 0 END) / COUNT(*), 2) AS win_pct
FROM Matches m
JOIN Season s ON s.Season_Id = m.Season_Id
WHERE m.Team_1 = 2 OR m.Team_2 = 2
GROUP BY s.Season_Year
ORDER BY s.Season_Year;

-- (b) Phase analysis: runs scored, runs conceded and wickets by phase
--     (powerplay 1-6, middle 7-15, death 16-20)
SELECT s.Season_Year,
       CASE WHEN b.Over_Id <= 6 THEN '1 Powerplay'
            WHEN b.Over_Id <= 15 THEN '2 Middle' ELSE '3 Death' END AS phase,
       SUM(CASE WHEN b.Team_Batting = 2 THEN b.Runs_Scored ELSE 0 END) AS rcb_runs_scored,
       SUM(CASE WHEN b.Team_Bowling = 2 THEN b.Runs_Scored ELSE 0 END) AS rcb_runs_conceded
FROM Ball_by_Ball b
JOIN Matches m ON m.Match_Id = b.Match_Id
JOIN Season s  ON s.Season_Id = m.Season_Id
WHERE b.Team_Batting = 2 OR b.Team_Bowling = 2
GROUP BY s.Season_Year,
         CASE WHEN b.Over_Id <= 6 THEN '1 Powerplay'
              WHEN b.Over_Id <= 15 THEN '2 Middle' ELSE '3 Death' END
ORDER BY s.Season_Year, phase;

-- (c) RCB wickets taken by phase (shows where the bowling attack fails to strike)
SELECT s.Season_Year,
       CASE WHEN b.Over_Id <= 6 THEN '1 Powerplay'
            WHEN b.Over_Id <= 15 THEN '2 Middle' ELSE '3 Death' END AS phase,
       COUNT(*) AS rcb_wickets
FROM Wicket_Taken w
JOIN Ball_by_Ball b ON b.Match_Id = w.Match_Id AND b.Over_Id = w.Over_Id
                   AND b.Ball_Id = w.Ball_Id   AND b.Innings_No = w.Innings_No
JOIN Matches m ON m.Match_Id = b.Match_Id
JOIN Season s  ON s.Season_Id = m.Season_Id
WHERE b.Team_Bowling = 2 AND w.Kind_Out NOT IN (3, 5, 9)
GROUP BY s.Season_Year,
         CASE WHEN b.Over_Id <= 6 THEN '1 Powerplay'
              WHEN b.Over_Id <= 15 THEN '2 Middle' ELSE '3 Death' END
ORDER BY s.Season_Year, phase;

-- (d) Dependence on a few batsmen: share of RCB runs by top 3 scorers per season
WITH pr AS (
    SELECT m.Season_Id, b.Striker, SUM(b.Runs_Scored) AS runs,
           ROW_NUMBER() OVER (PARTITION BY m.Season_Id ORDER BY SUM(b.Runs_Scored) DESC) AS rn
    FROM Ball_by_Ball b
    JOIN Matches m ON m.Match_Id = b.Match_Id
    WHERE b.Team_Batting = 2
    GROUP BY m.Season_Id, b.Striker
)
SELECT s.Season_Year,
       SUM(CASE WHEN pr.rn <= 3 THEN pr.runs ELSE 0 END) AS top3_runs,
       SUM(pr.runs)                                      AS team_runs,
       ROUND(100.0 * SUM(CASE WHEN pr.rn <= 3 THEN pr.runs ELSE 0 END) / SUM(pr.runs), 2) AS top3_share_pct
FROM pr
JOIN Season s ON s.Season_Id = pr.Season_Id
GROUP BY s.Season_Year
ORDER BY s.Season_Year;



-- S10.
-- How would you approach this problem, if the objective and subjective
-- questions weren't given?
-- Approach: (1) profile the data, (2) define KPIs, (3) analyse, (4) recommend.
-- Step 1 queries — data profiling / quality checks:

SELECT 'Matches' AS tbl, COUNT(*) AS row_cnt FROM Matches
UNION ALL SELECT 'Ball_by_Ball', COUNT(*) FROM Ball_by_Ball
UNION ALL SELECT 'Wicket_Taken', COUNT(*) FROM Wicket_Taken
UNION ALL SELECT 'Extra_Runs',   COUNT(*) FROM Extra_Runs
UNION ALL SELECT 'Player',       COUNT(*) FROM Player
UNION ALL SELECT 'Player_Match', COUNT(*) FROM Player_Match;

-- seasons actually covered by match data
SELECT s.Season_Year, COUNT(*) AS matches
FROM Matches m JOIN Season s ON s.Season_Id = m.Season_Id
GROUP BY s.Season_Year ORDER BY s.Season_Year;

-- missing values worth handling
SELECT SUM(CASE WHEN Runs_Scored IS NULL THEN 1 ELSE 0 END) AS null_runs_scored
FROM Ball_by_Ball;
SELECT SUM(CASE WHEN Match_Winner IS NULL THEN 1 ELSE 0 END) AS matches_without_winner,
       SUM(CASE WHEN Man_of_the_Match IS NULL THEN 1 ELSE 0 END) AS matches_without_mom
FROM Matches;



-- S11.
-- In the "Match" table, some entries in the "Opponent_Team" column are
-- incorrectly spelled as "Delhi_Capitals" instead of "Delhi_Daredevils".
-- Write an SQL query to replace all occurrences of "Delhi_Capitals" with
-- "Delhi_Daredevils".

-- The question's literal form (this dataset has no Opponent_Team column and
-- the table is called Matches, so this exact statement would raise an error):
-- UPDATE Matches SET Opponent_Team = 'Delhi_Daredevils'
-- WHERE Opponent_Team = 'Delhi_Capitals';

-- Working equivalent for this schema: team names live in the Team table.
SET SQL_SAFE_UPDATES = 0;
UPDATE Team
SET Team_Name = REPLACE(Team_Name, 'Delhi_Capitals', 'Delhi_Daredevils')
WHERE Team_Name LIKE '%Delhi_Capitals%';
SET SQL_SAFE_UPDATES = 1;



/* ===================================== END OF FILE ===================================== */
