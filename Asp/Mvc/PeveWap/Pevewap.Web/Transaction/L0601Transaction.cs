using Oracle.DataAccess.Client;
using Pevewap.Core.Const;
using Pevewap.Core.Transaction;
using Pevewap.Web.Models;
using System;
using System.Data;
using System.Text;

namespace Pevewap.Web.Transaction
{
    /// <summary>
    /// 案件一覧画面トランザクション
    /// </summary>
    public class L0601Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0601Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>検索結果</returns>
        public void Search(L0601Model model)
        {
            DataTable selectResult = this.SelectList(model.Query);
            //合計件数を設定
            if (selectResult == null)
                model.Query.TotalCount = 0;
            else
                model.Query.TotalCount = selectResult.Rows.Count;
            //現在ページを設定
            model.Query.CurrentPage = 1;
            model.Result.Table = selectResult;
        }

        /// <summary>
        /// 投資予算次期準備バッチ
        /// </summary>
        /// <param name="model"></param>
        /// <param name="userId"></param>
        /// <param name="sLogPath"></param>
        /// <returns></returns>
        public string RunCarriedForwardBatch(L0601Model model, string userId, string sLogPath)
        {
            DateTime? sysdate = GetSysdate();
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0601_S02");
            var parameters = new OracleParameters();
            parameters.Add("p_jobcode", "00000");
            parameters.Add("p_execute_datetime", sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_DATETIME));
            parameters.Add("p_log_directory", sLogPath);
            parameters.Add("p_ccn", SystemConst.CCN_DEFAULT);
            parameters.Add("p_user_id", userId);
            parameters.AddPm("p_ret_code", OracleDbType.Int16, 3, "", ParameterDirection.Output);
            int ret = dao.Execute(sqlCommand.ToString(), parameters.ToArray());
            return parameters[5].Value.ToString();
        }

        /// <summary>
        /// 固定資産一覧取得
        /// </summary>
        /// <param name="query"></param>
        /// <returns></returns>
        private DataTable SelectList(L0601Model.L0601Query query)
        {
            StringBuilder sqlCommand = new StringBuilder();
            OracleParameters oraParams = new OracleParameters();
            //通常検索
            sqlCommand = ReadSqlFile("SQL_L0601_S01");
            //検索条件の指定
            //会社コード
            oraParams.Add("CCN", SystemConst.CCN_DEFAULT);
            //区分コード
            oraParams.Add("DIV_NO", SystemConst.DIV_NO.BAT_RESULT);
            //バッチ種別
            oraParams.Add("BAT_TYPE", SystemConst.BAT_TYPE.N);
            //並び順
            sqlCommand.AppendLine(" ORDER BY BAT_TYPE");
            DataTable result = dao.Select(sqlCommand.ToString(), oraParams);
            //タイムスタンプを設定
            query.TimeStamp = GetSysdate();
            return result;
        }

        /// <summary>
        /// 事業計画周期加算月取得
        /// </summary>
        /// <param name="dStart"></param>
        /// <param name="cycle"></param>
        /// <param name="isNext"></param>
        /// <returns></returns>
        public DateTime GetFixDateCycle(DateTime dStart, string cycle = SystemConst.BP_CYCLE.QUARTER, bool isNext = true)
        {
            DateTime dEnd = new DateTime();
            int iMul = isNext ? 1 : -1;
            switch (cycle)
            {
                case SystemConst.BP_CYCLE.QUARTER:
                    dEnd = dStart.AddMonths(2 * iMul);
                    break;
                case SystemConst.BP_CYCLE.HALF:
                    dEnd = dStart.AddMonths(5 * iMul);
                    break;
                case SystemConst.BP_CYCLE.MONTHLY:
                    dEnd = dStart.AddMonths(0 * iMul);
                    break;
            }
            return dEnd;
        }

        /// <summary>
        /// バッチ実行可否判定
        /// </summary>
        /// <param name="dNextDate"></param>
        /// <param name="iPracticalDays"></param>
        /// <returns></returns>
        public bool CheckBatchPossible(DateTime dNextDate, int iPracticalDays)
        {
            bool bPossible = false;
            DateTime? sysdate = GetSysdate();
            if (sysdate.HasValue)
            {
                //次回バッチ実施可能日を算出
                dNextDate = dNextDate.AddDays(-iPracticalDays);
                //システム日付が [次期の年月の1日 - セッション．バッチ実行可能日数] の日付以降
                if (sysdate >= dNextDate)
                    bPossible = true;
            }
            return bPossible;
        }

        #endregion

    }
}