using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;

namespace QuickMasterRazor.Pages.Other
{
    public class KenshouModel : PageModel
    {
        
        public string Id { get; set; }
        public void OnGet(string id)
        {
            Id = id;
        }
        

        /*
        public int Id { get; set; }
        public void OnGet(int id)
        {
            Id = id;
        }
        */
    }
}
