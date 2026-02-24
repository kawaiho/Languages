#region Imports

using System.Web.Mvc;

using Pevewap.Core.Const;
using Pevewap.Core.Util;

#endregion

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// 共有
    /// </summary>
    public class SharedController : Controller
    {

        #region メソッド

        /// <summary>
        /// インジケータ
        /// </summary>
        /// <returns>ActionResult</returns>
        public ActionResult Indicator()
        {
            LogUtil.MethodStart();     //メソッド開始

            ViewData[SystemConst.LANG] = SystemConst.LANG_JA;

            LogUtil.MethodExit();       //メソッド終了
            return View();
        }

        #endregion
    
    }
}