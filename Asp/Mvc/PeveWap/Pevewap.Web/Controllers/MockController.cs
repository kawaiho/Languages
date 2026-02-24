using Pevewap.Core.Controllers;
using Pevewap.Web.Models;
using System.Web.Mvc;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// ログイン画面
    /// </summary>
    public class MockController : BaseController
    { 

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Load(MockModel model)
        {
            return View("Index", model);
        }
     
        #endregion
    
    }
}