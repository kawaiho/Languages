using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;
using System.Text;

namespace Pevewap.Web.Transaction
{
    /// <summary>
    /// 事業計画集計一覧画面トランザクション
    /// </summary>
    public class L0103Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0103Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="isAll">全件取得</param>
        public void Search(L0103Model model, bool isAll = false)
        {
            DataTable selectResult = this.SelectList(model.Query);
            //合計件数を設定
            if (selectResult == null)
            {
                model.Query.TotalCount = 0;
                model.Query.BusinessPlanTotal = "0";
                model.Query.InternalExpenses = "0";
                model.Query.CurrTotal = "0";
            }
            else
            {
                model.Query.TotalCount = selectResult.Rows.Count;
                // 合計を設定
                model.Query.BusinessPlanTotal = selectResult.AsEnumerable().Sum(dr => DBNull.Value == dr["L202D_BUSINESS_PLAN_SUM"] ? 0 : Convert.ToInt64(dr["L202D_BUSINESS_PLAN_SUM"])).ToString("#,0");
                model.Query.InternalExpenses = selectResult.AsEnumerable().Sum(dr => DBNull.Value == dr["L202D_INTERNAL_EXPENSES_SUM"] ? 0 : Convert.ToInt64(dr["L202D_INTERNAL_EXPENSES_SUM"])).ToString("#,0");
                model.Query.CurrTotal = selectResult.AsEnumerable().Sum(dr => DBNull.Value == dr["CURR_SUM"] ? 0 : Convert.ToInt64(dr["CURR_SUM"])).ToString("#,0");
            }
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
            switch (model.Query.DISPLAY_AMT)
            {
                case SystemConst.DISPLAY_AMT.PLAN_AMT:
                    model.Result.DISPLAY_SUM.Title = "計画金額総合計";
                    break;
                case SystemConst.DISPLAY_AMT.APPROVED_AMT:
                    model.Result.DISPLAY_SUM.Title = "稟議決裁総合計";
                    break;
                case SystemConst.DISPLAY_AMT.ORDERED_AMT:
                    model.Result.DISPLAY_SUM.Title = "発注総合計";
                    break;
                case SystemConst.DISPLAY_AMT.CHECKED_AMT:
                    model.Result.DISPLAY_SUM.Title = "検収総合計";
                    break;
            }
            //検索結果を表示用に変換する。
            this.ConvertValueForView(model);
        }

        /// <summary>
        /// 事業計画ヘッダ情報のステータスを更新する。
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="userId">ユーザID</param>
        /// <param name="curStatus">ステータス</param>
        /// <param name="newStatus">変更後ステータス</param>
        /// <param name="isAll">true:全て</param>
        /// <returns>更新件数</returns>
        public int UpdateStatus(L0103Model model, string userId, string curStatus, string newStatus, bool isAll)
        {
            //更新対象の予算単位を取得する。
            List<Tuple<string, string>> targetKeys = new List<Tuple<string, string>>();
            // SQLファイルを読み込む。
            StringBuilder sbSelectSql = ReadSqlFile("SQL_L0103_S02");
            StringBuilder sbWhere = new StringBuilder();
            if (isAll)
            {
                //全件承認の場合、対象レコードを現在ステータスを条件に取得する。
                OracleParameters parameters = new OracleParameters();
                parameters.Add("ccn", SystemConst.CCN_DEFAULT);
                parameters.Add("STATUS", curStatus);
                DataTable selectTable = dao.Select(sbSelectSql.ToString().Replace("#WHERE#", sbWhere.ToString()), parameters);
                if (selectTable != null)
                    foreach (DataRow row in selectTable.Rows)
                        targetKeys.Add(new Tuple<string, string>(row["BUSINESS_PLAN_NO"].ToString(), row["BUDGET"].ToString()));
            }
            else
            {
                sbWhere.Append(" AND L201D.BUDGET = :BUDGET ");
                //対象レコードを事業計画番号と現在ステータスを条件に取得する。
                foreach (string selectedKey in model.SelectedKeys)
                {
                    OracleParameters parameters = new OracleParameters();
                    parameters.Add("ccn", SystemConst.CCN_DEFAULT);
                    parameters.Add("STATUS", curStatus);
                    parameters.Add("BUDGET", selectedKey);
                    DataTable selectTable = dao.Select(sbSelectSql.ToString().Replace("#WHERE#", sbWhere.ToString()), parameters);
                    if (selectTable != null && selectTable.Rows.Count > 0)
                        foreach (DataRow row in selectTable.Rows)
                            //現在ステータスと同じステータスのレコードを更新対象とする。
                            targetKeys.Add(new Tuple<string, string>(row["BUSINESS_PLAN_NO"].ToString(), row["BUDGET"].ToString()));
                }
            }
            // 更新処理
            var trans = dao.BeginTrans();
            try
            {
                StringBuilder sbUpdateSql = null;
                switch (newStatus)
                {
                    case SystemConst.STATUS.ACC_APPROVED:
                        sbUpdateSql = ReadSqlFile("SQL_L0103_U01");
                        break;
                    case SystemConst.STATUS.MODYFING:
                        sbUpdateSql = ReadSqlFile("SQL_L0103_U02");
                        break;
                }
                string sqlText = sbUpdateSql.ToString();
                //タイムスタンプが未設定の場合は現在日時を設定する。
                if (!model.Query.TimeStamp.HasValue)
                    model.Query.TimeStamp = GetSysdate();
                int cnt = 0;
                foreach (var key in targetKeys)
                {
                    OracleParameters parameters = new OracleParameters();
                    parameters.Add("ccn", SystemConst.CCN_DEFAULT);
                    parameters.Add("login_user", userId);
                    parameters.Add("program_id", model.ScreenId);
                    parameters.Add("business_plan_no", key.Item1);
                    parameters.Add("budget", key.Item2);
                    parameters.Add("newStatus", newStatus);
                    parameters.Add("curStatus", curStatus);
                    parameters.Add("lock_datetime", model.Query.TimeStampDate + model.Query.TimeStampTime);
                    cnt += dao.Execute(sqlText, parameters);
                }
                if (cnt < targetKeys.Count)
                {
                    //更新件数が対象件数より少ない場合は、排他エラーとする。
                    dao.RollbackTrans(trans);
                    return -1;
                }
                dao.CommitTrans(trans);
                return cnt;
            }
            catch (Exception)
            {
                dao.RollbackTrans(trans);
                throw;
            }
        }

