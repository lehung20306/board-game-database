import streamlit as st

import queries as q
from ui import show_table, select_game


def render(user):
    st.title("Board Game Hub")
    st.write(f"Welcome, **{user['username']}**.")
    st.caption("Explore the catalog, discover new games, manage your library and record sessions.")
    counts = q.dashboard_counts()
    cols = st.columns(4)
    for col, key, label in zip(cols, ["games", "users", "reviews", "play_sessions"],
                               ["Games", "Users", "Reviews", "Play sessions"]):
        col.metric(label, f"{counts[key]:,}")
    st.subheader("Your activity")
    mine = q.user_counts(user["user_id"])
    cols = st.columns(4)
    for col, key, label in zip(cols, ["collection", "wishlist", "reviews", "sessions"],
                               ["Owned games", "Wishlist", "My reviews", "Sessions joined"]):
        col.metric(label, mine[key])

    st.subheader("Top community-rated games")
    st.caption("Based on local community reviews, with at least 30 reviews per game.")
    rows = q.top_games()
    show_table(rows, {"game_name": "Game", "community_rating": "Community rating / 10",
                      "review_count": "Reviews"})
    select_game(rows, "home_top")
