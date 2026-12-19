from datetime import date

import streamlit as st

import queries as q
from ui import flash, game_picker, location_filters, show_table, user_options


def render(user):
    uid = user["user_id"]
    st.title("Play Sessions")
    create, history = st.tabs(["Record a session", "My play history"])
    with create:
        st.subheader("Record a game you played")
        game = game_picker("session")
        if game is not None:
            minimum, maximum = game["min_players"], game["max_players"]
            st.caption(f"{game['name']} supports {minimum}–{maximum} players.")
            _, _, _, local = location_filters("session_location")
            if local:
                locs = {r["location_id"]: r for r in local}
                loc = st.selectbox("Location", list(locs), key="session_location_id",
                                  format_func=lambda i: f"{locs[i]['name']} · #{i}")
                others = {r["user_id"]: r["username"] for r in user_options() if r["user_id"] != uid}
                with st.form(f"session_form_{uid}_{game['game_id']}"):
                    played_on = st.date_input("Play date", value=date.today(), max_value=date.today())
                    duration = st.number_input("Duration (minutes)", min_value=1,
                                               value=int(game["play_time"] or 60))
                    st.write(f"Included player: **{user['username']}**")
                    selected = st.multiselect("Other participants", list(others),
                                              format_func=lambda i: others[i])
                    submitted = st.form_submit_button("Create play session", type="primary")
                if submitted:
                    participants = [uid, *selected]
                    if not minimum <= len(participants) <= maximum:
                        st.warning(f"Select {minimum}–{maximum} distinct players including yourself. Currently selected: {len(participants)}.")
                    else:
                        result = q.create_play_session(game["game_id"], loc, played_on, duration, participants)
                        if result and result.get("p_play_id") is not None:
                            flash(f"Session #{result['p_play_id']} created with {len(participants)} participants.")
                        else:
                            st.warning("The procedure rejected this session. No session was created.")
            else:
                st.info("No matching locations.")
    with history:
        st.subheader("Sessions you participated in")
        rows = q.play_history(uid)
        show_table(rows, {"play_id": "Session ID", "game_name": "Game", "play_date": "Date",
                          "location_name": "Location", "city": "City", "duration_minutes": "Minutes"})
        if rows:
            options = {r["play_id"]: r for r in rows}
            play_id = st.selectbox("View participants", list(options), key=f"history_{uid}",
                                   format_func=lambda i: f"#{i} · {options[i]['game_name']} · {options[i]['play_date']}")
            if play_id is not None:
                show_table(q.participants(play_id), {"username": "Participant", "country": "Country"})
