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


select * From Users
select * From Tutor
select * From Tutor
--New tables for task

USE HouseofTutor;
GO

-- =============================================
-- 1. COURSE TOPICS
-- =============================================

CREATE TABLE Course_Topic
(
    topic_id INT IDENTITY(1,1) PRIMARY KEY,

    course_id INT NOT NULL,

    topic_name VARCHAR(200) NOT NULL,

    description VARCHAR(500) NULL,

    topic_order INT NULL,

    status VARCHAR(20) NOT NULL DEFAULT 'Active',

    created_date DATETIME DEFAULT GETDATE(),

    FOREIGN KEY (course_id)
        REFERENCES Course(course_id),

    CONSTRAINT CK_CourseTopic_Status
        CHECK (status IN ('Active', 'Inactive')),

    CONSTRAINT UQ_Course_Topic
        UNIQUE (course_id, topic_name)
);
GO


-- =============================================
-- 2. GROUP CLASS
-- Stores every actual group class conducted
-- =============================================

CREATE TABLE Group_Class
(
    group_class_id INT IDENTITY(1,1) PRIMARY KEY,

    study_group_id INT NOT NULL,

    tutor_id INT NOT NULL,

    course_id INT NOT NULL,

    class_date DATE NOT NULL,

    start_time TIME NOT NULL,

    end_time TIME NOT NULL,

    status VARCHAR(20) NOT NULL DEFAULT 'Scheduled',

    remarks VARCHAR(500) NULL,

    created_date DATETIME DEFAULT GETDATE(),

    FOREIGN KEY (study_group_id)
        REFERENCES Study_Group(study_group_id),

    FOREIGN KEY (tutor_id)
        REFERENCES Tutor(tutor_id),

    FOREIGN KEY (course_id)
        REFERENCES Course(course_id),

    CONSTRAINT CK_GroupClass_Status
        CHECK (status IN
        ('Scheduled', 'Completed', 'Cancelled')),

    CHECK (start_time < end_time)
);
GO


-- =============================================
-- 3. GROUP CLASS TOPICS
-- Multiple topics can be taught in one class
-- =============================================

CREATE TABLE Group_Class_Topic
(
    group_class_topic_id INT IDENTITY(1,1) PRIMARY KEY,

    group_class_id INT NOT NULL,

    topic_id INT NOT NULL,

    created_date DATETIME DEFAULT GETDATE(),

    FOREIGN KEY (group_class_id)
        REFERENCES Group_Class(group_class_id),

    FOREIGN KEY (topic_id)
        REFERENCES Course_Topic(topic_id),

    CONSTRAINT UQ_GroupClass_Topic
        UNIQUE (group_class_id, topic_id)
);
GO


-- =============================================
-- 4. GROUP CLASS ATTENDANCE
-- One attendance record per student per class
-- =============================================

CREATE TABLE Group_Class_Attendance
(
    attendance_id INT IDENTITY(1,1) PRIMARY KEY,

    group_class_id INT NOT NULL,

    student_id INT NOT NULL,

    attendance_status VARCHAR(20) NOT NULL,

    marked_by_tutor_id INT NOT NULL,

    marked_date DATETIME DEFAULT GETDATE(),

    remarks VARCHAR(300) NULL,

    FOREIGN KEY (group_class_id)
        REFERENCES Group_Class(group_class_id),

    FOREIGN KEY (student_id)
        REFERENCES Student(student_id),

    FOREIGN KEY (marked_by_tutor_id)
        REFERENCES Tutor(tutor_id),

    CONSTRAINT CK_Attendance_Status
        CHECK (attendance_status IN
        ('Present', 'Absent', 'Late', 'Excused')),

    CONSTRAINT UQ_Class_Student_Attendance
        UNIQUE (group_class_id, student_id)
);
GO


-- =============================================
-- 5. MAKEUP CLASS
-- Tutor creates make-up classes for missed topics
-- =============================================

