-- Q01. Search games by name (case-insensitive partial match).
-- Exact name matches appear first; a search may return multiple games.
SELECT g.game_id, g.name, p.name AS publisher,
       g.year_published, g.min_players, g.max_players, g.play_time,
       g.complexity_weight, g.external_avg_rating, g.avg_rating, g.total_votes
FROM games g
JOIN publishers p ON p.publisher_id = g.publisher_id
WHERE g.name ILIKE '%Catan%'
ORDER BY CASE WHEN LOWER(g.name) = LOWER('Catan') THEN 0 ELSE 1 END,
         g.external_total_votes DESC NULLS LAST, g.game_id
LIMIT 50;

-- Q02. Recommend standalone candidates for four players, up to 90 minutes, complexity <= 3.
-- Exclude known expansions; unrecorded expansions may still appear.
-- Unknown time or complexity is excluded by the filters.
SELECT game_id, name, min_players, max_players, play_time,
       complexity_weight, external_avg_rating, avg_rating, total_votes
FROM games
WHERE 4 BETWEEN min_players AND max_players
  AND play_time <= 90
  AND complexity_weight <= 3
  AND NOT EXISTS (
      SELECT 1 FROM game_expansion ge
      WHERE ge.expansion_id = games.game_id
  )
ORDER BY external_avg_rating DESC NULLS LAST, total_votes DESC, game_id
LIMIT 20;

-- Q03. Find Strategy games with their publisher (category is a many-to-many link).
SELECT g.game_id, g.name, p.name AS publisher, g.external_avg_rating
FROM games g
JOIN publishers p ON p.publisher_id = g.publisher_id
JOIN game_category gc ON gc.game_id = g.game_id
JOIN categories c ON c.category_id = gc.category_id
WHERE c.category_name = 'Strategy' AND c.category_type = 'broad'
ORDER BY g.external_avg_rating DESC NULLS LAST, g.game_id
LIMIT 20;

-- Q04. List the mechanics of a game by exact name.
-- Include game_id because game names are not unique.
SELECT g.game_id, g.name AS game_name, m.mechanic_name
FROM games g
JOIN game_mechanic gm ON gm.game_id = g.game_id
JOIN mechanics m ON m.mechanic_id = gm.mechanic_id
WHERE g.name ILIKE 'Catan'
ORDER BY g.game_id, m.mechanic_name;

-- Q05. Top community-rated games with at least 30 reviews.
SELECT g.game_id, g.name, COUNT(*) AS review_count,
       ROUND(AVG(r.rating), 3) AS mean_rating
FROM games g
JOIN reviews r ON r.game_id = g.game_id
GROUP BY g.game_id, g.name
HAVING COUNT(*) >= 30
ORDER BY mean_rating DESC, review_count DESC, g.game_id
LIMIT 10;

-- Q06. Publishers with at least 20 games in the catalog.
SELECT p.publisher_id, p.name AS publisher, COUNT(*) AS game_count
FROM publishers p
JOIN games g ON g.publisher_id = p.publisher_id
GROUP BY p.publisher_id, p.name
HAVING COUNT(*) >= 20
ORDER BY game_count DESC, p.publisher_id;

-- Q07. People credited in both creative roles (according to project mappings).
SELECT p.person_id, p.person_name, d.name AS designer_name, a.name AS artist_name
FROM people p
JOIN designer_person dp ON dp.person_id = p.person_id
JOIN designers d ON d.designer_id = dp.designer_id
JOIN artist_person ap ON ap.person_id = p.person_id
JOIN artists a ON a.artist_id = ap.artist_id
ORDER BY p.person_name, p.person_id
LIMIT 20;

-- Q08. List award-winning games and their awards.
SELECT g.game_id, g.name, a.award_name, a.award_year, ga.status
FROM games g
JOIN game_award ga ON ga.game_id = g.game_id
JOIN awards a ON a.award_id = ga.award_id
WHERE ga.status = 'Winner'
ORDER BY a.award_year DESC, g.game_id, a.award_id;

