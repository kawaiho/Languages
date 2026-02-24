using Oracle.DataAccess.Client;
using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using System;
using System.Data;
using System.Text;

namespace Pevewap.Web.Transaction
{
    /// <summary>
    /// 予算単位組替(稟議決裁)画面 トランザクション
    /// </summary>
    public class L0503Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0503Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>検索結果</returns>
        public void Search(L0503Model model, bool isAll = false)
        {
            DataTable selectResult = this.SelectList(model.Query);
            //合計件数を設定
            if (selectResult == null)
                model.Query.TotalCount = 0;
            else
                model.Query.TotalCount = selectResult.Rows.Count;
            //ソートキーの設定
            string sortKey = string.Empty;
            foreach (var column in model.Result.GetColumnList())
                if (!string.IsNullOrEmpty(column.SorkKey) && column.SorkKey == model.Query.SortKey)
                {
                    sortKey = column.SorkKey;
                    column.SortIcon = model.Query.SortType;
                }
            model.Query.SortKey = sortKey;
            //現在ページを設定
            PageCalculator pageCalc = new PageCalculator(model.Query);
            model.Query.CurrentPage = pageCalc.CurrPage;
            if (isAll)
                model.Result.Table = selectResult;
            else
                //現在ページのレコードのみ取得する。
                model.Result.Table = GetCurrentPage(model.Query, selectResult);
            //検索結果を表示用に変換する。
            this.ConvertValueForView(model);
        }

        /// <summary>
        /// 予算単位名称を稟議決裁明細情報から取得する。
        /// </summary>
        /// <param name="budget">予算単位</param>
        /// <returns>予算単位名称</returns>
        public string GetTranContractBudgetName(string budget)
        {
            string budgetName = string.Empty;
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0503_S03");
            OracleParameters oraParams = new OracleParameters();
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParams.Add("budget", budget);
            DataTable dt = dao.Select(sqlCommand.ToString(), oraParams);
            if (dt != null && 0 < dt.Rows.Count)
                //最初の1件の予算単位名称を取得
                budgetName = StringUtil.ToFormVal(dt.Rows[0]["CONTRACT_BUDGET_NAME"]);
            return budgetName;
        }

        /// <summary>
        /// 予算単位名称を事業計画ヘッダーから取得する。
        /// </summary>
        /// <param name="budget">予算単位</param>
        /// <returns>予算単位名称</returns>
        public string GetBudgetNameFromTran(string budget)
        {
            string budgetName = string.Empty;
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0503_S02");
            OracleParameters oraParams = new OracleParameters();
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParams.Add("budget", budget);
            DataTable dt = dao.Select(sqlCommand.ToString(), oraParams);
            if (dt != null && 0 < dt.Rows.Count)
                //最初の1件の予算単位名称を取得
                budgetName = StringUtil.ToFormVal(dt.Rows[0]["BUDGET_NAME"]);
            return budgetName;
        }