CREATE TABLE Makeup_Class
(
    makeup_class_id INT IDENTITY(1,1) PRIMARY KEY,

    tutor_id INT NOT NULL,

    course_id INT NOT NULL,

    study_group_id INT NOT NULL,

    class_date DATE NOT NULL,

    start_time TIME NOT NULL,

    end_time TIME NOT NULL,

    status VARCHAR(20) NOT NULL DEFAULT 'Scheduled',

    remarks VARCHAR(500) NULL,

    created_date DATETIME DEFAULT GETDATE(),

    FOREIGN KEY (tutor_id)
        REFERENCES Tutor(tutor_id),

    FOREIGN KEY (course_id)
        REFERENCES Course(course_id),

    FOREIGN KEY (study_group_id)
        REFERENCES Study_Group(study_group_id),

    CONSTRAINT CK_MakeupClass_Status
        CHECK (status IN
        ('Scheduled', 'Completed', 'Cancelled')),

    CHECK (start_time < end_time)
);
GO


-- =============================================
-- 6. MAKEUP CLASS TOPICS
-- One make-up class can cover multiple topics
-- =============================================

CREATE TABLE Makeup_Class_Topic
(
    makeup_topic_id INT IDENTITY(1,1) PRIMARY KEY,

    makeup_class_id INT NOT NULL,

    topic_id INT NOT NULL,

    FOREIGN KEY (makeup_class_id)
        REFERENCES Makeup_Class(makeup_class_id),

    FOREIGN KEY (topic_id)
        REFERENCES Course_Topic(topic_id),

    CONSTRAINT UQ_Makeup_Topic
        UNIQUE (makeup_class_id, topic_id)
);
GO


-- =============================================
-- 7. MAKEUP CLASS STUDENTS
-- Multiple students can join one make-up class
-- =============================================

CREATE TABLE Makeup_Class_Student
(
    makeup_student_id INT IDENTITY(1,1) PRIMARY KEY,

    makeup_class_id INT NOT NULL,

    student_id INT NOT NULL,

    invitation_status VARCHAR(20) NOT NULL DEFAULT 'Invited',

    attendance_status VARCHAR(20) NULL,

    selected_date DATETIME DEFAULT GETDATE(),

    remarks VARCHAR(300) NULL,

    FOREIGN KEY (makeup_class_id)
        REFERENCES Makeup_Class(makeup_class_id),

    FOREIGN KEY (student_id)
        REFERENCES Student(student_id),

    CONSTRAINT CK_Makeup_Invitation_Status
        CHECK (invitation_status IN
        ('Invited', 'Accepted', 'Rejected')),

    CONSTRAINT CK_Makeup_Attendance_Status
        CHECK (attendance_status IS NULL OR
        attendance_status IN
        ('Present', 'Absent', 'Late', 'Excused')),

    CONSTRAINT UQ_Makeup_Student
        UNIQUE (makeup_class_id, student_id)
);
GO


-- =============================================
-- 8. IN-APP NOTIFICATIONS
-- Only in-app notifications, no push service
-- =============================================

CREATE TABLE InApp_Notification
(
    notification_id INT IDENTITY(1,1) PRIMARY KEY,

    user_id INT NOT NULL,

    title VARCHAR(150) NOT NULL,

    message VARCHAR(500) NOT NULL,

    notification_type VARCHAR(50) NOT NULL,

    reference_id INT NULL,

    is_read BIT NOT NULL DEFAULT 0,

    created_date DATETIME DEFAULT GETDATE(),

    FOREIGN KEY (user_id)
        REFERENCES Users(user_id)
);
GO


-- =============================================
-- 9. PARENT-STUDENT RELATIONSHIP
-- Required to securely show children's attendance
-- =============================================

CREATE TABLE Parent_Student
(
    parent_student_id INT IDENTITY(1,1) PRIMARY KEY,

    parent_user_id INT NOT NULL,

    student_id INT NOT NULL,

    relationship VARCHAR(30) NULL,

    created_date DATETIME DEFAULT GETDATE(),

    FOREIGN KEY (parent_user_id)
        REFERENCES Users(user_id),

    FOREIGN KEY (student_id)
        REFERENCES Student(student_id),

    CONSTRAINT UQ_Parent_Student
        UNIQUE (parent_user_id, student_id)
);
GO


-- =============================================
-- 10. PERFORMANCE INDEXES
-- =============================================

CREATE INDEX IX_GroupClass_StudyGroup
ON Group_Class(study_group_id, class_date);

CREATE INDEX IX_GroupClassAttendance_Student
ON Group_Class_Attendance(student_id, group_class_id);

