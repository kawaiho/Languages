using Oracle.DataAccess.Client;
using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using System;
using System.Collections;
using System.Collections.Generic;
using System.Data;
using System.Linq;
using System.Text;

namespace Pevewap.Web.Transaction
{
    /// <summary>
    /// 事業計画メンテナンス画面トランザクション
    /// </summary>
    public class L0102Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0102Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 事業計画情報を取得
        /// </summary>
        /// <param name="model"></param>
        public void Search(L0102Model model)
        {
            // SQLファイルを読み込む。
            StringBuilder sql = ReadSqlFile("SQL_L0102_S01");
            var parameters = new OracleParameters();
            parameters.Add("year", model.Query.CurrentYear);
            parameters.Add("ccn", SystemConst.CCN_DEFAULT);
            parameters.Add("business_plan_no", model.Query.BUSINESS_PLAN_NO);
            var table = this.dao.Select(sql.ToString(), parameters);
            if (table.Rows.OfType<DataRow>().Any())
            {
                var row = table.Rows.OfType<DataRow>().First();
                model.Query.PLAN_KB = StringUtil.ToFormVal(row["PLAN_KB"].ToString());
                model.Query.INVEST_KB = StringUtil.ToFormVal(row["INVEST_KB"].ToString());
                model.Query.DEPARTMENT = StringUtil.ToFormVal(row["DEPARTMENT"].ToString());
                model.Query.FREE_PART = StringUtil.ToFormVal(row["FREE_PART"].ToString());
                model.Query.BUSINESS_PLAN_NO = StringUtil.ToFormVal(row["BUSINESS_PLAN_NO"].ToString());
                model.Query.PLAN_NAME = StringUtil.ToFormVal(row["PLAN_NAME"].ToString());
                model.Query.BUDGET_UM = StringUtil.ToFormVal(row["BUDGET_UM"].ToString());
                model.Query.BUDGET_NAME = StringUtil.ToFormVal(row["BUDGET_NAME"].ToString());
                model.Query.BUDGET_TYPE = StringUtil.ToFormVal(row["BUDGET_TYPE"].ToString());
                model.Query.PROJECT_CODE = StringUtil.ToFormVal(row["PROJECT_CODE"].ToString());
                model.Query.PROJECT_NAME = StringUtil.ToFormVal(row["PROJECT_NAME"].ToString());
                model.Query.BUSINESS_PLAN_TYPE = StringUtil.ToFormVal(row["BUSINESS_PLAN_TYPE"].ToString());
                model.Query.PERIOD_BEG = StringUtil.ToFormVal(row["PERIOD_BEG"].ToString());
                model.Query.PERIOD_END = StringUtil.ToFormVal(row["PERIOD_END"].ToString());
                model.Query.FIRST_KEIRI_APPR_DATE = StringUtil.ToFormVal(row["FIRST_KEIRI_APPR_DATE"].ToString() ?? string.Empty);
                model.Query.STATUS = StringUtil.ToFormVal(row["STATUS"].ToString() ?? string.Empty);
                model.Query.FIRST_PLAN_YM = StringUtil.ToFormVal(row["FIRST_YM"].ToString());
                model.Query.PURPOSE_L_CLASS = StringUtil.ToFormVal(row["PURPOSE_L_CLASS"].ToString());
                model.Query.PURPOSE_S_CLASS = StringUtil.ToFormVal(row["PURPOSE_S_CLASS"].ToString());
                model.Query.PURPOSE_OTHER = StringUtil.ToFormVal(row["PURPOSE_OTHER"].ToString());
                model.Query.FREE_NOTE1 = StringUtil.ToFormVal(row["FREE_NOTE1"].ToString());
                model.Query.FREE_NOTE2 = StringUtil.ToFormVal(row["FREE_NOTE2"].ToString());
                model.Query.LOCK_DATE = StringUtil.ToFormVal(row["LOCK_DATE"].ToString());
                model.Query.LOCK_TIME = StringUtil.ToFormVal(row["LOCK_TIME"].ToString());
                model.Query.COMP_FLAG = StringUtil.ToFormVal(row["COMP_FLAG"].ToString());
            }
        }

        /// <summary>
        /// 事業計画明細情報から事業計画内訳ファイルを取得する。
        /// </summary>
        /// <param name="filename">ファイル名</param>
        /// <param name="planym">計画年月日</param>
        /// <param name="businessPlanNo">事業計画番号</param>
        public byte[] SelectFileContents(string filename, string planym, string businessPlanNo)
        {
            // SQLファイルを読み込む。
            StringBuilder sql = ReadSqlFile("SQL_L0102_S04");
            var parameters = new OracleParameters();
            parameters.Add("ccn", SystemConst.CCN_DEFAULT);
            parameters.Add("business_plan_no", businessPlanNo);
            parameters.Add("plan_ym", planym);
            parameters.Add("filename", filename);
            OracleDataReader reader = null;
            byte[] outByte = null;
            try
            {
                reader = this.dao.ExecuteReader(sql.ToString(), parameters.ToArray());
                if (reader.Read())
                    outByte = (Byte[])reader["FILE_CONTENTS"];
            }
            catch (Exception)
            {
                throw;
            }
            finally
            {
                reader.Close();
            }
            return outByte;
        }

        /// <summary>
        /// 事業計画金額合計情報を取得
        /// </summary>
        /// <param name="model"></param>
        public void SelectTotalAmountInfo(L0102Model model)
        {
            StringBuilder sql = this.ReadSqlFile("SQL_L0102_S02");
            var parameters = new OracleParameters();
            parameters.Add("ccn", SystemConst.CCN_DEFAULT);
            parameters.Add("business_plan_no", model.Query.BUSINESS_PLAN_NO);
            parameters.Add("plan_ym", model.Query.COMPARE_PLAN_YM);
            string roll_first = "0";
            string roll_compare = "0";
            if (model.Query.ARRANGE_FLAG)
            {
                int curYear = Convert.ToInt32(model.Query.CurrentYear);
                int firstYear = Convert.ToInt32(model.Query.FIRST_PLAN_YM.Substring(0, 4));
                int comYear = 0;
                string comMonth = string.Empty;
                if (model.Query.COMPARE_PLAN_YM != null && model.Query.COMPARE_PLAN_YM.Length >= 6)
                {
                    comYear = Convert.ToInt32(model.Query.COMPARE_PLAN_YM.Substring(0, 4));
                    comMonth = model.Query.COMPARE_PLAN_YM.Substring(4, 2);
                }
                else
                {
                    comYear = curYear;
                    comMonth = model.Query.CurrentYearMonth.Substring(4, 2);
                }
                string firstMonth = model.Query.FIRST_PLAN_YM.Substring(4, 2);
                if (firstMonth.Equals("01") || firstMonth.Equals("02") || firstMonth.Equals("03"))
                    firstYear -= 1;
                if (comMonth.Equals("01") || comMonth.Equals("02") || comMonth.Equals("03"))
                    comYear -= 1;
                roll_first = (curYear - firstYear).ToString();
                roll_compare = (curYear - comYear).ToString();
            }
            parameters.Add("roll_first", roll_first);
            parameters.Add("roll_compare", roll_compare);
            DataTable dt = dao.Select(sql.ToString(), parameters);
            model.TotalAmountList = L0102Transaction.ConvertToList<L0102Model.L0102TotalAmount>(dt);
        }

