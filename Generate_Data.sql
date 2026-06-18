-------------------------------------------------------------------------------
-- =========================================================
-- Generate Data -> generate_series
-- =========================================================
-- Truncate Tables
TRUNCATE TABLE
    FinancialAlert,
    FlightCrew,
    Payment,
    ReservationCoupon,
    ReservationSeat,
    TransactionLog,
    Reservation,
    Coupon,
    Seat,
    Flight,
    Aircraft,
    Airline,
    Airport,
    Admin,
    Employee,
    Customer,
    "User"
RESTART IDENTITY CASCADE;

-- Airline
INSERT INTO Airline(Name, Country, City)
SELECT
    'Airline_' || gs,
    'Country_' || (gs % 10),
    'City_' || (gs % 20)
FROM generate_series(1,50) gs;

-- Select * from Airline
-------------------------------------------------------------------------------
-- Airport
INSERT INTO Airport(Code, Name, Country, City)
SELECT
    CHR(65 + ((gs/676)%26))
    || CHR(65 + ((gs/26)%26))
    || CHR(65 + (gs%26)),
    'Airport_' || gs,
    'Country_' || (gs % 10),
    'City_' || (gs % 50)
FROM generate_series(1,100) gs;

-- Select * from Airport
-------------------------------------------------------------------------------
-- User
INSERT INTO "User"
(
    Username,
    PasswordHash,
    Email,
    Firstname,
    Lastname,
    Nationality,
    NationalCode,
    Birthdate
)
SELECT
    'user' || gs,
    'hash' || gs,
    'user' || gs || '@mail.com',
    'First' || gs,
    'Last' || gs,
    'Iran',
    LPAD(gs::TEXT,10,'0'),
    DATE '1980-01-01' + (random()*12000)::INT
FROM generate_series(1,100000) gs;

-- Select * from "User"
-------------------------------------------------------------------------------
-- Customer
INSERT INTO Customer(UserID, Phone)
SELECT
    UserID,
    '09' || LPAD(UserID::TEXT,9,'0')
FROM "User";

-- Select * from Customer
-------------------------------------------------------------------------------
-- Employee
INSERT INTO Employee
(
    UserID,
    EmployeeCode,
    Position,
    HireDate
)
SELECT
    UserID,
    'EMP' || UserID,
    CASE (UserID % 4)
        WHEN 0 THEN 'Pilot'
        WHEN 1 THEN 'CoPilot'
        WHEN 2 THEN 'CabinCrew'
        ELSE 'GroundStaff'
    END,
    CURRENT_DATE - ((random()*3000)::INT)
FROM "User"
WHERE UserID <= 2000;

-- Select * from Employee
-------------------------------------------------------------------------------
-- Admin
INSERT INTO Admin(UserID, AccessLevel)
SELECT
    UserID,
    (random()*4 + 1)::INT
FROM "User"
WHERE UserID BETWEEN 1 AND 20;

-- Select * from Admin
-------------------------------------------------------------------------------
-- Aircraft
INSERT INTO Aircraft
(
    AirlineID,
    Model,
    Capacity
)
SELECT
    (random()*49 + 1)::INT,
    'Aircraft_' || gs,
    200
FROM generate_series(1,500) gs;

-- Select * from Aircraft
-------------------------------------------------------------------------------
-- Flight
INSERT INTO Flight
(
    AirlineID,
    AircraftID,
    OriginAirportID,
    DestinationAirportID,
    DepartureTime,
    ArrivalTime,
    BasePrice
)
SELECT
    (random()*49 + 1)::INT,
    (random()*499 + 1)::INT,

    ((gs % 100) + 1),

    (((gs+1) % 100) + 1),

    NOW() + ((gs % 365) || ' days')::INTERVAL,

    NOW() + ((gs % 365) || ' days')::INTERVAL
         + INTERVAL '2 hours',

    (random()*10000000 + 1000000)::INT

FROM generate_series(1,5000) gs;

