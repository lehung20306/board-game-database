-- T01. Four players, at most 90 minutes, complexity at most 3.
SELECT * FROM recommend_games_by_criteria(4, 90, 3);

-- T02. Optional age and category filters (Strategy = 4).
SELECT * FROM recommend_games_by_criteria(4, NULL, NULL, 12, 4);

-- T03. Social recommendation.
SELECT * FROM recommend_social_games(1);

-- T04. Personalized recommendation for user 1.
SELECT * FROM recommend_personal_games(1);

-- T05. Fallback for a user without reviews.
SELECT * FROM recommend_personal_games(15);

-- T06. Locations in Hanoi, including all districts.
SELECT * FROM recommend_locations(13, 'Vietnam', 'Hanoi');

-- T07. Locations in one district.
SELECT * FROM recommend_locations(13, 'Vietnam', 'Hanoi', 'Hai Ba Trung');

-- T08. Correctness checks. Each violation count should be zero.
-- Use T01-T07 to confirm that the normal calls also return rows.

-- Criteria and known expansion exclusion.
SELECT COUNT(*) AS invalid_criteria
FROM recommend_games_by_criteria(4, 90, 3) f
WHERE NOT (4 BETWEEN f.min_players AND f.max_players)
   OR f.play_time IS NULL OR f.play_time > 90
   OR f.complexity_weight IS NULL OR f.complexity_weight > 3
   OR EXISTS (SELECT 1 FROM game_expansion ge WHERE ge.expansion_id = f.game_id);

-- Social: each result must have a positive review from a followed user
-- and must not be owned by the selected user.
SELECT COUNT(*) AS invalid_social_games
FROM recommend_social_games(1) f
WHERE NOT EXISTS (
    SELECT 1 FROM user_follow uf
    JOIN reviews r ON r.user_id = uf.following_id
    WHERE uf.follower_id = 1 AND r.game_id = f.game_id AND r.rating >= 8
)
OR EXISTS (
    SELECT 1 FROM user_collection uc WHERE uc.user_id = 1 AND uc.game_id = f.game_id
);

-- Personalized: positive preference score, not owned or already reviewed.
SELECT COUNT(*) AS invalid_personal_games
FROM recommend_personal_games(1) f
WHERE f.recommendation_source <> 'personalized' OR f.preference_score <= 0
   OR EXISTS (SELECT 1 FROM user_collection uc WHERE uc.user_id = 1 AND uc.game_id = f.game_id)
   OR EXISTS (SELECT 1 FROM reviews r WHERE r.user_id = 1 AND r.game_id = f.game_id);

-- Fallback: sufficiently high external rating and not owned or reviewed.
SELECT COUNT(*) AS invalid_fallback_games
FROM recommend_personal_games(15) f
WHERE f.recommendation_source <> 'fallback' OR f.preference_score <> 0
   OR f.external_avg_rating IS NULL OR f.external_avg_rating < 7.5
   OR EXISTS (SELECT 1 FROM user_collection uc WHERE uc.user_id = 15 AND uc.game_id = f.game_id)
   OR EXISTS (SELECT 1 FROM reviews r WHERE r.user_id = 15 AND r.game_id = f.game_id);

-- Locations and matching game history.
SELECT COUNT(*) AS invalid_locations
FROM recommend_locations(13, 'Vietnam', 'Hanoi') f
WHERE f.city <> 'Hanoi' OR f.country <> 'Vietnam'
   OR f.matching_game_sessions <> (
       SELECT COUNT(*) FROM play_sessions ps
       WHERE ps.game_id = 13 AND ps.location_id = f.location_id
   );

-- An unknown user and a zero limit should both return zero rows.
SELECT COUNT(*) AS unknown_user_results FROM recommend_personal_games(-1);
SELECT COUNT(*) AS zero_limit_results FROM recommend_games_by_criteria(4, p_limit => 0);
