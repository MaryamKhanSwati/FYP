using System;
using System.Collections.Generic;
using Microsoft.EntityFrameworkCore;

namespace HouseofTutorAPI.Models;

public partial class HouseofTutorContext : DbContext
{
    public HouseofTutorContext()
    {
    }

    public HouseofTutorContext(DbContextOptions<HouseofTutorContext> options)
        : base(options)
    {
    }

    public virtual DbSet<Course> Courses { get; set; }

    public virtual DbSet<CourseCode> CourseCodes { get; set; }

    public virtual DbSet<CoursePlanSession> CoursePlanSessions { get; set; }

    public virtual DbSet<Feedback> Feedbacks { get; set; }

    public virtual DbSet<LtRoom> LtRooms { get; set; }

    public virtual DbSet<LtRoomBooking> LtRoomBookings { get; set; }

    public virtual DbSet<LtRoomSchedule> LtRoomSchedules { get; set; }

    public virtual DbSet<Payment> Payments { get; set; }

    public virtual DbSet<ProgrammingLanguage> ProgrammingLanguages { get; set; }

    public virtual DbSet<Request> Requests { get; set; }

    public virtual DbSet<RequestCoursePlan> RequestCoursePlans { get; set; }

    public virtual DbSet<RequestGroup> RequestGroups { get; set; }

    public virtual DbSet<Schedule> Schedules { get; set; }

    public virtual DbSet<Student> Students { get; set; }

    public virtual DbSet<StudentCourse> StudentCourses { get; set; }

    public virtual DbSet<StudentCourseContent> StudentCourseContents { get; set; }

    public virtual DbSet<StudentCourseFee> StudentCourseFees { get; set; }

    public virtual DbSet<StudentFriend> StudentFriends { get; set; }

    public virtual DbSet<StudentSchedule> StudentSchedules { get; set; }

    public virtual DbSet<StudyGroup> StudyGroups { get; set; }

    public virtual DbSet<StudyGroupInvitation> StudyGroupInvitations { get; set; }

    public virtual DbSet<StudyGroupMember> StudyGroupMembers { get; set; }

    public virtual DbSet<Tutor> Tutors { get; set; }

    public virtual DbSet<TutorCourse> TutorCourses { get; set; }

    public virtual DbSet<TutorCourseEvidence> TutorCourseEvidences { get; set; }

    public virtual DbSet<TutorCourseRate> TutorCourseRates { get; set; }

    public virtual DbSet<TutorPreviousTeacher> TutorPreviousTeachers { get; set; }

    public virtual DbSet<TutorCourseProgrammingLanguage> TutorCourseProgrammingLanguages { get; set; }
    public DbSet<RequestSlot> RequestSlots { get; set; }

    public virtual DbSet<User> Users { get; set; }

    public virtual DbSet<CourseTopic> CourseTopics { get; set; }
    public virtual DbSet<GroupClass> GroupClasses { get; set; }
    public virtual DbSet<GroupClassTopic> GroupClassTopics { get; set; }
    public virtual DbSet<GroupClassAttendance> GroupClassAttendances { get; set; }
    public virtual DbSet<MakeupClass> MakeupClasses { get; set; }
    public virtual DbSet<MakeupClassTopic> MakeupClassTopics { get; set; }
    public virtual DbSet<MakeupClassStudent> MakeupClassStudents { get; set; }
    public virtual DbSet<InAppNotification> InAppNotifications { get; set; }
    public virtual DbSet<ParentStudent> ParentStudents { get; set; }

    protected override void OnConfiguring(DbContextOptionsBuilder optionsBuilder) { }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Course>(entity =>
        {
            entity.HasKey(e => e.CourseId).HasName("PK__Course__8F1EF7AEB9F1622F");

            entity.ToTable("Course");

            entity.Property(e => e.CourseId).HasColumnName("course_id");
            entity.Property(e => e.AdminSetMaxHourlyRate)
                .HasColumnType("decimal(10, 2)")
                .HasColumnName("admin_set_max_hourly_rate");
            entity.Property(e => e.AdminSetMinHourlyRate)
                .HasColumnType("decimal(10, 2)")
                .HasColumnName("admin_set_min_hourly_rate");
            entity.Property(e => e.CourseTitle)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("course_title");
            entity.Property(e => e.HasLabComponent).HasColumnName("has_lab_component");
            entity.Property(e => e.StandardClassesPerWeek).HasColumnName("standard_classes_per_week");
            entity.Property(e => e.StandardDurationWeeks).HasColumnName("standard_duration_weeks");
            entity.Property(e => e.TotalStandardClasses)
                .HasComputedColumnSql("([standard_duration_weeks]*[standard_classes_per_week])", true)
                .HasColumnName("total_standard_classes");
        });

