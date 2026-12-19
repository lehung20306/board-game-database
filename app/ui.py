from decimal import Decimal

import pandas as pd
import streamlit as st

import queries as q


@st.cache_data(ttl=120, show_spinner=False)
def user_options():
    return q.users()


@st.cache_data(ttl=120, show_spinner=False)
def category_options():
    return q.categories()


@st.cache_data(ttl=120, show_spinner=False)
def location_options():
    return q.locations()


def fmt(value, digits=2):
    if value is None:
        return "—"
    if isinstance(value, (float, Decimal)):
        return f"{value:.{digits}f}"
    return str(value)


def show_table(rows, columns, empty="No results found."):
    if not rows:
        st.info(empty)
        return
    data = [
        {label: float(row.get(key)) if isinstance(row.get(key), Decimal)
         else row.get(key) for key, label in columns.items()}
        for row in rows
    ]
    st.dataframe(pd.DataFrame(data), hide_index=True, use_container_width=True)


def flash(message, kind="success"):
    st.session_state["notice"] = (kind, message)
    st.rerun()


def open_game(game_id):
    st.session_state["detail_game_id"] = game_id
    st.session_state["page"] = "Explore Games"


def show_image(url, width=84):
    if isinstance(url, str) and url.startswith(("https://", "http://")):
        st.image(url, width=width)
    else:
        st.caption("No cover")


def game_picker(key, initial=""):
    term = st.text_input("Search by game name", value=initial, key=key + "_search").strip()
    matches = q.find_games(term)
    if not matches:
        st.info("No matching games.")
        return None
    mapping = {r["game_id"]: r for r in matches}
    chosen = st.selectbox(
        "Game", list(mapping), key=key+"_game",
        format_func=lambda i: f"{mapping[i]['name']} ({fmt(mapping[i]['year_published'])}) · #{i}",
    )
    if chosen is None:
        return None
    return mapping[chosen]


def select_game(rows, key):
    if not rows:
        return None
    mapping = {r["game_id"]: r for r in rows}
    selected = st.selectbox("Select game", list(mapping), key=key+"_selected",
                            format_func=lambda i: f"{mapping[i]['game_name']} · #{i}")
    if selected is not None:
        st.button("View game details", key=key+"_open", on_click=open_game, args=(selected,))
    return selected


def category_select(key):
    mapping = {r["category_id"]: r["category_name"] for r in category_options()}
    return st.selectbox("Category", [None, *mapping], key=key,
                        format_func=lambda i: "All categories" if i is None else mapping[i])


def location_filters(key):
    rows = location_options()
    if not rows:
        st.info("No locations in the database.")
        return None, None, None, []
    countries = sorted({r["country"] for r in rows})
    country = st.selectbox("Country", countries, key=key+"_country")
    cities = sorted({r["city"] for r in rows if r["country"] == country})
    city = st.selectbox("City", cities, key=key+"_city")
    local = [r for r in rows if r["country"] == country and r["city"] == city]
    districts = sorted({r["district"] for r in local if r["district"] is not None})
    district = st.selectbox("District", [None, *districts], key=key+"_district",
                            format_func=lambda v: "All districts" if v is None else v)
    return country, city, district, [r for r in local if district is None or r["district"] == district]
