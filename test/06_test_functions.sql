-- T01. Criteria: four players, <= 90 minutes, complexity <= 3.
SELECT * FROM recommend_games_by_criteria(4, 90, 3);

-- T02. Optional filters (age >= game minimum, Strategy category).
SELECT * FROM recommend_games_by_criteria(
    p_players => 4,
    p_player_age => 12,
    p_category_id => (SELECT c.category_id FROM categories c
                      WHERE c.category_name = 'Strategy' AND c.category_type = 'broad')
);

-- T03. Social recommendations for selected user.
SELECT * FROM recommend_social_games(1);

-- T04. Personalized recommendations for a user with positive broad-category reviews.
-- Find an appropriate user from the loaded data rather than assuming ID 1.
SELECT * FROM recommend_personal_games((
    SELECT MIN(r.user_id) FROM reviews r
    JOIN game_category gc ON gc.game_id = r.game_id
    JOIN categories c ON c.category_id = gc.category_id
    WHERE r.rating >= 8 AND c.category_type = 'broad'
));

-- T05. Cold-start fallback: find a user with no reviews.
SELECT * FROM recommend_personal_games((
    SELECT MIN(u.user_id) FROM users u
    WHERE NOT EXISTS (SELECT 1 FROM reviews r WHERE r.user_id = u.user_id)
));

-- T06. Location recommendations for selected game, all districts.
SELECT * FROM recommend_locations(13, 'Vietnam', 'Hanoi');

-- T07. Location recommendations for one district, dynamically selected.
SELECT * FROM recommend_locations(13, 'Vietnam', 'Hanoi', (
    SELECT MIN(l.district) FROM locations l
    WHERE l.country = 'Vietnam' AND l.city = 'Hanoi'
));

-- T08. Verify business rules rather than only inspecting result rows.
-- The baseline dataset is expected to yield PASS in every row.
WITH active_user AS (
    SELECT MIN(r.user_id) AS user_id FROM reviews r
    JOIN game_category gc ON gc.game_id = r.game_id
    JOIN categories c ON c.category_id = gc.category_id
    WHERE r.rating >= 8 AND c.category_type = 'broad'
), inactive_user AS (
    SELECT MIN(u.user_id) AS user_id FROM users u
    WHERE NOT EXISTS (SELECT 1 FROM reviews r WHERE r.user_id = u.user_id)
), criteria AS (
    SELECT * FROM recommend_games_by_criteria(4, 90, 3)
), social AS (
    SELECT * FROM recommend_social_games(1)
), personal AS (
    SELECT f.* FROM active_user u
    CROSS JOIN LATERAL recommend_personal_games(u.user_id) f
), fallback AS (
    SELECT f.* FROM inactive_user u
    CROSS JOIN LATERAL recommend_personal_games(u.user_id) f
), places AS (
    SELECT * FROM recommend_locations(13, 'Vietnam', 'Hanoi')
), checks AS (
    SELECT 'F01 criteria and expansion exclusion' AS test_name,
           (SELECT COUNT(*) BETWEEN 1 AND 20 FROM criteria)
           AND NOT EXISTS (
               SELECT 1 FROM criteria f
               WHERE NOT (4 BETWEEN f.min_players AND f.max_players)
                  OR f.play_time IS NULL OR f.play_time > 90
                  OR f.complexity_weight IS NULL OR f.complexity_weight > 3
                  OR EXISTS (SELECT 1 FROM game_expansion ge WHERE ge.expansion_id = f.game_id)
           ) AS passed
    UNION ALL
    SELECT 'F02 followed-user review and ownership',
           (SELECT COUNT(*) <= 20 FROM social)
           AND NOT EXISTS (
               SELECT 1 FROM social f
               WHERE EXISTS (SELECT 1 FROM user_collection uc WHERE uc.user_id = 1 AND uc.game_id = f.game_id)
                  OR NOT EXISTS (
                      SELECT 1 FROM user_follow uf JOIN reviews r ON r.user_id = uf.following_id
                      WHERE uf.follower_id = 1 AND r.game_id = f.game_id AND r.rating >= 8
                  )
           )
    UNION ALL
    SELECT 'F03 personalized source and exclusion rules',
           (SELECT COUNT(*) BETWEEN 1 AND 20 FROM personal)
           AND NOT EXISTS (
               SELECT 1 FROM personal f CROSS JOIN active_user u
               WHERE f.recommendation_source <> 'personalized' OR f.preference_score <= 0
                  OR EXISTS (SELECT 1 FROM user_collection uc WHERE uc.user_id = u.user_id AND uc.game_id = f.game_id)
                  OR EXISTS (SELECT 1 FROM reviews r WHERE r.user_id = u.user_id AND r.game_id = f.game_id)
           )
    UNION ALL
    SELECT 'F03 cold-start fallback',
           (SELECT COUNT(*) BETWEEN 1 AND 20 FROM fallback)
           AND NOT EXISTS (
               SELECT 1 FROM fallback f CROSS JOIN inactive_user u
               WHERE f.recommendation_source <> 'fallback' OR f.preference_score <> 0
                  OR f.external_avg_rating IS NULL OR f.external_avg_rating < 7.5
                  OR EXISTS (SELECT 1 FROM user_collection uc WHERE uc.user_id = u.user_id AND uc.game_id = f.game_id)
           )
    UNION ALL
    SELECT 'F04 location history counts',
           (SELECT COUNT(*) BETWEEN 1 AND 10 FROM places)
           AND NOT EXISTS (
               SELECT 1 FROM places f
               WHERE f.city <> 'Hanoi' OR f.country <> 'Vietnam'
                  OR f.matching_game_sessions <> (
                      SELECT COUNT(*) FROM play_sessions ps
                      WHERE ps.game_id = 13 AND ps.location_id = f.location_id
                  )
           )
    UNION ALL
    SELECT 'F01 zero result limit',
           NOT EXISTS (SELECT 1 FROM recommend_games_by_criteria(4, p_limit => 0))
)
SELECT test_name, CASE WHEN passed THEN 'PASS' ELSE 'FAIL' END AS result
FROM checks;

-- Optional negative test: run separately; expected error "Unknown user ID".
-- SELECT * FROM recommend_personal_games(-1);
