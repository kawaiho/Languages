using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Models;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using Pevewap.Web.Transaction;
using System;
using System.Data;
using System.Linq;
using System.Web.Mvc;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// 固定資産メンテナンス画面コントローラー
    /// </summary>
    public class L0406Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Load(L0406Model model, L0406Model.L0406Query param)
        {
            LogUtil.MethodStart();
            try
            {
                string msg = string.Empty;
                // 最初のロード時はnull。それ以外は有り
                var query = Session.GetHistory().Recovery(model.ScreenId);
                if (query == null)
                {
                    // 最初のロード時
                    if (param == null || string.IsNullOrWhiteSpace(param.ASSETS_NO) || string.IsNullOrWhiteSpace(param.REVISION))
                    {
                        msg = string.Format(Session.GetMessageMap()[SystemConst.MESSAGE_ID.E9076].GetDisplayMessage());
                        throw new Exception(msg);
                    }
                    model.Query.ASSETS_NO = param.ASSETS_NO;
                    model.Query.REVISION = param.REVISION;
                    model.Query = param;
                    model.Query.CCN = SystemConst.CCN_DEFAULT;
                    this.Search(model);
                    return View("Index", model);
                }
                else
                {
                    // 画面遷移先から戻った時
                    // クエリを戻す
                    model.Query = (L0406Model.L0406Query)query;
                    switch (model.Query.REDIRECT_SCREEN_ID)
                    {
                        case SystemConst.SCREEN_ID.L0904:
                            // 稟議決裁検索
                            model.Query.APPROVAL_NO = Request.Params["APPROVAL_NO"] ?? model.Query.APPROVAL_NO;
                            model.Query.APPROVAL_BNO = Request.Params["APPROVAL_BNO"] ?? model.Query.APPROVAL_BNO;
                            break;
                        case SystemConst.SCREEN_ID.L0902:
                            // 予算単位検索
                            if (model.Query.REDIRECT_SRC == "PLAN_BUMON_CODE")
                                model.Query.PLAN_BUMON_CODE = Request.Params["BUDGET_UM"] ?? model.Query.PLAN_BUMON_CODE;
                            else if (model.Query.REDIRECT_SRC == "BUMON_CODE")
                                model.Query.BUMON_CODE = Request.Params["BUDGET_UM"] ?? model.Query.BUMON_CODE;
                            break;
                    }
                    return View("Index", model);
                }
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
                //セッション情報を取得
                bool adminAuth = Session.GetAdminAuth();
                L0406Model model = new L0406Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null) model = result.Model as L0406Model;
                }
                // トランザクション
                L0406Transaction st = new L0406Transaction(this.Dao);
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.OFFICE));
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.SUBSIDY));
                ViewData.AddCodeMaster(st.GetLargeClassList());
                ViewData.AddCodeMaster(st.GetMiddleClassList(model.Query.LARGE_CLASS_CODE));
                ViewData.AddCodeMaster(st.GetSmallClassList(model.Query.LARGE_CLASS_CODE, model.Query.MIDDLE_CLASS_CODE));
                ViewData.AddCodeMaster(st.GetAssetsUseDtlList(model.Query.LARGE_CLASS_CODE, model.Query.MIDDLE_CLASS_CODE, model.Query.SMALL_CLASS_CODE));
                ViewData.AddCodeMaster(st.GetVendorList(model.Query.ASSETS_NO, model.Query.REVISION));
                bool regButton = false;
                var topMenu = ViewData.GetTopMenu();
                if (topMenu != null)
                {
                    // 会計連携済み
                    if (model.Query.REFLECTED)
                        regButton = false;
                    // 管理者権限あり
                    else if (adminAuth)
                        regButton = true;
                    // 部門修正中
                    else if (model.Query.STATUS == SystemConst.STATUS.MODYFING)
                        regButton = true;
                    else
                        regButton = false;
                    topMenu.AddBumonButton("Register", SystemConst.HEADER_BUTTON.REGIST, !regButton);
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
        /// 画面遷移します
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Redirect(L0406Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //現在のモデルを保持する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                RedirectToRouteResult redirect = null;
                switch (model.Query.REDIRECT_SCREEN_ID)
                {
                    case SystemConst.SCREEN_ID.L0904:
                        // 稟議決裁検索
                        L0904Model.L0904Query l0904Q = new L0904Model.L0904Query();
                        l0904Q.APPROVAL_NO = model.Query.APPROVAL_NO;
                        l0904Q.APPROVAL_BNO = model.Query.APPROVAL_BNO;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0904Q);
                        break;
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
        /// 検索します
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Search(L0406Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0406Transaction st = new L0406Transaction(this.Dao);
                st.Search(model);
                DataTable dt = model.Query.SelectResult;
                if (dt.Rows.Count > 0)
                {
                    model.Query.ASSETS_NO = StringUtil.ToFormVal(dt.Rows[0]["ASSETS_NO"]);
                    model.Query.REVISION = StringUtil.ToFormVal(dt.Rows[0]["REVISION"]);
                    model.Query.STATUS = StringUtil.ToFormVal(dt.Rows[0]["STATUS"]);
                    model.Query.STATUS_NAME = StringUtil.ToFormVal(dt.Rows[0]["STATUS_NAME"]);
                    model.Query.APPROVAL_NO = StringUtil.ToFormVal(dt.Rows[0]["APPROVAL_NO"]);
                    model.Query.APPROVAL_BNO = StringUtil.ToFormVal(dt.Rows[0]["APPROVAL_BNO"]);
                    model.Query.SUBJECT_NAME = StringUtil.ToFormVal(dt.Rows[0]["SUBJECT_NAME"]);
                    model.Query.ASSETS_NAME = StringUtil.ToFormVal(dt.Rows[0]["ASSETS_NAME"]);
                    model.Query.ASSETS_SHORT_NAME = StringUtil.ToFormVal(dt.Rows[0]["ASSETS_SHORT_NAME"]);
                    model.Query.EXPENSES_FLAG = StringUtil.ToFormVal(dt.Rows[0]["EXPENSES_FLAG"]) == string.Empty ? false : true;
                    model.Query.FILE_OUT_DATE = StringUtil.ToDateStr(dt.Rows[0]["FILE_OUT_DATE"], SystemConst.MS_FORMAT.DATE);
                    model.Query.MODEL_NUMBER = StringUtil.ToFormVal(dt.Rows[0]["MODEL_NUMBER"]);
                    model.Query.PLAN_BUMON_CODE = StringUtil.ToFormVal(dt.Rows[0]["PLAN_BUMON_CODE"]);
                    model.Query.PLAN_BUMON_NAME = StringUtil.ToFormVal(dt.Rows[0]["PLAN_BUMON_NAME"]);
                    model.Query.BUMON_CODE = StringUtil.ToFormVal(dt.Rows[0]["BUMON_CODE"]);
                    model.Query.BUMON_NAME = StringUtil.ToFormVal(dt.Rows[0]["BUMON_NAME"]);
                    model.Query.OFFICE_CODE = StringUtil.ToFormVal(dt.Rows[0]["OFFICE_CODE"]);
                    model.Query.AMOUNT = StringUtil.ToFormVal(dt.Rows[0]["AMOUNT"]);
                    model.Query.SUBSIDY_CODE = StringUtil.ToFormVal(dt.Rows[0]["SUBSIDY_CODE"]);
                    model.Query.REMARKS = StringUtil.ToFormVal(dt.Rows[0]["REMARKS"]);
                    model.Query.REPAY_EXPECTED_DATE = StringUtil.ToDateStr(dt.Rows[0]["REPAY_EXPECTED_DATE"], SystemConst.MS_FORMAT.DATE);
                    model.Query.REPAY_DATE = StringUtil.ToDateStr(dt.Rows[0]["REPAY_DATE"], SystemConst.MS_FORMAT.DATE);
                    model.Query.LARGE_CLASS_CODE = StringUtil.ToFormVal(dt.Rows[0]["LARGE_CLASS_CODE"]);
                    model.Query.MIDDLE_CLASS_CODE = StringUtil.ToFormVal(dt.Rows[0]["MIDDLE_CLASS_CODE"]);
                    model.Query.SMALL_CLASS_CODE = StringUtil.ToFormVal(dt.Rows[0]["SMALL_CLASS_CODE"]);
                    model.Query.ASSETS_USE_DTL_CODE = StringUtil.ToFormVal(dt.Rows[0]["ASSETS_USE_DTL_CODE"]);
                    model.Query.ASSETS_ACCOUNT_CODE = StringUtil.ToFormVal(dt.Rows[0]["ASSETS_ACCOUNT_CODE"]);
                    model.Query.MAIN_VENDOR_CODE = StringUtil.ToFormVal(dt.Rows[0]["MAIN_VENDOR_CODE"]);
                    model.Query.REFLECTED = StringUtil.ToFormVal(dt.Rows[0]["REFLECTED"]) == string.Empty ? false : true;
                    model.Query.LOAD_LOCK_DATE = StringUtil.ToDateStr(dt.Rows[0]["LOCK_DATE"], SystemConst.MS_FORMAT.LOCK_DATE);
                    model.Query.LOAD_LOCK_TIME = StringUtil.ToFormVal(dt.Rows[0]["LOCK_TIME"]);
                    // 名称取得
                    model.Query.OFFICE_NAME = st.GetDivDtlNoName(SystemConst.DIV_NO.OFFICE, model.Query.OFFICE_CODE);
                    model.Query.SUBSIDY_NAME = st.GetDivDtlNoName(SystemConst.DIV_NO.SUBSIDY, model.Query.SUBSIDY_CODE);
                    model.Query.LARGE_CLASS_NAME = st.GetDivDtlNoName(SystemConst.DIV_NO.LARGE_CLASS_CODE, model.Query.LARGE_CLASS_CODE);
                    model.Query.MIDDLE_CLASS_NAME = st.GetMiddleClassName(model.Query.LARGE_CLASS_CODE, model.Query.MIDDLE_CLASS_CODE);
                    model.Query.SMALL_CLASS_NAME = st.GetSmallClassName(model.Query.LARGE_CLASS_CODE, model.Query.MIDDLE_CLASS_CODE, model.Query.SMALL_CLASS_CODE);
                    model.Query.ASSETS_USE_DTL_NAME = st.GetAssetsUseDtlName(model.Query.LARGE_CLASS_CODE, model.Query.MIDDLE_CLASS_CODE, model.Query.SMALL_CLASS_CODE, model.Query.ASSETS_USE_DTL_CODE);
                    model.Query.ASSETS_ACCOUNT_NAME = GetAssetsAccountName(model.Query.ASSETS_ACCOUNT_CODE);
                    model.Query.MAIN_VENDOR_NAME = st.GetVendorName(model.Query.MAIN_VENDOR_CODE);
                    // 修正前退避
                    model.Query.LOAD_PLAN_BUMON_CODE = model.Query.PLAN_BUMON_CODE;
                    model.Query.LOAD_PLAN_BUMON_NAME = model.Query.PLAN_BUMON_NAME;
                    model.Query.LOAD_BUMON_CODE = model.Query.BUMON_CODE;
                    model.Query.LOAD_BUMON_NAME = model.Query.BUMON_NAME;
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
        /// 予算単位名を返します
        /// </summary>
        /// <param name="budget">予算単位</param>
        /// <param name="selKb">絞り込み区分</param>
        /// <returns>予算単位名</returns>
        public ActionResult GetBudgetName(string budget, string selKb)
        {
            string bName = string.Empty;
            L0406Transaction st = new L0406Transaction(this.Dao);
            if (!Request.IsAjaxRequest())
                return new EmptyResult();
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
        public ActionResult GetSubjectName(string approval_no, string approval_bno)
        {
            if (!Request.IsAjaxRequest()) return new EmptyResult();
            L0406Transaction st = new L0406Transaction(this.Dao);
            string subjectName = st.GetSubjectName(approval_no, approval_bno);
            return Json(new { name = subjectName });
        }

        /// <summary>
        /// 固定資産勘定科目を返します
        /// </summary>
        /// <param name="largeClassCode">用途種類大分類コード</param>
        /// <param name="middleClassCode">用途種類中分類コード</param>
        /// <returns>固定資産勘定科目コードと名称</returns>
        public ActionResult GetAssetsAccount(string largeClassCode, string middleClassCode)
        {
            if (!Request.IsAjaxRequest()) return new EmptyResult();
            L0406Transaction st = new L0406Transaction(this.Dao);
            L0406Model.L0406Query query = new L0406Model.L0406Query();
            query.LARGE_CLASS_CODE = largeClassCode;
            query.MIDDLE_CLASS_CODE = middleClassCode;
            CodeNameModel cnm = st.GetAssetsAccount(largeClassCode, middleClassCode);
            return Json(new { code = cnm.Code, name = cnm.Name });
        }

        /// <summary>
        /// 区分明細マスタの区分明細名を返します
        /// </summary>
        /// <param name="divNo">区分コード</param>
        /// <param name="divDtlNo">区分明細コード</param>
        /// <returns>区分明細名</returns>
        public ActionResult GetDivDtlNoName(string divNo, string divDtlNo)
        {
            if (!Request.IsAjaxRequest()) return new EmptyResult();
            L0406Transaction st = new L0406Transaction(this.Dao);
            string divDtlNoName = st.GetDivDtlNoName(divNo, divDtlNo);
            return Json(new { name = divDtlNoName });
        }

        /// <summary>
        /// 登録
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Register(L0406Model model)
        {
            LogUtil.MethodStart();
            try
            {
                L0406Transaction st = new L0406Transaction(this.Dao);
                // 登録に必要な情報を設定
                setBasicInfo(model);
                // 入力チェック
                if (CheckForRegister(model))
                {
                    model.Query.UPDATE_ID = Session.GetUser().UserUid;
                    st.Register(model);
                    MessageModel msg = null;
                    if (model.Query.UpdateCount == 1)
                        // 正常終了
                        msg = st.GetMessage(SystemConst.MESSAGE_ID.I0062, model.Query.UpdateCount.ToString());
                    else
                        // 楽観的排他制御エラー
                        msg = st.GetMessage(SystemConst.MESSAGE_ID.W0130);
                    ViewData.SetOnLoadMessage(msg);
                    // 再検索
                    Search(model);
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
        /// 登録に必要な情報をセットします
        /// </summary>
        /// <param name="model"></param>
        private void setBasicInfo(L0406Model model)
        {
            // 管理者権限
            if (Session[SystemConst.SESSION_KEY.IS_ADM] != null)
                model.Query.IsAdmin = Session.GetAdminAuth();
            // 更新可能予算単位
            if (Session[SystemConst.SESSION_KEY.UPD_BUDGET] != null)
                model.Query.UpdBudget = (string[])Session[SystemConst.SESSION_KEY.UPD_BUDGET];
            // 更新可能発注予算単位
            if (Session[SystemConst.SESSION_KEY.UPD_ISSUE_BUDGET] != null)
                model.Query.UpdIssueBudget = (string[])Session[SystemConst.SESSION_KEY.UPD_ISSUE_BUDGET];
        }

        /// <summary>
        /// 登録時の入力チェック
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>入力エラー無しならTRUE</returns>
        public bool CheckForRegister(L0406Model model)
        {
            LogUtil.MethodStart();
            L0406Transaction st = new L0406Transaction(this.Dao);
            // 必須チェック
            if (string.IsNullOrWhiteSpace(model.Query.APPROVAL_NO))
                SetError("Query.APPROVAL_NO", SystemConst.MESSAGE_ID.W1104, "稟議決裁番号");
            if (string.IsNullOrWhiteSpace(model.Query.APPROVAL_BNO))
                SetError("Query.APPROVAL_BNO", SystemConst.MESSAGE_ID.W1104, "稟議枝番");
            if (string.IsNullOrWhiteSpace(model.Query.ASSETS_NAME))
                SetError("Query.ASSETS_NAME", SystemConst.MESSAGE_ID.W1104, "固定資産名");
            if (string.IsNullOrWhiteSpace(model.Query.ASSETS_SHORT_NAME))
                SetError("Query.ASSETS_SHORT_NAME", SystemConst.MESSAGE_ID.W1104, "固定資産短名");
            if (string.IsNullOrWhiteSpace(model.Query.PLAN_BUMON_CODE))
                SetError("Query.PLAN_BUMON_CODE", SystemConst.MESSAGE_ID.W1104, "計画部門");
            // バイト数チェック
            if (ValidateUtil.LenB(model.Query.APPROVAL_NO) > 7) SetError("Query.APPROVAL_NO", SystemConst.MESSAGE_ID.W1102, "稟議決裁番号", "7");
            if (ValidateUtil.LenB(model.Query.APPROVAL_BNO) > 3) SetError("Query.APPROVAL_BNO", SystemConst.MESSAGE_ID.W1102, "稟議枝番", "3");
            if (ValidateUtil.LenB(model.Query.ASSETS_NAME) > 48) SetError("Query.ASSETS_NAME", SystemConst.MESSAGE_ID.W1102, "固定資産名", "48");
            if (ValidateUtil.LenB(model.Query.ASSETS_SHORT_NAME) > 24) SetError("Query.ASSETS_SHORT_NAME", SystemConst.MESSAGE_ID.W1102, "固定資産短名", "24");
            if (ValidateUtil.LenB(model.Query.MODEL_NUMBER) > 12) SetError("Query.MODEL_NUMBER", SystemConst.MESSAGE_ID.W1102, "機番", "12");
            if (ValidateUtil.LenB(model.Query.PLAN_BUMON_CODE) > 5) SetError("Query.PLAN_BUMON_CODE", SystemConst.MESSAGE_ID.W1102, "計画部門", "5");
            if (ValidateUtil.LenB(model.Query.BUMON_CODE) > 5) SetError("Query.BUMON_CODE", SystemConst.MESSAGE_ID.W1102, "管理部門", "5");
            if (ValidateUtil.LenB(model.Query.OFFICE_CODE) > 5) SetError("Query.OFFICE_CODE", SystemConst.MESSAGE_ID.W1102, "事業所", "5");
            if (ValidateUtil.LenB(model.Query.SUBSIDY_CODE) > 8) SetError("Query.SUBSIDY_CODE", SystemConst.MESSAGE_ID.W1102, "補助金区分", "8");
            if (ValidateUtil.LenB(model.Query.REMARKS) > 50) SetError("Query.REMARKS", SystemConst.MESSAGE_ID.W1102, "備考", "50");
            if (ValidateUtil.LenB(model.Query.LARGE_CLASS_CODE) > 2) SetError("Query.LARGE_CLASS_CODE", SystemConst.MESSAGE_ID.W1102, "用途種類大分類", "2");
            if (ValidateUtil.LenB(model.Query.MIDDLE_CLASS_CODE) > 4) SetError("Query.MIDDLE_CLASS_CODE", SystemConst.MESSAGE_ID.W1102, "用途種類中分類", "4");
            if (ValidateUtil.LenB(model.Query.SMALL_CLASS_CODE) > 6) SetError("Query.SMALL_CLASS_CODE", SystemConst.MESSAGE_ID.W1102, "用途種類小分類", "6");
            if (ValidateUtil.LenB(model.Query.ASSETS_USE_DTL_CODE) > 4) SetError("Query.ASSETS_USE_DTL_CODE", SystemConst.MESSAGE_ID.W1102, "用途内訳", "4");
            if (ValidateUtil.LenB(model.Query.MAIN_VENDOR_CODE) > 10) SetError("Query.MAIN_VENDOR_CODE", SystemConst.MESSAGE_ID.W1102, "代表取引先", "10");
            // 日付チェック
            DateTime workDtm;
            if (!string.IsNullOrEmpty(model.Query.REPAY_EXPECTED_DATE) && !DateTime.TryParseExact(model.Query.REPAY_EXPECTED_DATE, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workDtm))
                SetError("Query.REPAY_EXPECTED_DATE", SystemConst.MESSAGE_ID.W1129, "償却開始予定日");
            if (!string.IsNullOrEmpty(model.Query.REPAY_DATE) && !DateTime.TryParseExact(model.Query.REPAY_DATE, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workDtm))
                SetError("Query.REPAY_DATE", SystemConst.MESSAGE_ID.W1129, "償却開始日");
            if (string.IsNullOrWhiteSpace(model.Query.SUBJECT_NAME))
            {
                SetError("Query.APPROVAL_NO", SystemConst.MESSAGE_ID.W1103, "稟議決裁番号");
                SetError("Query.APPROVAL_BNO", SystemConst.MESSAGE_ID.W1103, "稟議枝番");
            }
            if (string.IsNullOrWhiteSpace(model.Query.PLAN_BUMON_NAME))
                SetError("Query.PLAN_BUMON_CODE", SystemConst.MESSAGE_ID.W1103, "計画部門");
            // 任意項目の存在チェック
            if (!string.IsNullOrWhiteSpace(model.Query.BUMON_CODE) && string.IsNullOrWhiteSpace(model.Query.BUMON_NAME))
                SetError("Query.BUMON_CODE", SystemConst.MESSAGE_ID.W1103, "管理部門");
            if (!string.IsNullOrWhiteSpace(model.Query.OFFICE_CODE) && string.IsNullOrWhiteSpace(model.Query.OFFICE_NAME))
                SetError("Query.OFFICE_CODE", SystemConst.MESSAGE_ID.W1103, "事業所");
            if (!string.IsNullOrWhiteSpace(model.Query.SUBSIDY_CODE) && string.IsNullOrWhiteSpace(model.Query.SUBSIDY_NAME))
                SetError("Query.SUBSIDY_CODE", SystemConst.MESSAGE_ID.W1103, "補助金区分");
            if (!string.IsNullOrWhiteSpace(model.Query.LARGE_CLASS_CODE) && string.IsNullOrWhiteSpace(model.Query.LARGE_CLASS_NAME))
                SetError("Query.LARGE_CLASS_CODE", SystemConst.MESSAGE_ID.W1103, "用途種類大分類");
            if (!string.IsNullOrWhiteSpace(model.Query.MIDDLE_CLASS_CODE) && string.IsNullOrWhiteSpace(model.Query.MIDDLE_CLASS_NAME))
                SetError("Query.MIDDLE_CLASS_CODE", SystemConst.MESSAGE_ID.W1103, "用途種類中分類");
            if (!string.IsNullOrWhiteSpace(model.Query.SMALL_CLASS_CODE) && string.IsNullOrWhiteSpace(model.Query.SMALL_CLASS_NAME))
                SetError("Query.SMALL_CLASS_CODE", SystemConst.MESSAGE_ID.W1103, "用途種類小分類");
            if (!string.IsNullOrWhiteSpace(model.Query.ASSETS_USE_DTL_CODE) && string.IsNullOrWhiteSpace(model.Query.ASSETS_USE_DTL_NAME))
                SetError("Query.ASSETS_USE_DTL_CODE", SystemConst.MESSAGE_ID.W1103, "用途内訳");
            if (!string.IsNullOrWhiteSpace(model.Query.ASSETS_ACCOUNT_CODE) && string.IsNullOrWhiteSpace(model.Query.ASSETS_ACCOUNT_CODE))
            {
                SetError("Query.LARGE_CLASS_CODE", SystemConst.MESSAGE_ID.W1103, "固定資産勘定科目");
                SetError("Query.MIDDLE_CLASS_CODE", SystemConst.MESSAGE_ID.W1103, "固定資産勘定科目");
            }
            if (!string.IsNullOrWhiteSpace(model.Query.MAIN_VENDOR_CODE) && string.IsNullOrWhiteSpace(model.Query.MAIN_VENDOR_NAME))
                SetError("Query.MAIN_VENDOR_CODE", SystemConst.MESSAGE_ID.W1103, "代表取引先");
            // 管理者は常に更新可能
            if (!model.Query.IsAdmin)
            {
                bool planOk = true;
                bool bumonOk = true;
                // 更新予算単位以外の計画部門を指定していないかチェック ※管理者権限の場合はチェックしない
                if (!string.IsNullOrWhiteSpace(model.Query.PLAN_BUMON_CODE) && (!string.IsNullOrWhiteSpace(model.Query.PLAN_BUMON_NAME)))
                {
                    var budget = model.Query.UpdBudget.FirstOrDefault(b => b == model.Query.PLAN_BUMON_CODE);
                    if (budget == null) planOk = false;
                }
                // 更新予算単位以外の管理部門を指定していないかチェック ※管理者権限の場合はチェックしない
                if (!string.IsNullOrWhiteSpace(model.Query.BUMON_CODE) && (!string.IsNullOrWhiteSpace(model.Query.BUMON_NAME)))
                {
                    var budget = model.Query.UpdIssueBudget.FirstOrDefault(b => b == model.Query.BUMON_CODE);
                    if (budget == null) bumonOk = false;
                }
                // 計画部門と管理部門どちらも更新不可の場合
                if (!planOk && !bumonOk)
                {
                    SetError("Query.PLAN_BUMON_CODE", SystemConst.MESSAGE_ID.W1139, "指定されている計画部門");
                    SetError("Query.BUMON_CODE", SystemConst.MESSAGE_ID.W1139, "指定されている管理部門");
                }
            }
            // 入力エラーがある場合
            if (errorModels.MsgInfo.Count > 0)
            {
                errorModels.MsgKbn = MsgType.E.ToString();
                SaveError();
                return false;
            }
            return true;
        }

        /// <summary>
        /// 用途種類中分類のコンボ用リストを返します
        /// </summary>
        /// <param name="largeClassCode">用途種類大分類コード</param>
        /// <returns>用途種類中分類のコンボ用リスト</returns>
        public ActionResult GetMiddleClassList(string largeClassCode)
        {
            L0406Transaction st = new L0406Transaction(this.Dao);
            ViewData.AddCodeMaster(st.GetMiddleClassList(largeClassCode));
            CodeMasterModel model = st.GetMiddleClassList(largeClassCode);
            return Json(new { list = model.ToNameBoxList() });
        }

        /// <summary>
        /// 用途種類小分類のコンボ用リストを返します
        /// </summary>
        /// <param name="largeClassCode">用途種類大分類コード</param>
        /// <param name="middleClassCode">用途種類中分類コード</param>
        /// <returns>用途種類小分類のコンボ用リスト</returns>
        public ActionResult GetSmallClassList(string largeClassCode, string middleClassCode)
        {
            L0406Transaction st = new L0406Transaction(this.Dao);
            CodeMasterModel model = st.GetSmallClassList(largeClassCode, middleClassCode);
            return Json(new { list = model.ToNameBoxList() });
        }

        /// <summary>
        /// 用途内訳のコンボ用リストを返します
        /// </summary>
        /// <param name="largeClassCode">用途種類大分類コード</param>
        /// <param name="middleClassCode">用途種類中分類コード</param>
        /// <param name="smallClassCode">用途種類小分類コード</param>
        /// <returns>用途内訳のコンボ用リスト</returns>
        public ActionResult GetAssetsUseDtlList(string largeClassCode, string middleClassCode, string smallClassCode)
        {
            L0406Transaction st = new L0406Transaction(this.Dao);
            CodeMasterModel model = st.GetAssetsUseDtlList(largeClassCode, middleClassCode, smallClassCode);
            return Json(new { list = model.ToNameBoxList() });
        }

        /// <summary>
        /// 用途種類中分類名称を返します
        /// </summary>
        /// <param name="largeClassCode">用途種類大分類コード</param>
        /// <param name="middleClassCode">用途種類中分類コード</param>
        /// <returns>用途種類中分類名称</returns>
        public ActionResult GetMiddleClassName(string largeClassCode, string middleClassCode)
        {
            L0406Transaction st = new L0406Transaction(this.Dao);
            string mName = st.GetMiddleClassName(largeClassCode, middleClassCode);
            return Json(new { name = mName });
        }

        /// <summary>
        /// 用途種類小分類名称を返します
        /// </summary>
        /// <param name="largeClassCode">用途種類大分類コード</param>
        /// <param name="middleClassCode">用途種類中分類コード</param>
        /// <param name="smallClassCode">用途種類小分類コード</param>
        /// <returns>用途種類小分類名称</returns>
        public ActionResult GetSmallClassName(string largeClassCode, string middleClassCode, string smallClassCode)
        {
            L0406Transaction st = new L0406Transaction(this.Dao);
            string sName = st.GetSmallClassName(largeClassCode, middleClassCode, smallClassCode);
            return Json(new { name = sName });
        }

        /// <summary>
        /// 用途内訳名称を返します
        /// </summary>
        /// <param name="largeClassCode">用途種類大分類コード</param>
        /// <param name="middleClassCode">用途種類中分類コード</param>
        /// <param name="smallClassCode">用途種類小分類コード</param>
        /// <param name="assetsUseDtlCode">用途内訳コード</param>
        /// <returns>用途内訳名称</returns>
        public ActionResult GetAssetsUseDtlName(string largeClassCode, string middleClassCode, string smallClassCode, string assetsUseDtlCode)
        {
            L0406Transaction st = new L0406Transaction(this.Dao);
            string uName = st.GetAssetsUseDtlName(largeClassCode, middleClassCode, smallClassCode, assetsUseDtlCode);
            return Json(new { name = uName });
        }

        /// <summary>
        /// 固定資産勘定科目名称を返します
        /// </summary>
        /// <param name="assetsAccountCode">固定資産勘定科目コード</param>
        /// <returns>固定資産勘定科目名称</returns>
        public string GetAssetsAccountName(string assetsAccountCode)
        {
            L0406Transaction st = new L0406Transaction(this.Dao);
            string name = st.GetDivDtlNoName(SystemConst.DIV_NO.ASSETS_ACCOUNT, assetsAccountCode);
            return name;
        }

        /// <summary>
        /// 仕入先名称を返します
        /// </summary>
        /// <param name="vendor">仕入先コード</param>
        /// <returns>仕入先名称</returns>
        public ActionResult GetVendorName(string vendor)
        {
            L0406Transaction st = new L0406Transaction(this.Dao);
            string vName = st.GetVendorName(vendor);
            return Json(new { name = vName });
        }

        #endregion

    }
}