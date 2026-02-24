using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Models;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using Pevewap.Web.Transaction;
using System;
using System.Configuration;
using System.Web.Mvc;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// 事業計画検索画面用コントローラー
    /// </summary>
    public class L0901Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Load(L0901Model model, L0901Model.L0901Query param)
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
                        model.Query = param;
                        //完了フラグの初期値を設定する。
                        model.Query.COMP_FLAG = SystemConst.COMP_FLG.O;
                    }
                }
                else
                {
                    // 別画面へ遷移して戻ってきた場合
                    // クエリを戻す
                    model.Query = (L0901Model.L0901Query)query;
                    //前回の検索結果を復元する。
                    if (Session[SystemConst.SESSION_KEY.L0901_RESULT] != null)
                        model.Result = (L0901Model.L0901Result)Session[SystemConst.SESSION_KEY.L0901_RESULT];
                    switch (model.Query.REDIRECT_SCREEN_ID)
                    {
                        case SystemConst.SCREEN_ID.L0902:
                            //予算単位検索
                            model.Query.BUDGET_UM = param.BUDGET_UM ?? model.Query.BUDGET_UM;
                            break;
                        case SystemConst.SCREEN_ID.L0903:
                            // プロジェクト検索
                            model.Query.PROJECT_CODE = param.PROJECT_CODE ?? model.Query.PROJECT_CODE;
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
        public ActionResult Clear(L0901Model model)
        {
            LogUtil.MethodStart();
            try
            {
                model.Query = new L0901Model.L0901Query();
                //完了フラグの初期値を設定する。
                model.Query.COMP_FLAG = SystemConst.COMP_FLG.O;
                model.Result = new L0901Model.L0901Result();
                Session.Remove(SystemConst.SESSION_KEY.L0901_RESULT);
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
        public ActionResult Redirect(L0901Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //現在のモデルを保持する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                RedirectToRouteResult redirect = null;
                switch (model.Query.REDIRECT_SCREEN_ID)
                {
                    case SystemConst.SCREEN_ID.L0902:
                        //予算単位検索
                        L0902Model.L0902Query l0902Q = new L0902Model.L0902Query();
                        l0902Q.BUDGET_UM = model.Query.BUDGET_UM;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0902Q);
                        break;
                    case SystemConst.SCREEN_ID.L0903:
                        // プロジェクト検索
                        L0903Model.L0903Query l0903Q = new L0903Model.L0903Query();
                        l0903Q.PROJECT_CODE = model.Query.PROJECT_CODE;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0903Q);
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
        public ActionResult Commit(L0901Model model)
        {
            string sParm = String.Format("?{0}={1}", "BUSINESS_PLAN_NO", model.Query.VALUE);
            return Back(model, sParm);
        }

        /// <summary>
        /// 検索
        /// </summary>
        /// <param name="model"></param>
        /// <param name="isValidation"></param>
        /// <returns></returns>
        public ActionResult Search(L0901Model model, bool isValidation = true)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0901Transaction st = new L0901Transaction(this.Dao);
                if (!isValidation || this.SearchValidation(model, st)) st.Search(model);
                //バックアップ
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                Session[SystemConst.SESSION_KEY.L0901_RESULT] = model.Result;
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
        public bool SearchValidation(L0901Model model, L0901Transaction tran)
        {
            LogUtil.MethodStart();
            try
            {
                //入力チェック
                if (errorModels.MsgInfo.Count > 0)
                {
                    errorModels.MsgKbn = MsgType.E.ToString();
                    SaveError();
                    model.Result = new L0901Model.L0901Result();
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
        public ActionResult SearchCheck(L0901Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0901Transaction st = new L0901Transaction(this.Dao);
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
                L0901Model model = new L0901Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null) model = result.Model as L0901Model;
                }
                // トランザクション
                L0901Transaction st = new L0901Transaction(this.Dao);
                //予算種別
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.BUDGET_TYPE));
                //事業計画種別マスタ
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.BUSINESS_PLAN_TYPE));
                //ステータスマスタ
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.STATUS));
                //完了フラグ
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.COMP_FLAG));
                //期間延長有無
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.EXTEND_FLAG));
                //臨時作成フラグ
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.EXTRA_FLAG));
                //投資目的大分類
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.INVEST_PURPOSE_L));
                //投資目的小分類
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.INVEST_PURPOSE_S));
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
        public ActionResult Download(L0901Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // TotalCount/CurrentPage/PerPageをバックアップ
                int totalCount = model.Query.TotalCount;
                int currentPage = model.Query.CurrentPage;
                int perPage = model.Query.PerPage;
                // トランザクション
                L0901Transaction st = new L0901Transaction(this.Dao);
                st.LoadColumnVisible(model.Result, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0901);
                //全件取得（ページングしない）
                st.Search(model, true);
                if (model.Query.TotalCount == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    SetError("TopMenuButton_Download", SystemConst.MESSAGE_ID.W0003);
                    errorModels.MsgKbn = MsgType.W.ToString();
                    SaveError();
                    if (Session[SystemConst.SESSION_KEY.L0901_RESULT] == null)
                        //検索結果を初期化する。
                        model.Result = new L0901Model.L0901Result();
                    else
                    {
                        //前回の検索結果がセッションに存在する場合は復元する。
                        model.Result = (L0901Model.L0901Result)Session[SystemConst.SESSION_KEY.L0901_RESULT];
                        // TotalCount/CurrentPage/PerPageを戻す。
                        model.Query.TotalCount = totalCount;
                        model.Query.CurrentPage = currentPage;
                        model.Query.PerPage = perPage;
                    }
                    return View("Index", model);
                }
                var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0901).Title;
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
        /// 予算単位名を取得する。
        /// </summary>
        /// <param name="budget"></param>
        /// <returns></returns>
        public ActionResult GetBudgetName(string budget)
        {
            if (!Request.IsAjaxRequest()) return new EmptyResult();
            // セッション．バッチ情報を取得
            BatchModel batModel = new BatchModel();
            if (Session[SystemConst.SESSION_KEY.BATCH_INFO] != null)
                batModel = (BatchModel)Session[SystemConst.SESSION_KEY.BATCH_INFO];
            L0901Transaction st = new L0901Transaction(this.Dao);
            var bName = st.GetBudgetName(batModel.CurrentYear, budget);
            return Json(new { name = bName });
        }

        /// <summary>
        /// プロジェクト名称取得
        /// </summary>
        /// <param name="planNo">プロジェクトコード</param>
        /// <returns></returns>
        public ActionResult GetProjectName(string pjCd)
        {
            if (!Request.IsAjaxRequest()) return new EmptyResult();
            L0901Transaction st = new L0901Transaction(this.Dao);
            var pName = st.GetProjectName(pjCd);
            return Json(new { name = pName });
        }

        #endregion

    }
}