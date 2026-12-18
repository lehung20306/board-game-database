\set ON_ERROR_STOP on
BEGIN;

-- Import CSV files.
\copy public.publishers (publisher_id, name) FROM 'data/publishers.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.designers (designer_id, name) FROM 'data/designers.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.artists (artist_id, name) FROM 'data/artists.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.people (person_id, person_name) FROM 'data/people.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.awards (award_id, award_name, award_year) FROM 'data/awards.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.games (game_id, publisher_id, name, year_published, min_players, max_players, play_time, min_age, complexity_weight, image_url, external_avg_rating, external_total_votes, avg_rating, total_votes) FROM 'data/games.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.mechanics (mechanic_id, mechanic_name) FROM 'data/mechanics.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.themes (theme_id, theme_name) FROM 'data/themes.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.categories (category_id, category_name) FROM 'data/categories.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.game_mechanic (game_id, mechanic_id) FROM 'data/game_mechanic.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.game_theme (game_id, theme_id) FROM 'data/game_theme.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.game_category (game_id, category_id) FROM 'data/game_category.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.game_expansion (expansion_id, base_game_id) FROM 'data/game_expansion.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.editions (edition_id, game_id, version_name, language, release_year) FROM 'data/editions.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.game_designer (game_id, designer_id) FROM 'data/game_designer.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.game_artist (game_id, artist_id) FROM 'data/game_artist.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.game_award (game_id, award_id, status, source_url) FROM 'data/game_award.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.designer_person (designer_id, person_id) FROM 'data/designer_person.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.artist_person (artist_id, person_id) FROM 'data/artist_person.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.users (user_id, username, country, created_at) FROM 'data/users.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.locations (location_id, name, district, city, country) FROM 'data/locations.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.reviews (game_id, user_id, rating, review_date, comment) FROM 'data/reviews.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.user_collection (user_id, game_id, purchase_date) FROM 'data/user_collection.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.user_wishlist (user_id, game_id, priority) FROM 'data/user_wishlist.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.user_follow (follower_id, following_id) FROM 'data/user_follow.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.play_sessions (play_id, game_id, location_id, play_date, duration_minutes) FROM 'data/play_sessions.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy public.session_players (play_id, user_id) FROM 'data/session_players.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- The CSV files supply explicit IDs. Restart identity generators above imported IDs.
ALTER TABLE public.publishers ALTER COLUMN publisher_id RESTART WITH 1820;
ALTER TABLE public.designers ALTER COLUMN designer_id RESTART WITH 5078;
ALTER TABLE public.artists ALTER COLUMN artist_id RESTART WITH 7213;
ALTER TABLE public.people ALTER COLUMN person_id RESTART WITH 11379;
ALTER TABLE public.awards ALTER COLUMN award_id RESTART WITH 41;
ALTER TABLE public.games ALTER COLUMN game_id RESTART WITH 900000121;
ALTER TABLE public.mechanics ALTER COLUMN mechanic_id RESTART WITH 183;
ALTER TABLE public.themes ALTER COLUMN theme_id RESTART WITH 788;
ALTER TABLE public.categories ALTER COLUMN category_id RESTART WITH 104;
ALTER TABLE public.editions ALTER COLUMN edition_id RESTART WITH 973;
ALTER TABLE public.users ALTER COLUMN user_id RESTART WITH 5001;
ALTER TABLE public.locations ALTER COLUMN location_id RESTART WITH 201;
ALTER TABLE public.play_sessions ALTER COLUMN play_id RESTART WITH 10001;

COMMIT;

-- Refresh planner statistics after the bulk load.
ANALYZE;
