CREATE DATABASE HouseofTutor;
USE HouseofTutor;

-- ==========================================
-- 1. INDEPENDENT / PARENT TABLES (No Foreign Keys)
-- ==========================================

CREATE TABLE Users (
    user_id INT PRIMARY KEY IDENTITY(1,1),
    full_name VARCHAR(100),
    email VARCHAR(100) UNIQUE,
    phone VARCHAR(20),
    cnic VARCHAR(20),
    password VARCHAR(100),
    role VARCHAR(20) CHECK (role IN ('Student', 'Tutor', 'Admin','Parent'))
);

CREATE TABLE Course (
    course_id INT PRIMARY KEY IDENTITY(1,1),
    course_title VARCHAR(100) NOT NULL,
    admin_set_min_hourly_rate DECIMAL(10,2),
    admin_set_max_hourly_rate DECIMAL(10,2),
    has_lab_component BIT NOT NULL CONSTRAINT DF_Course_HasLab DEFAULT 0,
    standard_duration_weeks INT NOT NULL,
    standard_classes_per_week INT NOT NULL,
    total_standard_classes AS (standard_duration_weeks * standard_classes_per_week) PERSISTED,
    CONSTRAINT CK_Course_Duration CHECK (standard_duration_weeks > 0),
    CONSTRAINT CK_Course_ClassesPerWeek CHECK (standard_classes_per_week > 0),
    CONSTRAINT CK_Course_HourlyRate CHECK (
        admin_set_min_hourly_rate IS NULL
        OR admin_set_max_hourly_rate IS NULL
        OR admin_set_min_hourly_rate <= admin_set_max_hourly_rate
    )
);

CREATE TABLE Programming_Language (
    language_id INT PRIMARY KEY IDENTITY(1,1),
    language_name VARCHAR(100) NOT NULL UNIQUE,
    status BIT NOT NULL DEFAULT 1
);

CREATE TABLE LT_Room (
    lt_room_id INT PRIMARY KEY IDENTITY(1,1),
    room_name VARCHAR(50) NOT NULL UNIQUE,
    capacity INT NOT NULL DEFAULT 3,
    status VARCHAR(20) NOT NULL DEFAULT 'Active'
        CHECK (status IN ('Active', 'Inactive')),
    created_date DATETIME DEFAULT GETDATE()
);

-- ==========================================
-- 2. LEVEL 1 DEPENDENCIES (Depend on Users / Rooms)
-- ==========================================

CREATE TABLE Tutor (
    tutor_id INT PRIMARY KEY IDENTITY(1,1),
    user_id INT,
    qualification VARCHAR(100),
    experience INT,
    location VARCHAR(MAX),
    radius INT,
    status VARCHAR(20),
    Latitude FLOAT, 
    Longitude FLOAT,
    teaching_mode VARCHAR(20) NULL,
    FOREIGN KEY (user_id) REFERENCES Users(user_id)
);

CREATE TABLE Student (
    student_id INT PRIMARY KEY IDENTITY(1,1),
    user_id INT,
    status VARCHAR(20),
    location VARCHAR(MAX),
    Latitude FLOAT, 
    Longitude FLOAT,
    Father_Cnic VARCHAR(20),
    fee_responsibility VARCHAR(20) NULL,
    FOREIGN KEY (user_id) REFERENCES Users(user_id)
);

CREATE TABLE LT_Room_Schedule (
    lt_schedule_id INT PRIMARY KEY IDENTITY(1,1),
    lt_room_id INT NOT NULL,
    day VARCHAR(20) NOT NULL,
    time VARCHAR(100) NOT NULL,
    start_date DATE NULL,
    end_date DATE NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Available'
        CHECK (status IN ('Available', 'Unavailable')),
    created_date DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (lt_room_id) REFERENCES LT_Room(lt_room_id)
);

-- ==========================================
-- 3. LEVEL 2 DEPENDENCIES
-- ==========================================

CREATE TABLE Schedule (
    schedule_id INT PRIMARY KEY IDENTITY(1,1),
    tutor_id INT,
    day VARCHAR(20),
    time VARCHAR(100),
    start_date DATE,
    end_date DATE,
    Type VARCHAR(50),
    FOREIGN KEY (tutor_id) REFERENCES Tutor(tutor_id)
);

