using Pevewap.Core.Const;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using System.Data;
using System.Text;

namespace Pevewap.Web.Transaction
{
    public class L0906Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0906Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="isAll">全件取得するかどうか</param>
        public void Search(L0906Model model, bool isAll = false)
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
        private DataTable SelectList(L0906Model.L0906Query query)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0906_S01");
            StringBuilder sqlCondition = new StringBuilder();
            OracleParameters oraParams = new OracleParameters();
            //検索条件の指定
            sqlCondition.AppendLine(" WHERE ");
            sqlCondition.AppendLine(" 1 = 1");  //追加条件付加用の無条件式
            //ユーザコード
            if (!string.IsNullOrWhiteSpace(query.MBR_CODE))
            {
                //指定ありの場合、条件を追加する。
                sqlCondition.AppendLine(" AND T2.MBR_CODE LIKE :mCode ");
                string mCode = query.MBR_CODE + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.MBR_CODE_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    mCode = "%" + mCode;
                oraParams.Add("mCode", mCode);
            }
            //プロジェクト名称
            if (!string.IsNullOrWhiteSpace(query.MBR_NAME))
            {
                //指定ありの場合、条件を追加する。
                sqlCondition.AppendLine(" AND T2.MBR_NAME LIKE :mName ");
                string mName = query.MBR_NAME + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.MBR_NAME_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    mName = "%" + mName;
                oraParams.Add("mName", mName);
            }
            //部門コード
            if (!string.IsNullOrWhiteSpace(query.DEP_CODE))
            {
                sqlCondition.AppendLine(" AND T3.DEP_CODE = :depCd ");
                oraParams.Add("depCd", query.DEP_CODE);
            }
            sqlCommand.AppendLine(sqlCondition.ToString());
            //並び順：プロジェクトコード
            sqlCommand.AppendLine(" ORDER BY T2.MBR_CODE, T3.DEP_CODE ");
            DataTable result = dao.Select(sqlCommand.ToString(), oraParams);
            return result;
        }

        #endregion

    }
}