-- Query 1
SELECT 
  b.id AS booking_id, 
  u.name AS attendee_name,
  b.event_id,
  e.title AS event_title,
  b.tickets_booked,
  b.total_price,
  b.status
FROM bookings b
INNER JOIN users u
ON u.id = b.attendee_id
INNER JOIN events e
ON e.id = b.event_id
ORDER BY b.id ASC;

-- Query 2
SELECT 
  e.id AS event_id,
  e.title,
  e.category
FROM events e
WHERE NOT EXISTS(
  SELECT b.id
  FROM bookings b
  WHERE b.event_id = e.id
)
ORDER BY e.id ASC;

-- Query 3
SELECT 
  e.id AS event_id,
  e.title,
  e.available_seats,
  e.price
FROM events e
WHERE e.available_seats >= 1
AND e.category = 'tech'
AND e.date >= '2027-02-01 09:00:00+06'
AND e.location IN ('Dhaka', 'Online')
ORDER BY e.date ASC, e.id ASC;

-- Query 4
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





