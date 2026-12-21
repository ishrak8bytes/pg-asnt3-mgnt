# EventHive Event Booking System

## Project Overview
EventHive is a pure PostgreSQL Database management project aimed to handle events, bookings and users.
It stores user's necessary data, events and handle booking events. The users as organizer can create many events and an user as an attendee can attend or book many events as well. Data Integrity and Durability has been respected by using constraints in this project.

---

## Design Considerations
- The database has three core tables: users, events and bookings.
- A user can book the same event more than once and many user can book a single event as well.
- Columns like roles, total seats, available seats, price and many other uses CHECK constraint to maintain Data Integrity.
- Available seats will always be between zero and total seats of an event.
- Cancelled bookings are kept in the booking history.
- Hashed passwords are stored in the Users table.
- Every table has `created_at` and `updated_at` timestamps columns which will fill in automatically.
- Monetary amounts use `NUMERIC(10,2)` for two decimal places. 
- Timestamptz data type is used for the columns like data, created_at and updated_at.
- Alias are used for defining the columns in SQL queries for better readability.

---

## Database Tables

### Users Table
Stores the people who have an account on EventHive.

Attributes:
- id (Primary Key, auto-generated)
- name (required)
- email (Unique, required)
- password (required, hashed)
- role (attendee or organizer, default attendee)
- created_at
- updated_at

---

### Events Table
Stores the events created by organizers.

Attributes:
- id (Primary Key, auto-generated)
- title (required, not unique because different events can share a title)
- description (required)
- category (required)
- date (required, date and time with time zone)
- location (required)
- total_seats (greater than 0)
- available_seats (between 0 and total_seats)
- price (0 or more, two decimal places)
- organizer_id (Foreign Key referencing Users)
- created_at
- updated_at

---

### Bookings Table
Stores every time a user books tickets for an event. It links users and events.

Attributes:
- id (Primary Key, auto-generated)
- event_id (Foreign Key referencing Events)
- attendee_id (Foreign Key referencing Users)
- tickets_booked (at least 1)
- total_price (0 or more, fixed at booking time)
- status (confirmed or cancelled, default confirmed)
- created_at
- updated_at

---

## Table Relationships

| Relationship | Forward | Reverse | Meaning |
|---|:---:|:---:|---|
| User -> Events | 1:N | N:1 | A `user` as an organizer can create one or more `events` and each event has one organizer. |
| User -> Bookings | 1:N | N:1 | A `user` can make one or more `bookings` on an `event`. Each booking belongs to one user. |
| Event -> Bookings | 1:N | N:1 | An event can have zero or more bookings. |
| Users -> Events (attendance, via bookings table) | M:N | M:N | A user can attend many `events` and an event can have many attendees. The bookings table basically represents a many to many relation between `users` and `events` |

---

## Business Rules
- Each user's email is unique and a role should be of either `attendee` which is the default or `organizer`.
- Each event belongs to one organizer through a foreign key. Different events can share the same title, so Query 4 groups by event ID and not by title.
- `total_seats` must be greater than 0 and `available_seats` is constrained between 0 and `total_seats` inclusive.
- `price` cannot be negative and is stored as `NUMERIC(10,2)`.
- A booking must reserve at least 1 ticket. Its status is either `confirmed` (default) or `cancelled`, and a user can book the same event more than once.
- Mostly all listed fields are required (NOT NULL), and every table has automatically populated `created_at` and `updated_at` timestamps.
- A cancelled booking is kept in history. Therefore, the first query includes all the bookings including `confirmed` and `cancelled`.
- Cancelled bookings are excluded from ticket sales and revenue, and in Query 4, `status = 'confirmed'` is used to filter before grouping bookings for calculation.
- `total_price` is a snapshot of tickets multiplied by the ticket price at booking time. A later price change does not alter old bookings, so Query 4 sums the stored `total_price`.
- Event dates use `TIMESTAMPTZ`, so Query 3 compares against the fixed time `2027-02-01 09:00:00+06`.
- `available_seats` was set equal to `total_seats`, so whenever an event is being created. Also reduces seats on booking, reject a requested booking when the seats are short, restores seats when the `attendee` cancels booking and lastly blocks organizer from booking their own events.

