using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using System;
using System.Web.Mvc;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// エラー画面
    /// </summary>
    public class ErrorController : BaseController
    {

        #region メソッド

        /// <summary>
        /// システムエラー
        /// </summary>
        /// <returns>ActionResult</returns>
        public ActionResult SystemError(ErrorModel model)
        {
            BaseTransaction st = new BaseTransaction(this.Dao);
            MessageModel msgmdl = st.GetMessage(SystemConst.MESSAGE_ID.E9024);
            model.ErrorMessage = msgmdl.TEXT;
            return View("Index", model);
        }


        public ActionResult UnknownUser(ErrorModel model)
        {
            // TODO メッセージマスタから取得
            model.ErrorMessage = "ユーザIDが不明か未設定です。";
            return View("Index", model);
        }

        public ActionResult AlreadyRuning(ErrorModel model)
        {
            model.ErrorMessage = "２重起動できません。";
            return View("Index", model);
        }

        /// <summary>
        /// セッションタイムアウト
        /// </summary>
        /// <returns>ActionResult</returns>
        public ActionResult Timeout(ErrorModel model)
        {
            LogUtil.MethodStart();
            try
            {
                var dao = new DataAccesObject();
                BaseTransaction commonTrans = new BaseTransaction(dao);
                ViewData["header_color"] = commonTrans.GetDbColorName();
            }
            catch (Exception)
            {
                //なにもしない
            }
            // TODO メッセージマスタから取得
            model.ErrorMessage = "不正なアクセス、またはセッションが切断されました。";
            return View("Index", model);
        }

        /// <summary> 
        /// ログアウト 
        /// </summary> 
        /// <returns></returns> 
        public ActionResult Logout()
        {
            // ログイン画面を表示 
            return RedirectToAction(string.Empty, SystemConst.SCREEN_ID.L0000);
        }

        #endregion

    }
}