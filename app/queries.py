from db import execute, fetch_all, fetch_one


def users():
    return fetch_all("""
        SELECT user_id, username, country FROM users
        ORDER BY username, user_id
    """)


def create_user(username, country):
    return fetch_one("""
        INSERT INTO users (username, country)
        VALUES (%s, %s)
        ON CONFLICT (username) DO NOTHING
        RETURNING user_id, username
    """, (username, country))


def categories():
    return fetch_all("""
        SELECT category_id, category_name FROM categories
        ORDER BY category_name
    """)


def locations():
    return fetch_all("""
        SELECT location_id, name, district, city, country FROM locations
        ORDER BY country, city, district NULLS LAST, name, location_id
    """)


def dashboard_counts():
    return fetch_one("""
        SELECT (SELECT COUNT(*) FROM games) AS games,
               (SELECT COUNT(*) FROM users) AS users,
               (SELECT COUNT(*) FROM reviews) AS reviews,
               (SELECT COUNT(*) FROM play_sessions) AS play_sessions
    """)


def user_counts(user_id):
    return fetch_one("""
        SELECT (SELECT COUNT(*) FROM user_collection WHERE user_id = %s) AS collection,
               (SELECT COUNT(*) FROM user_wishlist WHERE user_id = %s) AS wishlist,
               (SELECT COUNT(*) FROM reviews WHERE user_id = %s) AS reviews,
               (SELECT COUNT(*) FROM session_players WHERE user_id = %s) AS sessions
    """, (user_id, user_id, user_id, user_id))


def top_games():
    return fetch_all("""
        SELECT g.game_id, g.name AS game_name, COUNT(*) AS review_count,
               ROUND(AVG(r.rating), 3) AS community_rating
        FROM games g
        JOIN reviews r ON r.game_id = g.game_id
        GROUP BY g.game_id
        HAVING COUNT(*) >= 30
        ORDER BY community_rating DESC, review_count DESC, g.game_id
        LIMIT 10
    """)


def _catalog_conditions(name="", category_id=None, players=None, max_time=None,
                        max_complexity=None, age=None, standalone=False):
    conditions = []
    params = []
    if name:
        conditions.append("g.name ILIKE %s")
        params.append(f"%{name}%")
    if category_id is not None:
        conditions.append("""
            EXISTS (SELECT 1 FROM game_category gc
                    WHERE gc.game_id = g.game_id AND gc.category_id = %s)
        """)
        params.append(category_id)
    if players is not None:
        conditions.append("%s BETWEEN g.min_players AND g.max_players")
        params.append(players)
    if max_time is not None:
        conditions.append("g.play_time <= %s")
        params.append(max_time)
    if max_complexity is not None:
        conditions.append("g.complexity_weight <= %s")
        params.append(max_complexity)
    if age is not None:
        conditions.append("g.min_age <= %s")
        params.append(age)
    if standalone:
        conditions.append("""
            NOT EXISTS (SELECT 1 FROM game_expansion ge
                        WHERE ge.expansion_id = g.game_id)
        """)
    return (" WHERE " + " AND ".join(conditions) if conditions else ""), params


def catalog_count(filters):
    where, params = _catalog_conditions(**filters)
    return fetch_one("SELECT COUNT(*) AS total FROM games g" + where, params)["total"]


def browse_games(filters, limit=8, offset=0):
    where, params = _catalog_conditions(**filters)
    # Only fixed SQL fragments are combined; all values remain bound parameters.
    order = "g.external_total_votes DESC NULLS LAST, g.name, g.game_id"
    if filters.get("name"):
        order = "(LOWER(g.name) = LOWER(%s)) DESC, " + order
        params.append(filters["name"])
    return fetch_all("""
        SELECT g.game_id, g.name, g.year_published, g.min_players,
               g.max_players, g.play_time, g.complexity_weight, g.image_url,
               g.external_avg_rating, g.avg_rating, p.name AS publisher
        FROM games g JOIN publishers p ON p.publisher_id = g.publisher_id
    """ + where + " ORDER BY " + order + " LIMIT %s OFFSET %s",
        params + [limit, offset])


def find_games(name="", limit=50):
    return fetch_all("""
        SELECT game_id, name, year_published, min_players, max_players, play_time
        FROM games
        WHERE name ILIKE %s
        ORDER BY (LOWER(name) = LOWER(%s)) DESC,
                 external_total_votes DESC NULLS LAST, game_id
        LIMIT %s
    """, (f"%{name}%", name, limit))


