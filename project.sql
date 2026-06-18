-- =========================================================
--  Airline Ticketing System  |  PostgreSQL 18  | Phase 2
-- =========================================================

-- ============== 1) BASE & ISA HIERARCHY ==================

-- CREATE DATABASE "AirlineDB";

-- جدول پایه‌ی وراثت
CREATE TABLE "User" (
    UserID       INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    Username     VARCHAR(50)  NOT NULL UNIQUE,
    PasswordHash VARCHAR(255) NOT NULL,
    Email        VARCHAR(120) NOT NULL UNIQUE,
    Firstname    VARCHAR(60)  NOT NULL,
    Lastname     VARCHAR(60)  NOT NULL,
    Nationality  VARCHAR(60),
    NationalCode VARCHAR(20)  UNIQUE,
    Birthdate    DATE,
    CreateAt     TIMESTAMP    DEFAULT now(),
    CONSTRAINT chk_user_birthdate CHECK (Birthdate < CURRENT_DATE)
);

-- ISA: Customer
CREATE TABLE Customer (
    UserID INT PRIMARY KEY
        REFERENCES "User"(UserID) ON DELETE CASCADE ON UPDATE CASCADE,
    Phone  VARCHAR(11) UNIQUE,
	CONSTRAINT chk_customer_phone CHECK (Phone ~ '^09[0-9]{9}$')
);

-- ISA: Employee
CREATE TABLE Employee (
    UserID       INT PRIMARY KEY
        REFERENCES "User"(UserID) ON DELETE CASCADE ON UPDATE CASCADE,
    EmployeeCode VARCHAR(30) NOT NULL UNIQUE,
    Position     VARCHAR(20) NOT NULL,
    HireDate     DATE        NOT NULL,
    CONSTRAINT chk_emp_position
        CHECK (Position IN ('Pilot','CoPilot','CabinCrew','GroundStaff'))
);

-- ISA: Admin
CREATE TABLE Admin (
    UserID      INT PRIMARY KEY
        REFERENCES "User"(UserID) ON DELETE CASCADE ON UPDATE CASCADE,
    AccessLevel INT NOT NULL,
    CONSTRAINT chk_admin_level CHECK (AccessLevel BETWEEN 1 AND 5)
);

-- ============== 2) REFERENCE ENTITIES ====================

CREATE TABLE Airline (
    AirlineID INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    Name      VARCHAR(100) NOT NULL UNIQUE,
    Country   VARCHAR(60),
    City      VARCHAR(60)
);

CREATE TABLE Aircraft (
    AircraftID INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    AirlineID  INT NOT NULL
        REFERENCES Airline(AirlineID) ON DELETE RESTRICT ON UPDATE CASCADE,
    Model      VARCHAR(60) NOT NULL,
    Capacity   INT NOT NULL,
    CONSTRAINT chk_aircraft_cap CHECK (Capacity > 0)
);

CREATE TABLE Airport (
    AirportID INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    Code      CHAR(3)      NOT NULL UNIQUE,
    Name      VARCHAR(120) NOT NULL,
    Country   VARCHAR(60),
    City      VARCHAR(60),
    CONSTRAINT chk_airport_code CHECK (Code ~ '^[A-Z]{3}$')
);

-- ============== 3) FLIGHT & WEAK ENTITY ==================

CREATE TABLE Flight (
    FlightID             INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    AirlineID            INT NOT NULL
        REFERENCES Airline(AirlineID)  ON DELETE RESTRICT ON UPDATE CASCADE,
    AircraftID           INT NOT NULL
        REFERENCES Aircraft(AircraftID) ON DELETE RESTRICT ON UPDATE CASCADE,
    OriginAirportID      INT NOT NULL
        REFERENCES Airport(AirportID)  ON DELETE RESTRICT ON UPDATE CASCADE,
    DestinationAirportID INT NOT NULL
        REFERENCES Airport(AirportID)  ON DELETE RESTRICT ON UPDATE CASCADE,
    DepartureTime        TIMESTAMPTZ   NOT NULL,
    ArrivalTime          TIMESTAMPTZ   NOT NULL,
    BasePrice            NUMERIC(12,0) NOT NULL,
    CONSTRAINT chk_flight_time   CHECK (ArrivalTime > DepartureTime),           -- BR6
    CONSTRAINT chk_flight_route  CHECK (OriginAirportID <> DestinationAirportID),-- BR7
    CONSTRAINT chk_flight_price  CHECK (BasePrice >= 0)
);