        /// <summary>
        /// 事業計画集計一覧取得
        /// </summary>
        /// <param name="query">検索条件</param>
        /// <returns></returns>
        private DataTable SelectList(L0103Model.L0103Query query)
        {
            StringBuilder sql = null;
            StringBuilder sqlJoin = new StringBuilder();
            StringBuilder sqlWhere = new StringBuilder();
            OracleParameters oraParams = new OracleParameters();
            switch (query.DISPLAY_AMT)
            {
                case SystemConst.DISPLAY_AMT.PLAN_AMT:
                    sql = ReadSqlFile("SQL_L0103_S01");
                    break;
                case SystemConst.DISPLAY_AMT.APPROVED_AMT:
                    sql = ReadSqlFile("SQL_L0103_S03");
                    break;
                case SystemConst.DISPLAY_AMT.ORDERED_AMT:
                    sql = ReadSqlFile("SQL_L0103_S04");
                    break;
                case SystemConst.DISPLAY_AMT.CHECKED_AMT:
                    sql = ReadSqlFile("SQL_L0103_S05");
                    break;
            }
            //検索条件の指定
            sqlWhere.Append(" WHERE L201D.CCN = :ccn");
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            //完了フラグ
            if (!string.IsNullOrWhiteSpace(query.COMP_FLAG))
            {
                //完了フラグの指定ありの場合、完了フラグの条件を指定する。
                sqlWhere.Append(" AND L201D.COMP_FLAG = :comp_flag ");
                oraParams.Add("comp_flag", query.COMP_FLAG);
            }
            // 参照集約予算単位
            if (!query.RefAuth && query.RefBudget != null && query.RefBudget.Length > 0)
            {
                //参照権限なし、参照可能予算単位ありの場合
                sqlWhere.Append(" AND L201D.BUDGET IN (");
                bool isFirst = true;
                foreach (string refBudgetItem in query.RefBudget)
                {
                    if (isFirst)
                    {
                        sqlWhere.AppendFormat("'{0}'", refBudgetItem);
                        isFirst = false;
                    }
                    else
                        sqlWhere.AppendFormat(",'{0}'", refBudgetItem);
                }
                sqlWhere.Append(") ");
            }
            //予算単位
            if (!string.IsNullOrWhiteSpace(query.BUDGET_UM))
            {
                //予算単位の指定ありの場合、予算単位の条件を追加する。
                // Join句
                sqlJoin.Append(" LEFT JOIN USE_MST_ACC_DEP OCM ");
                sqlJoin.Append(" ON OCM.YEAR = :current_year ");
                sqlJoin.Append(" AND OCM.DEP_CODE = :budget ");
                // Where句
                sqlWhere.Append(" AND (L201D.BUDGET = :budget ");
                sqlWhere.Append("  OR L201D.BUDGET = OCM.DEP_CODE) ");
                oraParams.Add("current_year", query.CurrentYear);
                oraParams.Add("budget", query.BUDGET_UM);
            }
            //プロジェクトコード
            if (!string.IsNullOrWhiteSpace(query.PROJECT_CODE))
            {
                //プロジェクトコードの指定ありの場合、プロジェクトコードの条件を指定する。
                sqlWhere.Append(" AND L201D.PROJECT_CODE = :project_code ");
                oraParams.Add("project_code", query.PROJECT_CODE);
            }
            //プロジェクト種別（事業計画種別）
            if (!string.IsNullOrWhiteSpace(query.PROJECT_KB))
            {
                //プロジェクト種別の指定ありの場合、プロジェクト種別の条件を指定する。
                sqlWhere.Append(" AND L201D.BUSINESS_PLAN_TYPE = :business_plan_type ");
                oraParams.Add("business_plan_type", query.PROJECT_KB);
            }
            //ステータス
            if (!string.IsNullOrWhiteSpace(query.STATUS))
            {
                //ステータスの指定ありの場合、ステータスの条件を指定する。
                sqlWhere.Append(" AND L201D.STATUS = :status ");
                oraParams.Add("status", query.STATUS);
            }
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            string sqlText = sql.ToString().Replace("#WHERE#", sqlWhere.ToString()).Replace("#JOIN#", sqlJoin.ToString());
            DataTable result = dao.Select(sqlText, oraParams);
            //タイムスタンプを設定
            query.TimeStamp = GetSysdate();
            return result;
        }

        /// <summary>
        /// DB取得値をView表示形式に変換
        /// </summary>
        /// <param name="model"></param>
        private void ConvertValueForView(L0103Model model)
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

        #endregion

    }
}
