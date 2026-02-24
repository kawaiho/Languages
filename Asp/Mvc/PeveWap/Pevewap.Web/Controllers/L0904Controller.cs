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
    /// 稟議決裁検索画面用コントローラー
    /// </summary>
    public class L0904Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Load(L0904Model model, L0904Model.L0904Query param)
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
                    model.Query = (L0904Model.L0904Query)query;
                    //前回の検索結果を復元する。
                    if (Session[SystemConst.SESSION_KEY.L0904_RESULT] != null)
                        model.Result = (L0904Model.L0904Result)Session[SystemConst.SESSION_KEY.L0904_RESULT];
                    switch (model.Query.REDIRECT_SCREEN_ID)
                    {
                        case SystemConst.SCREEN_ID.L0901:
                            // 事業計画検索
                            model.Query.BUSINESS_PLAN_NO = param.BUSINESS_PLAN_NO ?? model.Query.BUSINESS_PLAN_NO;
                            break;
                        case SystemConst.SCREEN_ID.L0902:
                            //予算単位検索
                            if (model.Query.REDIRECT_SRC == "DRAFT_BUDGET")
                                model.Query.DRAFT_BUDGET = param.BUDGET_UM ?? model.Query.DRAFT_BUDGET;
                            else if (model.Query.REDIRECT_SRC == "CONTRACT_BUDGET")
                                model.Query.CONTRACT_BUDGET = param.BUDGET_UM ?? model.Query.CONTRACT_BUDGET;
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
        public ActionResult Clear(L0904Model model)
        {
            LogUtil.MethodStart();
            try
            {
                model.Query = new L0904Model.L0904Query();
                //完了フラグの初期値を設定する。
                model.Query.COMP_FLAG = SystemConst.COMP_FLG.O;
                model.Result = new L0904Model.L0904Result();
                Session.Remove(SystemConst.SESSION_KEY.L0904_RESULT);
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
        public ActionResult Redirect(L0904Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //現在のモデルを保持する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                RedirectToRouteResult redirect = null;
                switch (model.Query.REDIRECT_SCREEN_ID)
                {
                    case SystemConst.SCREEN_ID.L0901:
                        // 事業計画検索
                        L0901Model.L0901Query L0901Q = new L0901Model.L0901Query();
                        L0901Q.BUSINESS_PLAN_NO = model.Query.BUSINESS_PLAN_NO;
                        L0901Q.BUDGET_UM = model.Query.DRAFT_BUDGET;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, L0901Q);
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
        public ActionResult Commit(L0904Model model)
        {
            StringBuilder sb = new StringBuilder();
            sb.Append(String.Format("?{0}={1}", SystemConst.QUERYSTRING_KEY.APPROVAL_NO, model.Query.O_APPROVAL_NO));
            sb.Append(String.Format("&{0}={1}", SystemConst.QUERYSTRING_KEY.APPROVAL_BNO, model.Query.O_APPROVAL_BNO));
            return Back(model, sb.ToString());
        }

        /// <summary>
        /// 検索
        /// </summary>
        /// <param name="model"></param>
        /// <param name="isValidation"></param>
        /// <returns></returns>
        public ActionResult Search(L0904Model model, bool isValidation = true)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0904Transaction st = new L0904Transaction(this.Dao);
                if (!isValidation || this.SearchValidation(model, st)) st.Search(model);
                //バックアップ
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                Session[SystemConst.SESSION_KEY.L0904_RESULT] = model.Result;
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
        public bool SearchValidation(L0904Model model, L0904Transaction tran)
        {
            LogUtil.MethodStart();
            try
            {
                //入力チェック
                DateTime workDtm;
                //開始日チェック
                if (!string.IsNullOrWhiteSpace(model.Query.PERIOD_BEG) && !DateTime.TryParseExact(model.Query.PERIOD_BEG, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workDtm))
                    SetError("Query.PERIOD_BEG", SystemConst.MESSAGE_ID.W1129, "対象期間 開始");
                //終了日チェック
                if (!string.IsNullOrWhiteSpace(model.Query.PERIOD_END) && !DateTime.TryParseExact(model.Query.PERIOD_END, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workDtm))
                    SetError("Query.PERIOD_END", SystemConst.MESSAGE_ID.W1129, "対象期間 終了");
                //日付対象関係チェック
                if (!string.IsNullOrWhiteSpace(model.Query.PERIOD_BEG) && !DateTime.TryParseExact(model.Query.PERIOD_BEG, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workDtm)
                        && !string.IsNullOrWhiteSpace(model.Query.PERIOD_END) && !DateTime.TryParseExact(model.Query.PERIOD_END, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workDtm)
                        && model.Query.PERIOD_END.CompareTo(model.Query.PERIOD_BEG) < 0)
                    SetError("Query.PERIOD_END", SystemConst.MESSAGE_ID.W9060);
                if (errorModels.MsgInfo.Count > 0)
                {
                    errorModels.MsgKbn = MsgType.E.ToString();
                    SaveError();
                    model.Result = new L0904Model.L0904Result();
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
        public ActionResult SearchCheck(L0904Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0904Transaction st = new L0904Transaction(this.Dao);
                if (this.SearchValidation(model, st)) st.Search(model);
                int maxCnt = Int32.Parse(ConfigurationManager.AppSettings[SystemConst.WEBCONFIG_KEY.SEARCH_LIMIT_COUNT]);
                if (model.Query.TotalCount > maxCnt)
                    return Json(new { result = "over", count = maxCnt });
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
        /// ビュー処理前
        /// </summary>
        /// <param name="filterContext"></param>
        protected override void OnActionExecuted(ActionExecutedContext filterContext)
        {
            LogUtil.MethodStart();
            try
            {
                if (Request.IsAjaxRequest()) return;
                L0904Model model = new L0904Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null) model = result.Model as L0904Model;
                }
                var topMenu = ViewData.GetTopMenu();
                if (topMenu != null)
                    topMenu.AddBumonButton("Commit", SystemConst.HEADER_BUTTON.OK);
                //セッション情報を取得
                bool adminAuth = Session.GetAdminAuth();
                bool refAuth = Session.GetRefAuth();
                string[] budgetList = Session.GetRefBudget();
                // トランザクション
                L0904Transaction st = new L0904Transaction(this.Dao);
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
                //投資目的大分類
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.INVEST_PURPOSE_L));
                //投資目的小分類
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.INVEST_PURPOSE_S));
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
        public ActionResult Download(L0904Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // TotalCount/CurrentPage/PerPageをバックアップ
                int totalCount = model.Query.TotalCount;
                int currentPage = model.Query.CurrentPage;
                int perPage = model.Query.PerPage;
                // トランザクション
                L0904Transaction st = new L0904Transaction(this.Dao);
                st.LoadColumnVisible(model.Result, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0904);
                //全件取得（ページングしない）
                st.Search(model, true);
                if (model.Query.TotalCount == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    SetError("TopMenuButton_Download", SystemConst.MESSAGE_ID.W0003);
                    errorModels.MsgKbn = MsgType.W.ToString();
                    SaveError();
                    if (Session[SystemConst.SESSION_KEY.L0904_RESULT] == null)
                        //検索結果を初期化する。
                        model.Result = new L0904Model.L0904Result();
                    else
                    {
                        //前回の検索結果がセッションに存在する場合は復元する。
                        model.Result = (L0904Model.L0904Result)Session[SystemConst.SESSION_KEY.L0904_RESULT];
                        // TotalCount/CurrentPage/PerPageを戻す。
                        model.Query.TotalCount = totalCount;
                        model.Query.CurrentPage = currentPage;
                        model.Query.PerPage = perPage;
                    }
                    return View("Index", model);
                }
                var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0904).Title;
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
            L0904Transaction st = new L0904Transaction(this.Dao);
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
            L0904Transaction st = new L0904Transaction(this.Dao);
            CodeMasterModel model = st.GetPlanName(businessPlanNo);
            return Json(model.ToNameList());
        }

        #endregion

    }
}