BEGIN;

-- F01: Condition-based recommendation (Q02 / A03).
-- NULL means an optional filter is not applied. Category is selected by ID.
-- Known expansions are excluded; incomplete expansion data is still a limitation.
CREATE OR REPLACE FUNCTION recommend_games_by_criteria(
    p_players integer,
    p_max_time integer DEFAULT NULL,
    p_max_complexity numeric DEFAULT NULL,
    p_player_age integer DEFAULT NULL,
    p_category_id integer DEFAULT NULL,
    p_limit integer DEFAULT 20
)
RETURNS TABLE (
    game_id integer, game_name text, image_url text,
    min_players integer, max_players integer, play_time integer,
    min_age integer, complexity_weight numeric,
    external_avg_rating numeric, avg_rating numeric, total_votes integer
)
LANGUAGE sql STABLE
AS $$
    SELECT g.game_id, g.name, g.image_url, g.min_players, g.max_players,
           g.play_time, g.min_age, g.complexity_weight,
           g.external_avg_rating, g.avg_rating, g.total_votes
    FROM games g
    WHERE p_players BETWEEN g.min_players AND g.max_players
      AND (p_max_time IS NULL OR g.play_time <= p_max_time)
      AND (p_max_complexity IS NULL OR g.complexity_weight <= p_max_complexity)
      AND (p_player_age IS NULL OR g.min_age <= p_player_age)
      AND (p_category_id IS NULL OR EXISTS (
          SELECT 1 FROM game_category gc
          WHERE gc.game_id = g.game_id AND gc.category_id = p_category_id
      ))
      AND NOT EXISTS (
          SELECT 1 FROM game_expansion ge WHERE ge.expansion_id = g.game_id
      )
    ORDER BY g.external_avg_rating DESC NULLS LAST, g.total_votes DESC, g.game_id
    LIMIT GREATEST(0, LEAST(COALESCE(p_limit, 20), 100));
$$;

-- F02: Social recommendation (Q14).
-- Find unowned games rated >= 8 by at least one followed user.
CREATE OR REPLACE FUNCTION recommend_social_games(
    p_user_id integer,
    p_limit integer DEFAULT 20
)
RETURNS TABLE (
    game_id integer, game_name text, external_avg_rating numeric
)
LANGUAGE sql STABLE
AS $$
    SELECT g.game_id, g.name, g.external_avg_rating
    FROM games g
    WHERE EXISTS (
        SELECT 1 FROM user_follow uf
        JOIN reviews r ON r.user_id = uf.following_id
        WHERE uf.follower_id = p_user_id
          AND r.game_id = g.game_id AND r.rating >= 8
    )
    AND NOT EXISTS (
        SELECT 1 FROM user_collection uc
        WHERE uc.user_id = p_user_id AND uc.game_id = g.game_id
    )
    ORDER BY g.external_avg_rating DESC NULLS LAST, g.game_id
    LIMIT GREATEST(0, LEAST(COALESCE(p_limit, 20), 100));
$$;

-- F03: Personalized recommendation (Q15) with a Q12-style fallback.
-- Each highly rated game adds one point to each of its broad categories.
-- Candidate score = sum of weights for matching categories.
-- Exclude owned AND already-reviewed games in both branches.
-- If no personalized candidates exist, use external ratings >= 7.5.
-- Fallback is not used merely to fill a partially populated result.
CREATE OR REPLACE FUNCTION recommend_personal_games(
    p_user_id integer,
    p_limit integer DEFAULT 20
)
RETURNS TABLE (
    game_id integer, game_name text, preference_score numeric,
    external_avg_rating numeric, recommendation_source text
)
LANGUAGE plpgsql STABLE
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM users u WHERE u.user_id = p_user_id) THEN
        RAISE EXCEPTION 'Unknown user ID: %', p_user_id;
    END IF;

    RETURN QUERY
    WITH preferences AS (
        SELECT gc.category_id, COUNT(*) AS preference_weight
        FROM reviews r
        JOIN game_category gc ON gc.game_id = r.game_id
        JOIN categories c ON c.category_id = gc.category_id
        WHERE r.user_id = p_user_id AND r.rating >= 8
          AND c.category_type = 'broad'
        GROUP BY gc.category_id
    )
    SELECT g.game_id, g.name, SUM(p.preference_weight),
           g.external_avg_rating, 'personalized'::text
    FROM preferences p
    JOIN game_category gc ON gc.category_id = p.category_id
    JOIN games g ON g.game_id = gc.game_id
    WHERE NOT EXISTS (
        SELECT 1 FROM user_collection uc
        WHERE uc.user_id = p_user_id AND uc.game_id = g.game_id
    )
    AND NOT EXISTS (
        SELECT 1 FROM reviews r
        WHERE r.user_id = p_user_id AND r.game_id = g.game_id
    )
    GROUP BY g.game_id, g.name, g.external_avg_rating
    ORDER BY SUM(p.preference_weight) DESC,
             g.external_avg_rating DESC NULLS LAST, g.game_id
    LIMIT GREATEST(0, LEAST(COALESCE(p_limit, 20), 100));

    -- FOUND is false when the preceding RETURN QUERY produced no rows.
    IF NOT FOUND THEN
        RETURN QUERY
        SELECT g.game_id, g.name, 0::numeric,
               g.external_avg_rating, 'fallback'::text
        FROM games g
        WHERE g.external_avg_rating >= 7.5
          AND NOT EXISTS (
              SELECT 1 FROM user_collection uc
              WHERE uc.user_id = p_user_id AND uc.game_id = g.game_id
          )
          AND NOT EXISTS (
              SELECT 1 FROM reviews r
              WHERE r.user_id = p_user_id AND r.game_id = g.game_id
          )
        ORDER BY g.external_avg_rating DESC, g.game_id
        LIMIT GREATEST(0, LEAST(COALESCE(p_limit, 20), 100));
    END IF;
END;
$$;

-- F04: Location recommendation (Q16).
-- Game ID is selected after searching; country and city come from A11.
-- NULL district includes all districts. Zero-session locations remain visible.
-- Historical session counts do not establish current availability.
CREATE OR REPLACE FUNCTION recommend_locations(
    p_game_id integer,
    p_country text,
    p_city text,
    p_district text DEFAULT NULL,
    p_limit integer DEFAULT 10
)
RETURNS TABLE (
    location_id integer, location_name text, district text,
    city text, country text, matching_game_sessions bigint
)
LANGUAGE sql STABLE
AS $$
    SELECT l.location_id, l.name, l.district, l.city, l.country,
           COUNT(ps.play_id)
    FROM locations l
    LEFT JOIN play_sessions ps
        ON ps.location_id = l.location_id AND ps.game_id = p_game_id
    WHERE l.country = p_country AND l.city = p_city
      AND (p_district IS NULL OR l.district = p_district)
      AND EXISTS (SELECT 1 FROM games g WHERE g.game_id = p_game_id)
    GROUP BY l.location_id, l.name, l.district, l.city, l.country
    ORDER BY COUNT(ps.play_id) DESC, l.location_id
    LIMIT GREATEST(0, LEAST(COALESCE(p_limit, 10), 100));
$$;

COMMIT;
