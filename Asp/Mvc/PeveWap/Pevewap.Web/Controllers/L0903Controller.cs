using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using Pevewap.Web.Transaction;
using System;
using System.Configuration;
using System.Web.Mvc;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// プロジェクトコード検索画面用コントローラー
    /// </summary>
    public class L0903Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Load(L0903Model model, L0903Model.L0903Query param)
        {
            LogUtil.MethodStart();
            try
            {
                var query = Session.GetHistory().Recovery(model.ScreenId);
                // 最初のロード時はnull
                if (query == null)
                {
                    Clear(model);
                    // 引数ありで遷移してきた場合
                    if (param != null) model.Query = param;
                }
                else
                {
                    // 別画面へ遷移して戻ってきた場合
                    // クエリを戻す
                    model.Query = (L0903Model.L0903Query)query;
                    //前回の検索結果を復元する。
                    if (Session[SystemConst.SESSION_KEY.L0903_RESULT] != null)
                        model.Result = (L0903Model.L0903Result)Session[SystemConst.SESSION_KEY.L0903_RESULT];
                }
                return View("Index", model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// クリア
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Clear(L0903Model model)
        {
            LogUtil.MethodStart();
            try
            {
                model.Query = new L0903Model.L0903Query();
                model.Result = new L0903Model.L0903Result();
                Session.Remove(SystemConst.SESSION_KEY.L0903_RESULT);
                //検索条件を履歴に退避する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 選択ＯＫ
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Commit(L0903Model model)
        {
            string sParm = String.Format("?{0}={1}", "PROJECT_CODE", model.Query.VALUE);
            return Back(model, sParm);
        }

        /// <summary>
        /// 検索
        /// </summary>
        /// <param name="model"></param>
        /// <param name="isValidation"></param>
        /// <returns></returns>
        public ActionResult Search(L0903Model model, bool isValidation = true)
        {
            try
            {
                L0903Transaction st = new L0903Transaction(this.Dao);
                if (!isValidation || this.SearchValidation(model, st)) st.Search(model);
                //バックアップ
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                Session[SystemConst.SESSION_KEY.L0903_RESULT] = model.Result;
                return View("Index", model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 検索時の入力チェック
        /// </summary>
        /// <param name="model"></param>
        /// <param name="tran"></param>
        /// <returns></returns>
        public bool SearchValidation(L0903Model model, L0903Transaction tran)
        {
            LogUtil.MethodStart();
            try
            {
                //入力チェック
                if (errorModels.MsgInfo.Count > 0)
                {
                    errorModels.MsgKbn = MsgType.E.ToString();
                    SaveError();
                    model.Result = new L0903Model.L0903Result();
                    return false;
                }
                return true;
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 件数チェック
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult SearchCheck(L0903Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0903Transaction st = new L0903Transaction(this.Dao);
                st.Search(model);
                int maxCnt = Int32.Parse(ConfigurationManager.AppSettings[SystemConst.WEBCONFIG_KEY.SEARCH_LIMIT_COUNT]);
                if (model.Query.TotalCount > maxCnt)
                    return Json(new { result = "over", count = maxCnt });
                else
                    return Json(new { result = "success", count = model.Query.TotalCount });
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// ビュー処理前
        /// </summary>
        /// <param name="filterContext"></param>
        protected override void OnActionExecuted(ActionExecutedContext filterContext)
        {
            LogUtil.MethodStart();
            try
            {
                if (Request.IsAjaxRequest()) return;
                L0903Model model = new L0903Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null)
                        model = result.Model as L0903Model;
                }
                var topMenu = ViewData.GetTopMenu();
                if (topMenu != null)
                    topMenu.AddBumonButton("Commit", SystemConst.HEADER_BUTTON.OK);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
            }
            finally
            {
                base.OnActionExecuted(filterContext);
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 出力
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Download(L0903Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // TotalCount/CurrentPage/PerPageをバックアップ
                int totalCount = model.Query.TotalCount;
                int currentPage = model.Query.CurrentPage;
                int perPage = model.Query.PerPage;
                // トランザクション
                L0903Transaction st = new L0903Transaction(this.Dao);
                st.LoadColumnVisible(model.Result, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0903);
                //全件取得（ページングしない）
                st.Search(model, true);
                if (model.Query.TotalCount == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    SetError("TopMenuButton_Download", SystemConst.MESSAGE_ID.W0003);
                    errorModels.MsgKbn = MsgType.W.ToString();
                    SaveError();
                    if (Session[SystemConst.SESSION_KEY.L0903_RESULT] == null)
                        //検索結果を初期化する。
                        model.Result = new L0903Model.L0903Result();
                    else
                    {
                        //前回の検索結果がセッションに存在する場合は復元する。
                        model.Result = (L0903Model.L0903Result)Session[SystemConst.SESSION_KEY.L0903_RESULT];
                        // TotalCount/CurrentPage/PerPageを戻す。
                        model.Query.TotalCount = totalCount;
                        model.Query.CurrentPage = currentPage;
                        model.Query.PerPage = perPage;
                    }
                    return View("Index", model);
                }
                var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0903).Title;
                // ファイルを読み込むバイト型配列を作成する
                byte[] bs = ExcelUtil.CreateSimpleReport(model.Result, title);
                return File(bs, "application/excel", string.Format("project_{0}_{1}.xlsx", Session.GetUser().UserCode, DateTime.Now.ToString()));
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return new EmptyResult();
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        #endregion

    }
}