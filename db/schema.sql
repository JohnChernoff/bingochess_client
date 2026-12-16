-- BingoChess: new table for archived games, in the existing bingobase database.
-- The players table is unchanged (id, name, source, gold, bingos, games); gold is simply no longer written.
-- Run once:  mariadb -h <host> -u <user> -p <database> < db/schema.sql

CREATE TABLE IF NOT EXISTS games (
    id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    white_id      INT NULL,                  -- players.id; NULL for bots
    black_id      INT NULL,
    white_name    VARCHAR(64)  NOT NULL,     -- name@source as shown in the PGN
    black_name    VARCHAR(64)  NOT NULL,
    result        VARCHAR(7)   NOT NULL,     -- 1-0, 0-1, 1/2-1/2, *
    termination   VARCHAR(16)  NOT NULL,     -- mate, time, resignation, bingo, draw, double bingo
    mode          VARCHAR(8)   NOT NULL,     -- bonus | classic
    style         VARCHAR(16)  NOT NULL,     -- card style
    time_control  VARCHAR(16)  NOT NULL,     -- seconds+increment
    plies         SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    white_bingos  TINYINT UNSIGNED  NOT NULL DEFAULT 0,
    black_bingos  TINYINT UNSIGNED  NOT NULL DEFAULT 0,
    started_at    DATETIME     NOT NULL,
    ended_at      DATETIME     NOT NULL,
    pgn           MEDIUMTEXT   NOT NULL,
    KEY idx_white (white_id, ended_at),
    KEY idx_black (black_id, ended_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Optional, only if players.id is a matching INT and you want the link enforced:
-- ALTER TABLE games
--   ADD CONSTRAINT fk_games_white FOREIGN KEY (white_id) REFERENCES players(id) ON DELETE SET NULL,
--   ADD CONSTRAINT fk_games_black FOREIGN KEY (black_id) REFERENCES players(id) ON DELETE SET NULL;
