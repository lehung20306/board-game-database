import streamlit as st

import queries as q
from ui import flash, select_game, show_table, user_options


def render(user):
    uid = user["user_id"]
    st.title("Community")
    following = q.following(uid)
    followers = q.followers(uid)
    a, b = st.columns(2)
    a.metric("Following", len(following))
    b.metric("Followers", len(followers))
    discover, network = st.tabs(["Discover users", "My network"])
    with discover:
        others = {r["user_id"]: r for r in user_options() if r["user_id"] != uid}
        if others:
            target = st.selectbox("Find a user by username", list(others), key=f"community_target_{uid}",
                                  format_func=lambda i: f"{others[i]['username']} · {others[i]['country']}")
            if target is not None:
                person = others[target]
                st.subheader(person["username"])
                st.write("Country:", person["country"])
                counts = q.user_counts(target)
                a, b, c = st.columns(3)
                a.metric("Owned games", counts["collection"])
                b.metric("Reviews", counts["reviews"])
                c.metric("Sessions joined", counts["sessions"])
                if target in {r["user_id"] for r in following}:
                    if st.button("Unfollow", key=f"unfollow_{uid}_{target}"):
                        q.unfollow_user(uid, target)
                        flash("Unfollowed user.")
                elif st.button("Follow", type="primary", key=f"follow_{uid}_{target}"):
                    q.follow_user(uid, target)
                    flash("Followed user.")
                st.subheader("Recent reviews")
                rows = q.user_latest_reviews(target)
                show_table(rows, {"game_name": "Game", "rating": "Rating", "review_date": "Date", "comment": "Comment"})
                select_game(rows, f"community_reviews_{uid}_{target}")
        else:
            st.info("No other users to discover.")
    with network:
        st.subheader("Following")
        show_table(following, {"username": "Username", "country": "Country"})
        if following:
            mapping = {r["user_id"]: r["username"] for r in following}
            selection = st.selectbox("Select followed user", list(mapping),
                                     key=f"network_{uid}", format_func=lambda i: mapping[i])
            if st.button("Unfollow selected user"):
                q.unfollow_user(uid, selection)
                flash("Unfollowed user.")
        st.subheader("Followers")
        show_table(followers, {"username": "Username", "country": "Country"})
