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
    /// 固定資産検索画面用コントローラー
    /// </summary>
    public class L0905Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Load(L0905Model model, L0905Model.L0905Query param)
        {
            LogUtil.MethodStart();
            try
            {
                var query = Session.GetHistory().Recovery(model.ScreenId);
                model.HeaderType = Core.Models.BaseModel.HEADER_TYPE.DialogList;
                // 最初のロード時はnull
                if (query == null)
                {
                    Clear(model);
                    // 引数ありで遷移してきた場合
                    if (param != null)
                    {
                        model.Query = param;
                        //クリア用に初期リクエスト値を退避
                        model.Query.R_STATUS = model.Query.STATUS;
                    }
                    //条件部の初期値設定
                    model.Query.ASSETS_SRC = SystemConst.ASSETS_SRC.PEVEWAP;
                }
                else
                {
                    // 別画面へ遷移して戻ってきた場合
                    // クエリを戻す
                    model.Query = (L0905Model.L0905Query)query;
                    //前回の検索結果を復元する。
                    if (Session[SystemConst.SESSION_KEY.L0905_RESULT] != null)
                        model.Result = (L0905Model.L0905Result)Session[SystemConst.SESSION_KEY.L0905_RESULT];
                    switch (model.Query.REDIRECT_SCREEN_ID)
                    {
                        case SystemConst.SCREEN_ID.L0902:
                            //予算単位検索
                            if (model.Query.REDIRECT_SRC == "PLAN_BUMON_CODE")
                                model.Query.PLAN_BUMON_CODE = param.BUDGET_UM ?? model.Query.PLAN_BUMON_CODE;
                            else if (model.Query.REDIRECT_SRC == "BUMON_CODE")
                                model.Query.BUMON_CODE = param.BUDGET_UM ?? model.Query.BUMON_CODE;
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
        public ActionResult Clear(L0905Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //リストスト時のパラメータを取得
                string sReq_Status = model.Query.R_STATUS;
                model.Query = new L0905Model.L0905Query();
                model.Result = new L0905Model.L0905Result();
                Session.Remove(SystemConst.SESSION_KEY.L0905_RESULT);
                //条件部の初期値設定
                model.Query.ASSETS_SRC = SystemConst.ASSETS_SRC.PEVEWAP;
                //特定の条件のみ引き継ぐ
                model.Query.R_STATUS = sReq_Status;
                model.Query.STATUS = sReq_Status;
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
        public ActionResult Redirect(L0905Model model)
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
                        if (model.Query.REDIRECT_SRC == "PLAN_BUMON_CODE")
                        {
                            l0902Q.SELECT_KB = SystemConst.BUDGET_SELECT_KB.NO_LIMIT;
                            l0902Q.BUDGET_UM = model.Query.PLAN_BUMON_CODE;
                        }
                        else if (model.Query.REDIRECT_SRC == "BUMON_CODE")
                        {
                            l0902Q.SELECT_KB = SystemConst.BUDGET_SELECT_KB.MAST_CONTRACT;
                            l0902Q.BUDGET_UM = model.Query.BUMON_CODE;
                        }
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0902Q);
                        break;
                    case SystemConst.SCREEN_ID.L0904:
                        // 稟議決裁検索
                        L0904Model.L0904Query l0904Q = new L0904Model.L0904Query();
                        l0904Q.APPROVAL_NO = model.Query.APPROVAL_NO;
                        l0904Q.APPROVAL_BNO = model.Query.APPROVAL_BNO;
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
        /// 選択ＯＫ
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Commit(L0905Model model)
        {
            StringBuilder sb = new StringBuilder();
            sb.Append(String.Format("?{0}={1}", SystemConst.QUERYSTRING_KEY.ASSETS_NO, model.Query.O_ASSETS_NO));
            sb.Append(String.Format("&{0}={1}", SystemConst.QUERYSTRING_KEY.REVISION, model.Query.O_REVISION));
            sb.Append(String.Format("&{0}={1}", SystemConst.QUERYSTRING_KEY.ASSETS_NAME, model.Query.O_ASSETS_NAME));
            sb.Append(String.Format("&{0}={1}", SystemConst.QUERYSTRING_KEY.MODEL_NUMBER, model.Query.O_MODEL_NUMBER));
            sb.Append(String.Format("&{0}={1}", SystemConst.QUERYSTRING_KEY.AMOUNT, model.Query.O_AMOUNT));
            sb.Append(String.Format("&{0}={1}", SystemConst.QUERYSTRING_KEY.APPROVAL_NO, model.Query.O_APPROVAL_NO));
            sb.Append(String.Format("&{0}={1}", SystemConst.QUERYSTRING_KEY.APPROVAL_BNO, model.Query.O_APPROVAL_BNO));
            return Back(model, sb.ToString());
        }

        /// <summary>
        /// 検索
        /// </summary>
        /// <param name="model"></param>
        /// <param name="isValidation"></param>
        /// <returns></returns>
        public ActionResult Search(L0905Model model, bool isValidation = true)
        {
            LogUtil.MethodStart();
            try
            {
                L0905Transaction st = new L0905Transaction(this.Dao);
                if (!isValidation || this.SearchValidation(model, st)) st.Search(model);
                //バックアップ
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                Session[SystemConst.SESSION_KEY.L0905_RESULT] = model.Result;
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
        /// 件数チェック
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult SearchCheck(L0905Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0905Transaction st = new L0905Transaction(this.Dao);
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
        /// 検索時の入力チェック
        /// </summary>
        /// <param name="model"></param>
        /// <param name="tran"></param>
        /// <returns></returns>
        public bool SearchValidation(L0905Model model, L0905Transaction tran)
        {
            LogUtil.MethodStart();
            try
            {
                //入力チェック
                DateTime workDtm;
                //開始日チェック
                if (!string.IsNullOrWhiteSpace(model.Query.REPAY_FROM) && !DateTime.TryParseExact(model.Query.REPAY_FROM, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workDtm))
                    SetError("Query.REPAY_FROM", SystemConst.MESSAGE_ID.W1129, "償却開始日 開始");
                //終了日チェック
                if (!string.IsNullOrWhiteSpace(model.Query.REPAY_TO) && !DateTime.TryParseExact(model.Query.REPAY_TO, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workDtm))
                    SetError("Query.REPAY_TO", SystemConst.MESSAGE_ID.W1129, "償却開始日 終了");
                //日付対象関係チェック
                if (!string.IsNullOrWhiteSpace(model.Query.REPAY_FROM) && !DateTime.TryParseExact(model.Query.REPAY_FROM, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workDtm)
                        && !string.IsNullOrWhiteSpace(model.Query.REPAY_TO) && !DateTime.TryParseExact(model.Query.REPAY_TO, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workDtm)
                        && model.Query.REPAY_TO.CompareTo(model.Query.REPAY_FROM) < 0)
                    SetError("Query.REPAY_TO", SystemConst.MESSAGE_ID.W9060);
                if (errorModels.MsgInfo.Count > 0)
                {
                    errorModels.MsgKbn = MsgType.E.ToString();
                    SaveError();
                    model.Result = new L0905Model.L0905Result();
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
        /// 予算単位名を返します
        /// </summary>
        /// <param name="budget">予算単位</param>
        /// <param name="selKb">絞り込み区分</param>
        /// <returns>予算単位名</returns>
        public ActionResult GetBudgetName(string budget, string selKb)
        {
            string bName = string.Empty;
            L0905Transaction st = new L0905Transaction(this.Dao);
            if (!Request.IsAjaxRequest()) return new EmptyResult();
            switch (selKb)
            {
                case SystemConst.BUDGET_SELECT_KB.NO_LIMIT:
                    // セッション．バッチ情報を取得
                    BatchModel batModel = new BatchModel();
                    if (Session[SystemConst.SESSION_KEY.BATCH_INFO] != null)
                        batModel = (BatchModel)Session[SystemConst.SESSION_KEY.BATCH_INFO];
                    bName = st.GetBudgetName(batModel.CurrentYear, budget);
                    break;
                case SystemConst.BUDGET_SELECT_KB.MAST_CONTRACT:
                    bName = st.GetContractBudgetName(budget);
                    break;
            }
            return Json(new { name = bName });
        }

        /// <summary>
        /// 案件名称を返します
        /// </summary>
        /// <param name="approval_no">稟議決裁番号</param>
        /// <param name="approval_bno">稟議枝番</param>
        /// <returns>案件名称</returns>
        public ActionResult GetSubjectName(string approvalNo, string approvalBNo)
        {
            L0905Transaction st = new L0905Transaction(this.Dao);
            string subjectName = st.GetSubjectName(approvalNo, approvalBNo);
            return Json(new { name = subjectName });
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
                L0905Model model = new L0905Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null) model = result.Model as L0905Model;
                }
                // トランザクション
                L0905Transaction st = new L0905Transaction(this.Dao);
                //ステータスマスタ
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.ASSETS_STATUS));
                //作成元
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.ASSETS_SRC));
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
        public ActionResult Download(L0905Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // TotalCount/CurrentPage/PerPageをバックアップ
                int totalCount = model.Query.TotalCount;
                int currentPage = model.Query.CurrentPage;
                int perPage = model.Query.PerPage;
                // トランザクション
                L0905Transaction st = new L0905Transaction(this.Dao);
                st.LoadColumnVisible(model.Result, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0905);
                //全件取得（ページングしない）
                st.Search(model, true);
                if (model.Query.TotalCount == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    SetError("TopMenuButton_Download", SystemConst.MESSAGE_ID.W0003);
                    errorModels.MsgKbn = MsgType.W.ToString();
                    SaveError();
                    if (Session[SystemConst.SESSION_KEY.L0905_RESULT] == null)
                        //検索結果を初期化する。
                        model.Result = new L0905Model.L0905Result();
                    else
                    {
                        //前回の検索結果がセッションに存在する場合は復元する。
                        model.Result = (L0905Model.L0905Result)Session[SystemConst.SESSION_KEY.L0905_RESULT];
                        // TotalCount/CurrentPage/PerPageを戻す。
                        model.Query.TotalCount = totalCount;
                        model.Query.CurrentPage = currentPage;
                        model.Query.PerPage = perPage;
                    }
                    return View("Index", model);
                }
                var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0905).Title;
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