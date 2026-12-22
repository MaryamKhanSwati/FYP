using HouseofTutorAPI.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Security.Claims;

namespace HouseofTutorAPI.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class ParentController : ControllerBase
    {
        private readonly HouseofTutorContext db;

        public ParentController(HouseofTutorContext _db)
        {
            db = _db;
        }
        private async Task<Student?> VerifyChild(int studentId)
        {
            var userIdClaim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

            if (string.IsNullOrEmpty(userIdClaim))
                return null;

            int userId = int.Parse(userIdClaim);

            var parent = await db.Users
                .FirstOrDefaultAsync(x => x.UserId == userId);

            if (parent == null)
                return null;

            return await db.Students.FirstOrDefaultAsync(x =>
                x.StudentId == studentId &&
                x.FatherCnic == parent.Cnic);
        }

        [HttpGet("my-children")]  // GET ALL CHILDREN OF LOGGED-IN PARENT
        public async Task<IActionResult> GetMyChildren()
        {
            try
            {
                var userIdClaim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

                if (string.IsNullOrEmpty(userIdClaim))
                    return Unauthorized(new
                    {
                        message = "User not logged in."
                    });

                int userId = int.Parse(userIdClaim);

                var parent = await db.Users
                    .FirstOrDefaultAsync(x => x.UserId == userId);

                if (parent == null)
                {
                    return NotFound(new
                    {
                        message = "Parent not found."
                    });
                }

                if (string.IsNullOrWhiteSpace(parent.Cnic))
                {
                    return BadRequest(new
                    {
                        message = "Parent CNIC not found."
                    });
                }

                var children = await (
                    from s in db.Students
                    join u in db.Users
                        on s.UserId equals u.UserId
                    where s.FatherCnic == parent.Cnic
                     && s.FeeResponsibility != null
                  && s.FeeResponsibility.ToLower() == "byparent"
                    select new
                    {
                        s.StudentId,
                        u.UserId,
                        u.FullName,
                        u.Email,
                        u.Phone,
                        u.Cnic,
                        s.Location,
                        s.Latitude,
                        s.Longitude
                    }).ToListAsync();

                return Ok(children);
            }
            catch (Exception ex)
            {
                return StatusCode(500, new
                {
                    message = ex.Message
                });
            }
        }

        // GET CHILD PROFILE
        [HttpGet("child-profile/{studentId}")]
        public async Task<IActionResult> ChildProfile(int studentId)
        {
            try
            {
                var verify = await VerifyChild(studentId);

                if (verify == null)
                {
                    return Unauthorized(new
                    {
                        message = "This student does not belong to you."
                    });
                }

                var child = await (
                    from s in db.Students
                    join u in db.Users
                        on s.UserId equals u.UserId
                    where s.StudentId == studentId
                    select new
                    {
                        s.StudentId,
                        u.UserId,
                        u.FullName,
                        u.Email,
                        u.Phone,
                        u.Cnic,
                        s.Location,
                        s.Latitude,
                        s.Longitude
                    }).FirstOrDefaultAsync();

                if (child == null)
                {
                    return NotFound(new
                    {
                        message = "Student not found."
                    });
                }

                return Ok(child);
            }
            catch (Exception ex)
            {
                return StatusCode(500, new
                {
                    message = ex.Message
                });
            }
        }

        // GET CHILD COURSES
        [HttpGet("child-courses/{studentId}")]
        public async Task<IActionResult> ChildCourses(int studentId)
        {
            try
            {
                var verify = await VerifyChild(studentId);

                if (verify == null)
                {
                    return Unauthorized(new
                    {
                        message = "This student does not belong to you."
                    });
                }

                var courses = await (
                    from sc in db.StudentCourses
                    join c in db.Courses
                        on sc.CourseId equals c.CourseId
                    where sc.StudentId == studentId
                    select new
                    {
                        c.CourseId,
                        c.CourseTitle
                    }).ToListAsync();

                return Ok(courses);
            }
            catch (Exception ex)
            {
                return StatusCode(500, new
                {
                    message = ex.Message
                });
            }
        }


        [HttpGet("child-classes/{studentId}/{courseId}")]
        public async Task<IActionResult> ChildClasses(int studentId, int courseId)
        {
            try
            {
                var verify = await VerifyChild(studentId);

                if (verify == null)
                {
                    return Unauthorized(new
                    {
                        message = "This student does not belong to you."
                    });
                }

                var classes = await (
                    from r in db.Requests
                    join t in db.Tutors
                        on r.TutorId equals t.TutorId
                    join u in db.Users
                        on t.UserId equals u.UserId
                    join c in db.Courses
                        on r.CourseId equals c.CourseId

                    where r.StudentId == studentId
                       && r.CourseId == courseId      // <-- Filter by course

                    orderby r.ClassDate descending,
                            r.Day,
                            r.Time

                    select new ParentChildClassesDto
                    {
                        RequestId = r.RequestId,
                        TutorId = t.TutorId,
                        TutorName = u.FullName,
                        TutorEmail = u.Email,
                        TutorPhone = u.Phone,

                        CourseId = c.CourseId,
                        CourseName = c.CourseTitle,

                        RequestDate = r.RequestDate,
                        Status = r.Status,
                        Day = r.Day,
                        Time = r.Time,
                        ClassDate = r.ClassDate,
                        RequestType = r.RequestType,
                        ParentRequestId = r.ParentRequestId
                    }

                ).ToListAsync();

                return Ok(classes);
            }
            catch (Exception ex)
            {
                return StatusCode(500, new
                {
                    message = ex.Message
                });
            }
        }

        // GET CHILD SCHEDULE
        [HttpGet("child-schedule/{studentId}")]
        public async Task<IActionResult> ChildSchedule(int studentId)
        {
            try
            {
                var verify = await VerifyChild(studentId);

                if (verify == null)
                {
                    return Unauthorized(new
                    {
                        message = "This student does not belong to you."
                    });
                }

                var schedule = await db.StudentSchedules
                    .Where(x => x.StudentId == studentId)
                    .OrderBy(x => x.Day)
                    .ThenBy(x => x.Time)
                    .Select(x => new
                    {
                        x.ScheduleId,
                        x.Day,
                        x.Time,
                        x.StartDate,
                        x.EndDate,
                        x.Type
                    })
                    .ToListAsync();

                return Ok(schedule);
            }
            catch (Exception ex)
            {
                return StatusCode(500, new
                {
                    message = ex.Message
                });
            }
        }

        [HttpGet("child-tutors/{studentId}")]
        public async Task<IActionResult> ChildTutors(int studentId)
        {
            try
            {
                var verify = await VerifyChild(studentId);

                if (verify == null)
                {
                    return Unauthorized(new
                    {
                        message = "This student does not belong to you."
                    });
                }

                var tutors = await (
                    from r in db.Requests

                    join t in db.Tutors
                        on r.TutorId equals t.TutorId

                    join u in db.Users
                        on t.UserId equals u.UserId

                    join c in db.Courses
                        on r.CourseId equals c.CourseId

                    where r.StudentId == studentId
                    // && r.Status == "Accepted"

                    select new
                    {
                        TutorId = t.TutorId,

                        FullName = u.FullName,
                        Email = u.Email,
                        Phone = u.Phone,

                        Qualification = t.Qualification,
                        Experience = t.Experience,
                        Radius = t.Radius,

                        CourseTitle = c.CourseTitle
                    })
                    .ToListAsync();

                var result = tutors
                    .GroupBy(x => x.TutorId)
                    .Select(g => new
                    {
                        TutorId = g.Key,

                        FullName = g.First().FullName,
                        Email = g.First().Email,
                        Phone = g.First().Phone,

                        Qualification = g.First().Qualification,
                        Experience = g.First().Experience,
                        Radius = g.First().Radius,

                        CoursesTeaching = g
                            .Select(x => x.CourseTitle)
                            .Distinct()
                            .ToList()
                    })
                    .ToList();

                return Ok(result);
            }
            catch (Exception ex)
            {
                return StatusCode(500, new
                {
                    message = ex.Message
                });
            }
        }

        // GET CHILD CLASSES
        [HttpGet("child-classes/{studentId}")]
        public async Task<IActionResult> ChildClasses(int studentId)
        {
            try
            {
                var verify = await VerifyChild(studentId);

                if (verify == null)
                {
                    return Unauthorized(new
                    {
                        message = "This student does not belong to you."
                    });
                }

                var classes = await (
                    from r in db.Requests
                    join t in db.Tutors
                        on r.TutorId equals t.TutorId
                    join u in db.Users
                        on t.UserId equals u.UserId
                    join c in db.Courses
                        on r.CourseId equals c.CourseId
                    where r.StudentId == studentId
                    orderby r.ClassDate descending, r.Day, r.Time
                    select new ParentChildClassesDto
                    {
                        RequestId = r.RequestId,
                        TutorId = t.TutorId,
                        TutorName = u.FullName,
                        TutorEmail = u.Email,
                        TutorPhone = u.Phone,
                        CourseId = c.CourseId,
                        CourseName = c.CourseTitle,
                        RequestDate = r.RequestDate,
                        Status = r.Status,
                        Day = r.Day,
                        Time = r.Time,
                        ClassDate = r.ClassDate,
                        RequestType = r.RequestType,
                        ParentRequestId = r.ParentRequestId
                    }

                ).ToListAsync();

                return Ok(classes);
            }
            catch (Exception ex)
            {
                return StatusCode(500, new
                {
                    message = ex.Message
                });
            }
        }

        [Authorize]
        [HttpGet("children-fee")]
        public IActionResult GetChildrenFee()
        {
            try
            {
                int userId = int.Parse(
                    User.FindFirst(ClaimTypes.NameIdentifier)?.Value
                );

                // Get logged-in parent
                var parent = db.Users
                    .FirstOrDefault(x =>
                        x.UserId == userId &&
                        x.Role == "Parent");

                if (parent == null)
                {
                    return Unauthorized("Parent not found.");
                }

                // Get all children of this parent
                var children = db.Students
                    .Include(s => s.User)
                    .Where(s => s.FatherCnic == parent.Cnic && s.FeeResponsibility == "ByParent")
                    .ToList();

                if (!children.Any())
                {
                    return Ok(new
                    {
                        TotalFee = 0,
                        TotalPaid = 0,
                        TotalRemaining = 0,
                        Children = new List<object>()
                    });
                }

                var result = children.Select(student =>
                {
                    // Get all fees of this child
                    var fees = (
                        from fee in db.StudentCourseFees

                        join course in db.Courses
                            on fee.CourseId equals course.CourseId

                        join tutor in db.Tutors
                            on fee.TutorId equals tutor.TutorId

                        join tutorUser in db.Users
                            on tutor.UserId equals tutorUser.UserId

                        where fee.StudentId == student.StudentId

                        select new
                        {
                            fee.FeeId,
                            fee.CourseId,
                            Course = course.CourseTitle,
                            Tutor = tutorUser.FullName,
                            TotalFee = fee.TotalFee,

                            Paid = db.Payments
                                .Where(p =>
                                    p.FeeId == fee.FeeId &&
                                    p.TutorStatus == "Received")
                                .Sum(p => (decimal?)p.Amount) ?? 0
                        }
                    ).ToList();

                    // Course-wise remaining
                    var courseFees = fees.Select(f => new
                    {
                        f.FeeId,
                        f.CourseId,
                        f.Course,
                        f.Tutor,
                        f.TotalFee,
                        f.Paid,
                        Remaining = f.TotalFee - f.Paid
                    }).ToList();

                    // Child total
                    decimal childTotalFee = courseFees.Sum(x => x.TotalFee);
                    decimal childPaid = courseFees.Sum(x => x.Paid);
                    decimal childRemaining = courseFees.Sum(x => x.Remaining);

                    return new
                    {
                        StudentId = student.StudentId,

                        StudentName = student.User != null
                            ? student.User.FullName
                            : "Unknown",

                        TotalFee = childTotalFee,
                        TotalPaid = childPaid,
                        TotalRemaining = childRemaining,

                        Courses = courseFees
                    };
                }).ToList();

                // Parent overall totals
                decimal totalFee = result.Sum(x => x.TotalFee);
                decimal totalPaid = result.Sum(x => x.TotalPaid);
                decimal totalRemaining = result.Sum(x => x.TotalRemaining);

                return Ok(new
                {
                    TotalFee = totalFee,
                    TotalPaid = totalPaid,
                    TotalRemaining = totalRemaining,

                    Children = result
                });
            }
            catch (Exception ex)
            {
                return StatusCode(500, new
                {
                    message = "An error occurred while getting children fees.",
                    error = ex.Message
                });
            }
        }

        [Authorize]
        [HttpPost("send-payment")]
        public IActionResult SendPayment(PaymentRequestDto model)
        {
            var fee = db.StudentCourseFees
                .FirstOrDefault(x => x.FeeId == model.FeeId);

            if (fee == null)
                return NotFound();

            var received = db.Payments
                .Where(x => x.FeeId == model.FeeId &&
                            x.TutorStatus == "Received")
                .Sum(x => (decimal?)x.Amount) ?? 0;

            var remaining = fee.TotalFee - received;

            if (model.Amount <= 0)
                return BadRequest("Invalid Amount.");

            if (model.Amount > remaining)
                return BadRequest("Amount exceeds remaining balance.");

            var payment = new Payment
            {
                FeeId = model.FeeId,
                Amount = model.Amount,
                PaymentType = model.Amount == remaining ? "Full" : "Partial",
                PaymentDate = DateTime.Now,
                ParentStatus = "Sent",
                TutorStatus = "Pending"
            };

            db.Payments.Add(payment);
            db.SaveChanges();

            return Ok(new
            {
                Message = "Payment Sent Successfully."
            });
        }
    }
    public class ParentChildClassesDto
    {
        public int RequestId { get; set; }
        public int TutorId { get; set; }
        public string TutorName { get; set; }
        public string TutorEmail { get; set; }
        public string TutorPhone { get; set; }
        public int CourseId { get; set; }
        public string CourseName { get; set; }
        public DateTime? RequestDate { get; set; }
        public string Status { get; set; }
        public string Day { get; set; }
        public string Time { get; set; }
        public DateOnly? ClassDate { get; set; }
        public string RequestType { get; set; }
        public int? ParentRequestId { get; set; }
    }

    public class PaymentRequestDto
    {
        public int FeeId { get; set; }
        public decimal Amount { get; set; }
    }
}











































