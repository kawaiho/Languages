using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Web.Models;
using System.Data;
using System.Text;

namespace Pevewap.Web.Transaction
{
    /// <summary>
    /// 固定資産金額内訳トランザクションクラス
    /// </summary>
    public class L0403Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0403Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="isAll">全件取得</param>
        public void Search(L0403Model model, bool isAll = false)
        {
            DataTable header = this.Select(model.Query);
            if (header.Rows.Count > 0)
            {
                model.Query.ASSETS_NO = header.Rows[0]["ASSETS_NO"].ToString();
                model.Query.REVISION = header.Rows[0]["REVISION"].ToString();
                model.Query.EXPENSES_FLAG = header.Rows[0]["EXPENSES_FLAG"].ToString() == SystemConst.EXPENSES_FLAG.YES;
                model.Query.ASSETS_NAME = header.Rows[0]["ASSETS_NAME"].ToString();
                model.Query.REMARKS = header.Rows[0]["REMARKS"].ToString();
                model.Query.AMOUNT = header.Rows[0]["AMOUNT"].ToString();
                model.Query.REPAY_DATE = header.Rows[0]["REPAY_DATE"].ToString();
                model.Query.MODEL_NUMBER = header.Rows[0]["MODEL_NUMBER"].ToString();
                model.Query.BUMON_CODE = header.Rows[0]["BUMON_CODE"].ToString();
                model.Query.BUMON_NAME = header.Rows[0]["BUMON_NAME"].ToString();
                DataTable selectResult = this.SelectList(model.Query);
                //合計件数を設定
                if (selectResult == null)
                    model.Query.TotalCount = 0;
                else
                    model.Query.TotalCount = selectResult.Rows.Count;
                model.Result.Table = selectResult;
            }
            model.Query.HEADER_COUNT = header.Rows.Count;
            //検索結果を表示用に変換する。
            this.ConvertValueForView(model);
        }

        /// <summary>
        /// 固定資産金額内訳一覧部情報取得
        /// </summary>
        /// <param name="query">検索条件</param>
        /// <returns></returns>
        private DataTable Select(L0403Model.L0403Query query)
        {
            StringBuilder sql = ReadSqlFile("SQL_L0403_S01");
            OracleParameters oraParams = new OracleParameters();
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParams.Add("assets_no", query.ASSETS_NO);
            oraParams.Add("revision", query.REVISION);
            return dao.Select(sql.ToString(), oraParams);
        }

        /// <summary>
        /// 固定資産金額内訳一覧部情報取得
        /// </summary>
        /// <param name="query">検索条件</param>
        /// <returns></returns>
        private DataTable SelectList(L0403Model.L0403Query query)
        {
            StringBuilder sql = ReadSqlFile("SQL_L0403_S02");
            OracleParameters oraParams = new OracleParameters();
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParams.Add("assets_no", query.ASSETS_NO);
            oraParams.Add("revision", query.REVISION);
            return dao.Select(sql.ToString(), oraParams);
        }

        /// <summary>
        /// DB取得値をView表示形式に変換
        /// </summary>
        /// <param name="model"></param>
        public void ConvertValueForView(L0403Model model)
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