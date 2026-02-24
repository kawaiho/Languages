using System.Web.Mvc;
using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Models;
using Pevewap.Core.Util;
using Pevewap.Web.Transaction;
using Pevewap.Web.Models;
using System.Text;
using System.IO;
using System.Linq;
using System;
using System.Configuration;

namespace Pevewap.Web.Controllers
{
    public class L0301Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">L0301Model</param>
        /// <param name="param">L0301Model.L0301Query</param>
        /// <remarks>パラメータは予算単位（BUDGET_UM）、稟議決裁番号(APPROVAL_NO)、稟議決裁番号枝番(APPROVAL_BNO)事業計画番号(BUSINESS_PLAN_NO)を受け付けます。</remarks>
        /// <returns></returns>
        public ActionResult Load(L0301Model model, [Bind(Include = "BUDGET_UM, APPROVAL_NO, APPROVAL_BNO, BUSINESS_PLAN_NO")] L0301Model.L0301Query param)
        {
            LogUtil.MethodStart();
            try
            {
                //前回の検索条件に戻す。
                var query = Session.GetHistory().Recovery(model.ScreenId);
                if (query != null)
                {
                    model.Query = (L0301Model.L0301Query)query;
                    // 必要なセッション情報をモデルにセット
                    this.SetQuerySessionInfo(model);
                    if (string.IsNullOrEmpty(Request.QueryString.ToString()))
                    {
                        // この画面から他の画面に遷移して「キャンセル」して戻った場合
                        // 検索画面からの結果なしの場合
                        if (model.Query.TimeStamp.HasValue)
                        {
                            if (Session[SystemConst.SESSION_KEY.L0301_RESULT] != null)
                                //前回の検索結果を復元する。
                                model.Result = (L0301Model.L0301Result)Session[SystemConst.SESSION_KEY.L0301_RESULT];
                            // 稟議決済固定資産設定の場合、再検索する
                            if (model.Query.REDIRECT_SCREEN_ID == SystemConst.SCREEN_ID.L0401)
                            {
                                Impersonate imp = new Impersonate();
                                L0301Transaction st = new L0301Transaction(this.Dao);
                                //偽装実行
                                imp.Execute();
                                st.Search(model);
                            }
                            return View("Index", model);
                        }
                        else
                            return Clear(model);
                    }
                    else
                    {
                        if (Session[SystemConst.SESSION_KEY.L0301_RESULT] != null)
                            //前回の検索結果を復元する。
                            model.Result = (L0301Model.L0301Result)Session[SystemConst.SESSION_KEY.L0301_RESULT];
                        //クエリパラメータから検索画面の結果を取得する。
                        if (model.Query.TARGET == SystemConst.QUERYSTRING_KEY.BUDGET_UM && !string.IsNullOrWhiteSpace(param.BUDGET_UM))
                            model.Query.DRAFT_BUDGET = param.BUDGET_UM;
                        if (model.Query.TARGET == SystemConst.QUERYSTRING_KEY.TOP_BUDGET && !string.IsNullOrWhiteSpace(param.BUDGET_UM))
                            model.Query.CONTRACT_BUDGET = param.BUDGET_UM;
                        if (model.Query.TARGET == SystemConst.QUERYSTRING_KEY.APPROVAL_NO && !string.IsNullOrWhiteSpace(param.APPROVAL_NO))
                            model.Query.APPROVAL_NO = param.APPROVAL_NO;
                        if (model.Query.TARGET == SystemConst.QUERYSTRING_KEY.APPROVAL_NO && !string.IsNullOrWhiteSpace(param.APPROVAL_BNO))
                            model.Query.APPROVAL_BNO = param.APPROVAL_BNO;
                        if (model.Query.TARGET == SystemConst.QUERYSTRING_KEY.BUSINESS_PLAN_NO && !string.IsNullOrWhiteSpace(param.BUSINESS_PLAN_NO))
                            model.Query.BUSINESS_PLAN_NO = param.BUSINESS_PLAN_NO;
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
        public ActionResult Clear(L0301Model model, L0301Model.L0301Query param = null)
        {
            LogUtil.MethodStart();
            try
            {
                L0301Transaction st = new L0301Transaction(this.Dao);
                model.Query = new L0301Model.L0301Query();
                //タイムスタンプの初期値を設定する。
                model.Query.TimeStamp = st.GetSysdate();
                // 条件部の初期設定
                model.Query.CHECKED_FLAG_NOT_ACCEPTANCE = false;
                model.Query.CHECKED_FLAG_SOME_ACCEPTANCE = false;
                model.Query.CHECKED_FLAG_ACCEPTANCE = false;
                model.Query.DIVIDED_STATUS_UNDIVIDED = false;
                model.Query.DIVIDED_STATUS_SOME_DIVIDED = false;
                model.Query.DIVIDED_STATUS_DIVIDED = false;
                //クエリパラメータありの場合、対象項目に値を設定する。
                if (param != null && !string.IsNullOrWhiteSpace(param.DRAFT_BUDGET))
                {
                    model.Query.TARGET = SystemConst.QUERYSTRING_KEY.BUDGET_UM;
                    model.Query.DRAFT_BUDGET = param.DRAFT_BUDGET;
                }
                if (param != null && !string.IsNullOrWhiteSpace(param.CONTRACT_BUDGET))
                {
                    model.Query.TARGET = SystemConst.QUERYSTRING_KEY.TOP_BUDGET;
                    model.Query.CONTRACT_BUDGET = param.CONTRACT_BUDGET;
                }
                if (param != null && !string.IsNullOrWhiteSpace(param.APPROVAL_NO))
                {
                    model.Query.TARGET = SystemConst.QUERYSTRING_KEY.APPROVAL_NO;
                    model.Query.APPROVAL_NO = param.APPROVAL_NO;
                }
                if (param != null && !string.IsNullOrWhiteSpace(param.APPROVAL_BNO))
                {
                    model.Query.TARGET = SystemConst.QUERYSTRING_KEY.APPROVAL_BNO;
                    model.Query.APPROVAL_BNO = param.APPROVAL_BNO;
                }
                if (param != null && !string.IsNullOrWhiteSpace(param.BUSINESS_PLAN_NO))
                {
                    model.Query.TARGET = SystemConst.QUERYSTRING_KEY.BUSINESS_PLAN_NO;
                    model.Query.BUSINESS_PLAN_NO = param.BUSINESS_PLAN_NO;
                }
                model.Result = new L0301Model.L0301Result();
                //検索条件を履歴に退避する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                //検索結果をセッションに保持する。
                Session[SystemConst.SESSION_KEY.L0301_RESULT] = model.Result;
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
        public ActionResult RedirectDraftBudget(L0301Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // クエリ文字列のKeyをTargetに保持
                model.Query.TARGET = SystemConst.QUERYSTRING_KEY.BUDGET_UM;
                //現在のモデルを保持する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                return RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, new { BUDGET_UM = model.Query.DRAFT_BUDGET, SELECT_KB = SystemConst.BUDGET_SELECT_KB.NO_LIMIT });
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
        public ActionResult RedirectContractBudget(L0301Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // クエリ文字列のKeyをTargetに保持
                model.Query.TARGET = SystemConst.QUERYSTRING_KEY.TOP_BUDGET;
                //現在のモデルを保持する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                return RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, new { TOP_BUDGET = model.Query.CONTRACT_BUDGET, SELECT_KB = SystemConst.BUDGET_SELECT_KB.MAST_CONTRACT });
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
        public ActionResult Redirect(L0301Model model)
        {
            LogUtil.MethodStart();
            try
            {
                RedirectToRouteResult redirect = null;
                StringBuilder param = new StringBuilder();
                switch (model.Query.REDIRECT_SCREEN_ID)
                {
                    case SystemConst.SCREEN_ID.L0901:
                        //事業計画番号の検索
                        // クエリ文字列のKeyをTargetに保持
                        model.Query.TARGET = SystemConst.QUERYSTRING_KEY.BUSINESS_PLAN_NO;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID,
                            new L0901Model.L0901Query { BUSINESS_PLAN_NO = model.Query.BUSINESS_PLAN_NO, BUDGET_UM = model.Query.DRAFT_BUDGET });
                        break;
                    case SystemConst.SCREEN_ID.L0904:
                        //稟議決裁番号の検索
                        // クエリ文字列のKeyをTargetに保持
                        model.Query.TARGET = SystemConst.QUERYSTRING_KEY.APPROVAL_NO;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID,
                            new L0904Model.L0904Query { APPROVAL_NO = model.Query.APPROVAL_NO, APPROVAL_BNO = model.Query.APPROVAL_BNO, DRAFT_BUDGET = model.Query.DRAFT_BUDGET, CONTRACT_BUDGET = model.Query.CONTRACT_BUDGET });
                        break;
                    case SystemConst.SCREEN_ID.L0302:
                        // 検収状況へ遷移
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID,
                            new L0302Model.L0302Query { ORDER_NUM = Request.Params[SystemConst.QUERYSTRING_KEY.ORDER_NUM] });
                        break;
                    case SystemConst.SCREEN_ID.L0401:
                        // 振分状況へ遷移
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID,
                            new L0401Model.L0401Query { ORDER_NUM = Request.Params[SystemConst.QUERYSTRING_KEY.ORDER_NUM] });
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
        public ActionResult Search(L0301Model model, bool isValidation = true)
        {
            Impersonate imp = new Impersonate();
            try
            {

                // 必要なセッション情報をモデルにセット
                this.SetQuerySessionInfo(model);
                L0301Transaction st = new L0301Transaction(this.Dao);
                if (!isValidation || this.SearchValidation(model, st))
                {
                    //偽装実行
                    imp.Execute();
                    st.Search(model);
                }
                // バックアップ
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                Session[SystemConst.SESSION_KEY.L0301_RESULT] = model.Result;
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
                //偽装解除
                imp.Undo();
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 検索時の入力チェック
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="tran">トランザクションクラス</param>
        /// <returns>true:OK false:NG</returns>
        public bool SearchValidation(L0301Model model, L0301Transaction tran)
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
        public ActionResult SearchCheck(L0301Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0301Transaction st = new L0301Transaction(this.Dao);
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
        /// コードマスタからステータスコードを取得
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        private CodeMasterModel GetStatusCode()
        {
            // トランザクション
            L0301Transaction st = new L0301Transaction(this.Dao);
            return st.GetCodeMaster(SystemConst.DIV_NO.STATUS_CODE);
        }

        /// <summary>
        /// 出力
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Download(L0301Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // TotalCount/CurrentPage/PerPageをバックアップ
                int totalCount = model.Query.TotalCount;
                int currentPage = model.Query.CurrentPage;
                int perPage = model.Query.PerPage;
                // トランザクション
                L0301Transaction st = new L0301Transaction(this.Dao);
                st.LoadColumnVisible(model.Result, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0301);
                // 必要なセッション情報をモデルにセット
                this.SetQuerySessionInfo(model);
                //全件取得（ページングしない）
                st.Search(model, true);
                if (model.Query.TotalCount == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    SetError("TopMenuButton_Download", SystemConst.MESSAGE_ID.W0003);
                    errorModels.MsgKbn = MsgType.W.ToString();
                    SaveError();
                    if (Session[SystemConst.SESSION_KEY.L0301_RESULT] == null)
                        model.Result = new L0301Model.L0301Result();
                    else
                    {
                        //前回の検索結果がセッションに存在する場合は復元する。
                        model.Result = (L0301Model.L0301Result)Session[SystemConst.SESSION_KEY.L0301_RESULT];
                        // TotalCount/CurrentPage/PerPageを戻す。
                        model.Query.TotalCount = totalCount;
                        model.Query.CurrentPage = currentPage;
                        model.Query.PerPage = perPage;
                    }
                    return View("Index", model);
                }
                var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0301).Title;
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
        /// 見積添付ファイル(pdf)をダウンロードする。
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult PdfDownload(L0301Model model)
        {
            LogUtil.MethodStart();
            Impersonate imp = new Impersonate();
            try
            {
                if (!String.IsNullOrWhiteSpace(model.Query.PDF_FILENAME))
                {
                    // 見積添付ファイルパスをセッションから取得
                    string attachedFilePath = Session[SystemConst.SESSION_KEY.ATTACHED_FILE_ROOT_PATH].ToString();
                    attachedFilePath = Path.Combine(attachedFilePath, model.Query.PDF_FILENAME);
                    string[] pdfFileName = model.Query.PDF_FILENAME.Split(new string[] { @"\" }, StringSplitOptions.None);
                    //偽装を実行
                    imp.Execute();
                    if (System.IO.File.Exists(attachedFilePath))
                    {
                        //ダウンロードファイルをローカルフォルダにコピーする。
                        string downloadFilePath = GetDownloadFilePath();
                        System.IO.File.Copy(attachedFilePath, downloadFilePath, true);
                        LogUtil.Debug("downloadFilePath:[" + downloadFilePath + "]");
                        return File(downloadFilePath, "application/pdf", pdfFileName[1]);
                    }
                }
                return HttpNotFound("File does not exist.");
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return new EmptyResult();
            }
            finally
            {
                //偽装を解除
                imp.Undo();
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
                L0301Model model = new L0301Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null) model = result.Model as L0301Model;
                }
                //全て選択を表示する。
                model.Query.VisibleSelectAll = false;
                //セッション情報を取得
                bool adminAuth = Session.GetAdminAuth();
                string[] budgetList = Session.GetRefBudget();
                // トランザクション
                L0301Transaction st = new L0301Transaction(this.Dao);
                //事業計画番号
                ViewData.AddCodeMaster(st.GetBusinessPlanNo(model.Query.DRAFT_BUDGET, budgetList));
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
        private void SetQuerySessionInfo(L0301Model model)
        {
            //セッション情報をモデルに設定
            if (Session.GetBatch().CurrentYear != null)
                model.Query.CurrentYear = Session.GetBatch().CurrentYear;
            if (Session[SystemConst.SESSION_KEY.REF_AUTH] != null)
                model.Query.RefAuth = (bool)Session[SystemConst.SESSION_KEY.REF_AUTH];
            if (Session[SystemConst.SESSION_KEY.REF_BUDGET] != null)
                model.Query.RefBudget = (string[])Session[SystemConst.SESSION_KEY.REF_BUDGET];
            if (Session[SystemConst.SESSION_KEY.REF_ISSUE_BUDGET] != null)
                model.Query.RefIssueBudget = (string[])Session[SystemConst.SESSION_KEY.REF_ISSUE_BUDGET];
            if (Session[SystemConst.SESSION_KEY.ATTACHED_FILE_ROOT_PATH] != null)
                // 見積添付ファイルパスをセッションから取得
                model.Query.AttachedFilePath = Session[SystemConst.SESSION_KEY.ATTACHED_FILE_ROOT_PATH].ToString();
        }

        /// <summary>
        /// 予算単位名を取得する。
        /// </summary>
        /// <param name="budget">予算単位</param>
        /// <returns>予算単位名</returns>
        public ActionResult GetBudgetName(string budget)
        {
            if (!Request.IsAjaxRequest()) return new EmptyResult();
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
        /// <param name="businessPlanNo">事業計画番号</param>
        /// <returns>計画名称</returns>
        public ActionResult GetPlanName(string businessPlanNo)
        {
            if (!Request.IsAjaxRequest()) return new EmptyResult();
            L0301Transaction st = new L0301Transaction(this.Dao);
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
            L0301Transaction st = new L0301Transaction(this.Dao);
            string subjectName = st.GetSubjectName(approvalNo, approvalBNo);
            return Json(new { name = subjectName });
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
                refBudgetList = (string[])Session[SystemConst.SESSION_KEY.REF_BUDGET];
            L0301Transaction st = new L0301Transaction(this.Dao);
            string budgetName = st.GetBudgetName(batModel.CurrentYear, budget);
            CodeMasterModel model = st.GetBusinessPlanNo(budget, refBudgetList);
            return Json(new { list = model.ToNameBoxList(), name = budgetName });
        }

        public string GetDownloadFilePath()
        {
            string downloadPath = ConfigurationManager.AppSettings[SystemConst.WEBCONFIG_KEY.DOWNLOAD_PATH];
            downloadPath += Path.GetRandomFileName() + ".pdf";
            return downloadPath;
        }

        #endregion

    }
}