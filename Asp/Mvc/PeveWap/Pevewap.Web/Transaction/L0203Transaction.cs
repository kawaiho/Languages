using Oracle.DataAccess.Client;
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
    /// 稟議決裁分割画面トランザクション
    /// </summary>
    public class L0203Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0203Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>検索結果</returns>
        public void Search(L0203Model model, bool isAll = false)
        {
            DataTable selectResult = this.SelectList(model.Query);
            //合計件数を設定
            if (selectResult == null)
                model.Query.TotalCount = 0;
            else
            {
                model.Query.TotalCount = selectResult.Rows.Count;
                DataRow row = selectResult.Rows[0];
                //条件部の値設定
                model.Query.APPROVAL_NO = StringUtil.ToFormVal(row["APPROVAL_NO"]);
                model.Query.BUSINESS_PLAN_NO = StringUtil.ToFormVal(row["BUSINESS_PLAN_NO"]);
                model.Query.APPROVAL_NAME = StringUtil.ToFormVal(row["APPROVAL_NAME"]);
                model.Query.PERIOD_BEG_DISPLAY = StringUtil.ToFormVal(row["PERIOD_BEG"]);
                model.Query.PERIOD_END_DISPLAY = StringUtil.ToFormVal(row["PERIOD_END"]);
                model.Query.DRAFT_BUDGET = StringUtil.ToFormVal(row["DRAFT_BUDGET"]);
                model.Query.DRAFT_BUDGET_NAME = StringUtil.ToFormVal(row["DRAFT_BUDGET_NAME"]);
                model.Query.APPROVAL_TYPE = StringUtil.ToFormVal(row["APPROVAL_TYPE"]);
                model.Query.APPROVAL_TYPE_NAME = StringUtil.ToFormVal(row["APPROVAL_TYPE_NAME"]);
                model.Query.APPROVED_AMT = StringUtil.ToDecimal(row["APPROVED_AMT"]).ToString("#,0");
            }
            //ソートキーの設定
            string sortKey = string.Empty;
            foreach (var column in model.Result.GetColumnList())
                if (!string.IsNullOrEmpty(column.SorkKey) && column.SorkKey == model.Query.SortKey)
                {
                    sortKey = column.SorkKey;
                    column.SortIcon = model.Query.SortType;
                }
            model.Query.SortKey = sortKey;
            model.Result.Table = selectResult;
            //検索結果を表示用に変換する。
            ConvertValueForView(model);
        }

        /// <summary>
        /// 注意書きURLを取得してモデルに設定する。
        /// </summary>
        /// <param name="model"></param>
        public void SetCautionUrl(L0203Model model)
        {
            DataTable table = GetCautionInfo();
            if (table != null && 0 < table.Rows.Count)
            {
                model.Query.CautionUrl = StringUtil.ToFormVal(table.Rows[0]["CAUTION_URL"]);
                model.Query.CautionWidth = StringUtil.ToFormVal(table.Rows[0]["CAUTION_WIDTH"]); ;
                model.Query.CautionHeight = StringUtil.ToFormVal(table.Rows[0]["CAUTION_HEIGHT"]); ;
            }
            else
            {
                model.Query.CautionUrl = string.Empty;
                model.Query.CautionWidth = "800";
                model.Query.CautionHeight = "600";
            }
        }

        /// <summary>
        /// グリッド入力項目の値をデータテーブルに保持する。
        /// </summary>
        /// <param name="model"></param>
        public DataTable SaveGridInputValue(L0203Model model, DataTable table)
        {
            if (table != null)
            {
                for (int idxRow = 0; idxRow < table.Rows.Count; idxRow++)
                    if (model.GridEdit != null && idxRow < model.GridEdit.Count)
                    {
                        //案件名称を設定
                        table.Rows[idxRow]["L206_SUBJECT_NAME"] = model.GridEdit[idxRow].L206_SUBJECT_NAME;
                        //発注予算単位を設定
                        table.Rows[idxRow]["L206_CONTRACT_BUDGET"] = model.GridEdit[idxRow].L206_CONTRACT_BUDGET;
                        //稼働予定日を設定
                        table.Rows[idxRow]["L206_RUNNING_PLAN_DATE"] = model.GridEdit[idxRow].L206_RUNNING_PLAN_DATE;
                        //稟議決裁金額を設定
                        decimal approvedAmt = 0;
                        if (!string.IsNullOrEmpty(model.GridEdit[idxRow].L206_APPROVED_AMT) && decimal.TryParse(model.GridEdit[idxRow].L206_APPROVED_AMT.Replace(",", ""), out approvedAmt))
                            table.Rows[idxRow]["L206_APPROVED_AMT"] = approvedAmt;
                        else
                            table.Rows[idxRow]["L206_APPROVED_AMT"] = 0;
                    }
                table.AcceptChanges();
            }
            return table;
        }

        /// <summary>
        /// 稟議決裁分割明細情報を登録する
        /// </summary>
        /// <param name="model"></param>
        /// <param name="screenId"></param>
        /// <param name="userId"></param>
        public int Register(L0203Model model, string screenId, string userId)
        {
            int updateCount = 0;
            //トランザクション開始
            using (var tran = dao.BeginTrans())
                try
                {
                    DataRowCollection changeRows = model.Result.GetChangeRows();
                    foreach (DataRow row in changeRows)
                    {
                        int rowStatus = StringUtil.ToInt(row["ROW_STATUS"]);
                        switch (rowStatus)
                        {
                            case L0203Model.ROW_STATUS_MODIFY:
                                //変更
                                string lockDateTime = model.Query.TimeStampDate + model.Query.TimeStampTime;
                                int updCount = UpdateApprovalDeatilInfo(row, lockDateTime, screenId, userId);
                                if (updCount == 0)
                                {
                                    //ロールバック
                                    tran.Rollback();
                                    //排他エラー
                                    return 0;
                                }
                                updateCount += updCount;
                                break;
                            case L0203Model.ROW_STATUS_ADD_NEW:
                                //追加
                                InsertApprovalDeatilInfo(row, screenId, userId);
                                updateCount++;
                                break;
                        }
                    }
                    //コミット
                    tran.Commit();
                    return updateCount;
                }
                catch (OracleException)
                {
                    //ロールバック
                    if (tran.Connection.State == ConnectionState.Open)
                        tran.Rollback();
                    throw;
                }
                catch (Exception)
                {
                    //ロールバック
                    if (tran.Connection.State == ConnectionState.Open)
                        tran.Rollback();
                    throw;
                }
        }

        /// <summary>
        /// 稟議決裁分割「計画明細」取得
        /// </summary>
        /// <param name="query"></param>
        /// <returns></returns>
        private DataTable SelectList(L0203Model.L0203Query query)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0203_S01");
            OracleParameters oraParams = new OracleParameters();
            oraParams.Add("divL5", "L00005");
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParams.Add("approvalNo", query.APPROVAL_NO);
            DataTable result = dao.Select(sqlCommand.ToString(), oraParams);
            //タイムスタンプを設定
            query.TimeStamp = GetSysdate();
            return result;
        }

        /// <summary>
        /// 稟議決裁明細情報追加
        /// </summary>
        /// <param name="row"></param>
        /// <param name="programId"></param>
        /// <param name="userId"></param>
        private void InsertApprovalDeatilInfo(DataRow row, string programId, string userId)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0203_I01");
            OracleParameters oraParams = new OracleParameters();
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParams.Add("approval_no", StringUtil.ToDbStrVal(row["APPROVAL_NO"]));
            oraParams.Add("approval_bno", StringUtil.ToDbStrVal(row["L206_APPROVAL_BNO"]));
            oraParams.Add("contract_budget", StringUtil.ToDbStrVal(row["L206_CONTRACT_BUDGET"]));
            oraParams.Add("contract_budget_name", StringUtil.ToDbStrVal(row["L206_CONTRACT_BUDGET_NAME"]));
            oraParams.Add("subject_name", StringUtil.ToDbStrVal(row["L206_SUBJECT_NAME"]));
            oraParams.Add("running_plan_date", StringUtil.ToDbStrVal(row["L206_RUNNING_PLAN_DATE"]));
            oraParams.Add("approved_amt", StringUtil.ToDbValForDecimal(row["L206_APPROVED_AMT"]));
            oraParams.Add("insert_program", programId);
            oraParams.Add("insert_id", userId);
            oraParams.Add("update_program", programId);
            oraParams.Add("update_id", userId);
            dao.Execute(sqlCommand.ToString(), oraParams);
        }

        /// <summary>
        /// 稟議決裁明細情報更新
        /// </summary>
        /// <param name="row"></param>
        /// <param name="lockDateTime"></param>
        /// <param name="programId"></param>
        /// <param name="userId"></param>
        private int UpdateApprovalDeatilInfo(DataRow row, string lockDateTime, string programId, string userId)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0203_U01");
            OracleParameters oraParams = new OracleParameters();
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParams.Add("approval_no", StringUtil.ToDbStrVal(row["APPROVAL_NO"]));
            oraParams.Add("approval_bno", StringUtil.ToDbStrVal(row["L206_APPROVAL_BNO"]));
            oraParams.Add("contract_budget", StringUtil.ToDbStrVal(row["L206_CONTRACT_BUDGET"]));
            oraParams.Add("contract_budget_name", StringUtil.ToDbStrVal(row["L206_CONTRACT_BUDGET_NAME"]));
            oraParams.Add("subject_name", StringUtil.ToDbStrVal(row["L206_SUBJECT_NAME"]));
            oraParams.Add("running_plan_date", StringUtil.ToDbStrVal(row["L206_RUNNING_PLAN_DATE"]));
            oraParams.Add("approved_amt", StringUtil.ToDbValForDecimal(row["L206_APPROVED_AMT"]));
            oraParams.Add("update_program", programId);
            oraParams.Add("update_id", userId);
            oraParams.Add("lock_datetime", lockDateTime);
            return dao.Execute(sqlCommand.ToString(), oraParams);
        }

        /// <summary>
        /// 注意書き情報取得
        /// </summary>
        /// <returns></returns>
        private DataTable GetCautionInfo()
        {
            // SQL作成
            StringBuilder sb = ReadSqlFile("SQL_L0203_S02");
            // パラメータ設定
            var parameters = new OracleParameters();
            //会社コード："PEVE"固定
            parameters.Add("CCN", SystemConst.CCN_DEFAULT);
            parameters.Add("MAS_LOC", SystemConst.MAS_LOC_ALL);
            parameters.Add("CODE_KEY1", SystemConst.CODE_KEY1.IBM_APPROVAL_NOTE_URL);
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            return table;
        }

        /// <summary>
        /// DB取得値をView表示形式に変換
        /// </summary>
        /// <param name="model"></param>
        private void ConvertValueForView(L0203Model model)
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
                        case ResultColumn.TYPE.YEAR_MONTH_DAY:
                            //列タイプ：年月日の場合は中央寄せで表示する。
                            clm.Align = ResultColumn.ALIGN.CENTER;
                            break;
                    }
                }
        }

        #endregion

    }
}