def game_detail(game_id):
    return fetch_one("""
        SELECT g.*, p.name AS publisher
        FROM games g JOIN publishers p ON p.publisher_id = g.publisher_id
        WHERE g.game_id = %s
    """, (game_id,))


def game_credits(game_id):
    return fetch_all("""
        SELECT 'Mechanic' AS item_type, m.mechanic_name AS item_name
        FROM game_mechanic gm JOIN mechanics m ON m.mechanic_id = gm.mechanic_id
        WHERE gm.game_id = %s
        UNION ALL
        SELECT 'Theme', t.theme_name FROM game_theme gt
        JOIN themes t ON t.theme_id = gt.theme_id WHERE gt.game_id = %s
        UNION ALL
        SELECT 'Category', c.category_name FROM game_category gc
        JOIN categories c ON c.category_id = gc.category_id WHERE gc.game_id = %s
        UNION ALL
        SELECT 'Designer', d.name FROM game_designer gd
        JOIN designers d ON d.designer_id = gd.designer_id WHERE gd.game_id = %s
        UNION ALL
        SELECT 'Artist', a.name FROM game_artist ga
        JOIN artists a ON a.artist_id = ga.artist_id WHERE ga.game_id = %s
        ORDER BY item_type, item_name
    """, (game_id,) * 5)


def game_editions(game_id):
    return fetch_all("""
        SELECT version_name, language, release_year
        FROM editions WHERE game_id = %s
        ORDER BY release_year NULLS LAST, edition_id
    """, (game_id,))


def game_awards(game_id):
    return fetch_all("""
        SELECT a.award_name, a.award_year, ga.status, ga.source_url
        FROM game_award ga JOIN awards a ON a.award_id = ga.award_id
        WHERE ga.game_id = %s ORDER BY a.award_year DESC, a.award_id
    """, (game_id,))


def game_expansions(game_id):
    return fetch_all("""
        SELECT g.game_id, g.name AS game_name, g.year_published
        FROM game_expansion ge JOIN games g ON g.game_id = ge.expansion_id
        WHERE ge.base_game_id = %s
        ORDER BY g.year_published NULLS LAST, g.game_id
    """, (game_id,))


def game_base(game_id):
    return fetch_one("""
        SELECT g.game_id, g.name AS game_name
        FROM game_expansion ge JOIN games g ON g.game_id = ge.base_game_id
        WHERE ge.expansion_id = %s
    """, (game_id,))


def recent_reviews(game_id, limit=30, offset=0):
    return fetch_all("""
        SELECT u.username, r.rating, r.comment, r.review_date
        FROM reviews r JOIN users u ON u.user_id = r.user_id
        WHERE r.game_id = %s
        ORDER BY r.review_date DESC, r.user_id LIMIT %s OFFSET %s
    """, (game_id, limit, offset))


def my_review(user_id, game_id):
    return fetch_one("""
        SELECT rating, comment, review_date FROM reviews
        WHERE user_id = %s AND game_id = %s
    """, (user_id, game_id))


def save_review(user_id, game_id, rating, comment):
    return execute("""
        INSERT INTO reviews (user_id, game_id, rating, comment)
        VALUES (%s, %s, %s, %s)
        ON CONFLICT (game_id, user_id) DO UPDATE
        SET rating = EXCLUDED.rating, comment = EXCLUDED.comment
    """, (user_id, game_id, rating, comment or None))


def delete_review(user_id, game_id):
    return execute("DELETE FROM reviews WHERE user_id = %s AND game_id = %s",
                   (user_id, game_id))


def library_status(user_id, game_id):
    return fetch_one("""
        SELECT EXISTS (SELECT 1 FROM user_collection
                       WHERE user_id = %s AND game_id = %s) AS is_owned,
               (SELECT priority FROM user_wishlist
                WHERE user_id = %s AND game_id = %s) AS priority
    """, (user_id, game_id, user_id, game_id))


def collection(user_id):
    return fetch_all("""
        SELECT g.game_id, g.name AS game_name, uc.purchase_date, g.avg_rating
        FROM user_collection uc JOIN games g ON g.game_id = uc.game_id
        WHERE uc.user_id = %s ORDER BY uc.purchase_date DESC, g.game_id
    """, (user_id,))


def wishlist(user_id):
    return fetch_all("""
        SELECT g.game_id, g.name AS game_name, uw.priority, g.external_avg_rating
        FROM user_wishlist uw JOIN games g ON g.game_id = uw.game_id
        WHERE uw.user_id = %s
        ORDER BY uw.priority DESC, g.external_avg_rating DESC NULLS LAST, g.game_id
    """, (user_id,))


