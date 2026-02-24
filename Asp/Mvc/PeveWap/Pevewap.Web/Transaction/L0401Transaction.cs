using Pevewap.Core.Const;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using System;
using System.Data;
using System.Text;

namespace Pevewap.Web.Transaction
{
    /// <summary>
    /// 稟議決裁固定資産設定画面トランザクション
    /// </summary>
    public class L0401Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0401Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>検索結果</returns>
        public void Search(L0401Model model)
        {
            DataTable selectHeader = this.SelectHeader(model.Query);
            //ヘッダー部を設定
            SetHeader(model.Query, selectHeader);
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
            model.Result.Table = selectResult;
            //初回検索結果のデータテーブルを退避する。
            SaveInitialTable(model.Result);
            //検索結果を表示用に変換する。
            ConvertValueForView(model.Result);
        }

        /// <summary>
        /// ヘッダー情報を設定する
        /// </summary>
        /// <param name="query"></param>
        /// <param name="table"></param>
        public void SetHeader(L0401Model.L0401Query query, DataTable table)
        {
            if (0 < table.Rows.Count)
            {
                DataRow row = table.Rows[0];
                string format = string.Empty;
                string formatedValue = string.Empty;
                //先頭レコードの内容を条件部に表示する。
                Type queryType = typeof(L0401Model.L0401Query);
                foreach (var queryProp in queryType.GetProperties())
                    if (table.Columns.Contains(queryProp.Name) && !row[queryProp.Name].Equals(DBNull.Value))
                    {
                        switch (queryProp.Name)
                        {
                            case "ORD_AMT":
                            case "CHECKED_AMT":
                            case "DIVIDED_AMT":
                            case "DIVIDED_AMT_SUM":
                            case "LEFT_AMT":
                                format = "{0:#,0}";
                                break;
                            default:
                                format = "{0}";
                                break;
                        }
                        formatedValue = string.Format(format, row[queryProp.Name]);
                        if (queryProp.Name == "ORDER_NUM")
                            formatedValue = formatedValue.Trim();
                        queryProp.SetValue(query, formatedValue, null);
                    }
            }
        }

        /// <summary>
        /// 初回検索時のデータテーブルを退避する。
        /// </summary>
        /// <param name="result"></param>
        public void SaveInitialTable(L0401Model.L0401Result result)
        {
            result.InitialTable = result.Table.Clone();
            foreach (DataRow row in result.Table.Rows)
                result.InitialTable.ImportRow(row);
        }

        /// <summary>
        /// グリッド入力項目の値をデータテーブルに保持する。
        /// </summary>
        /// <param name="model"></param>
        public DataTable SaveGridInputValue(L0401Model model, DataTable table)
        {
            if (table != null)
            {
                for (int idxRow = 0; idxRow < table.Rows.Count; idxRow++)
                {
                    if (model.GridEdit != null && idxRow < model.GridEdit.Count)
                    {
                        //振分金額を設定
                        decimal dividedAmt = 0;
                        if (!string.IsNullOrEmpty(model.GridEdit[idxRow].DIVIDED_AMT) && decimal.TryParse(model.GridEdit[idxRow].DIVIDED_AMT.Replace(",", ""), out dividedAmt))
                            table.Rows[idxRow]["DIVIDED_AMT"] = dividedAmt;
                        else
                            table.Rows[idxRow]["DIVIDED_AMT"] = 0;
                        //備考を設定
                        table.Rows[idxRow]["REMARKS"] = model.GridEdit[idxRow].REMARKS;
                    }
                    //選択(チェックボックス)を全てチェックなしに設定
                    table.Rows[idxRow]["CHECKED"] = string.Empty;
                }
                //選択行(チェックボックス)を取得
                string[] selectedKeys = null;
                if (model.SelectedKeys != null && 0 < model.SelectedKeys.Count)
                {
                    selectedKeys = new string[model.SelectedKeys.Count];
                    model.SelectedKeys.CopyTo(selectedKeys);
                }
                if (selectedKeys != null)
                    //選択行を設定
                    foreach (string key in selectedKeys)
                    {
                        DataRow[] selectedRows = table.Select("ROWKEY='" + key + "'");
                        if (selectedRows != null)
                            foreach (DataRow row in selectedRows)
                                row["CHECKED"] = "checked";
                    }
            }
            return table;
        }

