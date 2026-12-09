-- For this question we want to write a query that finds for each club their 
-- win percentage for all games, away games, and home games

SET search_path TO PremierLeague;

DROP VIEW IF EXISTS HomeResults CASCADE;
DROP VIEW IF EXISTS AwayResults CASCADE;

-- Number of home games and home wins for each club.
CREATE VIEW HomeResults AS
SELECT homeClubID AS clubID,
       COUNT(*) AS homeGames,
       COUNT(CASE WHEN homeGoals > awayGoals THEN 1 END) AS homeWins
FROM Match
GROUP BY homeClubID;

-- Number of away games and away wins for each club.
CREATE VIEW AwayResults AS
SELECT awayClubID AS clubID,
       COUNT(*) AS awayGames,
       COUNT(CASE WHEN awayGoals > homeGoals THEN 1 END) AS awayWins
FROM Match
GROUP BY awayClubID;

-- Calculate overall, home and away win percentages.
SELECT c.clubID,
       c.name AS clubName,
       ROUND(100.0 * (h.homeWins + a.awayWins)
           / (h.homeGames + a.awayGames), 2) AS overallWinPercentage,
       ROUND(100.0 * h.homeWins / h.homeGames, 2) AS homeWinPercentage,
       ROUND(100.0 * a.awayWins / a.awayGames, 2) AS awayWinPercentage
FROM Club c
LEFT JOIN HomeResults h ON c.clubID = h.clubID
LEFT JOIN AwayResults a ON c.clubID = a.clubID
ORDER BY overallWinPercentage DESC;