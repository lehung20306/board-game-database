-- Run in pgAdmin Query Tool after import.
-- Compare actual counts with the supplied dataset.
WITH counts AS (
    SELECT 'publishers' AS table_name, COUNT(*) AS actual_rows, 1819 AS expected_rows FROM public.publishers
    UNION ALL
    SELECT 'designers' AS table_name, COUNT(*) AS actual_rows, 5077 AS expected_rows FROM public.designers
    UNION ALL
    SELECT 'artists' AS table_name, COUNT(*) AS actual_rows, 7212 AS expected_rows FROM public.artists
    UNION ALL
    SELECT 'people' AS table_name, COUNT(*) AS actual_rows, 11378 AS expected_rows FROM public.people
    UNION ALL
    SELECT 'awards' AS table_name, COUNT(*) AS actual_rows, 40 AS expected_rows FROM public.awards
    UNION ALL
    SELECT 'games' AS table_name, COUNT(*) AS actual_rows, 10122 AS expected_rows FROM public.games
    UNION ALL
    SELECT 'mechanics' AS table_name, COUNT(*) AS actual_rows, 182 AS expected_rows FROM public.mechanics
    UNION ALL
    SELECT 'themes' AS table_name, COUNT(*) AS actual_rows, 787 AS expected_rows FROM public.themes
    UNION ALL
    SELECT 'categories' AS table_name, COUNT(*) AS actual_rows, 103 AS expected_rows FROM public.categories
    UNION ALL
    SELECT 'game_mechanic' AS table_name, COUNT(*) AS actual_rows, 35092 AS expected_rows FROM public.game_mechanic
    UNION ALL
    SELECT 'game_theme' AS table_name, COUNT(*) AS actual_rows, 17957 AS expected_rows FROM public.game_theme
    UNION ALL
    SELECT 'game_category' AS table_name, COUNT(*) AS actual_rows, 41420 AS expected_rows FROM public.game_category
    UNION ALL
    SELECT 'game_expansion' AS table_name, COUNT(*) AS actual_rows, 122 AS expected_rows FROM public.game_expansion
    UNION ALL
    SELECT 'editions' AS table_name, COUNT(*) AS actual_rows, 972 AS expected_rows FROM public.editions
    UNION ALL
    SELECT 'game_designer' AS table_name, COUNT(*) AS actual_rows, 13688 AS expected_rows FROM public.game_designer
    UNION ALL
    SELECT 'game_artist' AS table_name, COUNT(*) AS actual_rows, 19015 AS expected_rows FROM public.game_artist
    UNION ALL
    SELECT 'game_award' AS table_name, COUNT(*) AS actual_rows, 40 AS expected_rows FROM public.game_award
    UNION ALL
    SELECT 'designer_person' AS table_name, COUNT(*) AS actual_rows, 5077 AS expected_rows FROM public.designer_person
    UNION ALL
    SELECT 'artist_person' AS table_name, COUNT(*) AS actual_rows, 7212 AS expected_rows FROM public.artist_person
    UNION ALL
    SELECT 'users' AS table_name, COUNT(*) AS actual_rows, 5000 AS expected_rows FROM public.users
    UNION ALL
    SELECT 'locations' AS table_name, COUNT(*) AS actual_rows, 200 AS expected_rows FROM public.locations
    UNION ALL
    SELECT 'reviews' AS table_name, COUNT(*) AS actual_rows, 100000 AS expected_rows FROM public.reviews
    UNION ALL
    SELECT 'user_collection' AS table_name, COUNT(*) AS actual_rows, 50000 AS expected_rows FROM public.user_collection
    UNION ALL
    SELECT 'user_wishlist' AS table_name, COUNT(*) AS actual_rows, 20000 AS expected_rows FROM public.user_wishlist
    UNION ALL
    SELECT 'user_follow' AS table_name, COUNT(*) AS actual_rows, 20000 AS expected_rows FROM public.user_follow
    UNION ALL
    SELECT 'play_sessions' AS table_name, COUNT(*) AS actual_rows, 10000 AS expected_rows FROM public.play_sessions
    UNION ALL
    SELECT 'session_players' AS table_name, COUNT(*) AS actual_rows, 36064 AS expected_rows FROM public.session_players
)
SELECT table_name, actual_rows, expected_rows,
       CASE WHEN actual_rows = expected_rows THEN 'PASS' ELSE 'FAIL' END AS status
FROM counts
UNION ALL
SELECT 'TOTAL', SUM(actual_rows), SUM(expected_rows),
       CASE WHEN BOOL_AND(actual_rows = expected_rows) THEN 'PASS' ELSE 'FAIL' END
FROM counts;

-- Check the cached ratings against the imported reviews.
SELECT COUNT(*) AS rating_mismatches
FROM public.games g
LEFT JOIN (
    SELECT game_id, COUNT(*) AS votes, ROUND(AVG(rating), 3) AS mean_rating
    FROM public.reviews
    GROUP BY game_id
) r ON g.game_id = r.game_id
WHERE g.total_votes <> COALESCE(r.votes, 0)
   OR g.avg_rating IS DISTINCT FROM r.mean_rating;