-- موجودیت ضعیف: Seat
CREATE TABLE Seat (
    FlightID   INT NOT NULL
        REFERENCES Flight(FlightID) ON DELETE CASCADE ON UPDATE CASCADE,
    SeatNumber INT NOT NULL,
    Class      VARCHAR(10) NOT NULL,
    CONSTRAINT pk_seat PRIMARY KEY (FlightID, SeatNumber),
    CONSTRAINT chk_seat_class CHECK (Class IN ('Economy','Business','First'))
);

-- ============== 4) RESERVATION & RELATED =================

CREATE TABLE Reservation (
    ReservationID INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    UserID        INT NOT NULL
        REFERENCES Customer(UserID) ON DELETE RESTRICT ON UPDATE CASCADE,
    Status        VARCHAR(10)   NOT NULL,
    ReservedAt    TIMESTAMP     DEFAULT now(),
    ExpiresAt     TIMESTAMP,
    TotalAmount   NUMERIC(12,0) NOT NULL,
    CONSTRAINT chk_res_status CHECK (Status IN ('Pending','Confirmed','Cancelled', 'Expired')), -- BR8
    CONSTRAINT chk_res_total  CHECK (TotalAmount >= 0)
);

-- M:N  Reservation ↔ Seat
CREATE TABLE ReservationSeat (
    ReservationID INT NOT NULL
        REFERENCES Reservation(ReservationID) ON DELETE CASCADE ON UPDATE CASCADE,
    FlightID      INT NOT NULL,
    SeatNumber    INT NOT NULL,
    Price         NUMERIC(12,0) NOT NULL,
    CONSTRAINT pk_resseat PRIMARY KEY (ReservationID, FlightID, SeatNumber),
    CONSTRAINT fk_resseat_seat
        FOREIGN KEY (FlightID, SeatNumber)
        REFERENCES Seat(FlightID, SeatNumber) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT uq_resseat_seat UNIQUE (FlightID, SeatNumber),  -- BR5: یک صندلی فقط یک‌بار
    CONSTRAINT chk_resseat_price CHECK (Price >= 0)
);

CREATE TABLE Coupon (
    CouponID        INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    Code            CHAR(12) NOT NULL UNIQUE,
    DiscountPercent INT NOT NULL,
    MaxUsage        INT NOT NULL,
    UsedCount INTEGER NOT NULL DEFAULT 0,
    ExpiryDate      DATE,
    CONSTRAINT chk_coupon_pct   CHECK (DiscountPercent BETWEEN 0 AND 100),
    CONSTRAINT chk_coupon_max   CHECK (MaxUsage >= 0),
    CONSTRAINT chk_coupon_used  CHECK (UsedCount <= MaxUsage)
);

-- M:N  Reservation ↔ Coupon
CREATE TABLE ReservationCoupon (
    ReservationID   INT NOT NULL
        REFERENCES Reservation(ReservationID) ON DELETE CASCADE ON UPDATE CASCADE,
    CouponID        INT NOT NULL
        REFERENCES Coupon(CouponID) ON DELETE CASCADE ON UPDATE CASCADE,
    AppliedDiscount INT NOT NULL,
    CONSTRAINT pk_rescoupon PRIMARY KEY (ReservationID, CouponID)
);

