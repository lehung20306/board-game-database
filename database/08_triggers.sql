BEGIN;

-- TR01. Refresh community ratings when reviews change.
CREATE OR REPLACE FUNCTION refresh_game_rating()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_old_game_id integer;
    v_new_game_id integer;
BEGIN
    IF TG_OP = 'INSERT' THEN
        v_new_game_id := NEW.game_id;
    ELSIF TG_OP = 'DELETE' THEN
        v_old_game_id := OLD.game_id;
    ELSE
        v_old_game_id := OLD.game_id;
        v_new_game_id := NEW.game_id;
    END IF;

    UPDATE games g
    SET (avg_rating, total_votes) = (
        SELECT ROUND(AVG(r.rating), 3), COUNT(*)
        FROM reviews r
        WHERE r.game_id = g.game_id
    )
    WHERE g.game_id IN (v_old_game_id, v_new_game_id);

    RETURN NULL;
END;
$$;

CREATE OR REPLACE TRIGGER trg_refresh_game_rating
AFTER INSERT OR UPDATE OF game_id, rating OR DELETE ON reviews
FOR EACH ROW
EXECUTE FUNCTION refresh_game_rating();

-- TR02. Remove a newly owned game from the wishlist.
CREATE OR REPLACE FUNCTION remove_owned_game_from_wishlist()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    DELETE FROM user_wishlist
    WHERE user_id = NEW.user_id
      AND game_id = NEW.game_id;

    RETURN NULL;
END;
$$;

CREATE OR REPLACE TRIGGER trg_remove_owned_game_from_wishlist
AFTER INSERT OR UPDATE OF user_id, game_id ON user_collection
FOR EACH ROW
EXECUTE FUNCTION remove_owned_game_from_wishlist();

-- TR03. Prevent wishlisting a game that is already owned.
CREATE OR REPLACE FUNCTION prevent_owned_game_in_wishlist()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM user_collection uc
        WHERE uc.user_id = NEW.user_id
          AND uc.game_id = NEW.game_id
    ) THEN
        RETURN NULL;
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_prevent_owned_game_in_wishlist
BEFORE INSERT OR UPDATE ON user_wishlist
FOR EACH ROW
EXECUTE FUNCTION prevent_owned_game_in_wishlist();

-- TR04. Prevent circular expansion relationships.
CREATE OR REPLACE FUNCTION prevent_expansion_cycle()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_old_expansion_id integer;
BEGIN
    -- Exclude the relationship being replaced on UPDATE.
    IF TG_OP = 'UPDATE' THEN
        v_old_expansion_id := OLD.expansion_id;
    END IF;

    IF EXISTS (
        WITH RECURSIVE ancestors(game_id) AS (
            SELECT NEW.base_game_id
            UNION
            SELECT ge.base_game_id
            FROM game_expansion ge
            JOIN ancestors a ON ge.expansion_id = a.game_id
            WHERE v_old_expansion_id IS NULL
               OR ge.expansion_id != v_old_expansion_id
        )
        SELECT 1
        FROM ancestors
        WHERE game_id = NEW.expansion_id
    ) THEN
        RETURN NULL;
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_prevent_expansion_cycle
BEFORE INSERT OR UPDATE ON game_expansion
FOR EACH ROW
EXECUTE FUNCTION prevent_expansion_cycle();

COMMIT;
