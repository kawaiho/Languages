using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;

namespace QuickMasterRazor.Pages.Other
{
    public class RouteArgsModel : PageModel
    {
        public string Keywords { get; set; }
        public void OnGet(string keywords)
        {
            Keywords = keywords;
        }
    }
}