-- Q09. Find all descendants of a game searched by exact name.
-- The root ID distinguishes games that share a name.
-- UNION (not UNION ALL) avoids repeatedly visiting the same game ID.
WITH RECURSIVE expansion_tree(root_game_id, game_id) AS (
    SELECT b.game_id, ge.expansion_id
    FROM games b
    JOIN game_expansion ge ON ge.base_game_id = b.game_id
    WHERE b.name ILIKE 'Catan'
    UNION
    SELECT et.root_game_id, ge.expansion_id
    FROM game_expansion ge
    JOIN expansion_tree et ON et.game_id = ge.base_game_id
)
SELECT et.root_game_id, g.game_id, g.name, g.year_published
FROM expansion_tree et
JOIN games g ON g.game_id = et.game_id
WHERE et.root_game_id <> g.game_id
ORDER BY et.root_game_id, g.year_published NULLS LAST, g.game_id;

-- Q10. Show the selected user's owned games.
SELECT g.game_id, g.name, uc.purchase_date, g.avg_rating
FROM user_collection uc
JOIN games g ON g.game_id = uc.game_id
WHERE uc.user_id = 1
ORDER BY uc.purchase_date DESC, g.game_id;

-- Q11. Show the selected user's wishlist in priority order.
SELECT g.game_id, g.name, uw.priority, g.external_avg_rating
FROM user_wishlist uw
JOIN games g ON g.game_id = uw.game_id
WHERE uw.user_id = 1
ORDER BY uw.priority DESC, g.external_avg_rating DESC NULLS LAST, g.game_id;

-- Q12. Find highly rated games that the selected user does not own.
SELECT g.game_id, g.name, g.external_avg_rating
FROM games g
WHERE g.external_avg_rating >= 7.5
  AND NOT EXISTS (
      SELECT 1 FROM user_collection uc
      WHERE uc.user_id = 1 AND uc.game_id = g.game_id
  )
ORDER BY g.external_avg_rating DESC, g.game_id
LIMIT 20;

-- Q13. Identify the selected user's most-played broad categories.
-- A session may count towards multiple categories.
SELECT c.category_id, c.category_name, COUNT(*) AS session_count
FROM session_players sp
JOIN play_sessions ps ON ps.play_id = sp.play_id
JOIN game_category gc ON gc.game_id = ps.game_id
JOIN categories c ON c.category_id = gc.category_id
WHERE sp.user_id = 1 AND c.category_type = 'broad'
GROUP BY c.category_id, c.category_name
ORDER BY session_count DESC, c.category_id;

-- Q14. Find unowned games rated at least 8 by someone the selected user follows.
SELECT g.game_id, g.name, g.external_avg_rating
FROM games g
WHERE EXISTS (
    SELECT 1
    FROM user_follow uf
    JOIN reviews r ON r.user_id = uf.following_id
    WHERE uf.follower_id = 1 AND r.game_id = g.game_id AND r.rating >= 8
)
AND NOT EXISTS (
    SELECT 1 FROM user_collection uc
    WHERE uc.user_id = 1 AND uc.game_id = g.game_id
)
ORDER BY g.external_avg_rating DESC NULLS LAST, g.game_id
LIMIT 20;

-- Q15. Personalized recommendations based on the user's highly rated categories.
-- If the user has no preferences or results, use Q12 as a fallback in the app.
-- Score = sum of positive-review counts across matching broad categories.
WITH preferences AS (
    SELECT gc.category_id, COUNT(*) AS preference_weight
    FROM reviews r
    JOIN game_category gc ON gc.game_id = r.game_id
    JOIN categories c ON c.category_id = gc.category_id
    WHERE r.user_id = 1 AND r.rating >= 8 AND c.category_type = 'broad'
    GROUP BY gc.category_id
)
SELECT g.game_id, g.name, SUM(p.preference_weight) AS preference_score,
       g.external_avg_rating
