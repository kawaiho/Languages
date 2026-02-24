using Pevewap.Core.Const;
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
    /// 固定資産設定一括アップロードトランザクション
    /// </summary>
    public class L0404Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0404Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="isAll">全てのデータを取得するかどうか</param>
        public void Search(L0404Model model, bool isAll = false, DataTable excelDt = null)
        {
            DataTable selectResult = null;
            if (excelDt == null)
                selectResult = this.SelectList(model.Query);
            else
                selectResult = excelDt;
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
            ConvertValueForView(model.Result);
        }

        /// <summary>
        /// 登録された固定資産管理台帳を取得
        /// </summary>
        /// <param name="query">クエリ</param>
        /// <returns>データテーブル</returns>
        private DataTable SelectList(L0404Model.L0404Query query)
        {
            StringBuilder sqlCommand = null;
            StringBuilder sqlCondition = new StringBuilder();
            OracleParameters oraParams = new OracleParameters();
            oraParams.Add("div_no1", SystemConst.DIV_NO.ASSETS_STATUS);
            oraParams.Add("div_no27", SystemConst.DIV_NO.LARGE_CLASS_CODE);
            oraParams.Add("div_no28", SystemConst.DIV_NO.MIDDLE_CLASS_CODE);
            oraParams.Add("div_no29", SystemConst.DIV_NO.SMALL_CLASS_CODE);
            oraParams.Add("div_no25", SystemConst.DIV_NO.ASSETS_USE_DTL_CODE);
            oraParams.Add("div_no26", SystemConst.DIV_NO.ASSETS_ACCOUNT);
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            if (query.ASSETS_STATUS_UNDIVIDED)
            {
                sqlCommand = ReadSqlFile("SQL_L0404_S02");
                oraParams.Add("status", SystemConst.STATUS.MODYFING);
            }
            else
                sqlCommand = ReadSqlFile("SQL_L0404_S01");
            if (!query.ASSETS_STATUS_UNDIVIDED)
            {
                // 発注予算単位
                if (!string.IsNullOrWhiteSpace(query.CONTRACT_BUDGET))
                {
                    sqlCondition.Append(" AND C_L302D.CONTRACT_BUDGET = :contractBudget ");
                    oraParams.Add("contractBudget", query.CONTRACT_BUDGET);
                }
                // 稟議決裁番号
                if (!string.IsNullOrWhiteSpace(query.APPROVAL_NO))
                {
                    sqlCondition.Append(" AND C_L302D.APPROVAL_NO = :approvalNo ");
                    oraParams.Add("approvalNo", query.APPROVAL_NO);
                }
                // 稟議枝番
                if (!string.IsNullOrWhiteSpace(query.APPROVAL_BNO))
                {
                    sqlCondition.Append(" AND C_L302D.APPROVAL_BNO = :approvalBNo ");
                    oraParams.Add("approvalBNo", query.APPROVAL_BNO);
                }
                // 伝票番号
                if (!string.IsNullOrWhiteSpace(query.ORDER_NUM))
                {
                    sqlCondition.Append(" AND TRIM(C_L302D.ORDER_NUM) = :orderNum ");
                    oraParams.Add("orderNum", query.ORDER_NUM);
                }
                // 振分状況
                List<Tuple<string, bool>> dividedStatusList = new List<Tuple<string, bool>>();
                dividedStatusList.Add(new Tuple<string, bool>(SystemConst.STATUS_CODE.NOT, query.DIVIDED_STATUS_UNDIVIDED));
                dividedStatusList.Add(new Tuple<string, bool>(SystemConst.STATUS_CODE.SOME, query.DIVIDED_STATUS_SOME_DIVIDED));
                dividedStatusList.Add(new Tuple<string, bool>(SystemConst.STATUS_CODE.COMP, query.DIVIDED_STATUS_DIVIDED));
                var checkedDividedStatusList = dividedStatusList.FindAll(c => c.Item2).Select(c => string.Format(" C_L209D_GROUP.DIVIDED_STATUS = '{0}' ", c.Item1));
                if (checkedDividedStatusList.Count() > 0)
                {
                    sqlCondition.Append(" AND (");
                    sqlCondition.Append(string.Join(" OR ", checkedDividedStatusList));
                    sqlCondition.Append(" ) ");
                }
            }
            string sqlText = sqlCommand.ToString().Replace("#WHERE#", sqlCondition.ToString());
            return dao.Select(sqlText, oraParams);
        }

        #endregion

    }
}