        modelBuilder.Entity<CourseCode>(entity =>
        {
            entity.HasKey(e => e.CourseCodeId).HasName("PK__Course_C__ED853DAC522565D9");

            entity.ToTable("Course_Code");

            entity.HasIndex(e => e.CourseCode1, "IX_CourseCode_Code");

            entity.HasIndex(e => new { e.Institute, e.CourseCode1, e.Program }, "UQ_Course_Code").IsUnique();

            entity.Property(e => e.CourseCodeId).HasColumnName("course_code_id");
            entity.Property(e => e.CourseCode1)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("course_code");
            entity.Property(e => e.CourseId).HasColumnName("course_id");
            entity.Property(e => e.Description)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("description");
            entity.Property(e => e.Institute)
                .HasMaxLength(150)
                .IsUnicode(false)
                .HasColumnName("institute");
            entity.Property(e => e.Program)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("program");

            entity.HasOne(d => d.Course).WithMany(p => p.CourseCodes)
                .HasForeignKey(d => d.CourseId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Course_Co__cours__3DE82FB7");
        });

        modelBuilder.Entity<CoursePlanSession>(entity =>
        {
            entity.HasKey(e => e.SessionId).HasName("PK__Course_P__69B13FDCE707B46D");

            entity.ToTable("Course_Plan_Session");

            entity.HasIndex(e => new { e.PlanId, e.ClassNumber }, "UQ__Course_P__35AC26BE9344BB0B").IsUnique();

            entity.Property(e => e.SessionId).HasColumnName("session_id");
            entity.Property(e => e.ClassDate).HasColumnName("class_date");
            entity.Property(e => e.ClassNumber).HasColumnName("class_number");
            entity.Property(e => e.CreatedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("created_date");
            entity.Property(e => e.EndTime).HasColumnName("end_time");
            entity.Property(e => e.PlanId).HasColumnName("plan_id");
            entity.Property(e => e.StartTime).HasColumnName("start_time");
            entity.Property(e => e.Status)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasDefaultValue("Scheduled")
                .HasColumnName("status");
            entity.Property(e => e.WeekNumber).HasColumnName("week_number");

            entity.HasOne(d => d.Plan).WithMany(p => p.CoursePlanSessions)
                .HasForeignKey(d => d.PlanId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Course_Pl__plan___51EF2864");
        });

        modelBuilder.Entity<Feedback>(entity =>
        {
            entity.HasKey(e => e.FeedbackId).HasName("PK__Feedback__7A6B2B8C35A2CDED");

            entity.ToTable("Feedback");

            entity.Property(e => e.FeedbackId).HasColumnName("feedback_id");
            entity.Property(e => e.Comment)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("comment");
            entity.Property(e => e.CourseId).HasColumnName("course_id");
            entity.Property(e => e.FeedbackBy)
                .HasMaxLength(20)
                .HasColumnName("feedback_by");
            entity.Property(e => e.FeedbackDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("feedback_date");
            entity.Property(e => e.Rating).HasColumnName("rating");
            entity.Property(e => e.StudentId).HasColumnName("student_id");
            entity.Property(e => e.TutorId).HasColumnName("tutor_id");

            entity.HasOne(d => d.Course).WithMany(p => p.Feedbacks)
                .HasForeignKey(d => d.CourseId)
                .HasConstraintName("FK__Feedback__course__66603565");

            entity.HasOne(d => d.Student).WithMany(p => p.Feedbacks)
                .HasForeignKey(d => d.StudentId)
                .HasConstraintName("FK__Feedback__studen__6477ECF3");

            entity.HasOne(d => d.Tutor).WithMany(p => p.Feedbacks)
                .HasForeignKey(d => d.TutorId)
                .HasConstraintName("FK__Feedback__tutor___656C112C");
        });

        modelBuilder.Entity<LtRoom>(entity =>
        {
            entity.HasKey(e => e.LtRoomId).HasName("PK__LT_Room__C7493DA17983D96F");

            entity.ToTable("LT_Room");

            entity.HasIndex(e => e.RoomName, "UQ__LT_Room__1B7D99CD7085811F").IsUnique();

            entity.Property(e => e.LtRoomId).HasColumnName("lt_room_id");
            entity.Property(e => e.Capacity)
                .HasDefaultValue(3)
                .HasColumnName("capacity");
            entity.Property(e => e.CreatedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("created_date");
            entity.Property(e => e.RoomName)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("room_name");
            entity.Property(e => e.Status)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasDefaultValue("Active")
                .HasColumnName("status");
        });

        modelBuilder.Entity<LtRoomBooking>(entity =>
        {
            entity.HasKey(e => e.LtBookingId).HasName("PK__LT_Room___4ECCAA7FB90BA073");

            entity.ToTable("LT_Room_Booking");

            entity.Property(e => e.LtBookingId).HasColumnName("lt_booking_id");
            entity.Property(e => e.ClassDate).HasColumnName("class_date");
            entity.Property(e => e.CourseId).HasColumnName("course_id");
            entity.Property(e => e.CreatedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("created_date");
            entity.Property(e => e.Day)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("day");
            entity.Property(e => e.EndTime).HasColumnName("end_time");
            entity.Property(e => e.LtRoomId).HasColumnName("lt_room_id");
            entity.Property(e => e.StartTime).HasColumnName("start_time");
            entity.Property(e => e.Status)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasDefaultValue("Booked")
                .HasColumnName("status");
            entity.Property(e => e.StudyGroupId).HasColumnName("study_group_id");
            entity.Property(e => e.TutorId).HasColumnName("tutor_id");

            entity.HasOne(d => d.Course).WithMany(p => p.LtRoomBookings)
                .HasForeignKey(d => d.CourseId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__LT_Room_B__cours__0C50D423");

            entity.HasOne(d => d.LtRoom).WithMany(p => p.LtRoomBookings)
                .HasForeignKey(d => d.LtRoomId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__LT_Room_B__lt_ro__0A688BB1");

            entity.HasOne(d => d.StudyGroup).WithMany(p => p.LtRoomBookings)
                .HasForeignKey(d => d.StudyGroupId)
                .HasConstraintName("FK__LT_Room_B__study__0D44F85C");

            entity.HasOne(d => d.Tutor).WithMany(p => p.LtRoomBookings)
                .HasForeignKey(d => d.TutorId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__LT_Room_B__tutor__0B5CAFEA");
        });

        modelBuilder.Entity<LtRoomSchedule>(entity =>
        {
            entity.HasKey(e => e.LtScheduleId).HasName("PK__LT_Room___6866EEFA2BF64480");

            entity.ToTable("LT_Room_Schedule");

            entity.Property(e => e.LtScheduleId).HasColumnName("lt_schedule_id");
            entity.Property(e => e.CreatedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("created_date");
            entity.Property(e => e.Day)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("day");
            entity.Property(e => e.EndDate).HasColumnName("end_date");
            entity.Property(e => e.LtRoomId).HasColumnName("lt_room_id");
            entity.Property(e => e.StartDate).HasColumnName("start_date");
            entity.Property(e => e.Status)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasDefaultValue("Available")
                .HasColumnName("status");
            entity.Property(e => e.Time)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("time");

            entity.HasOne(d => d.LtRoom).WithMany(p => p.LtRoomSchedules)
                .HasForeignKey(d => d.LtRoomId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__LT_Room_S__lt_ro__6BE40491");
        });

        modelBuilder.Entity<Payment>(entity =>
        {
            entity.HasKey(e => e.PaymentId).HasName("PK__Payment__ED1FC9EA8811CF21");

            entity.ToTable("Payment");

            entity.Property(e => e.PaymentId).HasColumnName("payment_id");
            entity.Property(e => e.Amount)
                .HasColumnType("decimal(10, 2)")
                .HasColumnName("amount");
            entity.Property(e => e.FeeId).HasColumnName("fee_id");
            entity.Property(e => e.ParentStatus)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("parent_status");
            entity.Property(e => e.PaymentDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("payment_date");
            entity.Property(e => e.PaymentType)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("payment_type");
            entity.Property(e => e.Remarks)
                .HasMaxLength(200)
                .IsUnicode(false)
                .HasColumnName("remarks");
            entity.Property(e => e.TutorStatus)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("tutor_status");

            entity.HasOne(d => d.Fee).WithMany(p => p.Payments)
                .HasForeignKey(d => d.FeeId)
                .HasConstraintName("FK__Payment__fee_id__2645B050");
        });

        modelBuilder.Entity<ProgrammingLanguage>(entity =>
        {
            entity.HasKey(e => e.LanguageId).HasName("PK__Programm__804CF6B324CAF069");

            entity.ToTable("Programming_Language");

            entity.HasIndex(e => e.LanguageName, "UQ__Programm__9CE823832DBD0393").IsUnique();

            entity.Property(e => e.LanguageId).HasColumnName("language_id");
            entity.Property(e => e.LanguageName)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("language_name");
            entity.Property(e => e.Status)
                .HasDefaultValue(true)
                .HasColumnName("status");
        });

        modelBuilder.Entity<Request>(entity =>
        {
            entity.HasKey(e => e.RequestId).HasName("PK__Request__18D3B90F519F4A7A");

            entity.ToTable("Request");

            entity.Property(e => e.RequestId).HasColumnName("request_id");
            entity.Property(e => e.ClassDate).HasColumnName("class_date");
            entity.Property(e => e.OriginalClassDate).HasColumnName("original_class_date");
            entity.Property(e => e.CourseId).HasColumnName("course_id");
            entity.Property(e => e.Day)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("day");
            entity.Property(e => e.LearningDuration).HasColumnName("learning_duration");
            entity.Property(e => e.LearningDurationUnit)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("learning_duration_unit");
            entity.Property(e => e.LearningMode)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("learning_mode");
            entity.Property(e => e.ParentRequestId).HasColumnName("parent_request_id");
            entity.Property(e => e.RequestDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("request_date");
            entity.Property(e => e.RequestGroupId).HasColumnName("request_group_id");
            entity.Property(e => e.RequestType)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("request_type");
            entity.Property(e => e.ResponseDeadline)
                .HasColumnType("datetime")
                .HasColumnName("response_deadline");
            entity.Property(e => e.Status)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.StudentId).HasColumnName("student_id");
            entity.Property(e => e.StudyGroupId).HasColumnName("study_group_id");
            entity.Property(e => e.Time)
                .HasMaxLength(100)
                .IsUnicode(false);
            entity.Property(e => e.TutorId).HasColumnName("tutor_id");
            entity.Property(e => e.TutorSequence).HasColumnName("tutor_sequence");

            entity.HasOne(d => d.Course).WithMany(p => p.Requests)
                .HasForeignKey(d => d.CourseId)
                .HasConstraintName("FK__Request__course___5FB337D6");

            entity.HasOne(d => d.RequestGroup).WithMany(p => p.Requests)
                .HasForeignKey(d => d.RequestGroupId)
                .HasConstraintName("FK_Request_RequestGroup");

            entity.HasOne(d => d.Student).WithMany(p => p.Requests)
                .HasForeignKey(d => d.StudentId)
                .HasConstraintName("FK__Request__student__5DCAEF64");

            entity.HasOne(d => d.StudyGroup).WithMany(p => p.Requests)
                .HasForeignKey(d => d.StudyGroupId)
                .HasConstraintName("FK_Request_Study_Group");

            entity.HasOne(d => d.Tutor).WithMany(p => p.Requests)
                .HasForeignKey(d => d.TutorId)
                .HasConstraintName("FK__Request__tutor_i__5EBF139D");
        });

        modelBuilder.Entity<RequestCoursePlan>(entity =>
        {
            entity.HasKey(e => e.PlanId).HasName("PK__Request___BE9F8F1D949AF30C");

            entity.ToTable("Request_Course_Plan");

            entity.HasIndex(e => e.RequestGroupId, "UQ__Request___30D47C28D307C790").IsUnique();

            entity.Property(e => e.PlanId).HasColumnName("plan_id");
            entity.Property(e => e.ApprovedByTutorId).HasColumnName("approved_by_tutor_id");
            entity.Property(e => e.ApprovedDate)
                .HasColumnType("datetime")
                .HasColumnName("approved_date");
            entity.Property(e => e.ClassDurationMinutes).HasColumnName("class_duration_minutes");
            entity.Property(e => e.CreatedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("created_date");
            entity.Property(e => e.OriginalClassesPerWeek).HasColumnName("original_classes_per_week");
            entity.Property(e => e.OriginalDurationWeeks).HasColumnName("original_duration_weeks");
            entity.Property(e => e.PlanType)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("plan_type");
            entity.Property(e => e.RequestGroupId).HasColumnName("request_group_id");
            entity.Property(e => e.RequestedClassesPerWeek).HasColumnName("requested_classes_per_week");
            entity.Property(e => e.RequestedDurationWeeks).HasColumnName("requested_duration_weeks");
            entity.Property(e => e.StartDate).HasColumnName("start_date");
            entity.Property(e => e.Status)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasDefaultValue("Pending")
                .HasColumnName("status");
            entity.Property(e => e.TargetEndDate).HasColumnName("target_end_date");
            entity.Property(e => e.TotalClasses).HasColumnName("total_classes");
            entity.Property(e => e.TutorRemarks)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("tutor_remarks");

            entity.HasOne(d => d.ApprovedByTutor).WithMany(p => p.RequestCoursePlans)
                .HasForeignKey(d => d.ApprovedByTutorId)
                .HasConstraintName("FK_RequestCoursePlan_Tutor");

            entity.HasOne(d => d.RequestGroup).WithOne(p => p.RequestCoursePlan)
                .HasForeignKey<RequestCoursePlan>(d => d.RequestGroupId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Request_C__reque__43A1090D");
        });

        modelBuilder.Entity<RequestGroup>(entity =>
        {
            entity.HasKey(e => e.RequestGroupId).HasName("PK__Request___30D47C2981974292");

            entity.ToTable("Request_Group");

            entity.Property(e => e.RequestGroupId).HasColumnName("request_group_id");
            entity.Property(e => e.CourseId).HasColumnName("course_id");
            entity.Property(e => e.CreatedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("created_date");
            entity.Property(e => e.CurrentRequestId).HasColumnName("current_request_id");
            entity.Property(e => e.Status)
                .HasMaxLength(30)
                .IsUnicode(false)
                .HasColumnName("status");
            entity.Property(e => e.StudentId).HasColumnName("student_id");

            entity.HasOne(d => d.Course).WithMany(p => p.RequestGroups)
                .HasForeignKey(d => d.CourseId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Request_G__cours__51300E55");

            entity.HasOne(d => d.Student).WithMany(p => p.RequestGroups)
                .HasForeignKey(d => d.StudentId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Request_G__stude__503BEA1C");
        });

        modelBuilder.Entity<Schedule>(entity =>
        {
            entity.HasKey(e => e.ScheduleId).HasName("PK__Schedule__C46A8A6FEF990444");

            entity.ToTable("Schedule");

            entity.Property(e => e.ScheduleId).HasColumnName("schedule_id");
            entity.Property(e => e.Day)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("day");
            entity.Property(e => e.EndDate).HasColumnName("end_date");
            entity.Property(e => e.StartDate).HasColumnName("start_date");
            entity.Property(e => e.Time)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("time");
            entity.Property(e => e.TutorId).HasColumnName("tutor_id");
            entity.Property(e => e.Type)
                .HasMaxLength(50)
                .IsUnicode(false);

            entity.HasOne(d => d.Tutor).WithMany(p => p.Schedules)
                .HasForeignKey(d => d.TutorId)
                .HasConstraintName("FK__Schedule__tutor___5629CD9C");
        });

        modelBuilder.Entity<Student>(entity =>
        {
            entity.HasKey(e => e.StudentId).HasName("PK__Student__2A33069A6C1D77D6");

            entity.ToTable("Student");

            entity.Property(e => e.StudentId).HasColumnName("student_id");
            entity.Property(e => e.FatherCnic)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("Father_Cnic");
            entity.Property(e => e.FeeResponsibility)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("fee_responsibility");
            entity.Property(e => e.Location)
                .IsUnicode(false)
                .HasColumnName("location");
            entity.Property(e => e.Status)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("status");
            entity.Property(e => e.UserId).HasColumnName("user_id");

            entity.HasOne(d => d.User).WithMany(p => p.Students)
                .HasForeignKey(d => d.UserId)
                .HasConstraintName("FK__Student__user_id__5165187F");
        });

        modelBuilder.Entity<StudentCourse>(entity =>
        {
            entity.HasKey(e => new { e.StudentId, e.CourseId })
                .HasName("PK__Student___D2C2E9E09DC4D622");

            entity.ToTable("Student_Course");

            entity.Property(e => e.StudentId)
                .HasColumnName("student_id");

            entity.Property(e => e.CourseId)
                .HasColumnName("course_id");

            entity.Property(e => e.Grade)
                .HasMaxLength(10)
                .IsUnicode(false)
                .HasColumnName("grade");

            entity.Property(e => e.PreferredLanguageId)
                .HasColumnName("preferred_language_id");

            // =========================================
            // STUDENT COURSE ENROLLMENT PLAN COLUMNS
            // =========================================

            entity.Property(e => e.SelectedPlanType)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("selected_plan_type");

            entity.Property(e => e.SelectedDurationWeeks)
                .HasColumnName("selected_duration_weeks");

            entity.Property(e => e.SelectedClassesPerWeek)
                .HasColumnName("selected_classes_per_week");

            entity.Property(e => e.SelectedTotalClasses)
                .HasColumnName("selected_total_classes");

            // =========================================
            // RELATIONSHIPS
            // =========================================

            entity.HasOne(d => d.Course)
                .WithMany(p => p.StudentCourses)
                .HasForeignKey(d => d.CourseId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Student_C__cours__72C60C4A");

            entity.HasOne(d => d.PreferredLanguage)
                .WithMany(p => p.StudentCourses)
                .HasForeignKey(d => d.PreferredLanguageId)
                .HasConstraintName("FK_StudentCourse_Language");
        });

        modelBuilder.Entity<StudentCourseContent>(entity =>
        {
            entity.HasKey(e => e.ContentId).HasName("PK__Student___655FE5105D0E97CF");

            entity.ToTable("Student_Course_Content");

            entity.Property(e => e.ContentId).HasColumnName("content_id");
            entity.Property(e => e.CourseId).HasColumnName("course_id");
            entity.Property(e => e.Description)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("description");
            entity.Property(e => e.FileName)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("file_name");
            entity.Property(e => e.FilePath)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("file_path");
            entity.Property(e => e.StudentId).HasColumnName("student_id");
            entity.Property(e => e.Title)
                .HasMaxLength(150)
                .IsUnicode(false)
                .HasColumnName("title");
            entity.Property(e => e.UploadedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("uploaded_date");

            entity.HasOne(d => d.Course).WithMany(p => p.StudentCourseContents)
                .HasForeignKey(d => d.CourseId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Student_C__cours__56E8E7AB");

            entity.HasOne(d => d.Student).WithMany(p => p.StudentCourseContents)
                .HasForeignKey(d => d.StudentId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Student_C__stude__55F4C372");
        });

        modelBuilder.Entity<StudentCourseFee>(entity =>
        {
            entity.HasKey(e => e.FeeId).HasName("PK__Student___A19C8AFB7090B923");

            entity.ToTable("Student_Course_Fee");

            entity.HasIndex(e => new { e.StudentId, e.TutorId, e.CourseId }, "UQ__Student___80B1FDBC799B4612").IsUnique();

            entity.Property(e => e.FeeId).HasColumnName("fee_id");
            entity.Property(e => e.CourseId).HasColumnName("course_id");
            entity.Property(e => e.CreatedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("created_date");
            entity.Property(e => e.FeeResponsibility)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasDefaultValue("Parent")
                .HasColumnName("fee_responsibility");
            entity.Property(e => e.StudentId).HasColumnName("student_id");
            entity.Property(e => e.TotalFee)
                .HasColumnType("decimal(10, 2)")
                .HasColumnName("total_fee");
            entity.Property(e => e.TutorId).HasColumnName("tutor_id");

            entity.HasOne(d => d.Course).WithMany(p => p.StudentCourseFees)
                .HasForeignKey(d => d.CourseId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Student_C__cours__22751F6C");

            entity.HasOne(d => d.Student).WithMany(p => p.StudentCourseFees)
                .HasForeignKey(d => d.StudentId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Student_C__stude__208CD6FA");

            entity.HasOne(d => d.Tutor).WithMany(p => p.StudentCourseFees)
                .HasForeignKey(d => d.TutorId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Student_C__tutor__2180FB33");
        });

        modelBuilder.Entity<StudentFriend>(entity =>
        {
            entity.HasKey(e => e.FriendshipId).HasName("PK__Student___BC802BCFF5EB167E");

            entity.ToTable("Student_Friend");

            entity.Property(e => e.FriendshipId).HasColumnName("friendship_id");
            entity.Property(e => e.AcceptedDate)
                .HasColumnType("datetime")
                .HasColumnName("accepted_date");
            entity.Property(e => e.FriendStudentId).HasColumnName("friend_student_id");
            entity.Property(e => e.RequestedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("requested_date");
            entity.Property(e => e.Status)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasDefaultValue("Pending")
                .HasColumnName("status");
            entity.Property(e => e.StudentId).HasColumnName("student_id");

            entity.HasOne(d => d.FriendStudent).WithMany(p => p.StudentFriendFriendStudents)
                .HasForeignKey(d => d.FriendStudentId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Student_F__frien__72910220");

            entity.HasOne(d => d.Student).WithMany(p => p.StudentFriendStudents)
                .HasForeignKey(d => d.StudentId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Student_F__stude__719CDDE7");
        });

        modelBuilder.Entity<StudentSchedule>(entity =>
        {
            entity.HasKey(e => e.ScheduleId).HasName("PK__Student___C46A8A6FA77E8ECE");

            entity.ToTable("Student_Schedule");

            entity.Property(e => e.ScheduleId).HasColumnName("schedule_id");
            entity.Property(e => e.Day)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("day");
            entity.Property(e => e.EndDate).HasColumnName("end_date");
            entity.Property(e => e.StartDate).HasColumnName("start_date");
            entity.Property(e => e.StudentId).HasColumnName("student_id");
            entity.Property(e => e.Time)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("time");
            entity.Property(e => e.Type)
                .HasMaxLength(50)
                .IsUnicode(false);

            entity.HasOne(d => d.Student).WithMany(p => p.StudentSchedules)
                .HasForeignKey(d => d.StudentId)
                .HasConstraintName("FK__Student_S__stude__6D0D32F4");
        });

        modelBuilder.Entity<StudyGroup>(entity =>
        {
            entity.HasKey(e => e.StudyGroupId).HasName("PK__Study_Gr__2471BA04515DEE7C");

            entity.ToTable("Study_Group");

            entity.Property(e => e.StudyGroupId).HasColumnName("study_group_id");
            entity.Property(e => e.CourseId).HasColumnName("course_id");
            entity.Property(e => e.CreatedByStudentId).HasColumnName("created_by_student_id");
            entity.Property(e => e.CreatedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("created_date");
            entity.Property(e => e.GroupName)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("group_name");
            entity.Property(e => e.MaxStudents)
                .HasDefaultValue(10)
                .HasColumnName("max_students");
            entity.Property(e => e.Status)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasDefaultValue("Open")
                .HasColumnName("status");
            entity.Property(e => e.TutorId).HasColumnName("tutor_id");

            entity.HasOne(d => d.Course).WithMany(p => p.StudyGroups)
                .HasForeignKey(d => d.CourseId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Study_Gro__cours__7B264821");

            entity.HasOne(d => d.CreatedByStudent).WithMany(p => p.StudyGroups)
                .HasForeignKey(d => d.CreatedByStudentId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Study_Gro__creat__7A3223E8");

            entity.HasOne(d => d.Tutor).WithMany(p => p.StudyGroups)
                .HasForeignKey(d => d.TutorId)
                .HasConstraintName("FK__Study_Gro__tutor__7C1A6C5A");
        });

        modelBuilder.Entity<StudyGroupInvitation>(entity =>
        {
            entity.HasKey(e => e.InvitationId).HasName("PK__Study_Gr__94B74D7CA40D19B2");

            entity.ToTable("Study_Group_Invitation");

            entity.Property(e => e.InvitationId).HasColumnName("invitation_id");
            entity.Property(e => e.InvitationDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("invitation_date");
            entity.Property(e => e.InvitedByStudentId).HasColumnName("invited_by_student_id");
            entity.Property(e => e.InvitedStudentId).HasColumnName("invited_student_id");
            entity.Property(e => e.Status)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasDefaultValue("Pending")
                .HasColumnName("status");
            entity.Property(e => e.StudyGroupId).HasColumnName("study_group_id");

            entity.HasOne(d => d.InvitedByStudent).WithMany(p => p.StudyGroupInvitationInvitedByStudents)
                .HasForeignKey(d => d.InvitedByStudentId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Study_Gro__invit__2057CCD0");

            entity.HasOne(d => d.InvitedStudent).WithMany(p => p.StudyGroupInvitationInvitedStudents)
                .HasForeignKey(d => d.InvitedStudentId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Study_Gro__invit__1F63A897");

            entity.HasOne(d => d.StudyGroup).WithMany(p => p.StudyGroupInvitations)
                .HasForeignKey(d => d.StudyGroupId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Study_Gro__study__1E6F845E");
        });

        modelBuilder.Entity<StudyGroupMember>(entity =>
        {
            entity.HasKey(e => e.GroupMemberId).HasName("PK__Study_Gr__F3C66B8C02A9B3E4");

            entity.ToTable("Study_Group_Member");

            entity.HasIndex(e => new { e.StudyGroupId, e.StudentId }, "UQ__Study_Gr__96D28A6CDBC8BD28").IsUnique();

            entity.Property(e => e.GroupMemberId).HasColumnName("group_member_id");
            entity.Property(e => e.JoinedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("joined_date");
            entity.Property(e => e.Status)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasDefaultValue("Active")
                .HasColumnName("status");
            entity.Property(e => e.StudentId).HasColumnName("student_id");
            entity.Property(e => e.StudyGroupId).HasColumnName("study_group_id");

            entity.HasOne(d => d.Student).WithMany(p => p.StudyGroupMembers)
                .HasForeignKey(d => d.StudentId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Study_Gro__stude__04AFB25B");

            entity.HasOne(d => d.StudyGroup).WithMany(p => p.StudyGroupMembers)
                .HasForeignKey(d => d.StudyGroupId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Study_Gro__study__03BB8E22");
        });

        modelBuilder.Entity<Tutor>(entity =>
        {
            entity.HasKey(e => e.TutorId).HasName("PK__Tutor__50DE5D0142BF8F72");

            entity.ToTable("Tutor");

            entity.Property(e => e.TutorId).HasColumnName("tutor_id");
            entity.Property(e => e.Experience).HasColumnName("experience");
            entity.Property(e => e.Location)
                .IsUnicode(false)
                .HasColumnName("location");
            entity.Property(e => e.Qualification)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("qualification");
            entity.Property(e => e.Radius).HasColumnName("radius");
            entity.Property(e => e.Status)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("status");
            entity.Property(e => e.TeachingMode)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("teaching_mode");
            entity.Property(e => e.UserId).HasColumnName("user_id");

            entity.HasOne(d => d.User).WithMany(p => p.Tutors)
                .HasForeignKey(d => d.UserId)
                .HasConstraintName("FK__Tutor__user_id__4E88ABD4");
        });

        modelBuilder.Entity<TutorCourse>(entity =>
        {
            entity.HasKey(e => new { e.TutorId, e.CourseId }).HasName("PK__Tutor_Co__A82FB27BA4857372");

            entity.ToTable("Tutor_Course");

            entity.HasIndex(e => e.GradeVerificationStatus, "IX_TutorCourse_Verification");

            entity.Property(e => e.TutorId).HasColumnName("tutor_id");
            entity.Property(e => e.CourseId).HasColumnName("course_id");
            entity.Property(e => e.CompletedDate)
                .HasColumnType("datetime")
                .HasColumnName("completed_date");
            entity.Property(e => e.Grade)
                .HasMaxLength(10)
                .IsUnicode(false)
                .HasColumnName("grade");
            entity.Property(e => e.GradeVerificationStatus)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasDefaultValue("Pending")
                .HasColumnName("grade_verification_status");
            entity.Property(e => e.Institute)
                .HasMaxLength(150)
                .IsUnicode(false)
                .HasColumnName("institute");
            entity.Property(e => e.IsCompleted).HasColumnName("is_completed");
            entity.Property(e => e.LabCompleted).HasColumnName("lab_completed");
            entity.Property(e => e.VerificationRemarks)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("verification_remarks");
            entity.Property(e => e.VerifiedBy).HasColumnName("verified_by");
            entity.Property(e => e.VerifiedDate)
                .HasColumnType("datetime")
                .HasColumnName("verified_date");

            entity.HasOne(d => d.Course).WithMany(p => p.TutorCourses)
                .HasForeignKey(d => d.CourseId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Tutor_Cou__cours__59FA5E80");

            entity.HasOne(d => d.Tutor).WithMany(p => p.TutorCourses)
                .HasForeignKey(d => d.TutorId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Tutor_Cou__tutor__59063A47");

            entity.HasOne(d => d.VerifiedByNavigation).WithMany(p => p.TutorCourses)
                .HasForeignKey(d => d.VerifiedBy)
                .HasConstraintName("FK_TutorCourse_VerifiedBy");
        });

        modelBuilder.Entity<TutorCourseEvidence>(entity =>
        {
            entity.HasKey(e => e.EvidenceId).HasName("PK__Tutor_Co__C59A788E1101AD43");

            entity.ToTable("Tutor_Course_Evidence");

            entity.HasIndex(e => e.VerificationStatus, "IX_CourseEvidence_Status");

            entity.Property(e => e.EvidenceId).HasColumnName("evidence_id");
            entity.Property(e => e.CourseId).HasColumnName("course_id");
            entity.Property(e => e.EvidenceType)
                .HasMaxLength(30)
                .IsUnicode(false)
                .HasColumnName("evidence_type");
            entity.Property(e => e.FileName)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("file_name");
            entity.Property(e => e.FilePath)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("file_path");
            entity.Property(e => e.Remarks)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("remarks");
            entity.Property(e => e.TutorId).HasColumnName("tutor_id");
            entity.Property(e => e.UploadedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("uploaded_date");
            entity.Property(e => e.VerificationStatus)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasDefaultValue("Pending")
                .HasColumnName("verification_status");
            entity.Property(e => e.VerifiedBy).HasColumnName("verified_by");
            entity.Property(e => e.VerifiedDate)
                .HasColumnType("datetime")
                .HasColumnName("verified_date");

            entity.HasOne(d => d.VerifiedByNavigation).WithMany(p => p.TutorCourseEvidences)
                .HasForeignKey(d => d.VerifiedBy)
                .HasConstraintName("FK__Tutor_Cou__verif__2F9A1060");

            entity.HasOne(d => d.TutorCourse).WithMany(p => p.TutorCourseEvidences)
                .HasForeignKey(d => new { d.TutorId, d.CourseId })
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Tutor_Course_Evi__2EA5EC27");
        });

        modelBuilder.Entity<TutorCourseRate>(entity =>
        {
            entity.HasKey(e => e.RateId).HasName("PK__Tutor_Co__75920B42B74529C1");

            entity.ToTable("Tutor_Course_Rate");

            entity.Property(e => e.RateId).HasColumnName("rate_id");
            entity.Property(e => e.AdminSetMaxHourlyRate)
                .HasColumnType("decimal(10, 2)")
                .HasColumnName("admin_set_max_hourly_rate");
            entity.Property(e => e.AdminSetMinHourlyRate)
                .HasColumnType("decimal(10, 2)")
                .HasColumnName("admin_set_min_hourly_rate");
            entity.Property(e => e.CourseId).HasColumnName("course_id");
            entity.Property(e => e.HourlyRate)
                .HasColumnType("decimal(10, 2)")
                .HasColumnName("hourly_rate");
            entity.Property(e => e.TutorId).HasColumnName("tutor_id");

            entity.HasOne(d => d.Course).WithMany(p => p.TutorCourseRates)
                .HasForeignKey(d => d.CourseId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Tutor_Cou__cours__1BC821DD");

            entity.HasOne(d => d.Tutor).WithMany(p => p.TutorCourseRates)
                .HasForeignKey(d => d.TutorId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Tutor_Cou__tutor__1AD3FDA4");
        });

        modelBuilder.Entity<TutorPreviousTeacher>(entity =>
        {
            entity.HasKey(e => e.PreviousTeacherId).HasName("PK__Tutor_Pr__E6BA194949C9F9DB");

            entity.ToTable("Tutor_Previous_Teacher");

            entity.HasIndex(e => e.TeacherName, "IX_PreviousTeacher_Name");

            entity.Property(e => e.PreviousTeacherId).HasColumnName("previous_teacher_id");
            entity.Property(e => e.CourseId).HasColumnName("course_id");
            entity.Property(e => e.CreatedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("created_date");
            entity.Property(e => e.Description)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("description");
            entity.Property(e => e.Institute)
                .HasMaxLength(150)
                .IsUnicode(false)
                .HasColumnName("institute");
            entity.Property(e => e.StudyYear).HasColumnName("study_year");
            entity.Property(e => e.TeacherName)
                .HasMaxLength(150)
                .IsUnicode(false)
                .HasColumnName("teacher_name");
            entity.Property(e => e.TutorId).HasColumnName("tutor_id");

            entity.HasOne(d => d.Course).WithMany(p => p.TutorPreviousTeachers)
                .HasForeignKey(d => d.CourseId)
                .HasConstraintName("FK__Tutor_Pre__cours__29E1370A");

            entity.HasOne(d => d.Tutor).WithMany(p => p.TutorPreviousTeachers)
                .HasForeignKey(d => d.TutorId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Tutor_Pre__tutor__28ED12D1");
        });

        modelBuilder.Entity<User>(entity =>
        {
            entity.HasKey(e => e.UserId).HasName("PK__Users__B9BE370FAAD384A7");

            entity.HasIndex(e => e.Email, "UQ__Users__AB6E6164B2DCE846").IsUnique();

            entity.Property(e => e.UserId).HasColumnName("user_id");
            entity.Property(e => e.Cnic)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("cnic");
            entity.Property(e => e.Email)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("email");
            entity.Property(e => e.FullName)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("full_name");
            entity.Property(e => e.Password)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("password");
            entity.Property(e => e.Phone)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("phone");
            entity.Property(e => e.Role)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("role");
        });

        modelBuilder.Entity<RequestSlot>(entity =>
        {
            entity.ToTable("Request_Slot");

            entity.HasKey(e => e.RequestSlotId);

            entity.Property(e => e.RequestSlotId)
                .HasColumnName("request_slot_id");

            entity.Property(e => e.RequestId)
                .HasColumnName("request_id");

            entity.Property(e => e.Day)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("day");

            entity.Property(e => e.StartTime)
                .HasColumnType("time")
                .HasColumnName("start_time");

            entity.Property(e => e.EndTime)
                .HasColumnType("time")
                .HasColumnName("end_time");

            entity.Property(e => e.CreatedDate)
                .HasDefaultValueSql("(GETDATE())")
                .HasColumnName("created_date");

            entity.HasOne(e => e.Request)
                .WithMany()
                .HasForeignKey(e => e.RequestId);
        });

        modelBuilder.Entity<TutorCourseProgrammingLanguage>(entity =>
        {
            entity.ToTable("Tutor_Course_Programming_Language");

            // Composite Primary Key
            entity.HasKey(x => new
            {
                x.TutorId,
                x.CourseId,
                x.LanguageId
            });

            entity.Property(x => x.TutorId)
                .HasColumnName("tutor_id");

            entity.Property(x => x.CourseId)
                .HasColumnName("course_id");

            entity.Property(x => x.LanguageId)
                .HasColumnName("language_id");

            // Relationship with TutorCourse
            entity.HasOne(x => x.TutorCourse)
                .WithMany()
                .HasForeignKey(x => new
                {
                    x.TutorId,
                    x.CourseId
                });

            // Relationship with ProgrammingLanguage
            entity.HasOne(x => x.Language)
                .WithMany()
                .HasForeignKey(x => x.LanguageId);
        });

        modelBuilder.Entity<CourseTopic>(entity =>
        {
            entity.HasKey(e => e.TopicId);

            entity.ToTable("Course_Topic");

            entity.Property(e => e.TopicId)
                .HasColumnName("topic_id");

            entity.Property(e => e.CourseId)
                .HasColumnName("course_id");

            entity.Property(e => e.TopicName)
                .HasMaxLength(200)
                .IsUnicode(false)
                .HasColumnName("topic_name");

            entity.Property(e => e.Description)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("description");

            entity.Property(e => e.TopicOrder)
                .HasColumnName("topic_order");

            entity.Property(e => e.Status)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("status");

            entity.Property(e => e.CreatedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("created_date");

            entity.HasIndex(e => new { e.CourseId, e.TopicName })
                .IsUnique();

            entity.HasOne(e => e.Course)
                .WithMany()
                .HasForeignKey(e => e.CourseId)
                .OnDelete(DeleteBehavior.ClientSetNull);
        });

        modelBuilder.Entity<GroupClass>(entity =>
        {
            entity.HasKey(e => e.GroupClassId);

            entity.ToTable("Group_Class");

            entity.Property(e => e.GroupClassId)
                .HasColumnName("group_class_id");

            entity.Property(e => e.StudyGroupId)
                .HasColumnName("study_group_id");

            entity.Property(e => e.TutorId)
                .HasColumnName("tutor_id");

            entity.Property(e => e.CourseId)
                .HasColumnName("course_id");

            entity.Property(e => e.ClassDate)
                .HasColumnName("class_date");

            entity.Property(e => e.StartTime)
                .HasColumnName("start_time");

            entity.Property(e => e.EndTime)
                .HasColumnName("end_time");

            entity.Property(e => e.Status)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("status");

            entity.Property(e => e.Remarks)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("remarks");

            entity.Property(e => e.CreatedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("created_date");

            entity.HasOne(e => e.StudyGroup)
                .WithMany()
                .HasForeignKey(e => e.StudyGroupId)
                .OnDelete(DeleteBehavior.ClientSetNull);
        });

        modelBuilder.Entity<GroupClassTopic>(entity =>
        {
            entity.HasKey(e => e.GroupClassTopicId);

            entity.ToTable("Group_Class_Topic");

            entity.Property(e => e.GroupClassTopicId)
                .HasColumnName("group_class_topic_id");

            entity.Property(e => e.GroupClassId)
                .HasColumnName("group_class_id");

            entity.Property(e => e.TopicId)
                .HasColumnName("topic_id");

            entity.Property(e => e.CreatedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("created_date");

            entity.HasIndex(e => new { e.GroupClassId, e.TopicId })
                .IsUnique();

            entity.HasOne(e => e.GroupClass)
                .WithMany(e => e.Topics)
                .HasForeignKey(e => e.GroupClassId);

            entity.HasOne(e => e.Topic)
                .WithMany()
                .HasForeignKey(e => e.TopicId)
                .OnDelete(DeleteBehavior.ClientSetNull);
        });

        modelBuilder.Entity<GroupClassAttendance>(entity =>
        {
            entity.HasKey(e => e.AttendanceId);

            entity.ToTable("Group_Class_Attendance");

            entity.Property(e => e.AttendanceId)
                .HasColumnName("attendance_id");

            entity.Property(e => e.GroupClassId)
                .HasColumnName("group_class_id");

            entity.Property(e => e.StudentId)
                .HasColumnName("student_id");

            entity.Property(e => e.AttendanceStatus)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("attendance_status");

            entity.Property(e => e.MarkedByTutorId)
                .HasColumnName("marked_by_tutor_id");

            entity.Property(e => e.MarkedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("marked_date");

            entity.Property(e => e.Remarks)
                .HasMaxLength(300)
                .IsUnicode(false)
                .HasColumnName("remarks");

            entity.HasIndex(e => new { e.GroupClassId, e.StudentId })
                .IsUnique();

            entity.HasOne(e => e.GroupClass)
                .WithMany(e => e.Attendance)
                .HasForeignKey(e => e.GroupClassId);
        });

        modelBuilder.Entity<MakeupClass>(entity =>
        {
            entity.HasKey(e => e.MakeupClassId);

            entity.ToTable("Makeup_Class");

            entity.Property(e => e.MakeupClassId)
                .HasColumnName("makeup_class_id");

            entity.Property(e => e.TutorId)
                .HasColumnName("tutor_id");

            entity.Property(e => e.CourseId)
                .HasColumnName("course_id");

            entity.Property(e => e.StudyGroupId)
                .HasColumnName("study_group_id");

            entity.Property(e => e.ClassDate)
                .HasColumnName("class_date");

            entity.Property(e => e.StartTime)
                .HasColumnName("start_time");

            entity.Property(e => e.EndTime)
                .HasColumnName("end_time");

            entity.Property(e => e.Status)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("status");

            entity.Property(e => e.Remarks)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("remarks");

            entity.Property(e => e.CreatedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("created_date");

            entity.HasOne(e => e.StudyGroup)
                .WithMany()
                .HasForeignKey(e => e.StudyGroupId)
                .OnDelete(DeleteBehavior.ClientSetNull);
        });

        modelBuilder.Entity<MakeupClassTopic>(entity =>
        {
            entity.HasKey(e => e.MakeupTopicId);

            entity.ToTable("Makeup_Class_Topic");

            entity.Property(e => e.MakeupTopicId)
                .HasColumnName("makeup_topic_id");

            entity.Property(e => e.MakeupClassId)
                .HasColumnName("makeup_class_id");

            entity.Property(e => e.TopicId)
                .HasColumnName("topic_id");

            entity.HasIndex(e => new { e.MakeupClassId, e.TopicId })
                .IsUnique();

            entity.HasOne(e => e.MakeupClass)
                .WithMany(e => e.Topics)
                .HasForeignKey(e => e.MakeupClassId);

            entity.HasOne(e => e.Topic)
                .WithMany()
                .HasForeignKey(e => e.TopicId)
                .OnDelete(DeleteBehavior.ClientSetNull);
        });

        modelBuilder.Entity<MakeupClassStudent>(entity =>
        {
            entity.HasKey(e => e.MakeupStudentId);

            entity.ToTable("Makeup_Class_Student");

            entity.Property(e => e.MakeupStudentId)
                .HasColumnName("makeup_student_id");

            entity.Property(e => e.MakeupClassId)
                .HasColumnName("makeup_class_id");

            entity.Property(e => e.StudentId)
                .HasColumnName("student_id");

            entity.Property(e => e.InvitationStatus)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("invitation_status");

            entity.Property(e => e.AttendanceStatus)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("attendance_status");

            entity.Property(e => e.SelectedDate)
                .HasColumnName("selected_date");

            entity.Property(e => e.Remarks)
                .HasMaxLength(300)
                .IsUnicode(false)
                .HasColumnName("remarks");

            entity.HasIndex(e => new { e.MakeupClassId, e.StudentId })
                .IsUnique();

            entity.HasOne(e => e.MakeupClass)
                .WithMany(e => e.Students)
                .HasForeignKey(e => e.MakeupClassId);
        });

        modelBuilder.Entity<InAppNotification>(entity =>
        {
            entity.HasKey(e => e.NotificationId);

            entity.ToTable("InApp_Notification");

            entity.Property(e => e.NotificationId)
                .HasColumnName("notification_id");

            entity.Property(e => e.UserId)
                .HasColumnName("user_id");

            entity.Property(e => e.Title)
                .HasMaxLength(150)
                .IsUnicode(false)
                .HasColumnName("title");

            entity.Property(e => e.Message)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("message");

            entity.Property(e => e.NotificationType)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("notification_type");

            entity.Property(e => e.ReferenceId)
                .HasColumnName("reference_id");

            entity.Property(e => e.IsRead)
                .HasColumnName("is_read");

            entity.Property(e => e.CreatedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("created_date");
        });

        modelBuilder.Entity<ParentStudent>(entity =>
        {
            entity.HasKey(e => e.ParentStudentId);

            entity.ToTable("Parent_Student");

            entity.Property(e => e.ParentStudentId)
                .HasColumnName("parent_student_id");

            entity.Property(e => e.ParentUserId)
                .HasColumnName("parent_user_id");

            entity.Property(e => e.StudentId)
                .HasColumnName("student_id");

            entity.Property(e => e.Relationship)
                .HasMaxLength(30)
                .IsUnicode(false)
                .HasColumnName("relationship");

            entity.Property(e => e.CreatedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("created_date");
        });

        OnModelCreatingPartial(modelBuilder);
    }

    partial void OnModelCreatingPartial(ModelBuilder modelBuilder);
}










































//using System;
//using System.Collections.Generic;
//using Microsoft.EntityFrameworkCore;

//namespace HouseofTutorAPI.Models;

//public partial class HouseofTutorContext : DbContext
//{
//    public HouseofTutorContext()
//    {
//    }

//    public HouseofTutorContext(DbContextOptions<HouseofTutorContext> options)
//        : base(options)
//    {
//    }

//    public virtual DbSet<Course> Courses { get; set; }

//    public virtual DbSet<CourseCode> CourseCodes { get; set; }

//    public virtual DbSet<CoursePlanSession> CoursePlanSessions { get; set; }

//    public virtual DbSet<Feedback> Feedbacks { get; set; }

//    public virtual DbSet<LtRoom> LtRooms { get; set; }

//    public virtual DbSet<LtRoomBooking> LtRoomBookings { get; set; }

//    public virtual DbSet<LtRoomSchedule> LtRoomSchedules { get; set; }

//    public virtual DbSet<Payment> Payments { get; set; }

//    public virtual DbSet<ProgrammingLanguage> ProgrammingLanguages { get; set; }

//    public virtual DbSet<Request> Requests { get; set; }

//    public virtual DbSet<RequestCoursePlan> RequestCoursePlans { get; set; }

//    public virtual DbSet<RequestGroup> RequestGroups { get; set; }

//    public virtual DbSet<Schedule> Schedules { get; set; }

//    public virtual DbSet<Student> Students { get; set; }

//    public virtual DbSet<StudentCourse> StudentCourses { get; set; }

//    public virtual DbSet<StudentCourseContent> StudentCourseContents { get; set; }

//    public virtual DbSet<StudentCourseFee> StudentCourseFees { get; set; }

//    public virtual DbSet<StudentFriend> StudentFriends { get; set; }

//    public virtual DbSet<StudentSchedule> StudentSchedules { get; set; }

//    public virtual DbSet<StudyGroup> StudyGroups { get; set; }

//    public virtual DbSet<StudyGroupInvitation> StudyGroupInvitations { get; set; }

//    public virtual DbSet<StudyGroupMember> StudyGroupMembers { get; set; }

//    public virtual DbSet<Tutor> Tutors { get; set; }

//    public virtual DbSet<TutorCourse> TutorCourses { get; set; }

//    public virtual DbSet<TutorCourseEvidence> TutorCourseEvidences { get; set; }

//    public virtual DbSet<TutorCourseRate> TutorCourseRates { get; set; }

//    public virtual DbSet<TutorPreviousTeacher> TutorPreviousTeachers { get; set; }

//    public virtual DbSet<TutorCourseProgrammingLanguage> TutorCourseProgrammingLanguages { get; set; }

//    public DbSet<RequestSlot> RequestSlots { get; set; }

//    public virtual DbSet<User> Users { get; set; }

//    // Connection string is configured in Program.cs (AddDbContext), not here.
//    protected override void OnConfiguring(DbContextOptionsBuilder optionsBuilder) { }

//    protected override void OnModelCreating(ModelBuilder modelBuilder)
//    {
//        modelBuilder.Entity<Course>(entity =>
//        {
//            entity.HasKey(e => e.CourseId).HasName("PK__Course__8F1EF7AEC1011B95");

//            entity.ToTable("Course");

//            entity.Property(e => e.CourseId).HasColumnName("course_id");
//            entity.Property(e => e.AdminSetMaxHourlyRate)
//                .HasColumnType("decimal(10, 2)")
//                .HasColumnName("admin_set_max_hourly_rate");
//            entity.Property(e => e.AdminSetMinHourlyRate)
//                .HasColumnType("decimal(10, 2)")
//                .HasColumnName("admin_set_min_hourly_rate");
//            entity.Property(e => e.CourseTitle)
//                .HasMaxLength(100)
//                .IsUnicode(false)
//                .HasColumnName("course_title");
//            entity.Property(e => e.HasLabComponent).HasColumnName("has_lab_component");
//            entity.Property(e => e.StandardClassesPerWeek).HasColumnName("standard_classes_per_week");
//            entity.Property(e => e.StandardDurationWeeks).HasColumnName("standard_duration_weeks");
//            entity.Property(e => e.TotalStandardClasses)
//                .HasComputedColumnSql("([standard_duration_weeks]*[standard_classes_per_week])", true)
//                .HasColumnName("total_standard_classes");
//        });

//        modelBuilder.Entity<CourseCode>(entity =>
//        {
//            entity.HasKey(e => e.CourseCodeId).HasName("PK__Course_C__ED853DAC44CCADFE");

//            entity.ToTable("Course_Code");

//            entity.HasIndex(e => e.CourseCode1, "IX_CourseCode_Code");

//            entity.HasIndex(e => new { e.Institute, e.CourseCode1, e.Program }, "UQ_Course_Code").IsUnique();

//            entity.Property(e => e.CourseCodeId).HasColumnName("course_code_id");
//            entity.Property(e => e.CourseCode1)
//                .HasMaxLength(50)
//                .IsUnicode(false)
//                .HasColumnName("course_code");
//            entity.Property(e => e.CourseId).HasColumnName("course_id");
//            entity.Property(e => e.Description)
//                .HasMaxLength(500)
//                .IsUnicode(false)
//                .HasColumnName("description");
//            entity.Property(e => e.Institute)
//                .HasMaxLength(150)
//                .IsUnicode(false)
//                .HasColumnName("institute");
//            entity.Property(e => e.Program)
//                .HasMaxLength(100)
//                .IsUnicode(false)
//                .HasColumnName("program");

//            entity.HasOne(d => d.Course).WithMany(p => p.CourseCodes)
//                .HasForeignKey(d => d.CourseId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Course_Co__cours__3B40CD36");
//        });

//        modelBuilder.Entity<CoursePlanSession>(entity =>
//        {
//            entity.HasKey(e => e.SessionId).HasName("PK__Course_P__69B13FDCBD1C36B7");

//            entity.ToTable("Course_Plan_Session");

//            entity.HasIndex(e => new { e.PlanId, e.ClassNumber }, "UQ__Course_P__35AC26BE2DAD5E6E").IsUnique();

//            entity.Property(e => e.SessionId).HasColumnName("session_id");
//            entity.Property(e => e.ClassDate).HasColumnName("class_date");
//            entity.Property(e => e.ClassNumber).HasColumnName("class_number");
//            entity.Property(e => e.CreatedDate)
//                .HasDefaultValueSql("(getdate())")
//                .HasColumnType("datetime")
//                .HasColumnName("created_date");
//            entity.Property(e => e.EndTime).HasColumnName("end_time");
//            entity.Property(e => e.PlanId).HasColumnName("plan_id");
//            entity.Property(e => e.StartTime).HasColumnName("start_time");
//            entity.Property(e => e.Status)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasDefaultValue("Scheduled")
//                .HasColumnName("status");
//            entity.Property(e => e.WeekNumber).HasColumnName("week_number");

//            entity.HasOne(d => d.Plan).WithMany(p => p.CoursePlanSessions)
//                .HasForeignKey(d => d.PlanId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Course_Pl__plan___05A3D694");
//        });

//        modelBuilder.Entity<Feedback>(entity =>
//        {
//            entity.HasKey(e => e.FeedbackId).HasName("PK__Feedback__7A6B2B8CF309EA32");

//            entity.ToTable("Feedback");

//            entity.Property(e => e.FeedbackId).HasColumnName("feedback_id");
//            entity.Property(e => e.Comment)
//                .HasMaxLength(255)
//                .IsUnicode(false)
//                .HasColumnName("comment");
//            entity.Property(e => e.CourseId).HasColumnName("course_id");
//            entity.Property(e => e.FeedbackBy)
//                .HasMaxLength(20)
//                .HasColumnName("feedback_by");
//            entity.Property(e => e.FeedbackDate)
//                .HasDefaultValueSql("(getdate())")
//                .HasColumnType("datetime")
//                .HasColumnName("feedback_date");
//            entity.Property(e => e.Rating).HasColumnName("rating");
//            entity.Property(e => e.StudentId).HasColumnName("student_id");
//            entity.Property(e => e.TutorId).HasColumnName("tutor_id");

//            entity.HasOne(d => d.Course).WithMany(p => p.Feedbacks)
//                .HasForeignKey(d => d.CourseId)
//                .HasConstraintName("FK__Feedback__course__45BE5BA9");

//            entity.HasOne(d => d.Student).WithMany(p => p.Feedbacks)
//                .HasForeignKey(d => d.StudentId)
//                .HasConstraintName("FK__Feedback__studen__43D61337");

//            entity.HasOne(d => d.Tutor).WithMany(p => p.Feedbacks)
//                .HasForeignKey(d => d.TutorId)
//                .HasConstraintName("FK__Feedback__tutor___44CA3770");
//        });

//        modelBuilder.Entity<LtRoom>(entity =>
//        {
//            entity.HasKey(e => e.LtRoomId).HasName("PK__LT_Room__C7493DA14900A4F1");

//            entity.ToTable("LT_Room");

//            entity.HasIndex(e => e.RoomName, "UQ__LT_Room__1B7D99CDC91E0610").IsUnique();

//            entity.Property(e => e.LtRoomId).HasColumnName("lt_room_id");
//            entity.Property(e => e.Capacity)
//                .HasDefaultValue(3)
//                .HasColumnName("capacity");
//            entity.Property(e => e.CreatedDate)
//                .HasDefaultValueSql("(getdate())")
//                .HasColumnType("datetime")
//                .HasColumnName("created_date");
//            entity.Property(e => e.RoomName)
//                .HasMaxLength(50)
//                .IsUnicode(false)
//                .HasColumnName("room_name");
//            entity.Property(e => e.Status)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasDefaultValue("Active")
//                .HasColumnName("status");
//        });

//        modelBuilder.Entity<LtRoomBooking>(entity =>
//        {
//            entity.HasKey(e => e.LtBookingId).HasName("PK__LT_Room___4ECCAA7F7ACF5E70");

//            entity.ToTable("LT_Room_Booking");

//            entity.Property(e => e.LtBookingId).HasColumnName("lt_booking_id");
//            entity.Property(e => e.ClassDate).HasColumnName("class_date");
//            entity.Property(e => e.CourseId).HasColumnName("course_id");
//            entity.Property(e => e.CreatedDate)
//                .HasDefaultValueSql("(getdate())")
//                .HasColumnType("datetime")
//                .HasColumnName("created_date");
//            entity.Property(e => e.Day)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("day");
//            entity.Property(e => e.EndTime).HasColumnName("end_time");
//            entity.Property(e => e.LtRoomId).HasColumnName("lt_room_id");
//            entity.Property(e => e.StartTime).HasColumnName("start_time");
//            entity.Property(e => e.Status)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasDefaultValue("Booked")
//                .HasColumnName("status");
//            entity.Property(e => e.StudyGroupId).HasColumnName("study_group_id");
//            entity.Property(e => e.TutorId).HasColumnName("tutor_id");

//            entity.HasOne(d => d.Course).WithMany(p => p.LtRoomBookings)
//                .HasForeignKey(d => d.CourseId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__LT_Room_B__cours__5CA1C101");

//            entity.HasOne(d => d.LtRoom).WithMany(p => p.LtRoomBookings)
//                .HasForeignKey(d => d.LtRoomId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__LT_Room_B__lt_ro__5AB9788F");

//            entity.HasOne(d => d.StudyGroup).WithMany(p => p.LtRoomBookings)
//                .HasForeignKey(d => d.StudyGroupId)
//                .HasConstraintName("FK__LT_Room_B__study__5D95E53A");

//            entity.HasOne(d => d.Tutor).WithMany(p => p.LtRoomBookings)
//                .HasForeignKey(d => d.TutorId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__LT_Room_B__tutor__5BAD9CC8");
//        });

//        modelBuilder.Entity<LtRoomSchedule>(entity =>
//        {
//            entity.HasKey(e => e.LtScheduleId).HasName("PK__LT_Room___6866EEFA28556B9A");

//            entity.ToTable("LT_Room_Schedule");

//            entity.Property(e => e.LtScheduleId).HasColumnName("lt_schedule_id");
//            entity.Property(e => e.CreatedDate)
//                .HasDefaultValueSql("(getdate())")
//                .HasColumnType("datetime")
//                .HasColumnName("created_date");
//            entity.Property(e => e.Day)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("day");
//            entity.Property(e => e.EndDate).HasColumnName("end_date");
//            entity.Property(e => e.LtRoomId).HasColumnName("lt_room_id");
//            entity.Property(e => e.StartDate).HasColumnName("start_date");
//            entity.Property(e => e.Status)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasDefaultValue("Available")
//                .HasColumnName("status");
//            entity.Property(e => e.Time)
//                .HasMaxLength(100)
//                .IsUnicode(false)
//                .HasColumnName("time");

//            entity.HasOne(d => d.LtRoom).WithMany(p => p.LtRoomSchedules)
//                .HasForeignKey(d => d.LtRoomId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__LT_Room_S__lt_ro__7A672E12");
//        });

//        modelBuilder.Entity<Payment>(entity =>
//        {
//            entity.HasKey(e => e.PaymentId).HasName("PK__Payment__ED1FC9EA39ED4CEC");

//            entity.ToTable("Payment");

//            entity.Property(e => e.PaymentId).HasColumnName("payment_id");
//            entity.Property(e => e.Amount)
//                .HasColumnType("decimal(10, 2)")
//                .HasColumnName("amount");
//            entity.Property(e => e.FeeId).HasColumnName("fee_id");
//            entity.Property(e => e.ParentStatus)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("parent_status");
//            entity.Property(e => e.PaymentDate)
//                .HasDefaultValueSql("(getdate())")
//                .HasColumnType("datetime")
//                .HasColumnName("payment_date");
//            entity.Property(e => e.PaymentType)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("payment_type");
//            entity.Property(e => e.Remarks)
//                .HasMaxLength(200)
//                .IsUnicode(false)
//                .HasColumnName("remarks");
//            entity.Property(e => e.TutorStatus)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("tutor_status");

//            entity.HasOne(d => d.Fee).WithMany(p => p.Payments)
//                .HasForeignKey(d => d.FeeId)
//                .HasConstraintName("FK__Payment__fee_id__3F115E1A");
//        });

//        modelBuilder.Entity<ProgrammingLanguage>(entity =>
//        {
//            entity.HasKey(e => e.LanguageId).HasName("PK__Programm__804CF6B3CED04CFA");

//            entity.ToTable("Programming_Language");

//            entity.HasIndex(e => e.LanguageName, "UQ__Programm__9CE82383ED105919").IsUnique();

//            entity.Property(e => e.LanguageId).HasColumnName("language_id");
//            entity.Property(e => e.LanguageName)
//                .HasMaxLength(100)
//                .IsUnicode(false)
//                .HasColumnName("language_name");
//            entity.Property(e => e.Status)
//                .HasDefaultValue(true)
//                .HasColumnName("status");
//        });

//        modelBuilder.Entity<Request>(entity =>
//        {
//            entity.HasKey(e => e.RequestId).HasName("PK__Request__18D3B90F519F4A7A");

//            entity.ToTable("Request");

//            entity.Property(e => e.RequestId).HasColumnName("request_id");
//            entity.Property(e => e.ClassDate).HasColumnName("class_date");
//            entity.Property(e => e.OriginalClassDate).HasColumnName("original_class_date");
//            entity.Property(e => e.CourseId).HasColumnName("course_id");
//            entity.Property(e => e.Day)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("day");
//            entity.Property(e => e.LearningDuration).HasColumnName("learning_duration");
//            entity.Property(e => e.LearningDurationUnit)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("learning_duration_unit");
//            entity.Property(e => e.LearningMode)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("learning_mode");
//            entity.Property(e => e.ParentRequestId).HasColumnName("parent_request_id");
//            entity.Property(e => e.RequestDate)
//                .HasDefaultValueSql("(getdate())")
//                .HasColumnType("datetime")
//                .HasColumnName("request_date");
//            entity.Property(e => e.RequestGroupId).HasColumnName("request_group_id");
//            entity.Property(e => e.RequestType)
//                .HasMaxLength(50)
//                .IsUnicode(false)
//                .HasColumnName("request_type");
//            entity.Property(e => e.ResponseDeadline)
//                .HasColumnType("datetime")
//                .HasColumnName("response_deadline");
//            entity.Property(e => e.Status)
//                .HasMaxLength(50)
//                .IsUnicode(false);
//            entity.Property(e => e.StudentId).HasColumnName("student_id");
//            entity.Property(e => e.StudyGroupId).HasColumnName("study_group_id");
//            entity.Property(e => e.Time)
//                .HasMaxLength(100)
//                .IsUnicode(false);
//            entity.Property(e => e.TutorId).HasColumnName("tutor_id");
//            entity.Property(e => e.TutorSequence).HasColumnName("tutor_sequence");

//            entity.HasOne(d => d.Course).WithMany(p => p.Requests)
//                .HasForeignKey(d => d.CourseId)
//                .HasConstraintName("FK__Request__course___5FB337D6");

//            entity.HasOne(d => d.RequestGroup).WithMany(p => p.Requests)
//                .HasForeignKey(d => d.RequestGroupId)
//                .HasConstraintName("FK_Request_RequestGroup");

//            entity.HasOne(d => d.Student).WithMany(p => p.Requests)
//                .HasForeignKey(d => d.StudentId)
//                .HasConstraintName("FK__Request__student__5DCAEF64");

//            entity.HasOne(d => d.StudyGroup).WithMany(p => p.Requests)
//                .HasForeignKey(d => d.StudyGroupId)
//                .HasConstraintName("FK_Request_Study_Group");

//            entity.HasOne(d => d.Tutor).WithMany(p => p.Requests)
//                .HasForeignKey(d => d.TutorId)
//                .HasConstraintName("FK__Request__tutor_i__5EBF139D");
//        });

//        modelBuilder.Entity<RequestCoursePlan>(entity =>
//        {
//            entity.HasKey(e => e.PlanId).HasName("PK__Request___BE9F8F1DCD754146");

//            entity.ToTable("Request_Course_Plan");

//            entity.HasIndex(e => e.RequestGroupId, "UQ__Request___30D47C28DECE5AF7").IsUnique();

//            entity.Property(e => e.PlanId).HasColumnName("plan_id");
//            entity.Property(e => e.ApprovedByTutorId).HasColumnName("approved_by_tutor_id");
//            entity.Property(e => e.ApprovedDate)
//                .HasColumnType("datetime")
//                .HasColumnName("approved_date");
//            entity.Property(e => e.ClassDurationMinutes).HasColumnName("class_duration_minutes");
//            entity.Property(e => e.CreatedDate)
//                .HasDefaultValueSql("(getdate())")
//                .HasColumnType("datetime")
//                .HasColumnName("created_date");
//            entity.Property(e => e.OriginalClassesPerWeek).HasColumnName("original_classes_per_week");
//            entity.Property(e => e.OriginalDurationWeeks).HasColumnName("original_duration_weeks");
//            entity.Property(e => e.PlanType)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("plan_type");
//            entity.Property(e => e.RequestGroupId).HasColumnName("request_group_id");
//            entity.Property(e => e.RequestedClassesPerWeek).HasColumnName("requested_classes_per_week");
//            entity.Property(e => e.RequestedDurationWeeks).HasColumnName("requested_duration_weeks");
//            entity.Property(e => e.StartDate).HasColumnName("start_date");
//            entity.Property(e => e.Status)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasDefaultValue("Pending")
//                .HasColumnName("status");
//            entity.Property(e => e.TargetEndDate).HasColumnName("target_end_date");
//            entity.Property(e => e.TotalClasses).HasColumnName("total_classes");
//            entity.Property(e => e.TutorRemarks)
//                .HasMaxLength(500)
//                .IsUnicode(false)
//                .HasColumnName("tutor_remarks");

//            entity.HasOne(d => d.ApprovedByTutor).WithMany(p => p.RequestCoursePlans)
//                .HasForeignKey(d => d.ApprovedByTutorId)
//                .HasConstraintName("FK__Request_C__appro__6BE40491");

//            entity.HasOne(d => d.RequestGroup).WithOne(p => p.RequestCoursePlan)
//                .HasForeignKey<RequestCoursePlan>(d => d.RequestGroupId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Request_C__reque__6CD828CA");
//        });

//        modelBuilder.Entity<RequestGroup>(entity =>
//        {
//            entity.HasKey(e => e.RequestGroupId).HasName("PK__Request___30D47C292CB47828");

//            entity.ToTable("Request_Group");

//            entity.Property(e => e.RequestGroupId).HasColumnName("request_group_id");
//            entity.Property(e => e.CourseId).HasColumnName("course_id");
//            entity.Property(e => e.CreatedDate)
//                .HasDefaultValueSql("(getdate())")
//                .HasColumnType("datetime")
//                .HasColumnName("created_date");
//            entity.Property(e => e.CurrentRequestId).HasColumnName("current_request_id");
//            entity.Property(e => e.Status)
//                .HasMaxLength(30)
//                .IsUnicode(false)
//                .HasColumnName("status");
//            entity.Property(e => e.StudentId).HasColumnName("student_id");

//            entity.HasOne(d => d.Course).WithMany(p => p.RequestGroups)
//                .HasForeignKey(d => d.CourseId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Request_G__cours__1CBC4616");

//            entity.HasOne(d => d.Student).WithMany(p => p.RequestGroups)
//                .HasForeignKey(d => d.StudentId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Request_G__stude__1BC821DD");
//        });

//        modelBuilder.Entity<Schedule>(entity =>
//        {
//            entity.HasKey(e => e.ScheduleId).HasName("PK__Schedule__C46A8A6F2F10E46D");

//            entity.ToTable("Schedule");

//            entity.Property(e => e.ScheduleId).HasColumnName("schedule_id");
//            entity.Property(e => e.Day)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("day");
//            entity.Property(e => e.EndDate).HasColumnName("end_date");
//            entity.Property(e => e.StartDate).HasColumnName("start_date");
//            entity.Property(e => e.Time)
//                .HasMaxLength(100)
//                .IsUnicode(false)
//                .HasColumnName("time");
//            entity.Property(e => e.TutorId).HasColumnName("tutor_id");
//            entity.Property(e => e.Type)
//                .HasMaxLength(50)
//                .IsUnicode(false);

//            entity.HasOne(d => d.Tutor).WithMany(p => p.Schedules)
//                .HasForeignKey(d => d.TutorId)
//                .HasConstraintName("FK__Schedule__tutor___7D439ABD");
//        });

//        modelBuilder.Entity<Student>(entity =>
//        {
//            entity.HasKey(e => e.StudentId).HasName("PK__Student__2A33069A48D4F48B");

//            entity.ToTable("Student");

//            entity.Property(e => e.StudentId).HasColumnName("student_id");
//            entity.Property(e => e.FatherCnic)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("Father_Cnic");
//            entity.Property(e => e.FeeResponsibility)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("fee_responsibility");
//            entity.Property(e => e.Location)
//                .IsUnicode(false)
//                .HasColumnName("location");
//            entity.Property(e => e.Status)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("status");
//            entity.Property(e => e.UserId).HasColumnName("user_id");

//            entity.HasOne(d => d.User).WithMany(p => p.Students)
//                .HasForeignKey(d => d.UserId)
//                .HasConstraintName("FK__Student__user_id__73BA3083");
//        });

//        modelBuilder.Entity<StudentCourse>(entity =>
//        {
//            entity.HasKey(e => new { e.StudentId, e.CourseId })
//                .HasName("PK__Student___D2C2E9E09DC4D622");

//            entity.ToTable("Student_Course");

//            entity.Property(e => e.StudentId)
//                .HasColumnName("student_id");

//            entity.Property(e => e.CourseId)
//                .HasColumnName("course_id");

//            entity.Property(e => e.Grade)
//                .HasMaxLength(10)
//                .IsUnicode(false)
//                .HasColumnName("grade");

//            entity.Property(e => e.PreferredLanguageId)
//                .HasColumnName("preferred_language_id");

//            // =========================================
//            // STUDENT COURSE ENROLLMENT PLAN COLUMNS
//            // =========================================

//            entity.Property(e => e.SelectedPlanType)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("selected_plan_type");

//            entity.Property(e => e.SelectedDurationWeeks)
//                .HasColumnName("selected_duration_weeks");

//            entity.Property(e => e.SelectedClassesPerWeek)
//                .HasColumnName("selected_classes_per_week");

//            entity.Property(e => e.SelectedTotalClasses)
//                .HasColumnName("selected_total_classes");

//            // =========================================
//            // RELATIONSHIPS
//            // =========================================

//            entity.HasOne(d => d.Course)
//                .WithMany(p => p.StudentCourses)
//                .HasForeignKey(d => d.CourseId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Student_C__cours__72C60C4A");

//            entity.HasOne(d => d.PreferredLanguage)
//                .WithMany(p => p.StudentCourses)
//                .HasForeignKey(d => d.PreferredLanguageId)
//                .HasConstraintName("FK_StudentCourse_Language");
//        });

//        modelBuilder.Entity<StudentCourseContent>(entity =>
//        {
//            entity.HasKey(e => e.ContentId).HasName("PK__Student___655FE51049FA5A26");

//            entity.ToTable("Student_Course_Content");

//            entity.Property(e => e.ContentId).HasColumnName("content_id");
//            entity.Property(e => e.CourseId).HasColumnName("course_id");
//            entity.Property(e => e.Description)
//                .HasMaxLength(500)
//                .IsUnicode(false)
//                .HasColumnName("description");
//            entity.Property(e => e.FileName)
//                .HasMaxLength(255)
//                .IsUnicode(false)
//                .HasColumnName("file_name");
//            entity.Property(e => e.FilePath)
//                .HasMaxLength(500)
//                .IsUnicode(false)
//                .HasColumnName("file_path");
//            entity.Property(e => e.StudentId).HasColumnName("student_id");
//            entity.Property(e => e.Title)
//                .HasMaxLength(150)
//                .IsUnicode(false)
//                .HasColumnName("title");
//            entity.Property(e => e.UploadedDate)
//                .HasDefaultValueSql("(getdate())")
//                .HasColumnType("datetime")
//                .HasColumnName("uploaded_date");

//            entity.HasOne(d => d.Course).WithMany(p => p.StudentCourseContents)
//                .HasForeignKey(d => d.CourseId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Student_C__cours__2180FB33");

//            entity.HasOne(d => d.Student).WithMany(p => p.StudentCourseContents)
//                .HasForeignKey(d => d.StudentId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Student_C__stude__208CD6FA");
//        });

//        modelBuilder.Entity<StudentCourseFee>(entity =>
//        {
//            entity.HasKey(e => e.FeeId).HasName("PK__Student___A19C8AFBC3C63AEC");

//            entity.ToTable("Student_Course_Fee");

//            entity.HasIndex(e => new { e.StudentId, e.TutorId, e.CourseId }, "UQ__Student___80B1FDBCC04F7AC4").IsUnique();

//            entity.Property(e => e.FeeId).HasColumnName("fee_id");
//            entity.Property(e => e.CourseId).HasColumnName("course_id");
//            entity.Property(e => e.CreatedDate)
//                .HasDefaultValueSql("(getdate())")
//                .HasColumnType("datetime")
//                .HasColumnName("created_date");
//            entity.Property(e => e.FeeResponsibility)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasDefaultValue("Parent")
//                .HasColumnName("fee_responsibility");
//            entity.Property(e => e.StudentId).HasColumnName("student_id");
//            entity.Property(e => e.TotalFee)
//                .HasColumnType("decimal(10, 2)")
//                .HasColumnName("total_fee");
//            entity.Property(e => e.TutorId).HasColumnName("tutor_id");

//            entity.HasOne(d => d.Course).WithMany(p => p.StudentCourseFees)
//                .HasForeignKey(d => d.CourseId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Student_C__cours__17F790F9");

//            entity.HasOne(d => d.Student).WithMany(p => p.StudentCourseFees)
//                .HasForeignKey(d => d.StudentId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Student_C__stude__160F4887");

//            entity.HasOne(d => d.Tutor).WithMany(p => p.StudentCourseFees)
//                .HasForeignKey(d => d.TutorId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Student_C__tutor__17036CC0");
//        });

//        modelBuilder.Entity<StudentFriend>(entity =>
//        {
//            entity.HasKey(e => e.FriendshipId).HasName("PK__Student___BC802BCFB97B20CB");

//            entity.ToTable("Student_Friend");

//            entity.Property(e => e.FriendshipId).HasColumnName("friendship_id");
//            entity.Property(e => e.AcceptedDate)
//                .HasColumnType("datetime")
//                .HasColumnName("accepted_date");
//            entity.Property(e => e.FriendStudentId).HasColumnName("friend_student_id");
//            entity.Property(e => e.RequestedDate)
//                .HasDefaultValueSql("(getdate())")
//                .HasColumnType("datetime")
//                .HasColumnName("requested_date");
//            entity.Property(e => e.Status)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasDefaultValue("Pending")
//                .HasColumnName("status");
//            entity.Property(e => e.StudentId).HasColumnName("student_id");

//            entity.HasOne(d => d.FriendStudent).WithMany(p => p.StudentFriendFriendStudents)
//                .HasForeignKey(d => d.FriendStudentId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Student_F__frien__282DF8C2");

//            entity.HasOne(d => d.Student).WithMany(p => p.StudentFriendStudents)
//                .HasForeignKey(d => d.StudentId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Student_F__stude__2739D489");
//        });

//        modelBuilder.Entity<StudentSchedule>(entity =>
//        {
//            entity.HasKey(e => e.ScheduleId).HasName("PK__Student___C46A8A6F7C2DFB81");

//            entity.ToTable("Student_Schedule");

//            entity.Property(e => e.ScheduleId).HasColumnName("schedule_id");
//            entity.Property(e => e.Day)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("day");
//            entity.Property(e => e.EndDate).HasColumnName("end_date");
//            entity.Property(e => e.StartDate).HasColumnName("start_date");
//            entity.Property(e => e.StudentId).HasColumnName("student_id");
//            entity.Property(e => e.Time)
//                .HasMaxLength(100)
//                .IsUnicode(false)
//                .HasColumnName("time");
//            entity.Property(e => e.Type)
//                .HasMaxLength(50)
//                .IsUnicode(false);

//            entity.HasOne(d => d.Student).WithMany(p => p.StudentSchedules)
//                .HasForeignKey(d => d.StudentId)
//                .HasConstraintName("FK__Student_S__stude__00200768");
//        });

//        modelBuilder.Entity<StudyGroup>(entity =>
//        {
//            entity.HasKey(e => e.StudyGroupId).HasName("PK__Study_Gr__2471BA0426DE6108");

//            entity.ToTable("Study_Group");

//            entity.Property(e => e.StudyGroupId).HasColumnName("study_group_id");
//            entity.Property(e => e.CourseId).HasColumnName("course_id");
//            entity.Property(e => e.CreatedByStudentId).HasColumnName("created_by_student_id");
//            entity.Property(e => e.CreatedDate)
//                .HasDefaultValueSql("(getdate())")
//                .HasColumnType("datetime")
//                .HasColumnName("created_date");
//            entity.Property(e => e.GroupName)
//                .HasMaxLength(100)
//                .IsUnicode(false)
//                .HasColumnName("group_name");
//            entity.Property(e => e.MaxStudents)
//                .HasDefaultValue(10)
//                .HasColumnName("max_students");
//            entity.Property(e => e.Status)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasDefaultValue("Open")
//                .HasColumnName("status");
//            entity.Property(e => e.TutorId).HasColumnName("tutor_id");

//            entity.HasOne(d => d.Course).WithMany(p => p.StudyGroups)
//                .HasForeignKey(d => d.CourseId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Study_Gro__cours__30C33EC3");

//            entity.HasOne(d => d.CreatedByStudent).WithMany(p => p.StudyGroups)
//                .HasForeignKey(d => d.CreatedByStudentId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Study_Gro__creat__2FCF1A8A");

//            entity.HasOne(d => d.Tutor).WithMany(p => p.StudyGroups)
//                .HasForeignKey(d => d.TutorId)
//                .HasConstraintName("FK__Study_Gro__tutor__31B762FC");
//        });

//        modelBuilder.Entity<StudyGroupInvitation>(entity =>
//        {
//            entity.HasKey(e => e.InvitationId).HasName("PK__Study_Gr__94B74D7C60F426BC");

//            entity.ToTable("Study_Group_Invitation");

//            entity.Property(e => e.InvitationId).HasColumnName("invitation_id");
//            entity.Property(e => e.InvitationDate)
//                .HasDefaultValueSql("(getdate())")
//                .HasColumnType("datetime")
//                .HasColumnName("invitation_date");
//            entity.Property(e => e.InvitedByStudentId).HasColumnName("invited_by_student_id");
//            entity.Property(e => e.InvitedStudentId).HasColumnName("invited_student_id");
//            entity.Property(e => e.Status)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasDefaultValue("Pending")
//                .HasColumnName("status");
//            entity.Property(e => e.StudyGroupId).HasColumnName("study_group_id");

//            entity.HasOne(d => d.InvitedByStudent).WithMany(p => p.StudyGroupInvitationInvitedByStudents)
//                .HasForeignKey(d => d.InvitedByStudentId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Study_Gro__invit__55009F39");

//            entity.HasOne(d => d.InvitedStudent).WithMany(p => p.StudyGroupInvitationInvitedStudents)
//                .HasForeignKey(d => d.InvitedStudentId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Study_Gro__invit__540C7B00");

//            entity.HasOne(d => d.StudyGroup).WithMany(p => p.StudyGroupInvitations)
//                .HasForeignKey(d => d.StudyGroupId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Study_Gro__study__531856C7");
//        });

//        modelBuilder.Entity<StudyGroupMember>(entity =>
//        {
//            entity.HasKey(e => e.GroupMemberId).HasName("PK__Study_Gr__F3C66B8C9F7AD885");

//            entity.ToTable("Study_Group_Member");

//            entity.HasIndex(e => new { e.StudyGroupId, e.StudentId }, "UQ__Study_Gr__96D28A6C28474AED").IsUnique();

//            entity.Property(e => e.GroupMemberId).HasColumnName("group_member_id");
//            entity.Property(e => e.JoinedDate)
//                .HasDefaultValueSql("(getdate())")
//                .HasColumnType("datetime")
//                .HasColumnName("joined_date");
//            entity.Property(e => e.Status)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasDefaultValue("Active")
//                .HasColumnName("status");
//            entity.Property(e => e.StudentId).HasColumnName("student_id");
//            entity.Property(e => e.StudyGroupId).HasColumnName("study_group_id");

//            entity.HasOne(d => d.Student).WithMany(p => p.StudyGroupMembers)
//                .HasForeignKey(d => d.StudentId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Study_Gro__stude__4D5F7D71");

//            entity.HasOne(d => d.StudyGroup).WithMany(p => p.StudyGroupMembers)
//                .HasForeignKey(d => d.StudyGroupId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Study_Gro__study__4C6B5938");
//        });

//        modelBuilder.Entity<Tutor>(entity =>
//        {
//            entity.HasKey(e => e.TutorId).HasName("PK__Tutor__50DE5D01023BEEA3");

//            entity.ToTable("Tutor");

//            entity.Property(e => e.TutorId).HasColumnName("tutor_id");
//            entity.Property(e => e.Experience).HasColumnName("experience");
//            entity.Property(e => e.Location)
//                .IsUnicode(false)
//                .HasColumnName("location");
//            entity.Property(e => e.Qualification)
//                .HasMaxLength(100)
//                .IsUnicode(false)
//                .HasColumnName("qualification");
//            entity.Property(e => e.Radius).HasColumnName("radius");
//            entity.Property(e => e.Status)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("status");
//            entity.Property(e => e.TeachingMode)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("teaching_mode");
//            entity.Property(e => e.UserId).HasColumnName("user_id");

//            entity.HasOne(d => d.User).WithMany(p => p.Tutors)
//                .HasForeignKey(d => d.UserId)
//                .HasConstraintName("FK__Tutor__user_id__70DDC3D8");
//        });

//        modelBuilder.Entity<TutorCourse>(entity =>
//        {
//            entity.HasKey(e => new { e.TutorId, e.CourseId }).HasName("PK__Tutor_Co__A82FB27BC5FB3048");

//            entity.ToTable("Tutor_Course");

//            entity.HasIndex(e => e.GradeVerificationStatus, "IX_TutorCourse_Verification");

//            entity.Property(e => e.TutorId).HasColumnName("tutor_id");
//            entity.Property(e => e.CourseId).HasColumnName("course_id");
//            entity.Property(e => e.CompletedDate)
//                .HasColumnType("datetime")
//                .HasColumnName("completed_date");
//            entity.Property(e => e.Grade)
//                .HasMaxLength(10)
//                .IsUnicode(false)
//                .HasColumnName("grade");
//            entity.Property(e => e.GradeVerificationStatus)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasDefaultValue("Pending", "DF_TutorCourse_Verification")
//                .HasColumnName("grade_verification_status");
//            entity.Property(e => e.Institute)
//                .HasMaxLength(150)
//                .IsUnicode(false)
//                .HasColumnName("institute");
//            entity.Property(e => e.IsCompleted).HasColumnName("is_completed");
//            entity.Property(e => e.LabCompleted).HasColumnName("lab_completed");
//            entity.Property(e => e.VerificationRemarks)
//                .HasMaxLength(500)
//                .IsUnicode(false)
//                .HasColumnName("verification_remarks");
//            entity.Property(e => e.VerifiedBy).HasColumnName("verified_by");
//            entity.Property(e => e.VerifiedDate)
//                .HasColumnType("datetime")
//                .HasColumnName("verified_date");

//            entity.HasOne(d => d.Course).WithMany(p => p.TutorCourses)
//                .HasForeignKey(d => d.CourseId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Tutor_Cou__cours__06CD04F7");

//            entity.HasOne(d => d.Tutor).WithMany(p => p.TutorCourses)
//                .HasForeignKey(d => d.TutorId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Tutor_Cou__tutor__05D8E0BE");

//            entity.HasOne(d => d.VerifiedByNavigation).WithMany(p => p.TutorCourses)
//                .HasForeignKey(d => d.VerifiedBy)
//                .HasConstraintName("FK__Tutor_Cou__verif__07C12930");
//        });

//        modelBuilder.Entity<TutorCourseEvidence>(entity =>
//        {
//            entity.HasKey(e => e.EvidenceId).HasName("PK__Tutor_Co__C59A788E6231CE96");

//            entity.ToTable("Tutor_Course_Evidence");

//            entity.HasIndex(e => e.VerificationStatus, "IX_CourseEvidence_Status");

//            entity.Property(e => e.EvidenceId).HasColumnName("evidence_id");
//            entity.Property(e => e.CourseId).HasColumnName("course_id");
//            entity.Property(e => e.EvidenceType)
//                .HasMaxLength(30)
//                .IsUnicode(false)
//                .HasColumnName("evidence_type");
//            entity.Property(e => e.FileName)
//                .HasMaxLength(255)
//                .IsUnicode(false)
//                .HasColumnName("file_name");
//            entity.Property(e => e.FilePath)
//                .HasMaxLength(500)
//                .IsUnicode(false)
//                .HasColumnName("file_path");
//            entity.Property(e => e.Remarks)
//                .HasMaxLength(500)
//                .IsUnicode(false)
//                .HasColumnName("remarks");
//            entity.Property(e => e.TutorId).HasColumnName("tutor_id");
//            entity.Property(e => e.UploadedDate)
//                .HasDefaultValueSql("(getdate())")
//                .HasColumnType("datetime")
//                .HasColumnName("uploaded_date");
//            entity.Property(e => e.VerificationStatus)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasDefaultValue("Pending")
//                .HasColumnName("verification_status");
//            entity.Property(e => e.VerifiedBy).HasColumnName("verified_by");
//            entity.Property(e => e.VerifiedDate)
//                .HasColumnType("datetime")
//                .HasColumnName("verified_date");

//            entity.HasOne(d => d.VerifiedByNavigation).WithMany(p => p.TutorCourseEvidences)
//                .HasForeignKey(d => d.VerifiedBy)
//                .HasConstraintName("FK__Tutor_Cou__verif__6442E2C9");

//            entity.HasOne(d => d.TutorCourse).WithMany(p => p.TutorCourseEvidences)
//                .HasForeignKey(d => new { d.TutorId, d.CourseId })
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Tutor_Course_Evi__634EBE90");
//        });

//        modelBuilder.Entity<TutorCourseRate>(entity =>
//        {
//            entity.HasKey(e => e.RateId).HasName("PK__Tutor_Co__75920B4222F5D0C2");

//            entity.ToTable("Tutor_Course_Rate");

//            entity.Property(e => e.RateId).HasColumnName("rate_id");
//            entity.Property(e => e.AdminSetMaxHourlyRate)
//                .HasColumnType("decimal(10, 2)")
//                .HasColumnName("admin_set_max_hourly_rate");
//            entity.Property(e => e.AdminSetMinHourlyRate)
//                .HasColumnType("decimal(10, 2)")
//                .HasColumnName("admin_set_min_hourly_rate");
//            entity.Property(e => e.CourseId).HasColumnName("course_id");
//            entity.Property(e => e.HourlyRate)
//                .HasColumnType("decimal(10, 2)")
//                .HasColumnName("hourly_rate");
//            entity.Property(e => e.TutorId).HasColumnName("tutor_id");

//            entity.HasOne(d => d.Course).WithMany(p => p.TutorCourseRates)
//                .HasForeignKey(d => d.CourseId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Tutor_Cou__cours__10566F31");

//            entity.HasOne(d => d.Tutor).WithMany(p => p.TutorCourseRates)
//                .HasForeignKey(d => d.TutorId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Tutor_Cou__tutor__0F624AF8");
//        });

//        modelBuilder.Entity<TutorPreviousTeacher>(entity =>
//        {
//            entity.HasKey(e => e.PreviousTeacherId).HasName("PK__Tutor_Pr__E6BA1949AD889867");

//            entity.ToTable("Tutor_Previous_Teacher");

//            entity.HasIndex(e => e.TeacherName, "IX_PreviousTeacher_Name");

//            entity.Property(e => e.PreviousTeacherId).HasColumnName("previous_teacher_id");
//            entity.Property(e => e.CourseId).HasColumnName("course_id");
//            entity.Property(e => e.CreatedDate)
//                .HasDefaultValueSql("(getdate())")
//                .HasColumnType("datetime")
//                .HasColumnName("created_date");
//            entity.Property(e => e.Description)
//                .HasMaxLength(500)
//                .IsUnicode(false)
//                .HasColumnName("description");
//            entity.Property(e => e.Institute)
//                .HasMaxLength(150)
//                .IsUnicode(false)
//                .HasColumnName("institute");
//            entity.Property(e => e.StudyYear).HasColumnName("study_year");
//            entity.Property(e => e.TeacherName)
//                .HasMaxLength(150)
//                .IsUnicode(false)
//                .HasColumnName("teacher_name");
//            entity.Property(e => e.TutorId).HasColumnName("tutor_id");

//            entity.HasOne(d => d.Course).WithMany(p => p.TutorPreviousTeachers)
//                .HasForeignKey(d => d.CourseId)
//                .HasConstraintName("FK__Tutor_Pre__cours__37703C52");

//            entity.HasOne(d => d.Tutor).WithMany(p => p.TutorPreviousTeachers)
//                .HasForeignKey(d => d.TutorId)
//                .OnDelete(DeleteBehavior.ClientSetNull)
//                .HasConstraintName("FK__Tutor_Pre__tutor__367C1819");
//        });

//        modelBuilder.Entity<User>(entity =>
//        {
//            entity.HasKey(e => e.UserId).HasName("PK__Users__B9BE370F84186EE9");

//            entity.HasIndex(e => e.Email, "UQ__Users__AB6E6164903B2DF3").IsUnique();

//            entity.Property(e => e.UserId).HasColumnName("user_id");
//            entity.Property(e => e.Cnic)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("cnic");
//            entity.Property(e => e.Email)
//                .HasMaxLength(100)
//                .IsUnicode(false)
//                .HasColumnName("email");
//            entity.Property(e => e.FullName)
//                .HasMaxLength(100)
//                .IsUnicode(false)
//                .HasColumnName("full_name");
//            entity.Property(e => e.Password)
//                .HasMaxLength(100)
//                .IsUnicode(false)
//                .HasColumnName("password");
//            entity.Property(e => e.Phone)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("phone");
//            entity.Property(e => e.Role)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("role");
//        });

//        modelBuilder.Entity<RequestSlot>(entity =>
//        {
//            entity.ToTable("Request_Slot");

//            entity.HasKey(e => e.RequestSlotId);

//            entity.Property(e => e.RequestSlotId)
//                .HasColumnName("request_slot_id");

//            entity.Property(e => e.RequestId)
//                .HasColumnName("request_id");

//            entity.Property(e => e.Day)
//                .HasMaxLength(20)
//                .IsUnicode(false)
//                .HasColumnName("day");

//            entity.Property(e => e.StartTime)
//                .HasColumnType("time")
//                .HasColumnName("start_time");

//            entity.Property(e => e.EndTime)
//                .HasColumnType("time")
//                .HasColumnName("end_time");

//            entity.Property(e => e.CreatedDate)
//                .HasDefaultValueSql("(GETDATE())")
//                .HasColumnName("created_date");

//            entity.HasOne(e => e.Request)
//                .WithMany()
//                .HasForeignKey(e => e.RequestId);
//        });


//        modelBuilder.Entity<TutorCourseProgrammingLanguage>(entity =>
//        {
//            entity.ToTable("Tutor_Course_Programming_Language");

//            // Composite Primary Key
//            entity.HasKey(x => new
//            {
//                x.TutorId,
//                x.CourseId,
//                x.LanguageId
//            });

//            entity.Property(x => x.TutorId)
//                .HasColumnName("tutor_id");

//            entity.Property(x => x.CourseId)
//                .HasColumnName("course_id");

//            entity.Property(x => x.LanguageId)
//                .HasColumnName("language_id");

//            // Relationship with TutorCourse
//            entity.HasOne(x => x.TutorCourse)
//                .WithMany()
//                .HasForeignKey(x => new
//                {
//                    x.TutorId,
//                    x.CourseId
//                });

//            // Relationship with ProgrammingLanguage
//            entity.HasOne(x => x.Language)
//                .WithMany()
//                .HasForeignKey(x => x.LanguageId);
//        });

//        OnModelCreatingPartial(modelBuilder);
//    }

//    partial void OnModelCreatingPartial(ModelBuilder modelBuilder);
//}












































////using System;
////using System.Collections.Generic;
////using Microsoft.EntityFrameworkCore;

////namespace HouseofTutorAPI.Models;

////public partial class HouseofTutorContext : DbContext
////{
////    public HouseofTutorContext()
////    {
////    }

////    public HouseofTutorContext(DbContextOptions<HouseofTutorContext> options)
////        : base(options)
////    {
////    }

////    public virtual DbSet<Course> Courses { get; set; }

////    public virtual DbSet<CourseCode> CourseCodes { get; set; }

////    public virtual DbSet<CoursePlanSession> CoursePlanSessions { get; set; }

////    public virtual DbSet<Feedback> Feedbacks { get; set; }

////    public virtual DbSet<LtRoom> LtRooms { get; set; }

////    public virtual DbSet<LtRoomBooking> LtRoomBookings { get; set; }

////    public virtual DbSet<LtRoomSchedule> LtRoomSchedules { get; set; }

////    public virtual DbSet<Payment> Payments { get; set; }

////    public virtual DbSet<ProgrammingLanguage> ProgrammingLanguages { get; set; }

////    public virtual DbSet<Request> Requests { get; set; }

////    public virtual DbSet<RequestCoursePlan> RequestCoursePlans { get; set; }

////    public virtual DbSet<RequestGroup> RequestGroups { get; set; }

////    public virtual DbSet<Schedule> Schedules { get; set; }

////    public virtual DbSet<Student> Students { get; set; }

////    public virtual DbSet<StudentCourse> StudentCourses { get; set; }

////    public virtual DbSet<StudentCourseContent> StudentCourseContents { get; set; }

////    public virtual DbSet<StudentCourseFee> StudentCourseFees { get; set; }

////    public virtual DbSet<StudentFriend> StudentFriends { get; set; }

////    public virtual DbSet<StudentSchedule> StudentSchedules { get; set; }

////    public virtual DbSet<StudyGroup> StudyGroups { get; set; }

////    public virtual DbSet<StudyGroupInvitation> StudyGroupInvitations { get; set; }

////    public virtual DbSet<StudyGroupMember> StudyGroupMembers { get; set; }

////    public virtual DbSet<Tutor> Tutors { get; set; }

////    public virtual DbSet<TutorCourse> TutorCourses { get; set; }

////    public virtual DbSet<TutorCourseEvidence> TutorCourseEvidences { get; set; }

////    public virtual DbSet<TutorCourseRate> TutorCourseRates { get; set; }

////    public virtual DbSet<TutorPreviousTeacher> TutorPreviousTeachers { get; set; }

////    public virtual DbSet<User> Users { get; set; }

////    protected override void OnConfiguring(DbContextOptionsBuilder optionsBuilder)
////#warning To protect potentially sensitive information in your connection string, you should move it out of source code. You can avoid scaffolding the connection string by using the Name= syntax to read it from configuration - see https://go.microsoft.com/fwlink/?linkid=2131148. For more guidance on storing connection strings, see https://go.microsoft.com/fwlink/?LinkId=723263.
////        => optionsBuilder.UseSqlServer("Server=MARYUMMALIK\\SQLEXPRESS;Database=HouseofTutor;Trusted_Connection=True;TrustServerCertificate=True;");

////    protected override void OnModelCreating(ModelBuilder modelBuilder)
////    {
////        modelBuilder.Entity<Course>(entity =>
////        {
////            entity.HasKey(e => e.CourseId).HasName("PK__Course__8F1EF7AEC1011B95");

////            entity.ToTable("Course");

////            entity.Property(e => e.CourseId).HasColumnName("course_id");
////            entity.Property(e => e.AdminSetMaxHourlyRate)
////                .HasColumnType("decimal(10, 2)")
////                .HasColumnName("admin_set_max_hourly_rate");
////            entity.Property(e => e.AdminSetMinHourlyRate)
////                .HasColumnType("decimal(10, 2)")
////                .HasColumnName("admin_set_min_hourly_rate");
////            entity.Property(e => e.CourseTitle)
////                .HasMaxLength(100)
////                .IsUnicode(false)
////                .HasColumnName("course_title");
////            entity.Property(e => e.HasLabComponent).HasColumnName("has_lab_component");
////            entity.Property(e => e.StandardClassesPerWeek).HasColumnName("standard_classes_per_week");
////            entity.Property(e => e.StandardDurationWeeks).HasColumnName("standard_duration_weeks");
////            entity.Property(e => e.TotalStandardClasses)
////                .HasComputedColumnSql("([standard_duration_weeks]*[standard_classes_per_week])", true)
////                .HasColumnName("total_standard_classes");
////        });

////        modelBuilder.Entity<CourseCode>(entity =>
////        {
////            entity.HasKey(e => e.CourseCodeId).HasName("PK__Course_C__ED853DAC44CCADFE");

////            entity.ToTable("Course_Code");

////            entity.HasIndex(e => e.CourseCode1, "IX_CourseCode_Code");

////            entity.HasIndex(e => new { e.Institute, e.CourseCode1, e.Program }, "UQ_Course_Code").IsUnique();

////            entity.Property(e => e.CourseCodeId).HasColumnName("course_code_id");
////            entity.Property(e => e.CourseCode1)
////                .HasMaxLength(50)
////                .IsUnicode(false)
////                .HasColumnName("course_code");
////            entity.Property(e => e.CourseId).HasColumnName("course_id");
////            entity.Property(e => e.Description)
////                .HasMaxLength(500)
////                .IsUnicode(false)
////                .HasColumnName("description");
////            entity.Property(e => e.Institute)
////                .HasMaxLength(150)
////                .IsUnicode(false)
////                .HasColumnName("institute");
////            entity.Property(e => e.Program)
////                .HasMaxLength(100)
////                .IsUnicode(false)
////                .HasColumnName("program");

////            entity.HasOne(d => d.Course).WithMany(p => p.CourseCodes)
////                .HasForeignKey(d => d.CourseId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Course_Co__cours__3B40CD36");
////        });

////        modelBuilder.Entity<CoursePlanSession>(entity =>
////        {
////            entity.HasKey(e => e.SessionId).HasName("PK__Course_P__69B13FDCBD1C36B7");

////            entity.ToTable("Course_Plan_Session");

////            entity.HasIndex(e => new { e.PlanId, e.ClassNumber }, "UQ__Course_P__35AC26BE2DAD5E6E").IsUnique();

////            entity.Property(e => e.SessionId).HasColumnName("session_id");
////            entity.Property(e => e.ClassDate).HasColumnName("class_date");
////            entity.Property(e => e.ClassNumber).HasColumnName("class_number");
////            entity.Property(e => e.CreatedDate)
////                .HasDefaultValueSql("(getdate())")
////                .HasColumnType("datetime")
////                .HasColumnName("created_date");
////            entity.Property(e => e.EndTime).HasColumnName("end_time");
////            entity.Property(e => e.PlanId).HasColumnName("plan_id");
////            entity.Property(e => e.StartTime).HasColumnName("start_time");
////            entity.Property(e => e.Status)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasDefaultValue("Scheduled")
////                .HasColumnName("status");
////            entity.Property(e => e.WeekNumber).HasColumnName("week_number");

////            entity.HasOne(d => d.Plan).WithMany(p => p.CoursePlanSessions)
////                .HasForeignKey(d => d.PlanId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Course_Pl__plan___05A3D694");
////        });

////        modelBuilder.Entity<Feedback>(entity =>
////        {
////            entity.HasKey(e => e.FeedbackId).HasName("PK__Feedback__7A6B2B8CF309EA32");

////            entity.ToTable("Feedback");

////            entity.Property(e => e.FeedbackId).HasColumnName("feedback_id");
////            entity.Property(e => e.Comment)
////                .HasMaxLength(255)
////                .IsUnicode(false)
////                .HasColumnName("comment");
////            entity.Property(e => e.CourseId).HasColumnName("course_id");
////            entity.Property(e => e.FeedbackBy)
////                .HasMaxLength(20)
////                .HasColumnName("feedback_by");
////            entity.Property(e => e.FeedbackDate)
////                .HasDefaultValueSql("(getdate())")
////                .HasColumnType("datetime")
////                .HasColumnName("feedback_date");
////            entity.Property(e => e.Rating).HasColumnName("rating");
////            entity.Property(e => e.StudentId).HasColumnName("student_id");
////            entity.Property(e => e.TutorId).HasColumnName("tutor_id");

////            entity.HasOne(d => d.Course).WithMany(p => p.Feedbacks)
////                .HasForeignKey(d => d.CourseId)
////                .HasConstraintName("FK__Feedback__course__45BE5BA9");

////            entity.HasOne(d => d.Student).WithMany(p => p.Feedbacks)
////                .HasForeignKey(d => d.StudentId)
////                .HasConstraintName("FK__Feedback__studen__43D61337");

////            entity.HasOne(d => d.Tutor).WithMany(p => p.Feedbacks)
////                .HasForeignKey(d => d.TutorId)
////                .HasConstraintName("FK__Feedback__tutor___44CA3770");
////        });

////        modelBuilder.Entity<LtRoom>(entity =>
////        {
////            entity.HasKey(e => e.LtRoomId).HasName("PK__LT_Room__C7493DA14900A4F1");

////            entity.ToTable("LT_Room");

////            entity.HasIndex(e => e.RoomName, "UQ__LT_Room__1B7D99CDC91E0610").IsUnique();

////            entity.Property(e => e.LtRoomId).HasColumnName("lt_room_id");
////            entity.Property(e => e.Capacity)
////                .HasDefaultValue(3)
////                .HasColumnName("capacity");
////            entity.Property(e => e.CreatedDate)
////                .HasDefaultValueSql("(getdate())")
////                .HasColumnType("datetime")
////                .HasColumnName("created_date");
////            entity.Property(e => e.RoomName)
////                .HasMaxLength(50)
////                .IsUnicode(false)
////                .HasColumnName("room_name");
////            entity.Property(e => e.Status)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasDefaultValue("Active")
////                .HasColumnName("status");
////        });

////        modelBuilder.Entity<LtRoomBooking>(entity =>
////        {
////            entity.HasKey(e => e.LtBookingId).HasName("PK__LT_Room___4ECCAA7F7ACF5E70");

////            entity.ToTable("LT_Room_Booking");

////            entity.Property(e => e.LtBookingId).HasColumnName("lt_booking_id");
////            entity.Property(e => e.ClassDate).HasColumnName("class_date");
////            entity.Property(e => e.CourseId).HasColumnName("course_id");
////            entity.Property(e => e.CreatedDate)
////                .HasDefaultValueSql("(getdate())")
////                .HasColumnType("datetime")
////                .HasColumnName("created_date");
////            entity.Property(e => e.Day)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasColumnName("day");
////            entity.Property(e => e.EndTime).HasColumnName("end_time");
////            entity.Property(e => e.LtRoomId).HasColumnName("lt_room_id");
////            entity.Property(e => e.StartTime).HasColumnName("start_time");
////            entity.Property(e => e.Status)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasDefaultValue("Booked")
////                .HasColumnName("status");
////            entity.Property(e => e.StudyGroupId).HasColumnName("study_group_id");
////            entity.Property(e => e.TutorId).HasColumnName("tutor_id");

////            entity.HasOne(d => d.Course).WithMany(p => p.LtRoomBookings)
////                .HasForeignKey(d => d.CourseId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__LT_Room_B__cours__5CA1C101");

////            entity.HasOne(d => d.LtRoom).WithMany(p => p.LtRoomBookings)
////                .HasForeignKey(d => d.LtRoomId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__LT_Room_B__lt_ro__5AB9788F");

////            entity.HasOne(d => d.StudyGroup).WithMany(p => p.LtRoomBookings)
////                .HasForeignKey(d => d.StudyGroupId)
////                .HasConstraintName("FK__LT_Room_B__study__5D95E53A");

////            entity.HasOne(d => d.Tutor).WithMany(p => p.LtRoomBookings)
////                .HasForeignKey(d => d.TutorId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__LT_Room_B__tutor__5BAD9CC8");
////        });

////        modelBuilder.Entity<LtRoomSchedule>(entity =>
////        {
////            entity.HasKey(e => e.LtScheduleId).HasName("PK__LT_Room___6866EEFA28556B9A");

////            entity.ToTable("LT_Room_Schedule");

////            entity.Property(e => e.LtScheduleId).HasColumnName("lt_schedule_id");
////            entity.Property(e => e.CreatedDate)
////                .HasDefaultValueSql("(getdate())")
////                .HasColumnType("datetime")
////                .HasColumnName("created_date");
////            entity.Property(e => e.Day)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasColumnName("day");
////            entity.Property(e => e.EndDate).HasColumnName("end_date");
////            entity.Property(e => e.LtRoomId).HasColumnName("lt_room_id");
////            entity.Property(e => e.StartDate).HasColumnName("start_date");
////            entity.Property(e => e.Status)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasDefaultValue("Available")
////                .HasColumnName("status");
////            entity.Property(e => e.Time)
////                .HasMaxLength(100)
////                .IsUnicode(false)
////                .HasColumnName("time");

////            entity.HasOne(d => d.LtRoom).WithMany(p => p.LtRoomSchedules)
////                .HasForeignKey(d => d.LtRoomId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__LT_Room_S__lt_ro__7A672E12");
////        });

////        modelBuilder.Entity<Payment>(entity =>
////        {
////            entity.HasKey(e => e.PaymentId).HasName("PK__Payment__ED1FC9EA39ED4CEC");

////            entity.ToTable("Payment");

////            entity.Property(e => e.PaymentId).HasColumnName("payment_id");
////            entity.Property(e => e.Amount)
////                .HasColumnType("decimal(10, 2)")
////                .HasColumnName("amount");
////            entity.Property(e => e.FeeId).HasColumnName("fee_id");
////            entity.Property(e => e.ParentStatus)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasColumnName("parent_status");
////            entity.Property(e => e.PaymentDate)
////                .HasDefaultValueSql("(getdate())")
////                .HasColumnType("datetime")
////                .HasColumnName("payment_date");
////            entity.Property(e => e.PaymentType)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasColumnName("payment_type");
////            entity.Property(e => e.Remarks)
////                .HasMaxLength(200)
////                .IsUnicode(false)
////                .HasColumnName("remarks");
////            entity.Property(e => e.TutorStatus)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasColumnName("tutor_status");

////            entity.HasOne(d => d.Fee).WithMany(p => p.Payments)
////                .HasForeignKey(d => d.FeeId)
////                .HasConstraintName("FK__Payment__fee_id__3F115E1A");
////        });

////        modelBuilder.Entity<ProgrammingLanguage>(entity =>
////        {
////            entity.HasKey(e => e.LanguageId).HasName("PK__Programm__804CF6B3CED04CFA");

////            entity.ToTable("Programming_Language");

////            entity.HasIndex(e => e.LanguageName, "UQ__Programm__9CE82383ED105919").IsUnique();

////            entity.Property(e => e.LanguageId).HasColumnName("language_id");
////            entity.Property(e => e.LanguageName)
////                .HasMaxLength(100)
////                .IsUnicode(false)
////                .HasColumnName("language_name");
////            entity.Property(e => e.Status)
////                .HasDefaultValue(true)
////                .HasColumnName("status");
////        });

////        modelBuilder.Entity<Request>(entity =>
////        {
////            entity.HasKey(e => e.RequestId).HasName("PK__Request__18D3B90F0E2221AE");

////            entity.ToTable("Request");

////            entity.Property(e => e.RequestId).HasColumnName("request_id");
////            entity.Property(e => e.ClassDate).HasColumnName("class_date");
////            entity.Property(e => e.CourseId).HasColumnName("course_id");
////            entity.Property(e => e.Day)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasColumnName("day");
////            entity.Property(e => e.LearningDuration).HasColumnName("learning_duration");
////            entity.Property(e => e.LearningDurationUnit)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasColumnName("learning_duration_unit");
////            entity.Property(e => e.LearningMode)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasColumnName("learning_mode");
////            entity.Property(e => e.ParentRequestId).HasColumnName("parent_request_id");
////            entity.Property(e => e.RequestDate)
////                .HasDefaultValueSql("(getdate())")
////                .HasColumnType("datetime")
////                .HasColumnName("request_date");
////            entity.Property(e => e.RequestGroupId).HasColumnName("request_group_id");
////            entity.Property(e => e.RequestType)
////                .HasMaxLength(50)
////                .IsUnicode(false)
////                .HasColumnName("request_type");
////            entity.Property(e => e.ResponseDeadline)
////                .HasColumnType("datetime")
////                .HasColumnName("response_deadline");
////            entity.Property(e => e.Status)
////                .HasMaxLength(50)
////                .IsUnicode(false);
////            entity.Property(e => e.StudentId).HasColumnName("student_id");
////            entity.Property(e => e.StudyGroupId).HasColumnName("study_group_id");
////            entity.Property(e => e.Time)
////                .HasMaxLength(100)
////                .IsUnicode(false);
////            entity.Property(e => e.TutorId).HasColumnName("tutor_id");
////            entity.Property(e => e.TutorSequence).HasColumnName("tutor_sequence");

////            entity.HasOne(d => d.Course).WithMany(p => p.Requests)
////                .HasForeignKey(d => d.CourseId)
////                .HasConstraintName("FK__Request__course___7EF6D905");

////            entity.HasOne(d => d.RequestGroup).WithMany(p => p.Requests)
////                .HasForeignKey(d => d.RequestGroupId)
////                .HasConstraintName("FK__Request__request__7C1A6C5A");

////            entity.HasOne(d => d.Student).WithMany(p => p.Requests)
////                .HasForeignKey(d => d.StudentId)
////                .HasConstraintName("FK__Request__student__7D0E9093");

////            entity.HasOne(d => d.StudyGroup).WithMany(p => p.Requests)
////                .HasForeignKey(d => d.StudyGroupId)
////                .HasConstraintName("FK__Request__study_g__7FEAFD3E");

////            entity.HasOne(d => d.Tutor).WithMany(p => p.Requests)
////                .HasForeignKey(d => d.TutorId)
////                .HasConstraintName("FK__Request__tutor_i__7E02B4CC");
////        });

////        modelBuilder.Entity<RequestCoursePlan>(entity =>
////        {
////            entity.HasKey(e => e.PlanId).HasName("PK__Request___BE9F8F1DCD754146");

////            entity.ToTable("Request_Course_Plan");

////            entity.HasIndex(e => e.RequestGroupId, "UQ__Request___30D47C28DECE5AF7").IsUnique();

////            entity.Property(e => e.PlanId).HasColumnName("plan_id");
////            entity.Property(e => e.ApprovedByTutorId).HasColumnName("approved_by_tutor_id");
////            entity.Property(e => e.ApprovedDate)
////                .HasColumnType("datetime")
////                .HasColumnName("approved_date");
////            entity.Property(e => e.ClassDurationMinutes).HasColumnName("class_duration_minutes");
////            entity.Property(e => e.CreatedDate)
////                .HasDefaultValueSql("(getdate())")
////                .HasColumnType("datetime")
////                .HasColumnName("created_date");
////            entity.Property(e => e.OriginalClassesPerWeek).HasColumnName("original_classes_per_week");
////            entity.Property(e => e.OriginalDurationWeeks).HasColumnName("original_duration_weeks");
////            entity.Property(e => e.PlanType)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasColumnName("plan_type");
////            entity.Property(e => e.RequestGroupId).HasColumnName("request_group_id");
////            entity.Property(e => e.RequestedClassesPerWeek).HasColumnName("requested_classes_per_week");
////            entity.Property(e => e.RequestedDurationWeeks).HasColumnName("requested_duration_weeks");
////            entity.Property(e => e.StartDate).HasColumnName("start_date");
////            entity.Property(e => e.Status)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasDefaultValue("Pending")
////                .HasColumnName("status");
////            entity.Property(e => e.TargetEndDate).HasColumnName("target_end_date");
////            entity.Property(e => e.TotalClasses).HasColumnName("total_classes");
////            entity.Property(e => e.TutorRemarks)
////                .HasMaxLength(500)
////                .IsUnicode(false)
////                .HasColumnName("tutor_remarks");

////            entity.HasOne(d => d.ApprovedByTutor).WithMany(p => p.RequestCoursePlans)
////                .HasForeignKey(d => d.ApprovedByTutorId)
////                .HasConstraintName("FK__Request_C__appro__6BE40491");

////            entity.HasOne(d => d.RequestGroup).WithOne(p => p.RequestCoursePlan)
////                .HasForeignKey<RequestCoursePlan>(d => d.RequestGroupId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Request_C__reque__6CD828CA");
////        });

////        modelBuilder.Entity<RequestGroup>(entity =>
////        {
////            entity.HasKey(e => e.RequestGroupId).HasName("PK__Request___30D47C292CB47828");

////            entity.ToTable("Request_Group");

////            entity.Property(e => e.RequestGroupId).HasColumnName("request_group_id");
////            entity.Property(e => e.CourseId).HasColumnName("course_id");
////            entity.Property(e => e.CreatedDate)
////                .HasDefaultValueSql("(getdate())")
////                .HasColumnType("datetime")
////                .HasColumnName("created_date");
////            entity.Property(e => e.CurrentRequestId).HasColumnName("current_request_id");
////            entity.Property(e => e.Status)
////                .HasMaxLength(30)
////                .IsUnicode(false)
////                .HasColumnName("status");
////            entity.Property(e => e.StudentId).HasColumnName("student_id");

////            entity.HasOne(d => d.Course).WithMany(p => p.RequestGroups)
////                .HasForeignKey(d => d.CourseId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Request_G__cours__1CBC4616");

////            entity.HasOne(d => d.Student).WithMany(p => p.RequestGroups)
////                .HasForeignKey(d => d.StudentId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Request_G__stude__1BC821DD");
////        });

////        modelBuilder.Entity<Schedule>(entity =>
////        {
////            entity.HasKey(e => e.ScheduleId).HasName("PK__Schedule__C46A8A6F2F10E46D");

////            entity.ToTable("Schedule");

////            entity.Property(e => e.ScheduleId).HasColumnName("schedule_id");
////            entity.Property(e => e.Day)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasColumnName("day");
////            entity.Property(e => e.EndDate).HasColumnName("end_date");
////            entity.Property(e => e.StartDate).HasColumnName("start_date");
////            entity.Property(e => e.Time)
////                .HasMaxLength(100)
////                .IsUnicode(false)
////                .HasColumnName("time");
////            entity.Property(e => e.TutorId).HasColumnName("tutor_id");
////            entity.Property(e => e.Type)
////                .HasMaxLength(50)
////                .IsUnicode(false);

////            entity.HasOne(d => d.Tutor).WithMany(p => p.Schedules)
////                .HasForeignKey(d => d.TutorId)
////                .HasConstraintName("FK__Schedule__tutor___7D439ABD");
////        });

////        modelBuilder.Entity<Student>(entity =>
////        {
////            entity.HasKey(e => e.StudentId).HasName("PK__Student__2A33069A48D4F48B");

////            entity.ToTable("Student");

////            entity.Property(e => e.StudentId).HasColumnName("student_id");
////            entity.Property(e => e.FatherCnic)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasColumnName("Father_Cnic");
////            entity.Property(e => e.FeeResponsibility)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasColumnName("fee_responsibility");
////            entity.Property(e => e.Location)
////                .IsUnicode(false)
////                .HasColumnName("location");
////            entity.Property(e => e.Status)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasColumnName("status");
////            entity.Property(e => e.UserId).HasColumnName("user_id");

////            entity.HasOne(d => d.User).WithMany(p => p.Students)
////                .HasForeignKey(d => d.UserId)
////                .HasConstraintName("FK__Student__user_id__73BA3083");
////        });

////        modelBuilder.Entity<StudentCourse>(entity =>
////        {
////            entity.HasKey(e => new { e.StudentId, e.CourseId }).HasName("PK__Student___D2C2E9E0B774AFD7");

////            entity.ToTable("Student_Course");

////            entity.Property(e => e.StudentId).HasColumnName("student_id");
////            entity.Property(e => e.CourseId).HasColumnName("course_id");
////            entity.Property(e => e.Grade)
////                .HasMaxLength(10)
////                .IsUnicode(false)
////                .HasColumnName("grade");
////            entity.Property(e => e.PreferredLanguageId).HasColumnName("preferred_language_id");

////            entity.HasOne(d => d.Course).WithMany(p => p.StudentCourses)
////                .HasForeignKey(d => d.CourseId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Student_C__cours__0B91BA14");

////            entity.HasOne(d => d.PreferredLanguage).WithMany(p => p.StudentCourses)
////                .HasForeignKey(d => d.PreferredLanguageId)
////                .HasConstraintName("FK__Student_C__prefe__0C85DE4D");

////            entity.HasOne(d => d.Student).WithMany(p => p.StudentCourses)
////                .HasForeignKey(d => d.StudentId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Student_C__stude__0A9D95DB");
////        });

////        modelBuilder.Entity<StudentCourseContent>(entity =>
////        {
////            entity.HasKey(e => e.ContentId).HasName("PK__Student___655FE51049FA5A26");

////            entity.ToTable("Student_Course_Content");

////            entity.Property(e => e.ContentId).HasColumnName("content_id");
////            entity.Property(e => e.CourseId).HasColumnName("course_id");
////            entity.Property(e => e.Description)
////                .HasMaxLength(500)
////                .IsUnicode(false)
////                .HasColumnName("description");
////            entity.Property(e => e.FileName)
////                .HasMaxLength(255)
////                .IsUnicode(false)
////                .HasColumnName("file_name");
////            entity.Property(e => e.FilePath)
////                .HasMaxLength(500)
////                .IsUnicode(false)
////                .HasColumnName("file_path");
////            entity.Property(e => e.StudentId).HasColumnName("student_id");
////            entity.Property(e => e.Title)
////                .HasMaxLength(150)
////                .IsUnicode(false)
////                .HasColumnName("title");
////            entity.Property(e => e.UploadedDate)
////                .HasDefaultValueSql("(getdate())")
////                .HasColumnType("datetime")
////                .HasColumnName("uploaded_date");

////            entity.HasOne(d => d.Course).WithMany(p => p.StudentCourseContents)
////                .HasForeignKey(d => d.CourseId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Student_C__cours__2180FB33");

////            entity.HasOne(d => d.Student).WithMany(p => p.StudentCourseContents)
////                .HasForeignKey(d => d.StudentId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Student_C__stude__208CD6FA");
////        });

////        modelBuilder.Entity<StudentCourseFee>(entity =>
////        {
////            entity.HasKey(e => e.FeeId).HasName("PK__Student___A19C8AFBC3C63AEC");

////            entity.ToTable("Student_Course_Fee");

////            entity.HasIndex(e => new { e.StudentId, e.TutorId, e.CourseId }, "UQ__Student___80B1FDBCC04F7AC4").IsUnique();

////            entity.Property(e => e.FeeId).HasColumnName("fee_id");
////            entity.Property(e => e.CourseId).HasColumnName("course_id");
////            entity.Property(e => e.CreatedDate)
////                .HasDefaultValueSql("(getdate())")
////                .HasColumnType("datetime")
////                .HasColumnName("created_date");
////            entity.Property(e => e.FeeResponsibility)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasDefaultValue("Parent")
////                .HasColumnName("fee_responsibility");
////            entity.Property(e => e.StudentId).HasColumnName("student_id");
////            entity.Property(e => e.TotalFee)
////                .HasColumnType("decimal(10, 2)")
////                .HasColumnName("total_fee");
////            entity.Property(e => e.TutorId).HasColumnName("tutor_id");

////            entity.HasOne(d => d.Course).WithMany(p => p.StudentCourseFees)
////                .HasForeignKey(d => d.CourseId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Student_C__cours__17F790F9");

////            entity.HasOne(d => d.Student).WithMany(p => p.StudentCourseFees)
////                .HasForeignKey(d => d.StudentId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Student_C__stude__160F4887");

////            entity.HasOne(d => d.Tutor).WithMany(p => p.StudentCourseFees)
////                .HasForeignKey(d => d.TutorId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Student_C__tutor__17036CC0");
////        });

////        modelBuilder.Entity<StudentFriend>(entity =>
////        {
////            entity.HasKey(e => e.FriendshipId).HasName("PK__Student___BC802BCFB97B20CB");

////            entity.ToTable("Student_Friend");

////            entity.Property(e => e.FriendshipId).HasColumnName("friendship_id");
////            entity.Property(e => e.AcceptedDate)
////                .HasColumnType("datetime")
////                .HasColumnName("accepted_date");
////            entity.Property(e => e.FriendStudentId).HasColumnName("friend_student_id");
////            entity.Property(e => e.RequestedDate)
////                .HasDefaultValueSql("(getdate())")
////                .HasColumnType("datetime")
////                .HasColumnName("requested_date");
////            entity.Property(e => e.Status)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasDefaultValue("Pending")
////                .HasColumnName("status");
////            entity.Property(e => e.StudentId).HasColumnName("student_id");

////            entity.HasOne(d => d.FriendStudent).WithMany(p => p.StudentFriendFriendStudents)
////                .HasForeignKey(d => d.FriendStudentId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Student_F__frien__282DF8C2");

////            entity.HasOne(d => d.Student).WithMany(p => p.StudentFriendStudents)
////                .HasForeignKey(d => d.StudentId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Student_F__stude__2739D489");
////        });

////        modelBuilder.Entity<StudentSchedule>(entity =>
////        {
////            entity.HasKey(e => e.ScheduleId).HasName("PK__Student___C46A8A6F7C2DFB81");

////            entity.ToTable("Student_Schedule");

////            entity.Property(e => e.ScheduleId).HasColumnName("schedule_id");
////            entity.Property(e => e.Day)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasColumnName("day");
////            entity.Property(e => e.EndDate).HasColumnName("end_date");
////            entity.Property(e => e.StartDate).HasColumnName("start_date");
////            entity.Property(e => e.StudentId).HasColumnName("student_id");
////            entity.Property(e => e.Time)
////                .HasMaxLength(100)
////                .IsUnicode(false)
////                .HasColumnName("time");
////            entity.Property(e => e.Type)
////                .HasMaxLength(50)
////                .IsUnicode(false);

////            entity.HasOne(d => d.Student).WithMany(p => p.StudentSchedules)
////                .HasForeignKey(d => d.StudentId)
////                .HasConstraintName("FK__Student_S__stude__00200768");
////        });

////        modelBuilder.Entity<StudyGroup>(entity =>
////        {
////            entity.HasKey(e => e.StudyGroupId).HasName("PK__Study_Gr__2471BA0426DE6108");

////            entity.ToTable("Study_Group");

////            entity.Property(e => e.StudyGroupId).HasColumnName("study_group_id");
////            entity.Property(e => e.CourseId).HasColumnName("course_id");
////            entity.Property(e => e.CreatedByStudentId).HasColumnName("created_by_student_id");
////            entity.Property(e => e.CreatedDate)
////                .HasDefaultValueSql("(getdate())")
////                .HasColumnType("datetime")
////                .HasColumnName("created_date");
////            entity.Property(e => e.GroupName)
////                .HasMaxLength(100)
////                .IsUnicode(false)
////                .HasColumnName("group_name");
////            entity.Property(e => e.MaxStudents)
////                .HasDefaultValue(10)
////                .HasColumnName("max_students");
////            entity.Property(e => e.Status)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasDefaultValue("Open")
////                .HasColumnName("status");
////            entity.Property(e => e.TutorId).HasColumnName("tutor_id");

////            entity.HasOne(d => d.Course).WithMany(p => p.StudyGroups)
////                .HasForeignKey(d => d.CourseId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Study_Gro__cours__30C33EC3");

////            entity.HasOne(d => d.CreatedByStudent).WithMany(p => p.StudyGroups)
////                .HasForeignKey(d => d.CreatedByStudentId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Study_Gro__creat__2FCF1A8A");

////            entity.HasOne(d => d.Tutor).WithMany(p => p.StudyGroups)
////                .HasForeignKey(d => d.TutorId)
////                .HasConstraintName("FK__Study_Gro__tutor__31B762FC");
////        });

////        modelBuilder.Entity<StudyGroupInvitation>(entity =>
////        {
////            entity.HasKey(e => e.InvitationId).HasName("PK__Study_Gr__94B74D7C60F426BC");

////            entity.ToTable("Study_Group_Invitation");

////            entity.Property(e => e.InvitationId).HasColumnName("invitation_id");
////            entity.Property(e => e.InvitationDate)
////                .HasDefaultValueSql("(getdate())")
////                .HasColumnType("datetime")
////                .HasColumnName("invitation_date");
////            entity.Property(e => e.InvitedByStudentId).HasColumnName("invited_by_student_id");
////            entity.Property(e => e.InvitedStudentId).HasColumnName("invited_student_id");
////            entity.Property(e => e.Status)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasDefaultValue("Pending")
////                .HasColumnName("status");
////            entity.Property(e => e.StudyGroupId).HasColumnName("study_group_id");

////            entity.HasOne(d => d.InvitedByStudent).WithMany(p => p.StudyGroupInvitationInvitedByStudents)
////                .HasForeignKey(d => d.InvitedByStudentId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Study_Gro__invit__55009F39");

////            entity.HasOne(d => d.InvitedStudent).WithMany(p => p.StudyGroupInvitationInvitedStudents)
////                .HasForeignKey(d => d.InvitedStudentId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Study_Gro__invit__540C7B00");

////            entity.HasOne(d => d.StudyGroup).WithMany(p => p.StudyGroupInvitations)
////                .HasForeignKey(d => d.StudyGroupId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Study_Gro__study__531856C7");
////        });

////        modelBuilder.Entity<StudyGroupMember>(entity =>
////        {
////            entity.HasKey(e => e.GroupMemberId).HasName("PK__Study_Gr__F3C66B8C9F7AD885");

////            entity.ToTable("Study_Group_Member");

////            entity.HasIndex(e => new { e.StudyGroupId, e.StudentId }, "UQ__Study_Gr__96D28A6C28474AED").IsUnique();

////            entity.Property(e => e.GroupMemberId).HasColumnName("group_member_id");
////            entity.Property(e => e.JoinedDate)
////                .HasDefaultValueSql("(getdate())")
////                .HasColumnType("datetime")
////                .HasColumnName("joined_date");
////            entity.Property(e => e.Status)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasDefaultValue("Active")
////                .HasColumnName("status");
////            entity.Property(e => e.StudentId).HasColumnName("student_id");
////            entity.Property(e => e.StudyGroupId).HasColumnName("study_group_id");

////            entity.HasOne(d => d.Student).WithMany(p => p.StudyGroupMembers)
////                .HasForeignKey(d => d.StudentId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Study_Gro__stude__4D5F7D71");

////            entity.HasOne(d => d.StudyGroup).WithMany(p => p.StudyGroupMembers)
////                .HasForeignKey(d => d.StudyGroupId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Study_Gro__study__4C6B5938");
////        });

////        modelBuilder.Entity<Tutor>(entity =>
////        {
////            entity.HasKey(e => e.TutorId).HasName("PK__Tutor__50DE5D01023BEEA3");

////            entity.ToTable("Tutor");

////            entity.Property(e => e.TutorId).HasColumnName("tutor_id");
////            entity.Property(e => e.Experience).HasColumnName("experience");
////            entity.Property(e => e.Location)
////                .IsUnicode(false)
////                .HasColumnName("location");
////            entity.Property(e => e.Qualification)
////                .HasMaxLength(100)
////                .IsUnicode(false)
////                .HasColumnName("qualification");
////            entity.Property(e => e.Radius).HasColumnName("radius");
////            entity.Property(e => e.Status)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasColumnName("status");
////            entity.Property(e => e.TeachingMode)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasColumnName("teaching_mode");
////            entity.Property(e => e.UserId).HasColumnName("user_id");

////            entity.HasOne(d => d.User).WithMany(p => p.Tutors)
////                .HasForeignKey(d => d.UserId)
////                .HasConstraintName("FK__Tutor__user_id__70DDC3D8");
////        });

////        modelBuilder.Entity<TutorCourse>(entity =>
////        {
////            entity.HasKey(e => new { e.TutorId, e.CourseId }).HasName("PK__Tutor_Co__A82FB27BC5FB3048");

////            entity.ToTable("Tutor_Course");

////            entity.HasIndex(e => e.GradeVerificationStatus, "IX_TutorCourse_Verification");

////            entity.Property(e => e.TutorId).HasColumnName("tutor_id");
////            entity.Property(e => e.CourseId).HasColumnName("course_id");
////            entity.Property(e => e.CompletedDate)
////                .HasColumnType("datetime")
////                .HasColumnName("completed_date");
////            entity.Property(e => e.Grade)
////                .HasMaxLength(10)
////                .IsUnicode(false)
////                .HasColumnName("grade");
////            entity.Property(e => e.GradeVerificationStatus)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasDefaultValue("Pending", "DF_TutorCourse_Verification")
////                .HasColumnName("grade_verification_status");
////            entity.Property(e => e.Institute)
////                .HasMaxLength(150)
////                .IsUnicode(false)
////                .HasColumnName("institute");
////            entity.Property(e => e.IsCompleted).HasColumnName("is_completed");
////            entity.Property(e => e.LabCompleted).HasColumnName("lab_completed");
////            entity.Property(e => e.VerificationRemarks)
////                .HasMaxLength(500)
////                .IsUnicode(false)
////                .HasColumnName("verification_remarks");
////            entity.Property(e => e.VerifiedBy).HasColumnName("verified_by");
////            entity.Property(e => e.VerifiedDate)
////                .HasColumnType("datetime")
////                .HasColumnName("verified_date");

////            entity.HasOne(d => d.Course).WithMany(p => p.TutorCourses)
////                .HasForeignKey(d => d.CourseId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Tutor_Cou__cours__06CD04F7");

////            entity.HasOne(d => d.Tutor).WithMany(p => p.TutorCourses)
////                .HasForeignKey(d => d.TutorId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Tutor_Cou__tutor__05D8E0BE");

////            entity.HasOne(d => d.VerifiedByNavigation).WithMany(p => p.TutorCourses)
////                .HasForeignKey(d => d.VerifiedBy)
////                .HasConstraintName("FK__Tutor_Cou__verif__07C12930");

////            entity.HasMany(d => d.Languages).WithMany(p => p.TutorCourses)
////                .UsingEntity<Dictionary<string, object>>(
////                    "TutorCourseProgrammingLanguage",
////                    r => r.HasOne<ProgrammingLanguage>().WithMany()
////                        .HasForeignKey("LanguageId")
////                        .OnDelete(DeleteBehavior.ClientSetNull)
////                        .HasConstraintName("FK__Tutor_Cou__langu__7849DB76"),
////                    l => l.HasOne<TutorCourse>().WithMany()
////                        .HasForeignKey("TutorId", "CourseId")
////                        .OnDelete(DeleteBehavior.ClientSetNull)
////                        .HasConstraintName("FK__Tutor_Course_Pro__7755B73D"),
////                    j =>
////                    {
////                        j.HasKey("TutorId", "CourseId", "LanguageId").HasName("PK__Tutor_Co__1AAFFE8DD20474C7");
////                        j.ToTable("Tutor_Course_Programming_Language");
////                        j.IndexerProperty<int>("TutorId").HasColumnName("tutor_id");
////                        j.IndexerProperty<int>("CourseId").HasColumnName("course_id");
////                        j.IndexerProperty<int>("LanguageId").HasColumnName("language_id");
////                    });
////        });

////        modelBuilder.Entity<TutorCourseEvidence>(entity =>
////        {
////            entity.HasKey(e => e.EvidenceId).HasName("PK__Tutor_Co__C59A788E6231CE96");

////            entity.ToTable("Tutor_Course_Evidence");

////            entity.HasIndex(e => e.VerificationStatus, "IX_CourseEvidence_Status");

////            entity.Property(e => e.EvidenceId).HasColumnName("evidence_id");
////            entity.Property(e => e.CourseId).HasColumnName("course_id");
////            entity.Property(e => e.EvidenceType)
////                .HasMaxLength(30)
////                .IsUnicode(false)
////                .HasColumnName("evidence_type");
////            entity.Property(e => e.FileName)
////                .HasMaxLength(255)
////                .IsUnicode(false)
////                .HasColumnName("file_name");
////            entity.Property(e => e.FilePath)
////                .HasMaxLength(500)
////                .IsUnicode(false)
////                .HasColumnName("file_path");
////            entity.Property(e => e.Remarks)
////                .HasMaxLength(500)
////                .IsUnicode(false)
////                .HasColumnName("remarks");
////            entity.Property(e => e.TutorId).HasColumnName("tutor_id");
////            entity.Property(e => e.UploadedDate)
////                .HasDefaultValueSql("(getdate())")
////                .HasColumnType("datetime")
////                .HasColumnName("uploaded_date");
////            entity.Property(e => e.VerificationStatus)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasDefaultValue("Pending")
////                .HasColumnName("verification_status");
////            entity.Property(e => e.VerifiedBy).HasColumnName("verified_by");
////            entity.Property(e => e.VerifiedDate)
////                .HasColumnType("datetime")
////                .HasColumnName("verified_date");

////            entity.HasOne(d => d.VerifiedByNavigation).WithMany(p => p.TutorCourseEvidences)
////                .HasForeignKey(d => d.VerifiedBy)
////                .HasConstraintName("FK__Tutor_Cou__verif__6442E2C9");

////            entity.HasOne(d => d.TutorCourse).WithMany(p => p.TutorCourseEvidences)
////                .HasForeignKey(d => new { d.TutorId, d.CourseId })
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Tutor_Course_Evi__634EBE90");
////        });

////        modelBuilder.Entity<TutorCourseRate>(entity =>
////        {
////            entity.HasKey(e => e.RateId).HasName("PK__Tutor_Co__75920B4222F5D0C2");

////            entity.ToTable("Tutor_Course_Rate");

////            entity.Property(e => e.RateId).HasColumnName("rate_id");
////            entity.Property(e => e.AdminSetMaxHourlyRate)
////                .HasColumnType("decimal(10, 2)")
////                .HasColumnName("admin_set_max_hourly_rate");
////            entity.Property(e => e.AdminSetMinHourlyRate)
////                .HasColumnType("decimal(10, 2)")
////                .HasColumnName("admin_set_min_hourly_rate");
////            entity.Property(e => e.CourseId).HasColumnName("course_id");
////            entity.Property(e => e.HourlyRate)
////                .HasColumnType("decimal(10, 2)")
////                .HasColumnName("hourly_rate");
////            entity.Property(e => e.TutorId).HasColumnName("tutor_id");

////            entity.HasOne(d => d.Course).WithMany(p => p.TutorCourseRates)
////                .HasForeignKey(d => d.CourseId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Tutor_Cou__cours__10566F31");

////            entity.HasOne(d => d.Tutor).WithMany(p => p.TutorCourseRates)
////                .HasForeignKey(d => d.TutorId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Tutor_Cou__tutor__0F624AF8");
////        });

////        modelBuilder.Entity<TutorPreviousTeacher>(entity =>
////        {
////            entity.HasKey(e => e.PreviousTeacherId).HasName("PK__Tutor_Pr__E6BA1949AD889867");

////            entity.ToTable("Tutor_Previous_Teacher");

////            entity.HasIndex(e => e.TeacherName, "IX_PreviousTeacher_Name");

////            entity.Property(e => e.PreviousTeacherId).HasColumnName("previous_teacher_id");
////            entity.Property(e => e.CourseId).HasColumnName("course_id");
////            entity.Property(e => e.CreatedDate)
////                .HasDefaultValueSql("(getdate())")
////                .HasColumnType("datetime")
////                .HasColumnName("created_date");
////            entity.Property(e => e.Description)
////                .HasMaxLength(500)
////                .IsUnicode(false)
////                .HasColumnName("description");
////            entity.Property(e => e.Institute)
////                .HasMaxLength(150)
////                .IsUnicode(false)
////                .HasColumnName("institute");
////            entity.Property(e => e.StudyYear).HasColumnName("study_year");
////            entity.Property(e => e.TeacherName)
////                .HasMaxLength(150)
////                .IsUnicode(false)
////                .HasColumnName("teacher_name");
////            entity.Property(e => e.TutorId).HasColumnName("tutor_id");

////            entity.HasOne(d => d.Course).WithMany(p => p.TutorPreviousTeachers)
////                .HasForeignKey(d => d.CourseId)
////                .HasConstraintName("FK__Tutor_Pre__cours__37703C52");

////            entity.HasOne(d => d.Tutor).WithMany(p => p.TutorPreviousTeachers)
////                .HasForeignKey(d => d.TutorId)
////                .OnDelete(DeleteBehavior.ClientSetNull)
////                .HasConstraintName("FK__Tutor_Pre__tutor__367C1819");
////        });

////        modelBuilder.Entity<User>(entity =>
////        {
////            entity.HasKey(e => e.UserId).HasName("PK__Users__B9BE370F84186EE9");

////            entity.HasIndex(e => e.Email, "UQ__Users__AB6E6164903B2DF3").IsUnique();

////            entity.Property(e => e.UserId).HasColumnName("user_id");
////            entity.Property(e => e.Cnic)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasColumnName("cnic");
////            entity.Property(e => e.Email)
////                .HasMaxLength(100)
////                .IsUnicode(false)
////                .HasColumnName("email");
////            entity.Property(e => e.FullName)
////                .HasMaxLength(100)
////                .IsUnicode(false)
////                .HasColumnName("full_name");
////            entity.Property(e => e.Password)
////                .HasMaxLength(100)
////                .IsUnicode(false)
////                .HasColumnName("password");
////            entity.Property(e => e.Phone)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasColumnName("phone");
////            entity.Property(e => e.Role)
////                .HasMaxLength(20)
////                .IsUnicode(false)
////                .HasColumnName("role");
////        });

////        OnModelCreatingPartial(modelBuilder);
////    }

////    partial void OnModelCreatingPartial(ModelBuilder modelBuilder);
////}
