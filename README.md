# Jogger

Jogger is a full-stack social running platform that lets users track runs (with interactive route maps and GPS), view progress charts, earn achievement badges, follow other runners, and compete on a global leaderboard.

## Architecture

The project is divided into two main components:
* **Backend (`jogger_backend`)**: A stateless RESTful API built with Java Spring Boot (`ResponseEntity`-based controllers, service layer, Spring Data JPA/Hibernate), secured via JWT (HS256) and BCrypt password hashing, backed by MySQL.
* **Frontend (`jogger_frontend`)**: A cross-platform Flutter application with Material 3 UI, charts, OpenStreetMap route drawing and live GPS tracking, social feeds, leaderboard, profile stats, and full admin management.

## Key Features

* **User Authentication & Security**: Registration and login using stateless JWT and BCrypt, with role-based access (`USER`, `ADMIN`) and CORS enabled.
* **Activity Tracking & Stats**: Full CRUD for running sessions (distance, duration, calculated pace, calories, editable date, route name, optional map coordinates) plus personal stats (`Total km`, `Total time`, `Total runs`).
* **Visual Route Maps & GPS**: Draw runs on OpenStreetMap with automatic street snapping (OSRM) or record live with GPS; auto-calculates distance and displays saved maps on **My Runs** and the Admin user detail view.
* **Social Graph & Friends Feed**: Follow/unfollow runners, search users by username, and view a paginated activity feed of followed friends.
* **Global Leaderboard**: Cumulative distance ranking aggregated via JPQL (`SUM(distanceKm) GROUP BY runner`).
* **Dashboard, Charts & PDF Reports**: Distance, calorie, and weekly run charts, plus downloadable A4 PDF progress reports (Apache PDFBox).
* **Gamification (Async Badges)**: Milestone badges evaluated asynchronously on a dedicated thread pool (`@Async("badgeExecutor")`).
* **Role-Based Admin Panel**: Full management over users, profiles, activities, stats, badges, and PDF reports.

## Tech Stack

**Backend:**
* Java 17
* Spring Boot 4.0.1
* Spring Security (`spring-security-oauth2-jose` JWT + BCrypt)
* Spring Data JPA / Hibernate
* Apache PDFBox 3.0.2
* MySQL
* Maven

**Frontend:**
* Flutter (Dart, Material 3)
* `http` & `shared_preferences`
* `flutter_map`, `latlong2`, `geolocator` (OpenStreetMap + OSRM street routing)
* `fl_chart`, `intl`, `url_launcher`

## Prerequisites

Ensure you have the following installed on your local machine before starting:
* Git
* Java Development Kit (JDK) 17
* Flutter SDK
* MySQL Server

## Installation and Setup

### 1. Clone the Repository

```bash
git clone https://github.com/BartaPavel09/Jogger.git
cd Jogger
```

### 2. Database Configuration

The project includes a `db.sql` file in the root directory to quickly recreate the database.

Log into your local MySQL server:
```bash
mysql -u root -p
```

Create the database and import the schema:
```sql
CREATE DATABASE jogger_db;
USE jogger_db;
source db.sql;
```

> If you start the backend with an empty `runners` table, `DataSeederConfig` automatically populates default demo accounts and sample runs. See [USERS.md](USERS.md) for all usernames and passwords.

### 3. Backend Setup

Navigate to the backend directory:
```bash
cd jogger_backend
```

Configure the database credentials in `src/main/resources/application.yml` to match your local MySQL setup:
```yaml
spring:
  datasource:
    url: "jdbc:mysql://localhost:3306/jogger_db?allowPublicKeyRetrieval=true&useSSL=false"
    username: root
    password: ""
```

Run the Spring Boot application from IntelliJ or using Maven:
```bash
mvn spring-boot:run
```

### 4. Frontend Setup

Open a new terminal window and navigate to the frontend directory:
```bash
cd jogger_frontend
```

Install the required Flutter dependencies:
```bash
flutter pub get
```

Run the application on your preferred connected device or emulator:
```bash
flutter run
```

By default, the app connects to `http://localhost:8080`. To point to another backend address (e.g., your Mac's LAN IP or a tunnel URL from a phone), either pass `--dart-define=API_URL=http://<IP>:8080` or tap the **Settings (gear)** icon on the Login screen.

## Project Structure

* `/jogger_backend`: Spring Boot REST API — Controllers (`Auth`, `Runner`, `Activity`, `Chart`, `Badge`, `Follow`, `Leaderboard`, `Report`), Services, Repositories, Entities, Mappers, DTOs, JWT Security, `AsyncConfig`, and `DataSeederConfig`.
* `/jogger_frontend`: Flutter client — Screens (`Login`, `Register`, `Home`, `AddActivity`, `RunMap`, `Feed`, `Leaderboard`, `Discover`, `Profile`, `Admin`, `AdminUserDetail`), Widgets (Charts, `RouteMapPicker`), Services (`ApiService`, `RouteService`), Models, and `RouteUtils`.
* `db.sql`: MySQL schema dump and sample data.
* `USERS.md`: Seeded test accounts and credentials.

## License

This project is maintained by Pavel Barta.