//using HouseofTutorAPI.Models;
//using Microsoft.AspNetCore.Authorization;
//using Microsoft.AspNetCore.Http;
//using Microsoft.AspNetCore.Mvc;
//using Microsoft.EntityFrameworkCore;
//using System.Security.Claims;

//namespace HouseofTutorAPI.Controllers
//{
//    [Route("api/[controller]")]
//    [ApiController]
//    public class ParentController : ControllerBase
//    {
//        private readonly HouseofTutorContext db;

//        public ParentController(HouseofTutorContext _db)
//        {
//            db = _db;
//        }
//        private async Task<Student?> VerifyChild(int studentId)
//        {
//            var userIdClaim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

//            if (string.IsNullOrEmpty(userIdClaim))
//                return null;

//            int userId = int.Parse(userIdClaim);

//            var parent = await db.Users
//                .FirstOrDefaultAsync(x => x.UserId == userId);

//            if (parent == null)
//                return null;

//            return await db.Students.FirstOrDefaultAsync(x =>
//                x.StudentId == studentId &&
//                x.FatherCnic == parent.Cnic);
//        }

//        [HttpGet("my-children")]  // GET ALL CHILDREN OF LOGGED-IN PARENT
//        public async Task<IActionResult> GetMyChildren()
//        {
//            try
//            {
//                var userIdClaim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

