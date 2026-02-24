using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Models;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using Pevewap.Web.Transaction;
using System;
using System.Collections.Generic;
using System.Data;
using System.IO;
using System.Linq;
using System.Web;
using System.Web.Mvc;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// 事業計画メンテナンス画面
    /// </summary>
    public class L0102Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <remarks>パラメータは事業計画番号（BUSINESS_PLAN_NO）、比較計画年月(COMPARE_PLAN_YM)、年度を上下そろえるかどうか(ARRANGE_FLAG)を受け付けます。</remarks>
        /// <returns>ActionResult</returns>
        public ActionResult Load(L0102Model model, [Bind(Include = "BUSINESS_PLAN_NO, COMPARE_PLAN_YM, ARRANGE_FLAG, BUDGET_UM, PROJECT_CODE")] L0102Model.L0102Query param)
        {
            LogUtil.MethodStart();
            try
            {
                //前回の検索条件に戻す。
                var query = Session.GetHistory().Recovery(model.ScreenId);
                if (query != null)
                {
                    model.Query = (L0102Model.L0102Query)query;
                    // ファイル選択は必ず初期化する。
                    model.Query.FILE_NAME = string.Empty;
                    if (Session[SystemConst.SESSION_KEY.L0102_LIST] != null)
                        model.TotalAmountList = (List<L0102Model.L0102TotalAmount>)Session[SystemConst.SESSION_KEY.L0102_LIST];
                    if (Session[SystemConst.SESSION_KEY.L0102_MONTHLY_LIST] != null)
                    {
                        //前回の検索結果を復元する。
                        model.GridEdit = (List<L0102Model.L0102GridEdit>)Session[SystemConst.SESSION_KEY.L0102_MONTHLY_LIST];
                        model.Query.MONTHLY_AMOUNT_DATATABLE = L0102Transaction.ConvertToDataTable<List<L0102Model.L0102GridEdit>>(model.GridEdit);
                    }
                    // 他の画面からの遷移
                    if (string.IsNullOrEmpty(Request.QueryString.ToString()))
                        //初期表示以外の場合はモデルをそのまま返す。
                        return View("Index", model);
                    else
                    {
                        if (!string.IsNullOrWhiteSpace(param.BUDGET_UM)) model.Query.BUDGET_UM = param.BUDGET_UM;
                        if (!string.IsNullOrWhiteSpace(param.PROJECT_CODE)) model.Query.PROJECT_CODE = param.PROJECT_CODE;
                        return View("Index", model);
                    }
                }
                else
                {
                    model.Query = param;
                    // 事業計画番号がパラメータで渡された場合、編集モードで遷移したとする。
                    // 事業計画番号がnullの場合、新規モードで遷移したとする。
                    if (!string.IsNullOrWhiteSpace(param.BUSINESS_PLAN_NO))
                        return this.Search(model);
                    else
                        return this.Create(model);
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
        public ActionResult Clear(L0102Model model, L0102Model.L0102Query param = null)
        {
            LogUtil.MethodStart();
            try
            {
                L0102Transaction st = new L0102Transaction(this.Dao);
                model.Query = new L0102Model.L0102Query();
                //タイムスタンプの初期値を設定する。
                model.Query.TimeStamp = st.GetSysdate();
                // システム日付をモデルにセット
                model.Query.SYSTEM_DATE = st.GetSysdate();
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
                //検索条件を履歴に退避する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                Session[SystemConst.SESSION_KEY.L0102_LIST] = model.TotalAmountList;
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
        /// キャンセル
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Cancel(L0102Model model)
        {
            return Back(model);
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
                L0102Model model = new L0102Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null) model = result.Model as L0102Model;
                }
                //セッション情報を取得
                bool adminAuth = Session.GetAdminAuth();
                // トランザクション
                L0102Transaction st = new L0102Transaction(this.Dao);
                //全て選択を表示する。
                model.Query.VisibleSelectAll = true;
                //プロジェクトコード
                ViewData.AddCodeMaster(st.GetProjectName());
                // 企画区分
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.PLAN_KB));
                // 投資区分
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.INVEST_KB));
                // 部門
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.DEPARTMENT));
                // 事業計画種別
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.BUSINESS_PLAN_TYPE));
                // 投資目的大分類
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.INVEST_PURPOSE_L));
                // 投資目的小分類
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.INVEST_PURPOSE_S));
                var topMenu = ViewData.GetTopMenu();
                if (topMenu != null)
                {
                    bool isRegisterBtn = false;
                    bool isCloseBtn = false;
                    bool isDeleteBtn = false;
                    if (!model.Query.IS_COMP)
                    {
                        if (adminAuth)
                            isRegisterBtn = true;
                        else if (model.Query.IS_CREATE_MODE)
                            isRegisterBtn = true;
                        else if (model.Query.STATUS == SystemConst.STATUS.MODYFING)
                            isRegisterBtn = true;
                    }
                    if (!model.Query.IS_COMP && !model.Query.IS_CREATE_MODE)
                    {
                        isCloseBtn = true;
                        isDeleteBtn = true;
                    }
                    topMenu.AddBumonButton("Register", SystemConst.HEADER_BUTTON.REGIST, !isRegisterBtn);
                    topMenu.AddBumonButton("Clear", SystemConst.HEADER_BUTTON.CLEAR);
                    topMenu.AddBumonButton("Close", SystemConst.HEADER_BUTTON.CLOSE, !isCloseBtn);
                    topMenu.AddBumonButton("Delete", SystemConst.HEADER_BUTTON.DELETE, !isDeleteBtn);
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
        /// 検索
        /// </summary>
        /// <param name="model"></param>
        /// <returns>ActionResult</returns>
        public ActionResult Search(L0102Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // 必要なセッション情報をモデルにセット
                this.SetQuerySessionInfo(model);
                L0102Transaction st = new L0102Transaction(this.Dao);
                //タイムスタンプの初期値を設定する。
                model.Query.TimeStamp = st.GetSysdate();
                // システム日付をモデルにセット
                model.Query.SYSTEM_DATE = st.GetSysdate();
                st.Search(model);
                st.SelectTotalAmountInfo(model);
                st.SelectMonthlyAmountList(model);
                // 終了日を待避
                model.Query.DEFAULT_PERIOD_END = model.Query.PERIOD_END;
                // バックアップ
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                Session[SystemConst.SESSION_KEY.L0102_LIST] = model.TotalAmountList;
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
        /// 新規作成
        /// </summary>
        /// <param name="model"></param>
        /// <returns>ActionResult</returns>
        public ActionResult Create(L0102Model model)
        {
            LogUtil.MethodStart();
            try
            {
                model.Query = new L0102Model.L0102Query();
                // 必要なセッション情報をモデルにセット
                this.SetQuerySessionInfo(model);
                // 集計表をブランクで作成
                model.TotalAmountList = new List<L0102Model.L0102TotalAmount>();
                Enumerable.Range(1, 5).ToList()
                    .ForEach(i => model.TotalAmountList.Add(new L0102Model.L0102TotalAmount()
                    {
                        ROWNUM = i.ToString(),
                        REC_NO = i.ToString(),
                        BUSINESS_PLAN_SUM = "0",
                        INTERNAL_EXPENSES = "0",
                        PAST_PLAN_SUM = "0",
                        PREV_PLAN_SUM = "0",
                        CURR_PLAN_SUM = "0",
                        NEXT_PLAN_SUM = "0",
                        NEX2_PLAN_SUM = "0"
                    }));
                // 月別比較表をブランクで作成
                DataTable dt = new DataTable();
                var columns = model.MonthlyAmountList.GetColumnList();
                columns.ForEach(col => dt.Columns.Add(col.Name));
                for (int row = 1; row <= 5; row++)
                {
                    DataRow dr = dt.NewRow();
                    foreach (var col in columns)
                        if (col.Name == "ROWNUM" || col.Name == "REC_NO")
                            dr[col.Name] = row.ToString();
                        else
                        {
                            if (col.Type == ResultColumn.TYPE.CURRENCY)
                                dr[col.Name] = "0";
                            // 「実績」と「現在計画と実績との差異」の内経費はブランク
                            if ((row == 4 || row == 5) && (col.Name == model.MonthlyAmountList.INTERNAL_EXPENSES.Name))
                                dr[col.Name] = string.Empty;
                        }
                    dt.Rows.Add(dr);
                }
                model.Query.MONTHLY_AMOUNT_DATATABLE = dt;
                // データを編集
                L0102Transaction.ConvertValueForView(model);
                L0102Transaction.EditTotalAmountInfo(dt);
                // システム日付をモデルにセット
                L0102Transaction st = new L0102Transaction(this.Dao);
                model.Query.SYSTEM_DATE = st.GetSysdate();
                //タイムスタンプの初期値を設定する。
                model.Query.TimeStamp = st.GetSysdate();
                // バックアップ
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                Session[SystemConst.SESSION_KEY.L0102_LIST] = model.TotalAmountList;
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
        /// リロード
        /// </summary>
        /// <param name="model"></param>
        /// <returns>ActionResult</returns>
        public ActionResult ReLoad(L0102Model model)
        {
            LogUtil.MethodStart();
            try
            {
                CheckForPeriodApply(model);
                var query = Session.GetHistory().Recovery(model.ScreenId);
                if (query != null)
                    model.Query.MONTHLY_AMOUNT_DATATABLE = ((L0102Model.L0102Query)query).MONTHLY_AMOUNT_DATATABLE;
                this.SetQuerySessionInfo(model);
                // ファイル選択は必ず初期化する。
                model.Query.FILE_NAME = string.Empty;
                if (Session[SystemConst.SESSION_KEY.L0102_LIST] != null)
                    model.TotalAmountList = (List<L0102Model.L0102TotalAmount>)Session[SystemConst.SESSION_KEY.L0102_LIST];
                // 集計表を再計算する。
                int[] inputCols = model.Query.INPUT_COL_NO;
                // 17列(開始列)から3年分ループ
                foreach (int i in Enumerable.Range(17, 36))
                    if (!inputCols.Contains(i))
                    {
                        // ※0行目は当初計画
                        model.Query.MONTHLY_AMOUNT_DATATABLE.Rows[0][i] = 0;
                        // ※2行目は現在計画
                        model.Query.MONTHLY_AMOUNT_DATATABLE.Rows[2][i] = 0;
                        int actVal = 0;
                        if (!string.IsNullOrWhiteSpace(model.Query.MONTHLY_AMOUNT_DATATABLE.Rows[3][i].ToString()))
                            actVal = int.Parse(model.Query.MONTHLY_AMOUNT_DATATABLE.Rows[3][i].ToString());
                        // ※4行目は現在計画と実績との差異
                        model.Query.MONTHLY_AMOUNT_DATATABLE.Rows[4][i] = actVal - 0;
                    }
                // 現在計画の合計
                long sumPast = 0;
                long sumPrev = 0;
                long sumCurrnt = 0;
                long sumNext = 0;
                long sumNex2 = 0;
                sumPast = StringUtil.ToLong(model.TotalAmountList[2].PAST_PLAN_SUM.ToString());
                Enumerable.Range(5, 12).ToList().ForEach(i => sumPrev += StringUtil.ToLong(model.Query.MONTHLY_AMOUNT_DATATABLE.Rows[2][i].ToString()));
                Enumerable.Range(17, 12).ToList().ForEach(i => sumCurrnt += StringUtil.ToLong(model.Query.MONTHLY_AMOUNT_DATATABLE.Rows[2][i].ToString()));
                Enumerable.Range(29, 12).ToList().ForEach(i => sumNext += StringUtil.ToLong(model.Query.MONTHLY_AMOUNT_DATATABLE.Rows[2][i].ToString()));
                Enumerable.Range(41, 12).ToList().ForEach(i => sumNex2 += StringUtil.ToLong(model.Query.MONTHLY_AMOUNT_DATATABLE.Rows[2][i].ToString()));
                // 当初計画の合計
                long sumFirstPast = 0;
                long sumFirstPrev = 0;
                long sumFirstCurrnt = 0;
                long sumFirstNext = 0;
                long sumFirstNex2 = 0;
                sumFirstPast = StringUtil.ToLong(model.TotalAmountList[0].PAST_PLAN_SUM.ToString());
                Enumerable.Range(5, 12).ToList().ForEach(i => sumFirstPrev += StringUtil.ToLong(model.Query.MONTHLY_AMOUNT_DATATABLE.Rows[0][i].ToString()));
                Enumerable.Range(17, 12).ToList().ForEach(i => sumFirstCurrnt += StringUtil.ToLong(model.Query.MONTHLY_AMOUNT_DATATABLE.Rows[0][i].ToString()));
                Enumerable.Range(29, 12).ToList().ForEach(i => sumFirstNext += StringUtil.ToLong(model.Query.MONTHLY_AMOUNT_DATATABLE.Rows[0][i].ToString()));
                Enumerable.Range(41, 12).ToList().ForEach(i => sumFirstNex2 += StringUtil.ToLong(model.Query.MONTHLY_AMOUNT_DATATABLE.Rows[0][i].ToString()));
                // 月別比較表を再計算する。
                // 当初計画-全体枠
                model.TotalAmountList[0].BUSINESS_PLAN_SUM = (sumFirstPast + sumFirstPrev + sumFirstCurrnt + sumFirstNext + sumFirstNex2).ToString("#,0");
                // 当初計画-前年
                model.TotalAmountList[0].PREV_PLAN_SUM = sumFirstPrev.ToString("#,0");
                // 当初計画-当年
                model.TotalAmountList[0].CURR_PLAN_SUM = sumFirstCurrnt.ToString("#,0");
                // 当初計画-翌年
                model.TotalAmountList[0].NEXT_PLAN_SUM = sumFirstNext.ToString("#,0");
                // 当初計画-翌々年
                model.TotalAmountList[0].NEX2_PLAN_SUM = sumFirstNex2.ToString("#,0");
                // 現在計画-全体枠
                model.TotalAmountList[2].BUSINESS_PLAN_SUM = (sumPast + sumPrev + sumCurrnt + sumNext + sumNex2).ToString("#,0");
                // 現在計画-前年
                model.TotalAmountList[2].PREV_PLAN_SUM = sumPrev.ToString("#,0");
                // 現在計画-当年
                model.TotalAmountList[2].CURR_PLAN_SUM = sumCurrnt.ToString("#,0");
                // 現在計画-翌年
                model.TotalAmountList[2].NEXT_PLAN_SUM = sumNext.ToString("#,0");
                // 現在計画-翌々年
                model.TotalAmountList[2].NEX2_PLAN_SUM = sumNex2.ToString("#,0");
                // 現在計画と実績との差異
                model.TotalAmountList[4].BUSINESS_PLAN_SUM = ((sumPast + sumPrev + sumCurrnt + sumNext + sumNex2) - StringUtil.ToLong(model.TotalAmountList[3].BUSINESS_PLAN_SUM.ToString())).ToString("#,0");
                model.TotalAmountList[4].PREV_PLAN_SUM = (sumPrev - StringUtil.ToLong(model.TotalAmountList[3].PREV_PLAN_SUM.ToString())).ToString("#,0");
                model.TotalAmountList[4].CURR_PLAN_SUM = (sumCurrnt - StringUtil.ToLong(model.TotalAmountList[3].CURR_PLAN_SUM.ToString())).ToString("#,0");
                model.TotalAmountList[4].NEXT_PLAN_SUM = (sumNext - StringUtil.ToLong(model.TotalAmountList[3].NEXT_PLAN_SUM.ToString())).ToString("#,0");
                model.TotalAmountList[4].NEX2_PLAN_SUM = (sumNex2 - StringUtil.ToLong(model.TotalAmountList[3].NEXT_PLAN_SUM.ToString())).ToString("#,0");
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
        /// 検索条件に必要なセッション情報をセット
        /// </summary>
        private void SetQuerySessionInfo(L0102Model model)
        {
            //セッション情報をモデルに設定
            if (Session.GetBatch().CurrentYear != null)
                model.Query.CurrentYear = Session.GetBatch().CurrentYear;
            if (Session.GetBatch().CurrentYearMonth != null)
                model.Query.CurrentYearMonth = Session.GetBatch().CurrentYearMonth;
            if (Session.GetCycle() != null)
                model.Query.Cycle = Session.GetCycle();
            model.Query.AdminAuth = Session.GetAdminAuth();
            if (Session[SystemConst.SESSION_KEY.UPD_BUDGET] != null)
                model.Query.UpdBudget = (string[])Session[SystemConst.SESSION_KEY.UPD_BUDGET];
        }

        /// <summary>
        /// 登録
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        [HttpPost]
        public ActionResult Register(HttpPostedFileBase file, L0102Model model)
        {
            LogUtil.MethodStart();
            try
            {
                L0102Model.L0102TotalAmount currentPlanModel = null;
                // 編集された月別比較表をDataTableに変換して格納
                model.Query.MONTHLY_AMOUNT_DATATABLE = L0102Transaction.ConvertToDataTable<List<L0102Model.L0102GridEdit>>(model.GridEdit);
                model.Query.UPDATE_ID = Session.GetUser().UserUid;
                string fileName = string.Empty;
                byte[] content = null;
                // 現在計画のモデルにファイルを格納
                currentPlanModel = model.TotalAmountList.FirstOrDefault(m => m.ROWNUM == L0102Model.CURRENT_PLAN_REC_NO.ToString());
                L0102Transaction st = new L0102Transaction(this.Dao);
                if (file != null && !String.IsNullOrWhiteSpace(file.FileName))
                {
                    fileName = Path.GetFileName(file.FileName);
                    System.IO.Stream fileContent = file.InputStream;
                    long contentSize = fileContent.Length;
                    //サイズ制限するならここでチェック
                    if (contentSize > SystemConst.UPLOAD_FILE.MAX_FILE_FIZE)
                    {
                        MessageModel msg = new MessageModel();
                        msg = st.GetMessage(SystemConst.MESSAGE_ID.W1138);
                        ViewData.SetOnLoadMessage(msg);
                        return View("Index", model);
                    }
                    //ファイルの内容を読み取ってバイナリ配列に格納する。
                    content = new byte[contentSize];
                    fileContent.Read(content, 0, (int)contentSize);
                    if (currentPlanModel != null)
                        currentPlanModel.FILE_CONTENT = content;
                }
                // セッションの情報をモデルに反映
                this.SetQuerySessionInfo(model);
                // 入力チェック
                if (CheckForRegister(model))
                {
                    int cnt = 0;
                    if (model.Query.IS_CREATE_MODE)
                        cnt = st.Create(model, currentPlanModel, fileName);
                    else
                        cnt = st.Update(model, currentPlanModel, fileName);
                    MessageModel msg = null;
                    if (cnt == -1)
                    {
                        // 楽観的排他制御エラー
                        msg = st.GetMessage(SystemConst.MESSAGE_ID.W0130);
                        ViewData.SetOnLoadMessage(msg);
                    }
                    else
                    {
                        // 正常終了
                        msg = st.GetMessage(SystemConst.MESSAGE_ID.I0062, "1");
                        ViewData.SetOnLoadMessage(msg);
                        return this.Search(model);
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
        /// 登録時の入力チェック
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>入力エラー無しならTRUE</returns>
        public bool CheckForRegister(L0102Model model)
        {
            LogUtil.MethodStart();
            L0406Transaction st = new L0406Transaction(this.Dao);
            // 必須チェック
            if (model.Query.IS_CREATE_MODE)
            {
                if (ValidateUtil.LenB(model.Query.PLAN_KB) > 1) SetError("Query.PLAN_KB", SystemConst.MESSAGE_ID.W1102, "企画区分", "1");
                if (ValidateUtil.LenB(model.Query.INVEST_KB) > 3) SetError("Query.INVEST_KB", SystemConst.MESSAGE_ID.W1102, "投資区分", "3");
                if (ValidateUtil.LenB(model.Query.DEPARTMENT) > 2) SetError("Query.DEPARTMENT", SystemConst.MESSAGE_ID.W1102, "部門", "2");
                if (ValidateUtil.LenB(model.Query.FREE_PART) > 3) SetError("Query.FREE_PART", SystemConst.MESSAGE_ID.W1102, "任意欄", "3");
                // 企画区分 
                if (string.IsNullOrWhiteSpace(model.Query.PLAN_KB))
                    SetError("Query.PLAN_KB", SystemConst.MESSAGE_ID.W1104, "企画区分");
                // 投資区分
                if (string.IsNullOrWhiteSpace(model.Query.INVEST_KB))
                    SetError("Query.INVEST_KB", SystemConst.MESSAGE_ID.W1104, "投資区分");
                // 部門
                if (string.IsNullOrWhiteSpace(model.Query.DEPARTMENT))
                    SetError("Query.DEPARTMENT", SystemConst.MESSAGE_ID.W1104, "部門");
                // 任意欄
                if (!string.IsNullOrWhiteSpace(model.Query.FREE_PART))
                {
                    int len = model.Query.FREE_PART.Length;
                    if (len > 0 && len != 3)
                        SetError("Query.FREE_PART", SystemConst.MESSAGE_ID.W1104, "3桁の任意欄");
                }
            }
            // 計画名称
            if (string.IsNullOrWhiteSpace(model.Query.PLAN_NAME))
                SetError("Query.PLAN_NAME", SystemConst.MESSAGE_ID.W1104, "計画名称");
            // 予算単位
            if (string.IsNullOrWhiteSpace(model.Query.BUDGET_UM))
                SetError("Query.BUDGET_UM", SystemConst.MESSAGE_ID.W1104, "予算単位");
            // プロジェクトコード 
            if (string.IsNullOrWhiteSpace(model.Query.PROJECT_CODE))
                SetError("Query.PROJECT_CODE", SystemConst.MESSAGE_ID.W1104, "プロジェクトコード ");
            // 事業計画種別
            if (string.IsNullOrWhiteSpace(model.Query.BUSINESS_PLAN_TYPE))
                SetError("Query.BUSINESS_PLAN_TYPE", SystemConst.MESSAGE_ID.W1104, "事業計画種別 ");
            // 期間開始
            if (string.IsNullOrWhiteSpace(model.Query.PERIOD_BEG))
                SetError("Query.PERIOD_BEG", SystemConst.MESSAGE_ID.W1104, "期間開始");
            else if (!DateUtil.IsDateYM(model.Query.PERIOD_BEG))
                // 日付フォーマットかチェック
                SetError("Query.PERIOD_BEG", SystemConst.MESSAGE_ID.W1106, "期間開始");
            // 期間終了
            if (string.IsNullOrWhiteSpace(model.Query.PERIOD_END))
                SetError("Query.PERIOD_END", SystemConst.MESSAGE_ID.W1104, "期間終了");
            else if (!DateUtil.IsDateYM(model.Query.PERIOD_END))
                // 日付フォーマットかチェック
                SetError("Query.PERIOD_END", SystemConst.MESSAGE_ID.W1106, "期間開始");
            // 入力エラーがある場合
            if (errorModels.MsgInfo.Count > 0)
            {
                errorModels.MsgKbn = MsgType.E.ToString();
                SaveError();
                return false;
            }
            // 存在チェック
            // 事業計画番号関連コードは新規のみチェック
            if (model.Query.IS_CREATE_MODE)
            {
                // 企画区分入力値存在チェック
                if (string.IsNullOrWhiteSpace(st.GetDivDtlNoName(SystemConst.DIV_NO.PLAN_KB, model.Query.PLAN_KB)))
                    SetError("Query.PLAN_KB", SystemConst.MESSAGE_ID.W1103, "企画区分");
                // 投資区分入力値存在チェック
                if (string.IsNullOrWhiteSpace(st.GetDivDtlNoName(SystemConst.DIV_NO.INVEST_KB, model.Query.INVEST_KB)))
                    SetError("Query.INVEST_KB", SystemConst.MESSAGE_ID.W1103, "投資区分");
                // 部門入力値存在チェック
                if (string.IsNullOrWhiteSpace(st.GetDivDtlNoName(SystemConst.DIV_NO.DEPARTMENT, model.Query.DEPARTMENT)))
                    SetError("Query.DEPARTMENT", SystemConst.MESSAGE_ID.W1103, "部門");
            }
            // 予算単位がマスタに存在するかチェック
            if (!string.IsNullOrWhiteSpace(model.Query.BUDGET_UM))
            {
                // セッション．バッチ情報を取得
                BatchModel batModel = new BatchModel();
                if (Session[SystemConst.SESSION_KEY.BATCH_INFO] != null)
                    batModel = (BatchModel)Session[SystemConst.SESSION_KEY.BATCH_INFO];
                var bName = st.GetBudgetName(batModel.CurrentYear, model.Query.BUDGET_UM);
                if (string.IsNullOrWhiteSpace(bName))
                    SetError("Query.BUDGET_UM", SystemConst.MESSAGE_ID.W1108);
            }
            // 更新集約予算単位以外の予算単位を指定していないかチェック ※管理者権限の場合はチェックしない。セッションに保持していない
            if (!string.IsNullOrWhiteSpace(model.Query.BUDGET_UM) && !model.Query.AdminAuth)
            {
                var budget = model.Query.UpdBudget.FirstOrDefault(b => b == model.Query.BUDGET_UM);
                if (budget == null)
                    SetError("Query.BUDGET_UM", SystemConst.MESSAGE_ID.W1105);
            }
            // プロジェクトコードがマスタに存在するかチェック
            if (!string.IsNullOrWhiteSpace(model.Query.PROJECT_CODE))
            {
                var pName = st.GetProjectName(model.Query.PROJECT_CODE);
                if (string.IsNullOrWhiteSpace(pName))
                    SetError("Query.PROJECT_CODE", SystemConst.MESSAGE_ID.W1109);
            }
            // 事業計画種別入力値存在チェック
            if (string.IsNullOrWhiteSpace(st.GetDivDtlNoName(SystemConst.DIV_NO.BUSINESS_PLAN_TYPE, model.Query.BUSINESS_PLAN_TYPE)))
                SetError("Query.BUSINESS_PLAN_TYPE", SystemConst.MESSAGE_ID.W1103, "事業計画種別");
            // 投資目的大分類入力値存在チェック
            if (!string.IsNullOrWhiteSpace(model.Query.PURPOSE_L_CLASS) && string.IsNullOrWhiteSpace(st.GetDivDtlNoName(SystemConst.DIV_NO.INVEST_PURPOSE_L, model.Query.PURPOSE_L_CLASS)))
                SetError("Query.PURPOSE_L_CLASS", SystemConst.MESSAGE_ID.W1103, "投資目的大分類");
            // 投資目的小分類入力値存在チェック
            if (!string.IsNullOrWhiteSpace(model.Query.PURPOSE_S_CLASS) && string.IsNullOrWhiteSpace(st.GetDivDtlNoName(SystemConst.DIV_NO.INVEST_PURPOSE_S, model.Query.PURPOSE_S_CLASS)))
                SetError("Query.PURPOSE_S_CLASS", SystemConst.MESSAGE_ID.W1103, "投資目的小分類");
            // 入力エラーがある場合
            if (errorModels.MsgInfo.Count > 0)
            {
                errorModels.MsgKbn = MsgType.E.ToString();
                SaveError();
                return false;
            }
            // バイト数チェック
            if (ValidateUtil.LenB(model.Query.PLAN_NAME) > 50) SetError("Query.PLAN_NAME", SystemConst.MESSAGE_ID.W1102, "計画名称", "50");
            if (ValidateUtil.LenB(model.Query.BUDGET_UM) > 8) SetError("Query.BUDGET_UM", SystemConst.MESSAGE_ID.W1102, "予算単位", "8");
            if (ValidateUtil.LenB(model.Query.PROJECT_CODE) > 10) SetError("Query.PROJECT_CODE", SystemConst.MESSAGE_ID.W1102, "プロジェクトコード ", "10");
            if (ValidateUtil.LenB(model.Query.BUSINESS_PLAN_TYPE) > 2) SetError("Query.BUSINESS_PLAN_TYPE", SystemConst.MESSAGE_ID.W1102, "事業計画種別", "2");
            if (ValidateUtil.LenB(model.Query.PERIOD_BEG) > 7) SetError("Query.PERIOD_BEG", SystemConst.MESSAGE_ID.W1102, "期間（開始）", "7");
            if (ValidateUtil.LenB(model.Query.PERIOD_END) > 7) SetError("Query.OFFICE_CODE", SystemConst.MESSAGE_ID.W1102, "期間（終了）", "7");
            if (ValidateUtil.LenB(model.Query.PURPOSE_L_CLASS) > 8) SetError("Query.PURPOSE_L_CLASS", SystemConst.MESSAGE_ID.W1102, "投資目的（大分類）", "8");
            if (ValidateUtil.LenB(model.Query.PURPOSE_S_CLASS) > 8) SetError("Query.PURPOSE_S_CLASS", SystemConst.MESSAGE_ID.W1102, "投資目的（小分類）", "8");
            if (ValidateUtil.LenB(model.Query.PURPOSE_OTHER) > 50) SetError("Query.PURPOSE_OTHER", SystemConst.MESSAGE_ID.W1102, "投資目的（その他）", "50");
            if (ValidateUtil.LenB(model.Query.FREE_NOTE1) > 20) SetError("Query.FREE_NOTE1", SystemConst.MESSAGE_ID.W1102, "任意入力欄１", "20");
            if (ValidateUtil.LenB(model.Query.FREE_NOTE2) > 20) SetError("Query.FREE_NOTE2", SystemConst.MESSAGE_ID.W1102, "任意入力欄２", "20");
            if (model.Query.IS_CREATE_MODE)
            {
                if (ValidateUtil.LenB(model.Query.PLAN_KB) > 1) SetError("Query.PLAN_KB", SystemConst.MESSAGE_ID.W1102, "企画区分", "1");
                if (ValidateUtil.LenB(model.Query.INVEST_KB) > 3) SetError("Query.INVEST_KB", SystemConst.MESSAGE_ID.W1102, "投資区分", "3");
                if (ValidateUtil.LenB(model.Query.DEPARTMENT) > 2) SetError("Query.DEPARTMENT", SystemConst.MESSAGE_ID.W1102, "部門", "2");
                if (ValidateUtil.LenB(model.Query.FREE_PART) > 3) SetError("Query.FREE_PART", SystemConst.MESSAGE_ID.W1102, "任意欄", "3");
            }
            // 入力エラーがある場合
            if (errorModels.MsgInfo.Count > 0)
            {
                errorModels.MsgKbn = MsgType.E.ToString();
                SaveError();
                return false;
            }
            // 日付範囲大小チェック
            string beg = model.Query.PERIOD_BEG.Replace("/", "");
            string end = model.Query.PERIOD_END.Replace("/", "");
            if (int.Parse(beg) > int.Parse(end))
                SetError("Query.PERIOD_BEG", SystemConst.MESSAGE_ID.W1107, "期間開始");
            // 編集モード時のみチェック
            if (!model.Query.IS_CREATE_MODE)
            {
                // 事業計画ヘッダ情報．初回経理承認日付がNULLでない場合で、
                // 期間終了が短縮されている場合（退避した内部．修正前．期間終了を参照）
                if (model.Query.IS_KEIRI_APPR)
                {
                    string def = model.Query.DEFAULT_PERIOD_END.Replace("/", "");
                    if (int.Parse(def) > int.Parse(end))
                        SetError("Query.PERIOD_END", SystemConst.MESSAGE_ID.W1111);
                }
                // 画面．予算外がチェック済みで、期間が年度を跨ぐ場合、エラー
                if (model.Query.CHECKED_BUDGET_TYPE && IsAcrossNendo(model.Query.PERIOD_BEG, model.Query.PERIOD_END))
                    SetError("Query.PERIOD_END", SystemConst.MESSAGE_ID.W1112);
            }
            // 画面．現在計画．内経費 > 画面．現在計画．全体枠
            model.TotalAmountList[2].BUSINESS_PLAN_SUM = string.IsNullOrWhiteSpace(model.TotalAmountList[2].BUSINESS_PLAN_SUM) ? "0" : model.TotalAmountList[2].BUSINESS_PLAN_SUM;
            model.TotalAmountList[2].INTERNAL_EXPENSES = string.IsNullOrWhiteSpace(model.TotalAmountList[2].INTERNAL_EXPENSES) ? "0" : model.TotalAmountList[2].INTERNAL_EXPENSES;
            if (long.Parse(model.TotalAmountList[2].INTERNAL_EXPENSES) > long.Parse(model.TotalAmountList[2].BUSINESS_PLAN_SUM))
                SetError("GridEdit[2].INTERNAL_EXPENSES", SystemConst.MESSAGE_ID.W1113);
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
        /// 年度を跨ぐかどうかを判定
        /// </summary>
        /// <returns>true:年度を跨ぐ、false:年度を跨がない</returns>
        private bool IsAcrossNendo(string period_beg, string period_end)
        {
            DateTime retBeg = DateTime.Parse(string.Format("{0}/01", period_beg));
            DateTime retEnd = DateTime.Parse(string.Format("{0}/01", period_end));
            int startMonth = retBeg.Month;
            List<DateTime> dateList = new List<DateTime>();
            for (DateTime date = retBeg; date <= retEnd; date = date.AddMonths(1))
            {
                // 開始が4月の場合は省く。
                if (dateList.Count == 0 && date.Month == 4) continue;
                dateList.Add(date);
            }
            // 4月が存在した場合、年度を跨ぐこととなる。
            return dateList.Exists(d => d.Month == 4);
        }

        /// <summary>
        /// 登録時の入力チェック
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>入力エラー無しならTRUE</returns>
        private bool CheckForPeriodApply(L0102Model model)
        {
            // 必須チェック
            // 期間開始
            if (string.IsNullOrWhiteSpace(model.Query.PERIOD_BEG))
                SetError("Query.PERIOD_BEG", SystemConst.MESSAGE_ID.W1104, "期間開始");
            // 日付フォーマットかチェック
            else if (!DateUtil.IsDateYM(model.Query.PERIOD_BEG))
                SetError("Query.PERIOD_BEG", SystemConst.MESSAGE_ID.W1106, "期間開始");
            // 期間終了
            if (string.IsNullOrWhiteSpace(model.Query.PERIOD_END))
                SetError("Query.PERIOD_END", SystemConst.MESSAGE_ID.W1104, "期間終了");
            // 日付フォーマットかチェック
            else if (!DateUtil.IsDateYM(model.Query.PERIOD_END))
                SetError("Query.PERIOD_END", SystemConst.MESSAGE_ID.W1106, "期間開始");
            // 入力エラーがある場合
            if (errorModels.MsgInfo.Count > 0)
            {
                errorModels.MsgKbn = MsgType.E.ToString();
                SaveError();
                return false;
            }
            // バイト数チェック
            if (ValidateUtil.LenB(model.Query.PERIOD_BEG) > 7) SetError("Query.PERIOD_BEG", SystemConst.MESSAGE_ID.W1102, "期間（開始）", "7");
            if (ValidateUtil.LenB(model.Query.PERIOD_END) > 7) SetError("Query.OFFICE_CODE", SystemConst.MESSAGE_ID.W1102, "期間（終了）", "7");
            // 入力エラーがある場合
            if (errorModels.MsgInfo.Count > 0)
            {
                errorModels.MsgKbn = MsgType.E.ToString();
                SaveError();
                return false;
            }
            // 日付範囲大小チェック
            string beg = model.Query.PERIOD_BEG.Replace("/", string.Empty);
            string end = model.Query.PERIOD_END.Replace("/", string.Empty);
            if (int.Parse(beg) > int.Parse(end))
                SetError("Query.PERIOD_BEG", SystemConst.MESSAGE_ID.W1107, "期間開始", "期間開始");
            // 編集モード時のみチェック
            if (!model.Query.IS_CREATE_MODE)
            {
                // 事業計画ヘッダ情報．初回経理承認日付がNULLでない場合で、
                // 期間終了が短縮されている場合（退避した内部．修正前．期間終了を参照）
                if (model.Query.IS_KEIRI_APPR)
                {
                    string def = model.Query.DEFAULT_PERIOD_END.Replace("/", "");
                    if (int.Parse(def) > int.Parse(end))
                        SetError("Query.PERIOD_END", SystemConst.MESSAGE_ID.W1111, "期間終了");
                }
                // 画面．予算外がチェック済みで、期間が年度を跨ぐ場合、エラー
                if (model.Query.CHECKED_BUDGET_TYPE && IsAcrossNendo(model.Query.PERIOD_BEG, model.Query.PERIOD_END))
                    SetError("Query.PERIOD_END", SystemConst.MESSAGE_ID.W1112, "期間終了");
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
        /// クローズ
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Close(L0102Model model)
        {
            LogUtil.MethodStart();
            try
            {
                L0102Transaction st = new L0102Transaction(this.Dao);
                // 編集された月別比較表をDataTableに変換して格納
                model.Query.MONTHLY_AMOUNT_DATATABLE = L0102Transaction.ConvertToDataTable<List<L0102Model.L0102GridEdit>>(model.GridEdit);
                model.Query.UPDATE_ID = Session.GetUser().UserUid;
                int cnt = st.CloseUpdate(model);
                MessageModel msg = null;
                if (cnt == -1)
                    // 楽観的排他制御エラー
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.W0130);
                else if (cnt == -2)
                    // 稟議決裁件数エラー
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.W1110);
                else
                    // 正常終了
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.I0062, "1");
                ViewData.SetOnLoadMessage(msg);
                this.Search(model);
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
        /// 削除
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Delete(L0102Model model)
        {
            LogUtil.MethodStart();
            try
            {
                L0102Transaction st = new L0102Transaction(this.Dao);
                // 編集された月別比較表をDataTableに変換して格納
                model.Query.MONTHLY_AMOUNT_DATATABLE = L0102Transaction.ConvertToDataTable<List<L0102Model.L0102GridEdit>>(model.GridEdit);
                model.Query.UPDATE_ID = Session.GetUser().UserUid;
                int cnt = st.DeleteUpdate(model);
                MessageModel msg = null;
                if (cnt == -1)
                {
                    // 楽観的排他制御エラー
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.W0130);
                    this.Search(model);
                }
                else if (cnt == -2)
                {
                    // 稟議決裁件数エラー
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.W1148);
                    this.Search(model);
                }
                else
                {
                    // 正常終了
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.I0063, "1");
                    this.Create(model);
                }
                ViewData.SetOnLoadMessage(msg);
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
        public ActionResult Redirect(L0102Model model)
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
                Session[SystemConst.SESSION_KEY.L0102_LIST] = model.TotalAmountList;
                Session[SystemConst.SESSION_KEY.L0102_MONTHLY_LIST] = model.GridEdit;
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
        /// ファイルをダウンロードする。
        /// </summary>
        /// <param name="fileName">ファイル名</param>
        /// <param name="planYm">年月日</param>
        /// <param name="businessPlanNo">事業計画番号</param>
        /// <returns></returns>
        public ActionResult FileDownload(string fileName, string planYm, string businessPlanNo, L0102Model model)
        {
            LogUtil.MethodStart();
            try
            {
                if (!String.IsNullOrWhiteSpace(fileName))
                {
                    L0102Transaction st = new L0102Transaction(this.Dao);
                    byte[] outByte = st.SelectFileContents(fileName, planYm, businessPlanNo);
                    return File(outByte, "application/msexcel", fileName);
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
            if (!Request.IsAjaxRequest())
                return new EmptyResult();
            // セッション．バッチ情報を取得
            BatchModel batModel = new BatchModel();
            if (Session[SystemConst.SESSION_KEY.BATCH_INFO] != null)
                batModel = (BatchModel)Session[SystemConst.SESSION_KEY.BATCH_INFO];
            L0102Transaction st = new L0102Transaction(this.Dao);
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
            L0102Transaction st = new L0102Transaction(this.Dao);
            var pName = st.GetProjectName(planNo);
            return Json(new { name = pName });
        }

        #endregion

    }
}