CREATE INDEX IX_GroupClassTopic_Class
ON Group_Class_Topic(group_class_id);

CREATE INDEX IX_CourseTopic_Course
ON Course_Topic(course_id, status);

CREATE INDEX IX_MakeupClass_Tutor
ON Makeup_Class(tutor_id, class_date);

CREATE INDEX IX_MakeupStudent_Student
ON Makeup_Class_Student(student_id);

CREATE INDEX IX_Notification_User
ON InApp_Notification(user_id, is_read, created_date);
GO

-- ==========================================
-- 11. USEFUL SEARCH INDEXES
-- ==========================================

CREATE INDEX IX_PreviousTeacher_Name
ON Tutor_Previous_Teacher(teacher_name);

CREATE INDEX IX_CourseCode_Code
ON Course_Code(course_code);

CREATE INDEX IX_CourseEvidence_Status
ON Tutor_Course_Evidence(verification_status);

CREATE INDEX IX_TutorCourse_Verification
ON Tutor_Course(grade_verification_status);






-- Topic-based attendance and make-up classes.
-- Same table definitions as the House of Tutor database script. Safe to run more than
-- once: it only creates what is missing, and changes no existing table or data.

IF OBJECT_ID('dbo.Course_Topic', 'U') IS NULL
CREATE TABLE dbo.Course_Topic
(
    topic_id INT IDENTITY(1,1) PRIMARY KEY,
    course_id INT NOT NULL,
    topic_name VARCHAR(200) NOT NULL,
    description VARCHAR(500) NULL,
    topic_order INT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Active',
    created_date DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (course_id) REFERENCES Course(course_id),
    CONSTRAINT CK_CourseTopic_Status CHECK (status IN ('Active', 'Inactive')),
    CONSTRAINT UQ_Course_Topic UNIQUE (course_id, topic_name)
);
GO

IF OBJECT_ID('dbo.Group_Class', 'U') IS NULL
CREATE TABLE dbo.Group_Class
(
    group_class_id INT IDENTITY(1,1) PRIMARY KEY,
    study_group_id INT NOT NULL,
    tutor_id INT NOT NULL,
    course_id INT NOT NULL,
    class_date DATE NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Scheduled',
    remarks VARCHAR(500) NULL,
    created_date DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (study_group_id) REFERENCES Study_Group(study_group_id),
    FOREIGN KEY (tutor_id) REFERENCES Tutor(tutor_id),
    FOREIGN KEY (course_id) REFERENCES Course(course_id),
    CONSTRAINT CK_GroupClass_Status CHECK (status IN ('Scheduled', 'Completed', 'Cancelled')),
    CHECK (start_time < end_time)
);
GO

IF OBJECT_ID('dbo.Group_Class_Topic', 'U') IS NULL
CREATE TABLE dbo.Group_Class_Topic
(
    group_class_topic_id INT IDENTITY(1,1) PRIMARY KEY,
    group_class_id INT NOT NULL,
    topic_id INT NOT NULL,
    created_date DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (group_class_id) REFERENCES Group_Class(group_class_id),
    FOREIGN KEY (topic_id) REFERENCES Course_Topic(topic_id),
    CONSTRAINT UQ_GroupClass_Topic UNIQUE (group_class_id, topic_id)
);
GO

IF OBJECT_ID('dbo.Group_Class_Attendance', 'U') IS NULL
CREATE TABLE dbo.Group_Class_Attendance
(
    attendance_id INT IDENTITY(1,1) PRIMARY KEY,
    group_class_id INT NOT NULL,
    student_id INT NOT NULL,
    attendance_status VARCHAR(20) NOT NULL,
    marked_by_tutor_id INT NOT NULL,
    marked_date DATETIME DEFAULT GETDATE(),
    remarks VARCHAR(300) NULL,
    FOREIGN KEY (group_class_id) REFERENCES Group_Class(group_class_id),
    FOREIGN KEY (student_id) REFERENCES Student(student_id),
    FOREIGN KEY (marked_by_tutor_id) REFERENCES Tutor(tutor_id),
    CONSTRAINT CK_Attendance_Status CHECK (attendance_status IN ('Present', 'Absent', 'Late', 'Excused')),
    CONSTRAINT UQ_Class_Student_Attendance UNIQUE (group_class_id, student_id)
);
GO

