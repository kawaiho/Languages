using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using System;
using System.Data;
using System.Text;

namespace Pevewap.Web.Transaction
{
    /// <summary>
    /// 固定資産登録準備トランザクション
    /// </summary>
    public class L0405Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0405Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="isAll">全てのデータを取得するかどうか</param>
        public void Search(L0405Model model, bool isAll = false)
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
        /// 登録された固定資産管理台帳を取得
        /// </summary>
        /// <param name="query">クエリ</param>
        /// <returns>データテーブル</returns>
        private DataTable SelectList(L0405Model.L0405Query query)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0405_S01");
            StringBuilder sqlCondition = new StringBuilder();
            OracleParameters oraParams = new OracleParameters();
            //検索条件の指定
            sqlCondition.Append(" WHERE ");
            sqlCondition.Append("     CCN = :ccn ");
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            sqlCondition.Append(" AND INSERT_DTM = :insert_dtm ");
            oraParams.Add("insert_dtm", query.INSERT_DTM);
            sqlCondition.Append(" AND INSERT_ID = :insert_id ");
            oraParams.Add("insert_id", query.INSERT_ID);
            sqlCommand.Append(sqlCondition.ToString());
            return dao.Select(sqlCommand.ToString(), oraParams);
        }

        /// <summary>
        /// DB取得値をView表示形式に変換
        /// </summary>
        /// <param name="model">モデル</param>
        private void ConvertValueForView(L0405Model model)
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

        /// <summary>
        /// 固定資産管理台帳を追加登録します。
        /// </summary>
        /// <param name="model">モデル</param>
        public void Add(L0405Model model)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0405_I01");
            OracleParameters oraParams = null;
            DateTime? sysdate = GetSysdate();
            model.Query.INSERT_DTM = sysdate.ToString();
            using (var trans = dao.BeginTrans())
                try
                {
                    int cnt = 0;
                    for (int i = 0; i < Convert.ToInt32(model.Query.ADD_COUNT); i++)
                    {
                        oraParams = new OracleParameters();
                        oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
                        oraParams.Add("revision", "00");
                        oraParams.Add("assets_name", model.Query.ASSETS_NAME);
                        oraParams.Add("remarks", model.Query.REMARKS);
                        oraParams.Add("status", "01");
                        oraParams.Add("approval_no", model.Query.APPROVAL_NO);
                        oraParams.Add("approval_bno", model.Query.APPROVAL_BNO);
                        if (model.Query.EXPENSES_FLAG)
                            oraParams.Add("expenses_flag", "Y");
                        else
                            oraParams.Add("expenses_flag", " ");
                        oraParams.Add("plan_bumon_code", model.Query.PLAN_BUMON_CODE);
                        oraParams.Add("plan_bumon_name", model.Query.PLAN_BUMON_NAME);
                        oraParams.Add("lock_date", sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_DATE));
                        oraParams.Add("lock_time", sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_TIME));
                        oraParams.Add("insert_dtm", sysdate.Value.ToString());
                        oraParams.Add("insert_program", model.ScreenId);
                        oraParams.Add("insert_id", model.Query.INSERT_ID);
                        oraParams.Add("update_dtm", sysdate.Value.ToString());
                        oraParams.Add("update_program", model.ScreenId);
                        oraParams.Add("update_id", model.Query.INSERT_ID);
                        cnt += dao.Execute(sqlCommand.ToString(), oraParams);
                    }
                    dao.CommitTrans(trans);
                    model.Result.UpdateCount = cnt;
                }
                catch (Exception)
                {
                    dao.RollbackTrans(trans);
                    throw;
                }
        }

        #endregion

    }
}