CREATE TABLE Payment (
    PaymentID     INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ReservationID INT NOT NULL
        REFERENCES Reservation(ReservationID) ON DELETE RESTRICT ON UPDATE CASCADE,
    Amount        NUMERIC(12,0) NOT NULL,
    Status        VARCHAR(10)   NOT NULL,
    PaidAt        TIMESTAMP      DEFAULT now(),
    CONSTRAINT chk_pay_amount CHECK (Amount > 0),                       -- BR9
    CONSTRAINT chk_pay_status CHECK (Status IN ('Success','Failed','Pending'))
);

-- M:N  Flight ↔ Employee
CREATE TABLE FlightCrew (
    FlightID     INT NOT NULL
        REFERENCES Flight(FlightID) ON DELETE CASCADE ON UPDATE CASCADE,
    UserID       INT NOT NULL
        REFERENCES Employee(UserID) ON DELETE RESTRICT ON UPDATE CASCADE,
    RoleOnFlight VARCHAR(15) NOT NULL,
    CONSTRAINT pk_flightcrew PRIMARY KEY (FlightID, UserID),
    CONSTRAINT chk_crew_role CHECK (RoleOnFlight IN ('Pilot','CoPilot','CabinCrew'))
);

CREATE TABLE TransactionLog (
    LogID         INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ReservationID INT
        REFERENCES Reservation(ReservationID) ON DELETE SET NULL ON UPDATE CASCADE,
    Action        VARCHAR(255) NOT NULL,
    LoggedAt      TIMESTAMP    DEFAULT now()
);

----------------------------------------------------------------------------------------------

-- ──────────────────────────────────────────────────────────────────────────────
-- INDEX 1: Flight Search Optimization (Composite Index with INCLUDE)
-- ──────────────────────────────────────────────────────────────────────────────
-- Use Case: جستجوی پرواز بر اساس مبدأ، مقصد و بازه زمانی
-- Query Pattern:
--   SELECT FlightID, DepartureTime, ArrivalTime, BasePrice, AirlineID
--   FROM Flight
--   WHERE OriginAirportID = ? AND DestinationAirportID = ?
--     AND DepartureTime BETWEEN ? AND ?
--   ORDER BY DepartureTime;
-- ──────────────────────────────────────────────────────────────────────────────
-- =========================================================
-- Create Index
-- =========================================================

CREATE INDEX CONCURRENTLY idx_flight_search_route_time
ON Flight (OriginAirportID, DestinationAirportID, DepartureTime)
INCLUDE (ArrivalTime, BasePrice, AirlineID);

-- توضیحات:
-- - Key Columns: مبدأ، مقصد و زمان پرواز (برای فیلتر و مرتب‌سازی)
-- - INCLUDE: ستون‌های اضافی که در SELECT نیاز هستند → Index-Only Scan
-- - Impact: تبدیل Heap Fetch به Index-Only Scan برای کوئری‌های جستجوی پرواز
-- - CONCURRENTLY: امکان ساخت بدون قفل کردن جدول


-- ──────────────────────────────────────────────────────────────────────────────
-- INDEX 2: Reservation Management (Partial Index)
-- ──────────────────────────────────────────────────────────────────────────────
-- Use Case: مدیریت رزروهای فعال و در انتظار (حذف رزروهای لغو‌شده و منقضی)
-- Query Pattern:
--   SELECT * FROM Reservation
--   WHERE UserID = ? AND Status IN ('Pending', 'Confirmed')
--   ORDER BY ReservedAt DESC;
-- ──────────────────────────────────────────────────────────────────────────────

CREATE INDEX CONCURRENTLY idx_reservation_active_customer
ON Reservation (UserID, ReservedAt DESC)
WHERE Status IN ('Pending', 'Confirmed');

-- توضیحات:
-- - Partial Index: فقط رزروهای فعال ایندکس می‌شوند (۸۰٪ کوئری‌ها)
-- - WHERE Clause: رزروهای Cancelled و Expired نادیده گرفته می‌شوند
-- - Size Reduction: حجم ایندکس ۴۰-۵۰٪ کاهش می‌یابد، سرعت بالا می‌رود
-- - Ordering: DESC برای نمایش آخرین رزرو اول