FROM preferences p
JOIN game_category gc ON gc.category_id = p.category_id
JOIN games g ON g.game_id = gc.game_id
WHERE NOT EXISTS (
    SELECT 1 FROM user_collection uc
    WHERE uc.user_id = 1 AND uc.game_id = g.game_id
)
AND NOT EXISTS (
    SELECT 1 FROM reviews r
    WHERE r.user_id = 1 AND r.game_id = g.game_id
)
GROUP BY g.game_id, g.name, g.external_avg_rating
ORDER BY preference_score DESC, g.external_avg_rating DESC NULLS LAST, g.game_id
LIMIT 20;

-- Q16. Recommend Hanoi locations for the selected game (Catan, ID 13).
-- The game ID comes from Q01 or the app game selector, not from typed text.
-- Locations without a Catan session remain visible with a zero count.
-- Past sessions do not prove current game availability.
SELECT l.location_id, l.name, l.district, l.city,
       COUNT(ps.play_id) AS matching_game_sessions
FROM locations l
LEFT JOIN play_sessions ps ON ps.location_id = l.location_id AND ps.game_id = 13
WHERE l.city = 'Hanoi' AND l.country = 'Vietnam'
GROUP BY l.location_id, l.name, l.district, l.city
ORDER BY matching_game_sessions DESC, l.location_id
LIMIT 10;

-- Q17. Show the selected user's play history.
SELECT ps.play_id, ps.play_date, g.name AS game_name,
       l.name AS location_name, l.city, ps.duration_minutes
FROM session_players sp
JOIN play_sessions ps ON ps.play_id = sp.play_id
JOIN games g ON g.game_id = ps.game_id
JOIN locations l ON l.location_id = ps.location_id
WHERE sp.user_id = 1
ORDER BY ps.play_date DESC, ps.play_id DESC;

-- Q18. Find games with a community rating above the average of rated games.
-- AVG ignores NULL ratings; each rated game has equal weight in this benchmark.
SELECT game_id, name, avg_rating, total_votes
FROM games
WHERE avg_rating > (SELECT AVG(avg_rating) FROM games)
ORDER BY avg_rating DESC, total_votes DESC, game_id
LIMIT 20;

-- Q19. Rank the top three distinct community rating levels in each broad category.
-- Equal ratings share the same DENSE_RANK and may produce more than three games.
WITH ranked_games AS (
    SELECT c.category_id, c.category_name, g.game_id, g.name,
           g.avg_rating, g.total_votes,
           DENSE_RANK() OVER (
               PARTITION BY c.category_id ORDER BY g.avg_rating DESC
           ) AS category_rank
    FROM categories c
    JOIN game_category gc ON gc.category_id = c.category_id
    JOIN games g ON g.game_id = gc.game_id
    WHERE c.category_type = 'broad' AND g.total_votes >= 30
)
SELECT category_name, category_rank, game_id, name, avg_rating, total_votes
FROM ranked_games
WHERE category_rank <= 3
ORDER BY category_name, category_rank, total_votes DESC, game_id;

-- Q20. Compare engagement across games without multiplying rows in joins.
-- Aggregate each one-to-many relationship before joining to games.
WITH review_counts AS (
    SELECT game_id, COUNT(*) AS review_count FROM reviews GROUP BY game_id
), collection_counts AS (
    SELECT game_id, COUNT(*) AS owner_count FROM user_collection GROUP BY game_id
), session_counts AS (
    SELECT game_id, COUNT(*) AS play_count FROM play_sessions GROUP BY game_id
)
SELECT g.game_id, g.name,
       COALESCE(r.review_count, 0) AS review_count,
       COALESCE(c.owner_count, 0) AS owner_count,
       COALESCE(s.play_count, 0) AS play_count
FROM games g
LEFT JOIN review_counts r ON r.game_id = g.game_id
LEFT JOIN collection_counts c ON c.game_id = g.game_id
LEFT JOIN session_counts s ON s.game_id = g.game_id
ORDER BY review_count DESC, owner_count DESC, g.game_id
LIMIT 20;
