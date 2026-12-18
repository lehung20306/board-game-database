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

