import psycopg
import streamlit as st

import queries as q
from ui import flash, user_options
from views import home, explore, recommendations, locations, my_library, sessions, community

st.set_page_config(page_title="Board Game Hub", page_icon="🎲", layout="wide")

PAGES = {
    "Home": home.render,
    "Explore Games": explore.render,
    "Recommendations": recommendations.render,
    "Locations": locations.render,
    "My Library": my_library.render,
    "Play Sessions": sessions.render,
    "Community": community.render,
}


def main():
    st.sidebar.title("Board Game Hub")
    users = {r["user_id"]: r for r in user_options()}

    if "pending_user" in st.session_state:
        st.session_state["active_user"] = st.session_state.pop("pending_user")
    if st.session_state.get("active_user") not in users and users:
        st.session_state["active_user"] = 1 if 1 in users else next(iter(users))

    with st.sidebar:
        st.caption("Database project · Demo accounts")
        active = st.selectbox(
            "Active user", list(users), key="active_user",
            format_func=lambda i: f"{users[i]['username']} · {users[i]['country']}",
        )
        with st.expander("Create a demo user"):
            with st.form("new_user", clear_on_submit=True):
                username = st.text_input("Username")
                country = st.text_input("Country")
                submitted = st.form_submit_button("Create user")
            if submitted:
                if not username.strip() or not country.strip():
                    st.warning("Username and country are required.")
                else:
                    new_user = q.create_user(username.strip(), country.strip())
                    if new_user:
                        user_options.clear()
                        st.session_state["pending_user"] = new_user["user_id"]
                        flash("Demo user created.")
                    else:
                        st.warning("That username already exists.")
        page = st.radio("Navigation", list(PAGES), key="page")
        st.divider()
        st.caption("Connected to your PostgreSQL database. Changes are stored immediately.")

    notice = st.session_state.pop("notice", None)
    if notice:
        getattr(st, notice[0])(notice[1])
    if active is None:
        st.info("Create a demo user in the sidebar to continue.")
        return

    PAGES[page](users[active])


try:
    main()
except psycopg.Error as exc:
    st.error("Database operation failed.")
    st.write(exc.diag.message_primary or str(exc))
    st.info("Check the PostgreSQL connection, installed SQL objects and .env settings. Run python app/check_db.py for diagnostics.")
except ValueError as exc:
    st.error(f"Invalid configuration or value: {exc}")
