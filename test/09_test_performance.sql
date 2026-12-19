-- B01: Find highly rated games by a user
EXPLAIN (ANALYZE, BUFFERS)
SELECT game_id, rating
FROM reviews
WHERE user_id = 1 AND rating >= 8;


-- B02: Find the latest reviews of a game
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM reviews
WHERE game_id = 13
ORDER BY review_date DESC, user_id
LIMIT 30;


-- B03A: Find games in a rare category
EXPLAIN (ANALYZE, BUFFERS)
SELECT game_id
FROM game_category
WHERE category_id = 94;


-- B03B: Find games in a popular category
EXPLAIN (ANALYZE, BUFFERS)
SELECT game_id
FROM game_category
WHERE category_id = 11;


-- B04: Find play sessions of a user
EXPLAIN (ANALYZE, BUFFERS)
SELECT play_id
FROM session_players
WHERE user_id = 1;


-- B05: Find popular locations for a game
EXPLAIN (ANALYZE, BUFFERS)
SELECT location_id, COUNT(*)
FROM play_sessions
WHERE game_id = 13
GROUP BY location_id;


-- B06: Test a low-selectivity condition
EXPLAIN (ANALYZE, BUFFERS)
SELECT game_id, user_id, rating, comment
FROM reviews
WHERE rating >= 8;


-- B07: Find a user's play session details
EXPLAIN (ANALYZE, BUFFERS)
SELECT ps.play_id, ps.game_id, ps.play_date, ps.location_id
FROM session_players sp
JOIN play_sessions ps ON sp.play_id = ps.play_id
WHERE sp.user_id = 1;