        /// <summary>
        /// DB取得値をView表示形式に変換
        /// </summary>
        /// <param name="model"></param>
        public static void ConvertValueForView(L0102Model model)
        {
            var result = model.MonthlyAmountList;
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
        /// 編集します。
        /// </summary>
        public static void EditTotalAmountInfo(DataTable dt)
        {
            foreach (DataRow row in dt.Rows)
                if (dt.Columns.Contains("PLAN_YM"))
                {
                    string val = !string.IsNullOrWhiteSpace(row["PLAN_YM"].ToString()) ? string.Format("({0})", row["PLAN_YM"].ToString()) : string.Empty;
                    row["ROW_TITLE"] = string.Format(L0102Model.RowTitle[int.Parse(row["REC_NO"].ToString())], val);
                }
        }

        /// <summary>
        /// DataTableをリストへ変換
        /// </summary>
        /// <typeparam name="T"></typeparam>
        /// <param name="dt"></param>
        /// <returns></returns>
        public static List<T> ConvertToList<T>(DataTable dt)
        {
            var columnNames = dt.Columns.Cast<DataColumn>().Select(c => c.ColumnName).ToList();
            var properties = typeof(T).GetProperties();
            return dt.AsEnumerable().Select(row =>
            {
                var objT = Activator.CreateInstance<T>();
                foreach (var pro in properties)
                    if (columnNames.Contains(pro.Name))
                        pro.SetValue(objT, row[pro.Name].ToString(), null);
                return objT;
            }).ToList();
        }

        /// <summary>
        /// リストをDataTableへ変換
        /// </summary>
        /// <typeparam name="T"></typeparam>
        /// <param name="list"></param>
        /// <returns></returns>
        public static DataTable ConvertToDataTable<T>(T list) where T : IList
        {
            var table = new DataTable(typeof(T).GetGenericArguments()[0].Name);
            typeof(T).GetGenericArguments()[0].GetProperties().ToList().ForEach(p => table.Columns.Add(p.Name, p.PropertyType));
            foreach (var item in list)
            {
                var row = table.NewRow();
                item.GetType().GetProperties().ToList().ForEach(p => row[p.Name] = p.GetValue(item, null));
                table.Rows.Add(row);
            }
            return table;
        }

        #region 事業計画作成処理

        /// <summary>
        /// 事業計画作成処理
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public int Create(L0102Model model, L0102Model.L0102TotalAmount totalAmount, string fileName)
        {
            DateTime? sysdate = GetSysdate();
            using (var trans = dao.BeginTrans())
                try
                {
                    // 事業計画番号を採番
                    string businessPlanNo = this.CreateBusinessPlanNo(model);
                    if (string.IsNullOrWhiteSpace(businessPlanNo))
                        throw new ApplicationException("Error.");
                    int cnt = this.InsertL201(businessPlanNo, model, sysdate);
                    if (cnt == 0)
                        throw new ApplicationException("Updated.");
                    cnt = this.InsertL202(businessPlanNo, model, totalAmount, fileName, sysdate);
                    if (cnt == 0)
                        throw new ApplicationException("Updated.");
                    cnt = this.InsertL203(businessPlanNo, model, sysdate);
                    if (cnt == 0)
                        throw new ApplicationException("Updated.");
                    cnt = this.InsertL204(businessPlanNo, model, sysdate);
                    if (cnt == 0)
                        throw new ApplicationException("Updated.");
                    cnt = this.InsertL207(businessPlanNo, model, sysdate);
                    if (cnt == 0)
                        throw new ApplicationException("Updated.");
                    // 全ての追加が正常な場合、新しい事業計画番号をモデルにセットする。
                    model.Query.BUSINESS_PLAN_NO = businessPlanNo;
                    dao.CommitTrans(trans);
                    return cnt;
                }
                catch (Exception ex)
                {
                    if (dao.Conncetion.State != ConnectionState.Closed)
                        dao.RollbackTrans(trans);
                    if (ex.Message == "Updated." || ex.Message == "Error.")
                        return -1;
                    else
                        throw;
                }

        }

        /// <summary>
        /// 事業計画ヘッダ情報作成処理
        /// </summary>
        /// <param name="model">L0102Model</param>
        /// <param name="sysdate">システム日付</param>
        /// <returns>追加件数</returns>
        private int InsertL201(string businessPlanNo, L0102Model model, DateTime? sysdate)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0102_A01");
            OracleParameters oraParam = new OracleParameters();
            oraParam.Add("ccn", StringUtil.ToDbStrVal(SystemConst.CCN_DEFAULT));
            oraParam.Add("business_plan_no", StringUtil.ToDbStrVal(businessPlanNo));
            oraParam.Add("budget", StringUtil.ToDbStrVal(model.Query.BUDGET_UM));
            oraParam.Add("budget_name", StringUtil.ToDbStrVal(model.Query.BUDGET_NAME));
            oraParam.Add("project_code", StringUtil.ToDbStrVal(model.Query.PROJECT_CODE));
            oraParam.Add("business_plan_type", StringUtil.ToDbStrVal(model.Query.BUSINESS_PLAN_TYPE));
            oraParam.Add("plan_name", StringUtil.ToDbStrVal(model.Query.PLAN_NAME));
            oraParam.Add("period_beg", StringUtil.ToDbStrVal(model.Query.PERIOD_BEG.Replace("/", "")));
            oraParam.Add("period_end", StringUtil.ToDbStrVal(model.Query.PERIOD_END.Replace("/", "")));
            oraParam.Add("status", StringUtil.ToDbStrVal(SystemConst.STATUS.MODYFING));
            oraParam.Add("first_ym", StringUtil.ToDbStrVal(model.Query.CurrentYearMonth));
            oraParam.Add("current_ym", StringUtil.ToDbStrVal(model.Query.CurrentYearMonth));
            oraParam.Add("extend_flag", StringUtil.ToDbStrVal(model.Query.EXTEND_FLAG));
            oraParam.Add("extra_flag", StringUtil.ToDbStrVal(model.Query.EXTRA_FLG));
            oraParam.Add("purpose_l_class", StringUtil.ToDbStrVal(model.Query.PURPOSE_L_CLASS));
            oraParam.Add("purpose_s_class", StringUtil.ToDbStrVal(model.Query.PURPOSE_S_CLASS));
            oraParam.Add("purpose_other", StringUtil.ToDbStrVal(model.Query.PURPOSE_OTHER));
            oraParam.Add("free_note1", StringUtil.ToDbStrVal(model.Query.FREE_NOTE1));
            oraParam.Add("free_note2", StringUtil.ToDbStrVal(model.Query.FREE_NOTE2));
            oraParam.Add("budget_type", StringUtil.ToDbStrVal(model.Query.BUDGET_TYPE));
            oraParam.Add("comp_flag", SystemConst.COMP_FLG.O);
            oraParam.Add("lock_date", sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_DATE));
            oraParam.Add("lock_time", StringUtil.ToDbStrVal(sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_TIME)));
            oraParam.Add("insert_dtm", StringUtil.ToDbStrVal(sysdate.Value.ToString()));
            oraParam.Add("insert_program", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("insert_id", StringUtil.ToDbStrVal(model.Query.UPDATE_ID));
            oraParam.Add("update_dtm", StringUtil.ToDbStrVal(sysdate.Value.ToString()));
            oraParam.Add("update_program", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("update_id", StringUtil.ToDbStrVal(model.Query.UPDATE_ID));
            return dao.Execute(sqlCommand.ToString(), oraParam);
        }

        /// <summary>
        /// 事業計画明細情報作成処理
        /// </summary>
        /// <param name="businessPlanNo">事業計画番号</param>
        /// <param name="model">L0102Model</param>
        /// <param name="totalAmountList">totalAmount</param>
        /// <param name="fileName">アップロードファイル名</param>
        /// <param name="sysdate">システム日付</param>
        /// <returns>追加件数</returns>
        private int InsertL202(string businessPlanNo, L0102Model model, L0102Model.L0102TotalAmount totalAmount, string fileName, DateTime? sysdate)
        {
            DataTable dt = model.Query.MONTHLY_AMOUNT_DATATABLE;
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0102_A02");
            StringBuilder sqlFileUpload = new StringBuilder();
            StringBuilder sqlFileUploadValue = new StringBuilder();
            OracleParameters oraParam = new OracleParameters();
            var currentPlan = dt.Rows[2];
            oraParam.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParam.Add("business_plan_no", businessPlanNo);
            oraParam.Add("plan_ym", model.Query.CurrentYearMonth);
            oraParam.Add("plan_end_ym", StringUtil.ToDbStrVal(model.Query.PLAN_END_YM));
            oraParam.Add("business_plan_sum", StringUtil.ToLong(totalAmount.BUSINESS_PLAN_SUM));
            oraParam.Add("internal_expenses", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.INTERNAL_EXPENSES.Name])));
            oraParam.Add("past_plan_sum", 0);
            oraParam.Add("prev_plan_sum", 0);
            oraParam.Add("curr_plan_sum", StringUtil.ToLong(totalAmount.CURR_PLAN_SUM));
            oraParam.Add("next_plan_sum", StringUtil.ToLong(totalAmount.NEXT_PLAN_SUM));
            oraParam.Add("nex2_plan_sum", StringUtil.ToLong(totalAmount.NEX2_PLAN_SUM));
            oraParam.Add("prev_plan_04m", 0);
            oraParam.Add("prev_plan_05m", 0);
            oraParam.Add("prev_plan_06m", 0);
            oraParam.Add("prev_plan_07m", 0);
            oraParam.Add("prev_plan_08m", 0);
            oraParam.Add("prev_plan_09m", 0);
            oraParam.Add("prev_plan_10m", 0);
            oraParam.Add("prev_plan_11m", 0);
            oraParam.Add("prev_plan_12m", 0);
            oraParam.Add("prev_plan_13m", 0);
            oraParam.Add("prev_plan_14m", 0);
            oraParam.Add("prev_plan_15m", 0);
            oraParam.Add("curr_plan_04m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_04M.Name])));
            oraParam.Add("curr_plan_05m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_05M.Name])));
            oraParam.Add("curr_plan_06m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_06M.Name])));
            oraParam.Add("curr_plan_07m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_07M.Name])));
            oraParam.Add("curr_plan_08m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_08M.Name])));
            oraParam.Add("curr_plan_09m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_09M.Name])));
            oraParam.Add("curr_plan_10m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_10M.Name])));
            oraParam.Add("curr_plan_11m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_11M.Name])));
            oraParam.Add("curr_plan_12m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_12M.Name])));
            oraParam.Add("curr_plan_13m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_13M.Name])));
            oraParam.Add("curr_plan_14m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_14M.Name])));
            oraParam.Add("curr_plan_15m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_15M.Name])));
            oraParam.Add("next_plan_04m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_04M.Name])));
            oraParam.Add("next_plan_05m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_05M.Name])));
            oraParam.Add("next_plan_06m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_06M.Name])));
            oraParam.Add("next_plan_07m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_07M.Name])));
            oraParam.Add("next_plan_08m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_08M.Name])));
            oraParam.Add("next_plan_09m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_09M.Name])));
            oraParam.Add("next_plan_10m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_10M.Name])));
            oraParam.Add("next_plan_11m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_11M.Name])));
            oraParam.Add("next_plan_12m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_12M.Name])));
            oraParam.Add("next_plan_13m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_13M.Name])));
            oraParam.Add("next_plan_14m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_14M.Name])));
            oraParam.Add("next_plan_15m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_15M.Name])));
            oraParam.Add("nex2_plan_04m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_04M.Name])));
            oraParam.Add("nex2_plan_05m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_05M.Name])));
            oraParam.Add("nex2_plan_06m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_06M.Name])));
            oraParam.Add("nex2_plan_07m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_07M.Name])));
            oraParam.Add("nex2_plan_08m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_08M.Name])));
            oraParam.Add("nex2_plan_09m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_09M.Name])));
            oraParam.Add("nex2_plan_10m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_10M.Name])));
            oraParam.Add("nex2_plan_11m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_11M.Name])));
            oraParam.Add("nex2_plan_12m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_12M.Name])));
            oraParam.Add("nex2_plan_13m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_13M.Name])));
            oraParam.Add("nex2_plan_14m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_14M.Name])));
            oraParam.Add("nex2_plan_15m", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_15M.Name])));
            // ファイル更新
            if (!string.IsNullOrWhiteSpace(fileName))
            {
                sqlFileUpload.AppendLine("  , FILE_NAME ");
                sqlFileUpload.AppendLine("  , FILE_CONTENTS ");
                sqlFileUploadValue.AppendLine(", :file_name");
                sqlFileUploadValue.AppendLine(", :file_contents");
                oraParam.Add("file_name", fileName);
                oraParam.Add(new OracleParameter
                {
                    ParameterName = "file_contents",
                    OracleDbType = OracleDbType.Blob,
                    Value = totalAmount.FILE_CONTENT
                });
            }
            oraParam.Add("lock_date", sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_DATE));
            oraParam.Add("lock_time", StringUtil.ToDbStrVal(sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_TIME)));
            oraParam.Add("insert_dtm", StringUtil.ToDbStrVal(sysdate.Value.ToString()));
            oraParam.Add("insert_program", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("insert_id", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("update_dtm", StringUtil.ToDbStrVal(sysdate.Value.ToString()));
            oraParam.Add("update_program", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("update_id", StringUtil.ToDbStrVal(model.Query.UPDATE_ID));
            string sql = sqlCommand.ToString().Replace("#FILE_UPLOAD#", sqlFileUpload.ToString());
            sql = sql.Replace("#FILE_UPLOAD_VALUE#", sqlFileUploadValue.ToString());
            return dao.Execute(sql, oraParam);
        }

        /// <summary>
        /// 事業計画実績明細情報作成処理
        /// </summary>
        /// <param name="businessPlanNo">事業計画番号</param>
        /// <param name="model">L0102Model</param>
        /// <param name="sysdate">システム日付</param>
        /// <returns>追加件数</returns>
        private int InsertL203(string businessPlanNo, L0102Model model, DateTime? sysdate)
        {
            DataTable dt = model.Query.MONTHLY_AMOUNT_DATATABLE;
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0102_A03");
            OracleParameters oraParam = new OracleParameters();
            var currentPlan = dt.Rows[2];
            oraParam.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParam.Add("business_plan_no", businessPlanNo);
            oraParam.Add("plan_ym", model.Query.CurrentYearMonth);
            oraParam.Add("plan_end_ym", StringUtil.ToDbStrVal(model.Query.PLAN_END_YM));
            oraParam.Add("approved_sum", 0);
            oraParam.Add("past_approved_sum", 0);
            oraParam.Add("prev_approved_sum", 0);
            oraParam.Add("curr_approved_sum", 0);
            oraParam.Add("next_approved_sum", 0);
            oraParam.Add("nex2_approved_sum", 0);
            oraParam.Add("prev_approved_04m", 0);
            oraParam.Add("prev_approved_05m", 0);
            oraParam.Add("prev_approved_06m", 0);
            oraParam.Add("prev_approved_07m", 0);
            oraParam.Add("prev_approved_08m", 0);
            oraParam.Add("prev_approved_09m", 0);
            oraParam.Add("prev_approved_10m", 0);
            oraParam.Add("prev_approved_11m", 0);
            oraParam.Add("prev_approved_12m", 0);
            oraParam.Add("prev_approved_13m", 0);
            oraParam.Add("prev_approved_14m", 0);
            oraParam.Add("prev_approved_15m", 0);
            oraParam.Add("curr_approved_04m", 0);
            oraParam.Add("curr_approved_05m", 0);
            oraParam.Add("curr_approved_06m", 0);
            oraParam.Add("curr_approved_07m", 0);
            oraParam.Add("curr_approved_08m", 0);
            oraParam.Add("curr_approved_09m", 0);
            oraParam.Add("curr_approved_10m", 0);
            oraParam.Add("curr_approved_11m", 0);
            oraParam.Add("curr_approved_12m", 0);
            oraParam.Add("curr_approved_13m", 0);
            oraParam.Add("curr_approved_14m", 0);
            oraParam.Add("curr_approved_15m", 0);
            oraParam.Add("next_approved_04m", 0);
            oraParam.Add("next_approved_05m", 0);
            oraParam.Add("next_approved_06m", 0);
            oraParam.Add("next_approved_07m", 0);
            oraParam.Add("next_approved_08m", 0);
            oraParam.Add("next_approved_09m", 0);
            oraParam.Add("next_approved_10m", 0);
            oraParam.Add("next_approved_11m", 0);
            oraParam.Add("next_approved_12m", 0);
            oraParam.Add("next_approved_13m", 0);
            oraParam.Add("next_approved_14m", 0);
            oraParam.Add("next_approved_15m", 0);
            oraParam.Add("nex2_approved_04m", 0);
            oraParam.Add("nex2_approved_05m", 0);
            oraParam.Add("nex2_approved_06m", 0);
            oraParam.Add("nex2_approved_07m", 0);
            oraParam.Add("nex2_approved_08m", 0);
            oraParam.Add("nex2_approved_09m", 0);
            oraParam.Add("nex2_approved_10m", 0);
            oraParam.Add("nex2_approved_11m", 0);
            oraParam.Add("nex2_approved_12m", 0);
            oraParam.Add("nex2_approved_13m", 0);
            oraParam.Add("nex2_approved_14m", 0);
            oraParam.Add("nex2_approved_15m", 0);
            oraParam.Add("lock_date", sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_DATE));
            oraParam.Add("lock_time", StringUtil.ToDbStrVal(sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_TIME)));
            oraParam.Add("insert_dtm", StringUtil.ToDbStrVal(sysdate.Value.ToString()));
            oraParam.Add("insert_program", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("insert_id", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("update_dtm", StringUtil.ToDbStrVal(sysdate.Value.ToString()));
            oraParam.Add("update_program", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("update_id", StringUtil.ToDbStrVal(model.Query.UPDATE_ID));
            return dao.Execute(sqlCommand.ToString(), oraParam);
        }

        /// <summary>
        /// 事業計画発注実績情報作成処理
        /// </summary>
        /// <param name="businessPlanNo">事業計画番号</param>
        /// <param name="model">L0102Model</param>
        /// <param name="sysdate">システム日付</param>
        /// <returns>追加件数</returns>
        private int InsertL204(string businessPlanNo, L0102Model model, DateTime? sysdate)
        {
            DataTable dt = model.Query.MONTHLY_AMOUNT_DATATABLE;
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0102_A04");
            OracleParameters oraParam = new OracleParameters();
            var currentPlan = dt.Rows[2];
            oraParam.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParam.Add("business_plan_no", businessPlanNo);
            oraParam.Add("plan_ym", model.Query.CurrentYearMonth);
            oraParam.Add("plan_end_ym", StringUtil.ToDbStrVal(model.Query.PLAN_END_YM));
            oraParam.Add("ordered_sum", 0);
            oraParam.Add("past_ordered_sum", 0);
            oraParam.Add("prev_ordered_sum", 0);
            oraParam.Add("curr_ordered_sum", 0);
            oraParam.Add("next_ordered_sum", 0);
            oraParam.Add("nex2_ordered_sum", 0);
            oraParam.Add("prev_ordered_04m", 0);
            oraParam.Add("prev_ordered_05m", 0);
            oraParam.Add("prev_ordered_06m", 0);
            oraParam.Add("prev_ordered_07m", 0);
            oraParam.Add("prev_ordered_08m", 0);
            oraParam.Add("prev_ordered_09m", 0);
            oraParam.Add("prev_ordered_10m", 0);
            oraParam.Add("prev_ordered_11m", 0);
            oraParam.Add("prev_ordered_12m", 0);
            oraParam.Add("prev_ordered_13m", 0);
            oraParam.Add("prev_ordered_14m", 0);
            oraParam.Add("prev_ordered_15m", 0);
            oraParam.Add("curr_ordered_04m", 0);
            oraParam.Add("curr_ordered_05m", 0);
            oraParam.Add("curr_ordered_06m", 0);
            oraParam.Add("curr_ordered_07m", 0);
            oraParam.Add("curr_ordered_08m", 0);
            oraParam.Add("curr_ordered_09m", 0);
            oraParam.Add("curr_ordered_10m", 0);
            oraParam.Add("curr_ordered_11m", 0);
            oraParam.Add("curr_ordered_12m", 0);
            oraParam.Add("curr_ordered_13m", 0);
            oraParam.Add("curr_ordered_14m", 0);
            oraParam.Add("curr_ordered_15m", 0);
            oraParam.Add("next_ordered_04m", 0);
            oraParam.Add("next_ordered_05m", 0);
            oraParam.Add("next_ordered_06m", 0);
            oraParam.Add("next_ordered_07m", 0);
            oraParam.Add("next_ordered_08m", 0);
            oraParam.Add("next_ordered_09m", 0);
            oraParam.Add("next_ordered_10m", 0);
            oraParam.Add("next_ordered_11m", 0);
            oraParam.Add("next_ordered_12m", 0);
            oraParam.Add("next_ordered_13m", 0);
            oraParam.Add("next_ordered_14m", 0);
            oraParam.Add("next_ordered_15m", 0);
            oraParam.Add("nex2_ordered_04m", 0);
            oraParam.Add("nex2_ordered_05m", 0);
            oraParam.Add("nex2_ordered_06m", 0);
            oraParam.Add("nex2_ordered_07m", 0);
            oraParam.Add("nex2_ordered_08m", 0);
            oraParam.Add("nex2_ordered_09m", 0);
            oraParam.Add("nex2_ordered_10m", 0);
            oraParam.Add("nex2_ordered_11m", 0);
            oraParam.Add("nex2_ordered_12m", 0);
            oraParam.Add("nex2_ordered_13m", 0);
            oraParam.Add("nex2_ordered_14m", 0);
            oraParam.Add("nex2_ordered_15m", 0);
            oraParam.Add("lock_date", sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_DATE));
            oraParam.Add("lock_time", StringUtil.ToDbStrVal(sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_TIME)));
            oraParam.Add("insert_dtm", StringUtil.ToDbStrVal(sysdate.Value.ToString()));
            oraParam.Add("insert_program", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("insert_id", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("update_dtm", StringUtil.ToDbStrVal(sysdate.Value.ToString()));
            oraParam.Add("update_program", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("update_id", StringUtil.ToDbStrVal(model.Query.UPDATE_ID));
            return dao.Execute(sqlCommand.ToString(), oraParam);
        }

        /// <summary>
        /// 事業計画検収実績情報作成処理
        /// </summary>
        /// <param name="businessPlanNo">事業計画番号</param>
        /// <param name="model">L0102Model</param>
        /// <param name="sysdate">システム日付</param>
        /// <returns>追加件数</returns>
        private int InsertL207(string businessPlanNo, L0102Model model, DateTime? sysdate)
        {
            DataTable dt = model.Query.MONTHLY_AMOUNT_DATATABLE;
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0102_A05");
            OracleParameters oraParam = new OracleParameters();
            var currentPlan = dt.Rows[2];
            oraParam.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParam.Add("business_plan_no", businessPlanNo);
            oraParam.Add("plan_ym", model.Query.CurrentYearMonth);
            oraParam.Add("plan_end_ym", StringUtil.ToDbStrVal(model.Query.PLAN_END_YM));
            oraParam.Add("checked_sum", 0);
            oraParam.Add("past_checked_sum", 0);
            oraParam.Add("prev_checked_sum", 0);
            oraParam.Add("curr_checked_sum", 0);
            oraParam.Add("next_checked_sum", 0);
            oraParam.Add("nex2_checked_sum", 0);
            oraParam.Add("prev_checked_04m", 0);
            oraParam.Add("prev_checked_05m", 0);
            oraParam.Add("prev_checked_06m", 0);
            oraParam.Add("prev_checked_07m", 0);
            oraParam.Add("prev_checked_08m", 0);
            oraParam.Add("prev_checked_09m", 0);
            oraParam.Add("prev_checked_10m", 0);
            oraParam.Add("prev_checked_11m", 0);
            oraParam.Add("prev_checked_12m", 0);
            oraParam.Add("prev_checked_13m", 0);
            oraParam.Add("prev_checked_14m", 0);
            oraParam.Add("prev_checked_15m", 0);
            oraParam.Add("curr_checked_04m", 0);
            oraParam.Add("curr_checked_05m", 0);
            oraParam.Add("curr_checked_06m", 0);
            oraParam.Add("curr_checked_07m", 0);
            oraParam.Add("curr_checked_08m", 0);
            oraParam.Add("curr_checked_09m", 0);
            oraParam.Add("curr_checked_10m", 0);
            oraParam.Add("curr_checked_11m", 0);
            oraParam.Add("curr_checked_12m", 0);
            oraParam.Add("curr_checked_13m", 0);
            oraParam.Add("curr_checked_14m", 0);
            oraParam.Add("curr_checked_15m", 0);
            oraParam.Add("next_checked_04m", 0);
            oraParam.Add("next_checked_05m", 0);
            oraParam.Add("next_checked_06m", 0);
            oraParam.Add("next_checked_07m", 0);
            oraParam.Add("next_checked_08m", 0);
            oraParam.Add("next_checked_09m", 0);
            oraParam.Add("next_checked_10m", 0);
            oraParam.Add("next_checked_11m", 0);
            oraParam.Add("next_checked_12m", 0);
            oraParam.Add("next_checked_13m", 0);
            oraParam.Add("next_checked_14m", 0);
            oraParam.Add("next_checked_15m", 0);
            oraParam.Add("nex2_checked_04m", 0);
            oraParam.Add("nex2_checked_05m", 0);
            oraParam.Add("nex2_checked_06m", 0);
            oraParam.Add("nex2_checked_07m", 0);
            oraParam.Add("nex2_checked_08m", 0);
            oraParam.Add("nex2_checked_09m", 0);
            oraParam.Add("nex2_checked_10m", 0);
            oraParam.Add("nex2_checked_11m", 0);
            oraParam.Add("nex2_checked_12m", 0);
            oraParam.Add("nex2_checked_13m", 0);
            oraParam.Add("nex2_checked_14m", 0);
            oraParam.Add("nex2_checked_15m", 0);
            oraParam.Add("lock_date", sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_DATE));
            oraParam.Add("lock_time", StringUtil.ToDbStrVal(sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_TIME)));
            oraParam.Add("insert_dtm", StringUtil.ToDbStrVal(sysdate.Value.ToString()));
            oraParam.Add("insert_program", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("insert_id", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("update_dtm", StringUtil.ToDbStrVal(sysdate.Value.ToString()));
            oraParam.Add("update_program", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("update_id", StringUtil.ToDbStrVal(model.Query.UPDATE_ID));
            return dao.Execute(sqlCommand.ToString(), oraParam);
        }

        #endregion

        #region クローズ処理

        /// <summary>
        /// 事業計画完了処理
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public int CloseUpdate(L0102Model model)
        {
            DateTime? sysdate = GetSysdate();
            using (var trans = dao.BeginTrans())
                try
                {
                    int cnt = this.GetApprovalCount(model.Query.BUSINESS_PLAN_NO);
                    if (cnt > 0)
                        throw new ApplicationException("Approved Error.");
                    cnt = this.UpdateL201Completion(model, sysdate);
                    if (cnt == 0)
                        throw new ApplicationException("Updated.");
                    dao.CommitTrans(trans);
                    return cnt;
                }
                catch (Exception ex)
                {
                    if (dao.Conncetion.State != ConnectionState.Closed)
                        dao.RollbackTrans(trans);
                    if (ex.Message == "Approved Error.")
                        return -2;
                    else if (ex.Message == "Updated.")
                        return -1;
                    else
                        throw;
                }
        }

        #endregion

        #region 削除処理

        /// <summary>
        /// 事業計画削除処理
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public int DeleteUpdate(L0102Model model)
        {
            DateTime? sysdate = GetSysdate();
            using (var trans = dao.BeginTrans())
                try
                {
                    int cnt = this.GetApprovalCount(model.Query.BUSINESS_PLAN_NO);
                    if (cnt > 0)
                        throw new ApplicationException("Approved Error.");
                    cnt = this.DeleteL207(model, sysdate);
                    cnt = this.DeleteL204(model, sysdate);
                    cnt = this.DeleteL203(model, sysdate);
                    cnt = this.DeleteL202(model, sysdate);
                    cnt = this.DeleteL201(model, sysdate);
                    if (cnt == 0)
                        throw new ApplicationException("Dpdated.");
                    dao.CommitTrans(trans);
                    return cnt;
                }
                catch (Exception ex)
                {
                    if (dao.Conncetion.State != ConnectionState.Closed)
                        dao.RollbackTrans(trans);
                    if (ex.Message == "Approved Error.")
                        return -2;
                    else if (ex.Message == "Dpdated.")
                        return -1;
                    else
                        throw;
                }
        }

        #endregion

        #region 事業計画更新処理

        /// <summary>
        /// 事業計画更新処理
        /// </summary>
        /// <param name="model"></param>
        public int Update(L0102Model model, L0102Model.L0102TotalAmount totalAmount, string fileName)
        {
            DateTime? sysdate = GetSysdate();
            using (var trans = dao.BeginTrans())
                try
                {
                    int cnt = this.UpdateL201(model, sysdate);
                    if (cnt == 0)
                        throw new ApplicationException("Updated.");
                    cnt = this.UpdateL202(model, totalAmount, fileName, sysdate);
                    if (cnt == 0)
                        throw new ApplicationException("Updated.");
                    if (model.Query.EXTEND_FLAG == SystemConst.Common.ON.ToString())
                    {
                        cnt = this.UpdateL205(model, sysdate);
                        if (cnt == 0)
                            throw new ApplicationException("Updated.");
                    }
                    dao.CommitTrans(trans);
                    return cnt;
                }
                catch (Exception ex)
                {
                    if (dao.Conncetion.State != ConnectionState.Closed)
                        dao.RollbackTrans(trans);
                    if (ex.Message == "Updated.")
                        return -1;
                    else
                        throw;
                }
        }

        /// <summary>
        /// 事業計画ヘッダ情報更新処理（現在計画を更新）
        /// </summary>
        /// <param name="model">L0102Model</param>
        /// <param name="sysdate">システム日付</param>
        /// <returns>更新件数</returns>
        private int UpdateL201(L0102Model model, DateTime? sysdate)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0102_U01");
            OracleParameters oraParam = new OracleParameters();
            // 更新値のセット
            oraParam.Add("budget", StringUtil.ToDbStrVal(model.Query.BUDGET_UM));
            oraParam.Add("budgetName", StringUtil.ToDbStrVal(model.Query.BUDGET_NAME));
            oraParam.Add("projectCode", StringUtil.ToDbStrVal(model.Query.PROJECT_CODE));
            oraParam.Add("businessPlanType", StringUtil.ToDbStrVal(model.Query.BUSINESS_PLAN_TYPE));
            oraParam.Add("planName", StringUtil.ToDbStrVal(model.Query.PLAN_NAME));
            oraParam.Add("periodBeg", StringUtil.ToDbStrVal(model.Query.PERIOD_BEG).Replace("/", ""));
            oraParam.Add("periodEnd", StringUtil.ToDbStrVal(model.Query.PERIOD_END).Replace("/", ""));
            oraParam.Add("extendFlag", model.Query.EXTEND_FLAG);
            oraParam.Add("extraFlag", model.Query.EXTRA_FLG);
            oraParam.Add("purposeLClass", StringUtil.ToDbStrVal(model.Query.PURPOSE_L_CLASS));
            oraParam.Add("purposeSClass", StringUtil.ToDbStrVal(model.Query.PURPOSE_S_CLASS));
            oraParam.Add("purposeOther", StringUtil.ToDbStrVal(model.Query.PURPOSE_OTHER));
            oraParam.Add("freeNote1", StringUtil.ToDbStrVal(model.Query.FREE_NOTE1));
            oraParam.Add("freeNote2", StringUtil.ToDbStrVal(model.Query.FREE_NOTE2));
            oraParam.Add("budgetType", StringUtil.ToDbStrVal(model.Query.BUDGET_TYPE));
            oraParam.Add("lockDate", sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_DATE));
            oraParam.Add("lockTime", StringUtil.ToDbStrVal(sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_TIME)));
            oraParam.Add("updateDtm", StringUtil.ToDbStrVal(sysdate.Value.ToString()));
            oraParam.Add("updateProgram", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("updateId", StringUtil.ToDbStrVal(model.Query.UPDATE_ID));
            // 更新条件のセット
            oraParam.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParam.Add("businessPlanNo", model.Query.BUSINESS_PLAN_NO);
            oraParam.Add("load_lock_date", model.Query.LOCK_DATE);
            oraParam.Add("load_lock_time", model.Query.LOCK_TIME);
            return dao.Execute(sqlCommand.ToString(), oraParam);
        }

        /// <summary>
        /// 事業計画明細情報更新処理（現在計画を更新）
        /// </summary>
        /// <param name="model">L0102Model</param>
        /// <param name="totalAmountList">totalAmount</param>
        /// <param name="fileName">アップロードファイル名</param>
        /// <param name="sysdate">システム日付</param>
        /// <returns>更新件数</returns>
        private int UpdateL202(L0102Model model, L0102Model.L0102TotalAmount totalAmount, string fileName, DateTime? sysdate)
        {
            DataTable dt = model.Query.MONTHLY_AMOUNT_DATATABLE;
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0102_U02");
            StringBuilder sqlFileUpload = new StringBuilder();
            OracleParameters oraParam = new OracleParameters();
            var currentPlan = dt.Rows[2];
            // 更新値のセット
            oraParam.Add("plan_end_ym", model.Query.PLAN_END_YM);
            oraParam.Add("business_plan_sum", StringUtil.ToLong(L0102Model.RemoveDelimiter(totalAmount.BUSINESS_PLAN_SUM)));
            oraParam.Add("internalExpenses", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.INTERNAL_EXPENSES.Name])));
            oraParam.Add("past_plan_sum", StringUtil.ToLong(L0102Model.RemoveDelimiter(totalAmount.PAST_PLAN_SUM)));
            oraParam.Add("prev_plan_sum", StringUtil.ToLong(L0102Model.RemoveDelimiter(totalAmount.PREV_PLAN_SUM)));
            oraParam.Add("curr_plan_sum", StringUtil.ToLong(L0102Model.RemoveDelimiter(totalAmount.CURR_PLAN_SUM)));
            oraParam.Add("next_plan_sum", StringUtil.ToLong(L0102Model.RemoveDelimiter(totalAmount.NEXT_PLAN_SUM)));
            oraParam.Add("nex2_plan_sum", StringUtil.ToLong(L0102Model.RemoveDelimiter(totalAmount.NEX2_PLAN_SUM)));
            oraParam.Add("prevPlan04M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.PREV_PLAN_04M.Name])));
            oraParam.Add("prevPlan05M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.PREV_PLAN_05M.Name])));
            oraParam.Add("prevPlan06M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.PREV_PLAN_06M.Name])));
            oraParam.Add("prevPlan07M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.PREV_PLAN_07M.Name])));
            oraParam.Add("prevPlan08M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.PREV_PLAN_08M.Name])));
            oraParam.Add("prevPlan09M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.PREV_PLAN_09M.Name])));
            oraParam.Add("prevPlan10M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.PREV_PLAN_10M.Name])));
            oraParam.Add("prevPlan11M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.PREV_PLAN_11M.Name])));
            oraParam.Add("prevPlan12M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.PREV_PLAN_12M.Name])));
            oraParam.Add("prevPlan13M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.PREV_PLAN_13M.Name])));
            oraParam.Add("prevPlan14M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.PREV_PLAN_14M.Name])));
            oraParam.Add("prevPlan15M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.PREV_PLAN_15M.Name])));
            oraParam.Add("currPlan04M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_04M.Name])));
            oraParam.Add("currPlan05M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_05M.Name])));
            oraParam.Add("currPlan06M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_06M.Name])));
            oraParam.Add("currPlan07M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_07M.Name])));
            oraParam.Add("currPlan08M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_08M.Name])));
            oraParam.Add("currPlan09M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_09M.Name])));
            oraParam.Add("currPlan10M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_10M.Name])));
            oraParam.Add("currPlan11M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_11M.Name])));
            oraParam.Add("currPlan12M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_12M.Name])));
            oraParam.Add("currPlan13M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_13M.Name])));
            oraParam.Add("currPlan14M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_14M.Name])));
            oraParam.Add("currPlan15M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.CURR_PLAN_15M.Name])));
            oraParam.Add("nextPlan04M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_04M.Name])));
            oraParam.Add("nextPlan05M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_05M.Name])));
            oraParam.Add("nextPlan06M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_06M.Name])));
            oraParam.Add("nextPlan07M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_07M.Name])));
            oraParam.Add("nextPlan08M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_08M.Name])));
            oraParam.Add("nextPlan09M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_09M.Name])));
            oraParam.Add("nextPlan10M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_10M.Name])));
            oraParam.Add("nextPlan11M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_11M.Name])));
            oraParam.Add("nextPlan12M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_12M.Name])));
            oraParam.Add("nextPlan13M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_13M.Name])));
            oraParam.Add("nextPlan14M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_14M.Name])));
            oraParam.Add("nextPlan15M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEXT_PLAN_15M.Name])));
            oraParam.Add("nex2Plan04M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_04M.Name])));
            oraParam.Add("nex2Plan05M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_05M.Name])));
            oraParam.Add("nex2Plan06M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_06M.Name])));
            oraParam.Add("nex2Plan07M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_07M.Name])));
            oraParam.Add("nex2Plan08M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_08M.Name])));
            oraParam.Add("nex2Plan09M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_09M.Name])));
            oraParam.Add("nex2Plan10M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_10M.Name])));
            oraParam.Add("nex2Plan11M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_11M.Name])));
            oraParam.Add("nex2Plan12M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_12M.Name])));
            oraParam.Add("nex2Plan13M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_13M.Name])));
            oraParam.Add("nex2Plan14M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_14M.Name])));
            oraParam.Add("nex2Plan15M", StringUtil.ToLong(L0102Model.RemoveDelimiter(currentPlan[model.MonthlyAmountList.NEX2_PLAN_15M.Name])));
            // ファイル更新
            if (!string.IsNullOrWhiteSpace(fileName))
            {
                sqlFileUpload.Append("  , FILE_NAME = :file_name ");
                sqlFileUpload.Append("  , FILE_CONTENTS = :file_contents ");
                oraParam.Add("file_name", fileName);
                oraParam.Add(new OracleParameter
                {
                    ParameterName = "file_contents",
                    OracleDbType = OracleDbType.Blob,
                    Value = totalAmount.FILE_CONTENT
                });
            }
            // 排他用
            oraParam.Add("lockDate", sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_DATE));
            oraParam.Add("lockTime", StringUtil.ToDbStrVal(sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_TIME)));
            oraParam.Add("updateDtm", StringUtil.ToDbStrVal(sysdate.Value.ToString()));
            oraParam.Add("updateProgram", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("updateID", StringUtil.ToDbStrVal(model.Query.UPDATE_ID));
            // 更新条件のセット
            oraParam.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParam.Add("businessPlanNo", model.Query.BUSINESS_PLAN_NO);
            oraParam.Add("plan_ym", currentPlan[model.MonthlyAmountList.PLAN_YM.Name]);
            oraParam.Add("load_lock_date", totalAmount.LOCK_DATE);
            oraParam.Add("load_lock_time", totalAmount.LOCK_TIME);
            string sql = sqlCommand.ToString().Replace("#FILE_UPLOAD", sqlFileUpload.ToString());
            return dao.Execute(sql, oraParam);
        }

        /// <summary>
        /// 事業計画ヘッダ情報完了処理
        /// </summary>
        /// <param name="model">L0102Model</param>
        /// <param name="sysdate">システム日付</param>
        /// <returns>更新件数</returns>
        private int UpdateL201Completion(L0102Model model, DateTime? sysdate)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0102_U03");
            OracleParameters oraParam = new OracleParameters();
            oraParam.Add("comp_flag", SystemConst.COMP_FLG.C);
            oraParam.Add("lock_date", sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_DATE));
            oraParam.Add("lock_time", StringUtil.ToDbStrVal(sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_TIME)));
            oraParam.Add("update_dtm", StringUtil.ToDbStrVal(sysdate.Value.ToString()));
            oraParam.Add("update_program", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("update_id", StringUtil.ToDbStrVal(model.Query.UPDATE_ID));
            // 更新条件のセット
            oraParam.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParam.Add("business_plan_no", model.Query.BUSINESS_PLAN_NO);
            oraParam.Add("load_lock_date", model.Query.LOCK_DATE);
            oraParam.Add("load_lock_time", model.Query.LOCK_TIME);
            return dao.Execute(sqlCommand.ToString(), oraParam);
        }

        /// <summary>
        /// 稟議決裁ヘッダ情報更新処理
        /// </summary>
        /// <param name="model">L0102Model</param>
        /// <param name="sysdate">システム日付</param>
        /// <returns>更新件数</returns>
        private int UpdateL205(L0102Model model, DateTime? sysdate)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0102_U04");
            OracleParameters oraParam = new OracleParameters();
            oraParam.Add("extend_flag", SystemConst.FLAG.YES);
            oraParam.Add("lock_date", sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_DATE));
            oraParam.Add("lock_time", StringUtil.ToDbStrVal(sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_TIME)));
            oraParam.Add("update_dtm", StringUtil.ToDbStrVal(sysdate.Value.ToString()));
            oraParam.Add("update_program", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("update_id", StringUtil.ToDbStrVal(model.Query.UPDATE_ID));
            // 更新条件のセット
            oraParam.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParam.Add("business_plan_no", model.Query.BUSINESS_PLAN_NO);
            return dao.Execute(sqlCommand.ToString(), oraParam);
        }

        #endregion

        #region 事業計画削除処理

        /// <summary>
        /// 事業計画ヘッダ情報削除処理
        /// </summary>
        /// <param name="model">L0102Model</param>
        /// <param name="sysdate">システム日付</param>
        /// <returns>削除件数</returns>
        private int DeleteL201(L0102Model model, DateTime? sysdate)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0102_D01");
            OracleParameters oraParam = new OracleParameters();
            // 更新条件のセット
            oraParam.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParam.Add("business_plan_no", model.Query.BUSINESS_PLAN_NO);
            oraParam.Add("load_lock_date", model.Query.LOCK_DATE);
            oraParam.Add("load_lock_time", model.Query.LOCK_TIME);
            return dao.Execute(sqlCommand.ToString(), oraParam);
        }

        /// <summary>
        /// 事業計画明細情報削除処理
        /// </summary>
        /// <param name="model">L0102Model</param>
        /// <param name="sysdate">システム日付</param>
        /// <returns>削除件数</returns>
        private int DeleteL202(L0102Model model, DateTime? sysdate)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0102_D02");
            OracleParameters oraParam = new OracleParameters();
            // 更新条件のセット
            oraParam.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParam.Add("business_plan_no", model.Query.BUSINESS_PLAN_NO);
            return dao.Execute(sqlCommand.ToString(), oraParam);
        }

        /// <summary>
        /// 事業計画実績明細情報削除処理
        /// </summary>
        /// <param name="model">L0102Model</param>
        /// <param name="sysdate">システム日付</param>
        /// <returns>削除件数</returns>
        private int DeleteL203(L0102Model model, DateTime? sysdate)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0102_D03");
            OracleParameters oraParam = new OracleParameters();
            // 更新条件のセット
            oraParam.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParam.Add("business_plan_no", model.Query.BUSINESS_PLAN_NO);
            return dao.Execute(sqlCommand.ToString(), oraParam);
        }

        /// <summary>
        /// 事業計画発注実績情報削除処理
        /// </summary>
        /// <param name="model">L0102Model</param>
        /// <param name="sysdate">システム日付</param>
        /// <returns>削除件数</returns>
        private int DeleteL204(L0102Model model, DateTime? sysdate)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0102_D04");
            OracleParameters oraParam = new OracleParameters();
            // 更新条件のセット
            oraParam.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParam.Add("business_plan_no", model.Query.BUSINESS_PLAN_NO);
            return dao.Execute(sqlCommand.ToString(), oraParam);
        }

        /// <summary>
        /// 事業計画検収実績情報削除処理
        /// </summary>
        /// <param name="model">L0102Model</param>
        /// <param name="sysdate">システム日付</param>
        /// <returns>削除件数</returns>
        private int DeleteL207(L0102Model model, DateTime? sysdate)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0102_D05");
            OracleParameters oraParam = new OracleParameters();
            // 更新条件のセット
            oraParam.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParam.Add("business_plan_no", model.Query.BUSINESS_PLAN_NO);
            return dao.Execute(sqlCommand.ToString(), oraParam);
        }

        #endregion

        #region 事業計画月別金額を取得

        /// <summary>
        /// 事業計画月別金額を取得
        /// </summary>
        /// <param name="model"></param>
        public void SelectMonthlyAmountList(L0102Model model)
        {
            StringBuilder sql = this.ReadSqlFile("SQL_L0102_S03");
            var parameters = new OracleParameters();
            parameters.Add("ccn", SystemConst.CCN_DEFAULT);
            parameters.Add("business_plan_no", model.Query.BUSINESS_PLAN_NO);
            parameters.Add("plan_ym", model.Query.COMPARE_PLAN_YM);
            string roll_first = "0";
            string roll_compare = "0";
            if (model.Query.ARRANGE_FLAG)
            {
                int curYear = Convert.ToInt32(model.Query.CurrentYear);
                int firstYear = Convert.ToInt32(model.Query.FIRST_PLAN_YM.Substring(0, 4));
                int comYear = 0;
                string comMonth = "";
                if (model.Query.COMPARE_PLAN_YM != null && model.Query.COMPARE_PLAN_YM.Length >= 6)
                {
                    comYear = Convert.ToInt32(model.Query.COMPARE_PLAN_YM.Substring(0, 4));
                    comMonth = model.Query.COMPARE_PLAN_YM.Substring(4, 2);
                }
                else
                {
                    comYear = curYear;
                    comMonth = model.Query.CurrentYearMonth.Substring(4, 2);
                }
                string firstMonth = model.Query.FIRST_PLAN_YM.Substring(4, 2);
                if (firstMonth.Equals("01") || firstMonth.Equals("02") || firstMonth.Equals("03"))
                    firstYear -= 1;
                if (comMonth.Equals("01") || comMonth.Equals("02") || comMonth.Equals("03"))
                    comYear -= 1;
                roll_first = (curYear - firstYear).ToString();
                roll_compare = (curYear - comYear).ToString();
            }
            parameters.Add("roll_first", roll_first);
            parameters.Add("roll_compare", roll_compare);
            DataTable dt = dao.Select(sql.ToString(), parameters);
            L0102Transaction.ConvertValueForView(model);
            L0102Transaction.EditTotalAmountInfo(dt);
            model.Query.MONTHLY_AMOUNT_DATATABLE = dt;
        }

        /// <summary>
        /// 稟議決裁件数取得
        /// </summary>
        /// <param name="businessPlanNo">事業計画番号</param>
        /// <returns>稟議決裁件数</returns>
        public int GetApprovalCount(string businessPlanNo)
        {
            // SQLファイルを読み込む。
            StringBuilder sql = ReadSqlFile("SQL_L0102_S05");
            var parameters = new OracleParameters();
            parameters.Add("ccn", SystemConst.CCN_DEFAULT);
            parameters.Add("business_plan_no", businessPlanNo);
            OracleDataReader reader = null;
            int ret = 0;
            try
            {
                reader = this.dao.ExecuteReader(sql.ToString(), parameters.ToArray());
                if (reader.Read())
                    ret = reader.GetOracleDecimal(0).ToInt32();
            }
            catch (Exception)
            {
                throw;
            }
            finally
            {
                reader.Close();
            }
            return ret;
        }

        #endregion

        #region 事業計画番号を採番

        /// <summary>
        /// 事業計画番号を採番
        /// </summary>
        /// <param name="model"></param>
        public string CreateBusinessPlanNo(L0102Model model)
        {
            if (string.IsNullOrWhiteSpace(model.Query.FREE_PART))
                model.Query.FREE_PART = "000";
            string currentYear2String = model.Query.CurrentYear.Substring(2, 2);
            string prefix = string.Concat(model.Query.PLAN_KB, model.Query.INVEST_KB, model.Query.DEPARTMENT, model.Query.FREE_PART, currentYear2String);
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0102_S06");
            var parameters = new OracleParameters();
            parameters.Add(new OracleParameter("p_ccn", SystemConst.CCN_DEFAULT));
            parameters.Add(new OracleParameter("p_prefix", prefix));
            parameters.Add(new OracleParameter("p_user_id", model.Query.UPDATE_ID));
            parameters.Add(new OracleParameter("p_program_id", model.ScreenId));
            parameters.Add(new OracleParameter
            {
                ParameterName = "p_bsns_plan_no",
                Direction = ParameterDirection.Output,
                Size = 20
            });
            int ret = dao.Execute(sqlCommand.ToString(), parameters.ToArray());
            return parameters[4].Value.ToString();
        }

        #endregion

        #region プロジェクト名称を取得

        /// <summary>
        /// プロジェクト名称を取得する。
        /// </summary>
        /// <returns></returns>
        public new CodeMasterModel GetProjectName()
        {
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("SELECT C_X107D.CHARACTERS_SHORT1 AS VALUE ");
            sb.AppendLine(" ,C_X107D.CHARACTERS_LONG1 AS NAME ");
            sb.AppendLine(" FROM C_X107D ");
            sb.AppendLine(" WHERE C_X107D.CCN = :ccn ");
            sb.AppendLine("   AND C_X107D.MAS_LOC = 'ALL' ");
            sb.AppendLine("   AND C_X107D.CODE_KEY1 = 'PEVE_PROJECT' ");
            sb.AppendLine(" ORDER BY C_X107D.CODE_KEY2 ");
            var parameters = new OracleParameters();
            parameters.Add("ccn", SystemConst.CCN_DEFAULT);
            var table = dao.Select(sb.ToString(), parameters);
            var model = new CodeMasterModel(table);
            model.KeyName = SystemConst.DIV_NO.PROJECT_CODE;
            return model;
        }

        #endregion

        #endregion

    }
}