using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using QuickMasterRazor.Filters;

namespace QuickMasterRazor.Pages.Basic
{
    [MyLog("QuickLearn")]
    public class FirstModel : PageModel
    {
        public string Message { get; set; } = "";
        public void OnGet()
        {
            Message = "こんにちは、世界！";
        }

        //public IActionResult OnGet()
		//{
		//	//Message = "こんにちは、世界！";
		//	Message = "<h1>こんにちは、世界！</h1>";
		//	return Page();
		//}

	}
}
