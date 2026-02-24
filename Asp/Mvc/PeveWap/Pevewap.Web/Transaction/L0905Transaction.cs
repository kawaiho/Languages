using Pevewap.Core.Const;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using System.Data;
using System.Text;

namespace Pevewap.Web.Transaction
{
    public class L0905Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0905Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="isAll">全件取得するかどうか</param>
        public void Search(L0905Model model, bool isAll = false)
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
        private DataTable SelectList(L0905Model.L0905Query query)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0905_S01");
            StringBuilder sqlCondition = new StringBuilder();
            OracleParameters oraParams = new OracleParameters();
            //検索条件の指定
            sqlCondition.AppendLine(" WHERE ");
            //会社コード
            sqlCondition.AppendLine(" C_L210D.CCN = :ccn");
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            //固定資産番号
            if (!string.IsNullOrWhiteSpace(query.ASSETS_NO))
            {
                //指定ありの場合、条件を設定する。
                sqlCondition.AppendLine(" AND C_L210D.ASSETS_NO LIKE :assets_no ");
                string sAssetsNo = query.ASSETS_NO + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.ASSETS_NO_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    sAssetsNo = "%" + sAssetsNo;
                oraParams.Add("assets_no", sAssetsNo);
            }
            //版数
            if (!string.IsNullOrWhiteSpace(query.REVISION))
            {
                //指定ありの場合、条件を設定する。
                sqlCondition.AppendLine(" AND C_L210D.REVISION = :revision ");
                oraParams.Add("revision", query.REVISION);
            }
            //ステータス
            if (!string.IsNullOrWhiteSpace(query.STATUS))
            {
                sqlCondition.AppendLine(" AND C_L210D.STATUS = :status ");
                oraParams.Add("status", query.STATUS);
            }
            //作成元
            if (!string.IsNullOrWhiteSpace(query.ASSETS_SRC))
                //指定ありの場合、条件を設定する。
                switch (query.ASSETS_SRC)
                {
                    case SystemConst.ASSETS_SRC.ACCOUNT:
                        sqlCondition.AppendLine(" AND C_L210D.INSERT_ID = :insert_id ");
                        oraParams.Add("insert_id", SystemConst.ASSETS_INSERT_ID.ACCOUNT);
                        break;
                    case SystemConst.ASSETS_SRC.PEVEWAP:
                        sqlCondition.AppendLine(" AND C_L210D.INSERT_ID <> :insert_id ");
                        oraParams.Add("insert_id", SystemConst.ASSETS_INSERT_ID.ACCOUNT);
                        break;
                    default:
                        break;
                }
            //固定資産名
            if (!string.IsNullOrWhiteSpace(query.ASSETS_NAME))
            {
                //指定ありの場合、条件を設定する。
                sqlCondition.AppendLine(" AND C_L210D.ASSETS_NAME LIKE :assets_name ");
                string sAssetsName = query.ASSETS_NAME + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.ASSETS_NAME_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    sAssetsName = "%" + sAssetsName;
                oraParams.Add("assets_name", sAssetsName);
            }
            //備考
            if (!string.IsNullOrWhiteSpace(query.REMARKS))
            {
                //指定ありの場合、条件を設定する。
                sqlCondition.AppendLine(" AND C_L210D.REMARKS LIKE :remarks ");
                string sRemarks = query.REMARKS + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.REMARKS_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    sRemarks = "%" + sRemarks;
                oraParams.Add("remarks", sRemarks);
            }
            //償却予定期間
            if (!string.IsNullOrWhiteSpace(query.REPAY_EXPECTED_FROM))
            {
                sqlCondition.AppendLine(" AND TO_CHAR(C_L210D.REPAY_EXPECTED_DATE,'YYYY/MM/DD') >= :reply_expected_from ");
                oraParams.Add("reply_expected_from", query.REPAY_EXPECTED_FROM);
            }
            if (!string.IsNullOrWhiteSpace(query.REPAY_EXPECTED_TO))
            {
                sqlCondition.AppendLine(" AND TO_CHAR(C_L210D.REPAY_EXPECTED_DATE,'YYYY/MM/DD') <= :reply_expected_to ");
                oraParams.Add("reply_expected_to", query.REPAY_EXPECTED_TO);
            }
            //償却期間
            if (!string.IsNullOrWhiteSpace(query.REPAY_FROM))
            {
                sqlCondition.AppendLine(" AND TO_CHAR(C_L210D.REPAY_DATE,'YYYY/MM/DD') >= :reply_from ");
                oraParams.Add("reply_from", query.REPAY_FROM);
            }
            if (!string.IsNullOrWhiteSpace(query.REPAY_TO))
            {
                sqlCondition.AppendLine(" AND TO_CHAR(C_L210D.REPAY_DATE,'YYYY/MM/DD') <= :reply_to ");
                oraParams.Add("reply_to", query.REPAY_TO);
            }
            //計画部門
            if (!string.IsNullOrWhiteSpace(query.PLAN_BUMON_CODE))
            {
                sqlCondition.AppendLine(" AND C_L210D.PLAN_BUMON_CODE = :plan_bumon_code ");
                oraParams.Add("plan_bumon_code", query.PLAN_BUMON_CODE);
            }
            //管理部門
            if (!string.IsNullOrWhiteSpace(query.BUMON_CODE))
            {
                sqlCondition.AppendLine(" AND C_L210D.BUMON_CODE = :bumon_code ");
                oraParams.Add("bumon_code", query.BUMON_CODE);
            }
            //機番
            if (!string.IsNullOrWhiteSpace(query.MODEL_NUMBER))
            {
                //指定ありの場合、条件を設定する。
                sqlCondition.AppendLine(" AND C_L210D.MODEL_NUMBER LIKE :model_number ");
                string sModelNumber = query.MODEL_NUMBER + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.MODEL_NUMBER_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    sModelNumber = "%" + sModelNumber;
                oraParams.Add("model_number", sModelNumber);
            }
            // 伝票番号
            if (!string.IsNullOrWhiteSpace(query.PO_NUM))
            {
                sqlCondition.Append(" AND EXISTS ");
                sqlCondition.Append(" ( SELECT 1 FROM C_L209D ");
                sqlCondition.Append(" WHERE C_L209D.CCN = C_L210D.CCN ");
                sqlCondition.Append(" AND TRIM(C_L209D.PO_NUM) =  :po_num ");
                sqlCondition.Append(" AND C_L209D.ASSETS_NO = C_L210D.ASSETS_NO ");
                sqlCondition.Append(" AND C_L209D.REVISION = C_L210D.REVISION ) ");
                oraParams.Add("po_num", query.PO_NUM);
            }
            // 稟議決裁番号
            if (!string.IsNullOrWhiteSpace(query.APPROVAL_NO))
            {
                sqlCondition.Append(" AND C_L210D.APPROVAL_NO = :approvalNo ");
                oraParams.Add("approvalNo", query.APPROVAL_NO);
            }
            // 稟議枝番
            if (!string.IsNullOrWhiteSpace(query.APPROVAL_BNO))
            {
                sqlCondition.Append(" AND C_L210D.APPROVAL_BNO = :approvalBNo ");
                oraParams.Add("approvalBNo", query.APPROVAL_BNO);
            }
            sqlCommand.AppendLine(sqlCondition.ToString());
            //並び順：固定資産番号 版数
            sqlCommand.AppendLine(" ORDER BY C_L210D.ASSETS_NO, C_L210D.REVISION");
            DataTable result = dao.Select(sqlCommand.ToString(), oraParams);
            return result;
        }

        #endregion

    }
}