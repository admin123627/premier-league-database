DROP SCHEMA IF EXISTS PremierLeague CASCADE;
CREATE SCHEMA PremierLeague;
SET search_path TO PremierLeague;

--We create a type for Position as players position can only be one of these
CREATE TYPE PlayerPosition AS ENUM (
    'Goalkeeper',
    'Defender',
    'Midfielder',
    'Forward'
);

--Entity set for stadium
CREATE TABLE Stadium (
    stadiumID INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    address TEXT NOT NULL,
    capacity INTEGER NOT NULL CHECK (capacity > 0)
);

--Entity set for Player
CREATE TABLE Player (
    playerID INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    dateOfBirth DATE NOT NULL,
    nationality TEXT NOT NULL,
    position PlayerPosition NOT NULL
);

--Entity set for Manager
CREATE TABLE Manager (
    managerID INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    dateOfBirth DATE NOT NULL,
    nationality TEXT NOT NULL
);

--Entity set for referee
CREATE TABLE Referee (
    refereeID INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    dateOfBirth DATE NOT NULL,
    nationality TEXT NOT NULL
);

--Entity set for Season
CREATE TABLE Season (
    seasonID INTEGER PRIMARY KEY,
    startDate DATE NOT NULL,
    endDate DATE NOT NULL,
    check (endDate > startDate)
);

-- Entity set for Club
-- Cannot enforce: 
-- every club has at least 11 memberships, 
-- every club has at least one managerial tenure.
-- every club participates in at least one season.
-- every club has at least 19 home and 19 away matches.
CREATE TABLE Club (
    clubID INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    city TEXT NOT NULL,
    foundingYear INTEGER NOT NULL CHECK (foundingYear > 0),
    stadiumID INTEGER NOT NULL REFERENCES Stadium(stadiumID)
);

-- Entity set for Membership
-- Cannot enforce: 
-- membership periods for a player do not overlap
-- every player has at least one membership.
CREATE TABLE Membership (
    membershipID INTEGER PRIMARY KEY,
    playerID INTEGER NOT NULL REFERENCES Player(playerID),
    clubID INTEGER NOT NULL REFERENCES Club(clubID),
    startDate DATE NOT NULL,
    contractEndDate DATE NOT NULL,
    weeklySalary NUMERIC(12,2) NOT NULL CHECK (weeklySalary >= 0),
    shirtNumber INTEGER NOT NULL CHECK (shirtNumber > 0),
    CHECK (contractEndDate > startDate),
    UNIQUE (playerID, startDate)
);

-- Entity set for Tenure, incorporating Manages and TenureAt
-- Cannot enforce:
-- every manager has at least one tenure.
-- a manager cannot manage multiple clubs simultaneously.
-- there are no gaps in a club's management history.
CREATE TABLE Tenure (
    tenureID INTEGER PRIMARY KEY,
    managerID INTEGER NOT NULL REFERENCES Manager(managerID),
    clubID INTEGER NOT NULL REFERENCES Club(clubID),
    appointmentDate DATE NOT NULL,
    UNIQUE (clubID, appointmentDate),
    UNIQUE (managerID, appointmentDate)
);

-- Relationship set for ParticipatesIn
-- Cannot enforce:
-- exactly 20 distinct clubs participate in each season.
CREATE TABLE ParticipatesIn (
    clubID INTEGER NOT NULL REFERENCES Club(clubID),
    seasonID INTEGER NOT NULL REFERENCES Season(seasonID),
    PRIMARY KEY (clubID, seasonID)
);

-- Entity set for Match, incorporating Officiates, InSeason,
-- PlayedAt, HomeTeam and AwayTeam.
-- Cannot enforce:
-- every referee officiates at least one match.
-- exactly 380 matches take place in each season.
-- every match has at least 22 player appearances.
-- every participating club plays every other participating
-- club exactly twice per season, once at home and once away.
-- the match date falls within the start and end dates of its season.