IF OBJECT_ID('dbo.Makeup_Class', 'U') IS NULL
CREATE TABLE dbo.Makeup_Class
(
    makeup_class_id INT IDENTITY(1,1) PRIMARY KEY,
    tutor_id INT NOT NULL,
    course_id INT NOT NULL,
    study_group_id INT NOT NULL,
    class_date DATE NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Scheduled',
    remarks VARCHAR(500) NULL,
    created_date DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (tutor_id) REFERENCES Tutor(tutor_id),
    FOREIGN KEY (course_id) REFERENCES Course(course_id),
    FOREIGN KEY (study_group_id) REFERENCES Study_Group(study_group_id),
    CONSTRAINT CK_MakeupClass_Status CHECK (status IN ('Scheduled', 'Completed', 'Cancelled')),
    CHECK (start_time < end_time)
);
GO

IF OBJECT_ID('dbo.Makeup_Class_Topic', 'U') IS NULL
CREATE TABLE dbo.Makeup_Class_Topic
(
    makeup_topic_id INT IDENTITY(1,1) PRIMARY KEY,
    makeup_class_id INT NOT NULL,
    topic_id INT NOT NULL,
    FOREIGN KEY (makeup_class_id) REFERENCES Makeup_Class(makeup_class_id),
    FOREIGN KEY (topic_id) REFERENCES Course_Topic(topic_id),
    CONSTRAINT UQ_Makeup_Topic UNIQUE (makeup_class_id, topic_id)
);
GO

IF OBJECT_ID('dbo.Makeup_Class_Student', 'U') IS NULL
CREATE TABLE dbo.Makeup_Class_Student
(
    makeup_student_id INT IDENTITY(1,1) PRIMARY KEY,
    makeup_class_id INT NOT NULL,
    student_id INT NOT NULL,
    invitation_status VARCHAR(20) NOT NULL DEFAULT 'Invited',
    attendance_status VARCHAR(20) NULL,
    selected_date DATETIME DEFAULT GETDATE(),
    remarks VARCHAR(300) NULL,
    FOREIGN KEY (makeup_class_id) REFERENCES Makeup_Class(makeup_class_id),
    FOREIGN KEY (student_id) REFERENCES Student(student_id),
    CONSTRAINT CK_Makeup_Invitation_Status CHECK (invitation_status IN ('Invited', 'Accepted', 'Rejected')),
    CONSTRAINT CK_Makeup_Attendance_Status CHECK (attendance_status IS NULL OR
        attendance_status IN ('Present', 'Absent', 'Late', 'Excused')),
    CONSTRAINT UQ_Makeup_Student UNIQUE (makeup_class_id, student_id)
);
GO

IF OBJECT_ID('dbo.InApp_Notification', 'U') IS NULL
CREATE TABLE dbo.InApp_Notification
(
    notification_id INT IDENTITY(1,1) PRIMARY KEY,
    user_id INT NOT NULL,
    title VARCHAR(150) NOT NULL,
    message VARCHAR(500) NOT NULL,
    notification_type VARCHAR(50) NOT NULL,
    reference_id INT NULL,
    is_read BIT NOT NULL DEFAULT 0,
    created_date DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (user_id) REFERENCES Users(user_id)
);
GO