def add_collection(user_id, game_id):
    # TR02 removes the corresponding wishlist entry, if any.
    return execute("""
        INSERT INTO user_collection (user_id, game_id) VALUES (%s, %s)
        ON CONFLICT (user_id, game_id) DO NOTHING
    """, (user_id, game_id))


def remove_collection(user_id, game_id):
    return execute("DELETE FROM user_collection WHERE user_id = %s AND game_id = %s",
                   (user_id, game_id))


def save_wishlist(user_id, game_id, priority):
    # TR03 returns NULL for an owned game, so RETURNING produces no row.
    return fetch_one("""
        INSERT INTO user_wishlist (user_id, game_id, priority)
        VALUES (%s, %s, %s)
        ON CONFLICT (user_id, game_id) DO UPDATE SET priority = EXCLUDED.priority
        RETURNING game_id, priority
    """, (user_id, game_id, priority))


def remove_wishlist(user_id, game_id):
    return execute("DELETE FROM user_wishlist WHERE user_id = %s AND game_id = %s",
                   (user_id, game_id))


def criteria_games(players, max_time, max_complexity, age, category_id, limit=20):
    return fetch_all("""
        SELECT * FROM recommend_games_by_criteria(
            %s::integer, %s::integer, %s::numeric, %s::integer,
            %s::integer, %s::integer)
    """, (players, max_time, max_complexity, age, category_id, limit))


def personal_games(user_id, limit=20):
    return fetch_all("SELECT * FROM recommend_personal_games(%s::integer, %s::integer)",
                     (user_id, limit))


def social_games(user_id, limit=20):
    return fetch_all("SELECT * FROM recommend_social_games(%s::integer, %s::integer)",
                     (user_id, limit))


def recommended_locations(game_id, country, city, district, limit=10):
    return fetch_all("""
        SELECT * FROM recommend_locations(
            %s::integer, %s::text, %s::text, %s::text, %s::integer)
    """, (game_id, country, city, district, limit))


def following(user_id):
    return fetch_all("""
        SELECT u.user_id, u.username, u.country
        FROM user_follow uf JOIN users u ON u.user_id = uf.following_id
        WHERE uf.follower_id = %s ORDER BY u.username, u.user_id
    """, (user_id,))


def followers(user_id):
    return fetch_all("""
        SELECT u.user_id, u.username, u.country
        FROM user_follow uf JOIN users u ON u.user_id = uf.follower_id
        WHERE uf.following_id = %s ORDER BY u.username, u.user_id
    """, (user_id,))


def follow_user(user_id, target_id):
    return execute("""
        INSERT INTO user_follow (follower_id, following_id) VALUES (%s, %s)
        ON CONFLICT (follower_id, following_id) DO NOTHING
    """, (user_id, target_id))


def unfollow_user(user_id, target_id):
    return execute("DELETE FROM user_follow WHERE follower_id = %s AND following_id = %s",
                   (user_id, target_id))


def user_latest_reviews(user_id):
    return fetch_all("""
        SELECT g.game_id, g.name AS game_name, r.rating, r.review_date, r.comment
        FROM reviews r JOIN games g ON g.game_id = r.game_id
        WHERE r.user_id = %s ORDER BY r.review_date DESC, g.game_id LIMIT 10
    """, (user_id,))


def create_play_session(game_id, location_id, play_date, duration, user_ids):
    return fetch_one("""
        CALL create_play_session(
            %s::integer, %s::integer, %s::date, %s::integer, %s::integer[], NULL
        )
    """, (game_id, location_id, play_date, duration, user_ids))


def play_history(user_id):
    return fetch_all("""
        SELECT ps.play_id, ps.play_date, g.name AS game_name,
               l.name AS location_name, l.city, ps.duration_minutes
        FROM session_players sp
        JOIN play_sessions ps ON ps.play_id = sp.play_id
        JOIN games g ON g.game_id = ps.game_id
        JOIN locations l ON l.location_id = ps.location_id
        WHERE sp.user_id = %s
        ORDER BY ps.play_date DESC, ps.play_id DESC
    """, (user_id,))


def participants(play_id):
    return fetch_all("""
        SELECT u.user_id, u.username, u.country
        FROM session_players sp JOIN users u ON u.user_id = sp.user_id
        WHERE sp.play_id = %s ORDER BY u.username, u.user_id
    """, (play_id,))
