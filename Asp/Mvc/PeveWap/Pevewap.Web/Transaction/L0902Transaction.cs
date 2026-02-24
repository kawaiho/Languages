using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using System.Data;
using System.Text;

namespace Pevewap.Web.Transaction
{
    public class L0902Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0902Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="isAll">全件取得</param>
        public void Search(L0902Model model, bool isAll = false)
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
            //ROWNUMの値を1から振り直す。
            int rownum = 1;
            foreach (DataRow row in model.Result.Table.Rows) row["ROWNUM"] = rownum++;
            //検索結果を表示用に変換する。
            this.ConvertValueForView(model);
        }

        /// <summary>
        /// 予算単位情報取得
        /// </summary>
        /// <param name="query">検索条件</param>
        /// <returns></returns>
        private DataTable SelectList(L0902Model.L0902Query query)
        {
            DataTable dt;
            if (query.SELECT_KB == SystemConst.BUDGET_SELECT_KB.NO_LIMIT || query.SELECT_KB == SystemConst.BUDGET_SELECT_KB.MAST_CONTRACT)
                dt = this.SelectByMasterOrNoLimit(query);
            else
                dt = this.SelectByTranData(query);
            return dt;
        }

        /// <summary>
        /// 絞り込み区分"1"、"2"の処理を行う。
        /// </summary>
        /// <returns></returns>
        private DataTable SelectByMasterOrNoLimit(L0902Model.L0902Query query)
        {
            StringBuilder sql = ReadSqlFile("SQL_L0902_S01");
            StringBuilder sqlWhere = new StringBuilder();
            OracleParameters oraParams = new OracleParameters();
            // 絞り込み区分が"2"(※マスタから抽出)の場合
            StringBuilder sqlJoinMst = new StringBuilder();
            if (query.SELECT_KB == SystemConst.BUDGET_SELECT_KB.MAST_CONTRACT)
            {
                sqlJoinMst.Append(" INNER JOIN USE_MST_CHARGE_01_A T3 ");
                sqlJoinMst.Append(" ON T1.DEP_CODE = T3.CODE ");
            }
            sqlWhere.Append(" WHERE T1.YEAR =  :current_y");
            oraParams.Add("current_y", query.CurrentYear);
            // 予算単位
            if (!string.IsNullOrWhiteSpace(query.BUDGET_UM))
            {
                sqlWhere.Append(" AND T1.DEP_CODE LIKE :depCode ");
                // 前方一致
                string budget = query.BUDGET_UM + "%";
                // 部分一致の場合
                if (query.BUDGET_UM_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    budget = "%" + budget;
                oraParams.Add("depCode", budget);
            }
            // 予算単位名称
            if (!string.IsNullOrWhiteSpace(query.BUDGET_NAME))
            {
                sqlWhere.Append(" AND T1.DEP_NAME LIKE :depName ");
                // 前方一致
                string budgetName = query.BUDGET_NAME + "%";
                // 部分一致の場合
                if (query.BUDGET_NAME_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    budgetName = "%" + budgetName;
                oraParams.Add("depName", budgetName);
            }
            //適用開始期間終了が入力されていれば、条件に加える。
            if (query.APPLY_PERIOD_TO != null)
            {
                sqlWhere.AppendLine(" AND T1.START_DATE <= TO_DATE(:endDate,'YYYY/MM/DD') ");
                oraParams.Add("endDate", query.APPLY_PERIOD_TO);
            }
            //適用開始期間開始が入力されていれば、条件に加える。
            if (query.APPLY_PERIOD_FROM != null)
            {
                sqlWhere.AppendLine(" AND T1.END_DATE >= TO_DATE(:startDate,'YYYY/MM/DD') ");
                oraParams.Add("startDate", query.APPLY_PERIOD_FROM);
            }
            // 集約予算単位
            if (!string.IsNullOrWhiteSpace(query.TOP_BUDGET))
            {
                sqlWhere.Append(" AND T1.S_DEP_CODE LIKE :sumDepCode ");
                // 前方一致
                string budget = query.TOP_BUDGET + "%";
                // 部分一致の場合
                if (query.TOP_BUDGET_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    budget = "%" + budget;
                oraParams.Add("sumDepCode", budget);
            }
            // 集約予算単位名称
            if (!string.IsNullOrWhiteSpace(query.TOP_BUDGET_NAME))
            {
                sqlWhere.Append(" AND T2.DEP_NAME LIKE :sumDepName ");
                // 前方一致
                string budgetName = query.TOP_BUDGET_NAME + "%";
                // 部分一致の場合
                if (query.TOP_BUDGET_NAME_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    budgetName = "%" + budgetName;
                oraParams.Add("sumDepName", budgetName);
            }
            //適用開始期間終了（集約）が入力されていれば、条件に加える。
            if (query.TOP_BUDGET_APPLY_PERIOD_TO != null)
            {
                sqlWhere.AppendLine(" AND T2.START_DATE <= TO_DATE(:sumEndDate,'YYYY/MM/DD') ");
                oraParams.Add("sumEndDate", query.TOP_BUDGET_APPLY_PERIOD_TO);
            }
            //適用開始期間開始（集約）が入力されていれば、条件に加える。
            if (query.TOP_BUDGET_APPLY_PERIOD_FROM != null)
            {
                sqlWhere.AppendLine(" AND T2.END_DATE >= TO_DATE(:sumStartDate,'YYYY/MM/DD') ");
                oraParams.Add("sumStartDate", query.TOP_BUDGET_APPLY_PERIOD_FROM);
            }
            string sqlText = sql.ToString().Replace("#WHERE#", sqlWhere.ToString()).Replace("#JOIN_MST#", sqlJoinMst.ToString());
            return dao.Select(sqlText, oraParams);
        }

        /// <summary>
        /// 絞り込み区分"3","4"の処理を行う。
        /// </summary>
        /// <returns></returns>
        private DataTable SelectByTranData(L0902Model.L0902Query query)
        {
            StringBuilder sql = new StringBuilder();
            string kb = query.SELECT_KB;
            if (kb == SystemConst.BUDGET_SELECT_KB.TRAN_BUSINESS)
                sql = ReadSqlFile("SQL_L0902_S02");
            else if (kb == SystemConst.BUDGET_SELECT_KB.TRAN_APPROVAL)
                sql = ReadSqlFile("SQL_L0902_S03");
            StringBuilder sqlWhere = new StringBuilder();
            OracleParameters oraParams = new OracleParameters();
            oraParams.Add("current_y", query.CurrentYear);
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            sqlWhere.Append(" WHERE 1=1 ");
            // 予算単位
            if (!string.IsNullOrWhiteSpace(query.BUDGET_UM))
            {
                if (kb == SystemConst.BUDGET_SELECT_KB.TRAN_BUSINESS)
                    sqlWhere.Append(" AND T3.BUDGET LIKE :budget ");
                else if (kb == SystemConst.BUDGET_SELECT_KB.TRAN_APPROVAL)
                    sqlWhere.Append(" AND T3.CONTRACT_BUDGET LIKE :budget ");
                // 前方一致
                string budget = query.BUDGET_UM + "%";
                // 部分一致の場合
                if (query.BUDGET_UM_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    budget = "%" + budget;
                oraParams.Add("budget", budget);
            }
            // 予算単位名称
            if (!string.IsNullOrWhiteSpace(query.BUDGET_NAME))
            {
                if (kb == SystemConst.BUDGET_SELECT_KB.TRAN_BUSINESS)
                    sqlWhere.Append(" AND T3.BUDGET_NAME LIKE :budgetName ");
                else if (kb == SystemConst.BUDGET_SELECT_KB.TRAN_APPROVAL)
                    sqlWhere.Append(" AND T3.CONTRACT_BUDGET_NAME LIKE :budgetName ");
                // 前方一致
                string budgetName = query.BUDGET_NAME + "%";
                // 部分一致の場合
                if (query.BUDGET_NAME_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    budgetName = "%" + budgetName;
                oraParams.Add("budgetName", budgetName);
            }
            //適用開始期間終了が入力されていれば、条件に加える。
            if (query.APPLY_PERIOD_TO != null)
            {
                sqlWhere.AppendLine(" AND T1.START_DATE <= TO_DATE(:endDate,'YYYY/MM/DD') ");
                oraParams.Add("endDate", query.APPLY_PERIOD_TO);
            }
            //適用開始期間開始が入力されていれば、条件に加える。
            if (query.APPLY_PERIOD_FROM != null)
            {
                sqlWhere.AppendLine(" AND T1.END_DATE >= TO_DATE(:startDate,'YYYY/MM/DD') ");
                oraParams.Add("startDate", query.APPLY_PERIOD_FROM);
            }
            // 集約予算単位
            if (!string.IsNullOrWhiteSpace(query.TOP_BUDGET))
            {
                sqlWhere.Append(" AND T1.S_DEP_CODE LIKE :sumDepCode ");
                // 前方一致
                string budget = query.TOP_BUDGET + "%";
                // 部分一致の場合
                if (query.TOP_BUDGET_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    budget = "%" + budget;
                oraParams.Add("sumDepCode", budget);
            }
            // 集約予算単位名称
            if (!string.IsNullOrWhiteSpace(query.TOP_BUDGET_NAME))
            {
                sqlWhere.Append(" AND T2.DEP_NAME LIKE :sumDepName ");
                // 前方一致
                string budgetName = query.TOP_BUDGET_NAME + "%";
                // 部分一致の場合
                if (query.TOP_BUDGET_NAME_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    budgetName = "%" + budgetName;
                oraParams.Add("sumDepName", budgetName);
            }
            //適用開始期間終了（集約）が入力されていれば、条件に加える。
            if (query.TOP_BUDGET_APPLY_PERIOD_TO != null)
            {
                sqlWhere.AppendLine("AND T2.START_DATE <= TO_DATE(:sumEndDate,'YYYY/MM/DD') ");
                oraParams.Add("sumEndDate", query.TOP_BUDGET_APPLY_PERIOD_TO);
            }
            //適用開始期間開始（集約）が入力されていれば、条件に加える。
            if (query.TOP_BUDGET_APPLY_PERIOD_FROM != null)
            {
                sqlWhere.AppendLine(" AND T2.END_DATE >= TO_DATE(:sumStartDate,'YYYY/MM/DD') ");
                oraParams.Add("sumStartDate", query.TOP_BUDGET_APPLY_PERIOD_FROM);
            }
            string sqlText = sql.ToString().Replace("#WHERE#", sqlWhere.ToString());
            return dao.Select(sqlText, oraParams);
        }

        /// <summary>
        /// DB取得値をView表示形式に変換
        /// </summary>
        /// <param name="model"></param>
        private void ConvertValueForView(L0902Model model)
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