//                if (string.IsNullOrEmpty(userIdClaim))
//                    return Unauthorized(new
//                    {
//                        message = "User not logged in."
//                    });

//                int userId = int.Parse(userIdClaim);

//                var parent = await db.Users
//                    .FirstOrDefaultAsync(x => x.UserId == userId);

//                if (parent == null)
//                {
//                    return NotFound(new
//                    {
//                        message = "Parent not found."
//                    });
//                }

//                if (string.IsNullOrWhiteSpace(parent.Cnic))
//                {
//                    return BadRequest(new
//                    {
//                        message = "Parent CNIC not found."
//                    });
//                }

//                var children = await (
//                    from s in db.Students
//                    join u in db.Users
//                        on s.UserId equals u.UserId
//                    where s.FatherCnic == parent.Cnic
//                     && s.FeeResponsibility != null
//                  && s.FeeResponsibility.ToLower() == "byparent"
//                    select new
//                    {
//                        s.StudentId,
//                        u.UserId,
//                        u.FullName,
//                        u.Email,
//                        u.Phone,
//                        u.Cnic,
//                        s.Location,
//                        s.Latitude,
//                        s.Longitude
//                    }).ToListAsync();

//                return Ok(children);
//            }
//            catch (Exception ex)
//            {
//                return StatusCode(500, new
//                {
//                    message = ex.Message
//                });
//            }
//        }

//        // GET CHILD PROFILE
//        [HttpGet("child-profile/{studentId}")]
//        public async Task<IActionResult> ChildProfile(int studentId)
//        {
//            try
//            {
//                var verify = await VerifyChild(studentId);

//                if (verify == null)
//                {
//                    return Unauthorized(new
//                    {
//                        message = "This student does not belong to you."
//                    });
//                }

//                var child = await (
//                    from s in db.Students
//                    join u in db.Users
//                        on s.UserId equals u.UserId
//                    where s.StudentId == studentId
//                    select new
//                    {
//                        s.StudentId,
//                        u.UserId,
//                        u.FullName,
//                        u.Email,
//                        u.Phone,
//                        u.Cnic,
//                        s.Location,
//                        s.Latitude,
//                        s.Longitude
//                    }).FirstOrDefaultAsync();

//                if (child == null)
//                {
//                    return NotFound(new
//                    {
//                        message = "Student not found."
//                    });
//                }

//                return Ok(child);
//            }
//            catch (Exception ex)
//            {
//                return StatusCode(500, new
//                {
//                    message = ex.Message
//                });
//            }
//        }

//        // GET CHILD COURSES
//        [HttpGet("child-courses/{studentId}")]
//        public async Task<IActionResult> ChildCourses(int studentId)
//        {
//            try
//            {
//                var verify = await VerifyChild(studentId);

//                if (verify == null)
//                {
//                    return Unauthorized(new
//                    {
//                        message = "This student does not belong to you."
//                    });
//                }

//                var courses = await (
//                    from sc in db.StudentCourses
//                    join c in db.Courses
//                        on sc.CourseId equals c.CourseId
//                    where sc.StudentId == studentId
//                    select new
//                    {
//                        c.CourseId,
//                        c.CourseTitle
//                    }).ToListAsync();

//                return Ok(courses);
//            }
//            catch (Exception ex)
//            {
//                return StatusCode(500, new
//                {
//                    message = ex.Message
//                });
//            }
//        }


//        [HttpGet("child-classes/{studentId}/{courseId}")]
//        public async Task<IActionResult> ChildClasses(int studentId, int courseId)
//        {
//            try
//            {
//                var verify = await VerifyChild(studentId);

//                if (verify == null)
//                {
//                    return Unauthorized(new
//                    {
//                        message = "This student does not belong to you."
//                    });
//                }

//                var classes = await (
//                    from r in db.Requests
//                    join t in db.Tutors
//                        on r.TutorId equals t.TutorId
//                    join u in db.Users
//                        on t.UserId equals u.UserId
//                    join c in db.Courses
//                        on r.CourseId equals c.CourseId

