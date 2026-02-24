using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using System.Data;
using System.Text;

namespace Pevewap.Web.Transaction
{
    public class L0901Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0901Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="isAll">全件取得するかどうか</param>
        public void Search(L0901Model model, bool isAll = false)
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
            foreach (DataRow row in model.Result.Table.Rows)
                row["ROWNUM"] = rownum++;
            //検索結果を表示用に変換する。
            this.ConvertValueForView(model.Result);
        }

        /// <summary>
        /// 取得
        /// </summary>
        /// <param name="query">検索条件</param>
        /// <returns></returns>
        private DataTable SelectList(L0901Model.L0901Query query)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0901_S01");
            StringBuilder sqlCondition = new StringBuilder();
            OracleParameters oraParams = new OracleParameters();
            //検索条件の指定
            sqlCondition.AppendLine(" WHERE ");
            //会社コード
            sqlCondition.AppendLine(" L201D.CCN = :ccn");
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            //予算単位
            if (!string.IsNullOrWhiteSpace(query.BUDGET_UM))
            {
                sqlCondition.AppendLine(" AND L201D.BUDGET = :budget ");
                oraParams.Add("budget", query.BUDGET_UM);
            }
            //予算種別
            if (!string.IsNullOrWhiteSpace(query.BUDGET_TYPE))
            {
                sqlCondition.AppendLine(" AND L201D.BUDGET_TYPE = :budget_type ");
                oraParams.Add("budget_type", query.BUDGET_TYPE);
            }
            //事業計画番号
            if (!string.IsNullOrWhiteSpace(query.BUSINESS_PLAN_NO))
            {
                //指定ありの場合、条件を追加する。
                sqlCondition.AppendLine(" AND L201D.BUSINESS_PLAN_NO LIKE :business_plan_no ");
                string businessPlanNo = query.BUSINESS_PLAN_NO + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.BUSINESS_PLAN_NO_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    businessPlanNo = "%" + businessPlanNo;
                oraParams.Add("business_plan_no", businessPlanNo);
            }
            //期間
            if (!string.IsNullOrWhiteSpace(query.PERIOD))
            {
                sqlCondition.AppendLine(" AND L201D.PERIOD_BEG <= :period ");
                sqlCondition.AppendLine(" AND L201D.PERIOD_END >= :period ");
                oraParams.Add("period", query.PERIOD);
            }
            //計画名称
            if (!string.IsNullOrWhiteSpace(query.PLAN_NAME))
            {
                //指定ありの場合、条件を追加する。
                sqlCondition.AppendLine(" AND L201D.PLAN_NAME LIKE :plan_name ");
                string planName = query.PLAN_NAME + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.PLAN_NAME_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    planName = "%" + planName;
                oraParams.Add("plan_name", planName);
            }
            //プロジェクトコード
            if (!string.IsNullOrWhiteSpace(query.PROJECT_CODE))
            {
                sqlCondition.AppendLine(" AND L201D.PROJECT_CODE = :project_code ");
                oraParams.Add("project_code", query.PROJECT_CODE);
            }
            //プロジェクト種別（事業計画種別）
            if (!string.IsNullOrWhiteSpace(query.PROJECT_KB))
            {
                sqlCondition.AppendLine(" AND L201D.BUSINESS_PLAN_TYPE = :business_plan_type ");
                oraParams.Add("business_plan_type", query.PROJECT_KB);
            }
            //ステータス
            if (!string.IsNullOrWhiteSpace(query.STATUS))
            {
                sqlCondition.AppendLine(" AND L201D.STATUS = :status ");
                oraParams.Add("status", query.STATUS);
            }
            //完了フラグ
            if (!string.IsNullOrWhiteSpace(query.COMP_FLAG))
            {
                sqlCondition.AppendLine(" AND L201D.COMP_FLAG = :comp_flag ");
                oraParams.Add("comp_flag", query.COMP_FLAG);
            }
            //期間延長有無フラグ
            if (!string.IsNullOrWhiteSpace(query.EXTEND_FLAG))
            {
                sqlCondition.AppendLine(" AND L201D.EXTEND_FLAG = :extend_flag ");
                oraParams.Add("extend_flag", query.EXTEND_FLAG);
            }
            //臨時作成フラグ
            if (!string.IsNullOrWhiteSpace(query.EXTRA_FLAG))
            {
                sqlCondition.AppendLine(" AND L201D.EXTRA_FLAG = :extra_flag ");
                oraParams.Add("extra_flag", query.EXTRA_FLAG);
            }
            //投資目的大分類
            if (!string.IsNullOrWhiteSpace(query.PURPOSE_L_CLASS))
            {
                sqlCondition.AppendLine(" AND L201D.PURPOSE_L_CLASS = :purpose_l_class ");
                oraParams.Add("purpose_l_class", query.PURPOSE_L_CLASS);
            }
            //投資目的小分類
            if (!string.IsNullOrWhiteSpace(query.PURPOSE_S_CLASS))
            {
                sqlCondition.AppendLine(" AND L201D.PURPOSE_S_CLASS = :purpose_s_class ");
                oraParams.Add("purpose_s_class", query.PURPOSE_S_CLASS);
            }
            //投資目的その他
            if (!string.IsNullOrWhiteSpace(query.PURPOSE_OTHER))
            {
                sqlCondition.AppendLine(" AND L201D.PURPOSE_OTHER LIKE :purpose_other ");
                string purposeOther = query.PURPOSE_OTHER + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.PURPOSE_OTHER_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    purposeOther = "%" + purposeOther;
                oraParams.Add("purpose_other", purposeOther);
            }
            //任意入力欄１
            if (!string.IsNullOrWhiteSpace(query.FREE_NOTE1))
            {
                sqlCondition.AppendLine(" AND L201D.FREE_NOTE1 LIKE :free_note1 ");
                string freeNote1 = query.FREE_NOTE1 + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.FREE_NOTE1_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    freeNote1 = "%" + freeNote1;
                oraParams.Add("free_note1", freeNote1);
            }
            //任意入力欄２
            if (!string.IsNullOrWhiteSpace(query.FREE_NOTE2))
            {
                sqlCondition.AppendLine(" AND L201D.FREE_NOTE2 LIKE :free_note2 ");
                string freeNote2 = query.FREE_NOTE2 + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.FREE_NOTE2_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    freeNote2 = "%" + freeNote2;
                oraParams.Add("free_note2", freeNote2);
            }
            sqlCommand.AppendLine(sqlCondition.ToString());
            //並び順：事業計画番号
            sqlCommand.AppendLine(" ORDER BY L201D.BUSINESS_PLAN_NO ");
            DataTable result = dao.Select(sqlCommand.ToString(), oraParams);
            return result;
        }

        /// <summary>
        /// DB取得値をView表示形式に変換
        /// </summary>
        /// <param name="model"></param>
        private void ConvertValueForView(L0901Model model)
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