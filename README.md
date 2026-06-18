# Airline Ticketing System (PostgreSQL Project)

## Overview
This project is a full airline reservation database system implemented in PostgreSQL 18. It includes schema design, normalization, stored procedures, triggers, indexes, CTE queries, and large-scale data generation.

## Features
- User hierarchy (Customer, Employee, Admin)
- Flight and Seat management
- Reservation system with seat locking
- Coupon and payment system
- Transaction logging
- Performance optimized indexes
- Stored procedures and triggers
- Large dataset generation (500k+ rows)

## Files
- `Project.sql` → Main schema, SPs, triggers, queries
- `Generate_Data.sql` → Data generator script
- `Report.pdf` → Project documentation
- `Database Diagram/` → ERD and database design

## How to Run
1. Create database:
sql
CREATE DATABASE AirlineDB;

2. Run Schema:
psql -d AirlineDB -f project.sql

3. Generate Data:
psql -d AirlineDB -f Generate_Data.sql

Tech
- PostgreSQL 18
- SQL / PLpgSQL