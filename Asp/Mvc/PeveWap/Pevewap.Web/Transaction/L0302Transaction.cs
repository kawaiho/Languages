using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using System.Data;
using System.Text;

namespace Pevewap.Web.Transaction
{
    /// <summary>
    /// 投資予算管理トランザクションクラス
    /// </summary>
    public class L0302Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0302Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="isAll">全件取得</param>
        public void Search(L0302Model model, bool isAll = false)
        {
            DataTable selectResult = this.SelectList(model.Query);
            //合計件数を設定
            if (selectResult == null)
                model.Query.TotalCount = 0;
            else
                model.Query.TotalCount = selectResult.Rows.Count;
            if (selectResult.Rows.Count > 0)
            {
                model.Query.ORDER_NUM = selectResult.Rows[0]["ORDER_NUM"].ToString();
                model.Query.ITEM_DESCRIPTION = selectResult.Rows[0]["ITEM_DESCRIPTION"].ToString();
                model.Query.ORD_AMT = selectResult.Rows[0]["ORD_AMT"].ToString();
                model.Query.CHECKED_FLAG_NAME = selectResult.Rows[0]["CHECKED_FLAG_NAME"].ToString();
                model.Query.CHECKED_AMT_SUM = selectResult.Rows[0]["CHECKED_AMT_SUM"].ToString();
                model.Result.Table = selectResult;
            }
            //検索結果を表示用に変換する。
            this.ConvertValueForView(model);
        }

        /// <summary>
        /// 固定資産金額内訳一覧部情報取得
        /// </summary>
        /// <param name="query">検索条件</param>
        /// <returns></returns>
        private DataTable SelectList(L0302Model.L0302Query query)
        {
            StringBuilder sql = ReadSqlFile("SQL_L0302_S01");
            OracleParameters oraParams = new OracleParameters();
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParams.Add("order_num", StringUtil.ToDbOrderNum(query.ORDER_NUM));
            return dao.Select(sql.ToString(), oraParams);
        }

        /// <summary>
        /// DB取得値をView表示形式に変換
        /// </summary>
        /// <param name="model"></param>
        public void ConvertValueForView(L0302Model model)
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