---

## ERD
[EventHive ERD](https://drawsql.app/teams/na-322/diagrams/eventhive)

---

## queries.sql Explanation

All four queries are written in the queries.sql file, in order, and each one is labelled with a comment.

---

### Query 1: Booking history with INNER JOIN
Requirement:
Return the booking ID, attendee’s name, event ID, event title, ticket quantity, original booking total, and status for every booking. Include cancelled bookings and order by booking ID from lowest to highest.

Explanation:
Bookings table's `attendee_id` is joined using `INNER JOIN` with `users` table's ID in order to get the attendee's name. And `events` table is also joined with the `bookings` table in order to get valid event data. However, cancelled bookings are also in the result since there is no filter. And lastly, to get the result as required order, the `id` of booking table were ordered by ascending.  

---

### Query 2: Events with no booking history with NOT EXISTS
Requirement:
Find events that have never received a booking. An event with only cancelled bookings still has booking history. Return the event ID, title, and category in ascending event ID order.

Explanation:
The sub query inside `NOT EXISTS` returns the events that has bookings. `NOT EXISTS` helps to exclude the events that 
were appeard in the sub query out of all the events. So this is how the whole query helps us to get those events which were never booked. And to get the result in right order, the events were ordered in `ascending` order by their `id`.

---

### Query 3: Available tech events using WHERE
Requirement:
Find events in the tech category that have at least one available seat and start on or after 1 February 2027 at 09:00 in Dhaka (2027-02-01 09:00:00+06). Use this fixed cutoff even if you run the query on another day. Return the event ID, title, available seats, and price. Sort by start time, then event ID, both ascending.

Explanation:
To get valid result, three conditions are chained together with `AND` which filters category to `tech`, `available_seats` having at least 1 and event `date` before the given start date. 
To achieve the required order, the query was ordered in `ascending` order based on both `date` and `ID`.

---

### Query 4: Ticket sales and revenue with GROUP BY and HAVING
Requirement:
Report only events with more than two confirmed bookings. For each qualifying event, show its ID, title, number of confirmed bookings, total tickets sold, and revenue from confirmed bookings. Keep events with the same title separate. Show the highest revenue first. If two events have the same revenue, show the smaller event ID first.
```
SELECT 
  e.id AS event_id, 
  e.title,
  COUNT(b.id) as confirmed_bookings,
  SUM(b.tickets_booked) as tickets_sold,
  SUM(b.total_price) as revenue
FROM events e
INNER JOIN bookings b
ON b.event_id = e.id
WHERE b.status = 'confirmed'
GROUP BY e.id
HAVING COUNT(b.id) > 2
ORDER BY revenue DESC, e.id ASC;

```
Explanation:
To calculate the revenue, `bookings` and `events` are joined together and filter to have the confirmed events only.
Necessary aggregate functions such as SUM, COUNT are used to calculate the number of confirmed bookings, tickets sold and revenue and then grouped by event's id so the event with same title are kept separated. To keep the events with more than two confirmed bookings, `HAVING` clause is used and then to ge the required order, `revenue` was ordered in `descending` and id as `ascending`.

---

## Key Features
- three core table database design with proper keys and constraints
- Data integrity and durability are maintained using necessary constraints in columns
- Use of INNER JOIN, NOT EXISTS, WHERE, GROUP BY, HAVING, COUNT and SUM in required SQL queries
- Queries tested in PostgreSQL against the sample dataset 

---

## Viva Video
Drive Link: https://drive.google.com/drive/folders/1PSsZweiOeZExhjSsak_7eKCiQGhWr8oE?usp=sharing

---

## Conclusion
This assignment covers all the fundamentals and necessary knowledge required to understand database systems and shows how an event management is done using three related tables and queried with joins, existence check, filters and grouped reports..
