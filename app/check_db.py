"""Read-only database diagnostics. Run from the project root."""
import sys

import psycopg

import queries as q
from db import fetch_all, fetch_one


def main():
    try:
        info = fetch_one("SELECT current_database() AS database, current_setting('server_version') AS version")
        print(f"Database: {info['database']} | PostgreSQL {info['version']}")
        print("Row counts:", q.dashboard_counts())
        routines = fetch_all("""
            SELECT p.proname, p.prokind,
                   pg_get_function_identity_arguments(p.oid) AS arguments
            FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
            WHERE n.nspname = 'public'
              AND p.proname IN ('recommend_games_by_criteria',
                  'recommend_social_games', 'recommend_personal_games',
                  'recommend_locations', 'create_play_session')
            ORDER BY p.proname, p.oid
        """)
        required = {"recommend_games_by_criteria", "recommend_social_games",
                    "recommend_personal_games", "recommend_locations", "create_play_session"}
        names = {r["proname"] for r in routines}
        for row in routines:
            print(f"Routine: {row['proname']}({row['arguments']})")
        triggers = fetch_all("""
            SELECT t.tgname, c.relname, t.tgenabled
            FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid
            JOIN pg_namespace n ON n.oid = c.relnamespace
            WHERE n.nspname = 'public' AND NOT t.tgisinternal
            ORDER BY c.relname, t.tgname
        """)
        for row in triggers:
            print(f"Trigger: {row['tgname']} on {row['relname']} ({row['tgenabled']})")
        if required - names:
            print("Missing routines:", ", ".join(sorted(required - names)))
            return 1
        if sum(r["proname"] == "create_play_session" for r in routines) != 1:
            print("Warning: multiple procedure signatures detected. Check 07_procedures.sql.")
        required_triggers = {
            "trg_refresh_game_rating",
            "trg_remove_owned_game_from_wishlist",
            "trg_prevent_owned_game_in_wishlist",
        }
        enabled = {r["tgname"] for r in triggers if r["tgenabled"] in ("O", "A")}
        if required_triggers - enabled:
            print("Missing or disabled triggers:", ", ".join(sorted(required_triggers - enabled)))
            print("Check 08_triggers.sql before testing review and library operations.")
            return 1
        print("Connection and catalog checks complete. No data was changed.")
        return 0
    except (psycopg.Error, ValueError) as exc:
        print(f"Database check failed: {exc}")
        return 1


if __name__ == "__main__":
    sys.exit(main())
