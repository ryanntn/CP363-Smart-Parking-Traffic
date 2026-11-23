# Smart Parking & Traffic Management System

A student-developed database and web application for exploring parking operations, reservations, payments, and traffic data. The project combines a MySQL relational database with a React frontend and a FastAPI backend.

This is an ongoing learning and portfolio project. It demonstrates database design, SQL querying, and basic full-stack integration; it is not a production parking service.

## Technologies

- **Database:** MySQL 8, MySQL Workbench, SQL
- **Backend:** Python, FastAPI, MySQL Connector/Python
- **Frontend:** React, TypeScript, Vite, CSS
- **Version control:** Git and GitHub

## Current Features

The web interface currently supports:

- Viewing parking lots, parking spaces, and parking sessions
- Filtering and searching displayed parking-space and session records
- Creating, editing, and deleting parking-lot records (subject to database constraints)
- Selecting and executing eight advanced SQL reports and viewing their results in a table

The database models drivers, registered vehicles, parking lots and spaces, reservations, sessions, payments, traffic sensors, and readings. It also includes views, user-defined functions, stored procedures, and query-performance experiments.

**Scope:** The interface does not implement every database operation. For example, reservations, payments, and traffic readings are represented in the database and SQL reports but do not have their own management pages.

## Repository Structure

```text
CP363-Smart-Parking-Traffic/
├── backend/
│   └── app.py                  # FastAPI endpoints and MySQL access
├── frontend/
│   ├── src/
│   │   ├── App.tsx             # Main React interface
│   │   └── App.css             # Interface styling
│   ├── package.json
│   └── vite.config.ts
├── database/
│   ├── schema.sql              # Tables, keys, and relationships
│   ├── seed.sql                # Sample data
│   ├── queries.sql             # Foundational queries
│   ├── advanced_queries.sql    # Eight advanced reports
│   ├── advanced_views.sql      # Reusable SQL views
│   ├── routines.sql            # Functions and procedures
│   ├── performance_seed.sql    # Synthetic performance dataset
│   └── optimization.sql        # Index and query-plan experiments
└── README.md
```

## Running Locally

### Prerequisites

- MySQL 8.0.31 or newer (the SQL reports use `EXCEPT`)
- Python 3
- Node.js and npm
- Git

### 1. Clone the repository

```bash
git clone https://github.com/ryanntn/CP363-Smart-Parking-Traffic.git
cd CP363-Smart-Parking-Traffic
```

### 2. Prepare the database

In MySQL Workbench, connect to a local MySQL server and run:

1. `database/schema.sql`
2. `database/seed.sql`
3. `database/routines.sql`
4. `database/advanced_views.sql`

The application reads the eight reports directly from `database/advanced_queries.sql`; this file is not required to create database objects. `database/queries.sql` contains additional queries that can be run separately.

Use the `smart_parking_traffic` database for the application. Ensure the functions in `routines.sql` have been created before running reports that use them.

### 3. Start the backend

Create and activate a Python virtual environment from the repository root:

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install fastapi uvicorn mysql-connector-python python-dotenv
```

Configure the MySQL connection using a local `backend/.env` file and the environment-variable names expected by `backend/app.py`. **Do not commit this file or database credentials.**

Start the API from the repository root:

```bash
python -m uvicorn backend.app:app --reload
```

The API runs at `http://127.0.0.1:8000`. Interactive API documentation is available at `http://127.0.0.1:8000/docs`.

### 4. Start the frontend

In a second terminal:

```bash
cd frontend
npm install
npm run dev
```

Open the local URL printed by Vite (typically `http://localhost:5173`). Keep the MySQL server, backend, and frontend running while using the application.

## SQL Components

The eight advanced reports cover reservation follow-through, revenue trends, driver usage, congestion escalation, garage-only vehicles, declined-payment timelines, peak-hour occupancy, and parking-space usage. They demonstrate joins, aggregation, common table expressions (including recursion), window functions, set operations, and user-defined functions.

The database also includes:

- **Views:** `v_lot_live_status`, `v_driver_value`, `v_garage_regulars`
- **Functions:** `fn_parking_fee`, `fn_collected_amount`, `fn_congestion_index`
- **Procedures:** `sp_close_session`, `sp_lot_daily_report`, `sp_expire_stale_reservations`

### Performance experiments

`database/performance_seed.sql` and `database/optimization.sql` support separate experiments using synthetic data, indexes, and `EXPLAIN ANALYZE`. These are development experiments, not performance guarantees.

**Caution:** The performance seed script is intended for a fresh performance dataset. Running it repeatedly may insert duplicate test records. The separate `smart_parking_perf` database may require additional setup before using these scripts.

## Project Status

The core database and local web interface are implemented. Some application operations and advanced reports still require final end-to-end verification. Future changes may expand the interface or refine the database, but those features are not represented as implemented here.

## Repository

[GitHub — CP363-Smart-Parking-Traffic](https://github.com/ryanntn/CP363-Smart-Parking-Traffic)