CREATE TABLE Student_Schedule (
    schedule_id INT PRIMARY KEY IDENTITY(1,1),
    student_id INT,
    day VARCHAR(20),
    time VARCHAR(100),
    start_date DATE,
    end_date DATE,
    Type VARCHAR(50),
    FOREIGN KEY (student_id) REFERENCES Student(student_id)
);

CREATE TABLE Tutor_Course (
    tutor_id INT,
    course_id INT,
    grade VARCHAR(10),
    is_completed BIT NOT NULL DEFAULT 0,
    completed_date DATETIME NULL,
    institute VARCHAR(150) NULL,
    lab_completed BIT NULL,
    grade_verification_status VARCHAR(20) NOT NULL CONSTRAINT DF_TutorCourse_Verification DEFAULT 'Pending',
    verified_by INT NULL,
    verified_date DATETIME NULL,
    verification_remarks VARCHAR(500) NULL,
    CHECK (grade_verification_status IN ('Pending', 'Verified', 'Rejected')),
    PRIMARY KEY (tutor_id, course_id),
    FOREIGN KEY (tutor_id) REFERENCES Tutor(tutor_id),
    FOREIGN KEY (course_id) REFERENCES Course(course_id),
    FOREIGN KEY (verified_by) REFERENCES Users(user_id)
);

CREATE TABLE Student_Course (
    student_id INT,
    course_id INT,
    grade VARCHAR(10), 
    preferred_language_id INT NULL,
    PRIMARY KEY (student_id, course_id),
    FOREIGN KEY (student_id) REFERENCES Student(student_id),
    FOREIGN KEY (course_id) REFERENCES Course(course_id),
    FOREIGN KEY (preferred_language_id) REFERENCES Programming_Language(language_id)
);

CREATE TABLE Tutor_Course_Rate (
    rate_id INT PRIMARY KEY IDENTITY(1,1),
    tutor_id INT NOT NULL,
    course_id INT NOT NULL,
    hourly_rate DECIMAL(10,2) NOT NULL,
    admin_set_min_hourly_rate DECIMAL(10,2),
    admin_set_max_hourly_rate DECIMAL(10,2),
    FOREIGN KEY (tutor_id) REFERENCES Tutor(tutor_id),
    FOREIGN KEY (course_id) REFERENCES Course(course_id)
);

CREATE TABLE Student_Course_Fee (
    fee_id INT PRIMARY KEY IDENTITY(1,1),
    student_id INT NOT NULL,
    tutor_id INT NOT NULL,
    course_id INT NOT NULL,
    total_fee DECIMAL(10,2) NOT NULL,
    created_date DATETIME DEFAULT GETDATE(),
    fee_responsibility VARCHAR(20) NOT NULL DEFAULT 'Parent',
    FOREIGN KEY (student_id) REFERENCES Student(student_id),
    FOREIGN KEY (tutor_id) REFERENCES Tutor(tutor_id),
    FOREIGN KEY (course_id) REFERENCES Course(course_id),
    UNIQUE (student_id, tutor_id, course_id)
);

CREATE TABLE Request_Group (
    request_group_id INT PRIMARY KEY IDENTITY(1,1),
    student_id INT NOT NULL,
    course_id INT NOT NULL,
    created_date DATETIME DEFAULT GETDATE(),
    status VARCHAR(30) NOT NULL, -- Searching / Accepted / Rejected / Expired / Cancelled
    current_request_id INT NULL,
    FOREIGN KEY (student_id) REFERENCES Student(student_id),
    FOREIGN KEY (course_id) REFERENCES Course(course_id)
);

CREATE TABLE Student_Course_Content (
    content_id INT PRIMARY KEY IDENTITY(1,1),
    student_id INT NOT NULL,
    course_id INT NOT NULL,
    title VARCHAR(150) NOT NULL,
    file_name VARCHAR(255),
    file_path VARCHAR(500),
    description VARCHAR(500),
    uploaded_date DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (student_id) REFERENCES Student(student_id),
    FOREIGN KEY (course_id) REFERENCES Course(course_id)
);

CREATE TABLE Student_Friend (
    friendship_id INT PRIMARY KEY IDENTITY(1,1),
    student_id INT NOT NULL,
    friend_student_id INT NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Pending'
        CHECK (status IN ('Pending', 'Accepted', 'Rejected', 'Blocked')),
    requested_date DATETIME DEFAULT GETDATE(),
    accepted_date DATETIME NULL,
    FOREIGN KEY (student_id) REFERENCES Student(student_id),
    FOREIGN KEY (friend_student_id) REFERENCES Student(student_id),
    CHECK (student_id <> friend_student_id)
);

