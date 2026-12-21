# Test Users & Credentials

The backend automatically seeds these accounts on startup via [DataSeederConfig.java](jogger_backend/src/main/java/com/pavel/jogger/config/DataSeederConfig.java) whenever the `runners` table is empty. The same accounts are also included in [db.sql](db.sql).

> **Important:** Log in using the **username**, not the email address.

## Default Password

All seeded accounts share the same password:

```
password123
```

## Seeded Accounts

| Username | Email | Role | Runs | Total Distance | Follows | Notes |
| :--- | :--- | :--- | :---: | :---: | :--- | :--- |
| `admin` | `admin@jogger.com` | `ADMIN` | 0 | 0.0 km | — | Admin dashboard access |
| `alex_marathon` | `alex@jogger.com` | `USER` | 5 | 85.0 km | — | Rank #1 on leaderboard |
| `sarah_runs` | `sarah@jogger.com` | `USER` | 5 | 52.5 km | — | Rank #2 on leaderboard |
| `david_pace` | `david@jogger.com` | `USER` | 3 | 31.0 km | `alex_marathon` | Rank #3 on leaderboard |
| `demo_runner` | `demo@jogger.com` | `USER` | 0 | 0.0 km | `alex_marathon`, `sarah_runs` | Clean account for live demo/testing |

## Quick Testing Flow

1. Start MySQL and run the Spring Boot backend (`jogger_backend`). If the `runners` table is empty, the accounts above are created automatically.
2. Open the Flutter app and log in with `demo_runner` / `password123`.
3. Open **Feed** to see runs from `alex_marathon` and `sarah_runs`.
4. Open **Discover** to follow `david_pace`.
5. Tap **+** on **My Runs** to log a new run (tap points on the map or use GPS) and tap the saved card to open its route map.
6. Check **Leaderboard** and **Profile** to confirm updated stats and badges.
