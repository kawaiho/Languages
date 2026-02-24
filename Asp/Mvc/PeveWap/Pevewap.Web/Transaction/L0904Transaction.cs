using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using System.Data;
using System.Text;

namespace Pevewap.Web.Transaction
{
    public class L0904Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0904Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="isAll">全件取得</param>
        public void Search(L0904Model model, bool isAll = false)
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
            this.ConvertValueForView(model.Result);
        }

        /// <summary>
        /// 稟議決裁明細情報取得
        /// </summary>
        /// <param name="query">検索条件</param>
        /// <returns></returns>
        private DataTable SelectList(L0904Model.L0904Query query)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0904_S01");
            StringBuilder sqlCondition = new StringBuilder();
            OracleParameters oraParams = new OracleParameters();
            //検索条件の指定
            sqlCondition.AppendLine(" WHERE ");
            //会社コード
            sqlCondition.AppendLine(" C_L205D.CCN = :ccn");
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            //稟議決裁番号
            if (!string.IsNullOrWhiteSpace(query.APPROVAL_NO))
            {
                sqlCondition.AppendLine("    AND C_L205D.APPROVAL_NO LIKE :approvalNo ");
                string approvalNo = query.APPROVAL_NO + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.APPROVAL_NO_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    approvalNo = "%" + approvalNo;
                oraParams.Add("approvalNo", approvalNo);
            }
            //稟議枝番
            if (!string.IsNullOrWhiteSpace(query.APPROVAL_BNO))
            {
                sqlCondition.AppendLine("    AND C_L206D.APPROVAL_BNO = :approvalBNo ");
                oraParams.Add("approvalBNo", query.APPROVAL_BNO);
            }
            //稟議種別
            if (!string.IsNullOrWhiteSpace(query.APPROVAL_TYPE))
            {
                sqlCondition.AppendLine("    AND C_L205D.APPROVAL_TYPE = :approvalType ");
                oraParams.Add("approvalType", query.APPROVAL_TYPE);
            }
            //稟議名称
            if (!string.IsNullOrWhiteSpace(query.APPROVAL_NAME))
            {
                sqlCondition.AppendLine("    AND C_L205D.APPROVAL_NAME LIKE :approvalName ");
                string approvalName = query.APPROVAL_NAME + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.APPROVAL_NAME_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    approvalName = "%" + approvalName;
                oraParams.Add("approvalName", approvalName);
            }
            //案件名称
            if (!string.IsNullOrWhiteSpace(query.SUBJECT_NAME))
            {
                sqlCondition.AppendLine("    AND C_L206D.SUBJECT_NAME LIKE :subjectName ");
                string subjectName = query.SUBJECT_NAME + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.SUBJECT_NAME_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    subjectName = "%" + subjectName;
                oraParams.Add("subjectName", subjectName);
            }
            //起案予算単位
            if (!string.IsNullOrWhiteSpace(query.DRAFT_BUDGET))
            {
                sqlCondition.AppendLine("    AND C_L205D.DRAFT_BUDGET = :dbudget ");
                oraParams.Add("dbudget", query.DRAFT_BUDGET);
            }
            //発注予算単位
            if (!string.IsNullOrWhiteSpace(query.CONTRACT_BUDGET))
            {
                sqlCondition.AppendLine("    AND C_L206D.CONTRACT_BUDGET = :cbudget ");
                oraParams.Add("cbudget", query.CONTRACT_BUDGET);
            }
            //事業計画番号
            if (!string.IsNullOrWhiteSpace(query.BUSINESS_PLAN_NO))
            {
                sqlCondition.AppendLine("    AND C_L205D.BUSINESS_PLAN_NO = :bisinessPlanNo ");
                oraParams.Add("bisinessPlanNo", query.BUSINESS_PLAN_NO);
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
                sqlCondition.AppendLine("    AND C_L205D.PERIOD_END <= TO_DATE(:periodEnd,'YYYY/MM/DD')");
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
                sqlCondition.AppendLine(" AND C_L205D.PURPOSE_L_CLASS = :purpose_l_class ");
                oraParams.Add("purpose_l_class", query.PURPOSE_L_CLASS);
            }
            //投資目的小分類
            if (!string.IsNullOrWhiteSpace(query.PURPOSE_S_CLASS))
            {
                sqlCondition.AppendLine(" AND C_L205D.PURPOSE_S_CLASS = :purpose_s_class ");
                oraParams.Add("purpose_s_class", query.PURPOSE_S_CLASS);
            }
            //投資目的その他
            if (!string.IsNullOrWhiteSpace(query.PURPOSE_OTHER))
            {
                sqlCondition.AppendLine(" AND C_L205D.PURPOSE_NOTE LIKE :purpose_note ");
                string purposeOther = query.PURPOSE_OTHER + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.PURPOSE_OTHER_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    purposeOther = "%" + purposeOther;
                oraParams.Add("purpose_note", purposeOther);
            }
            //期間延長有無
            if (!string.IsNullOrWhiteSpace(query.EXTEND_FLAG))
            {
                sqlCondition.AppendLine("    AND C_L205D.EXTEND_FLAG = :extendFlg ");
                //0:なしの場合は、空白を指定する
                if ("0" == query.EXTEND_FLAG)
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
            //発注状況 なしにのみチェックがある(画面.発注なし=True かつ 画面.発注あり=Falseの)場合
            if (query.CHECKED_FLAG_NO_ORDERED && !query.CHECKED_FLAG_ORDERED)
                sqlCondition.AppendLine("    AND C_L206D.ORDERED_AMT = 0 ");
            //発注状況 ありにのみチェックがある(画面.発注なし=False かつ 画面.発注あり=Trueの)場合
            if (!query.CHECKED_FLAG_NO_ORDERED && query.CHECKED_FLAG_ORDERED)
                sqlCondition.AppendLine("    AND C_L206D.ORDERED_AMT <> 0 ");
            //検収状況 なしにのみチェックがある(画面.検収なし=True かつ 画面.検収あり=Falseの)場合
            if (query.CHECKED_FLAG_NO_CHECKED && !query.CHECKED_FLAG_CHECKED)
                sqlCondition.AppendLine("    AND C_L206D.CHECKED_AMT = 0 ");
            //検収状況 ありにのみチェックがある(画面.検収なし=False かつ 画面.検収あり=Trueの)場合
            if (!query.CHECKED_FLAG_NO_CHECKED && query.CHECKED_FLAG_CHECKED)
                sqlCondition.AppendLine("    AND C_L206D.CHECKED_AMT <> 0 ");
            sqlCommand.AppendLine(sqlCondition.ToString());
            //並び順：事業計画番号
            sqlCommand.AppendLine(" ORDER BY C_L206D.APPROVAL_NO, C_L206D.APPROVAL_BNO ");
            DataTable result = dao.Select(sqlCommand.ToString(), oraParams);
            return result;
        }

        /// <summary>
        /// DB取得値をView表示形式に変換
        /// </summary>
        /// <param name="model"></param>
        private void ConvertValueForView(L0904Model model)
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