//                    where r.StudentId == studentId
//                       && r.CourseId == courseId      // <-- Filter by course

//                    orderby r.ClassDate descending,
//                            r.Day,
//                            r.Time

//                    select new ParentChildClassesDto
//                    {
//                        RequestId = r.RequestId,
//                        TutorId = t.TutorId,
//                        TutorName = u.FullName,
//                        TutorEmail = u.Email,
//                        TutorPhone = u.Phone,

//                        CourseId = c.CourseId,
//                        CourseName = c.CourseTitle,

//                        RequestDate = r.RequestDate,
//                        Status = r.Status,
//                        Day = r.Day,
//                        Time = r.Time,
//                        ClassDate = r.ClassDate,
//                        RequestType = r.RequestType,
//                        ParentRequestId = r.ParentRequestId
//                    }

//                ).ToListAsync();

//                return Ok(classes);
//            }
//            catch (Exception ex)
//            {
//                return StatusCode(500, new
//                {
//                    message = ex.Message
//                });
//            }
//        }

//        // GET CHILD SCHEDULE
//        [HttpGet("child-schedule/{studentId}")]
//        public async Task<IActionResult> ChildSchedule(int studentId)
//        {
//            try
//            {
//                var verify = await VerifyChild(studentId);

//                if (verify == null)
//                {
//                    return Unauthorized(new
//                    {
//                        message = "This student does not belong to you."
//                    });
//                }

//                var schedule = await db.StudentSchedules
//                    .Where(x => x.StudentId == studentId)
//                    .OrderBy(x => x.Day)
//                    .ThenBy(x => x.Time)
//                    .Select(x => new
//                    {
//                        x.ScheduleId,
//                        x.Day,
//                        x.Time,
//                        x.StartDate,
//                        x.EndDate,
//                        x.Type
//                    })
//                    .ToListAsync();

//                return Ok(schedule);
//            }
//            catch (Exception ex)
//            {
//                return StatusCode(500, new
//                {
//                    message = ex.Message
//                });
//            }
//        }

//        [HttpGet("child-tutors/{studentId}")]
//        public async Task<IActionResult> ChildTutors(int studentId)
//        {
//            try
//            {
//                var verify = await VerifyChild(studentId);

//                if (verify == null)
//                {
//                    return Unauthorized(new
//                    {
//                        message = "This student does not belong to you."
//                    });
//                }

//                var tutors = await (
//                    from r in db.Requests

//                    join t in db.Tutors
//                        on r.TutorId equals t.TutorId

//                    join u in db.Users
//                        on t.UserId equals u.UserId

//                    join c in db.Courses
//                        on r.CourseId equals c.CourseId

//                    where r.StudentId == studentId
//                    // && r.Status == "Accepted"

//                    select new
//                    {
//                        TutorId = t.TutorId,

//                        FullName = u.FullName,
//                        Email = u.Email,
//                        Phone = u.Phone,

//                        Qualification = t.Qualification,
//                        Experience = t.Experience,
//                        Radius = t.Radius,

//                        CourseTitle = c.CourseTitle
//                    })
//                    .ToListAsync();

//                var result = tutors
//                    .GroupBy(x => x.TutorId)
//                    .Select(g => new
//                    {
//                        TutorId = g.Key,

//                        FullName = g.First().FullName,
//                        Email = g.First().Email,
//                        Phone = g.First().Phone,

//                        Qualification = g.First().Qualification,
//                        Experience = g.First().Experience,
//                        Radius = g.First().Radius,

//                        CoursesTeaching = g
//                            .Select(x => x.CourseTitle)
//                            .Distinct()
//                            .ToList()
//                    })
//                    .ToList();

//                return Ok(result);
//            }
//            catch (Exception ex)
//            {
//                return StatusCode(500, new
//                {
//                    message = ex.Message
//                });
//            }
//        }

//        // GET CHILD CLASSES
//        [HttpGet("child-classes/{studentId}")]
//        public async Task<IActionResult> ChildClasses(int studentId)
//        {
//            try
//            {
//                var verify = await VerifyChild(studentId);

//                if (verify == null)
//                {
//                    return Unauthorized(new
//                    {
//                        message = "This student does not belong to you."
//                    });
//                }

//                var classes = await (
//                    from r in db.Requests
//                    join t in db.Tutors
//                        on r.TutorId equals t.TutorId
//                    join u in db.Users
//                        on t.UserId equals u.UserId
//                    join c in db.Courses
//                        on r.CourseId equals c.CourseId
//                    where r.StudentId == studentId
//                    orderby r.ClassDate descending, r.Day, r.Time
//                    select new ParentChildClassesDto
//                    {
//                        RequestId = r.RequestId,
//                        TutorId = t.TutorId,
//                        TutorName = u.FullName,
//                        TutorEmail = u.Email,
//                        TutorPhone = u.Phone,
//                        CourseId = c.CourseId,
//                        CourseName = c.CourseTitle,
//                        RequestDate = r.RequestDate,
//                        Status = r.Status,
//                        Day = r.Day,
//                        Time = r.Time,
//                        ClassDate = r.ClassDate,
//                        RequestType = r.RequestType,
//                        ParentRequestId = r.ParentRequestId
//                    }

//                ).ToListAsync();

//                return Ok(classes);
//            }
//            catch (Exception ex)
//            {
//                return StatusCode(500, new
//                {
//                    message = ex.Message
//                });
//            }
//        }

//        [Authorize]
//        [HttpGet("children-fee")]
//        public IActionResult GetChildrenFee()
//        {
//            try
//            {
//                int userId = int.Parse(
//                    User.FindFirst(ClaimTypes.NameIdentifier)?.Value
//                );

//                // Get logged-in parent
//                var parent = db.Users
//                    .FirstOrDefault(x =>
//                        x.UserId == userId &&
//                        x.Role == "Parent");

//                if (parent == null)
//                {
//                    return Unauthorized("Parent not found.");
//                }

//                // Get all children of this parent
//                var children = db.Students
//                    .Include(s => s.User)
//                    .Where(s => s.FatherCnic == parent.Cnic && s.FeeResponsibility == "ByParent")
//                    .ToList();

//                if (!children.Any())
//                {
//                    return Ok(new
//                    {
//                        TotalFee = 0,
//                        TotalPaid = 0,
//                        TotalRemaining = 0,
//                        Children = new List<object>()
//                    });
//                }

//                var result = children.Select(student =>
//                {
//                    // Get all fees of this child
//                    var fees = (
//                        from fee in db.StudentCourseFees

//                        join course in db.Courses
//                            on fee.CourseId equals course.CourseId

//                        join tutor in db.Tutors
//                            on fee.TutorId equals tutor.TutorId

