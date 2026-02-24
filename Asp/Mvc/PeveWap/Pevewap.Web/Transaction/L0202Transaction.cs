using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using System.Data;
using System.Text;

namespace Pevewap.Web.Transaction
{
    /// <summary>
    /// 稟議決裁照会画面トランザクション
    /// </summary>
    public class L0202Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0202Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>検索結果</returns>
        public void Search(L0202Model model, bool isAll = false)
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
            ConvertValueForView(model);
        }

        /// <summary>
        /// 稟議決裁情報一覧取得
        /// </summary>
        /// <param name="query"></param>
        /// <returns></returns>
        private DataTable SelectList(L0202Model.L0202Query query)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0202_S01");
            StringBuilder sqlCondition = new StringBuilder();
            StringBuilder sqlOrder = new StringBuilder();
            OracleParameters oraParams = new OracleParameters();
            // 内部結合 C_L206D 稟議決裁明細情報  ----START ↓↓↓----
            sqlCondition.AppendLine("");
            sqlCondition.AppendLine("  INNER JOIN ( ");
            sqlCondition.AppendLine("     SELECT ");
            sqlCondition.AppendLine("         C_L206D.CCN ");
            sqlCondition.AppendLine("        ,C_L206D.APPROVAL_NO ");
            sqlCondition.AppendLine("     FROM ");
            sqlCondition.AppendLine("         C_L206D ");
            //参照権限あり、画面.発注予算単位ありの場合
            if (query.RefAuth && query.CONTRACT_BUDGET != null)
            {
                sqlCondition.AppendLine("     WHERE ");
                sqlCondition.AppendLine("         C_L206D.CONTRACT_BUDGET = :cbudget ");
                oraParams.Add("cbudget", query.CONTRACT_BUDGET);
            }
            //参照権限なし、画面.発注予算単位なし、参照可能予算単位ありの場合
            if (!query.RefAuth && query.CONTRACT_BUDGET == null && query.RefIssueBudget != null && query.RefIssueBudget.Length > 0)
            {
                sqlCondition.AppendLine("     WHERE ");
                sqlCondition.AppendLine("         C_L206D.CONTRACT_BUDGET IN (");
                bool isFirst = true;
                foreach (string refIssueBudgetItem in query.RefIssueBudget)
                    if (isFirst)
                    {
                        sqlCondition.AppendLine("         " + "'" + refIssueBudgetItem + "'");
                        isFirst = false;
                    }
                    else
                        sqlCondition.AppendLine("        " + ",'" + refIssueBudgetItem + "'");
                sqlCondition.AppendLine(") ");
            }
            //参照権限なし、画面.発注予算単位ありの場合
            if (!query.RefAuth && query.CONTRACT_BUDGET != null)
            {
                sqlCondition.AppendLine("     WHERE ");
                sqlCondition.AppendLine("         C_L206D.CONTRACT_BUDGET = :cbudget ");
                oraParams.Add("cbudget", query.CONTRACT_BUDGET);
                //参照可能予算単位ありの場合
                if (query.RefIssueBudget != null && query.RefIssueBudget.Length > 0)
                {
                    sqlCondition.AppendLine("       AND C_L206D.CONTRACT_BUDGET IN (");
                    bool isFirst = true;
                    foreach (string refIssueBudgetItem in query.RefIssueBudget)
                        if (isFirst)
                        {
                            sqlCondition.AppendLine("         " + "'" + refIssueBudgetItem + "'");
                            isFirst = false;
                        }
                        else
                            sqlCondition.AppendLine("        " + ",'" + refIssueBudgetItem + "'");
                    sqlCondition.AppendLine(") ");
                }
            }
            sqlCondition.AppendLine("     GROUP BY ");
            sqlCondition.AppendLine("         C_L206D.CCN ");
            sqlCondition.AppendLine("        ,C_L206D.APPROVAL_NO ");
            sqlCondition.AppendLine("     ) C_L206D ");
            sqlCondition.AppendLine("     ON C_L205D.CCN = C_L206D.CCN ");
            sqlCondition.AppendLine("    AND C_L205D.APPROVAL_NO = C_L206D.APPROVAL_NO ");
            // 内部結合 C_L206D 稟議決裁明細情報  ----END    ↑↑↑----
            // 抽出条件                           ----START  ↓↓↓----
            //会社コード："PEVE"固定
            sqlCondition.AppendLine("  WHERE C_L205D.CCN = :ccn ");
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            //事業計画番号
            if (!string.IsNullOrWhiteSpace(query.BUSINESS_PLAN_NO))
            {
                sqlCondition.AppendLine("    AND C_L205D.BUSINESS_PLAN_NO = :bisinessPlanNo ");
                oraParams.Add("bisinessPlanNo", query.BUSINESS_PLAN_NO);
            }
            //稟議決裁番号
            if (!string.IsNullOrWhiteSpace(query.APPROVAL_NO))
            {
                sqlCondition.AppendLine("    AND C_L205D.APPROVAL_NO = :approvalNo ");
                oraParams.Add("approvalNo", query.APPROVAL_NO);
            }
            //稟議種別
            if (!string.IsNullOrWhiteSpace(query.APPROVAL_TYPE))
            {
                sqlCondition.AppendLine("    AND C_L205D.APPROVAL_TYPE = :approvalType ");
                oraParams.Add("approvalType", query.APPROVAL_TYPE);
            }
            //期間開始
            if (!string.IsNullOrWhiteSpace(query.PERIOD_BEG))
            {
                sqlCondition.AppendLine("    AND C_L205D.PERIOD_BEG >= TO_DATE(:periodBeg,'YYYY/MM/DD')");
                oraParams.Add("periodBeg", query.PERIOD_BEG);
            }
            //期間終了
            if (!string.IsNullOrWhiteSpace(query.PERIOD_END))
            {
                sqlCondition.AppendLine("    AND C_L205D.PERIOD_END >= TO_DATE(:periodEnd,'YYYY/MM/DD')");
                oraParams.Add("periodEnd", query.PERIOD_END);
            }
            //費目
            if (!string.IsNullOrWhiteSpace(query.APPROVAL_ITEM))
            {
                sqlCondition.AppendLine("    AND C_L205D.APPROVAL_ITEM = :approvalItem ");
                oraParams.Add("approvalItem", query.APPROVAL_ITEM);
            }
            //投資目的大分類
            if (!string.IsNullOrWhiteSpace(query.PURPOSE_L_CLASS))
            {
                sqlCondition.AppendLine("    AND C_L205D.PURPOSE_L_CLASS = :purpseL ");
                oraParams.Add("purpseL", query.PURPOSE_L_CLASS);
            }
            //投資目的小分類
            if (!string.IsNullOrWhiteSpace(query.PURPOSE_S_CLASS))
            {
                sqlCondition.AppendLine("    AND C_L205D.PURPOSE_S_CLASS = :purpseS ");
                oraParams.Add("purpseS", query.PURPOSE_S_CLASS);
            }
            //投資目的その他
            if (!string.IsNullOrWhiteSpace(query.PURPOSE_NOTE))
            {
                //投資目的その他の指定ありの場合、投資目的その他の条件を指定する。
                sqlCondition.AppendLine(" AND C_L205D.PURPOSE_NOTE LIKE :purpose_other ");
                string purposeOther = query.PURPOSE_NOTE + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.PURPOSE_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    purposeOther = "%" + purposeOther;
                oraParams.Add("purpose_other", purposeOther);
            }
            //期間延長有無
            if (!string.IsNullOrWhiteSpace(query.EXTEND_FLAG))
            {
                sqlCondition.AppendLine("    AND C_L205D.EXTEND_FLAG = :extendFlg ");
                if ("0" == query.EXTEND_FLAG)
                    //0:なしの場合は、空白を指定する
                    oraParams.Add("extendFlg", " ");
                else
                    oraParams.Add("extendFlg", query.EXTEND_FLAG);
            }
            //完了フラグ
            if (!string.IsNullOrWhiteSpace(query.COMP_FLAG))
            {
                sqlCondition.AppendLine("    AND C_L205D.COMP_FLAG = :compFlg ");
                oraParams.Add("compFlg", query.COMP_FLAG);
            }
            //参照権限あり、画面.起案予算単位ありの場合
            if (query.RefAuth && query.DRAFT_BUDGET != null)
            {
                sqlCondition.AppendLine("    AND C_L205D.DRAFT_BUDGET = :dbudget ");
                oraParams.Add("dbudget", query.DRAFT_BUDGET);
            }
            //参照権限なし、画面.起案予算単位なし、参照可能予算単位ありの場合
            if (!query.RefAuth && query.DRAFT_BUDGET == null && query.RefBudget != null && query.RefBudget.Length > 0)
            {
                sqlCondition.AppendLine("    AND C_L205D.DRAFT_BUDGET IN (");
                bool isFirst = true;
                foreach (string refBudgetItem in query.RefBudget)
                    if (isFirst)
                    {
                        sqlCondition.AppendLine("        " + "'" + refBudgetItem + "'");
                        isFirst = false;
                    }
                    else
                        sqlCondition.AppendLine("       " + ",'" + refBudgetItem + "'");
                sqlCondition.AppendLine(") ");
            }
            //参照権限なし、画面.起案予算単位ありの場合
            if (!query.RefAuth && query.DRAFT_BUDGET != null)
            {
                sqlCondition.AppendLine("    AND C_L205D.DRAFT_BUDGET = :dbudget ");
                oraParams.Add("dbudget", query.DRAFT_BUDGET);
                //参照可能予算単位ありの場合
                if (query.RefBudget != null && query.RefBudget.Length > 0)
                {
                    sqlCondition.AppendLine("    AND C_L205D.DRAFT_BUDGET IN (");
                    bool isFirst = true;
                    foreach (string refBudgetItem in query.RefBudget)
                        if (isFirst)
                        {
                            sqlCondition.AppendLine("        " + "'" + refBudgetItem + "'");
                            isFirst = false;
                        }
                        else
                            sqlCondition.AppendLine("       " + ",'" + refBudgetItem + "'");
                    sqlCondition.AppendLine(") ");
                }
            }
            // 抽出条件                           ----END    ↑↑↑----
            sqlCommand.AppendLine(sqlCondition.ToString());
            //ソート順
            sqlOrder.AppendLine("  ORDER BY ");
            sqlOrder.AppendLine("     C_L205D.APPROVAL_NO ");
            sqlCommand.AppendLine(sqlOrder.ToString());
            DataTable result = dao.Select(sqlCommand.ToString(), oraParams.ToArray());
            //タイムスタンプを設定
            query.TimeStamp = GetSysdate();
            return result;
        }

        /// <summary>
        /// DB取得値をView表示形式に変換
        /// </summary>
        /// <param name="model"></param>
        private void ConvertValueForView(L0202Model model)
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
                        case ResultColumn.TYPE.YEAR_MONTH_DAY:
                            //列タイプ：年月日の場合は中央寄せで表示する。
                            clm.Align = ResultColumn.ALIGN.CENTER;
                            break;
                    }
                }
        }

        #endregion

    }
}
