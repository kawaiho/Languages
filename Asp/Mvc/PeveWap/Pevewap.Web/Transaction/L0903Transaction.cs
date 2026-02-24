using Pevewap.Core.Const;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using System.Data;
using System.Text;

namespace Pevewap.Web.Transaction
{
    public class L0903Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0903Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="isAll">全件取得するかどうか</param>
        public void Search(L0903Model model, bool isAll = false)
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
        private DataTable SelectList(L0903Model.L0903Query query)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0903_S01");
            StringBuilder sqlCondition = new StringBuilder();
            OracleParameters oraParams = new OracleParameters();
            //検索条件の指定
            sqlCondition.AppendLine(" WHERE ");
            //会社コード
            sqlCondition.AppendLine(" C_X107D.CCN = :ccn");
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            //マスタロケーション
            sqlCondition.AppendLine(" AND C_X107D.MAS_LOC = :masLoc ");
            oraParams.Add("masLoc", SystemConst.MAS_LOC_ALL);
            //コードキー１
            sqlCondition.AppendLine(" AND C_X107D.CODE_KEY1 = :codeKey1 ");
            oraParams.Add("codeKey1", SystemConst.CODE_KEY1.PEVE_PROJECT);
            //プロジェクトコード
            if (!string.IsNullOrWhiteSpace(query.PROJECT_CODE))
            {
                //指定ありの場合、条件を追加する。
                sqlCondition.AppendLine(" AND C_X107D.CODE_KEY2 LIKE :codeKey2 ");
                string projectCode = query.PROJECT_CODE + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.PROJECT_CODE_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    projectCode = "%" + projectCode;
                oraParams.Add("codeKey2", projectCode);
            }
            //プロジェクト名称
            if (!string.IsNullOrWhiteSpace(query.PROJECT_NAME))
            {
                //指定ありの場合、条件を追加する。
                sqlCondition.AppendLine(" AND C_X107D.CHARACTERS_LONG1 LIKE :charactersLong1 ");
                string projectName = query.PROJECT_NAME + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.PROJECT_NAME_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    projectName = "%" + projectName;
                oraParams.Add("charactersLong1", projectName);
            }
            sqlCommand.AppendLine(sqlCondition.ToString());
            //並び順：プロジェクトコード
            sqlCommand.AppendLine(" ORDER BY C_X107D.CODE_KEY2 ");
            DataTable result = dao.Select(sqlCommand.ToString(), oraParams);
            return result;
        }

        #endregion

    }
}