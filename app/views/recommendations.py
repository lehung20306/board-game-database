import streamlit as st

import queries as q
from ui import category_select, select_game, show_table


def render(user):
    st.title("Recommendations")
    st.caption("Discover games using the recommendation functions in PostgreSQL.")
    criteria, personal, social = st.tabs(["By criteria", "Personalized", "From followed users"])
    with criteria:
        st.subheader("Find games for your group")
        with st.form("criteria_form"):
            a, b, c = st.columns(3)
            with a:
                players = st.number_input("Number of players", 1, 100, 4)
                category = category_select("reco_category")
            with b:
                minutes = st.number_input("Maximum minutes (0 = any)", 0, 99999, 90)
                complexity = st.number_input("Maximum complexity (0 = any)", 0.0, 5.0, 3.0, step=0.5)
            with c:
                age = st.number_input("Youngest player's age (-1 = any)", -1, 100, -1)
                limit = st.number_input("Results", 1, 100, 20)
            if st.form_submit_button("Find recommendations", type="primary"):
                st.session_state["criteria_values"] = (
                    players, minutes or None, complexity or None,
                    None if age == -1 else age, category, limit)
        st.caption("Known expansions are excluded.")
        values = st.session_state.get("criteria_values")
        if values:
            rows = q.criteria_games(*values)
            show_table(rows, {"game_name": "Game", "min_players": "Min players",
                              "max_players": "Max players", "play_time": "Minutes",
                              "min_age": "Min age", "complexity_weight": "Complexity",
                              "external_avg_rating": "External rating",
                              "avg_rating": "Community rating", "total_votes": "Community votes"})
            select_game(rows, "criteria_results")
        else:
            st.info("Choose your criteria and select Find recommendations.")

    with personal:
        st.subheader(f"For {user['username']}")
        st.caption("Categories of games you rated 8 or higher determine your preference score. Owned and already-reviewed games are excluded.")
        limit = st.selectbox("Number of results", [10, 20, 50], index=1, key="personal_limit")
        rows = q.personal_games(user["user_id"], limit)
        if rows and rows[0]["recommendation_source"] == "fallback":
            st.info("No personalized candidates. Showing eligible games with external ratings of at least 7.5.")
        show_table(rows, {"game_name": "Game", "preference_score": "Preference score",
                          "external_avg_rating": "External rating",
                          "recommendation_source": "Source"})
        select_game(rows, "personal_results")

    with social:
        st.subheader("Recommendations from your network")
        st.caption("Unowned games rated 8 or higher by at least one user you follow.")
        limit = st.selectbox("Number of results", [10, 20, 50], index=1, key="social_limit")
        rows = q.social_games(user["user_id"], limit)
        show_table(rows, {"game_name": "Game", "external_avg_rating": "External rating"},
                   "No social recommendations yet. Follow other users in Community.")
        select_game(rows, "social_results")
