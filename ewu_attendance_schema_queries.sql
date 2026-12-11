-- ============================================================
-- 1. TABLES (10 Tables)
-- ============================================================

-- 1. Department Table
CREATE TABLE Department (
    Dept_ID   NCHAR(15) PRIMARY KEY,
    Dept_Name NVARCHAR2(100) NOT NULL UNIQUE
);

-- 2. Term Table
CREATE TABLE Term (
    Term_ID   NCHAR(15) PRIMARY KEY,
    Term_Name NVARCHAR2(20) NOT NULL CHECK (Term_Name IN ('Spring', 'Summer', 'Fall')),
    Term_Year NUMBER(10) NOT NULL CHECK (Term_Year >= 2020)
);

-- 3. Students Table
CREATE TABLE Students (
    Student_ID         NCHAR(15) PRIMARY KEY,
    Full_Name          NVARCHAR2(100) NOT NULL,
    Contact_Mail       NVARCHAR2(100) NOT NULL UNIQUE,
    Department_Dept_ID NCHAR(15) NOT NULL,
    CONSTRAINT Students_Department_FK FOREIGN KEY (Department_Dept_ID) REFERENCES Department(Dept_ID)
);

-- 4. Instructor Table
CREATE TABLE Instructor (
    Instructor_ID      NUMBER(10) PRIMARY KEY,
    Full_Name          NVARCHAR2(100) NOT NULL,
    Contact_Mail       NVARCHAR2(100) NOT NULL UNIQUE,
    Department_Dept_ID NCHAR(15) NOT NULL,
    CONSTRAINT Instructor_Department_FK FOREIGN KEY (Department_Dept_ID) REFERENCES Department(Dept_ID)
);

-- 5. Course Table
CREATE TABLE Course (
    Course_Code        NCHAR(15) PRIMARY KEY,
    Course_Title       NVARCHAR2(100) NOT NULL,
    Credits            NUMBER(3,1) NOT NULL CHECK (Credits > 0),
    Department_Dept_ID NCHAR(15) NOT NULL,
    CONSTRAINT Course_Department_FK FOREIGN KEY (Department_Dept_ID) REFERENCES Department(Dept_ID)
);

-- 6. Offering Table
CREATE TABLE Offering (
    Offer_No                 NUMBER(10) PRIMARY KEY,
    Room_No                  NVARCHAR2(20) NOT NULL,
    Time_Slot                NVARCHAR2(100) NOT NULL,
    Term_Term_ID             NCHAR(15) NOT NULL,
    Course_Course_Code       NCHAR(15) NOT NULL,
    Instructor_Instructor_ID NUMBER(10) NOT NULL,
    CONSTRAINT Offering_Term_FK FOREIGN KEY (Term_Term_ID) REFERENCES Term(Term_ID),
    CONSTRAINT Offering_Course_FK FOREIGN KEY (Course_Course_Code) REFERENCES Course(Course_Code),
    CONSTRAINT Offering_Instructor_FK FOREIGN KEY (Instructor_Instructor_ID) REFERENCES Instructor(Instructor_ID)
);

-- 7. Registration Table
CREATE TABLE Registration (
    Reg_ID              NUMBER(10) PRIMARY KEY,
    Reg_Date            DATE NOT NULL,
    Offering_Offer_No   NUMBER(10) NOT NULL,
    Students_Student_ID NCHAR(15) NOT NULL,
    CONSTRAINT Registration_Offering_FK FOREIGN KEY (Offering_Offer_No) REFERENCES Offering(Offer_No),
    CONSTRAINT Registration_Students_FK FOREIGN KEY (Students_Student_ID) REFERENCES Students(Student_ID),
    CONSTRAINT Reg_Unique_Student_Offer UNIQUE (Offering_Offer_No, Students_Student_ID)
);

-- 8. Lecture Table
CREATE TABLE Lecture (
    Lecture_ID        NUMBER(10) PRIMARY KEY,
    Lec_Date          DATE NOT NULL,
    Topic_Name        NVARCHAR2(100) NOT NULL,
    Offering_Offer_No NUMBER(10) NOT NULL,
    CONSTRAINT Lecture_Offering_FK FOREIGN KEY (Offering_Offer_No) REFERENCES Offering(Offer_No)
);

