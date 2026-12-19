import streamlit as st

import queries as q
from ui import flash, select_game, show_table


def render(user):
    uid = user["user_id"]
    st.title("My Library")
    st.caption(user["username"])
    owned = q.collection(uid)
    wished = q.wishlist(uid)
    a, b = st.columns(2)
    a.metric("Owned games", len(owned))
    b.metric("Wishlist games", len(wished))
    collection, wishlist = st.tabs(["Collection", "Wishlist"])
    with collection:
        st.subheader("Owned games")
        show_table(owned, {"game_name": "Game", "purchase_date": "Purchase date", "avg_rating": "Community rating"})
        chosen = select_game(owned, f"owned_{uid}")
        if chosen is not None and st.button("Remove selected game from collection", key=f"remove_owned_{uid}"):
            q.remove_collection(uid, chosen)
            flash("Removed from collection.")
    with wishlist:
        st.subheader("Games you want to own")
        show_table(wished, {"game_name": "Game", "priority": "Priority", "external_avg_rating": "External rating"})
        chosen = select_game(wished, f"wished_{uid}")
        if chosen is not None:
            row = next(r for r in wished if r["game_id"] == chosen)
            priority = st.slider("Priority (5 = highest)", 1, 5, row["priority"],
                                 key=f"priority_{uid}_{chosen}")
            a, b, c = st.columns(3)
            if a.button("Update priority", key=f"priority_save_{uid}"):
                if q.save_wishlist(uid, chosen, priority):
                    flash("Priority updated.")
                else:
                    st.warning("Wishlist entry rejected.")
            if b.button("Move to collection", key=f"move_owned_{uid}"):
                q.add_collection(uid, chosen)
                flash("Moved to collection.")
            if c.button("Remove from wishlist", key=f"remove_wish_{uid}"):
                q.remove_wishlist(uid, chosen)
                flash("Removed from wishlist.")
    st.caption("To add a game, select it in Explore Games and open its My Library tab.")