IF OBJECT_ID('dbo.Parent_Student', 'U') IS NULL
CREATE TABLE dbo.Parent_Student
(
    parent_student_id INT IDENTITY(1,1) PRIMARY KEY,
    parent_user_id INT NOT NULL,
    student_id INT NOT NULL,
    relationship VARCHAR(30) NULL,
    created_date DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (parent_user_id) REFERENCES Users(user_id),
    FOREIGN KEY (student_id) REFERENCES Student(student_id),
    CONSTRAINT UQ_Parent_Student UNIQUE (parent_user_id, student_id)
);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_GroupClass_StudyGroup' AND object_id = OBJECT_ID('dbo.Group_Class'))
    CREATE INDEX IX_GroupClass_StudyGroup ON dbo.Group_Class(study_group_id, class_date);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_GroupClassAttendance_Student' AND object_id = OBJECT_ID('dbo.Group_Class_Attendance'))
    CREATE INDEX IX_GroupClassAttendance_Student ON dbo.Group_Class_Attendance(student_id, group_class_id);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_GroupClassTopic_Class' AND object_id = OBJECT_ID('dbo.Group_Class_Topic'))
    CREATE INDEX IX_GroupClassTopic_Class ON dbo.Group_Class_Topic(group_class_id);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CourseTopic_Course' AND object_id = OBJECT_ID('dbo.Course_Topic'))
    CREATE INDEX IX_CourseTopic_Course ON dbo.Course_Topic(course_id, status);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_MakeupClass_Tutor' AND object_id = OBJECT_ID('dbo.Makeup_Class'))
    CREATE INDEX IX_MakeupClass_Tutor ON dbo.Makeup_Class(tutor_id, class_date);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_MakeupStudent_Student' AND object_id = OBJECT_ID('dbo.Makeup_Class_Student'))
    CREATE INDEX IX_MakeupStudent_Student ON dbo.Makeup_Class_Student(student_id);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Notification_User' AND object_id = OBJECT_ID('dbo.InApp_Notification'))
    CREATE INDEX IX_Notification_User ON dbo.InApp_Notification(user_id, is_read, created_date);
GO

/* Holiday and leave management. Run once on HouseofTutorDb (safe to run again).
   Adds one table and one notification type. No existing data is changed. */
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

IF OBJECT_ID('dbo.Tutor_Leave') IS NULL
BEGIN
    CREATE TABLE dbo.Tutor_Leave
    (
        leave_id    int IDENTITY(1,1) NOT NULL CONSTRAINT PK_Tutor_Leave PRIMARY KEY,
        tutor_id    int NOT NULL CONSTRAINT FK_Tutor_Leave_Tutor REFERENCES dbo.Tutor(tutor_id),
        start_date  date NOT NULL,
        end_date    date NULL,
        start_time  time(0) NULL,
        end_time    time(0) NULL,
        week_day    varchar(3) NULL,
        reason      varchar(30) NOT NULL,
        note        nvarchar(300) NULL,
        created_at  datetime2 NOT NULL CONSTRAINT DF_Tutor_Leave_created DEFAULT (SYSDATETIME()),
        CONSTRAINT CK_Tutor_Leave_dates CHECK
            ((week_day IS NULL AND end_date IS NOT NULL AND end_date >= start_date)
             OR (week_day IS NOT NULL AND end_date IS NULL)),
        CONSTRAINT CK_Tutor_Leave_times CHECK
            ((start_time IS NULL AND end_time IS NULL)
             OR (start_time IS NOT NULL AND end_time IS NOT NULL AND end_time > start_time)),
        CONSTRAINT CK_Tutor_Leave_weekday CHECK
            (week_day IS NULL OR week_day IN ('Mon','Tue','Wed','Thu','Fri','Sat','Sun'))
    );
    CREATE INDEX IX_Tutor_Leave_tutor ON dbo.Tutor_Leave(tutor_id, start_date);
END;

DECLARE @name sysname, @definition nvarchar(max);
SELECT @name = name, @definition = definition FROM sys.check_constraints
WHERE parent_object_id = OBJECT_ID('dbo.Notification') AND definition LIKE '%notification_type%';
IF @name IS NOT NULL AND @definition NOT LIKE '%''TutorLeave''%'
BEGIN
    DECLARE @sql nvarchar(max) =
        N'ALTER TABLE dbo.Notification DROP CONSTRAINT ' + QUOTENAME(@name) + N';' +
        N'ALTER TABLE dbo.Notification WITH CHECK ADD CONSTRAINT ' + QUOTENAME(@name) +
        N' CHECK (' + @definition + N' OR [notification_type]=''TutorLeave'');';
    EXEC sys.sp_executesql @sql;
END;

COMMIT TRANSACTION;

/* In-app notifications for announcements. Run once on HouseofTutorDb (safe to run again).
   Run after StudyPlan.sql.
   Allows one more notification type. No tables or existing data are changed. */
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

