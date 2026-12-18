-- P01. Create a play session and record its participants.
CREATE OR REPLACE PROCEDURE create_play_session(
    p_game_id integer,
    p_location_id integer,
    p_play_date date,
    p_duration_minutes integer,
    p_user_ids integer[],
    OUT p_play_id integer DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_player_count integer;
BEGIN
    p_play_id := NULL;
    v_player_count := COALESCE(cardinality(p_user_ids), 0);

    -- Check the game and its allowed player count.
    IF NOT EXISTS (
        SELECT 1
        FROM games g
        WHERE g.game_id = p_game_id
          AND v_player_count BETWEEN g.min_players AND g.max_players
    ) THEN
        RETURN;
    END IF;

    -- Check the location, date and duration.
    IF NOT EXISTS (
        SELECT 1 FROM locations l
        WHERE l.location_id = p_location_id
    ) OR p_play_date IS NULL
      OR p_duration_minutes IS NULL
      OR p_duration_minutes <= 0 THEN
        RETURN;
    END IF;

    -- All participants must exist and be distinct.
    IF (
        SELECT COUNT(DISTINCT u.user_id)
        FROM unnest(p_user_ids) AS participant(user_id)
        JOIN users u ON u.user_id = participant.user_id
    ) != v_player_count THEN
        RETURN;
    END IF;

    -- Insert the session and obtain its generated ID.
    INSERT INTO play_sessions (game_id, location_id, play_date, duration_minutes)
    VALUES (p_game_id, p_location_id, p_play_date, p_duration_minutes)
    RETURNING play_id INTO p_play_id;

    -- Insert all participants using the same session ID.
    INSERT INTO session_players (play_id, user_id)
    SELECT p_play_id, participant.user_id
    FROM unnest(p_user_ids) AS participant(user_id);
END;
$$;
