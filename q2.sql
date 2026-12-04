-- Find players who have appeared in at least 15 matches in every season,
-- played at least 900 mins in each season, and their goals per minutes have not decreased from season to season
-- Give their id, name, position, and average goals per 90 mins over all seasons 

SET search_path TO PremierLeague;

DROP VIEW IF EXISTS ExperiencedSeasons CASCADE;
DROP VIEW IF EXISTS ExperiencedPlayers CASCADE;
DROP VIEW IF EXISTS SeasonPerformance CASCADE;
DROP VIEW IF EXISTS PerformanceViolations CASCADE;

CREATE VIEW ExperiencedSeasons AS
SELECT a.playerID, m.seasonID,
       COUNT(*) AS numAppearances,
       SUM(a.minutesPlayed) AS totalMinutes,
       SUM(a.goals) AS totalGoals
FROM Appearance a
JOIN Match m ON a.matchID = m.matchID
GROUP BY a.playerID, m.seasonID
HAVING COUNT(*) >= 15
   AND SUM(a.minutesPlayed) >= 900;

CREATE VIEW ExperiencedPlayers AS
SELECT playerID
FROM ExperiencedSeasons
GROUP BY playerID
HAVING COUNT(*) = (SELECT COUNT(*) FROM Season);

CREATE VIEW SeasonPerformance AS
SELECT e.playerID, e.seasonID, s.startDate,
       e.numAppearances,
       e.totalMinutes,
       e.totalGoals,
       90.0 * e.totalGoals / e.totalMinutes AS goalsPer90
FROM ExperiencedSeasons e
JOIN ExperiencedPlayers p ON e.playerID = p.playerID
JOIN Season s ON e.seasonID = s.seasonID;

CREATE VIEW PerformanceViolations AS
SELECT DISTINCT s1.playerID
FROM SeasonPerformance s1
JOIN SeasonPerformance s2
    ON s1.playerID = s2.playerID
WHERE s1.startDate < s2.startDate
  AND s1.goalsPer90 > s2.goalsPer90;

SELECT p.playerID,
       p.name AS playerName,
       p.position,
       ROUND(90.0 * SUM(s.totalGoals) / SUM(s.totalMinutes), 3)
           AS careerGoalsPer90
FROM Player p
JOIN SeasonPerformance s ON p.playerID = s.playerID
WHERE p.playerID NOT IN (
    SELECT playerID
    FROM PerformanceViolations
)
GROUP BY p.playerID, p.name, p.position
ORDER BY careerGoalsPer90 DESC;