-- =========================================================================
-- CityGrid Municipal Management System — Production Normalized Schema
-- Highest Normal Form Achieved: Boyce-Codd Normal Form (BCNF)
-- Compatible with MySQL 8.0+ (Matches Phase 3 Submission)
-- =========================================================================

-- STEP 0: Create and select database
CREATE DATABASE IF NOT EXISTS citygrid_phase3;
USE citygrid_phase3;

-- =========================================================================
-- DROP TABLES in reverse dependency order (safe re-run)
-- =========================================================================

DROP TABLE IF EXISTS STATUS_HISTORY;
DROP TABLE IF EXISTS DEPARTMENT_CATEGORY;
DROP TABLE IF EXISTS RESOURCE_ALLOCATION;
DROP TABLE IF EXISTS RESOURCE;
DROP TABLE IF EXISTS WORK_ORDER_ASSIGNMENT;
DROP TABLE IF EXISTS WORK_ORDER;
DROP TABLE IF EXISTS REQUEST_KEYWORD;
DROP TABLE IF EXISTS SERVICE_REQUEST;
DROP TABLE IF EXISTS ISSUE_EVIDENCE;
DROP TABLE IF EXISTS SERVICE_ISSUE;
DROP TABLE IF EXISTS EMPLOYEE;
DROP TABLE IF EXISTS DEPARTMENT;
DROP TABLE IF EXISTS SERVICE_CATEGORY;
DROP TABLE IF EXISTS CITIZEN;
DROP TABLE IF EXISTS LOCATION;
DROP TABLE IF EXISTS POSTAL_ZONE;
SET FOREIGN_KEY_CHECKS = 1;

-- =========================================================================
-- STEP 1: CREATE ALL 16 NORMALIZED TABLES (BCNF)
-- Creation order follows foreign key dependency chain
-- =========================================================================

-- Table 1: POSTAL_ZONE
-- Purpose: Eliminates transitive dependency Address_Postal_Code -> City (3NF fix)
CREATE TABLE POSTAL_ZONE (
    Postal_Code VARCHAR(10) NOT NULL,
    City        VARCHAR(50) NOT NULL,
    PRIMARY KEY (Postal_Code)
) ENGINE = InnoDB;

-- Table 2: LOCATION
-- Purpose: Stores atomic geographic coordinates; references POSTAL_ZONE
CREATE TABLE LOCATION (
    Location_ID         INT          NOT NULL,
    Street              VARCHAR(100) NOT NULL,
    Locality            VARCHAR(100) NOT NULL,
    Postal_Code         VARCHAR(10)  NOT NULL,
    Administrative_Zone VARCHAR(50)  NOT NULL,
    Latitude            DECIMAL(9,6) NOT NULL,
    Longitude           DECIMAL(9,6) NOT NULL,
    PRIMARY KEY (Location_ID),
    CONSTRAINT fk_location_postal
        FOREIGN KEY (Postal_Code) REFERENCES POSTAL_ZONE(Postal_Code)
        ON UPDATE CASCADE
) ENGINE = InnoDB;

-- Table 3: CITIZEN
-- Purpose: Stores registered citizen accounts; Email is alternate candidate key
CREATE TABLE CITIZEN (
    Citizen_ID        INT          NOT NULL,
    Name              VARCHAR(100) NOT NULL,
    Email             VARCHAR(100) NOT NULL,
    Phone             VARCHAR(15)  NOT NULL,
    Registration_Date DATE         NOT NULL,
    Account_Status    VARCHAR(20)  NOT NULL DEFAULT 'Active',
    PRIMARY KEY (Citizen_ID),
    UNIQUE KEY uq_citizen_email (Email),
    CONSTRAINT chk_citizen_status
        CHECK (Account_Status IN ('Active', 'Suspended', 'Closed'))
) ENGINE = InnoDB;

-- Table 4: SERVICE_CATEGORY
-- Purpose: Civic issue taxonomy; Category_Name is alternate candidate key
CREATE TABLE SERVICE_CATEGORY (
    Category_ID      INT         NOT NULL,
    Category_Name    VARCHAR(50) NOT NULL,
    Description      TEXT,
    Default_Priority VARCHAR(10) NOT NULL DEFAULT 'Medium',
    PRIMARY KEY (Category_ID),
    UNIQUE KEY uq_category_name (Category_Name),
    CONSTRAINT chk_default_priority
        CHECK (Default_Priority IN ('Low', 'Medium', 'High', 'Urgent'))
) ENGINE = InnoDB;

-- Table 5: DEPARTMENT
-- Purpose: Municipal agencies directory; Department_Name is alternate candidate key
CREATE TABLE DEPARTMENT (
    Department_ID     INT          NOT NULL,
    Department_Name   VARCHAR(100) NOT NULL,
    Contact_Number    VARCHAR(15)  NOT NULL,
    Office_Location   VARCHAR(100) NOT NULL,
    Department_Status VARCHAR(20)  NOT NULL DEFAULT 'Active',
    PRIMARY KEY (Department_ID),
    UNIQUE KEY uq_dept_name (Department_Name),
    CONSTRAINT chk_dept_status
        CHECK (Department_Status IN ('Active', 'Inactive'))
) ENGINE = InnoDB;

-- Table 6: EMPLOYEE
-- Purpose: Municipal staff directory; belongs to exactly one department (BR20)
CREATE TABLE EMPLOYEE (
    Employee_ID     INT          NOT NULL,
    Department_ID   INT          NOT NULL,
    Name            VARCHAR(100) NOT NULL,
    Designation     VARCHAR(50)  NOT NULL,
    Phone           VARCHAR(15)  NOT NULL,
    Hire_Date       DATE         NOT NULL,
    Employee_Status VARCHAR(20)  NOT NULL DEFAULT 'Active',
    PRIMARY KEY (Employee_ID),
    CONSTRAINT chk_emp_status
        CHECK (Employee_Status IN ('Active', 'On Leave', 'Inactive')),
    CONSTRAINT fk_emp_dept
        FOREIGN KEY (Department_ID) REFERENCES DEPARTMENT(Department_ID)
        ON UPDATE CASCADE
) ENGINE = InnoDB;

-- Table 7: SERVICE_ISSUE
-- Purpose: Verified real-world civic ground problem registry
CREATE TABLE SERVICE_ISSUE (
    Issue_ID          INT         NOT NULL,
    Issue_Description TEXT        NOT NULL,
    Identified_Date   DATE        NOT NULL,
    Issue_Status      VARCHAR(20) NOT NULL DEFAULT 'Identified',
    Verified_Date     DATE,
    Resolution_Date   DATE,
    PRIMARY KEY (Issue_ID),
    CONSTRAINT chk_issue_status
        CHECK (Issue_Status IN ('Identified', 'Investigating', 'In Progress', 'Resolved', 'Closed'))
) ENGINE = InnoDB;

