# Smart Parking & Traffic Management System

A MySQL-based project for managing parking facilities, reservations, vehicles, payments, parking sessions, and traffic data. This project is being developed as both a practical database application and a foundation for a larger web-based system.

## Project Overview

The goal of this project is to organize parking and traffic information in a relational database and use SQL to explore how that information can support everyday parking operations and reporting.

The current implementation focuses on the database layer. It includes the database schema, sample data, SQL queries, views, stored procedures, user-defined functions, and query-performance experiments. I plan to build on this work by connecting the database to a web application.

## Technologies Used

- **MySQL 8** — relational database
- **MySQL Workbench** — database development and testing
- **SQL** — queries, views, stored routines, and performance testing
- **Git and GitHub** — version control and project hosting

A React frontend and Flask backend are possible next steps. They are part of the planned application work, not features currently implemented in this repository.

## Repository Structure

```text
CP363-Smart-Parking-Traffic/
├── README.md
└── database/
    ├── schema.sql
    ├── seed.sql
    ├── queries.sql
    ├── advanced_queries.sql
    ├── advanced_views.sql
    ├── routines.sql
    ├── performance_seed.sql
    └── optimization.sql
```

## Database Scripts

| File | Description |
|---|---|
| `schema.sql` | Creates the main database tables and relationships. |
| `seed.sql` | Inserts the initial sample data. |
| `queries.sql` | Contains the project's foundational SQL queries. |
| `advanced_queries.sql` | Includes more advanced queries using joins, CTEs, set operations, aggregation, and window functions. |
| `advanced_views.sql` | Creates views for live parking-lot status, driver value, and garage regulars. |
| `routines.sql` | Defines the project's user-defined functions and stored procedures. |
| `performance_seed.sql` | Generates synthetic data in a separate database for performance testing. |
| `optimization.sql` | Contains index experiments and `EXPLAIN ANALYZE` queries. |

## Current Functionality

### Parking and traffic data

The database stores information about:

- Parking lots and parking spaces
- Drivers and registered vehicles
- Parking reservations
- Parking sessions, including entry and exit times
- Payments and payment statuses
- Traffic sensors and traffic readings

### Advanced SQL

The project uses a range of SQL features, including:

- Multi-table joins and subqueries
- Aggregate functions and `GROUP BY`
- Common table expressions (CTEs) and recursive CTEs
- Window functions such as `ROW_NUMBER()`, `RANK()`, `DENSE_RANK()`, `LAG()`, `NTILE()`, and `PERCENT_RANK()`
- Set operations such as `EXCEPT` and `UNION ALL`
- Views for reusable reporting queries

### User-defined functions

The current `routines.sql` file defines three functions:

- `fn_parking_fee` — calculates a parking fee based on the parking duration and hourly rate.
- `fn_collected_amount` — calculates the total of completed payments for a parking session.
- `fn_congestion_index` — calculates a congestion score using vehicle count, a threshold, and average speed.

### Stored procedures

The project also includes three stored procedures:

- `sp_close_session` — closes an active parking session and calculates its fee.
- `sp_lot_daily_report` — generates a daily report for a selected parking lot and date range.
- `sp_expire_stale_reservations` — marks eligible expired confirmed reservations as `NO_SHOW`.

The exact logic and conditions for these routines are defined in `database/routines.sql`.

## Query Performance Testing

To test queries with a larger dataset, I created a separate database named `smart_parking_perf`. This keeps the synthetic performance data separate from the main `smart_parking_traffic` database.

The performance scripts experiment with indexes and use `EXPLAIN ANALYZE` to compare query execution plans. The recorded execution times are measurements from my test environment, so results may vary depending on the database state, hardware, and repeated runs. They should be treated as observations rather than guaranteed performance improvements.

**Important:** `performance_seed.sql` is intended to populate a fresh performance dataset. The parking-session and traffic-reading inserts can create duplicate records if the script is run again on an already populated database. Only run it when setting up or intentionally rebuilding the performance database.

## Getting Started

### Requirements

- MySQL Server 8.0 or compatible
- MySQL Workbench or another MySQL client
- Git

### 1. Clone the repository

```bash
git clone https://github.com/ryanntn/CP363-Smart-Parking-Traffic.git
cd CP363-Smart-Parking-Traffic
```

### 2. Set up the main database

Open MySQL Workbench, connect to your MySQL server, and run the scripts in an order that respects their dependencies:

1. `database/schema.sql`
2. `database/seed.sql`
3. `database/routines.sql`
4. `database/queries.sql`
5. `database/advanced_queries.sql`
6. `database/advanced_views.sql`

The schema and sample data need to exist before running queries that depend on them. The advanced queries may also depend on functions created in `routines.sql`.

### 3. Set up performance testing

The performance scripts use `smart_parking_perf` and read some base information from `smart_parking_traffic`. Make sure the performance database and its required tables are prepared before running `database/performance_seed.sql`.

Run the performance seed script only when creating a fresh dataset. Once the data has been generated, use `database/optimization.sql` to run the execution-plan experiments.

## Development Roadmap

The database is the first major part of the project. Some areas I would like to work on next include:

- Building a web interface to view parking availability.
- Connecting the MySQL database to a Flask backend.
- Using React to build the frontend.
- Adding pages or features for reservations, parking sessions, payments, and traffic information.
- Continuing to improve the database design and test query performance.

These are planned improvements and may change as development continues.

## Repository

[GitHub — CP363-Smart-Parking-Traffic](https://github.com/ryanntn/CP363-Smart-Parking-Traffic)
