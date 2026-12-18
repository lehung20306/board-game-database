BEGIN;

-- T01. Valid Catan session with four distinct participants.
CALL create_play_session(13, 1, CURRENT_DATE, 120, ARRAY[1, 2, 3, 4], NULL);

-- View the latest session and its participants in the local demo.
SELECT ps.play_id, ps.game_id, ps.location_id, ps.play_date,
       ps.duration_minutes, sp.user_id
FROM play_sessions ps
JOIN session_players sp ON sp.play_id = ps.play_id
WHERE ps.play_id = (SELECT MAX(play_id) FROM play_sessions)
ORDER BY sp.user_id;

-- T02. Too few players: expect NULL.
CALL create_play_session(13, 1, CURRENT_DATE, 120, ARRAY[1, 2], NULL);

-- T03. Duplicate participant: expect NULL.
CALL create_play_session(13, 1, CURRENT_DATE, 120, ARRAY[1, 1, 2, 3], NULL);

-- T04. Unknown participant: expect NULL.
CALL create_play_session(13, 1, CURRENT_DATE, 120, ARRAY[1, 2, 3, -1], NULL);

-- Discard demo rows.
ROLLBACK;
