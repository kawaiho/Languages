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
    /// 稟議決裁一覧画面
    /// </summary>
    public class L0204Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Load(L0204Model model, L0204Model.L0204Query param)
        {
            LogUtil.MethodStart();
            try
            {
                var query = Session.GetHistory().Recovery(model.ScreenId);
                // 最初のロード時はnull
                if (query == null)
                {
                    // モデルの初期化
                    Clear(model);
                    // 引数ありで遷移してきた場合
                    if (param != null && !string.IsNullOrWhiteSpace(param.APPROVAL_NO))
                    {
                        model.Query.APPROVAL_NO = param.APPROVAL_NO;
                        Search(model, false);
                    }
                }
                else
                {
                    // 別画面へ遷移して戻ってきた場合
                    // クエリを戻す
                    model.Query = (L0204Model.L0204Query)query;
                    //前回の検索結果を復元する。
                    if (Session[SystemConst.SESSION_KEY.L0204_RESULT] != null)
                        model.Result = (L0204Model.L0204Result)Session[SystemConst.SESSION_KEY.L0204_RESULT];
                    switch (model.Query.REDIRECT_SCREEN_ID)
                    {
                        case SystemConst.SCREEN_ID.L0901:
                            // 事業計画検索
                            model.Query.BUSINESS_PLAN_NO = param.BUSINESS_PLAN_NO ?? model.Query.BUSINESS_PLAN_NO;
                            break;
                        case SystemConst.SCREEN_ID.L0902:
                            // 予算単位検索
                            if (model.Query.REDIRECT_SRC == "DRAFT_BUDGET")
                                model.Query.DRAFT_BUDGET = Request.Params["BUDGET_UM"] ?? model.Query.DRAFT_BUDGET;
                            else if (model.Query.REDIRECT_SRC == "CONTRACT_BUDGET")
                                model.Query.CONTRACT_BUDGET = Request.Params["BUDGET_UM"] ?? model.Query.CONTRACT_BUDGET;
                            break;
                        case SystemConst.SCREEN_ID.L0904:
                            // 稟議決裁検索
                            model.Query.APPROVAL_NO = param.APPROVAL_NO ?? model.Query.APPROVAL_NO;
                            model.Query.APPROVAL_BNO = param.APPROVAL_BNO ?? model.Query.APPROVAL_BNO;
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
        public ActionResult Clear(L0204Model model)
        {
            LogUtil.MethodStart();
            try
            {
                L0204Transaction st = new L0204Transaction(this.Dao);
                model.Query = new L0204Model.L0204Query();
                //条件部の初期値設定
                //完了フラグの初期値を設定する。
                model.Query.COMP_FLAG = SystemConst.COMP_FLG.O;
                model.Query.CHECKED_FLAG_NO_ORDERED = true;
                model.Query.CHECKED_FLAG_ORDERED = true;
                model.Query.CHECKED_FLAG_NO_CHECKED = true;
                model.Query.CHECKED_FLAG_CHECKED = true;
                //タイムスタンプの初期値を設定する。
                model.Query.TimeStamp = st.GetSysdate();
                model.Result = new L0204Model.L0204Result();
                Session.Remove(SystemConst.SESSION_KEY.L0204_RESULT);
                //バックアップ
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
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
        /// 検索
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Search(L0204Model model, bool isValidation = true)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0204Transaction st = new L0204Transaction(this.Dao);
                SetQueryModelFromSession(model);
                if (!isValidation || this.SearchValidation(model, st)) st.Search(model);
                //バックアップ
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                Session[SystemConst.SESSION_KEY.L0204_RESULT] = model.Result;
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
        public bool SearchValidation(L0204Model model, L0204Transaction tran)
        {
            LogUtil.MethodStart();
            try
            {
                //入力チェック
                DateTime workDtm;
                //開始日チェック
                if (!string.IsNullOrEmpty(model.Query.PERIOD_BEG) && !DateTime.TryParseExact(model.Query.PERIOD_BEG, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workDtm))
                    SetError("Query.PERIOD_BEG", SystemConst.MESSAGE_ID.W1129, "対象期間 開始");
                //終了日チェック
                if (!string.IsNullOrEmpty(model.Query.PERIOD_END) && !DateTime.TryParseExact(model.Query.PERIOD_END, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workDtm))
                    SetError("Query.PERIOD_END", SystemConst.MESSAGE_ID.W1129, "対象期間 終了");
                //日付対象関係チェック
                if (!string.IsNullOrEmpty(model.Query.PERIOD_BEG) && !DateTime.TryParseExact(model.Query.PERIOD_BEG, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workDtm)
                        && !string.IsNullOrEmpty(model.Query.PERIOD_END) && !DateTime.TryParseExact(model.Query.PERIOD_END, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workDtm)
                        && model.Query.PERIOD_END.CompareTo(model.Query.PERIOD_BEG) < 0)
                    SetError("Query.PERIOD_END", SystemConst.MESSAGE_ID.W9060);
                if (errorModels.MsgInfo.Count > 0)
                {
                    errorModels.MsgKbn = MsgType.E.ToString();
                    SaveError();
                    model.Result = new L0204Model.L0204Result();
                    return false;
                }
                return true;
            }
            catch (Exception)
            {
                return false;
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
        public ActionResult SearchCheck(L0204Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0204Transaction st = new L0204Transaction(this.Dao);
                SetQueryModelFromSession(model);
                this.errorModels = new ErrorModels();
                if (this.SearchValidation(model, st)) st.Search(model);
                int maxCnt = Int32.Parse(ConfigurationManager.AppSettings[SystemConst.WEBCONFIG_KEY.SEARCH_LIMIT_COUNT]);
                if (model.Query.TotalCount > maxCnt)
                    return Json(new { result = "over", count = model.Query.TotalCount });
                else
                    return Json(new { result = "success", count = model.Query.TotalCount });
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
        /// 予算単位に該当する事業計画番号一覧を返す。
        /// 予算単位未入力時は空を返す。
        /// </summary>
        /// <param name="budget">予算単位</param>
        /// <returns>事業計画番号一覧</returns>
        public ActionResult GetBusinessPlanNoList(string budget)
        {
            if (!Request.IsAjaxRequest()) return new EmptyResult();
            // セッション．バッチ情報を取得
            BatchModel batModel = new BatchModel();
            if (Session[SystemConst.SESSION_KEY.BATCH_INFO] != null)
                batModel = (BatchModel)Session[SystemConst.SESSION_KEY.BATCH_INFO];
            // セッション．参照権限を取得
            bool refAuth = false;
            if (Session[SystemConst.SESSION_KEY.REF_AUTH] != null)
                refAuth = (bool)Session[SystemConst.SESSION_KEY.REF_AUTH];
            // セッション．参照可能予算単位を取得
            string[] refBudgetList = null;
            if (!refAuth && Session[SystemConst.SESSION_KEY.REF_BUDGET] != null)
                refBudgetList = Session.GetRefBudget();
            L0204Transaction st = new L0204Transaction(this.Dao);
            string budgetName = st.GetBudgetName(batModel.CurrentYear, budget);
            CodeMasterModel model = st.GetBusinessPlanNo(budget, refBudgetList);
            return Json(new { list = model.ToNameBoxList(), name = budgetName });
        }

        /// <summary>
        /// 計画名称取得
        /// </summary>
        /// <param name="businessPlanNo">事業計画番号</param>
        /// <returns></returns>
        public ActionResult GetPlanName(string businessPlanNo)
        {
            if (!Request.IsAjaxRequest()) return new EmptyResult();
            L0204Transaction st = new L0204Transaction(this.Dao);
            CodeMasterModel model = st.GetPlanName(businessPlanNo);
            return Json(model.ToNameList());
        }

        /// <summary>
        /// 案件名称取得
        /// </summary>
        /// <param name="approvalNo">稟議決裁番号</param>
        /// <param name="approvalBNo">稟議枝番</param>
        /// <returns></returns>
        public ActionResult GetSubjectName(string approvalNo, string approvalBNo)
        {
            if (!Request.IsAjaxRequest()) return new EmptyResult();
            L0204Transaction st = new L0204Transaction(this.Dao);
            string subjectName = st.GetSubjectName(approvalNo, approvalBNo);
            return Json(new { name = subjectName });
        }

        /// <summary>
        /// 出力
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Download(L0204Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // TotalCount/CurrentPage/PerPageをバックアップ
                int totalCount = model.Query.TotalCount;
                int currentPage = model.Query.CurrentPage;
                int perPage = model.Query.PerPage;
                // トランザクション
                L0204Transaction st = new L0204Transaction(this.Dao);
                //セッション情報をモデルに設定
                SetQueryModelFromSession(model);
                st.LoadColumnVisible(model.Result, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0204);
                //全件取得（ページングしない）
                st.Search(model, true);
                if (model.Query.TotalCount == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    SetError("TopMenuButton_Download", SystemConst.MESSAGE_ID.W0003);
                    errorModels.MsgKbn = MsgType.W.ToString();
                    SaveError();
                    if (Session[SystemConst.SESSION_KEY.L0204_RESULT] == null)
                        //検索結果を初期化する。
                        model.Result = new L0204Model.L0204Result();
                    else
                    {
                        //前回の検索結果がセッションに存在する場合は復元する。
                        model.Result = (L0204Model.L0204Result)Session[SystemConst.SESSION_KEY.L0204_RESULT];
                        // TotalCount/CurrentPage/PerPageを戻す。
                        model.Query.TotalCount = totalCount;
                        model.Query.CurrentPage = currentPage;
                        model.Query.PerPage = perPage;
                    }
                    return View("Index", model);
                }
                var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0204).Title;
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
                L0204Model model = new L0204Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null) model = result.Model as L0204Model;
                }
                //全て選択を表示する。
                model.Query.VisibleSelectAll = false;
                //セッション情報を取得
                bool adminAuth = Session.GetAdminAuth();
                bool refAuth = Session.GetRefAuth();
                string[] budgetList = Session.GetRefBudget();
                // トランザクション
                L0204Transaction st = new L0204Transaction(this.Dao);
                //事業計画番号
                ViewData.AddCodeMaster(st.GetBusinessPlanNo(model.Query.DRAFT_BUDGET, budgetList));
                //稟議種別
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.APPROVAL_TYPE));
                //費目
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.APPROVAL_ITEM));
                //期間延長有無
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.EXTEND_FLAG));
                //完了フラグ
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.COMP_FLAG));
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
        /// 画面遷移します
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Redirect(L0204Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //現在のモデルを保持する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                RedirectToRouteResult redirect = null;
                switch (model.Query.REDIRECT_SCREEN_ID)
                {
                    case SystemConst.SCREEN_ID.L0301:
                        // オーダ状況一覧
                        L0301Model.L0301Query l0301Q = new L0301Model.L0301Query();
                        if (model.Query.LINK_VALUE.Length == 10)
                        {
                            l0301Q.APPROVAL_NO = model.Query.LINK_VALUE.Substring(0, 7);
                            l0301Q.APPROVAL_BNO = model.Query.LINK_VALUE.Substring(7);
                        }
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0301Q);
                        break;
                    case SystemConst.SCREEN_ID.L0901:
                        // 事業計画検索
                        L0901Model.L0901Query l0901Q = new L0901Model.L0901Query();
                        l0901Q.BUSINESS_PLAN_NO = model.Query.BUSINESS_PLAN_NO;
                        l0901Q.BUDGET_UM = model.Query.DRAFT_BUDGET;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0901Q);
                        break;
                    case SystemConst.SCREEN_ID.L0902:
                        //予算単位検索
                        L0902Model.L0902Query l0902Q = new L0902Model.L0902Query();
                        if (model.Query.REDIRECT_SRC == "DRAFT_BUDGET")
                            l0902Q.BUDGET_UM = model.Query.DRAFT_BUDGET;
                        else if (model.Query.REDIRECT_SRC == "CONTRACT_BUDGET")
                        {
                            l0902Q.BUDGET_UM = model.Query.CONTRACT_BUDGET;
                            l0902Q.SELECT_KB = SystemConst.BUDGET_SELECT_KB.MAST_CONTRACT;
                        }
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0902Q);
                        break;
                    case SystemConst.SCREEN_ID.L0904:
                        // 稟議決裁検索
                        L0904Model.L0904Query l0904Q = new L0904Model.L0904Query();
                        l0904Q.APPROVAL_NO = model.Query.APPROVAL_NO;
                        l0904Q.APPROVAL_BNO = model.Query.APPROVAL_BNO;
                        l0904Q.DRAFT_BUDGET = model.Query.DRAFT_BUDGET;
                        l0904Q.CONTRACT_BUDGET = model.Query.CONTRACT_BUDGET;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0904Q);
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
        /// セッションから必要な項目を条件部に設定する。
        /// </summary>
        /// <param name="model"></param>
        private void SetQueryModelFromSession(L0204Model model)
        {
            //セッション情報をモデルに設定
            if (Session[SystemConst.SESSION_KEY.REF_AUTH] != null)
                model.Query.RefAuth = (bool)Session[SystemConst.SESSION_KEY.REF_AUTH];
            if (Session[SystemConst.SESSION_KEY.REF_BUDGET] != null)
            {
                model.Query.RefBudget = Session.GetRefBudget();
                model.Query.RefIssueBudget = Session.GetIssueBudget();
            }
        }

        #endregion

    }
}