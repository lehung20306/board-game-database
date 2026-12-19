import streamlit as st

import queries as q
from ui import game_picker, location_filters, show_table


def render(user):
    st.title("Locations")
    st.caption("Locations in the project dataset. Historical play sessions do not indicate current availability or reservations.")
    country, city, district, local = location_filters("locations")
    if country is None:
        return
    browse, recommendations = st.tabs(["Browse locations", "Recommended locations"])
    with browse:
        st.subheader("Places in the selected area")
        show_table(local, {"name": "Location", "district": "District", "city": "City", "country": "Country"})
    with recommendations:
        st.subheader("Where has this game been played?")
        game = game_picker("location_reco")
        if game is not None:
            limit = st.selectbox("Number of locations", [5, 10, 20, 50], index=1)
            if st.button("Find locations", type="primary"):
                st.session_state["location_reco_selection"] = (game["game_id"], country, city, district, limit)
            selection = (game["game_id"], country, city, district, limit)
            if st.session_state.get("location_reco_selection") == selection:
                rows = q.recommended_locations(*selection)
                show_table(rows, {"location_name": "Location", "district": "District", "city": "City",
                                  "country": "Country", "matching_game_sessions": "Past sessions"})