//                        join tutorUser in db.Users
//                            on tutor.UserId equals tutorUser.UserId

//                        where fee.StudentId == student.StudentId

//                        select new
//                        {
//                            fee.FeeId,
//                            fee.CourseId,
//                            Course = course.CourseTitle,
//                            Tutor = tutorUser.FullName,
//                            TotalFee = fee.TotalFee,

//                            Paid = db.Payments
//                                .Where(p =>
//                                    p.FeeId == fee.FeeId &&
//                                    p.TutorStatus == "Received")
//                                .Sum(p => (decimal?)p.Amount) ?? 0
//                        }
//                    ).ToList();

//                    // Course-wise remaining
//                    var courseFees = fees.Select(f => new
//                    {
//                        f.FeeId,
//                        f.CourseId,
//                        f.Course,
//                        f.Tutor,
//                        f.TotalFee,
//                        f.Paid,
//                        Remaining = f.TotalFee - f.Paid
//                    }).ToList();

//                    // Child total
//                    decimal childTotalFee = courseFees.Sum(x => x.TotalFee);
//                    decimal childPaid = courseFees.Sum(x => x.Paid);
//                    decimal childRemaining = courseFees.Sum(x => x.Remaining);

//                    return new
//                    {
//                        StudentId = student.StudentId,

//                        StudentName = student.User != null
//                            ? student.User.FullName
//                            : "Unknown",

//                        TotalFee = childTotalFee,
//                        TotalPaid = childPaid,
//                        TotalRemaining = childRemaining,

//                        Courses = courseFees
//                    };
//                }).ToList();

//                // Parent overall totals
//                decimal totalFee = result.Sum(x => x.TotalFee);
//                decimal totalPaid = result.Sum(x => x.TotalPaid);
//                decimal totalRemaining = result.Sum(x => x.TotalRemaining);

//                return Ok(new
//                {
//                    TotalFee = totalFee,
//                    TotalPaid = totalPaid,
//                    TotalRemaining = totalRemaining,

//                    Children = result
//                });
//            }
//            catch (Exception ex)
//            {
//                return StatusCode(500, new
//                {
//                    message = "An error occurred while getting children fees.",
//                    error = ex.Message
//                });
//            }
//        }

//        [Authorize]
//        [HttpPost("send-payment")]
//        public IActionResult SendPayment(PaymentRequestDto model)
//        {
//            var fee = db.StudentCourseFees
//                .FirstOrDefault(x => x.FeeId == model.FeeId);

//            if (fee == null)
//                return NotFound();

//            var received = db.Payments
//                .Where(x => x.FeeId == model.FeeId &&
//                            x.TutorStatus == "Received")
//                .Sum(x => (decimal?)x.Amount) ?? 0;

//            var remaining = fee.TotalFee - received;

//            if (model.Amount <= 0)
//                return BadRequest("Invalid Amount.");

//            if (model.Amount > remaining)
//                return BadRequest("Amount exceeds remaining balance.");

//            var payment = new Payment
//            {
//                FeeId = model.FeeId,
//                Amount = model.Amount,
//                PaymentType = model.Amount == remaining ? "Full" : "Partial",
//                PaymentDate = DateTime.Now,
//                ParentStatus = "Sent",
//                TutorStatus = "Pending"
//            };

//            db.Payments.Add(payment);
//            db.SaveChanges();

//            return Ok(new
//            {
//                Message = "Payment Sent Successfully."
//            });
//        }

//        // ============================================================
//        // LT ATTENDANCE + TOPIC PROGRESS (PARENT, VIEW-ONLY)
//        // Same shape as Student/lt-progress for the linked child.
//        // Parents receive NO make-up notifications (by design).
//        // ============================================================

//        [Authorize]
//        [HttpGet("child-progress/{studentId}")]
//        public async Task<IActionResult> ChildProgress(int studentId, [FromQuery] int? courseId)
//        {
//            try
//            {
//                var verify = await VerifyChild(studentId);

//                if (verify == null)
//                {
//                    return Unauthorized(new
//                    {
//                        success = false,
//                        message = "This student does not belong to you."
//                    });
//                }

//                var subjectIds = await (
//                    from m in db.StudyGroupMembers
//                    join g in db.StudyGroups on m.StudyGroupId equals g.StudyGroupId
//                    join t in db.Tutors on g.TutorId equals t.TutorId
//                    where m.StudentId == studentId
//                        && m.Status == "Active"
//                        && t.TeachingMode == "Non-Visiting"
//                    select g.CourseId).Distinct().ToListAsync();

//                if (courseId.HasValue)
//                    subjectIds = subjectIds.Where(id => id == courseId.Value).ToList();

//                var subjects = new List<object>();

//                foreach (var subjectId in subjectIds.OrderBy(id => id))
//                {
//                    string courseTitle = await db.Courses
//                        .Where(c => c.CourseId == subjectId)
//                        .Select(c => c.CourseTitle)
//                        .FirstOrDefaultAsync() ?? "Subject";

//                    var topics = await db.CourseTopics
//                        .Where(t => t.CourseId == subjectId && t.Status == "Active")
//                        .OrderBy(t => t.DisplayOrder)
//                        .ThenBy(t => t.TopicId)
//                        .ToListAsync();

//                    var progressRows = await db.StudentTopicProgresses
//                        .Where(p => p.StudentId == studentId && p.CourseId == subjectId)
//                        .ToListAsync();

//                    var topicViews = topics.Select(t =>
//                    {
//                        var progress = progressRows.FirstOrDefault(p => p.TopicId == t.TopicId);

//                        return new
//                        {
//                            topicId = t.TopicId,
//                            topicTitle = t.TopicTitle,
//                            description = t.Description,
//                            displayOrder = t.DisplayOrder,
//                            status = progress?.Status ?? "NotStarted",
//                            missedDate = progress?.MissedDate?.ToString("yyyy-MM-dd") ?? "",
//                            updatedDate = progress?.UpdatedDate
//                        };
//                    }).ToList();

//                    var attendanceRows = await (
//                        from a in db.LtStudentAttendances
//                        join s in db.LtAttendanceSessions
//                            on a.AttendanceSessionId equals s.AttendanceSessionId
//                        where a.StudentId == studentId && s.CourseId == subjectId
//                        orderby s.ClassDate descending
//                        select new { a, s }).ToListAsync();

//                    var attendanceViews = new List<object>();

//                    foreach (var row in attendanceRows)
//                    {
//                        var coveredTopics = await db.LtAttendanceSessionTopics
//                            .Where(x => x.AttendanceSessionId == row.s.AttendanceSessionId)
//                            .Select(x => db.CourseTopics
//                                .Where(t => t.TopicId == x.TopicId)
//                                .Select(t => t.TopicTitle)
//                                .FirstOrDefault() ?? "")
//                            .ToListAsync();