CREATE TABLE Study_Group (
    study_group_id INT PRIMARY KEY IDENTITY(1,1),
    group_name VARCHAR(100) NOT NULL,
    created_by_student_id INT NOT NULL,
    course_id INT NOT NULL,
    tutor_id INT NULL,
    max_students INT NOT NULL DEFAULT 10,
    status VARCHAR(20) NOT NULL DEFAULT 'Open'
        CHECK (status IN ('Open', 'Full', 'Active', 'Completed', 'Cancelled')),
    created_date DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (created_by_student_id) REFERENCES Student(student_id),
    FOREIGN KEY (course_id) REFERENCES Course(course_id),
    FOREIGN KEY (tutor_id) REFERENCES Tutor(tutor_id),
    CHECK (max_students <= 10)
);

CREATE TABLE Tutor_Previous_Teacher (
    previous_teacher_id INT PRIMARY KEY IDENTITY(1,1),
    tutor_id INT NOT NULL,
    teacher_name VARCHAR(150) NOT NULL,
    institute VARCHAR(150) NOT NULL,
    course_id INT NULL,
    study_year INT NULL,
    description VARCHAR(500) NULL,
    created_date DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (tutor_id) REFERENCES Tutor(tutor_id),
    FOREIGN KEY (course_id) REFERENCES Course(course_id)
);

CREATE TABLE Course_Code (
    course_code_id INT PRIMARY KEY IDENTITY(1,1),
    course_id INT NOT NULL,
    institute VARCHAR(150) NOT NULL,
    course_code VARCHAR(50) NOT NULL,
    program VARCHAR(100) NULL,
    description VARCHAR(500) NULL,
    FOREIGN KEY (course_id) REFERENCES Course(course_id),
    CONSTRAINT UQ_Course_Code UNIQUE (institute, course_code, program)
);

-- ==========================================
-- 4. LEVEL 3 DEPENDENCIES
-- ==========================================

CREATE TABLE Payment (
    payment_id INT PRIMARY KEY IDENTITY(1,1),
    fee_id INT,
    amount DECIMAL(10,2),
    payment_type VARCHAR(20),   -- Full / Partial
    payment_date DATETIME DEFAULT GETDATE(),
    parent_status VARCHAR(20),  -- Sent
    tutor_status VARCHAR(20),   -- Pending / Received / NotReceived
    remarks VARCHAR(200),
    FOREIGN KEY (fee_id) REFERENCES Student_Course_Fee(fee_id)
);

CREATE TABLE Feedback (
    feedback_id INT PRIMARY KEY IDENTITY(1,1),
    student_id INT,
    tutor_id INT,
    course_id INT,
    rating INT CHECK (rating BETWEEN 1 AND 5),
    comment VARCHAR(255),
    feedback_date DATETIME DEFAULT GETDATE(),
    feedback_by NVARCHAR(20),
    FOREIGN KEY (student_id) REFERENCES Student(student_id),
    FOREIGN KEY (tutor_id) REFERENCES Tutor(tutor_id),
    FOREIGN KEY (course_id) REFERENCES Course(course_id)
);

CREATE TABLE Study_Group_Member (
    group_member_id INT PRIMARY KEY IDENTITY(1,1),
    study_group_id INT NOT NULL,
    student_id INT NOT NULL,
    joined_date DATETIME DEFAULT GETDATE(),
    status VARCHAR(20) NOT NULL DEFAULT 'Active'
        CHECK (status IN ('Active', 'Left', 'Removed')),
    FOREIGN KEY (study_group_id) REFERENCES Study_Group(study_group_id),
    FOREIGN KEY (student_id) REFERENCES Student(student_id),
    UNIQUE (study_group_id, student_id)
);