-- 9. Presence (Attendance) Table
CREATE TABLE Presence (
    Presence_ID         NUMBER(10) PRIMARY KEY,
    Status              NVARCHAR2(20) NOT NULL CHECK (Status IN ('Present', 'Absent', 'Late', 'Excused')),
    Students_Student_ID NCHAR(15) NOT NULL,
    Lecture_Lecture_ID  NUMBER(10) NOT NULL,
    CONSTRAINT Presence_Students_FK FOREIGN KEY (Students_Student_ID) REFERENCES Students(Student_ID),
    CONSTRAINT Presence_Lecture_FK FOREIGN KEY (Lecture_Lecture_ID) REFERENCES Lecture(Lecture_ID),
    CONSTRAINT Presence_Unique_Stu_Lec UNIQUE (Students_Student_ID, Lecture_Lecture_ID)
);

-- 10. Leave_Request Table
CREATE TABLE Leave_Request (
    Leave_ID            NUMBER(10) PRIMARY KEY,
    Start_Date          DATE NOT NULL,
    End_Date            DATE NOT NULL,
    Reason              NVARCHAR2(100) NOT NULL,
    Approval_Status     NVARCHAR2(20) NOT NULL CHECK (Approval_Status IN ('Pending', 'Approved', 'Rejected')),
    Students_Student_ID NCHAR(15) NOT NULL,
    CONSTRAINT Leave_Request_Students_FK FOREIGN KEY (Students_Student_ID) REFERENCES Students(Student_ID),
    CONSTRAINT Leave_Date_Check CHECK (End_Date >= Start_Date)
);


-- ============================================================
-- 2. TRIGGER (Requires sequence presence_seq)
-- ============================================================

CREATE OR REPLACE TRIGGER trg_block_unenrolled_attendance
BEFORE INSERT OR UPDATE ON PRESENCE
FOR EACH ROW
DECLARE
    v_offer_no   LECTURE.OFFERING_OFFER_NO%TYPE;
    v_enrolled   NUMBER;
BEGIN
    -- Auto-generate PRESENCE_ID if null during insert
    IF INSERTING AND :NEW.PRESENCE_ID IS NULL THEN
        :NEW.PRESENCE_ID := presence_seq.NEXTVAL;
    END IF;

    -- Fetch course offering for the lecture
    SELECT OFFERING_OFFER_NO
    INTO v_offer_no
    FROM LECTURE
    WHERE LECTURE_ID = :NEW.LECTURE_LECTURE_ID;

    -- Check if student is registered for the offering
    SELECT COUNT(*)
    INTO v_enrolled
    FROM REGISTRATION
    WHERE STUDENTS_STUDENT_ID = :NEW.STUDENTS_STUDENT_ID
      AND OFFERING_OFFER_NO   = v_offer_no;

    -- Block attendance if student is not enrolled
    IF v_enrolled = 0 THEN
        RAISE_APPLICATION_ERROR(
            -20001,
            'Attendance blocked: This student is not enrolled in this course offering.'
        );
    END IF;
END;
/


-- ============================================================
-- 3. JOIN QUERY
-- ============================================================

SELECT 
    s.STUDENT_ID,
    s.FULL_NAME        AS STUDENT_NAME,
    c.COURSE_CODE,
    c.COURSE_TITLE,
    o.ROOM_NO,
    i.FULL_NAME        AS INSTRUCTOR_NAME,
    r.REG_DATE
FROM REGISTRATION r
JOIN STUDENTS s   ON r.STUDENTS_STUDENT_ID      = s.STUDENT_ID
JOIN OFFERING o   ON r.OFFERING_OFFER_NO        = o.OFFER_NO
JOIN COURSE c     ON o.COURSE_COURSE_CODE       = c.COURSE_CODE
JOIN INSTRUCTOR i ON o.INSTRUCTOR_INSTRUCTOR_ID = i.INSTRUCTOR_ID
ORDER BY r.REG_ID;