-- Table 8: ISSUE_EVIDENCE
-- Purpose: Weak entity - inspection photos and lab reports for a ServiceIssue
-- Composite PK: (Issue_ID, Evidence_No); CASCADE DELETE from parent ServiceIssue
CREATE TABLE ISSUE_EVIDENCE (
    Issue_ID       INT          NOT NULL,
    Evidence_No    INT          NOT NULL,
    Evidence_Type  VARCHAR(50)  NOT NULL,
    Submitted_Date DATE         NOT NULL,
    Description    TEXT,
    File_Reference VARCHAR(255) NOT NULL,
    PRIMARY KEY (Issue_ID, Evidence_No),
    CONSTRAINT chk_evidence_type
        CHECK (Evidence_Type IN ('Photo', 'Video', 'Inspection Report', 'Lab Test')),
    CONSTRAINT fk_evidence_issue
        FOREIGN KEY (Issue_ID) REFERENCES SERVICE_ISSUE(Issue_ID)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB;

-- Table 9: SERVICE_REQUEST
-- Purpose: Citizen complaint intake; links citizen, location, category, issue
CREATE TABLE SERVICE_REQUEST (
    Request_ID      INT         NOT NULL,
    Citizen_ID      INT         NOT NULL,
    Location_ID     INT         NOT NULL,
    Category_ID     INT         NOT NULL,
    Issue_ID        INT, -- nullable: request may be pending verification
    Request_Date    DATE        NOT NULL,
    Description     TEXT        NOT NULL,
    Priority        VARCHAR(10) NOT NULL DEFAULT 'Medium',
    Current_Status  VARCHAR(20) NOT NULL DEFAULT 'Submitted',
    Resolution_Date DATE,
    PRIMARY KEY (Request_ID),
    CONSTRAINT chk_request_priority
        CHECK (Priority IN ('Low', 'Medium', 'High', 'Urgent')),
    CONSTRAINT chk_request_status
        CHECK (Current_Status IN ('Submitted', 'Verified', 'Assigned', 'In Progress', 'Resolved', 'Rejected')),
    CONSTRAINT fk_request_citizen
        FOREIGN KEY (Citizen_ID) REFERENCES CITIZEN(Citizen_ID)
        ON UPDATE CASCADE,
    CONSTRAINT fk_request_location
        FOREIGN KEY (Location_ID) REFERENCES LOCATION(Location_ID)
        ON UPDATE CASCADE,
    CONSTRAINT fk_request_category
        FOREIGN KEY (Category_ID) REFERENCES SERVICE_CATEGORY(Category_ID)
        ON UPDATE CASCADE,
    CONSTRAINT fk_request_issue
        FOREIGN KEY (Issue_ID) REFERENCES SERVICE_ISSUE(Issue_ID)
        ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE = InnoDB;

-- Table 10: REQUEST_KEYWORD
-- Purpose: Decomposes multivalued Reported_Keywords attribute to satisfy 1NF
CREATE TABLE REQUEST_KEYWORD (
    Request_ID INT         NOT NULL,
    Keyword    VARCHAR(50) NOT NULL,
    PRIMARY KEY (Request_ID, Keyword),
    CONSTRAINT fk_keyword_request
        FOREIGN KEY (Request_ID) REFERENCES SERVICE_REQUEST(Request_ID)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB;

-- Table 11: WORK_ORDER
-- Purpose: Field maintenance jobs; each order addresses 1 issue, 1 department (BR23, BR24)
CREATE TABLE WORK_ORDER (
    WorkOrder_ID     INT         NOT NULL,
    Issue_ID         INT         NOT NULL,
    Department_ID    INT         NOT NULL,
    Creation_Date    DATE        NOT NULL,
    Scheduled_Date   DATE        NOT NULL,
    Completion_Date  DATE,
    Work_Status      VARCHAR(20) NOT NULL DEFAULT 'Planned',
    Work_Description TEXT        NOT NULL,
    PRIMARY KEY (WorkOrder_ID),
    CONSTRAINT chk_work_status
        CHECK (Work_Status IN ('Planned', 'Assigned', 'In Progress', 'Completed', 'Cancelled')),
    CONSTRAINT fk_workorder_issue
        FOREIGN KEY (Issue_ID) REFERENCES SERVICE_ISSUE(Issue_ID)
        ON UPDATE CASCADE,
    CONSTRAINT fk_workorder_dept
        FOREIGN KEY (Department_ID) REFERENCES DEPARTMENT(Department_ID)
        ON UPDATE CASCADE
) ENGINE = InnoDB;

-- Table 12: WORK_ORDER_ASSIGNMENT
-- Purpose: Associative entity resolving M:N Employee-WorkOrder (BR25, BR26)
-- Alternate CK: (WorkOrder_ID, Employee_ID, Assignment_Date) enforced via UNIQUE
CREATE TABLE WORK_ORDER_ASSIGNMENT (
    Assignment_ID     INT          NOT NULL,
    WorkOrder_ID      INT          NOT NULL,
    Employee_ID       INT          NOT NULL,
    Assignment_Date   DATE         NOT NULL,
    Role              VARCHAR(50)  NOT NULL,
    Assigned_Hours    DECIMAL(5,2) NOT NULL,
    Assignment_Status VARCHAR(20)  NOT NULL DEFAULT 'Assigned',
    PRIMARY KEY (Assignment_ID),
    UNIQUE KEY uq_shift (WorkOrder_ID, Employee_ID, Assignment_Date),
    CONSTRAINT chk_hours
        CHECK (Assigned_Hours >= 0),
    CONSTRAINT chk_assignment_status
        CHECK (Assignment_Status IN ('Assigned', 'Active', 'Completed', 'Cancelled')),
    CONSTRAINT fk_assign_workorder
        FOREIGN KEY (WorkOrder_ID) REFERENCES WORK_ORDER(WorkOrder_ID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_assign_employee
        FOREIGN KEY (Employee_ID) REFERENCES EMPLOYEE(Employee_ID)
        ON UPDATE CASCADE
) ENGINE = InnoDB;

-- Table 13: RESOURCE
-- Purpose: Municipal heavy machinery, equipment and vehicle inventory
CREATE TABLE RESOURCE (
    Resource_ID         INT          NOT NULL,
    Resource_Name       VARCHAR(100) NOT NULL,
    Resource_Type       VARCHAR(50)  NOT NULL,
    Availability_Status VARCHAR(20)  NOT NULL DEFAULT 'Available',
    Maintenance_Status  VARCHAR(20)  NOT NULL DEFAULT 'Operational',
    PRIMARY KEY (Resource_ID),
    CONSTRAINT chk_avail_status
        CHECK (Availability_Status IN ('Available', 'Allocated', 'Unavailable')),
    CONSTRAINT chk_maint_status
        CHECK (Maintenance_Status IN ('Operational', 'Under Maintenance'))
) ENGINE = InnoDB;

-- Table 14: RESOURCE_ALLOCATION
-- Purpose: Bridge table resolving M:N WorkOrder-Resource; prevents double-booking (BR30)
-- Alternate CK: (Resource_ID, Allocation_Start) enforced via UNIQUE
CREATE TABLE RESOURCE_ALLOCATION (
    Allocation_ID     INT         NOT NULL,
    WorkOrder_ID      INT         NOT NULL,
    Resource_ID       INT         NOT NULL,
    Allocation_Start  DATETIME    NOT NULL,
    Allocation_End    DATETIME    NOT NULL,
    Quantity_Used     INT         NOT NULL DEFAULT 1,
    Allocation_Status VARCHAR(20) NOT NULL DEFAULT 'Scheduled',
    PRIMARY KEY (Allocation_ID),
    UNIQUE KEY uq_resource_slot (Resource_ID, Allocation_Start),
    CONSTRAINT chk_quantity
        CHECK (Quantity_Used > 0),
    CONSTRAINT chk_alloc_status
        CHECK (Allocation_Status IN ('Scheduled', 'Active', 'Released', 'Cancelled')),
    CONSTRAINT fk_alloc_workorder
        FOREIGN KEY (WorkOrder_ID) REFERENCES WORK_ORDER(WorkOrder_ID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_alloc_resource
        FOREIGN KEY (Resource_ID) REFERENCES RESOURCE(Resource_ID)
        ON UPDATE CASCADE
) ENGINE = InnoDB;

-- Table 15: DEPARTMENT_CATEGORY
-- Purpose: Bridge table resolving M:N Department-Category jurisdiction (BR18, BR19)
-- Composite PK: (Department_ID, Category_ID, Effective_From)
CREATE TABLE DEPARTMENT_CATEGORY (
    Department_ID        INT         NOT NULL,
    Category_ID          INT         NOT NULL,
    Effective_From       DATE        NOT NULL,
    Responsibility_Level VARCHAR(20) NOT NULL DEFAULT 'Lead',
    Effective_To         DATE,
    PRIMARY KEY (Department_ID, Category_ID, Effective_From),
    CONSTRAINT chk_responsibility
        CHECK (Responsibility_Level IN ('Lead', 'Support', 'Oversight')),
    CONSTRAINT fk_deptcat_dept
        FOREIGN KEY (Department_ID) REFERENCES DEPARTMENT(Department_ID)
        ON UPDATE CASCADE,
    CONSTRAINT fk_deptcat_cat
        FOREIGN KEY (Category_ID) REFERENCES SERVICE_CATEGORY(Category_ID)
        ON UPDATE CASCADE
) ENGINE = InnoDB;

-- Table 16: STATUS_HISTORY
-- Purpose: Immutable audit trail for complaint lifecycle status transitions
CREATE TABLE STATUS_HISTORY (
    StatusHistory_ID INT         NOT NULL,
    Request_ID       INT         NOT NULL,
    Status           VARCHAR(20) NOT NULL,
    Changed_At       DATETIME    NOT NULL,
    Remarks          TEXT,
    Changed_By       INT         NOT NULL,
    PRIMARY KEY (StatusHistory_ID),
    CONSTRAINT fk_history_request
        FOREIGN KEY (Request_ID) REFERENCES SERVICE_REQUEST(Request_ID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_history_employee
        FOREIGN KEY (Changed_By) REFERENCES EMPLOYEE(Employee_ID)
        ON UPDATE CASCADE
) ENGINE = InnoDB;


-- =========================================================================
-- STEP 2: INSERT SAMPLE DATA (All 16 Tables — Chandigarh Smart City)
-- =========================================================================

-- 1. POSTAL_ZONE
INSERT INTO POSTAL_ZONE (Postal_Code, City) VALUES
('160017', 'Chandigarh'),
('160019', 'Chandigarh'),
('160022', 'Chandigarh');

-- 2. LOCATION
INSERT INTO LOCATION (Location_ID, Street, Locality, Postal_Code, Administrative_Zone, Latitude, Longitude) VALUES
(101, 'Madhya Marg, Sector 17',      'Sector 17 Commercial Complex', '160017', 'Zone-1 Central', 30.739800, 76.782700),
(102, 'Jan Marg, Sector 19-C',       'Sector 19 Residential',        '160019', 'Zone-1 Central', 30.728000, 76.790000),
(103, 'Himalaya Marg, Sector 22-B',  'Sector 22 Market Area',        '160022', 'Zone-2 South',   30.722500, 76.768400),
(104, 'Sector 17 Plaza Inner Ring',  'Sector 17 Civic Center',       '160017', 'Zone-1 Central', 30.741000, 76.784000);

-- 3. CITIZEN
INSERT INTO CITIZEN (Citizen_ID, Name, Email, Phone, Registration_Date, Account_Status) VALUES
(1, 'Aarav Sharma', 'aarav.sharma@gmail.com',  '9876543210', '2026-01-10', 'Active'),
(2, 'Simran Kaur',  'simran.kaur@yahoo.com',   '9812345678', '2026-02-14', 'Active'),
(3, 'Rohit Verma',  'rohit.verma@outlook.com', '9845612300', '2026-03-01', 'Active'),
(4, 'Meera Patel',  'meera.patel@gmail.com',   '9723456789', '2026-03-15', 'Active');

-- 4. SERVICE_CATEGORY
INSERT INTO SERVICE_CATEGORY (Category_ID, Category_Name, Description, Default_Priority) VALUES
(1, 'Pothole Repair',      'Asphalt surface damage, craters, and road cracks',                 'High'),
(2, 'Streetlight Failure', 'Dark lamps, flickering bulbs, and electrical conduit faults',      'Medium'),
(3, 'Water Leakage',       'Burst municipal main pipes, curb pooling, and contaminated flow',    'Urgent'),
(4, 'Garbage Disposal',    'Overflowing public bins and illegal dumping sites',                'Medium');

-- 5. DEPARTMENT
INSERT INTO DEPARTMENT (Department_ID, Department_Name, Contact_Number, Office_Location, Department_Status) VALUES
(10, 'Public Works Department',      '0172-2740001', 'Civic Centre, Floor 3, Sector 17',             'Active'),
(20, 'Electrical Engineering Wing',  '0172-2740002', 'Power House Substation, Sector 19',            'Active'),
(30, 'Public Health and Sanitation', '0172-2740003', 'Municipal Corporation Building, Sector 17',    'Active');

-- 6. EMPLOYEE
INSERT INTO EMPLOYEE (Employee_ID, Department_ID, Name, Designation, Phone, Hire_Date, Employee_Status) VALUES
(1001, 10, 'Rajesh Kumar',   'Senior Civil Engineer', '9811122233', '2020-04-15', 'Active'),
(1002, 10, 'Sunil Dutt',     'Road Work Inspector',   '9822233344', '2022-08-01', 'Active'),
(2001, 20, 'Gurpreet Singh', 'Electrical Supervisor', '9833344455', '2019-11-20', 'Active'),
(3001, 30, 'Anita Roy',      'Water Quality Officer', '9844455566', '2021-06-10', 'Active');

-- 7. SERVICE_ISSUE
INSERT INTO SERVICE_ISSUE (Issue_ID, Issue_Description, Identified_Date, Issue_Status, Verified_Date, Resolution_Date) VALUES
(501, 'Severe 2-meter road crater causing traffic disruption on Madhya Marg',        '2026-10-02', 'In Progress',   '2026-10-03', NULL),
(502, 'Underground water pipeline fracture causing street waterlogging in Sector 19','2026-10-05', 'Resolved',      '2026-10-05', '2026-10-07'),
(503, 'Blackout of 6 consecutive high-mast streetlights near Sector 22 Market',      '2026-10-08', 'Investigating', '2026-10-09', NULL);

-- 8. ISSUE_EVIDENCE
INSERT INTO ISSUE_EVIDENCE (Issue_ID, Evidence_No, Evidence_Type, Submitted_Date, Description, File_Reference) VALUES
(501, 1, 'Photo',             '2026-10-02', 'High-res photo of asphalt pothole depth measurement',   '/evidence/2026/10/pothole_sec17_01.jpg'),
(501, 2, 'Inspection Report', '2026-10-03', 'Field structural engineer impact evaluation report',    '/evidence/2026/10/inspector_rep_501.pdf'),
(502, 1, 'Photo',             '2026-10-05', 'Water pressure meter leak documentation photo',         '/evidence/2026/10/leak_sec19.jpg'),
(503, 1, 'Inspection Report', '2026-10-09', 'Transformer junction fuse box inspection log',          '/evidence/2026/10/transformer_log_503.pdf');

-- 9. SERVICE_REQUEST
INSERT INTO SERVICE_REQUEST (Request_ID, Citizen_ID, Location_ID, Category_ID, Issue_ID, Request_Date, Description, Priority, Current_Status, Resolution_Date) VALUES
(10001, 1, 101, 1, 501, '2026-10-02', 'Deep pothole outside Sector 17 bus terminal damaged vehicle suspension', 'High',   'In Progress', NULL),
(10002, 2, 101, 1, 501, '2026-10-03', 'Re-reporting huge asphalt hole on Madhya Marg before weekend rush',      'High',   'In Progress', NULL),
(10003, 3, 102, 3, 502, '2026-10-05', 'Potable drinking water flowing down Sector 19 residential lane',         'Urgent', 'Resolved',    '2026-10-07'),
(10004, 4, 103, 2, 503, '2026-10-08', 'Complete darkness near street food market in Sector 22',               'Medium', 'Verified',    NULL);

-- 10. REQUEST_KEYWORD
INSERT INTO REQUEST_KEYWORD (Request_ID, Keyword) VALUES
(10001, 'pothole'),
(10001, 'madhya-marg'),
(10001, 'hazard'),
(10002, 'crater'),
(10002, 'traffic'),
(10003, 'water-leak'),
(10003, 'pipeline-burst'),
(10004, 'streetlight'),
(10004, 'darkness');

-- 11. WORK_ORDER
INSERT INTO WORK_ORDER (WorkOrder_ID, Issue_ID, Department_ID, Creation_Date, Scheduled_Date, Completion_Date, Work_Status, Work_Description) VALUES
(9001, 501, 10, '2026-10-03', '2026-10-04', NULL,         'In Progress', 'Excavate cracked asphalt base, compact gravel sub-base, and hot-mix bitumen paving'),
(9002, 502, 30, '2026-10-05', '2026-10-06', '2026-10-07', 'Completed',   'Excavate trench, isolate 4-inch supply line, replace cracked cast-iron valve coupling'),
(9003, 503, 20, '2026-10-09', '2026-10-10', NULL,         'Planned',     'Replace blown industrial capacitor bank and check underground wiring continuity');

-- 12. WORK_ORDER_ASSIGNMENT
INSERT INTO WORK_ORDER_ASSIGNMENT (Assignment_ID, WorkOrder_ID, Employee_ID, Assignment_Date, Role, Assigned_Hours, Assignment_Status) VALUES
(701, 9001, 1001, '2026-10-04', 'Lead Site Engineer',    8.50, 'Active'),
(702, 9001, 1002, '2026-10-04', 'Quality Inspector',     6.00, 'Active'),
(703, 9002, 3001, '2026-10-06', 'Pipeline Specialist',   7.25, 'Completed'),
(704, 9003, 2001, '2026-10-10', 'Electrical Technician', 5.00, 'Assigned');

-- 13. RESOURCE
INSERT INTO RESOURCE (Resource_ID, Resource_Name, Resource_Type, Availability_Status, Maintenance_Status) VALUES
(801, 'CAT Asphalt Compactor Roller 03', 'Heavy Equipment',  'Allocated', 'Operational'),
(802, 'JCB Backhoe Excavator 07',        'Heavy Equipment',  'Available', 'Operational'),
(803, 'Hydraulic Pipe Fusion Rig 02',    'Specialized Tool', 'Available', 'Operational'),
(804, 'Telescopic Aerial Lift Truck 05', 'Vehicle',          'Available', 'Operational');

-- 14. RESOURCE_ALLOCATION
INSERT INTO RESOURCE_ALLOCATION (Allocation_ID, WorkOrder_ID, Resource_ID, Allocation_Start, Allocation_End, Quantity_Used, Allocation_Status) VALUES
(601, 9001, 801, '2026-10-04 08:00:00', '2026-10-04 18:00:00', 1, 'Active'),
(602, 9002, 803, '2026-10-06 09:00:00', '2026-10-06 17:00:00', 1, 'Released'),
(603, 9003, 804, '2026-10-10 08:30:00', '2026-10-10 14:30:00', 1, 'Scheduled');

-- 15. DEPARTMENT_CATEGORY
INSERT INTO DEPARTMENT_CATEGORY (Department_ID, Category_ID, Effective_From, Responsibility_Level, Effective_To) VALUES
(10, 1, '2024-01-01', 'Lead',    NULL),
(20, 2, '2024-01-01', 'Lead',    NULL),
(30, 3, '2024-01-01', 'Lead',    NULL),
(10, 3, '2024-01-01', 'Support', NULL);

-- 16. STATUS_HISTORY
INSERT INTO STATUS_HISTORY (StatusHistory_ID, Request_ID, Status, Changed_At, Remarks, Changed_By) VALUES
(1, 10001, 'Submitted',   '2026-10-02 09:15:00', 'Request logged via citizen mobile app',           1001),
(2, 10001, 'Verified',    '2026-10-03 11:30:00', 'Inspected on-site; linked to Issue 501',          1002),
(3, 10001, 'In Progress', '2026-10-04 08:45:00', 'Work order 9001 initiated and crew deployed',     1001),
(4, 10003, 'Submitted',   '2026-10-05 07:10:00', 'Urgent leakage reported by citizen',              3001),
(5, 10003, 'Resolved',    '2026-10-07 16:00:00', 'Coupling replaced and pressure test verified',    3001);


-- =========================================================================
-- STEP 3: PHASE 3 VERIFICATION MULTI-TABLE JOIN QUERIES (Section 8.1 - 8.4)
-- =========================================================================

-- Query 1: Citizen Complaint Tracking (5 Tables Joined)
SELECT
    r.Request_ID,
    c.Name            AS Citizen_Name,
    cat.Category_Name,
    l.Locality,
    pz.City,
    r.Priority,
    r.Current_Status
FROM SERVICE_REQUEST r
JOIN CITIZEN          c   ON r.Citizen_ID  = c.Citizen_ID
JOIN SERVICE_CATEGORY cat ON r.Category_ID = cat.Category_ID
JOIN LOCATION         l   ON r.Location_ID = l.Location_ID
JOIN POSTAL_ZONE      pz  ON l.Postal_Code = pz.Postal_Code
ORDER BY r.Request_ID;

-- Query 2: Work Order Execution & Managing Department (3 Tables Joined)
SELECT
    w.WorkOrder_ID,
    i.Issue_ID,
    i.Issue_Description,
    d.Department_Name,
    w.Work_Status,
    w.Scheduled_Date
FROM WORK_ORDER    w
JOIN SERVICE_ISSUE i ON w.Issue_ID      = i.Issue_ID
JOIN DEPARTMENT    d ON w.Department_ID = d.Department_ID;

-- Query 3: Staff Crew Shift Allocation (4 Tables Joined)
SELECT
    w.WorkOrder_ID,
    e.Name            AS Staff_Name,
    e.Designation,
    d.Department_Name,
    a.Role            AS Assignment_Role,
    a.Assigned_Hours
FROM WORK_ORDER_ASSIGNMENT a
JOIN WORK_ORDER w ON a.WorkOrder_ID  = w.WorkOrder_ID
JOIN EMPLOYEE   e ON a.Employee_ID   = e.Employee_ID
JOIN DEPARTMENT d ON e.Department_ID = d.Department_ID;

-- Query 4: Heavy Equipment Deployment (3 Tables Joined)
SELECT
    ra.Allocation_ID,
    w.WorkOrder_ID,
    res.Resource_Name,
    res.Resource_Type,
    ra.Allocation_Start,
    ra.Allocation_End,
    ra.Allocation_Status
FROM RESOURCE_ALLOCATION ra
JOIN WORK_ORDER w   ON ra.WorkOrder_ID = w.WorkOrder_ID
JOIN RESOURCE   res ON ra.Resource_ID  = res.Resource_ID;


-- =========================================================================
-- OPTIONAL: NEGATIVE INTEGRITY TESTS (Section 8.5 - Run Individually)
-- =========================================================================
-- Foreign Key Violation Test:
-- INSERT INTO SERVICE_REQUEST (Request_ID, Citizen_ID, Location_ID, Category_ID, Request_Date, Description)
-- VALUES (99999, 999, 101, 1, '2026-11-01', 'Test invalid citizen');

-- Unique Key Violation Test:
-- INSERT INTO CITIZEN (Citizen_ID, Name, Email, Phone, Registration_Date)
-- VALUES (99, 'Fake User', 'aarav.sharma@gmail.com', '1234567890', '2026-11-01');

-- Check Constraint Violation Test:
-- INSERT INTO CITIZEN (Citizen_ID, Name, Email, Phone, Registration_Date, Account_Status)
-- VALUES (100, 'Test', 'test@test.com', '9999999999', '2026-11-01', 'Unknown');

USE citygrid_phase3;

-- Optional: uncomment if MySQL binary logging blocks function creation
-- SET GLOBAL log_bin_trust_function_creators = 1;

-- Clean re-run drops
DROP PROCEDURE IF EXISTS sp_EscalateOverdueRequests;
DROP PROCEDURE IF EXISTS sp_DepartmentWorkloadSummary;
DROP PROCEDURE IF EXISTS sp_SubmitServiceRequest;
DROP PROCEDURE IF EXISTS sp_ResolveServiceIssue;
DROP FUNCTION  IF EXISTS fn_GetResolutionDurationDays;
DROP FUNCTION  IF EXISTS fn_CheckResourceAvailability;
DROP TRIGGER   IF EXISTS trg_BeforeInsert_ResourceAllocation_ConflictCheck;
DROP TRIGGER   IF EXISTS trg_AfterUpdate_ServiceRequest_Audit;

DELIMITER $$

-- ============================================================================
-- PROGRAM 1 (CURSOR 1): sp_EscalateOverdueRequests
-- Scans open service requests row-by-row, checks elapsed days against SLA
-- thresholds, escalates overdue priorities by one tier, and outputs a report.
-- ============================================================================
CREATE PROCEDURE sp_EscalateOverdueRequests (
    IN  p_Reference_Date DATE,
    OUT p_Escalated_Count INT
)
BEGIN
    DECLARE v_req_id        INT;
    DECLARE v_req_date      DATE;
    DECLARE v_priority      VARCHAR(10);
    DECLARE v_status        VARCHAR(20);
    DECLARE v_elapsed_days  INT;
    DECLARE v_sla_limit     INT;
    DECLARE v_new_priority  VARCHAR(10);
    DECLARE v_done          INT DEFAULT 0;

    -- Cursor to fetch all open (unresolved and non-rejected) service requests
    DECLARE cur_open_requests CURSOR FOR
        SELECT Request_ID, Request_Date, Priority, Current_Status
        FROM SERVICE_REQUEST
        WHERE Current_Status NOT IN ('Resolved', 'Rejected')
        ORDER BY Request_Date ASC;

    -- Handler for end of cursor
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    -- Handler for unexpected SQL errors (rolls back transaction safely)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        DROP TEMPORARY TABLE IF EXISTS tmp_escalation_log;
        RESIGNAL;
    END;

    IF p_Reference_Date IS NULL THEN
        SET p_Reference_Date = CURDATE();
    END IF;

    SET p_Escalated_Count = 0;

    DROP TEMPORARY TABLE IF EXISTS tmp_escalation_log;
    CREATE TEMPORARY TABLE tmp_escalation_log (
        Request_ID      INT,
        Old_Priority    VARCHAR(10),
        New_Priority    VARCHAR(10),
        Elapsed_Days    INT,
        SLA_Limit_Days  INT
    );

    START TRANSACTION;

    OPEN cur_open_requests;

    read_loop: LOOP
        FETCH cur_open_requests INTO v_req_id, v_req_date, v_priority, v_status;
        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;

        SET v_elapsed_days = DATEDIFF(p_Reference_Date, v_req_date);

        -- Assign SLA limit based on current priority
        SET v_sla_limit = CASE v_priority
            WHEN 'Low'    THEN 15
            WHEN 'Medium' THEN 10
            WHEN 'High'   THEN 5
            WHEN 'Urgent' THEN 2
            ELSE 10
        END;

        -- Escalate by one tier if overdue and not already Urgent
        IF v_elapsed_days > v_sla_limit AND v_priority <> 'Urgent' THEN
            SET v_new_priority = CASE v_priority
                WHEN 'Low'    THEN 'Medium'
                WHEN 'Medium' THEN 'High'
                WHEN 'High'   THEN 'Urgent'
            END;

            UPDATE SERVICE_REQUEST
            SET Priority = v_new_priority
            WHERE Request_ID = v_req_id;

            INSERT INTO tmp_escalation_log
                (Request_ID, Old_Priority, New_Priority, Elapsed_Days, SLA_Limit_Days)
            VALUES
                (v_req_id, v_priority, v_new_priority, v_elapsed_days, v_sla_limit);

            SET p_Escalated_Count = p_Escalated_Count + 1;
        END IF;
    END LOOP;

    CLOSE cur_open_requests;

    COMMIT;

    -- Display escalated requests
    SELECT * FROM tmp_escalation_log;
    DROP TEMPORARY TABLE IF EXISTS tmp_escalation_log;
END$$


-- ============================================================================
-- PROGRAM 2 (CURSOR 2): sp_DepartmentWorkloadSummary
-- Loops through every active department using a cursor and builds a summary
-- report of open/completed work orders, staff hours, and equipment bookings.
-- ============================================================================
CREATE PROCEDURE sp_DepartmentWorkloadSummary ()
BEGIN
    DECLARE v_dept_id         INT;
    DECLARE v_dept_name       VARCHAR(100);
    DECLARE v_open_orders     INT DEFAULT 0;
    DECLARE v_done_orders     INT DEFAULT 0;
    DECLARE v_total_hours     DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_active_equip    INT DEFAULT 0;
    DECLARE v_done            INT DEFAULT 0;

    -- Cursor for all active municipal departments
    DECLARE cur_departments CURSOR FOR
        SELECT Department_ID, Department_Name
        FROM DEPARTMENT
        WHERE Department_Status = 'Active'
        ORDER BY Department_ID;

    -- End-of-cursor handler
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    -- Exception handler for SQL errors
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS tmp_dept_workload;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS tmp_dept_workload;
    CREATE TEMPORARY TABLE tmp_dept_workload (
        Department_ID      INT,
        Department_Name    VARCHAR(100),
        Open_WorkOrders    INT,
        Completed_Orders   INT,
        Total_Staff_Hours  DECIMAL(10,2),
        Active_Resources   INT
    );

    OPEN cur_departments;

    dept_loop: LOOP
        FETCH cur_departments INTO v_dept_id, v_dept_name;
        IF v_done = 1 THEN
            LEAVE dept_loop;
        END IF;

        SELECT COUNT(*) INTO v_open_orders
        FROM WORK_ORDER
        WHERE Department_ID = v_dept_id
          AND Work_Status IN ('Planned', 'Assigned', 'In Progress');

        SELECT COUNT(*) INTO v_done_orders
        FROM WORK_ORDER
        WHERE Department_ID = v_dept_id
          AND Work_Status = 'Completed';

        SELECT COALESCE(SUM(wa.Assigned_Hours), 0.00) INTO v_total_hours
        FROM WORK_ORDER_ASSIGNMENT wa
        JOIN WORK_ORDER wo ON wa.WorkOrder_ID = wo.WorkOrder_ID
        WHERE wo.Department_ID = v_dept_id
          AND wa.Assignment_Status <> 'Cancelled';

        SELECT COUNT(*) INTO v_active_equip
        FROM RESOURCE_ALLOCATION ra
        JOIN WORK_ORDER wo ON ra.WorkOrder_ID = wo.WorkOrder_ID
        WHERE wo.Department_ID = v_dept_id
          AND ra.Allocation_Status IN ('Scheduled', 'Active');

        INSERT INTO tmp_dept_workload
            (Department_ID, Department_Name, Open_WorkOrders, Completed_Orders, Total_Staff_Hours, Active_Resources)
        VALUES
            (v_dept_id, v_dept_name, v_open_orders, v_done_orders, v_total_hours, v_active_equip);
    END LOOP;

    CLOSE cur_departments;

    SELECT * FROM tmp_dept_workload ORDER BY Department_ID;
    DROP TEMPORARY TABLE IF EXISTS tmp_dept_workload;
END$$


-- ============================================================================
-- PROGRAM 3 (PROCEDURE 1): sp_SubmitServiceRequest
-- Validates citizen account status, assigns category default priority,
-- inserts a new SERVICE_REQUEST, and records initial STATUS_HISTORY (BR31).
-- ============================================================================
CREATE PROCEDURE sp_SubmitServiceRequest (
    IN  p_Citizen_ID      INT,
    IN  p_Location_ID     INT,
    IN  p_Category_ID     INT,
    IN  p_Description     TEXT,
    IN  p_Employee_ID     INT,
    OUT p_New_Request_ID  INT,
    OUT p_Status_Message  VARCHAR(255)
)
BEGIN
    DECLARE v_citizen_status   VARCHAR(20);
    DECLARE v_default_priority VARCHAR(10);
    DECLARE v_loc_exists       INT DEFAULT 0;
    DECLARE v_emp_exists       INT DEFAULT 0;
    DECLARE v_next_hist_id     INT;

    -- Handle missing parent rows (e.g., invalid Citizen_ID or Category_ID)
    DECLARE EXIT HANDLER FOR NOT FOUND
    BEGIN
        ROLLBACK;
        SET p_New_Request_ID = NULL;
        SET p_Status_Message = 'Error: Invalid Citizen_ID or Category_ID provided.';
    END;

    -- Handle general SQL errors / custom SIGNAL errors
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 p_Status_Message = MESSAGE_TEXT;
        ROLLBACK;
        SET p_New_Request_ID = NULL;
    END;

    -- 1. Check citizen existence and active status (BR1)
    SELECT Account_Status INTO v_citizen_status
    FROM CITIZEN
    WHERE Citizen_ID = p_Citizen_ID;

    IF v_citizen_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Citizen account is not Active; complaint submission blocked.';
    END IF;

    -- 2. Validate Location and Employee
    SELECT COUNT(*) INTO v_loc_exists FROM LOCATION WHERE Location_ID = p_Location_ID;
    IF v_loc_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid Location_ID: physical location does not exist.';
    END IF;

    SELECT COUNT(*) INTO v_emp_exists
    FROM EMPLOYEE
    WHERE Employee_ID = p_Employee_ID AND Employee_Status = 'Active';
    IF v_emp_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid or inactive Employee_ID for intake logging.';
    END IF;

    -- 3. Fetch default priority from SERVICE_CATEGORY
    SELECT Default_Priority INTO v_default_priority
    FROM SERVICE_CATEGORY
    WHERE Category_ID = p_Category_ID;

    START TRANSACTION;

    SELECT COALESCE(MAX(Request_ID), 10000) + 1 INTO p_New_Request_ID FROM SERVICE_REQUEST;

    INSERT INTO SERVICE_REQUEST
        (Request_ID, Citizen_ID, Location_ID, Category_ID, Issue_ID,
         Request_Date, Description, Priority, Current_Status, Resolution_Date)
    VALUES
        (p_New_Request_ID, p_Citizen_ID, p_Location_ID, p_Category_ID, NULL,
         CURDATE(), p_Description, v_default_priority, 'Submitted', NULL);

    -- 4. Insert mandatory initial STATUS_HISTORY entry (BR31, BR33)
    SELECT COALESCE(MAX(StatusHistory_ID), 0) + 1 INTO v_next_hist_id FROM STATUS_HISTORY;

    INSERT INTO STATUS_HISTORY
        (StatusHistory_ID, Request_ID, Status, Changed_At, Remarks, Changed_By)
    VALUES
        (v_next_hist_id, p_New_Request_ID, 'Submitted', NOW(),
         'Initial request logged via sp_SubmitServiceRequest', p_Employee_ID);

    COMMIT;

    SET p_Status_Message = CONCAT('Success: ServiceRequest ', p_New_Request_ID, ' submitted with priority ', v_default_priority, '.');
END$$


-- ============================================================================
-- PROGRAM 4 (PROCEDURE 2): sp_ResolveServiceIssue
-- Marks a verified SERVICE_ISSUE as Resolved, cascades resolution to all
-- linked SERVICE_REQUEST rows, and releases active equipment allocations.
-- ============================================================================
CREATE PROCEDURE sp_ResolveServiceIssue (
    IN  p_Issue_ID          INT,
    IN  p_Employee_ID       INT,
    IN  p_Remarks           TEXT,
    OUT p_Requests_Resolved INT
)
BEGIN
    DECLARE v_issue_status VARCHAR(20);
    DECLARE v_open_wo      INT DEFAULT 0;
    DECLARE v_emp_status   VARCHAR(20);

    DECLARE EXIT HANDLER FOR NOT FOUND
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: Specified Issue_ID or Employee_ID not found.';
    END;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_Requests_Resolved = 0;

    -- Validate employee
    SELECT Employee_Status INTO v_emp_status
    FROM EMPLOYEE
    WHERE Employee_ID = p_Employee_ID;

    IF v_emp_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Only an Active employee can resolve a ServiceIssue.';
    END IF;

    -- Validate issue status
    SELECT Issue_Status INTO v_issue_status
    FROM SERVICE_ISSUE
    WHERE Issue_ID = p_Issue_ID;

    IF v_issue_status IN ('Resolved', 'Closed') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'ServiceIssue is already Resolved or Closed.';
    END IF;

    -- Ensure all associated work orders are finished or cancelled
    SELECT COUNT(*) INTO v_open_wo
    FROM WORK_ORDER
    WHERE Issue_ID = p_Issue_ID
      AND Work_Status IN ('Planned', 'Assigned', 'In Progress');

    IF v_open_wo > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot resolve ServiceIssue while open WorkOrders remain.';
    END IF;

    START TRANSACTION;

    -- Set session variables read by trg_AfterUpdate_ServiceRequest_Audit
    SET @acting_employee_id = p_Employee_ID;
    SET @status_change_remarks = COALESCE(p_Remarks, CONCAT('Resolved via Issue ', p_Issue_ID));

    -- 1. Resolve the master ServiceIssue
    UPDATE SERVICE_ISSUE
    SET Issue_Status    = 'Resolved',
        Resolution_Date = CURDATE()
    WHERE Issue_ID = p_Issue_ID;

    -- 2. Resolve all linked ServiceRequests (triggers STATUS_HISTORY audit)
    UPDATE SERVICE_REQUEST
    SET Current_Status  = 'Resolved',
        Resolution_Date = CURDATE()
    WHERE Issue_ID = p_Issue_ID
      AND Current_Status NOT IN ('Resolved', 'Rejected');

    SET p_Requests_Resolved = ROW_COUNT();

    -- 3. Release any remaining scheduled/active resource allocations for this issue
    UPDATE RESOURCE_ALLOCATION ra
    JOIN WORK_ORDER wo ON ra.WorkOrder_ID = wo.WorkOrder_ID
    SET ra.Allocation_Status = 'Released'
    WHERE wo.Issue_ID = p_Issue_ID
      AND ra.Allocation_Status IN ('Scheduled', 'Active');

    -- Clear session context
    SET @acting_employee_id = NULL;
    SET @status_change_remarks = NULL;

    COMMIT;
END$$


-- ============================================================================
-- PROGRAM 5 (FUNCTION 1): fn_GetResolutionDurationDays
-- Computes the derived attribute Resolution_Duration (Phase 1 Section 5.3).
-- Returns days to resolve, elapsed days if open, or -1 if Request_ID invalid.
-- ============================================================================
DROP FUNCTION IF EXISTS fn_GetResolutionDurationDays;
DELIMITER $$

CREATE FUNCTION fn_GetResolutionDurationDays (
    p_Request_ID INT
)
RETURNS INT
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_req_date DATE;
    DECLARE v_res_date DATE;
    DECLARE v_found INT DEFAULT 1;

    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET v_found = 0;

    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
        SET v_found = -1;

    SELECT Request_Date, Resolution_Date
    INTO v_req_date, v_res_date
    FROM SERVICE_REQUEST
    WHERE Request_ID = p_Request_ID;

    IF v_found <> 1 THEN
        RETURN -1;
    END IF;

    IF v_res_date IS NOT NULL THEN
        RETURN DATEDIFF(v_res_date, v_req_date);
    ELSE
        RETURN DATEDIFF(CURDATE(), v_req_date);
    END IF;
END$$

DELIMITER ;


-- ============================================================================
-- PROGRAM 6 (FUNCTION 2): fn_CheckResourceAvailability
-- Checks if a Resource is operational and free of conflicting bookings
-- during a requested [p_Start, p_End] time window (BR29, BR30).
-- ============================================================================
DELIMITER $$
 
CREATE FUNCTION fn_CheckResourceAvailability (
    p_Resource_ID INT,
    p_Start       DATETIME,
    p_End         DATETIME
)
RETURNS VARCHAR(40)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_avail     VARCHAR(20);
    DECLARE v_maint     VARCHAR(20);
    DECLARE v_conflicts INT DEFAULT 0;
    DECLARE v_found     INT DEFAULT 1;
 
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 0;
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_found = -1;
 
    IF p_Start IS NULL OR p_End IS NULL OR p_End <= p_Start THEN
        RETURN 'INVALID_WINDOW';
    END IF;
 
    SELECT Availability_Status, Maintenance_Status
    INTO v_avail, v_maint
    FROM RESOURCE
    WHERE Resource_ID = p_Resource_ID;
 
    IF v_found = 0 THEN
        RETURN 'RESOURCE_NOT_FOUND';
    ELSEIF v_found = -1 THEN
        RETURN 'ERROR';
    END IF;
 
    IF v_maint = 'Under Maintenance' OR v_avail = 'Unavailable' THEN
        RETURN 'UNAVAILABLE_MAINTENANCE';
    END IF;
 
    SELECT COUNT(*) INTO v_conflicts
    FROM RESOURCE_ALLOCATION
    WHERE Resource_ID = p_Resource_ID
      AND Allocation_Status IN ('Scheduled', 'Active')
      AND p_Start < Allocation_End
      AND p_End   > Allocation_Start;
 
    IF v_conflicts > 0 THEN
        RETURN 'CONFLICT_BOOKED';
    END IF;
 
    RETURN 'AVAILABLE';
END$$
 
DELIMITER ;


-- ============================================================================
-- PROGRAM 7 (TRIGGER 1): trg_BeforeInsert_ResourceAllocation_ConflictCheck
-- Automatically blocks invalid time windows, under-maintenance resources (BR29),
-- and double-booked simultaneous allocations (BR30) before insertion.
-- ============================================================================
DELIMITER $$
 
CREATE TRIGGER trg_BeforeInsert_ResourceAllocation_ConflictCheck
BEFORE INSERT ON RESOURCE_ALLOCATION
FOR EACH ROW
BEGIN
    DECLARE v_avail     VARCHAR(20);
    DECLARE v_maint     VARCHAR(20);
    DECLARE v_exists    INT DEFAULT 0;
    DECLARE v_conflicts INT DEFAULT 0;
 
    -- 1. Validate time window
    IF NEW.Allocation_End <= NEW.Allocation_Start THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Allocation_End must be strictly after Allocation_Start.';
    END IF;
 
    -- 2. Check resource existence and operational/maintenance state (BR29)
    SELECT COUNT(*) INTO v_exists
    FROM RESOURCE
    WHERE Resource_ID = NEW.Resource_ID;
 
    IF v_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid Resource_ID: resource does not exist.';
    END IF;
 
    SELECT Availability_Status, Maintenance_Status
    INTO v_avail, v_maint
    FROM RESOURCE
    WHERE Resource_ID = NEW.Resource_ID;
 
    IF v_maint = 'Under Maintenance' OR v_avail = 'Unavailable' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Resource is Unavailable or Under Maintenance and cannot be allocated (BR29).';
    END IF;
 
    -- 3. Prevent overlapping active/scheduled bookings (BR30)
    IF NEW.Allocation_Status IN ('Scheduled', 'Active') THEN
        SELECT COUNT(*) INTO v_conflicts
        FROM RESOURCE_ALLOCATION
        WHERE Resource_ID = NEW.Resource_ID
          AND Allocation_Status IN ('Scheduled', 'Active')
          AND NEW.Allocation_Start < Allocation_End
          AND NEW.Allocation_End   > Allocation_Start;
 
        IF v_conflicts > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Resource already has an overlapping active/scheduled allocation (BR30).';
        END IF;
    END IF;
END$$
 
DELIMITER ;



-- ============================================================================
-- PROGRAM 8 (TRIGGER 2): trg_AfterUpdate_ServiceRequest_Audit
-- Enforces BR36 (Resolved requests must have Resolution_Date) and BR34
-- (automatically inserts an audit row in STATUS_HISTORY on status change).
-- ============================================================================
DELIMITER $$
 
CREATE TRIGGER trg_AfterUpdate_ServiceRequest_Audit
AFTER UPDATE ON SERVICE_REQUEST
FOR EACH ROW
BEGIN
    DECLARE v_next_hist_id INT;
    DECLARE v_emp_id       INT;
    DECLARE v_remarks      TEXT;
 
    -- Enforce BR36: Resolved request must carry a Resolution_Date
    IF NEW.Current_Status = 'Resolved' AND NEW.Resolution_Date IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'A Resolved ServiceRequest must have a non-null Resolution_Date (BR36).';
    END IF;
 
    -- Enforce BR34: Automatically record every status transition in STATUS_HISTORY
    IF OLD.Current_Status <> NEW.Current_Status THEN
        SELECT COALESCE(MAX(StatusHistory_ID), 0) + 1
        INTO v_next_hist_id
        FROM STATUS_HISTORY;
 
        SET v_emp_id  = COALESCE(@acting_employee_id, 1001);
        SET v_remarks = COALESCE(
            @status_change_remarks,
            CONCAT('Status changed automatically from ', OLD.Current_Status, ' to ', NEW.Current_Status)
        );
 
        INSERT INTO STATUS_HISTORY
            (StatusHistory_ID, Request_ID, Status, Changed_At, Remarks, Changed_By)
        VALUES
            (v_next_hist_id, NEW.Request_ID, NEW.Current_Status, NOW(), v_remarks, v_emp_id);
    END IF;
END$$
 
DELIMITER ;

SELECT Request_ID, Request_Date, Priority, Current_Status
FROM SERVICE_REQUEST
ORDER BY Request_ID;

-- Execute cursor procedure using reference date 2026-10-20
CALL sp_EscalateOverdueRequests('2026-10-20', @esc_count);
SELECT @esc_count AS Total_Requests_Escalated;

-- Verify updated priorities
SELECT Request_ID, Request_Date, Priority, Current_Status
FROM SERVICE_REQUEST
ORDER BY Request_ID;


-- ----------------------------------------------------------------------------
-- 2. CURSOR 2 TEST: sp_DepartmentWorkloadSummary
-- ----------------------------------------------------------------------------
CALL sp_DepartmentWorkloadSummary();


-- ----------------------------------------------------------------------------
-- 3. PROCEDURE 1 TEST: sp_SubmitServiceRequest
-- ----------------------------------------------------------------------------
-- Valid submission (Citizen 1 Active, Location 104, Category 2, Employee 2001)
CALL sp_SubmitServiceRequest(
    1,
    104,
    2,
    'Streetlight pole flickering near Sector 17 Plaza',
    2001,
    @new_req_id,
    @status_msg
);
SELECT @new_req_id AS New_Request_ID, @status_msg AS Status_Message;

-- Verify inserted request and automatic initial audit record
SELECT * FROM SERVICE_REQUEST WHERE Request_ID = @new_req_id;
SELECT * FROM STATUS_HISTORY  WHERE Request_ID = @new_req_id;

-- Exception handling demonstration (Invalid Citizen_ID = 999)
CALL sp_SubmitServiceRequest(
    999,
    104,
    2,
    'Test complaint with non-existent citizen',
    2001,
    @err_req_id,
    @err_msg
);
SELECT @err_req_id AS New_Request_ID, @err_msg AS Error_Message;


-- ----------------------------------------------------------------------------
-- 4. PROCEDURE 2 TEST: sp_ResolveServiceIssue
-- ----------------------------------------------------------------------------
-- Exception handling demonstration: Issue 501 still has WorkOrder 9001 'In Progress'
CALL sp_ResolveServiceIssue(501, 1001, 'Attempting premature closure', @res_cnt);

-- Complete WorkOrder 9001 first, then resolve Issue 501
UPDATE WORK_ORDER
SET Work_Status = 'Completed', Completion_Date = '2026-10-12'
WHERE WorkOrder_ID = 9001;

CALL sp_ResolveServiceIssue(501, 1001, 'Asphalt repair completed and verified', @res_cnt);
SELECT @res_cnt AS Requests_Resolved;

-- Verify Issue 501, linked ServiceRequests, and released ResourceAllocations
SELECT Issue_ID, Issue_Status, Resolution_Date FROM SERVICE_ISSUE WHERE Issue_ID = 501;
SELECT Request_ID, Current_Status, Resolution_Date FROM SERVICE_REQUEST WHERE Issue_ID = 501;
SELECT Allocation_ID, WorkOrder_ID, Resource_ID, Allocation_Status FROM RESOURCE_ALLOCATION WHERE WorkOrder_ID = 9001;


-- ----------------------------------------------------------------------------
-- 5. FUNCTION 1 TEST: fn_GetResolutionDurationDays
-- ----------------------------------------------------------------------------
SELECT
    Request_ID,
    Request_Date,
    Resolution_Date,
    Current_Status,
    fn_GetResolutionDurationDays(Request_ID) AS Duration_Days
FROM SERVICE_REQUEST
ORDER BY Request_ID;

-- Exception / invalid ID test (returns -1)
SELECT fn_GetResolutionDurationDays(99999) AS Invalid_Request_Result;


-- ----------------------------------------------------------------------------
-- 6. FUNCTION 2 TEST: fn_CheckResourceAvailability
-- ----------------------------------------------------------------------------
SELECT
    fn_CheckResourceAvailability(802, '2026-10-11 09:00:00', '2026-10-11 16:00:00') AS Res_802_Available,
    fn_CheckResourceAvailability(804, '2026-10-10 10:00:00', '2026-10-10 12:00:00') AS Res_804_Conflict,
    fn_CheckResourceAvailability(802, '2026-10-11 16:00:00', '2026-10-11 09:00:00') AS Invalid_Window,
    fn_CheckResourceAvailability(999, '2026-10-11 09:00:00', '2026-10-11 16:00:00') AS Missing_Resource;


-- ----------------------------------------------------------------------------
-- 7. TRIGGER 1 TEST: trg_BeforeInsert_ResourceAllocation_ConflictCheck
-- ----------------------------------------------------------------------------
-- Valid allocation on Resource 802
INSERT INTO RESOURCE_ALLOCATION
    (Allocation_ID, WorkOrder_ID, Resource_ID, Allocation_Start, Allocation_End, Quantity_Used, Allocation_Status)
VALUES
    (604, 9003, 802, '2026-10-11 09:00:00', '2026-10-11 16:00:00', 1, 'Scheduled');

SELECT * FROM RESOURCE_ALLOCATION WHERE Allocation_ID = 604;

-- Exception test: Overlapping booking on Resource 804 (conflicts with 603: 08:30-14:30)
INSERT INTO RESOURCE_ALLOCATION
    (Allocation_ID, WorkOrder_ID, Resource_ID, Allocation_Start, Allocation_End, Quantity_Used, Allocation_Status)
VALUES
    (605, 9003, 804, '2026-10-10 10:00:00', '2026-10-10 13:00:00', 1, 'Scheduled');
    SELECT * 
FROM RESOURCE_ALLOCATION;


-- ----------------------------------------------------------------------------
-- 8. TRIGGER 2 TEST: trg_AfterUpdate_ServiceRequest_Audit
-- ----------------------------------------------------------------------------
-- Valid status update (automatically inserts row into STATUS_HISTORY)
SET @acting_employee_id = 2001;
SET @status_change_remarks = 'Electrical team assigned to Sector 22 streetlight blackout';

UPDATE SERVICE_REQUEST
SET Current_Status = 'Assigned'
WHERE Request_ID = 10004;

SELECT * FROM STATUS_HISTORY WHERE Request_ID = 10004;

-- Exception test: Resolved status without Resolution_Date (blocked by BR36)
UPDATE SERVICE_REQUEST
SET Current_Status = 'Resolved', Resolution_Date = NULL
WHERE Request_ID = 10004;
