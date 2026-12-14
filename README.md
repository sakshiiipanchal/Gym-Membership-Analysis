# Gym Membership Management & Analysis using MySQL

A relational database for a gym chain that tracks members, plans, trainers, payments and attendance, with 30 queries answering everyday business questions. All data is made up.

## Objectives
- Manage members, branches and trainers
- Track membership plans, renewals and expiries
- Analyse revenue and unpaid fees
- Study attendance and peak hours

## Tools
MySQL 8.0 and MySQL Workbench

## ER diagram
```mermaid
erDiagram
    branches ||--o{ members : has
    branches ||--o{ trainers : employs
    trainers |o--o{ members : coaches
    members ||--o{ memberships : buys
    plans ||--o{ memberships : "chosen in"
    memberships ||--o{ payments : "paid by"
    members ||--o{ attendance : records
```

## Tables
| Table | Stores |
|---|---|
| branches | Gym locations |
| plans | Plan duration and price |
| trainers | Specialization, salary, branch |
| members | Personal details, branch, trainer |
| memberships | Start and end date of each plan bought |
| payments | Amount, method, status |
| attendance | Check-in and check-out times |

## How to run
1. Run `data/gym_database.sql`. It drops and recreates `gym_project`.
2. Run the queries in `queries/analysis_queries.sql`.

## Skills shown
Constraints, joins, GROUP BY and HAVING, subqueries, CTEs, window functions, CASE and views.