-- Select * from Flight
-------------------------------------------------------------------------------
-- Seat
INSERT INTO Seat
(
    FlightID,
    SeatNumber,
    Class
)
SELECT
    f.FlightID,
    s.SeatNumber,

    CASE
        WHEN s.SeatNumber <= 150 THEN 'Economy'
        WHEN s.SeatNumber <= 190 THEN 'Business'
        ELSE 'First'
    END

FROM Flight f
CROSS JOIN generate_series(1,200) AS s(SeatNumber);

-- Select * from Seat
-------------------------------------------------------------------------------
-- Coupon
INSERT INTO Coupon
(
    Code,
    DiscountPercent,
    MaxUsage,
    UsedCount,
    ExpiryDate
)
SELECT
    'CP' || LPAD(gs::TEXT,10,'0'),
    (random()*50)::INT,
    100,
    0,
    CURRENT_DATE + ((random()*365)::INT)
FROM generate_series(1,10000) gs;

-- Select * from Coupon
-------------------------------------------------------------------------------
-- Reservation 
INSERT INTO Reservation
(
    UserID,
    Status,
    ReservedAt,
    ExpiresAt,
    TotalAmount
)
SELECT
    (random()*99999 + 1)::INT,

    CASE
        WHEN random() < 0.70 THEN 'Confirmed'
        WHEN random() < 0.85 THEN 'Pending'
        WHEN random() < 0.95 THEN 'Cancelled'
        ELSE 'Expired'
    END,

    NOW() - ((random()*365)::INT || ' days')::INTERVAL,

    NOW() + INTERVAL '15 minutes',

    (random()*10000000 + 500000)::INT

FROM generate_series(1,500000);

-- Select * from Reservation
-------------------------------------------------------------------------------
-- Reservation Seat
INSERT INTO ReservationSeat
(
    ReservationID,
    FlightID,
    SeatNumber,
    Price
)
SELECT
    r.ReservationID,
    s.FlightID,
    s.SeatNumber,
    (random()*10000000 + 500000)::INT
FROM Reservation r
JOIN (
    SELECT
        FlightID,
        SeatNumber,
        ROW_NUMBER() OVER (ORDER BY FlightID, SeatNumber) AS rn
    FROM Seat
) s
ON s.rn = r.ReservationID
WHERE r.ReservationID <= 500000;

-- Select * from ReservationSeat
-------------------------------------------------------------------------------
-- Reservation Coupon
INSERT INTO ReservationCoupon
(
    ReservationID,
    CouponID,
    AppliedDiscount
)
SELECT
    ReservationID,
    (random()*9999 + 1)::INT,
    (random()*50)::INT
FROM Reservation
WHERE random() < 0.20;

-- Select * from ReservationCoupon
-------------------------------------------------------------------------------
-- Payment
INSERT INTO Payment
(
    ReservationID,
    Amount,
    Status
)
SELECT
    ReservationID,
    TotalAmount,

    CASE
        WHEN random() < 0.90 THEN 'Success'
        WHEN random() < 0.95 THEN 'Pending'
        ELSE 'Failed'
    END

FROM Reservation;

-- Select * from Payment
-------------------------------------------------------------------------------
-- Flight Crew
INSERT INTO FlightCrew
(
    FlightID,
    UserID,
    RoleOnFlight
)
SELECT
    (random()*4999 + 1)::INT,
    UserID,

    CASE
        WHEN Position='Pilot' THEN 'Pilot'
        WHEN Position='CoPilot' THEN 'CoPilot'
        ELSE 'CabinCrew'
    END

FROM Employee
WHERE Position <> 'GroundStaff';

-- Select * from FlightCrew
-------------------------------------------------------------------------------
-- Transaction Log
INSERT INTO TransactionLog
(
    ReservationID,
    Action
)
SELECT
    (random()*499999 + 1)::INT,

    CASE
        WHEN random() < 0.5
            THEN 'Reservation Created'
        ELSE
            'Payment Processed'
    END

FROM generate_series(1,1000000);

-- Select * from TransactionLog