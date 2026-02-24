using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;

namespace QuickMasterRazor.Pages.Other
{
    public class RouteModel : PageModel
    {
        public int Year { get; set; }
        public int Month { get; set; }
        public int Day { get; set; }
        public void OnGet(int year, int month, int day)
        {
            Year = year;
            Month = month;
            Day = day;        
    
        }
    }
}
