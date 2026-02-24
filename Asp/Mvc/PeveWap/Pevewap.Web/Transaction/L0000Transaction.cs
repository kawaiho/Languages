using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using System.Data;
using System.Linq;
using System.Text;

namespace Pevewap.Web.Transaction
{
    /// <summary>
    /// ログイン画面トランザクション
    /// </summary>
    public class L0000Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0000Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// ユーザ情報を取得
        /// </summary>
        /// <param name="userId">ユーザID</param>
        /// <param name="depCode">部署コード</param>
        /// <returns></returns>
        public UserModel GetUserInfo(string userId, string depCode)
        {
            LogUtil.MethodStart();
            try
            {
                var sb = this.ReadSqlFile("SQL_L0000_S01");
                // パラメータ設定
                var parameters = new OracleParameters();
                parameters.Add("user_id", userId);
                parameters.Add("dep_code", depCode);
                var table = this.dao.Select(sb.ToString(), parameters.ToArray());
                UserModel user = new UserModel();
                if (table.Rows.OfType<DataRow>().Any())
                {
                    var row = table.Rows.OfType<DataRow>().First();
                    user.UserUid = row["MBR_UID"].ToString();
                    user.UserCode = row["MBR_CODE"].ToString();
                    user.UserName = row["MBR_NAME"].ToString();
                    user.OrganizationUid = row["DEP_UID"].ToString();
                    user.OrganizationCode = row["DEP_CODE"].ToString();
                    user.OrganizationName = row["DEP_NAME"].ToString();
                    user.PostUid = StringUtil.ToStr(row["POST_UID"].ToString());
                    user.PostCode = StringUtil.ToStr(row["POST_CODE"].ToString());
                    user.PostName = StringUtil.ToStr(row["POST_NAME"].ToString());
                    user.AuthFlag = SystemConst.AUTH_FLAG.ON.Equals(StringUtil.ToStr(row["AUTH_FLAG"]));
                }
                return user;
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 参照（更新）予算単位の取得
        /// </summary>
        /// <param name="depCode">部署コード</param>
        /// <param name="userId">ユーザID</param>
        /// <param name="currentYear">当年度</param>
        /// <param name="updateFlag">更新フラグ</param>
        /// <returns></returns>
        public string[] GetBudget(string depCode, string userId, string currentYear, string updateFlag = null)
        {
            LogUtil.MethodStart();
            try
            {
                var sb = this.ReadSqlFile("SQL_L0000_S02");
                var sqlText = sb.ToString();
                sqlText = sqlText.Replace("#BUDGET_LIST#", GetTopAllBudget(depCode, userId, currentYear, true, updateFlag));
                var table = this.dao.Select(sqlText);
                string[] budget = null;
                if (table != null && table.Rows.Count > 0)
                {
                    budget = new string[table.Rows.Count];
                    for (int idxRow = 0; idxRow < table.Rows.Count; idxRow++)
                        budget[idxRow] = table.Rows[idxRow]["DEP_CODE"].ToString();
                }
                else
                    budget = new string[0];
                return budget;
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 参照（更新）発注予算単位の取得
        /// </summary>
        /// <param name="depCode">部署コード</param>
        /// <param name="userId">ユーザID</param>
        /// <param name="currentYear">当年度</param>
        /// <param name="updateFlag">更新フラグ</param>
        /// <returns></returns>
        public string[] GetIssueBudget(string depCode, string userId, string currentYear, string updateFlag = null)
        {
            LogUtil.MethodStart();
            try
            {
                var sb = this.ReadSqlFile("SQL_L0000_S03");
                // パラメータ設定
                var sqlText = sb.ToString();
                sqlText = sqlText.Replace("#BUDGET_LIST#", GetTopAllBudget(depCode, userId, currentYear, true, updateFlag));
                var table = this.dao.Select(sqlText);
                string[] issueBudget = null;
                if (table != null && table.Rows.Count > 0)
                {
                    issueBudget = new string[table.Rows.Count];
                    for (int idxRow = 0; idxRow < table.Rows.Count; idxRow++)
                        issueBudget[idxRow] = table.Rows[idxRow]["DEP_CODE"].ToString();
                }
                else
                    issueBudget = new string[0];
                return issueBudget;
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// ログインユーザの集約予算単位＋処理可能予算単位の取得
        /// </summary>
        /// <param name="depCode">部署コード</param>
        /// <param name="userId">ユーザID</param>
        /// <param name="currentYear">当年度</param>
        /// <param name="updateFlag">更新フラグ</param>
        /// <returns></returns>
        private string GetTopAllBudget(string depCode, string userId, string currentYear, bool containsPlus = true, string updateFlag = null)
        {
            LogUtil.MethodStart();
            try
            {
                StringBuilder sb = null;
                string[] budget = null;
                StringBuilder allBudget = new StringBuilder();
                // パラメータ設定
                var parameters = new OracleParameters();
                if (containsPlus)
                {
                    sb = this.ReadSqlFile("SQL_L0000_S09");
                    parameters.Add("ccn", SystemConst.CCN_DEFAULT);
                }
                else
                    sb = this.ReadSqlFile("SQL_L0000_S08");
                string sqlText = sb.ToString();
                parameters.Add("dep_code", depCode);
                parameters.Add("current_year", currentYear);
                if (containsPlus)
                    parameters.Add("user_id", userId);
                if (string.IsNullOrEmpty(updateFlag))
                    // 更新フラグ指定なし
                    sqlText = sqlText.Replace("#WHERE#", "");
                else
                {
                    // 更新フラグ指定あり
                    sqlText = sqlText.Replace("#WHERE#", " AND C_L102D.UPDATE_FLAG = :update_flag ");
                    parameters.Add("update_flag", updateFlag);
                }
                var table = this.dao.Select(sqlText, parameters.ToArray());
                if (table != null && table.Rows.Count > 0)
                {
                    budget = new string[table.Rows.Count];
                    for (int idxRow = 0; idxRow < table.Rows.Count; idxRow++)
                        budget[idxRow] = table.Rows[idxRow]["S_DEP_CODE"].ToString();
                }
                else
                    budget = new string[0];
                if (budget.Length > 0)
                    for (int i = 0; i < budget.Length; i++)
                    {
                        if (i > 0) allBudget.Append(",");
                        allBudget.Append("'").Append(budget[i]).Append("'");
                    }
                else
                    allBudget.Append("''");
                return allBudget.ToString();
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// バッチ情報を取得
        /// </summary>
        /// <returns></returns>
        public BatchModel GetBatchInfo()
        {
            LogUtil.MethodStart();
            try
            {
                var sb = this.ReadSqlFile("SQL_L0000_S04");
                var parameters = new OracleParameters();
                parameters.Add("ccn", SystemConst.CCN_DEFAULT);
                var table = this.dao.Select(sb.ToString(), parameters);
                BatchModel batch = new BatchModel();
                foreach (DataRow row in table.Rows)
                {
                    string batchType = row["BAT_TYPE"].ToString();
                    switch (batchType)
                    {
                        case SystemConst.BAT_TYPE.J:
                            batch.ReportingResultDate = row["CURRENT_VALUE"].ToString();
                            break;
                        case SystemConst.BAT_TYPE.N:
                            batch.CurrentYearMonth = row["CURRENT_VALUE"].ToString();
                            if (batch.CurrentYearMonth.Length >= 6)
                            {
                                int year = System.Convert.ToInt32(batch.CurrentYearMonth.Substring(0, 4));
                                int month = System.Convert.ToInt32(batch.CurrentYearMonth.Substring(4));
                                if (month < 4) year--;
                                batch.CurrentYear = year.ToString();
                            }
                            break;
                    }
                }
                return batch;
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 参照権限保有役職コードを取得
        /// </summary>
        /// <returns></returns>
        public DataTable GetRefPost()
        {
            LogUtil.MethodStart();
            try
            {
                var sb = this.ReadSqlFile("SQL_L0000_S05");
                var parameters = new OracleParameters();
                parameters.Add("ccn", SystemConst.CCN_DEFAULT);
                var table = this.dao.Select(sb.ToString(), parameters);
                return table;
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 現在周期の取得
        /// </summary>
        /// <returns></returns>
        public DataTable GetCurrentCycle()
        {
            LogUtil.MethodStart();
            try
            {
                var sb = this.ReadSqlFile("SQL_L0000_S06");
                var parameters = new OracleParameters();
                parameters.Add("ccn", SystemConst.CCN_DEFAULT);
                var table = this.dao.Select(sb.ToString(), parameters);
                return table;
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 管理者権限部署の取得
        /// </summary>
        /// <returns></returns>
        public DataTable GetAdminDepCode()
        {
            LogUtil.MethodStart();
            try
            {
                var sb = this.ReadSqlFile("SQL_L0000_S07");
                var parameters = new OracleParameters();
                parameters.Add("ccn", SystemConst.CCN_DEFAULT);
                var table = this.dao.Select(sb.ToString(), parameters);
                return table;
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 承認予算単位を取得
        /// </summary>
        /// <returns></returns>
        public string[] GetAuthBudget(string depCode, string userId, string currentYear)
        {
            LogUtil.MethodStart();
            try
            {
                var sb = this.ReadSqlFile("SQL_L0000_S02");
                var sqlText = sb.ToString();
                sqlText = sqlText.Replace("#BUDGET_LIST#", GetTopAllBudget(depCode, userId, currentYear, false));
                var table = this.dao.Select(sqlText);
                string[] budget = null;
                if (table != null && table.Rows.Count > 0)
                {
                    budget = new string[table.Rows.Count];
                    for (int idxRow = 0; idxRow < table.Rows.Count; idxRow++)
                        budget[idxRow] = table.Rows[idxRow]["DEP_CODE"].ToString();
                }
                else
                    budget = new string[0];
                return budget;
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 見積添付ファイルの格納フォルダを取得
        /// </summary>
        /// <returns></returns>
        public string GetAttachedFileRootPath()
        {
            LogUtil.MethodStart();
            // SQL作成
            StringBuilder sb = ReadSqlFile("SQL_L0000_S10");
            // パラメータ設定
            var parameters = new OracleParameters();
            parameters.Add("ccn", SystemConst.CCN_DEFAULT);
            DataTable table = dao.Select(sb.ToString(), parameters);
            LogUtil.MethodExit();
            if (table != null && 0 < table.Rows.Count)
                return StringUtil.ToFormVal(table.Rows[0]["CHARACTERS_LONG1"]);
            else
                return string.Empty;
        }

        #endregion

    }
}