CREATE TABLE Study_Group_Invitation (
    invitation_id INT PRIMARY KEY IDENTITY(1,1),
    study_group_id INT NOT NULL,
    invited_student_id INT NOT NULL,
    invited_by_student_id INT NOT NULL,
    invitation_date DATETIME DEFAULT GETDATE(),
    status VARCHAR(20) NOT NULL DEFAULT 'Pending'
        CHECK (status IN ('Pending', 'Accepted', 'Rejected')),
    FOREIGN KEY (study_group_id) REFERENCES Study_Group(study_group_id),
    FOREIGN KEY (invited_student_id) REFERENCES Student(student_id),
    FOREIGN KEY (invited_by_student_id) REFERENCES Student(student_id)
);

CREATE TABLE LT_Room_Booking (
    lt_booking_id INT PRIMARY KEY IDENTITY(1,1),
    lt_room_id INT NOT NULL,
    tutor_id INT NOT NULL,
    course_id INT NOT NULL,
    study_group_id INT NULL,
    day VARCHAR(20) NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    class_date DATE NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Booked'
        CHECK (status IN ('Booked', 'Cancelled', 'Completed')),
    created_date DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (lt_room_id) REFERENCES LT_Room(lt_room_id),
    FOREIGN KEY (tutor_id) REFERENCES Tutor(tutor_id),
    FOREIGN KEY (course_id) REFERENCES Course(course_id),
    FOREIGN KEY (study_group_id) REFERENCES Study_Group(study_group_id),
    CHECK (start_time < end_time)
);

CREATE TABLE Tutor_Course_Evidence (
    evidence_id INT PRIMARY KEY IDENTITY(1,1),
    tutor_id INT NOT NULL,
    course_id INT NOT NULL,
    evidence_type VARCHAR(30) NOT NULL,
    file_name VARCHAR(255) NOT NULL,
    file_path VARCHAR(500) NOT NULL,
    uploaded_date DATETIME DEFAULT GETDATE(),
    verification_status VARCHAR(20) NOT NULL DEFAULT 'Pending',
    verified_by INT NULL,
    verified_date DATETIME NULL,
    remarks VARCHAR(500) NULL,
    FOREIGN KEY (tutor_id, course_id) REFERENCES Tutor_Course(tutor_id, course_id),
    FOREIGN KEY (verified_by) REFERENCES Users(user_id),
    CHECK (evidence_type IN ('Transcript', 'Certificate', 'Other')),
    CHECK (verification_status IN ('Pending', 'Verified', 'Rejected'))
);

CREATE TABLE Request_Course_Plan (
    plan_id INT PRIMARY KEY IDENTITY(1,1),
    request_group_id INT NOT NULL UNIQUE,
    original_duration_weeks INT NOT NULL,
    original_classes_per_week INT NOT NULL,
    requested_duration_weeks INT NOT NULL,
    requested_classes_per_week INT NOT NULL,
    total_classes INT NOT NULL,
    plan_type VARCHAR(20) NOT NULL,
    start_date DATE NULL,
    target_end_date DATE NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Pending',
    created_date DATETIME DEFAULT GETDATE(),
    tutor_remarks VARCHAR(500) NULL,
    approved_date DATETIME NULL,
    approved_by_tutor_id INT NULL,
    class_duration_minutes INT NULL,
    FOREIGN KEY (approved_by_tutor_id) REFERENCES Tutor(tutor_id),
    FOREIGN KEY (request_group_id) REFERENCES Request_Group(request_group_id),
    CHECK (original_duration_weeks > 0),
    CHECK (original_classes_per_week > 0),
    CHECK (requested_duration_weeks > 0),
    CHECK (requested_classes_per_week > 0),
    CHECK (total_classes > 0),
    CHECK (plan_type IN ('Normal', 'Accelerated')),
    CHECK (status IN ('Pending', 'Approved', 'Rejected', 'Active', 'Completed'))
);

CREATE TABLE Tutor_Course_Programming_Language (
    tutor_id INT NOT NULL,
    course_id INT NOT NULL,
    language_id INT NOT NULL,
    PRIMARY KEY (tutor_id, course_id, language_id),
    FOREIGN KEY (tutor_id, course_id) REFERENCES Tutor_Course(tutor_id, course_id),
    FOREIGN KEY (language_id) REFERENCES Programming_Language(language_id)
);

-- ==========================================
-- 5. LEVEL 4 DEPENDENCIES
-- ==========================================

