BEGIN;

-- TR01. Nyet! (1107) starts with no community reviews.
SELECT game_id, name, avg_rating, total_votes
FROM games
WHERE game_id = 1107;

-- Insert two reviews: expect average 9.000 and two votes.
INSERT INTO reviews (game_id, user_id, rating, comment)
VALUES (1107, 1, 8, 'Good game.'), (1107, 2, 10, 'Excellent game.');

SELECT game_id, avg_rating, total_votes
FROM games
WHERE game_id = 1107;

-- Edit one review: expect average 8.000 and two votes.
UPDATE reviews
SET rating = 6, comment = 'Updated review.'
WHERE game_id = 1107 AND user_id = 1;

SELECT game_id, avg_rating, total_votes
FROM games
WHERE game_id = 1107;

-- Delete both reviews: expect NULL and zero votes.
DELETE FROM reviews
WHERE game_id = 1107 AND user_id IN (1, 2);

SELECT game_id, avg_rating, total_votes
FROM games
WHERE game_id = 1107;

-- TR02. Wishlist Catan (13), then add it to the collection.
INSERT INTO user_wishlist (user_id, game_id, priority)
VALUES (1, 13, 3);

SELECT *
FROM user_wishlist
WHERE user_id = 1 AND game_id = 13;

INSERT INTO user_collection (user_id, game_id)
VALUES (1, 13);

-- Expect is_owned = true and is_wishlisted = false.
SELECT EXISTS (
    SELECT 1 FROM user_collection WHERE user_id = 1 AND game_id = 13
) AS is_owned,
EXISTS (
    SELECT 1 FROM user_wishlist WHERE user_id = 1 AND game_id = 13
) AS is_wishlisted;

-- TR03. Try wishlisting the owned game: expect zero inserted rows.
INSERT INTO user_wishlist (user_id, game_id, priority)
VALUES (1, 13, 3)
RETURNING *;

SELECT *
FROM user_wishlist
WHERE user_id = 1 AND game_id = 13;

-- TR04. Catan: Seafarers (325) is already an expansion of Catan (13).
SELECT expansion_id, base_game_id
FROM game_expansion
WHERE expansion_id = 325;

-- Reverse the relationship: expect zero inserted rows.
INSERT INTO game_expansion (expansion_id, base_game_id)
VALUES (13, 325)
RETURNING *;

SELECT expansion_id, base_game_id
FROM game_expansion
WHERE expansion_id IN (13, 325)
ORDER BY expansion_id;

-- Discard all demo changes.
ROLLBACK;
