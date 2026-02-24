using Pevewap.Core.Const;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using System.Data;
using System.Text;

namespace Pevewap.Web.Transaction
{
    public class L0907Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0907Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="isAll">全件取得するかどうか</param>
        public void Search(L0907Model model, bool isAll = false)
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
        private DataTable SelectList(L0907Model.L0907Query query)
        {
            DataTable dt;
            StringBuilder sqlWhere = new StringBuilder();
            StringBuilder sql = ReadSqlFile("SQL_L0907_S01");
            OracleParameters oraParams = new OracleParameters();
            sqlWhere.Append(" WHERE 1=1 ");
            // 部門コード
            if (!string.IsNullOrWhiteSpace(query.DEP_CODE))
            {
                sqlWhere.Append(" AND V_US_DEPARTMENT_M_A.DEP_CODE LIKE :dep_code ");
                // 前方一致
                string dep_code = query.DEP_CODE + "%";
                // 部分一致の場合
                if (query.DEP_CODE_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    dep_code = "%" + dep_code;
                oraParams.Add("dep_code", dep_code);
            }
            // 部門名称
            if (!string.IsNullOrWhiteSpace(query.DEP_NAME))
            {
                sqlWhere.Append(" AND V_US_DEPARTMENT_M_A.DEP_NAME LIKE :dep_name ");
                // 前方一致
                string dep_name = query.DEP_NAME + "%";
                // 部分一致の場合
                if (query.DEP_NAME_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    dep_name = "%" + dep_name;
                oraParams.Add("dep_name", dep_name);
            }
            string sqlText = sql.ToString().Replace("#WHERE#", sqlWhere.ToString());
            dt = dao.Select(sqlText.ToString(), oraParams);
            return dt;
        }

        #endregion

    }
}