//                        attendanceViews.Add(new
//                        {
//                            attendanceSessionId = row.s.AttendanceSessionId,
//                            classDate = row.s.ClassDate.ToString("yyyy-MM-dd"),
//                            classTime = row.s.ClassTime,
//                            status = row.a.Status,
//                            topicsCovered = coveredTopics
//                        });
//                    }

//                    var makeupRows = await (
//                        from mt in db.LtMakeupStudentTopics
//                        join mc in db.LtMakeupClasses
//                            on mt.MakeupClassId equals mc.MakeupClassId
//                        where mt.StudentId == studentId && mc.CourseId == subjectId
//                        orderby mc.MakeupDate descending
//                        select new { mt, mc }).ToListAsync();

//                    var makeupViews = new List<object>();

//                    foreach (var makeupGroup in makeupRows.GroupBy(x => x.mt.MakeupClassId))
//                    {
//                        var first = makeupGroup.First();

//                        makeupViews.Add(new
//                        {
//                            makeupClassId = makeupGroup.Key,
//                            makeupDate = first.mc.MakeupDate.ToString("yyyy-MM-dd"),
//                            makeupTime = first.mc.MakeupTime,
//                            status = first.mc.Status,
//                            tutorName = await db.Users
//                                .Where(u => db.Tutors.Any(t => t.TutorId == first.mc.TutorId && t.UserId == u.UserId))
//                                .Select(u => u.FullName)
//                                .FirstOrDefaultAsync() ?? "Tutor",
//                            topics = makeupGroup.Select(x => new
//                            {
//                                topicId = x.mt.TopicId,
//                                topicTitle = db.CourseTopics
//                                    .Where(t => t.TopicId == x.mt.TopicId)
//                                    .Select(t => t.TopicTitle)
//                                    .FirstOrDefault() ?? "",
//                                attendanceStatus = x.mt.AttendanceStatus,
//                                topicCovered = x.mt.TopicCovered
//                            }).ToList()
//                        });
//                    }

//                    subjects.Add(new
//                    {
//                        courseId = subjectId,
//                        courseTitle,
//                        totalTopics = topicViews.Count,
//                        completedCount = topicViews.Count(t => t.status == "Completed"),
//                        missedCount = topicViews.Count(t => t.status == "Missed"),
//                        pendingCount = topicViews.Count(t => t.status == "Pending"),
//                        topics = topicViews,
//                        attendanceHistory = attendanceViews,
//                        scheduledMakeups = makeupViews
//                    });
//                }

//                return Ok(new
//                {
//                    success = true,
//                    studentId,
//                    totalSubjects = subjects.Count,
//                    subjects
//                });
//            }
//            catch (Exception ex)
//            {
//                return StatusCode(500, new
//                {
//                    success = false,
//                    message = "Error loading child progress.",
//                    error = ex.InnerException?.Message ?? ex.Message
//                });
//            }
//        }
//    }
//    public class ParentChildClassesDto
//    {
//        public int RequestId { get; set; }
//        public int TutorId { get; set; }
//        public string TutorName { get; set; }
//        public string TutorEmail { get; set; }
//        public string TutorPhone { get; set; }
//        public int CourseId { get; set; }
//        public string CourseName { get; set; }
//        public DateTime? RequestDate { get; set; }
//        public string Status { get; set; }
//        public string Day { get; set; }
//        public string Time { get; set; }
//        public DateOnly? ClassDate { get; set; }
//        public string RequestType { get; set; }
//        public int? ParentRequestId { get; set; }
//    }

//    public class PaymentRequestDto
//    {
//        public int FeeId { get; set; }
//        public decimal Amount { get; set; }
//    }
//}




























////using HouseofTutorAPI.Models;
////using Microsoft.AspNetCore.Authorization;
////using Microsoft.AspNetCore.Http;
////using Microsoft.AspNetCore.Mvc;
////using Microsoft.EntityFrameworkCore;
////using System.Security.Claims;

////namespace HouseofTutorAPI.Controllers
////{
////    [Route("api/[controller]")]
////    [ApiController]
////    public class ParentController : ControllerBase
////    {
////        private readonly HouseofTutorContext db;

////        public ParentController(HouseofTutorContext _db)
////        {
////            db = _db;
////        }
////        private async Task<Student?> VerifyChild(int studentId)
////        {
////            var userIdClaim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

////            if (string.IsNullOrEmpty(userIdClaim))
////                return null;

////            int userId = int.Parse(userIdClaim);

////            var parent = await db.Users
////                .FirstOrDefaultAsync(x => x.UserId == userId);

////            if (parent == null)
////                return null;

////            return await db.Students.FirstOrDefaultAsync(x =>
////                x.StudentId == studentId &&
////                x.FatherCnic == parent.Cnic);
////        }

////        [HttpGet("my-children")]  // GET ALL CHILDREN OF LOGGED-IN PARENT
////        public async Task<IActionResult> GetMyChildren()
////        {
////            try
////            {
////                var userIdClaim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

////                if (string.IsNullOrEmpty(userIdClaim))
////                    return Unauthorized(new
////                    {
////                        message = "User not logged in."
////                    });

////                int userId = int.Parse(userIdClaim);

////                var parent = await db.Users
////                    .FirstOrDefaultAsync(x => x.UserId == userId);

////                if (parent == null)
////                {
////                    return NotFound(new
////                    {
////                        message = "Parent not found."
////                    });
////                }

////                if (string.IsNullOrWhiteSpace(parent.Cnic))
////                {
////                    return BadRequest(new
////                    {
////                        message = "Parent CNIC not found."
////                    });
////                }

////                var children = await (
////                    from s in db.Students
////                    join u in db.Users
////                        on s.UserId equals u.UserId
////                    where s.FatherCnic == parent.Cnic
////                     && s.FeeResponsibility != null
////                  && s.FeeResponsibility.ToLower() == "byparent"
////                    select new
////                    {
////                        s.StudentId,
////                        u.UserId,
////                        u.FullName,
////                        u.Email,
////                        u.Phone,
////                        u.Cnic,
////                        s.Location,
////                        s.Latitude,
////                        s.Longitude
////                    }).ToListAsync();

////                return Ok(children);
////            }
////            catch (Exception ex)
////            {
////                return StatusCode(500, new
////                {
////                    message = ex.Message
////                });
////            }
////        }

////        // GET CHILD PROFILE
////        [HttpGet("child-profile/{studentId}")]
////        public async Task<IActionResult> ChildProfile(int studentId)
////        {
////            try
////            {
////                var verify = await VerifyChild(studentId);