        /// <summary>
        /// 発注振分情報削除
        /// </summary>
        /// <param name="ccn">会社コード</param>
        /// <param name="orderNum">伝票番号</param>
        /// <returns>削除件数</returns>
        public int DeleteDividedOrderInfo(string ccn, string orderNum)
        {
            StringBuilder sb = ReadSqlFile("SQL_L0401_D01");
            OracleParameters oraParams = new OracleParameters();
            oraParams.Add("ccn", ccn);
            oraParams.Add("po_num", StringUtil.ToDbOrderNum(orderNum));
            return dao.Execute(sb.ToString(), oraParams);
        }

        /// <summary>
        /// 発注振分情報追加
        /// </summary>
        /// <param name="table">データテーブル</param>
        /// <param name="orderNum">伝票番号</param>
        /// <param name="userId">ユーザID</param>
        /// <param name="screenId">画面ID</param>
        public void InsertDividedOrderInfo(DataRow[] rows, string orderNum, string userId, string screenId)
        {
            if (rows == null || rows.Length == 0) return;
            StringBuilder sb = ReadSqlFile("SQL_L0401_I01");
            foreach (DataRow row in rows)
            {
                OracleParameters oraParams = new OracleParameters();
                oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
                oraParams.Add("po_num", StringUtil.ToDbOrderNum(orderNum));
                oraParams.Add("assets_no", StringUtil.ToDbStrVal(row["ASSETS_NO"]));
                oraParams.Add("revision", StringUtil.ToDbStrVal(row["REVISION"]));
                oraParams.Add("divided_amt", StringUtil.ToDbValForDecimal(row["DIVIDED_AMT"]));
                oraParams.Add("remarks", StringUtil.ToDbStrVal(row["REMARKS"]));
                oraParams.Add("insert_program", screenId);
                oraParams.Add("insert_id", userId);
                oraParams.Add("update_program", screenId);
                oraParams.Add("update_id", userId);
                dao.Execute(sb.ToString(), oraParams);
            }
        }

        /// <summary>
        /// 固定資産金額更新
        /// </summary>
        /// <param name="row">固定資産振分情報のデータ行</param>
        /// <param name="screenId">画面ID</param>
        /// <param name="userId">ログインユーザID</param>
        /// <returns></returns>
        public int UpdateAssetsInfo(DataRow row, string screenId, string userId)
        {
            StringBuilder sb = ReadSqlFile("SQL_L0401_U01");
            OracleParameters oraParams = new OracleParameters();
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParams.Add("assets_no", StringUtil.ToDbStrVal(row["ASSETS_NO"]));
            oraParams.Add("revision", StringUtil.ToDbStrVal(row["REVISION"]));
            oraParams.Add("status", SystemConst.STATUS.MODYFING);
            oraParams.Add("update_program", screenId);
            oraParams.Add("update_id", userId);
            return dao.Execute(sb.ToString(), oraParams);
        }

        /// <summary>
        /// 固定資産一覧取得
        /// </summary>
        /// <param name="query"></param>
        /// <returns></returns>
        public DataTable SelectList(L0401Model.L0401Query query)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0401_S02");
            OracleParameters oraParams = new OracleParameters();
            //検索条件の指定
            //会社コード
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            //伝票番号
            oraParams.Add("po_num", StringUtil.ToDbOrderNum(query.ORDER_NUM));
            DataTable result = dao.Select(sqlCommand.ToString(), oraParams);
            //タイムスタンプを設定
            query.TimeStamp = GetSysdate();
            return result;
        }

        /// <summary>
        /// 投資予算発注情報取得
        /// </summary>
        /// <param name="query"></param>
        /// <returns></returns>
        private DataTable SelectHeader(L0401Model.L0401Query query)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0401_S01");
            OracleParameters oraParams = new OracleParameters();
            //検索条件の指定
            //会社コード
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            //伝票番号
            oraParams.Add("order_num", StringUtil.ToDbOrderNum(query.ORDER_NUM));
            DataTable result = dao.Select(sqlCommand.ToString(), oraParams);
            return result;
        }

        #endregion

    }
}
