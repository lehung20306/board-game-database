-- A01. Find a demo user by username (also used to select session participants).
SELECT user_id, username, country
FROM users
WHERE username ILIKE '%player_00001%'
ORDER BY username, user_id
LIMIT 50;

-- A02. Populate category filter options.
SELECT category_id, category_name, category_type
FROM categories
ORDER BY category_type, category_name, category_id;

-- A03. Browse games with combined filters (example: four players, Strategy,
-- maximum 90 minutes, complexity <= 3, minimum player age = 12).
-- Exclude known expansions from standalone recommendations.
SELECT g.game_id, g.name, g.image_url, g.min_players, g.max_players,
       g.play_time, g.min_age, g.complexity_weight,
       g.external_avg_rating, g.avg_rating, g.total_votes
FROM games g
WHERE 4 BETWEEN g.min_players AND g.max_players
  AND g.play_time <= 90
  AND g.complexity_weight <= 3
  AND g.min_age <= 12
  AND EXISTS (
      SELECT 1 FROM game_category gc
      JOIN categories c ON c.category_id = gc.category_id
      WHERE gc.game_id = g.game_id
        AND c.category_name = 'Strategy' AND c.category_type = 'broad'
  )
  AND NOT EXISTS (
      SELECT 1 FROM game_expansion ge WHERE ge.expansion_id = g.game_id
  )
ORDER BY g.external_avg_rating DESC NULLS LAST, g.game_id
LIMIT 50;

-- A04. Fetch the selected game's details, including its external/community ratings.
SELECT g.game_id, g.name, p.name AS publisher, g.year_published,
       g.min_players, g.max_players, g.play_time, g.min_age,
       g.complexity_weight, g.image_url, g.external_avg_rating,
       g.external_total_votes, g.avg_rating, g.total_votes
FROM games g
JOIN publishers p ON p.publisher_id = g.publisher_id
WHERE g.game_id = 13;

-- A05. Fetch classification and creative credits without multiplying rows.
-- UNION ALL combines separate lists into one result, with a label for each kind.
SELECT 'Mechanic' AS item_type, m.mechanic_name AS item_name
FROM game_mechanic gm JOIN mechanics m ON m.mechanic_id = gm.mechanic_id
WHERE gm.game_id = 13
UNION ALL
SELECT 'Theme', t.theme_name
FROM game_theme gt JOIN themes t ON t.theme_id = gt.theme_id
WHERE gt.game_id = 13
UNION ALL
SELECT 'Category (' || c.category_type || ')', c.category_name
FROM game_category gc JOIN categories c ON c.category_id = gc.category_id
WHERE gc.game_id = 13
UNION ALL
SELECT 'Designer', d.name
FROM game_designer gd JOIN designers d ON d.designer_id = gd.designer_id
WHERE gd.game_id = 13
UNION ALL
SELECT 'Artist', a.name
FROM game_artist ga JOIN artists a ON a.artist_id = ga.artist_id
WHERE ga.game_id = 13
ORDER BY item_type, item_name;

-- A06. Show the selected game's editions.
SELECT edition_id, version_name, language, release_year
FROM editions
WHERE game_id = 13
ORDER BY release_year NULLS LAST, edition_id;

-- A07. Show the selected game's awards.
SELECT a.award_name, a.award_year, ga.status, ga.source_url
FROM game_award ga JOIN awards a ON a.award_id = ga.award_id
WHERE ga.game_id = 13
ORDER BY a.award_year DESC, a.award_id;

-- A08. Show the most recent community reviews of the selected game.
SELECT r.user_id, u.username, r.rating, r.comment, r.review_date
FROM reviews r JOIN users u ON u.user_id = r.user_id
WHERE r.game_id = 13
ORDER BY r.review_date DESC, r.user_id
LIMIT 30;

-- A09. Check whether the selected user owns, wishes for or has reviewed the game.
-- One row is returned even if all three flags are false.
SELECT EXISTS (SELECT 1 FROM user_collection
               WHERE user_id = 1 AND game_id = 13) AS is_owned,
       EXISTS (SELECT 1 FROM user_wishlist
               WHERE user_id = 1 AND game_id = 13) AS is_wishlisted,
       EXISTS (SELECT 1 FROM reviews
               WHERE user_id = 1 AND game_id = 13) AS has_reviewed;

-- A10. Retrieve the selected user's review for the Edit Review form.
-- No row means the app should offer Write Review rather than Edit Review.
SELECT rating, comment, review_date
FROM reviews
WHERE user_id = 1 AND game_id = 13;

-- A11. Populate the country and city selector for locations.
SELECT DISTINCT country, city
FROM locations
ORDER BY country, city;

-- A12. List locations within the selected city and country.
SELECT location_id, name, district, city, country
FROM locations
WHERE country = 'Vietnam' AND city = 'Hanoi'
ORDER BY district NULLS LAST, name, location_id;

-- A13. List users followed by the selected demo user.
SELECT u.user_id, u.username, u.country
FROM user_follow uf JOIN users u ON u.user_id = uf.following_id
WHERE uf.follower_id = 1
ORDER BY u.username, u.user_id;

-- A14. List the participants of a selected session (example play_id = 1).
SELECT u.user_id, u.username
FROM session_players sp JOIN users u ON u.user_id = sp.user_id
WHERE sp.play_id = 1
ORDER BY u.username, u.user_id;

-- A15. Dashboard totals.
SELECT (SELECT COUNT(*) FROM games) AS games,
       (SELECT COUNT(*) FROM users) AS users,
       (SELECT COUNT(*) FROM reviews) AS reviews,
       (SELECT COUNT(*) FROM play_sessions) AS play_sessions;

-- Future write operations (not executed in this file):
-- Review: INSERT, UPDATE rating/comment, DELETE; rating trigger required.
-- Collection: INSERT, DELETE; wishlist cleanup trigger required.
-- Wishlist: INSERT, UPDATE priority, DELETE; ownership rule required.
-- Follow: INSERT, DELETE; use selected follower and following IDs.
-- Play session: CALL the session creation procedure with the selected game,
-- location, date, duration and participants after validation is implemented.
-- Do not update games.avg_rating or games.total_votes directly in the app.