////                if (verify == null)
////                {
////                    return Unauthorized(new
////                    {
////                        message = "This student does not belong to you."
////                    });
////                }

////                var child = await (
////                    from s in db.Students
////                    join u in db.Users
////                        on s.UserId equals u.UserId
////                    where s.StudentId == studentId
////                    select new
////                    {
////                        s.StudentId,
////                        u.UserId,
////                        u.FullName,
////                        u.Email,
////                        u.Phone,
////                        u.Cnic,
////                        s.Location,
////                        s.Latitude,
////                        s.Longitude
////                    }).FirstOrDefaultAsync();

////                if (child == null)
////                {
////                    return NotFound(new
////                    {
////                        message = "Student not found."
////                    });
////                }

////                return Ok(child);
////            }
////            catch (Exception ex)
////            {
////                return StatusCode(500, new
////                {
////                    message = ex.Message
////                });
////            }
////        }

////        // GET CHILD COURSES
////        [HttpGet("child-courses/{studentId}")]
////        public async Task<IActionResult> ChildCourses(int studentId)
////        {
////            try
////            {
////                var verify = await VerifyChild(studentId);

////                if (verify == null)
////                {
////                    return Unauthorized(new
////                    {
////                        message = "This student does not belong to you."
////                    });
////                }

////                var courses = await (
////                    from sc in db.StudentCourses
////                    join c in db.Courses
////                        on sc.CourseId equals c.CourseId
////                    where sc.StudentId == studentId
////                    select new
////                    {
////                        c.CourseId,
////                        c.CourseTitle
////                    }).ToListAsync();

////                return Ok(courses);
////            }
////            catch (Exception ex)
////            {
////                return StatusCode(500, new
////                {
////                    message = ex.Message
////                });
////            }
////        }


////        [HttpGet("child-classes/{studentId}/{courseId}")]
////        public async Task<IActionResult> ChildClasses(int studentId, int courseId)
////        {
////            try
////            {
////                var verify = await VerifyChild(studentId);

////                if (verify == null)
////                {
////                    return Unauthorized(new
////                    {
////                        message = "This student does not belong to you."
////                    });
////                }

////                var classes = await (
////                    from r in db.Requests
////                    join t in db.Tutors
////                        on r.TutorId equals t.TutorId
////                    join u in db.Users
////                        on t.UserId equals u.UserId
////                    join c in db.Courses
////                        on r.CourseId equals c.CourseId

////                    where r.StudentId == studentId
////                       && r.CourseId == courseId      // <-- Filter by course

////                    orderby r.ClassDate descending,
////                            r.Day,
////                            r.Time

////                    select new ParentChildClassesDto
////                    {
////                        RequestId = r.RequestId,
////                        TutorId = t.TutorId,
////                        TutorName = u.FullName,
////                        TutorEmail = u.Email,
////                        TutorPhone = u.Phone,

////                        CourseId = c.CourseId,
////                        CourseName = c.CourseTitle,

////                        RequestDate = r.RequestDate,
////                        Status = r.Status,
////                        Day = r.Day,
////                        Time = r.Time,
////                        ClassDate = r.ClassDate,
////                        RequestType = r.RequestType,
////                        ParentRequestId = r.ParentRequestId
////                    }

////                ).ToListAsync();

////                return Ok(classes);
////            }
////            catch (Exception ex)
////            {
////                return StatusCode(500, new
////                {
////                    message = ex.Message
////                });
////            }
////        }

////        // GET CHILD SCHEDULE
////        [HttpGet("child-schedule/{studentId}")]
////        public async Task<IActionResult> ChildSchedule(int studentId)
////        {
////            try
////            {
////                var verify = await VerifyChild(studentId);

////                if (verify == null)
////                {
////                    return Unauthorized(new
////                    {
////                        message = "This student does not belong to you."
////                    });
////                }

////                var schedule = await db.StudentSchedules
////                    .Where(x => x.StudentId == studentId)
////                    .OrderBy(x => x.Day)
////                    .ThenBy(x => x.Time)
////                    .Select(x => new
////                    {
////                        x.ScheduleId,
////                        x.Day,
////                        x.Time,
////                        x.StartDate,
////                        x.EndDate,
////                        x.Type
////                    })
////                    .ToListAsync();

////                return Ok(schedule);
////            }
////            catch (Exception ex)
////            {
////                return StatusCode(500, new
////                {
////                    message = ex.Message
////                });
////            }
////        }

////        [HttpGet("child-tutors/{studentId}")]
////        public async Task<IActionResult> ChildTutors(int studentId)
////        {
////            try
////            {
////                var verify = await VerifyChild(studentId);

////                if (verify == null)
////                {
////                    return Unauthorized(new
////                    {
////                        message = "This student does not belong to you."
////                    });
////                }

////                var tutors = await (
////                    from r in db.Requests

////                    join t in db.Tutors
////                        on r.TutorId equals t.TutorId

////                    join u in db.Users
////                        on t.UserId equals u.UserId

////                    join c in db.Courses
////                        on r.CourseId equals c.CourseId

////                    where r.StudentId == studentId
////                    // && r.Status == "Accepted"

////                    select new
////                    {
////                        TutorId = t.TutorId,

////                        FullName = u.FullName,
////                        Email = u.Email,
////                        Phone = u.Phone,

////                        Qualification = t.Qualification,
////                        Experience = t.Experience,
////                        Radius = t.Radius,

////                        CourseTitle = c.CourseTitle
////                    })
////                    .ToListAsync();

////                var result = tutors
////                    .GroupBy(x => x.TutorId)
////                    .Select(g => new
////                    {
////                        TutorId = g.Key,

////                        FullName = g.First().FullName,
////                        Email = g.First().Email,
////                        Phone = g.First().Phone,

////                        Qualification = g.First().Qualification,
////                        Experience = g.First().Experience,
////                        Radius = g.First().Radius,

////                        CoursesTeaching = g
////                            .Select(x => x.CourseTitle)
////                            .Distinct()
////                            .ToList()
////                    })
////                    .ToList();

////                return Ok(result);
////            }
////            catch (Exception ex)
////            {
////                return StatusCode(500, new
////                {
////                    message = ex.Message
////                });
////            }
////        }

////        // GET CHILD CLASSES
////        [HttpGet("child-classes/{studentId}")]
////        public async Task<IActionResult> ChildClasses(int studentId)
////        {
////            try
////            {
////                var verify = await VerifyChild(studentId);

////                if (verify == null)
////                {
////                    return Unauthorized(new
////                    {
////                        message = "This student does not belong to you."
////                    });
////                }

