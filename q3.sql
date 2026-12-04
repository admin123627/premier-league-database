
-- Squad utilization:
-- For each club, report its ID, name, number of distinct members,
-- number of unused members, number of members who appeared in at
-- least 50% of matches during their membership periods, average
-- total minutes played per member, and utilization percentage.
-- Include unused players as having played zero minutes.

SET search_path TO PremierLeague;

DROP VIEW IF EXISTS EligibleMatches CASCADE;
DROP VIEW IF EXISTS MemberPerformance CASCADE;

-- Find all matches that each player was eligible to play
-- for a club during their membership periods.
CREATE VIEW EligibleMatches AS
SELECT DISTINCT mem.playerID, mem.clubID, m.matchID
FROM Membership mem
JOIN Match m
    ON (mem.clubID = m.homeClubID OR mem.clubID = m.awayClubID)
    AND m.date BETWEEN mem.startDate AND mem.contractEndDate;

-- Calculate the number of eligible matches, actual appearances,
-- and total minutes played for each player at each club.
CREATE VIEW MemberPerformance AS
SELECT mem.playerID,
       mem.clubID,
       COUNT(e.matchID) AS eligibleGames,
       COUNT(a.matchID) AS actualAppearances,
       SUM(CASE WHEN a.minutesPlayed IS NULL
           THEN 0 ELSE a.minutesPlayed END) AS totalMinutes
FROM (
    SELECT DISTINCT playerID, clubID
    FROM Membership
) mem
LEFT JOIN EligibleMatches e
    ON mem.playerID = e.playerID
    AND mem.clubID = e.clubID
LEFT JOIN Appearance a
    ON e.playerID = a.playerID
    AND e.matchID = a.matchID
GROUP BY mem.playerID, mem.clubID;

-- Calculate squad utilization statistics for each club.
SELECT c.clubID,
       c.name AS clubName,
       COUNT(*) AS numPlayers,
       COUNT(CASE WHEN p.actualAppearances = 0
           THEN 1 END) AS numUnusedPlayers,
       COUNT(CASE WHEN p.eligibleGames > 0
           AND p.actualAppearances >= 0.5 * p.eligibleGames
           THEN 1 END) AS numRegularPlayers,
       ROUND(AVG(p.totalMinutes), 2) AS averageMinutes,
       ROUND(100.0 * COUNT(CASE WHEN p.actualAppearances > 0
           THEN 1 END) / COUNT(*), 2) AS utilizationPercentage
FROM Club c
JOIN MemberPerformance p ON c.clubID = p.clubID
GROUP BY c.clubID, c.name
ORDER BY utilizationPercentage DESC, c.clubID;