CREATE TABLE Match (
    matchID INTEGER PRIMARY KEY,
    date DATE NOT NULL,
    kickoffTime TIME NOT NULL,
    attendance INTEGER NOT NULL CHECK (attendance >= 0),

    refereeID INTEGER NOT NULL REFERENCES Referee(refereeID),
    seasonID INTEGER NOT NULL REFERENCES Season(seasonID),
    stadiumID INTEGER NOT NULL REFERENCES Stadium(stadiumID),

    -- HomeTeam relationship and its attributes
    homeClubID INTEGER NOT NULL REFERENCES Club(clubID),
    homeGoals INTEGER NOT NULL CHECK (homeGoals >= 0),
    homePossession NUMERIC(5,2) NOT NULL
        CHECK (homePossession BETWEEN 0 AND 100),
    homeShots INTEGER NOT NULL CHECK (homeShots >= 0),
    homeShotsOnTarget INTEGER NOT NULL CHECK (homeShotsOnTarget >= 0),
    homeFouls INTEGER NOT NULL CHECK (homeFouls >= 0),
    homeCorners INTEGER NOT NULL CHECK (homeCorners >= 0),

    -- AwayTeam relationship and its attributes
    awayClubID INTEGER NOT NULL REFERENCES Club(clubID),
    awayGoals INTEGER NOT NULL CHECK (awayGoals >= 0),
    awayPossession NUMERIC(5,2) NOT NULL
        CHECK (awayPossession BETWEEN 0 AND 100),
    awayShots INTEGER NOT NULL CHECK (awayShots >= 0),
    awayShotsOnTarget INTEGER NOT NULL CHECK (awayShotsOnTarget >= 0),
    awayFouls INTEGER NOT NULL CHECK (awayFouls >= 0),
    awayCorners INTEGER NOT NULL CHECK (awayCorners >= 0),

    -- The competing clubs must be distinct
    CHECK (homeClubID <> awayClubID),

    -- Possession percentages must sum to 100
    CHECK (homePossession + awayPossession = 100),

    -- Shots on target cannot exceed total shots
    CHECK (homeShotsOnTarget <= homeShots),
    CHECK (awayShotsOnTarget <= awayShots),

    -- A particular home-away fixture occurs at most once per season
    UNIQUE (seasonID, homeClubID, awayClubID),

    -- Both competing clubs must participate in the match's season
    FOREIGN KEY (homeClubID, seasonID)
        REFERENCES ParticipatesIn(clubID, seasonID),

    FOREIGN KEY (awayClubID, seasonID)
        REFERENCES ParticipatesIn(clubID, seasonID)
);

-- Relationship set for Appearance
-- Cannot enforce:
-- each club has exactly 11 starting players in each match.
-- a player appearing in a match must have an active membership
-- with one of the two competing clubs on the date of the match.

CREATE TABLE Appearance (
    playerID INTEGER NOT NULL REFERENCES Player(playerID),
    matchID INTEGER NOT NULL REFERENCES Match(matchID),
    minutesPlayed INTEGER NOT NULL CHECK (minutesPlayed BETWEEN 0 AND 90),
    goals INTEGER NOT NULL CHECK (goals >= 0),
    assists INTEGER NOT NULL CHECK (assists >= 0),
    shots INTEGER NOT NULL CHECK (shots >= 0),
    passesAttempted INTEGER NOT NULL CHECK (passesAttempted >= 0),
    passesCompleted INTEGER NOT NULL CHECK (passesCompleted >= 0),
    yellowCards INTEGER NOT NULL CHECK (yellowCards BETWEEN 0 AND 2),
    redCards INTEGER NOT NULL CHECK (redCards BETWEEN 0 AND 1),
    isStarter BOOLEAN NOT NULL,

    PRIMARY KEY (playerID, matchID),

    CHECK (passesCompleted <= passesAttempted)
);