        /// <summary>
        /// 一覧取得
        /// </summary>
        /// <param name="query"></param>
        /// <returns></returns>
        private DataTable SelectList(L0503Model.L0503Query query)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0503_S01");
            StringBuilder sqlCondition = new StringBuilder();
            OracleParameters oraParams = new OracleParameters();
            //検索条件の指定
            sqlCondition.AppendLine();
            sqlCondition.AppendLine(" WHERE ");
            //会社コード
            sqlCondition.AppendLine("       L205D.CCN = :ccn");
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            //完了フラグ
            sqlCondition.AppendLine("   AND L205D.COMP_FLAG = 'O'");
            //適用終了日
            if (!string.IsNullOrWhiteSpace(query.PERIOD_END))
            {
                sqlCondition.AppendLine("   AND OCM1.END_DATE           <= TO_DATE(:periodEnd,'YYYY/MM/DD')");
                oraParams.Add("periodEnd", query.PERIOD_END);
            }
            //起案予算単位
            if (!string.IsNullOrWhiteSpace(query.DRAFT_BUDGET))
            {
                sqlCondition.AppendLine("   AND L205D.DRAFT_BUDGET       = :draft_budget ");
                oraParams.Add("draft_budget", query.DRAFT_BUDGET);
            }
            //発注予算単位
            if (!string.IsNullOrWhiteSpace(query.CONTRACT_BUDGET))
            {
                sqlCondition.AppendLine("   AND L206D.CONTRACT_BUDGET    = :contract_budget ");
                oraParams.Add("contract_budget", query.CONTRACT_BUDGET);
            }
            //事業計画番号
            if (!string.IsNullOrWhiteSpace(query.BUSINESS_PLAN_NO))
            {
                //事業計画番号の指定ありの場合、事業計画番号の条件を追加する。
                sqlCondition.AppendLine("   AND L205D.BUSINESS_PLAN_NO   = :business_plan_no ");
                oraParams.Add("business_plan_no", query.BUSINESS_PLAN_NO);
            }
            //稟議決裁番号
            if (!string.IsNullOrWhiteSpace(query.APPROVAL_NO))
            {
                sqlCondition.AppendLine("   AND L206D.APPROVAL_NO        = :approval_no ");
                oraParams.Add("approval_no", query.APPROVAL_NO);
            }
            //稟議枝番
            if (!string.IsNullOrWhiteSpace(query.APPROVAL_BNO))
            {
                sqlCondition.AppendLine("   AND L206D.APPROVAL_BNO       = :approval_bno ");
                oraParams.Add("approval_bno", query.APPROVAL_BNO);
            }
            //期間開始
            if (!string.IsNullOrWhiteSpace(query.PERIOD_BEG))
            {
                sqlCondition.AppendLine("   AND L205D.PERIOD_BEG       >= TO_DATE(:periodBeg,'YYYY/MM/DD')");
                oraParams.Add("periodBeg", query.PERIOD_BEG);
            }
            //期間終了
            if (!string.IsNullOrWhiteSpace(query.PERIOD_END))
            {
                sqlCondition.AppendLine("   AND L205D.PERIOD_END       <= TO_DATE(:periodEnd,'YYYY/MM/DD')");
                oraParams.Add("periodEnd", query.PERIOD_END);
            }
            sqlCommand.AppendLine(sqlCondition.ToString());
            //今年度
            oraParams.Add("OK", "○");
            oraParams.Add("NG", "×");
            oraParams.Add("current_year", query.CurrentYear);
            //並び順：稟議決済番号、稟議枝番 昇順
            sqlCommand.AppendLine(" ORDER BY L206D.APPROVAL_NO, L206D.APPROVAL_BNO");
            DataTable result = dao.Select(sqlCommand.ToString(), oraParams);
            //タイムスタンプを設定
            query.TimeStamp = GetSysdate();
            return result;
        }

        /// <summary>
        /// 現在の期間取得
        /// </summary>
        /// <returns></returns>
        public string[] GetCurrentPeriod(string cycle = SystemConst.BP_CYCLE.QUARTER)
        {
            string[] result = { string.Empty, string.Empty };
            DateTime? sysdate = GetSysdate();
            if (sysdate.HasValue)
            {
                int year = sysdate.Value.Year;
                int month = sysdate.Value.Month;
                result[0] = string.Format("{0:D4}{1:D2}", year, month);
                switch (cycle)
                {
                    case SystemConst.BP_CYCLE.QUARTER:
                        month += 3;
                        break;
                    case SystemConst.BP_CYCLE.HALF:
                        month += 6;
                        break;
                    case SystemConst.BP_CYCLE.MONTHLY:
                        month += 1;
                        break;
                }
                if (month > 12)
                    result[1] = string.Format("{0:D4}{1:D2}", year + 1, month - 12);
                else
                    result[1] = string.Format("{0:D4}{1:D2}", year, month);
            }
            return result;
        }

        /// <summary>
        /// DB取得値をView表示形式に変換
        /// </summary>
        /// <param name="model"></param>
        private void ConvertValueForView(L0503Model model)
        {
            var result = model.Result;
            foreach (DataRow row in result.Table.Rows)
                foreach (var clm in result.GetColumnList())
                {
                    var name = clm.Name;
                    string columnType = clm.Type;
                    switch (columnType)
                    {
                        case ResultColumn.TYPE.CURRENCY:
                            //列タイプ：金額の場合は右寄せで表示する。
                            clm.Align = ResultColumn.ALIGN.RIGHT;
                            break;
                        case ResultColumn.TYPE.YEAR_MONTH:
                            //列タイプ：年月の場合は中央寄せで表示する。
                            clm.Align = ResultColumn.ALIGN.CENTER;
                            break;
                    }
                }
        }

        /// <summary>
        /// 選択行の件数取得
        /// </summary>
        /// <param name="model">クライアント編集後の検索結果</param>
        /// <param name="table">クライアント編集前の検索結果</param>
        /// <returns>チェック件数</returns>
        public int GetGridCheckedRowCnt(L0503Model model, DataTable table)
        {
            int index = 0;
            int checkedCnt = 0;
            // 編集を反映
            foreach (DataRow row in table.Rows)
            {
                row[model.Result.CHECKED.Name] = index + 1;
                index++;
            }
            //選択行(チェックボックス)を取得
            string[] selectedKeys = null;
            if (model.SelectedKeys != null && 0 < model.SelectedKeys.Count)
            {
                selectedKeys = new string[model.SelectedKeys.Count];
                model.SelectedKeys.CopyTo(selectedKeys);
            }
            //選択行を設定
            if (selectedKeys != null)
                foreach (string key in selectedKeys)
                {
                    DataRow[] selectedRows = table.Select("ROWKEY='" + key + "'");
                    if (selectedRows != null)
                        foreach (DataRow row in selectedRows)
                        {
                            row["CHECKED"] = "checked";
                            checkedCnt = checkedCnt + 1;
                        }
                }
            return checkedCnt;
        }

        /// <summary>
        /// 事業計画更新処理
        /// </summary>
        /// <param name="model"></param>
        public int Update(L0503Model model)
        {
            int retCnt = 0;
            string checkflg = string.Empty;
            string appprovalNo = string.Empty;
            string appprovalBNo = string.Empty;
            DateTime? sysdate = GetSysdate();
            using (var trans = dao.BeginTrans())
                try
                {
                    foreach (DataRow row in model.Result.Table.Rows)
                    {
                        checkflg = StringUtil.ToStr(row["CHECKED"]);
                        //未選択行はスキップ
                        if (checkflg != "checked") continue;
                        appprovalNo = StringUtil.ToStr(row["L206_APPROVAL_NO"]);
                        appprovalBNo = StringUtil.ToStr(row["L206_APPROVAL_BNO"]);
                        int cnt = this.UpdateL206(model, appprovalNo, appprovalBNo);
                        if (cnt == 0)
                            throw new ApplicationException("Updated.");
                        retCnt = retCnt + cnt;
                    }
                    dao.CommitTrans(trans);
                    return retCnt;
                }
                catch (OracleException ex)
                {
                    if (dao.Conncetion.State != ConnectionState.Closed)
                        dao.RollbackTrans(trans);
                    // ORA-00001: 一意制約エラーの場合、-2を返す。
                    if (ex.Number == 1)
                        return -2;
                    else
                        throw;
                }
                catch (Exception ex)
                {
                    if (dao.Conncetion.State != ConnectionState.Closed)
                        dao.RollbackTrans(trans);
                    if (ex.Message == "Updated.")
                        return -1;
                    else
                        throw;
                }
        }

        /// <summary>
        /// 稟議決裁明細情報更新処理(予算単位を更新）
        /// </summary>
        /// <param name="model">L0503Model</param>
        /// <param name="sysdate">システム日付</param>
        /// <returns>更新件数</returns>
        private int UpdateL206(L0503Model model, string appprovalNo, string appprovalBNo)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0503_U01");
            OracleParameters oraParam = new OracleParameters();
            // 更新値のセット
            oraParam.Add("budget", StringUtil.ToDbStrVal(model.Query.BUDGET_UM_CHANGED));
            oraParam.Add("budget_name", StringUtil.ToDbStrVal(model.Query.BUDGET_NAME_CHANGED));
            oraParam.Add("screen_id", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("user_id", StringUtil.ToDbStrVal(model.Query.UPDATE_ID));
            oraParam.Add("ccn", StringUtil.ToDbStrVal(SystemConst.CCN_DEFAULT));
            oraParam.Add("approval_no", StringUtil.ToDbStrVal(appprovalNo));
            oraParam.Add("approval_bno", StringUtil.ToDbStrVal(appprovalBNo));
            oraParam.Add("lock_datetime", model.Query.TimeStampDate + model.Query.TimeStampTime);
            return dao.Execute(sqlCommand.ToString(), oraParam);
        }

        #endregion

    }
}