CREATE TABLE Request (
    request_id INT PRIMARY KEY IDENTITY(1,1),
    student_id INT,
    tutor_id INT,
    course_id INT,
    request_date DATETIME DEFAULT GETDATE(),
    Status VARCHAR(50),
    Time VARCHAR(100),
    class_date DATE,
    day VARCHAR(20),
    request_type VARCHAR(50), -- Normal / Reschedule / Preschedule
    parent_request_id INT NULL, -- Original class reference
    learning_mode VARCHAR(20),      -- FullTime / SpecificTime
    learning_duration INT NULL,     -- e.g. 2
    learning_duration_unit VARCHAR(20) NULL, -- Days / Weeks / Months
    request_group_id INT NULL,
    tutor_sequence INT NULL,
    response_deadline DATETIME NULL,
    study_group_id INT NULL,
    FOREIGN KEY (request_group_id) REFERENCES Request_Group(request_group_id),
    FOREIGN KEY (student_id) REFERENCES Student(student_id),
    FOREIGN KEY (tutor_id) REFERENCES Tutor(tutor_id),
    FOREIGN KEY (course_id) REFERENCES Course(course_id),
    FOREIGN KEY (study_group_id) REFERENCES Study_Group(study_group_id)
);

CREATE TABLE Course_Plan_Session (
    session_id INT PRIMARY KEY IDENTITY(1,1),
    plan_id INT NOT NULL,
    class_number INT NOT NULL,
    week_number INT NOT NULL,
    class_date DATE NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Scheduled',
    created_date DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (plan_id) REFERENCES Request_Course_Plan(plan_id),
    CHECK (status IN ('Scheduled', 'Completed', 'Cancelled', 'Missed')),
    CHECK (start_time < end_time),
    UNIQUE (plan_id, class_number)
);


-- ==========================================
-- 6. USEFUL SEARCH INDEXES
-- ==========================================

CREATE INDEX IX_PreviousTeacher_Name
ON Tutor_Previous_Teacher(teacher_name);

CREATE INDEX IX_CourseCode_Code
ON Course_Code(course_code);

CREATE INDEX IX_CourseEvidence_Status
ON Tutor_Course_Evidence(verification_status);

CREATE INDEX IX_TutorCourse_Verification
ON Tutor_Course(grade_verification_status);

INSERT INTO Programming_Language (language_name)
VALUES
('C'),
('C++'),
('Java'),
('Python'),
('C#'),
('JavaScript'),
('PHP'),
('Dart'),
('Kotlin'),
('Swift'),
('SQL');
INSERT INTO Users
(
    full_name,
    email,
    phone,
    cnic,
    password,
    role
)
VALUES
(
    'Admin',
    'admin@gmail.com',
    '03001234567',
    '12345-1234567-1',
    '123',
    'Admin'
);
--changing Tutor table
ALTER TABLE Tutor
ADD
    unblock_request_status VARCHAR(20) NULL,
    unblock_request_reason VARCHAR(1000) NULL,
    unblock_requested_at DATETIME NULL,
    unblock_admin_remarks VARCHAR(1000) NULL,
    unblock_reviewed_at DATETIME NULL,
    unblock_reviewed_by INT NULL;

ALTER TABLE Tutor
ADD CONSTRAINT FK_Tutor_UnblockReviewedBy
FOREIGN KEY (unblock_reviewed_by)
REFERENCES Users(user_id);

ALTER TABLE Tutor
ADD CONSTRAINT CK_Tutor_UnblockRequestStatus
CHECK (
    unblock_request_status IS NULL
    OR unblock_request_status IN ('Pending', 'Approved', 'Rejected')
);

--changing student table

ALTER TABLE Student
ADD
    unblock_request_status VARCHAR(20) NULL,
    unblock_request_reason VARCHAR(1000) NULL,
    unblock_requested_at DATETIME NULL,
    unblock_admin_remarks VARCHAR(1000) NULL,
    unblock_reviewed_at DATETIME NULL,
    unblock_reviewed_by INT NULL;

-- Admin user who reviews the request
ALTER TABLE Student
ADD CONSTRAINT FK_Student_UnblockReviewedBy
FOREIGN KEY (unblock_reviewed_by)
REFERENCES Users(user_id);

-- Only allow valid request statuses
ALTER TABLE Student
ADD CONSTRAINT CK_Student_UnblockRequestStatus
CHECK (
    unblock_request_status IS NULL
    OR unblock_request_status IN ('Pending', 'Approved', 'Rejected')
);
