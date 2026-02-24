using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Models;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using Pevewap.Web.Transaction;
using System;
using System.Configuration;
using System.Text;
using System.Web.Mvc;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// ユーザ検索画面用コントローラー
    /// </summary>
    public class L0906Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Load(L0906Model model, L0906Model.L0906Query param)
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
                    if (param != null)
                    {
                        model.Query.DEP_CODE = param.DEP_CODE ?? model.Query.DEP_CODE;
                        model.Query.MBR_CODE = param.MBR_CODE ?? model.Query.MBR_CODE;
                    }
                }
                else
                {
                    // 別画面へ遷移して戻ってきた場合
                    // クエリを戻す
                    model.Query = (L0906Model.L0906Query)query;
                    //前回の検索結果を復元する。
                    if (Session[SystemConst.SESSION_KEY.L0906_RESULT] != null)
                        model.Result = (L0906Model.L0906Result)Session[SystemConst.SESSION_KEY.L0906_RESULT];
                    switch (model.Query.REDIRECT_SCREEN_ID)
                    {
                        case SystemConst.SCREEN_ID.L0907:
                            // 部門検索
                            model.Query.DEP_CODE = param.DEP_CODE ?? model.Query.DEP_CODE;
                            break;
                    }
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
        public ActionResult Clear(L0906Model model)
        {
            LogUtil.MethodStart();
            try
            {
                model.Query = new L0906Model.L0906Query();
                model.Result = new L0906Model.L0906Result();
                Session.Remove(SystemConst.SESSION_KEY.L0906_RESULT);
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
        /// 画面遷移します
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Redirect(L0906Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //現在のモデルを保持する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                RedirectToRouteResult redirect = null;
                switch (model.Query.REDIRECT_SCREEN_ID)
                {
                    case SystemConst.SCREEN_ID.L0907:
                        //部門検索
                        L0907Model.L0907Query l0907Q = new L0907Model.L0907Query();
                        l0907Q.DEP_CODE = model.Query.DEP_CODE;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0907Q);
                        break;
                }
                return redirect;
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
        /// 選択ＯＫ
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Commit(L0906Model model)
        {
            StringBuilder sb = new StringBuilder();
            sb.Append(String.Format("?{0}={1}", SystemConst.QUERYSTRING_KEY.MBR_UID, model.Query.O_MBR_UID));
            sb.Append(String.Format("&{0}={1}", SystemConst.QUERYSTRING_KEY.MBR_CODE, model.Query.O_MBR_CODE));
            sb.Append(String.Format("&{0}={1}", SystemConst.QUERYSTRING_KEY.MBR_NAME, model.Query.O_MBR_NAME));
            sb.Append(String.Format("&{0}={1}", SystemConst.QUERYSTRING_KEY.DEP_CODE, model.Query.O_DEP_CODE));
            sb.Append(String.Format("&{0}={1}", SystemConst.QUERYSTRING_KEY.DEP_NAME, model.Query.O_DEP_NAME));
            return Back(model, sb.ToString());
        }

        /// <summary>
        /// 検索
        /// </summary>
        /// <param name="model"></param>
        /// <param name="isValidation"></param>
        /// <returns></returns>
        public ActionResult Search(L0906Model model, bool isValidation = true)
        {
            try
            {
                L0906Transaction st = new L0906Transaction(this.Dao);
                if (!isValidation || this.SearchValidation(model, st)) st.Search(model);
                //バックアップ
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                Session[SystemConst.SESSION_KEY.L0906_RESULT] = model.Result;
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
        public bool SearchValidation(L0906Model model, L0906Transaction tran)
        {
            LogUtil.MethodStart();
            try
            {
                //入力チェック
                if (errorModels.MsgInfo.Count > 0)
                {
                    errorModels.MsgKbn = MsgType.E.ToString();
                    SaveError();
                    model.Result = new L0906Model.L0906Result();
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
        public ActionResult SearchCheck(L0906Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0906Transaction st = new L0906Transaction(this.Dao);
                this.errorModels = new ErrorModels();
                if (this.SearchValidation(model, st)) st.Search(model);
                int maxCnt = Int32.Parse(ConfigurationManager.AppSettings[SystemConst.WEBCONFIG_KEY.SEARCH_LIMIT_COUNT]);
                if (model.Query.TotalCount > maxCnt)
                    return Json(new { result = "over", count = model.Query.TotalCount });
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
                L0906Model model = new L0906Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null) model = result.Model as L0906Model;
                }
                var topMenu = ViewData.GetTopMenu();
                if (topMenu != null) topMenu.AddBumonButton("Commit", SystemConst.HEADER_BUTTON.OK);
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
        public ActionResult Download(L0906Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // TotalCount/CurrentPage/PerPageをバックアップ
                int totalCount = model.Query.TotalCount;
                int currentPage = model.Query.CurrentPage;
                int perPage = model.Query.PerPage;
                // トランザクション
                L0906Transaction st = new L0906Transaction(this.Dao);
                st.LoadColumnVisible(model.Result, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0906);
                //全件取得（ページングしない）
                st.Search(model, true);
                if (model.Query.TotalCount == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    SetError("TopMenuButton_Download", SystemConst.MESSAGE_ID.W0003);
                    errorModels.MsgKbn = MsgType.W.ToString();
                    SaveError();
                    if (Session[SystemConst.SESSION_KEY.L0906_RESULT] == null)
                        //検索結果を初期化する。
                        model.Result = new L0906Model.L0906Result();
                    else
                    {
                        //前回の検索結果がセッションに存在する場合は復元する。
                        model.Result = (L0906Model.L0906Result)Session[SystemConst.SESSION_KEY.L0906_RESULT];
                        // TotalCount/CurrentPage/PerPageを戻す。
                        model.Query.TotalCount = totalCount;
                        model.Query.CurrentPage = currentPage;
                        model.Query.PerPage = perPage;
                    }
                    return View("Index", model);
                }
                var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0906).Title;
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

        /// <summary>
        /// 部門名称取得
        /// </summary>
        /// <param name="planNo">部門コード</param>
        /// <returns></returns>
        public ActionResult GetDepartmentName(string depCd)
        {
            if (!Request.IsAjaxRequest()) return new EmptyResult();
            L0901Transaction st = new L0901Transaction(this.Dao);
            var pName = st.GetDepName(depCd);
            return Json(new { name = pName });
        }

        #endregion

    }
}