////                var classes = await (
////                    from r in db.Requests
////                    join t in db.Tutors
////                        on r.TutorId equals t.TutorId
////                    join u in db.Users
////                        on t.UserId equals u.UserId
////                    join c in db.Courses
////                        on r.CourseId equals c.CourseId
////                    where r.StudentId == studentId
////                    orderby r.ClassDate descending, r.Day, r.Time
////                    select new ParentChildClassesDto
////                    {
////                        RequestId = r.RequestId,
////                        TutorId = t.TutorId,
////                        TutorName = u.FullName,
////                        TutorEmail = u.Email,
////                        TutorPhone = u.Phone,
////                        CourseId = c.CourseId,
////                        CourseName = c.CourseTitle,
////                        RequestDate = r.RequestDate,
////                        Status = r.Status,
////                        Day = r.Day,
////                        Time = r.Time,
////                        ClassDate = r.ClassDate,
////                        RequestType = r.RequestType,
////                        ParentRequestId = r.ParentRequestId
////                    }

////                ).ToListAsync();

////                return Ok(classes);
////            }
////            catch (Exception ex)
////            {
////                return StatusCode(500, new
////                {
////                    message = ex.Message
////                });
////            }
////        }

////        [Authorize]
////        [HttpGet("children-fee")]
////        public IActionResult GetChildrenFee()
////        {
////            try
////            {
////                int userId = int.Parse(
////                    User.FindFirst(ClaimTypes.NameIdentifier)?.Value
////                );

////                // Get logged-in parent
////                var parent = db.Users
////                    .FirstOrDefault(x =>
////                        x.UserId == userId &&
////                        x.Role == "Parent");

////                if (parent == null)
////                {
////                    return Unauthorized("Parent not found.");
////                }

////                // Get all children of this parent
////                var children = db.Students
////                    .Include(s => s.User)
////                    .Where(s => s.FatherCnic == parent.Cnic && s.FeeResponsibility == "ByParent")
////                    .ToList();

////                if (!children.Any())
////                {
////                    return Ok(new
////                    {
////                        TotalFee = 0,
////                        TotalPaid = 0,
////                        TotalRemaining = 0,
////                        Children = new List<object>()
////                    });
////                }

////                var result = children.Select(student =>
////                {
////                    // Get all fees of this child
////                    var fees = (
////                        from fee in db.StudentCourseFees

////                        join course in db.Courses
////                            on fee.CourseId equals course.CourseId

////                        join tutor in db.Tutors
////                            on fee.TutorId equals tutor.TutorId

////                        join tutorUser in db.Users
////                            on tutor.UserId equals tutorUser.UserId

////                        where fee.StudentId == student.StudentId

////                        select new
////                        {
////                            fee.FeeId,
////                            fee.CourseId,
////                            Course = course.CourseTitle,
////                            Tutor = tutorUser.FullName,
////                            TotalFee = fee.TotalFee,

////                            Paid = db.Payments
////                                .Where(p =>
////                                    p.FeeId == fee.FeeId &&
////                                    p.TutorStatus == "Received")
////                                .Sum(p => (decimal?)p.Amount) ?? 0
////                        }
////                    ).ToList();

////                    // Course-wise remaining
////                    var courseFees = fees.Select(f => new
////                    {
////                        f.FeeId,
////                        f.CourseId,
////                        f.Course,
////                        f.Tutor,
////                        f.TotalFee,
////                        f.Paid,
////                        Remaining = f.TotalFee - f.Paid
////                    }).ToList();

////                    // Child total
////                    decimal childTotalFee = courseFees.Sum(x => x.TotalFee);
////                    decimal childPaid = courseFees.Sum(x => x.Paid);
////                    decimal childRemaining = courseFees.Sum(x => x.Remaining);

////                    return new
////                    {
////                        StudentId = student.StudentId,

////                        StudentName = student.User != null
////                            ? student.User.FullName
////                            : "Unknown",

////                        TotalFee = childTotalFee,
////                        TotalPaid = childPaid,
////                        TotalRemaining = childRemaining,

////                        Courses = courseFees
////                    };
////                }).ToList();

////                // Parent overall totals
////                decimal totalFee = result.Sum(x => x.TotalFee);
////                decimal totalPaid = result.Sum(x => x.TotalPaid);
////                decimal totalRemaining = result.Sum(x => x.TotalRemaining);

////                return Ok(new
////                {
////                    TotalFee = totalFee,
////                    TotalPaid = totalPaid,
////                    TotalRemaining = totalRemaining,

////                    Children = result
////                });
////            }
////            catch (Exception ex)
////            {
////                return StatusCode(500, new
////                {
////                    message = "An error occurred while getting children fees.",
////                    error = ex.Message
////                });
////            }
////        }

////        [Authorize]
////        [HttpPost("send-payment")]
////        public IActionResult SendPayment(PaymentRequestDto model)
////        {
////            var fee = db.StudentCourseFees
////                .FirstOrDefault(x => x.FeeId == model.FeeId);

////            if (fee == null)
////                return NotFound();

////            var received = db.Payments
////                .Where(x => x.FeeId == model.FeeId &&
////                            x.TutorStatus == "Received")
////                .Sum(x => (decimal?)x.Amount) ?? 0;

////            var remaining = fee.TotalFee - received;

////            if (model.Amount <= 0)
////                return BadRequest("Invalid Amount.");

////            if (model.Amount > remaining)
////                return BadRequest("Amount exceeds remaining balance.");

////            var payment = new Payment
////            {
////                FeeId = model.FeeId,
////                Amount = model.Amount,
////                PaymentType = model.Amount == remaining ? "Full" : "Partial",
////                PaymentDate = DateTime.Now,
////                ParentStatus = "Sent",
////                TutorStatus = "Pending"
////            };

////            db.Payments.Add(payment);
////            db.SaveChanges();

////            return Ok(new
////            {
////                Message = "Payment Sent Successfully."
////            });
////        }
////    }
////    public class ParentChildClassesDto
////    {
////        public int RequestId { get; set; }
////        public int TutorId { get; set; }
////        public string TutorName { get; set; }
////        public string TutorEmail { get; set; }
////        public string TutorPhone { get; set; }
////        public int CourseId { get; set; }
////        public string CourseName { get; set; }
////        public DateTime? RequestDate { get; set; }
////        public string Status { get; set; }
////        public string Day { get; set; }
////        public string Time { get; set; }
////        public DateOnly? ClassDate { get; set; }
////        public string RequestType { get; set; }
////        public int? ParentRequestId { get; set; }
////    }

////    public class PaymentRequestDto
////    {
////        public int FeeId { get; set; }
////        public decimal Amount { get; set; }
////    }
////}