DECLARE @name sysname, @definition nvarchar(max);
SELECT @name = name, @definition = definition FROM sys.check_constraints
WHERE parent_object_id = OBJECT_ID('dbo.Notification') AND definition LIKE '%notification_type%';
IF @name IS NOT NULL AND @definition NOT LIKE '%''Announcement''%'
BEGIN
    DECLARE @sql nvarchar(max) =
        N'ALTER TABLE dbo.Notification DROP CONSTRAINT ' + QUOTENAME(@name) + N';' +
        N'ALTER TABLE dbo.Notification WITH CHECK ADD CONSTRAINT ' + QUOTENAME(@name) +
        N' CHECK (' + @definition + N' OR [notification_type]=''Announcement'');';
    EXEC sys.sp_executesql @sql;
END;

COMMIT TRANSACTION;
PRINT N'Announcement notifications are ready.';


/* Stores every LT room time like "12:00-1:00 pm", the format of the other schedules.
   Run after AnnouncementNotifications.sql. Safe to run more than once.
   Only the time text changes: no rows are added or deleted. */
SET XACT_ABORT ON;
SET NOCOUNT ON;
BEGIN TRANSACTION;

UPDATE r SET r.[time] =
    CONCAT((DATEPART(HOUR, v.ts) + 11) % 12 + 1, ':', RIGHT(CONCAT('0', DATEPART(MINUTE, v.ts)), 2), '-',
           (DATEPART(HOUR, v.te) + 11) % 12 + 1, ':', RIGHT(CONCAT('0', DATEPART(MINUTE, v.te)), 2), ' ',
           CASE WHEN DATEPART(HOUR, v.te) < 12 THEN 'am' ELSE 'pm' END)
FROM dbo.LT_Room_Schedule r
CROSS APPLY (SELECT CHARINDEX('-', r.[time]) AS dash) d
CROSS APPLY (SELECT LTRIM(RTRIM(LEFT(r.[time], NULLIF(d.dash, 0) - 1))) AS s,
                    LTRIM(RTRIM(SUBSTRING(r.[time], d.dash + 1, 50))) AS e) p
CROSS APPLY (SELECT TRY_CONVERT(time, CASE WHEN p.s LIKE '%[ap]m' THEN p.s ELSE p.s + ' ' + RIGHT(p.e, 2) END) AS ts,
                    TRY_CONVERT(time, p.e) AS te) v
WHERE r.[time] LIKE '% - %' AND p.e LIKE '%[ap]m'
  AND v.ts < v.te
  -- one am/pm is written, so both ends share it, or the class ends in the noon hour
  AND (DATEPART(HOUR, v.ts) / 12 = DATEPART(HOUR, v.te) / 12 OR DATEPART(HOUR, v.te) = 12);
PRINT CONCAT('LT_Room_Schedule times changed: ', @@ROWCOUNT);

COMMIT TRANSACTION;
GO
Select * from Course
Select * from Course_Topic










INSERT INTO Course_Topic (
    course_id,
    topic_name,
    description,
    topic_order,
    status,
    created_date
)
VALUES
    (7, 'Functions and Graphs', 'Review of domain, range, transformations, and elementary functions.', 1, 'Active', GETDATE()),
    (7, 'Limits and Continuity', 'Left- and right-hand limits, limit laws, squeeze theorem, and continuity.', 2, 'Active', GETDATE()),
    (7, 'Derivatives and Rates of Change', 'Definition of the derivative, tangent lines, and instantaneous velocity.', 3, 'Active', GETDATE()),
    (7, 'Differentiation Rules', 'Power, product, quotient, and chain rules for algebraic and trig functions.', 4, 'Active', GETDATE()),
    (7, 'Implicit and Logarithmic Differentiation', 'Differentiating implicitly defined curves, exponentials, and logarithms.', 5, 'Active', GETDATE()),
    (7, 'Applications of Derivatives', 'Related rates, linear approximations, L’Hopital’s rule, and optimization.', 6, 'Active', GETDATE()),
    (7, 'Curve Sketching and Mean Value Theorem', 'Rolle’s theorem, MVT, extrema, concavity, and asymptotes.', 7, 'Active', GETDATE()),
    (7, 'Integrals and Antiderivatives', 'Indefinite integrals, Riemann sums, and the Fundamental Theorem of Calculus.', 8, 'Active', GETDATE()),
    (7, 'Integration Techniques', 'U-substitution, integration by parts, partial fractions, and trig integrals.', 9, 'Active', GETDATE()),
    (7, 'Applications of Integration', 'Area between curves, volumes of revolution, arc length, and improper integrals.', 10, 'Active', GETDATE());