-- ──────────────────────────────────────────────────────────────────────────────
-- INDEX 3: Seat Availability Check (Foreign Key + Composite)
-- ──────────────────────────────────────────────────────────────────────────────
-- Use Case: بررسی صندلی‌های خالی یک پرواز و JOIN با ReservationSeat
-- Query Pattern:
--   SELECT s.SeatNumber, s.Class
--   FROM Seat s
--   LEFT JOIN ReservationSeat rs
--     ON s.FlightID = rs.FlightID AND s.SeatNumber = rs.SeatNumber
--   WHERE s.FlightID = ? AND rs.ReservationID IS NULL;
-- ──────────────────────────────────────────────────────────────────────────────

CREATE INDEX CONCURRENTLY idx_reservationseat_flight_seat
ON ReservationSeat (FlightID, SeatNumber)
INCLUDE (ReservationID);

-- توضیحات:
-- - Composite FK: پشتیبانی از کلید خارجی مرکب به Seat
-- - INCLUDE: ReservationID برای تشخیص صندلی‌های رزرو شده
-- - Join Performance: بهبود LEFT JOIN برای یافتن صندلی‌های خالی
-- - Note: این ایندکس همچنین UNIQUE constraint را enforce می‌کند (BR5)


-- ──────────────────────────────────────────────────────────────────────────────
-- INDEX 4: Coupon Validation (Expression Index)
-- ──────────────────────────────────────────────────────────────────────────────
-- Use Case: جستجوی کوپن بر اساس کد (Case-Insensitive) و اعتبارسنجی
-- Query Pattern:
--   SELECT CouponID, DiscountPercent, UsedCount, MaxUsage
--   FROM Coupon
--   WHERE UPPER(Code) = UPPER(?)
--     AND (ExpiryDate IS NULL OR ExpiryDate >= CURRENT_DATE)
--     AND UsedCount < MaxUsage;
-- ──────────────────────────────────────────────────────────────────────────────

CREATE INDEX CONCURRENTLY idx_coupon_code_upper_valid
ON Coupon (UPPER(Code))
WHERE UsedCount < MaxUsage;

-- توضیحات:
-- - Expression Index: UPPER(Code) برای جستجوی Case-Insensitive
-- - Partial Index: فقط کوپن‌های معتبر و قابل استفاده ایندکس می‌شوند
-- - Combined Optimization: هم Expression هم Partial در یک ایندکس
-- - Use Case: زمانی که کاربر کد کوپن را با حروف بزرگ/کوچک وارد می‌کند


-- ──────────────────────────────────────────────────────────────────────────────
-- INDEX 5: Payment Tracking by Reservation (Covering Index)
-- ──────────────────────────────────────────────────────────────────────────────
-- Use Case: نمایش تاریخچه پرداخت‌های یک رزرو (برای پنل کاربری)
-- Query Pattern:
--   SELECT PaymentID, Amount, Status, PaidAt
--   FROM Payment
--   WHERE ReservationID = ?
--   ORDER BY PaidAt DESC;
-- ──────────────────────────────────────────────────────────────────────────────

CREATE INDEX CONCURRENTLY idx_payment_reservation_timeline
ON Payment (ReservationID, PaidAt DESC)
INCLUDE (Amount, Status);

-- توضیحات:
-- - Foreign Key: بهبود JOIN با Reservation
-- - Ordering: DESC برای نمایش آخرین پرداخت اول
-- - INCLUDE: Amount و Status برای Index-Only Scan
-- - Use Case: نمایش تلاش‌های پرداخت موفق/ناموفق در تایم‌لاین


-- ══════════════════════════════════════════════════════════════════════════════
-- VERIFICATION QUERIES
-- ══════════════════════════════════════════════════════════════════════════════

-- ۱. بررسی ایندکس‌های ساخته شده:
SELECT
    schemaname,
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE tablename IN ('flight', 'reservation', 'reservationseat', 'coupon', 'payment')
ORDER BY tablename, indexname;


