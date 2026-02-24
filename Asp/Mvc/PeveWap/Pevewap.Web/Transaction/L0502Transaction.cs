using Oracle.DataAccess.Client;
using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using System;
using System.Data;
using System.Text;
using System.Linq;

namespace Pevewap.Web.Transaction
{
    /// <summary>
    /// 予算単位組替(事業計画)画面 トランザクション
    /// </summary>
    public class L0502Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0502Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>検索結果</returns>
        public void Search(L0502Model model, bool isAll = false)
        {
            DataTable selectResult = this.SelectList(model.Query);
            //合計件数を設定
            if (selectResult == null)
                model.Query.TotalCount = 0;
            else
                model.Query.TotalCount = selectResult.Rows.Count;
            //ソートキーの設定
            string sortKey = string.Empty;
            foreach (var column in model.Result.GetColumnList().Where(column => !string.IsNullOrEmpty(column.SorkKey) && column.SorkKey == model.Query.SortKey))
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
        /// 予算単位名称を事業計画ヘッダーから取得する。
        /// </summary>
        /// <param name="budget">予算単位</param>
        /// <returns>予算単位名称</returns>
        public string GetBudgetNameFromTran(string budget)
        {
            string budgetName = string.Empty;
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0502_S02");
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
        private DataTable SelectList(L0502Model.L0502Query query)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0502_S01");
            StringBuilder sqlCondition = new StringBuilder();
            OracleParameters oraParams = new OracleParameters();
            //検索条件の指定
            sqlCondition.AppendLine();
            sqlCondition.AppendLine(" WHERE ");
            //会社コード
            sqlCondition.AppendLine("       L201D.CCN = :ccn");
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            //完了フラグ
            sqlCondition.AppendLine("   AND L201D.COMP_FLAG = 'O'");
            //適用終了日
            if (!string.IsNullOrWhiteSpace(query.PERIOD_END))
            {
                sqlCondition.AppendLine("   AND OCM.END_DATE <= TO_DATE(:periodEnd,'YYYY/MM/DD')");
                oraParams.Add("periodEnd", query.PERIOD_END);
            }
            //予算単位
            if (!string.IsNullOrWhiteSpace(query.BUDGET_UM))
            {
                //予算単位の指定ありの場合、予算単位の条件を追加する。
                sqlCondition.AppendLine("   AND L201D.BUDGET = :budget ");
                oraParams.Add("budget", query.BUDGET_UM);
            }
            //事業計画番号
            if (!string.IsNullOrWhiteSpace(query.BUSINESS_PLAN_NO))
            {
                //事業計画番号の指定ありの場合、事業計画番号の条件を追加する。
                sqlCondition.AppendLine("   AND L201D.BUSINESS_PLAN_NO = :business_plan_no ");
                oraParams.Add("business_plan_no", query.BUSINESS_PLAN_NO);
            }
            //プロジェクトコード
            if (!string.IsNullOrWhiteSpace(query.PROJECT_CODE))
            {
                //プロジェクトコードの指定ありの場合、プロジェクトコードの条件を指定する。
                sqlCondition.AppendLine("   AND L201D.PROJECT_CODE = :project_code ");
                oraParams.Add("project_code", query.PROJECT_CODE);
            }
            //プロジェクト種別（事業計画種別）
            if (!string.IsNullOrWhiteSpace(query.PROJECT_KB))
            {
                //プロジェクト種別の指定ありの場合、プロジェクト種別の条件を指定する。
                sqlCondition.AppendLine("   AND L201D.BUSINESS_PLAN_TYPE = :business_plan_type ");
                oraParams.Add("business_plan_type", query.PROJECT_KB);
            }
            //ステータス
            if (!string.IsNullOrWhiteSpace(query.STATUS))
            {
                //ステータスの指定ありの場合、ステータスの条件を指定する。
                sqlCondition.AppendLine("   AND L201D.STATUS = :status ");
                oraParams.Add("status", query.STATUS);
            }
            sqlCommand.AppendLine(sqlCondition.ToString());
            //今年度
            oraParams.Add("OK", "○");
            oraParams.Add("NG", "×");
            oraParams.Add("current_year", query.CurrentYear);
            //並び順：事業計画番号 昇順、作成年月 降順
            sqlCommand.AppendLine(" ORDER BY L201D.BUSINESS_PLAN_NO");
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
        private void ConvertValueForView(L0502Model model)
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
        public int GetGridCheckedRowCnt(L0502Model model, DataTable table)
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
            if (selectedKeys != null)
                //選択行を設定
                foreach (string key in selectedKeys)
                {
                    DataRow[] selectedRows = table.Select("L201_BUSINESS_PLAN_NO='" + key + "'");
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
        public int Update(L0502Model model)
        {
            int retCnt = 0;
            string businessPlanNo = string.Empty;
            string checkflg = string.Empty;
            DateTime? sysdate = GetSysdate();
            using (var trans = dao.BeginTrans())
                try
                {
                    foreach (DataRow row in model.Result.Table.Rows)
                    {
                        checkflg = StringUtil.ToStr(row["CHECKED"]);
                        //未選択行はスキップ
                        if (checkflg != "checked") continue;
                        businessPlanNo = StringUtil.ToStr(row["L201_BUSINESS_PLAN_NO"]);
                        int cnt = this.UpdateL201(model, businessPlanNo);
                        if (cnt == 0)
                            throw new ApplicationException("Updated.");
                        retCnt = retCnt + cnt;
                        int selectRetCnt = GetApprovalNoCntByBPlanNo(businessPlanNo);
                        if (selectRetCnt >= 1)
                        {
                            cnt = this.UpdateL205(model, businessPlanNo);
                            //更新結果が0件、または、検索結果と一致しない場合
                            if (cnt == 0 || cnt != selectRetCnt)
                                throw new ApplicationException("Updated.");
                            retCnt = retCnt + cnt;
                        }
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
        /// 事業計画番号に一致する稟議決裁番号を取得する。
        /// </summary>
        /// <param name="approvalNo">事業計画番号</param>
        /// <returns></returns>
        public int GetApprovalNoCntByBPlanNo(string businessPlanNo)
        {
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("SELECT");
            sb.AppendLine("  L205D.APPROVAL_NO");
            sb.AppendLine("FROM");
            sb.AppendLine("  C_L205D L205D");
            sb.AppendLine("WHERE");
            sb.AppendLine("  L205D.CCN = :ccn ");
            sb.AppendLine("  AND L205D.BUSINESS_PLAN_NO   = :business_plan_no ");
            // パラメータ設定
            var parameters = new OracleParameters();
            //会社コード："PEVE"固定
            parameters.Add("ccn", SystemConst.CCN_DEFAULT);
            parameters.Add("business_plan_no", businessPlanNo);
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            var model = new CodeMasterModel(table);
            int cnt = table.Rows.Count;
            return cnt;
        }

        /// <summary>
        /// 事業計画ヘッダ情報更新処理(予算単位を更新）
        /// </summary>
        /// <param name="model">L0502Model</param>
        /// <param name="sysdate">システム日付</param>
        /// <returns>更新件数</returns>
        private int UpdateL201(L0502Model model, string businessPlanNo)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0502_U01");
            OracleParameters oraParam = new OracleParameters();
            // 更新値のセット
            oraParam.Add("budget", StringUtil.ToDbStrVal(model.Query.BUDGET_UM_CHANGED));
            oraParam.Add("budget_name", StringUtil.ToDbStrVal(model.Query.BUDGET_NAME_CHANGED));
            oraParam.Add("screen_id", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("user_id", StringUtil.ToDbStrVal(model.Query.UPDATE_ID));
            oraParam.Add("ccn", StringUtil.ToDbStrVal(SystemConst.CCN_DEFAULT));
            oraParam.Add("business_plan_no", StringUtil.ToDbStrVal(businessPlanNo));
            oraParam.Add("lock_datetime", model.Query.TimeStampDate + model.Query.TimeStampTime);
            return dao.Execute(sqlCommand.ToString(), oraParam);
        }

        /// <summary>
        /// 稟議決裁ヘッダ情報更新処理(予算単位を更新）
        /// </summary>
        /// <param name="model">L0502Model</param>
        /// <param name="sysdate">システム日付</param>
        /// <returns>更新件数</returns>
        private int UpdateL205(L0502Model model, string businessPlanNo)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0502_U02");
            OracleParameters oraParam = new OracleParameters();
            // 更新値のセット
            oraParam.Add("budget", StringUtil.ToDbStrVal(model.Query.BUDGET_UM_CHANGED));
            oraParam.Add("budget_name", StringUtil.ToDbStrVal(model.Query.BUDGET_NAME_CHANGED));
            oraParam.Add("screen_id", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("user_id", StringUtil.ToDbStrVal(model.Query.UPDATE_ID));
            oraParam.Add("ccn", StringUtil.ToDbStrVal(SystemConst.CCN_DEFAULT));
            oraParam.Add("business_plan_no", StringUtil.ToDbStrVal(businessPlanNo));
            oraParam.Add("lock_datetime", model.Query.TimeStampDate + model.Query.TimeStampTime);
            return dao.Execute(sqlCommand.ToString(), oraParam);
        }

        #endregion

    }
}