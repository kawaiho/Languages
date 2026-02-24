using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Models;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using Pevewap.Web.Transaction;
using System;
using System.Configuration;
using System.Data;
using System.Web.Mvc;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// 予算単位組替(事業計画)画面 コントローラ
    /// </summary>
    public class L0502Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Load(L0502Model model, L0502Model.L0502Query param)
        {
            LogUtil.MethodStart();
            try
            {
                //前回の検索条件に戻す。
                var query = Session.GetHistory().Recovery(model.ScreenId);
                //初回表示
                if (query == null) return Clear(model, param);
                else
                {
                    model.Query = (L0502Model.L0502Query)query;
                    if (Session[SystemConst.SESSION_KEY.L0502_RESULT] != null)
                        //前回の検索結果を復元する。
                        model.Result = (L0502Model.L0502Result)Session[SystemConst.SESSION_KEY.L0502_RESULT];
                    if (string.IsNullOrEmpty(model.Query.REDIRECT_SCREEN_ID))
                        //検索画面からの結果なしの場合、モデルをそのまま返す。
                        return View("Index", model);
                    else
                    {
                        //検索画面からの結果ありの場合
                        if (model.Query.TARGET == SystemConst.QUERYSTRING_KEY.BUSINESS_PLAN_NO && !string.IsNullOrWhiteSpace(param.BUSINESS_PLAN_NO))
                            model.Query.BUSINESS_PLAN_NO = param.BUSINESS_PLAN_NO;
                        if (param != null && !string.IsNullOrWhiteSpace(param.BUDGET_UM))
                        {
                            if (model.Query.TARGET == SystemConst.QUERYSTRING_KEY.BUDGET_UM)
                            {
                                model.Query.BUDGET_UM = param.BUDGET_UM;
                                model.Query.BUDGET_NAME = param.BUDGET_NAME;
                            }
                            else if (model.Query.TARGET == SystemConst.QUERYSTRING_KEY.CHG_BUDGET)
                            {
                                model.Query.BUDGET_UM_CHANGED = param.BUDGET_UM;
                                model.Query.BUDGET_NAME_CHANGED = param.BUDGET_NAME;
                            }
                        }
                        if (model.Query.TARGET == SystemConst.QUERYSTRING_KEY.PROJECT_CODE && !string.IsNullOrWhiteSpace(param.PROJECT_CODE))
                            model.Query.PROJECT_CODE = param.PROJECT_CODE;
                        return View("Index", model);
                    }
                }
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
        public ActionResult Clear(L0502Model model, L0502Model.L0502Query param = null)
        {
            LogUtil.MethodStart();
            try
            {
                L0502Transaction st = new L0502Transaction(this.Dao);
                model.Query = new L0502Model.L0502Query();
                //適応終了日の初期値設定（現在日付を設定）
                model.Query.PERIOD_END = DateTime.Today.ToString("yyyy/MM/dd");
                //タイムスタンプの初期値を設定する。
                model.Query.TimeStamp = st.GetSysdate();
                //検索結果を初期化する。
                model.Result = new L0502Model.L0502Result();
                ActionResult result = View("Index", model);
                if (param != null)
                {
                    //画面遷移パラメータありの場合、検索条件を設定して検索を実行する。
                    bool isExistsParam = false;
                    if (param != null && !string.IsNullOrWhiteSpace(param.BUSINESS_PLAN_NO))
                    {
                        model.Query.TARGET = SystemConst.QUERYSTRING_KEY.BUSINESS_PLAN_NO;
                        model.Query.BUSINESS_PLAN_NO = param.BUSINESS_PLAN_NO;
                        isExistsParam = true;
                    }
                    if (param != null && !string.IsNullOrWhiteSpace(param.BUDGET_UM))
                    {
                        if (model.Query.TARGET == SystemConst.QUERYSTRING_KEY.BUDGET_UM)
                            model.Query.BUDGET_UM = param.BUDGET_UM;
                        else if (model.Query.TARGET == SystemConst.QUERYSTRING_KEY.CHG_BUDGET)
                            model.Query.BUDGET_UM_CHANGED = param.BUDGET_UM;
                        isExistsParam = true;
                    }
                    if (param != null && !string.IsNullOrWhiteSpace(param.PROJECT_CODE))
                    {
                        model.Query.TARGET = SystemConst.QUERYSTRING_KEY.PROJECT_CODE;
                        model.Query.PROJECT_CODE = param.PROJECT_CODE;
                        isExistsParam = true;
                    }
                    if (isExistsParam)
                        result = Search(model);
                }
                //検索条件を履歴に退避する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                //検索結果をセッションに保持する。
                Session[SystemConst.SESSION_KEY.L0502_RESULT] = model.Result;
                return result;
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
        /// 画面遷移:条件部の発注予算単位
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult RedirectDraftBudget(L0502Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //現在のモデルを保持する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                // クエリ文字列のKeyをTargetに保持
                model.Query.TARGET = SystemConst.QUERYSTRING_KEY.BUDGET_UM;
                return RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, new { BUDGET_UM = model.Query.BUDGET_UM, SELECT_KB = SystemConst.BUDGET_SELECT_KB.TRAN_BUSINESS });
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
        /// 画面遷移:編集部の変更後の予算単位
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult RedirecChgBudget(L0502Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //現在のモデルを保持する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                // クエリ文字列のKeyをTargetに保持
                model.Query.TARGET = SystemConst.QUERYSTRING_KEY.CHG_BUDGET;
                return RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, new { BUDGET_UM = model.Query.BUDGET_UM_CHANGED });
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
        public ActionResult Redirect(L0502Model model)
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
                        //事業計画番号の検索
                        // クエリ文字列のKeyをTargetに保持
                        model.Query.TARGET = SystemConst.QUERYSTRING_KEY.BUSINESS_PLAN_NO;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, new L0901Model.L0901Query
                        {
                            BUSINESS_PLAN_NO = model.Query.BUSINESS_PLAN_NO,
                            BUDGET_UM = model.Query.BUDGET_UM,
                            PROJECT_CODE = model.Query.PROJECT_CODE
                        });
                        break;
                    case SystemConst.SCREEN_ID.L0903:
                        //プロジェクトコード検索
                        // クエリ文字列のKeyをTargetに保持
                        model.Query.TARGET = SystemConst.QUERYSTRING_KEY.PROJECT_CODE;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, new L0903Model.L0903Query
                        {
                            PROJECT_CODE = model.Query.PROJECT_CODE
                        });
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
        /// 検索
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Search(L0502Model model, bool isValidation = true)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0502Transaction st = new L0502Transaction(this.Dao);
                //セッション情報をモデルに設定
                SetQueryModelFromSession(model);
                //タイムスタンプの初期値を設定する。
                model.Query.TimeStamp = st.GetSysdate();
                if (!isValidation || this.SearchValidation(model, st)) st.Search(model);
                //バックアップ
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                Session[SystemConst.SESSION_KEY.L0502_RESULT] = model.Result;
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
        public bool SearchValidation(L0502Model model, L0502Transaction tran)
        {
            LogUtil.MethodStart();
            try
            {
                //入力チェック
                DateTime workDtm;
                //終了日チェック
                if (!string.IsNullOrEmpty(model.Query.PERIOD_END) && !DateTime.TryParseExact(model.Query.PERIOD_END, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workDtm))
                    SetError("Query.PERIOD_END", SystemConst.MESSAGE_ID.W1129, "対象期間 終了");
                if (errorModels.MsgInfo.Count > 0)
                {
                    errorModels.MsgKbn = MsgType.E.ToString();
                    SaveError();
                    model.Result = new L0502Model.L0502Result();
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
        public ActionResult SearchCheck(L0502Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0502Transaction st = new L0502Transaction(this.Dao);
                this.errorModels = new ErrorModels();
                if (this.SearchValidation(model, st)) st.Search(model);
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
        /// 予算単位に該当する事業計画番号一覧を返す。
        /// 予算単位未入力時は空を返す。
        /// </summary>
        /// <param name="budget">予算単位</param>
        /// <returns>事業計画番号一覧</returns>
        public ActionResult GetBusinessPlanNoList(string budget)
        {
            LogUtil.MethodStart();
            try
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
                    refBudgetList = (string[])Session[SystemConst.SESSION_KEY.REF_BUDGET];
                L0502Transaction st = new L0502Transaction(this.Dao);
                string budgetName = st.GetBudgetNameFromTran(budget);
                CodeMasterModel model = st.GetBusinessPlanNo(budget, refBudgetList);
                return Json(new { list = model.ToNameBoxList(), name = budgetName });
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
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
            L0502Transaction st = new L0502Transaction(this.Dao);
            var bName = st.GetBudgetName(batModel.CurrentYear, budget);
            return Json(new { name = bName });
        }

        /// <summary>
        /// 計画名称取得
        /// </summary>
        /// <param name="businessPlanNo">事業計画番号</param>
        /// <returns></returns>
        public ActionResult GetPlanName(string businessPlanNo)
        {
            LogUtil.MethodStart();
            try
            {
                if (!Request.IsAjaxRequest()) return new EmptyResult();
                L0502Transaction st = new L0502Transaction(this.Dao);
                CodeMasterModel model = st.GetPlanName(businessPlanNo);
                return Json(model.ToNameList());
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                return new EmptyResult();
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 計画名称取得
        /// </summary>
        /// <param name="planNo">事業計画番号</param>
        /// <returns></returns>
        public ActionResult GetProjectName(string planNo)
        {
            LogUtil.MethodStart();
            try
            {
                if (!Request.IsAjaxRequest()) return new EmptyResult();
                L0502Transaction st = new L0502Transaction(this.Dao);
                var pName = st.GetProjectName(planNo);
                return Json(new { name = pName });
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                return new EmptyResult();
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 登録アクション
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Register(L0502Model model)
        {
            LogUtil.MethodStart();
            try
            {
                if (Session[SystemConst.SESSION_KEY.L0502_RESULT] != null)
                {
                    model.Query.UPDATE_ID = Session.GetUser().UserUid;
                    L0502Transaction st = new L0502Transaction(Dao);
                    L0502Model.L0502Result result = (L0502Model.L0502Result)Session[SystemConst.SESSION_KEY.L0502_RESULT];
                    DataTable dt = result.Table;
                    //選択行の件数取得
                    int checkedCnt = st.GetGridCheckedRowCnt(model, dt);
                    if (checkedCnt == 0)
                    {
                        //選択行が0件場合、更新処理中止
                        // 更新0件の場合
                        MessageModel msg = st.GetMessage(SystemConst.MESSAGE_ID.W0165);
                        ViewData.SetOnLoadMessage(msg);
                        //前回の検索結果がセッションに存在する場合は復元する。
                        model.Result = (L0502Model.L0502Result)Session[SystemConst.SESSION_KEY.L0502_RESULT];
                        return View("Index", model);
                    }
                    //編集部の内容をモデルに反映
                    model.Result = result;
                    //ビュー表示形式に変換
                    st.ConvertValueForView(model.Result);
                    //入力チェック
                    bool validResult = RegistValidation(model, st);
                    if (validResult)
                    {
                        //更新処理
                        int retCnt = st.Update(model);
                        string errorKey = string.Empty;
                        MessageModel msg = null;
                        if (retCnt == -1)
                        {
                            // 楽観的排他制御エラー
                            msg = st.GetMessage(SystemConst.MESSAGE_ID.W0130);
                            ViewData.SetOnLoadMessage(msg);
                        }
                        else if (retCnt == -2)
                        {
                            // 一意制約エラー
                            msg = st.GetMessage(SystemConst.MESSAGE_ID.W1131, string.Format("予算単位：({0})", errorKey));
                            ViewData.SetOnLoadMessage(msg);
                        }
                        else
                        {
                            // 正常終了
                            msg = st.GetMessage(SystemConst.MESSAGE_ID.I0062, retCnt.ToString());
                            ViewData.SetOnLoadMessage(msg);
                            //正常終了時は再検索する。
                            return Search(model);
                        }
                    }
                }
                return View("Index", model);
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
        /// 登録時の入力チェック
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>
        ///   true: 入力チェックOK
        ///   false: 入力チェックエラー
        /// </returns>
        private bool RegistValidation(L0502Model model, L0502Transaction st)
        {
            // セッション．バッチ情報を取得
            BatchModel batModel = new BatchModel();
            if (Session[SystemConst.SESSION_KEY.BATCH_INFO] != null)
                batModel = (BatchModel)Session[SystemConst.SESSION_KEY.BATCH_INFO];
            // 必須チェック
            if (string.IsNullOrWhiteSpace(model.Query.BUDGET_UM_CHANGED))
                SetError("Query.BUDGET_UM_CHANGED", SystemConst.MESSAGE_ID.W1104, "変更後の予算単位");
            else
            {
                // 予算単位　マスタ存在チェック
                string budgetName = st.GetBudgetName(batModel.CurrentYear, model.Query.BUDGET_UM_CHANGED);
                if (string.IsNullOrWhiteSpace(budgetName))
                    SetError("Query.BUDGET_UM_CHANGED", SystemConst.MESSAGE_ID.W1103, "変更後の予算単位がマスタに");
            }
            if (errorModels.MsgInfo.Count > 0)
            {
                errorModels.MsgKbn = MsgType.E.ToString();
                SaveError();
                return false;
            }
            return true;
        }

        /// <summary>
        /// 出力
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Download(L0502Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // TotalCount/CurrentPage/PerPageをバックアップ
                int totalCount = model.Query.TotalCount;
                int currentPage = model.Query.CurrentPage;
                int perPage = model.Query.PerPage;
                // トランザクション
                L0502Transaction st = new L0502Transaction(this.Dao);
                //セッション情報をモデルに設定
                SetQueryModelFromSession(model);
                st.LoadColumnVisible(model.Result, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0502);
                //全件取得（ページングしない）
                st.Search(model, true);
                if (model.Query.TotalCount == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    SetError("TopMenuButton_Download", SystemConst.MESSAGE_ID.W0003);
                    errorModels.MsgKbn = MsgType.W.ToString();
                    SaveError();
                    if (Session[SystemConst.SESSION_KEY.L0502_RESULT] == null)
                        //検索結果を初期化する。
                        model.Result = new L0502Model.L0502Result();
                    else
                    {
                        //前回の検索結果がセッションに存在する場合は復元する。
                        model.Result = (L0502Model.L0502Result)Session[SystemConst.SESSION_KEY.L0502_RESULT];
                        // TotalCount/CurrentPage/PerPageを戻す。
                        model.Query.TotalCount = totalCount;
                        model.Query.CurrentPage = currentPage;
                        model.Query.PerPage = perPage;
                    }
                    return View("Index", model);
                }
                var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0502).Title;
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
                L0502Model model = new L0502Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null) model = result.Model as L0502Model;
                }
                //全て選択を表示する。
                model.Query.VisibleSelectAll = true;
                //セッション情報を取得
                bool adminAuth = Session.GetAdminAuth();
                bool autAuth = Session.GetAutAuth();
                bool refAuth = Session.GetRefAuth();
                string[] budgetList = Session.GetRefBudget();
                string[] updBudgetList = Session.GetUpdBudget();
                string[] autBudgetList = Session.GetAutBudget();
                // トランザクション
                L0502Transaction st = new L0502Transaction(this.Dao);
                //事業計画番号
                ViewData.AddCodeMaster(st.GetBusinessPlanNo(model.Query.BUDGET_UM, budgetList));
                //プロジェクトコード
                ViewData.AddCodeMaster(st.GetProjectName());
                //プロジェクト種別マスタ
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.BUSINESS_PLAN_TYPE));
                //ステータスマスタ
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.STATUS));
                var topMenu = ViewData.GetTopMenu();
                if (topMenu != null)
                {
                    bool disableUpd = (!adminAuth & updBudgetList.Length == 0);
                    bool disableAut = ((!adminAuth & !autAuth) | (!adminAuth & autBudgetList.Length == 0));
                    topMenu.AddBumonButton("Register", SystemConst.HEADER_BUTTON.REGIST, false);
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
        /// セッションから必要な項目を条件部に設定する。
        /// </summary>
        /// <param name="model"></param>
        private void SetQueryModelFromSession(L0502Model model)
        {
            //セッション情報をモデルに設定
            if (Session[SystemConst.SESSION_KEY.REF_AUTH] != null)
                model.Query.RefAuth = (bool)Session[SystemConst.SESSION_KEY.REF_AUTH];
            if (Session[SystemConst.SESSION_KEY.REF_BUDGET] != null)
                model.Query.RefBudget = (string[])Session[SystemConst.SESSION_KEY.REF_BUDGET];
            //セッション情報をモデルに設定
            if (Session.GetBatch().CurrentYear != null)
                model.Query.CurrentYear = Session.GetBatch().CurrentYear;
        }

        #endregion

    }
}