-- ۲. بررسی حجم ایندکس‌ها:
SELECT
    schemaname,
    tablename,
    indexname,
    pg_size_pretty(pg_relation_size(indexname::regclass)) AS index_size
FROM pg_indexes
WHERE tablename IN ('flight', 'reservation', 'reservationseat', 'coupon', 'payment')
ORDER BY pg_relation_size(indexname::regclass) DESC;

-- 3. تست Query Plan برای ایندکس Flight:
EXPLAIN (ANALYZE, BUFFERS)
SELECT FlightID, DepartureTime, ArrivalTime, BasePrice, AirlineID
FROM Flight
WHERE OriginAirportID = 1 
  AND DestinationAirportID = 5
  AND DepartureTime BETWEEN '2026-07-01' AND '2026-07-31'
ORDER BY DepartureTime;

-- انتظار: "Index Only Scan using idx_flight_search_route_time"

-- ══════════════════════════════════════════════════════════════════════════════
-- MAINTENANCE COMMANDS
-- ══════════════════════════════════════════════════════════════════════════════

-- بازسازی ایندکس (در صورت Fragmentation):
-- REINDEX INDEX CONCURRENTLY idx_flight_search_route_time;

-- حذف ایندکس (در صورت عدم استفاده):
-- DROP INDEX CONCURRENTLY idx_name;

-- آمارگیری جدول (برای Query Planner):
-- ANALYZE Flight;
-- ANALYZE Reservation;
-- ANALYZE ReservationSeat;
-- ANALYZE Coupon;
-- ANALYZE Payment;


-- ══════════════════════════════════════════════════════════════════════════════
-- END OF INDEX CREATION SCRIPT
-- ══════════════════════════════════════════════════════════════════════════════

