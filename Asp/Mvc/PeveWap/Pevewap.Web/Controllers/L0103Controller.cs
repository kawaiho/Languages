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
    /// 事業計画集計一覧画面
    /// </summary>
    public class L0103Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model"></param>
        /// <remarks>パラメータは予算単位（BUDGET_UM）、プロジェクトコード(PROJECT_CODE)を受け付けます。</remarks>
        /// <returns>ActionResult</returns>
        public ActionResult Load(L0103Model model, [Bind(Include = "BUDGET_UM, PROJECT_CODE")] L0103Model.L0103Query param)
        {
            LogUtil.MethodStart();
            try
            {
                //前回の検索条件に戻す。
                var query = Session.GetHistory().Recovery(model.ScreenId);
                if (query != null)
                {
                    model.Query = (L0103Model.L0103Query)query;
                    if (string.IsNullOrEmpty(Request.QueryString.ToString()))
                    {
                        //検索画面からの結果なしの場合
                        if (model.Query.TimeStamp.HasValue)
                        {
                            if (Session[SystemConst.SESSION_KEY.L0103_RESULT] != null)
                                //前回の検索結果を復元する。
                                model.Result = (L0103Model.L0103Result)Session[SystemConst.SESSION_KEY.L0103_RESULT];
                            else if (model.Query.TotalCount > 0)
                                return this.Search(model, false);
                            return View("Index", model);
                        }
                        else
                            //初期表示の場合はクリア処理を呼び出す。
                            return Clear(model);
                    }
                    else
                    {
                        // この画面から他の画面に遷移して「キャンセル」して戻った場合
                        if (Session[SystemConst.SESSION_KEY.L0103_RESULT] != null)
                            //前回の検索結果を復元する。
                            model.Result = (L0103Model.L0103Result)Session[SystemConst.SESSION_KEY.L0103_RESULT];
                        if (!string.IsNullOrWhiteSpace(param.BUDGET_UM)) { model.Query.BUDGET_UM = param.BUDGET_UM; }
                        if (!string.IsNullOrWhiteSpace(param.PROJECT_CODE)) { model.Query.PROJECT_CODE = param.PROJECT_CODE; }
                        return View("Index", model);
                    }
                }
                else
                    return Clear(model, param);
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
        public ActionResult Clear(L0103Model model, L0103Model.L0103Query param = null)
        {
            LogUtil.MethodStart();
            try
            {
                L0103Transaction st = new L0103Transaction(this.Dao);
                model.Query = new L0103Model.L0103Query();
                //完了フラグの初期値を設定する。
                model.Query.COMP_FLAG = SystemConst.COMP_FLG.O;
                //タイムスタンプの初期値を設定する。
                model.Query.TimeStamp = st.GetSysdate();
                //表示金額の初期値を設定する。
                model.Query.DISPLAY_AMT = SystemConst.DISPLAY_AMT.PLAN_AMT;
                //クエリパラメータありの場合、対象項目に値を設定する。
                if (param != null && !string.IsNullOrWhiteSpace(param.BUDGET_UM))
                {
                    model.Query.TARGET = SystemConst.QUERYSTRING_KEY.BUDGET_UM;
                    model.Query.BUDGET_UM = param.BUDGET_UM;
                }
                if (param != null && !string.IsNullOrWhiteSpace(param.PROJECT_CODE))
                {
                    model.Query.TARGET = SystemConst.QUERYSTRING_KEY.PROJECT_CODE;
                    model.Query.PROJECT_CODE = param.PROJECT_CODE;
                }
                model.Result = new L0103Model.L0103Result();
                //検索条件を履歴に退避する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                //検索結果をセッションに保持する。
                Session[SystemConst.SESSION_KEY.L0103_RESULT] = model.Result;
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
        /// 画面遷移
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Redirect(L0103Model model)
        {
            LogUtil.MethodStart();
            try
            {
                RedirectToRouteResult redirect = null;
                switch (model.Query.REDIRECT_SCREEN_ID)
                {
                    case SystemConst.SCREEN_ID.L0902:
                        //予算単位検索
                        model.Query.TARGET = SystemConst.QUERYSTRING_KEY.BUDGET_UM;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, new L0902Model.L0902Query { BUDGET_UM = model.Query.BUDGET_UM });
                        break;
                    case SystemConst.SCREEN_ID.L0903:
                        //プロジェクトコード検索
                        model.Query.TARGET = SystemConst.QUERYSTRING_KEY.PROJECT_CODE;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, new L0903Model.L0903Query { PROJECT_CODE = model.Query.PROJECT_CODE });
                        break;
                }
                //現在のモデルを保持する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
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
        /// 検索
        /// </summary>
        /// <param name="model"></param>
        /// <param name="isValidation"></param>
        /// <returns></returns>
        public ActionResult Search(L0103Model model, bool isValidation = true)
        {
            LogUtil.MethodStart();
            try
            {
                // 必要なセッション情報をモデルにセット
                this.SetQuerySessionInfo(model);
                L0103Transaction st = new L0103Transaction(this.Dao);
                if (!isValidation || this.SearchValidation(model, st))
                    st.Search(model);
                // バックアップ
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                Session[SystemConst.SESSION_KEY.L0103_RESULT] = model.Result;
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
        /// <param name="model">モデル</param>
        /// <param name="tran">トランザクションクラス</param>
        /// <returns>true:OK false:NG</returns>
        public bool SearchValidation(L0103Model model, L0103Transaction tran)
        {
            LogUtil.MethodStart();
            try
            {
                // 入力チェック
                // この画面では特にチェックを行わない。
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
        public ActionResult SearchCheck(L0103Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0103Transaction st = new L0103Transaction(this.Dao);
                // 必要なセッション情報をモデルにセット
                this.SetQuerySessionInfo(model);
                st.Search(model);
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
        /// 経理全件承認
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult KApproveAll(L0103Model model)
        {
            LogUtil.MethodStart();
            try
            {
                UpdateStatusImpl(model, SystemConst.STATUS.DEP_APPROVED, SystemConst.STATUS.ACC_APPROVED, true);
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
        /// 経理承認
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult KApprove(L0103Model model)
        {
            LogUtil.MethodStart();
            try
            {
                UpdateStatusImpl(model, SystemConst.STATUS.DEP_APPROVED, SystemConst.STATUS.ACC_APPROVED, false);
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
        /// 経理解除
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult KKaijo(L0103Model model)
        {
            LogUtil.MethodStart();
            try
            {
                UpdateStatusImpl(model, SystemConst.STATUS.ACC_APPROVED, SystemConst.STATUS.MODYFING, false);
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
        /// ステータス更新
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="curStatus">現在ステータス</param>
        /// <param name="newStatus">新ステータス</param>
        /// <param name="isAll">全件承認</param>
        private void UpdateStatusImpl(L0103Model model, string currStatus, string newStatus, bool isAll)
        {
            // トランザクション
            L0103Transaction st = new L0103Transaction(this.Dao);
            //前回の検索条件に戻す。
            var query = Session.GetHistory().Recovery(model.ScreenId);
            model.Query = (L0103Model.L0103Query)query;
            int done = st.UpdateStatus(model, Session.GetUser().UserUid, currStatus, newStatus, isAll);
            MessageModel msg = null;
            if (done > 0)
                //正常終了
                msg = st.GetMessage(SystemConst.MESSAGE_ID.I0002);
            else if (done == 0)
                //対象データなし
                msg = st.GetMessage(SystemConst.MESSAGE_ID.W0003);
            else
                //排他エラー
                msg = st.GetMessage(SystemConst.MESSAGE_ID.W0130);
            ViewData.SetOnLoadMessage(msg);
            //バックアップしないで検索
            st.Search(model);
        }

        /// <summary>
        /// 予算単位名を取得する。
        /// </summary>
        /// <param name="budget"></param>
        /// <returns></returns>
        public ActionResult GetBudgetName(string budget)
        {
            if (!Request.IsAjaxRequest())
                return new EmptyResult();
            // セッション．バッチ情報を取得
            BatchModel batModel = new BatchModel();
            if (Session[SystemConst.SESSION_KEY.BATCH_INFO] != null)
                batModel = (BatchModel)Session[SystemConst.SESSION_KEY.BATCH_INFO];
            L0103Transaction st = new L0103Transaction(this.Dao);
            var bName = st.GetBudgetName(batModel.CurrentYear, budget);
            return Json(new { name = bName });
        }

        /// <summary>
        /// 計画名称取得
        /// </summary>
        /// <param name="planNo">事業計画番号</param>
        /// <returns></returns>
        public ActionResult GetProjectName(string planNo)
        {
            if (!Request.IsAjaxRequest())
                return new EmptyResult();
            L0103Transaction st = new L0103Transaction(this.Dao);
            var pName = st.GetProjectName(planNo);
            return Json(new { name = pName });
        }

        /// <summary>
        /// 出力
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Download(L0103Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // TotalCount/CurrentPage/PerPageをバックアップ
                int totalCount = model.Query.TotalCount;
                int currentPage = model.Query.CurrentPage;
                int perPage = model.Query.PerPage;
                // トランザクション
                L0103Transaction st = new L0103Transaction(this.Dao);
                // 必要なセッション情報をモデルにセット
                this.SetQuerySessionInfo(model);
                st.LoadColumnVisible(model.Result, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0103);
                //全件取得（ページングしない）
                st.Search(model, true);
                if (model.Query.TotalCount == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    SetError("TopMenuButton_Download", SystemConst.MESSAGE_ID.W0003);
                    errorModels.MsgKbn = MsgType.W.ToString();
                    SaveError();
                    if (Session[SystemConst.SESSION_KEY.L0103_RESULT] == null)
                        //検索結果を初期化する。
                        model.Result = new L0103Model.L0103Result();
                    else
                    {
                        //前回の検索結果がセッションに存在する場合は復元する。
                        model.Result = (L0103Model.L0103Result)Session[SystemConst.SESSION_KEY.L0103_RESULT];
                        // TotalCount/CurrentPage/PerPageを戻す。
                        model.Query.TotalCount = totalCount;
                        model.Query.CurrentPage = currentPage;
                        model.Query.PerPage = perPage;
                    }
                    return View("Index", model);
                }
                var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0103).Title;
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
        /// ビュー処理前
        /// </summary>
        /// <param name="filterContext"></param>
        protected override void OnActionExecuted(ActionExecutedContext filterContext)
        {
            LogUtil.MethodStart();
            try
            {
                if (Request.IsAjaxRequest()) return;
                L0103Model model = new L0103Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null)
                        model = result.Model as L0103Model;
                }
                //全て選択を表示する。
                model.Query.VisibleSelectAll = true;
                //セッション情報を取得
                bool adminAuth = Session.GetAdminAuth();
                // トランザクション
                L0103Transaction st = new L0103Transaction(this.Dao);
                //4半期マスタ
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.QUARTER_STRING));
                //会社コードマスタ
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.CCN));
                //ステータスマスタ
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.STATUS));
                //完了フラグ
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.COMP_FLAG));
                //プロジェクトコード
                ViewData.AddCodeMaster(st.GetProjectName());
                //プロジェクト種別マスタ
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.BUSINESS_PLAN_TYPE));
                //表示金額
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.DISPLAY_AMT));
                var topMenu = ViewData.GetTopMenu();
                if (topMenu != null)
                {
                    topMenu.AddKeiriButton("KApproveAll", SystemConst.HEADER_BUTTON.KEIRI_ALL_APPROVE, !adminAuth);
                    topMenu.AddKeiriButton("KApprove", SystemConst.HEADER_BUTTON.KEIRI_APPROVE, !adminAuth);
                    topMenu.AddKeiriButton("KKaijo", SystemConst.HEADER_BUTTON.KEIRI_RELEASE, !adminAuth);
                }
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
        /// 検索条件に必要なセッション情報をセット
        /// </summary>
        private void SetQuerySessionInfo(L0103Model model)
        {
            //セッション情報をモデルに設定
            if (Session.GetBatch().CurrentYear != null)
                model.Query.CurrentYear = Session.GetBatch().CurrentYear;
            if (Session[SystemConst.SESSION_KEY.REF_AUTH] != null)
                model.Query.RefAuth = (bool)Session[SystemConst.SESSION_KEY.REF_AUTH];
            if (Session[SystemConst.SESSION_KEY.REF_BUDGET] != null)
                model.Query.RefBudget = (string[])Session[SystemConst.SESSION_KEY.REF_BUDGET];
        }

        #endregion

    }

}