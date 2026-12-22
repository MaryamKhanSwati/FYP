using HouseofTutorAPI.Models;
using HouseofTutorAPI.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace HouseofTutorAPI.Controllers
{
    // Stored in-app notifications (InApp_Notification) for whoever is logged in.
    [Route("api/[controller]")]
    [ApiController]
    [Authorize]
    public class NotificationController : ControllerBase
    {
        private readonly HouseofTutorContext db;
        public NotificationController(HouseofTutorContext _db) => db = _db;

        private IQueryable<InAppNotification> Mine()
        {
            var userId = User.UserId() ?? 0;
            return db.InAppNotifications.Where(n => n.UserId == userId);
        }

        [HttpGet]
        public async Task<IActionResult> List() => Ok(new
        {
            unreadCount = await Mine().CountAsync(n => !n.IsRead),
            notifications = await Mine()
                .OrderByDescending(n => n.CreatedDate).ThenByDescending(n => n.NotificationId)
                .Take(100)
                .Select(n => new
                {
                    n.NotificationId,
                    n.Title,
                    n.Message,
                    n.NotificationType,
                    n.ReferenceId,
                    n.IsRead,
                    n.CreatedDate
                })
                .ToListAsync()
        });

        [HttpGet("unread-count")]
        public async Task<IActionResult> UnreadCount() =>
            Ok(new { count = await Mine().CountAsync(n => !n.IsRead) });

        [HttpPut("{id}/read")]
        public async Task<IActionResult> MarkRead(int id)
        {
            var notification = await Mine().FirstOrDefaultAsync(n => n.NotificationId == id);
            if (notification == null) return NotFound(new { message = "Notification not found." });
            notification.IsRead = true;
            await db.SaveChangesAsync();
            return Ok(new { message = "Marked as read." });
        }

        [HttpPut("read-all")]
        public async Task<IActionResult> MarkAllRead()
        {
            var unread = await Mine().Where(n => !n.IsRead).ToListAsync();
            unread.ForEach(n => n.IsRead = true);
            await db.SaveChangesAsync();
            return Ok(new { updated = unread.Count });
        }
    }
}
