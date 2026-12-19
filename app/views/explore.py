import streamlit as st

import queries as q
from ui import category_select, flash, fmt, open_game, select_game, show_image, show_table

PAGE_SIZE = 8


def render(user):
    game_id = st.session_state.get("detail_game_id")
    if game_id is not None:
        detail(user["user_id"], game_id)
        return
    st.title("Explore Games")
    with st.form("catalog_filters_form"):
        name = st.text_input("Search game name")
        a, b, c = st.columns(3)
        with a:
            category = category_select("catalog_category")
            players = st.number_input("Players (0 = any)", 0, 100, 0)
        with b:
            max_time = st.number_input("Maximum minutes (0 = any)", 0, 99999, 0)
            complexity = st.number_input("Maximum complexity (0 = any)", 0.0, 5.0, 0.0, step=0.5)
        with c:
            age = st.number_input("Player age (-1 = any)", -1, 100, -1)
            standalone = st.checkbox("Exclude known expansions")
        applied = st.form_submit_button("Search games", type="primary")
    if applied:
        st.session_state["catalog_filters"] = dict(
            name=name.strip(), category_id=category, players=players or None,
            max_time=max_time or None, max_complexity=complexity or None,
            age=None if age == -1 else age, standalone=standalone)
        st.session_state["catalog_page"] = 0
    filters = st.session_state.get("catalog_filters", {})
    total = q.catalog_count(filters)
    pages = max(1, (total + PAGE_SIZE - 1) // PAGE_SIZE)
    page = min(st.session_state.get("catalog_page", 0), pages - 1)
    st.session_state["catalog_page"] = page
    st.caption(f"{total:,} matching games · Page {page + 1} of {pages}")
    rows = q.browse_games(filters, PAGE_SIZE, page * PAGE_SIZE)
    if not rows:
        st.info("No games match these filters.")
    for i in range(0, len(rows), 2):
        for col, game in zip(st.columns(2), rows[i:i+2]):
            with col:
                with st.container(border=True):
                    cover, info = st.columns([1, 4])
                    with cover:
                        show_image(game["image_url"])
                    with info:
                        st.markdown(f"**{game['name']}**")
                        st.caption(f"{fmt(game['year_published'])} · {game['publisher']}")
                        st.write(f"{game['min_players']}–{game['max_players']} players · {fmt(game['play_time'])} min")
                        st.caption(f"External rating: {fmt(game['external_avg_rating'])}/10 · Community: {fmt(game['avg_rating'])}/10")
                        st.button("View details", key=f"catalog_open_{game['game_id']}",
                                  on_click=open_game, args=(game["game_id"],))
    prev, _, nxt = st.columns([1, 3, 1])
    if prev.button("Previous", disabled=page == 0):
        st.session_state["catalog_page"] = page - 1
        st.rerun()
    if nxt.button("Next", disabled=page + 1 >= pages):
        st.session_state["catalog_page"] = page + 1
        st.rerun()


def detail(uid, gid):
    if st.button("← Back to catalog"):
        st.session_state.pop("detail_game_id", None)
        st.rerun()
    game = q.game_detail(gid)
    if not game:
        st.warning("Game not found.")
        return
    image, heading = st.columns([1, 5])
    with image:
        show_image(game["image_url"], 120)
    with heading:
        st.title(game["name"])
        st.caption(f"Game #{gid} · {fmt(game['year_published'])} · {game['publisher']}")
    a, b, c, d = st.columns(4)
    a.metric("External rating / 10", fmt(game["external_avg_rating"]))
    b.metric("External votes", fmt(game["external_total_votes"]))
    c.metric("Community rating / 10", fmt(game["avg_rating"]))
    d.metric("Community votes", fmt(game["total_votes"]))

    overview, awards, reviews, library = st.tabs(["Overview", "Editions & Awards", "Reviews", "My Library"])
    with overview:
        a, b, c, d = st.columns(4)
        a.metric("Players", f"{game['min_players']}–{game['max_players']}")
        b.metric("Play time (min)", fmt(game["play_time"]))
        c.metric("Minimum age", fmt(game["min_age"]))
        d.metric("Complexity / 5", fmt(game["complexity_weight"]))
        credits = q.game_credits(gid)
        for label in ["Category", "Mechanic", "Theme", "Designer", "Artist"]:
            values = [r["item_name"] for r in credits if r["item_type"] == label]
            st.markdown(f"**{label}:** " + (", ".join(values) or "Not recorded"))
        base = q.game_base(gid)
        if base:
            st.write("Base game:", base["game_name"])
            st.button("View base game", key=f"base_{gid}", on_click=open_game, args=(base["game_id"],))
        st.subheader("Known expansions")
        rows = q.game_expansions(gid)
        show_table(rows, {"game_name": "Expansion", "year_published": "Year"})
        select_game(rows, f"expansions_{gid}")
    with awards:
        st.subheader("Editions")
        show_table(q.game_editions(gid), {"version_name": "Version", "language": "Language", "release_year": "Year"})
        st.subheader("Awards")
        show_table(q.game_awards(gid), {"award_name": "Award", "award_year": "Year", "status": "Status", "source_url": "Source"})
    with reviews:
        review_panel(uid, gid, game["total_votes"])
    with library:
        library_panel(uid, gid)


def review_panel(uid, gid, review_count):
    mine = q.my_review(uid, gid)
    key = f"review_{uid}_{gid}"
    st.subheader("Your review")
    with st.form(key):
        rating = st.number_input("Rating / 10", 1.0, 10.0,
                                 float(mine["rating"]) if mine else 8.0, step=0.1, format="%.1f", key=key+"_rating")
        comment = st.text_area("Comment", value=(mine["comment"] or "") if mine else "", key=key+"_comment")
        saved = st.form_submit_button("Update review" if mine else "Post review", type="primary")
    if saved:
        q.save_review(uid, gid, rating, comment.strip())
        flash("Review saved. The rating trigger updates the game's community rating.")
    if mine:
        confirm = st.checkbox("Confirm deletion", key=key+"_confirm")
        if st.button("Delete my review", disabled=not confirm, key=key+"_delete"):
            q.delete_review(uid, gid)
            flash("Review deleted.")
    st.subheader("Recent community reviews")
    page_count = max(1, (review_count + 29) // 30)
    page = st.number_input("Review page", 1, page_count, 1, key=key+f"_page_{page_count}") if page_count > 1 else 1
    st.caption(f"{review_count:,} community reviews · Page {page} of {page_count}")
    show_table(q.recent_reviews(gid, 30, (page - 1) * 30), {"username": "User", "rating": "Rating",
                                       "comment": "Comment", "review_date": "Date"})


def library_panel(uid, gid):
    state = q.library_status(uid, gid)
    key = f"library_{uid}_{gid}"
    st.write("Collection:", "Owned" if state["is_owned"] else "Not owned")
    st.write("Wishlist priority:", state["priority"] if state["priority"] is not None else "Not wishlisted")
    if state["is_owned"]:
        if st.button("Remove from collection", key=key+"_remove_owned"):
            q.remove_collection(uid, gid)
            flash("Removed from collection.")
    else:
        if st.button("Add to collection" if state["priority"] is None else "Move to collection", key=key+"_own"):
            q.add_collection(uid, gid)
            flash("Added to collection.")
    priority = st.slider("Wishlist priority (5 = highest)", 1, 5, state["priority"] or 3, key=key+"_priority")
    if st.button("Save wishlist", key=key+"_wish"):
        result = q.save_wishlist(uid, gid, priority)
        if result:
            flash("Wishlist saved.")
        else:
            st.warning("Wishlist entry rejected by the database: owned games cannot be wishlisted.")
    if state["priority"] is not None:
        if st.button("Remove from wishlist", key=key+"_remove_wish"):
            q.remove_wishlist(uid, gid)
            flash("Removed from wishlist.")