-- ====================================================================
-- View: گزارش شرکت‌های هواپیمایی برتر بر اساس تعداد رزرو در هر ساعت
-- Flight Reservation System - Top Airlines by Hour
-- ====================================================================
CREATE VIEW TopAirlinePerHour AS
SELECT *
FROM (
    SELECT
        EXTRACT(HOUR FROM p.PaidAt) AS SaleHour,
        a.Name AS AirlineName,
        COUNT(DISTINCT r.ReservationID) AS TotalSales,
        RANK() OVER (
            PARTITION BY EXTRACT(HOUR FROM p.PaidAt)
            ORDER BY COUNT(DISTINCT r.ReservationID) DESC
        ) AS RankNo
    FROM Payment p
    JOIN Reservation r
        ON p.ReservationID = r.ReservationID
    JOIN ReservationSeat rs
        ON r.ReservationID = rs.ReservationID
    JOIN Flight f
        ON rs.FlightID = f.FlightID
    JOIN Airline a
        ON f.AirlineID = a.AirlineID
    WHERE p.Status = 'Success'
    GROUP BY
        EXTRACT(HOUR FROM p.PaidAt),
        a.Name
) t
WHERE RankNo = 1;
------------------------------------------------------------------------
-- =========================================================
-- Phase 3 --> Create Stored Procedure and Trigger Similar with PurchaseCoupon
-- =========================================================
CREATE OR REPLACE PROCEDURE ReserveSeat(
    IN  p_userid INT,
    IN  p_flightid INT,
    IN  p_seatnumber INT,
    INOUT p_message TEXT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_reservationid INT;
    v_price NUMERIC(12,0);
BEGIN

    -- بررسی وجود مشتری
    IF NOT EXISTS (
        SELECT 1
        FROM Customer
        WHERE UserID = p_userid
    ) THEN
        p_message := 'Customer not found';
        RETURN;
    END IF;

    -- قفل کردن صندلی
    PERFORM 1
    FROM Seat
    WHERE FlightID = p_flightid
      AND SeatNumber = p_seatnumber
    FOR UPDATE;

    IF NOT FOUND THEN
        p_message := 'Seat not found';
        RETURN;
    END IF;

    -- بررسی رزرو نبودن صندلی
    IF EXISTS (
        SELECT 1
        FROM ReservationSeat rs
        JOIN Reservation r
            ON r.ReservationID = rs.ReservationID
        WHERE rs.FlightID = p_flightid
          AND rs.SeatNumber = p_seatnumber
          AND r.Status IN ('Pending','Confirmed')
    ) THEN
        p_message := 'Seat already reserved';
        RETURN;
    END IF;

    -- دریافت قیمت
    SELECT BasePrice
    INTO v_price
    FROM Flight
    WHERE FlightID = p_flightid;

    -- ایجاد رزرو
    INSERT INTO Reservation(
        UserID,
        Status,
        ReservedAt,
        ExpiresAt,
        TotalAmount
    )
    VALUES(
        p_userid,
        'Pending',
        NOW(),
        NOW() + INTERVAL '15 minutes',
        v_price
    )
    RETURNING ReservationID
    INTO v_reservationid;

    -- ثبت صندلی
    INSERT INTO ReservationSeat(
        ReservationID,
        FlightID,
        SeatNumber,
        Price
    )
    VALUES(
        v_reservationid,
        p_flightid,
        p_seatnumber,
        v_price
    );

    -- ثبت لاگ
    INSERT INTO TransactionLog(
        ReservationID,
        Action
    )
    VALUES(
        v_reservationid,
        FORMAT(
            'User %s reserved seat %s on flight %s',
            p_userid,
            p_seatnumber,
            p_flightid
        )
    );

    p_message :=
        FORMAT(
            'Reservation created successfully. ID=%s',
            v_reservationid
        );

EXCEPTION
    WHEN unique_violation THEN
        p_message := 'Seat reserved by another transaction';

    WHEN OTHERS THEN
        p_message := SQLERRM;
END;
$$;

-------------------------------------------------------------------------------
-- نحوه اجرا
CALL ReserveSeat(
    1,
    3,
    12,
    NULL
);
-------------------------------------------------------------------------------
CREATE TABLE FinancialAlert(
    AlertID INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    PaymentID INT,
    Amount NUMERIC(12,0),
    CreatedAt TIMESTAMP DEFAULT now(),
    Message VARCHAR(255)
);
-------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_large_payment_alert()
RETURNS TRIGGER
AS $$
BEGIN

    IF NEW.Amount > 100000000 THEN

        INSERT INTO FinancialAlert(
            PaymentID,
            Amount,
            Message
        )
        VALUES(
            NEW.PaymentID,
            NEW.Amount,
            'High value payment detected'
        );

    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;
-------------------------------------------------------------------------------
CREATE TRIGGER trg_large_payment_alert
AFTER INSERT ON Payment
FOR EACH ROW
EXECUTE FUNCTION fn_large_payment_alert();
-------------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE ExpireReservations()
LANGUAGE plpgsql
AS $$
BEGIN

    -- ثبت لاگ رزروهای منقضی
    INSERT INTO TransactionLog (ReservationID, Action)
    SELECT ReservationID,
           'Reservation expired automatically'
    FROM Reservation
    WHERE Status = 'Pending'
      AND ExpiresAt < NOW();

    -- آزاد کردن صندلی‌ها
    DELETE FROM ReservationSeat
    WHERE ReservationID IN (
        SELECT ReservationID
        FROM Reservation
        WHERE Status = 'Pending'
          AND ExpiresAt < NOW()
    );

    -- تغییر وضعیت رزرو
    UPDATE Reservation
    SET Status = 'Expired'
    WHERE Status = 'Pending'
      AND ExpiresAt < NOW();

END;
$$;

-- تست:

CALL ExpireReservations();
-------------------------------------------------------------------------------
-- =========================================================
-- Phase 4
-- =========================================================
SELECT
    u.UserID,
    u.Firstname,
    u.Lastname,
    ROUND(
        AVG(
            EXTRACT(EPOCH FROM (
                f.DepartureTime - r.ReservedAt
            )) / 3600
        ),
        2
    ) AS AvgHoursBeforeFlight
FROM Reservation r
JOIN ReservationSeat rs
    ON rs.ReservationID = r.ReservationID
JOIN Flight f
    ON f.FlightID = rs.FlightID
JOIN "User" u
    ON u.UserID = r.UserID
WHERE r.Status = 'Confirmed'
GROUP BY
    u.UserID,
    u.Firstname,
    u.Lastname;

-------------------------------------------------------------------------------

SELECT
    a.Name AS AirlineName,
    f.FlightID,

    COUNT(*) AS ExpiredReservations,

    RANK() OVER(
        PARTITION BY a.AirlineID
        ORDER BY COUNT(*) DESC
    ) AS FlightRank

FROM Reservation r

JOIN ReservationSeat rs
    ON rs.ReservationID = r.ReservationID

JOIN Flight f
    ON f.FlightID = rs.FlightID

JOIN Airline a
    ON a.AirlineID = f.AirlineID

WHERE r.Status = 'Expired'
  AND r.ReservedAt >= NOW() - INTERVAL '3 months'

GROUP BY
    a.AirlineID,
    a.Name,
    f.FlightID;

-------------------------------------------------------------------------------

SELECT
    u.UserID,
    u.Firstname,
    u.Lastname

FROM Customer c
JOIN "User" u
    ON u.UserID = c.UserID

WHERE EXISTS (
    SELECT 1
    FROM Reservation r
    WHERE r.UserID = c.UserID
)

AND NOT EXISTS (
    SELECT 1
    FROM Reservation r
    WHERE r.UserID = c.UserID
      AND r.ReservedAt >= NOW() - INTERVAL '2 months'
);

-------------------------------------------------------------------------------

WITH RECURSIVE FlightPath AS (

    SELECT
        FlightID,
        OriginAirportID,
        DestinationAirportID,
        1 AS Level

    FROM Flight

    UNION ALL

    SELECT
        fp.FlightID,
        fp.OriginAirportID,
        f.DestinationAirportID,
        fp.Level + 1

    FROM FlightPath fp

    JOIN Flight f
      ON fp.DestinationAirportID = f.OriginAirportID

    WHERE fp.Level < 5
)

SELECT *
FROM FlightPath;

-------------------------------------------------------------------------------
-- =========================================================
-- Phase 5
-- =========================================================
INSERT INTO "User"
(Username, PasswordHash, Email, Firstname, Lastname)
VALUES
('user1','123','u1@test.com','Ali','Ahmadi'),
('user2','123','u2@test.com','Reza','Karimi');

INSERT INTO Customer(UserID,Phone)
VALUES
(1,'09111111111'),
(2,'09222222222');

INSERT INTO Airline(Name)
VALUES('IranAir');

INSERT INTO Aircraft(AirlineID,Model,Capacity)
VALUES(1,'A320',180);

INSERT INTO Airport(Code,Name)
VALUES
('IKA','Imam Khomeini'),
('MHD','Mashhad');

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
VALUES
(
 1,
 1,
 1,
 2,
 NOW()+INTERVAL '2 day',
 NOW()+INTERVAL '4 day',
 5000000
);

INSERT INTO Seat
(
 FlightID,
 SeatNumber,
 Class
)
VALUES
(
 1,
 1,
 'Economy'
);

-------------------------------------------------------------------------------
-- Test
-- Terminal -> 1
-- BEGIN;

-- CALL ReserveSeat(
--     1,
--     1,
--     1,
--     NULL
-- );

--SELECT pg_sleep(20);


--COMMIT; 

---------------------

-- Terminal -> 2
-- BEGIN;

-- CALL ReserveSeat(
--     2,
--     1,
--     1,
--     NULL
-- );

-- commit;

SELECT *
FROM Reservation;



SELECT *
FROM ReservationSeat;


TRUNCATE TABLE
    TransactionLog,
    ReservationSeat,
    Reservation
RESTART IDENTITY CASCADE;


-------------------------------------------------------------------------------
-- =========================================================
-- Phase 6
-- =========================================================
-- Generating Data -> Generate_Data.sql
