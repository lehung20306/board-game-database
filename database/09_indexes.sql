-- I01. Find positive reviews by user (Q15 / F03).
CREATE INDEX IF NOT EXISTS idx_reviews_user_rating
ON reviews (user_id, rating);

-- I02. Fetch the latest reviews of a game (A08).
CREATE INDEX IF NOT EXISTS idx_reviews_game_date_user
ON reviews (game_id, review_date DESC, user_id);

-- I03. Find games by category (A03 / F03).
CREATE INDEX IF NOT EXISTS idx_game_category_category_game
ON game_category (category_id, game_id);

-- I04. Fetch a user's play history (Q17).
CREATE INDEX IF NOT EXISTS idx_session_players_user_play
ON session_players (user_id, play_id);

-- I05. Find play sessions for a game and location (F04).
CREATE INDEX IF NOT EXISTS idx_play_sessions_game_location
ON play_sessions (game_id, location_id);
