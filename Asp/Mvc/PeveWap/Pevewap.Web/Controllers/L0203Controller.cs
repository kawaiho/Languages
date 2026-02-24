using Oracle.DataAccess.Client;
using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Models;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using Pevewap.Web.Transaction;
using System;
using System.Data;
using System.Linq;
using System.Text;
using System.Web.Mvc;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// 稟議決裁分割画面
    /// </summary>
    public class L0203Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Load(L0203Model model, L0203Model.L0203Param param)
        {
            LogUtil.MethodStart();
            try
            {
                //画面遷移パラメータから稟議決裁番号を受け取る
                model.Query.APPROVAL_NO = param.APPROVAL_NO ?? model.Query.APPROVAL_NO;
                //前回の検索条件に戻す。
                var query = Session.GetHistory().Recovery(model.ScreenId);
                if (query != null)
                {
                    model.Query = (L0203Model.L0203Query)query;
                    if (string.IsNullOrEmpty(param.BUDGET_UM))
                    {
                        //検索画面からの結果なしの場合
                        //前回の検索結果を復元する。
                        if (Session[SystemConst.SESSION_KEY.L0203_RESULT] != null)
                            model.Result = (L0203Model.L0203Result)Session[SystemConst.SESSION_KEY.L0203_RESULT];
                        return View("Index", model);
                    }
                    else
                    {
                        //検索画面からの結果ありの場合、前回の検索結果を復元する。
                        if (Session[SystemConst.SESSION_KEY.L0203_RESULT] != null)
                            model.Result = (L0203Model.L0203Result)Session[SystemConst.SESSION_KEY.L0203_RESULT];
                        //対象項目に検索画面の結果を設定
                        if (!string.IsNullOrEmpty(model.Query.TARGET))
                        {
                            int rowIndex = GetRowIndexFromTarget(model.Query.TARGET);
                            if (0 <= rowIndex && rowIndex < model.Result.Table.Rows.Count)
                            {
                                SetDataRowFromParam(model.Result.Table.Rows[rowIndex], param);
                                model.Result.Table.AcceptChanges();
                                //反映結果を保存
                                Session[SystemConst.SESSION_KEY.L0203_RESULT] = model.Result;
                            }
                        }
                        return View("Index", model);
                    }
                }
                else
                    //初回表示時は検索処理を実行する。
                    return this.Search(model);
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
        public ActionResult Search(L0203Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0203Transaction st = new L0203Transaction(this.Dao);
                //セッション情報をモデルに設定
                if (Session[SystemConst.SESSION_KEY.REF_AUTH] != null)
                    model.Query.RefAuth = (bool)Session[SystemConst.SESSION_KEY.REF_AUTH];
                st.Search(model, true);
                //注意書きURLを設定
                st.SetCautionUrl(model);
                //検索時のタイムスタンプを設定
                model.Query.TimeStamp = st.GetSysdate();
                //初期表示時のデータテーブルを保持
                model.Result.SaveInitialTable();
                //バックアップ
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                Session[SystemConst.SESSION_KEY.L0203_RESULT] = model.Result;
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
        /// 行追加アクション
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns></returns>
        public ActionResult Add(L0203Model model)
        {
            LogUtil.MethodStart();
            try
            {
                if (Session[SystemConst.SESSION_KEY.L0203_RESULT] != null)
                {
                    L0203Transaction st = new L0203Transaction(Dao);
                    //前回の検索結果をセッションから取得
                    L0203Model.L0203Result result = (L0203Model.L0203Result)Session[SystemConst.SESSION_KEY.L0203_RESULT];
                    //画面の入力内容をデータテーブルに保持
                    st.SaveGridInputValue(model, result.Table);
                    //新規行を取得
                    DataRow newRow = result.Table.NewRow();
                    //一覧の稟議枝番の最大値を取得
                    object branchNoMax = result.Table.Compute("MAX(L206_APPROVAL_BNO)", null);
                    int newBranchNo = StringUtil.ToInt(branchNoMax) + 1;
                    //新規行の初期値設定
                    int rowCount = result.Table.Rows.Count;
                    newRow["ROWKEY"] = rowCount.ToString();
                    newRow["ROWNUM"] = rowCount + 1;
                    newRow["ROW_STATUS"] = L0203Model.ROW_STATUS_ADD_NEW;
                    newRow["APPROVAL_NO"] = model.Query.APPROVAL_NO;
                    newRow["L206_APPROVAL_BNO"] = newBranchNo.ToString("000");
                    newRow["L206_APPROVED_AMT"] = 0;
                    newRow["L206_ORDERED_AMT"] = 0;
                    newRow["L206_ORDERED_AMT_DISPLAY"] = "0(0)";
                    newRow["L206_CHECKED_AMT"] = 0;
                    newRow["L206_CURR_ORDERED_SUM"] = 0;
                    //新規行を追加
                    result.Table.Rows.Add(newRow);
                    //変更結果をコミット
                    result.Table.AcceptChanges();
                    //検索結果に反映
                    model.Result = result;
                    //データ件数を設定
                    model.Query.TotalCount = model.Result.Table.Rows.Count;
                    //ビュー表示形式に変換
                    st.ConvertValueForView(model.Result);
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
        /// 登録
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Register(L0203Model model)
        {
            LogUtil.MethodStart();
            try
            {
                L0203Transaction st = new L0203Transaction(this.Dao);
                //前回の検索結果をセッションから取得
                L0203Model.L0203Result result = (L0203Model.L0203Result)Session[SystemConst.SESSION_KEY.L0203_RESULT];
                //画面の入力内容をデータテーブルに保持
                st.SaveGridInputValue(model, result.Table);
                //検索結果をモデルに設定
                model.Result = result;
                //入力チェック
                bool validResult = RegisterValidation(model);
                if (validResult)
                {
                    //登録処理
                    string userId = Session.GetUser().UserUid;
                    model.UpdateCount = st.Register(model, model.ScreenId, userId);
                    //排他エラー
                    if (model.UpdateCount == 0) SetError("GridEdit", SystemConst.MESSAGE_ID.W0130);
                }
                if (errorModels.MsgInfo.Count == 0)
                {
                    //正常終了
                    MessageModel msg = st.GetMessage(SystemConst.MESSAGE_ID.I0061, model.UpdateCount.ToString());
                    ViewData.SetOnLoadMessage(msg);
                    //再検索
                    return this.Search(model);
                }
                else
                {
                    errorModels.MsgKbn = MsgType.E.ToString();
                    SaveError();
                }
                return View("Index", model);
            }
            catch (OracleException oex)
            {
                if (oex.Number == 1)
                {
                    //一意制約違反
                    SetError("GridEdit", SystemConst.MESSAGE_ID.W0130);
                    errorModels.MsgKbn = MsgType.E.ToString();
                    SaveError();
                }
                else
                {
                    LogUtil.Fatal(oex);
                    RedirectSystemError();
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
        /// 出力
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Download(L0203Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0203Transaction st = new L0203Transaction(this.Dao);
                //前回の検索結果をセッションから取得
                L0203Model.L0203Result result = (L0203Model.L0203Result)Session[SystemConst.SESSION_KEY.L0203_RESULT];
                //画面の入力内容をデータテーブルに保持
                st.SaveGridInputValue(model, result.Table);
                //検索結果をモデルに反映
                model.Result = result;
                st.LoadColumnVisible(model.Result, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0203);
                if (model.Result.Table == null || model.Result.Table.Rows.Count == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    SetError("TopMenuButton_Download", SystemConst.MESSAGE_ID.W0003);
                    errorModels.MsgKbn = MsgType.W.ToString();
                    SaveError();
                    if (Session[SystemConst.SESSION_KEY.L0203_RESULT] == null)
                        //検索結果を初期化する。
                        model.Result = new L0203Model.L0203Result();
                    else
                        //前回の検索結果がセッションに存在する場合は復元する。
                        model.Result = (L0203Model.L0203Result)Session[SystemConst.SESSION_KEY.L0203_RESULT];
                    return View("Index", model);
                }
                var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0203).Title;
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
        /// 画面遷移
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Redirect(L0203Model model)
        {
            LogUtil.MethodStart();
            try
            {
                if (Session[SystemConst.SESSION_KEY.L0203_RESULT] != null)
                {
                    L0203Transaction st = new L0203Transaction(Dao);
                    L0203Model.L0203Result result = (L0203Model.L0203Result)Session[SystemConst.SESSION_KEY.L0203_RESULT];
                    DataTable dt = result.Table;
                    //編集部の入力内容をデータテーブルに保持する。
                    st.SaveGridInputValue(model, dt);
                    //検索結果に反映する。
                    model.Result = result;
                    //検索結果を退避する。
                    Session[SystemConst.SESSION_KEY.L0203_RESULT] = model.Result;
                }
                //現在のモデルを保持する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                RedirectToRouteResult redirect = null;
                switch (model.Query.REDIRECT_SCREEN_ID)
                {
                    case SystemConst.SCREEN_ID.L0902:
                        //予算単位検索ダイアログ
                        L0902Model.L0902Query l0902query = new L0902Model.L0902Query();
                        l0902query.BUDGET_UM = model.Query.REDIRECT_PARAM;
                        l0902query.SELECT_KB = SystemConst.BUDGET_SELECT_KB.MAST_CONTRACT;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0902query);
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
        /// ビュー処理前
        /// </summary>
        /// <param name="filterContext"></param>
        protected override void OnActionExecuted(ActionExecutedContext filterContext)
        {
            LogUtil.MethodStart();
            try
            {
                if (Request.IsAjaxRequest()) return;
                L0203Model model = new L0203Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null) model = result.Model as L0203Model;
                }
                //セッション情報を取得
                bool adminAuth = Session.GetAdminAuth();
                bool refAuth = Session.GetRefAuth();
                string[] budgetList = Session.GetRefBudget();
                // トランザクション
                L0203Transaction st = new L0203Transaction(this.Dao);
                //事業計画番号
                ViewData.AddCodeMaster(st.GetBusinessPlanNo(model.Query.DRAFT_BUDGET, budgetList));
                //稟議種別
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.APPROVAL_TYPE));
                //費目
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.APPROVAL_ITEM));
                //投資目的大分類
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.INVEST_PURPOSE_L));
                //投資目的小分類
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.INVEST_PURPOSE_S));
                //期間延長有無
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.EXTEND_FLAG));
                //完了フラグ
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.COMP_FLAG));
                var topMenu = ViewData.GetTopMenu();
                if (topMenu != null)
                    topMenu.AddBumonButton("Register", SystemConst.HEADER_BUTTON.REGIST, false);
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
        /// 登録時の入力チェック
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>入力エラー無しならTRUE</returns>
        private bool RegisterValidation(L0203Model model)
        {
            LogUtil.MethodStart();
            L0203Transaction st = new L0203Transaction(this.Dao);
            const string appendFormat = "(稟議枝番 = {0})";
            string itemName;
            StringBuilder appendMsg = null;
            try
            {
                if (model.Result.Table != null)
                {
                    string[] updBudgetList = null;
                    bool isAdmin = false;
                    //セッションから更新可能予算単位と管理者権限を取得
                    if (Session[SystemConst.SESSION_KEY.UPD_BUDGET] != null)
                        updBudgetList = (string[])Session[SystemConst.SESSION_KEY.UPD_BUDGET];
                    if (Session[SystemConst.SESSION_KEY.IS_ADM] != null)
                        isAdmin = (bool)Session[SystemConst.SESSION_KEY.IS_ADM];
                    //登録対象行を取得
                    DataRowCollection changeRows = model.Result.GetChangeRows();
                    if (changeRows == null || changeRows.Count == 0)
                    {
                        //登録対象行なし
                        itemName = "GridEdit";
                        SetError(itemName, SystemConst.MESSAGE_ID.W1114);
                        return false;
                    }
                    foreach (DataRow changeRow in changeRows)
                    {
                        //発注予算単位名称を設定する必要があるため、データ保持用のDataTableから対象行を取得する。
                        string approvalBno = StringUtil.ToStr(changeRow["L206_APPROVAL_BNO"]);
                        DataRow[] rows = model.Result.Table.Select("L206_APPROVAL_BNO = '" + approvalBno + "'");
                        DataRow targetRow = rows[0];
                        itemName = "L206_CONTRACT_BUDGET";
                        string contractBudget = StringUtil.ToStr(targetRow[itemName]);
                        //発注予算単位が未入力
                        if (string.IsNullOrEmpty(contractBudget))
                        {
                            appendMsg = new StringBuilder(string.Format(appendFormat, approvalBno));
                            SetError(itemName, SystemConst.MESSAGE_ID.W1104, appendMsg, "発注予算単位");
                            return false;
                        }
                        //発注予算単位の更新権限なし
                        bool canUpdate = this.CheckUpdateBudget(isAdmin, updBudgetList, contractBudget);
                        if (!canUpdate)
                        {
                            appendMsg = new StringBuilder(string.Format(appendFormat, approvalBno));
                            SetError(itemName, SystemConst.MESSAGE_ID.W1139, appendMsg, "指定されている発注予算単位");
                            return false;
                        }
                        //発注予算単位がマスタ未登録
                        string budgetName = st.GetContractBudgetName(contractBudget);
                        if (string.IsNullOrEmpty(budgetName))
                        {
                            appendMsg = new StringBuilder(string.Format(appendFormat, approvalBno));
                            SetError(itemName, SystemConst.MESSAGE_ID.W1103, appendMsg, "発注予算単位");
                            return false;
                        }
                        //取得できた場合は発注予算単位名称に設定
                        targetRow["L206_CONTRACT_BUDGET_NAME"] = budgetName;
                        model.Result.Table.AcceptChanges();
                        //稼働予定日が未入力
                        itemName = "L206_RUNNING_PLAN_DATE";
                        string runningPlanDate = StringUtil.ToStr(targetRow[itemName]);
                        //稼働予定日が未入力
                        if (string.IsNullOrEmpty(runningPlanDate))
                        {
                            appendMsg = new StringBuilder(string.Format(appendFormat, approvalBno));
                            SetError(itemName, SystemConst.MESSAGE_ID.W1104, appendMsg, "稼働予定日");
                            return false;
                        }
                        DateTime workRunningPlanDate;
                        if (!DateTime.TryParseExact(runningPlanDate, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workRunningPlanDate))
                        {
                            appendMsg = new StringBuilder(string.Format(appendFormat, approvalBno));
                            SetError(itemName, SystemConst.MESSAGE_ID.W1129, appendMsg, "稼働予定日");
                            return false;
                        }
                        targetRow[itemName] = StringUtil.ToDateStr(workRunningPlanDate, "yyyy/MM/dd");
                        //稟議決裁金額のサイズ(12Byte)チェック
                        itemName = "L206_APPROVED_AMT";
                        decimal approvedAmt = StringUtil.ToDecimal(targetRow[itemName]);
                        if (12 < approvedAmt.ToString().Replace("-", "").Length)
                        {
                            appendMsg = new StringBuilder(string.Format(appendFormat, approvalBno));
                            SetError(itemName, SystemConst.MESSAGE_ID.W1102, appendMsg, "稟議決裁金額 ", "12");
                            return false;
                        }
                        //稟議決裁金額＜発注済金額
                        decimal orderedAmt = StringUtil.ToDecimal(targetRow["L206_ORDERED_AMT"]);
                        if (approvedAmt < orderedAmt)
                        {
                            appendMsg = new StringBuilder(string.Format(appendFormat, approvalBno));
                            SetError(itemName, SystemConst.MESSAGE_ID.W1115, appendMsg, "稟議決裁金額 >= 発注済金額");
                            return false;
                        }
                        //案件名称のサイズ(50Byte)チェック
                        itemName = "L206_SUBJECT_NAME";
                        string subjectName = StringUtil.ToStr(targetRow[itemName]);
                        if (50 < ValidateUtil.LenB(subjectName))
                        {
                            appendMsg = new StringBuilder(string.Format(appendFormat, approvalBno));
                            SetError(itemName, SystemConst.MESSAGE_ID.W1102, appendMsg, "案件名称", "50");
                            return false;
                        }
                    }
                    //明細合計 <> 条件部．稟議決裁金額(※残金額 <> 0)
                    itemName = "GridEdit";
                    decimal emainingAmt = model.GetEmainingAmt();
                    if (emainingAmt != 0)
                    {
                        SetError(itemName, SystemConst.MESSAGE_ID.W1115, "明細合計 = 条件部の稟議決裁金額");
                        return false;
                    }
                }
                return true;
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 予算単位の更新可否
        /// </summary>
        /// <param name="isAdmin">管理者権限あり</param>
        /// <param name="updBudgetList">更新可能予算単位</param>
        /// <param name="budget">チェック対象予算単位</param>
        /// <returns></returns>
        private bool CheckUpdateBudget(bool isAdmin, string[] updBudgetList, string targetBudget)
        {
            if (isAdmin) return true;
            if (updBudgetList == null || updBudgetList.Length == 0) return false;
            return updBudgetList.Any(b => b.Equals(targetBudget));
        }

        /// <summary>
        /// 編集部のターゲット文字列から行インデックスを取得する。
        /// </summary>
        /// <param name="target"></param>
        /// <returns></returns>
        private int GetRowIndexFromTarget(string target)
        {
            int result = -1;
            if (string.IsNullOrEmpty(target)) return result;
            //文字列：xxxxx[数字]xxxxxから数字部分のみ切り出す。
            string[] workStrArray = target.Split('[');
            string workStr = string.Empty;
            if (1 < workStrArray.Length)
            {
                workStr = workStrArray[1];
                workStrArray = workStr.Split(']');
                if (0 < workStrArray.Length)
                {
                    workStr = workStrArray[0];
                    if (!string.IsNullOrEmpty(workStr) && !int.TryParse(workStr, out result)) result = -1;
                }
            }
            return result;
        }

        /// <summary>
        /// 編集部の対象行にパラメータで受け取った内容を設定する。
        /// </summary>
        /// <param name="row"></param>
        /// <param name="param"></param>
        private void SetDataRowFromParam(DataRow row, L0203Model.L0203Param param)
        {
            //値変更のチェック
            int rowStatus = StringUtil.ToInt(row["ROW_STATUS"]);
            if (rowStatus == L0203Model.ROW_STATUS_NO_CHANGE && !StringUtil.ToStr(row["L206_CONTRACT_BUDGET"]).Equals(param.BUDGET_UM))
                row["ROW_STATUS"] = L0203Model.ROW_STATUS_MODIFY;
            //発注予算単位
            if (!string.IsNullOrEmpty(param.BUDGET_UM))
                row["L206_CONTRACT_BUDGET"] = param.BUDGET_UM;
        }

        #endregion

    }
}