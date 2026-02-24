using Oracle.DataAccess.Client;
using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Util;
using System;
using System.Collections;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Diagnostics;
using System.Text;
using System.Web;
using System.Web.Script.Serialization;

namespace Pevewap.Core.Transaction
{
    /// <summary>
    /// 汎用トランザクション
    /// </summary>
    public class BaseTransaction
    {

        #region フィールド

        /// <summary>
        /// データアクセスオブジェクト
        /// </summary>
        protected DataAccesObject dao;

        #endregion

        #region コンストラクタ
 
        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public BaseTransaction(DataAccesObject dao) : base() 
        {
            this.dao = dao;
        }

        #endregion

        #region メソッド

        /// <summary>
        /// DB取得値をView表示形式に変換
        /// </summary>
        /// <param name="model"></param>
        public void ConvertValueForView(GridModel model)
        {
            if(model.Table != null)
                foreach (DataRow row in model.Table.Rows)
                    foreach (var clm in model.GetColumnList())
                    {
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

        /// <summary>
        /// データベースの接続先から背景色を判別し取得する
        /// </summary>
        /// <returns></returns>
        public string GetDbColorName()
        {
            var dbName = dao.Conncetion.DataSource;
            var key = string.Format(SystemConst.WEBCONFIG_KEY.HEADER_COLOR_PREFIX, dbName);
            return ConfigurationManager.AppSettings[key];
        }

        /// <summary>
        /// 指定の組織・権限に対する　メニュー情報を取得する
        /// </summary>
        /// <param name="postCode">役職コード</param>
        /// <param name="isAdmin">管理者権限</param>
        /// <returns></returns>
        public ScreenMenuModel GetMenuModel(string postCode, bool isAdmin)
        {
            LogUtil.MethodStart();
            // SQL作成
            StringBuilder sb = new StringBuilder();
            sb.Append(" SELECT MENU_ID, TITLE FROM C_L103D");
            // パラメータ設定
            var parameters = new OracleParameter[0];
            var table = dao.Select(sb.ToString(), parameters);
            ScreenMenuModel menu = new ScreenMenuModel();
            foreach (DataRow row in table.Rows)
            {
                bool permission = true;
                string menuId = row["MENU_ID"].ToString();
                switch (menuId)
                {
                    case SystemConst.SCREEN_ID.L0501:
                        string roleInitial = string.Empty;
                        // 役割
                        if (postCode.Length > 0) roleInitial = postCode.Substring(0, 1);
                        if (roleInitial != "A" && roleInitial != "B" && roleInitial != "C") permission = false;
                        break;
                    case SystemConst.SCREEN_ID.L0502:
                    case SystemConst.SCREEN_ID.L0503:
                    case SystemConst.SCREEN_ID.L0601:
                        if (!isAdmin) permission = false;
                        break;
                }
                menu.AddItem(menuId, row["TITLE"].ToString(), permission);
            }
            LogUtil.MethodExit();
            return menu;
        }

        /// <summary>
        /// 検索部　項目の　表示／非表示設定をロードする
        /// </summary>
        /// <param name="columns"></param>
        /// <param name="userId"></param>
        /// <param name="menuId"></param>
        public void LoadColumnVisible(GridModel columns, string userId , string menuId)
        {
            // SQL作成
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine("SELECT");
            sb.AppendLine("  L101.ITEMVALUE ");
            sb.AppendLine("FROM");
            sb.AppendLine("  C_L101D L101");
            sb.AppendLine("WHERE");
            sb.AppendLine("  L101.CCN = :CCN ");
            sb.AppendLine("  AND L101.USER_ID = :USER_ID ");
            sb.AppendLine("  AND L101.MENU_ID = :MENU_ID ");
            // パラメータ設定
            var parameters = new OracleParameters();
            parameters.Add("CCN", SystemConst.CCN_DEFAULT);
            parameters.Add("USER_ID", userId);
            parameters.Add("MENU_ID", menuId);
            var table = dao.Select(sb.ToString(), parameters.ToArray() );
            foreach (DataRow row in table.Rows)
            {
                string json = row[0].ToString();
                JavaScriptSerializer jss = new JavaScriptSerializer();
                var items = jss.Deserialize<Dictionary<string, bool>>(json);
                foreach (var column in columns.GetColumnList())
                {
                    column.VisibleForSetUp = column.Visible;
                    if (column.Visible)
                    {
                        if (items.ContainsKey(column.Name))
                            column.Visible = items[column.Name];
                        else
                            //初期値は表示
                            column.Visible = true;
                    }
                }
                break;
            }
        }

        /// <summary>
        /// 検索部　項目の　表示／非表示設定をセーブする
        /// </summary>
        /// <param name="columns"></param>
        /// <param name="userId"></param>
        /// <param name="menuId"></param>
        /// <returns></returns>
        public bool SaveColumnVisible(GridModel columns, string userId, string menuId)
        {
            var data = new Dictionary<string, bool>();
            foreach (var column in columns.GetColumnList())
                if (!column.Visible)
                    data.Add(column.Name, false);
 
            {
                StringBuilder sb = new StringBuilder();
                sb.AppendLine("  ");
                sb.AppendLine("DELETE ");
                sb.AppendLine("FROM");
                sb.AppendLine("  C_L101D ");
                sb.AppendLine("WHERE");
                sb.AppendLine("  CCN = :CCN ");
                sb.AppendLine("  AND USER_ID = :USER_ID ");
                sb.AppendLine("  AND MENU_ID = :MENU_ID");
                var parameters = new OracleParameters();
                parameters.Add("CCN", SystemConst.CCN_DEFAULT);
                parameters.Add("USER_ID", userId );
                parameters.Add("MENU_ID", menuId);
                dao.Execute(sb.ToString(), parameters);
            }

            {
                JavaScriptSerializer jss = new JavaScriptSerializer();
                var sb = new StringBuilder();
                sb.AppendLine("  ");
                sb.AppendLine("INSERT ");
                sb.AppendLine("INTO C_L101D(CCN, USER_ID, MENU_ID, ITEMVALUE) ");
                sb.AppendLine("VALUES (:CCN, :USER_ID, :MENU_ID, :ITEMVALUE)");
                var parameters = new OracleParameters();
                parameters.Add("CCN", SystemConst.CCN_DEFAULT);
                parameters.Add("USER_ID", userId);
                parameters.Add("MENU_ID", menuId);
                parameters.Add("ITEMVALUE", jss.Serialize(data) );
                dao.Execute(sb.ToString(), parameters);
            }

            return true;
        }

        /// <summary>
        /// 指定のキーのコードマスタ（リスト）を取得する
        /// </summary>
        /// <param name="codeKey1"></param>
        /// <returns></returns>
        public CodeMasterModel GetCodeMaster(string codeKey1)
        {
            // SQL作成
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine("SELECT");
            sb.AppendLine("  A120D.DIV_DTL_NO AS VALUE ");
            sb.AppendLine(" ,A120D.DIV_DTL_NO_NAME AS NAME ");
            sb.AppendLine("FROM");
            sb.AppendLine("  C_A120D A120D");
            sb.AppendLine("WHERE");
            sb.AppendLine("  A120D.CCN = :CCN ");
            sb.AppendLine("  AND A120D.DIV_NO = :DIV_NO ");
            sb.AppendLine("ORDER BY ");
            sb.AppendLine("  A120D.FREE_NUM1, A120D.DIV_DTL_NO");
             // パラメータ設定
            var parameters = new OracleParameters();
            //会社コード："PEVE"固定
            parameters.Add("CCN", SystemConst.CCN_DEFAULT);
            parameters.Add("DIV_NO", codeKey1);
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            var model = new CodeMasterModel(table) { KeyName = codeKey1 };
            return model;
        }

        /// <summary>
        /// 汎用マスタのコードキー２（リスト）を取得する。
        /// </summary>
        /// <param name="codeKey1"></param>
        /// <returns></returns>
        public DataTable GetCodeKey2(string codeKey1)
        {
            // SQL作成
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine("SELECT");
            sb.AppendLine("  X107D.CODE_KEY2 ");
            sb.AppendLine("FROM");
            sb.AppendLine("  C_X107D X107D");
            sb.AppendLine("WHERE");
            sb.AppendLine("  X107D.CCN = :CCN ");
            sb.AppendLine("  AND X107D.MAS_LOC = :MAS_LOC ");
            sb.AppendLine("  AND X107D.CODE_KEY1 = :CODE_KEY1 ");
            sb.AppendLine("ORDER BY ");
            sb.AppendLine("  X107D.CODE_KEY2");
            // パラメータ設定
            var parameters = new OracleParameters();
            //会社コード："PEVE"固定
            parameters.Add("CCN", SystemConst.CCN_DEFAULT);
            parameters.Add("MAS_LOC", SystemConst.MAS_LOC_ALL);
            parameters.Add("CODE_KEY1", codeKey1);
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            return table;
        }

        /// <summary>
        /// 汎用マスタの文字１（リスト）を取得する。
        /// </summary>
        /// <param name="codeKey1"></param>
        /// <returns></returns>
        public DataTable GetCharactersShort1(string codeKey1)
        {
            // SQL作成
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine("SELECT");
            sb.AppendLine("  X107D.CHARACTERS_SHORT1 ");
            sb.AppendLine("FROM");
            sb.AppendLine("  C_X107D X107D");
            sb.AppendLine("WHERE");
            sb.AppendLine("  X107D.CCN = :CCN ");
            sb.AppendLine("  AND X107D.MAS_LOC = :MAS_LOC ");
            sb.AppendLine("  AND X107D.CODE_KEY1 = :CODE_KEY1 ");
            sb.AppendLine("ORDER BY ");
            sb.AppendLine("  X107D.CHARACTERS_SHORT1");
            // パラメータ設定
            var parameters = new OracleParameters();
            //会社コード："PEVE"固定
            parameters.Add("CCN", SystemConst.CCN_DEFAULT);
            parameters.Add("MAS_LOC", SystemConst.MAS_LOC_ALL);
            parameters.Add("CODE_KEY1", codeKey1);
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            return table;
        }

        /// <summary>
        /// 汎用マスタの長文字１（リスト）を取得する。
        /// </summary>
        /// <param name="codeKey1"></param>
        /// <returns></returns>
        public DataTable GetCharactersLong1(string codeKey1)
        {
            // SQL作成
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine("SELECT");
            sb.AppendLine("  X107D.CHARACTERS_LONG1 ");
            sb.AppendLine("FROM");
            sb.AppendLine("  C_X107D X107D");
            sb.AppendLine("WHERE");
            sb.AppendLine("  X107D.CCN = :CCN ");
            sb.AppendLine("  AND X107D.MAS_LOC = :MAS_LOC ");
            sb.AppendLine("  AND X107D.CODE_KEY1 = :CODE_KEY1 ");
            // パラメータ設定
            var parameters = new OracleParameters();
            //会社コード："PEVE"固定
            parameters.Add("CCN", SystemConst.CCN_DEFAULT);
            parameters.Add("MAS_LOC", SystemConst.MAS_LOC_ALL);
            parameters.Add("CODE_KEY1", codeKey1);
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            return table;
        }

        /// <summary>
        /// 汎用マスタの長文字１～５を結合した文字列を取得する。
        /// </summary>
        /// <param name="codeKey1"></param>
        /// <returns></returns>
        public string GetCharactersLong1To5(string codeKey1)
        {
            // SQL作成
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine("SELECT");
            sb.AppendLine("  TRIM(X107D.CHARACTERS_LONG1) || ");
            sb.AppendLine("  TRIM(X107D.CHARACTERS_LONG2) || ");
            sb.AppendLine("  TRIM(X107D.CHARACTERS_LONG3) || ");
            sb.AppendLine("  TRIM(X107D.CHARACTERS_LONG4) || ");
            sb.AppendLine("  TRIM(X107D.CHARACTERS_LONG5) AS CHARACTERS_LONG ");
            sb.AppendLine("FROM");
            sb.AppendLine("  C_X107D X107D");
            sb.AppendLine("WHERE");
            sb.AppendLine("  X107D.CCN = :CCN ");
            sb.AppendLine("  AND X107D.MAS_LOC = :MAS_LOC ");
            sb.AppendLine("  AND X107D.CODE_KEY1 = :CODE_KEY1 ");
            // パラメータ設定
            var parameters = new OracleParameters();
            //会社コード："PEVE"固定
            parameters.Add("CCN", SystemConst.CCN_DEFAULT);
            parameters.Add("MAS_LOC", SystemConst.MAS_LOC_ALL);
            parameters.Add("CODE_KEY1", codeKey1);
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            if (table != null && 0 < table.Rows.Count)
                return StringUtil.ToStr(table.Rows[0]["CHARACTERS_LONG"]);
            else
                return string.Empty;
        }

        /// <summary>
        /// 予算単位名取得
        /// </summary>
        /// <param name="nendo">年度</param>
        /// <param name="budget">予算単位</param>
        /// <returns></returns>
        public string GetBudgetName(string nendo, string budget)
        {
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine(" SELECT ");
            sb.AppendLine("  DEP_NAME AS BUDGET_NAME ");
            sb.AppendLine(" FROM ");
            sb.AppendLine("  USE_MST_ACC_DEP UMAD ");
            sb.AppendLine(" WHERE UMAD.YEAR = :NENDO ");
            sb.AppendLine(" AND UMAD.DEP_CODE = :BUDGET ");
            // パラメータ設定
            var parameters = new OracleParameters();
            parameters.Add("NENDO", nendo);
            parameters.Add("BUDGET", budget);
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            string budgetName = null;
            if (table != null && table.Rows.Count > 0) budgetName = table.Rows[0]["BUDGET_NAME"].ToString();
            return budgetName;
        }

        /// <summary>
        /// 予算単位に一致する事業計画番号を取得する。
        /// </summary>
        /// <param name="budget">予算単位</param>
        /// <param name="refBudgetList">参照可能予算単位のリスト</param>
        /// <returns>汎用コードマスタのModel</returns>
        public CodeMasterModel GetBusinessPlanNo(string budget, string[] refBudgetList = null)
        {
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine("SELECT");
            sb.AppendLine("  BUSINESS_PLAN_NO AS VALUE");
            sb.AppendLine(" ,PLAN_NAME AS NAME");
            sb.AppendLine("FROM");
            sb.AppendLine("  C_L201D L201");
            sb.AppendLine("WHERE");
            sb.AppendLine("  L201.CCN = :CCN ");
            if (!string.IsNullOrWhiteSpace(budget))
                sb.AppendLine("  AND L201.BUDGET = :BUDGET ");
            if (refBudgetList != null && refBudgetList.Length > 0)
            {
                bool isFirst = true;
                sb.Append("  AND L201.BUDGET IN ( ");
                foreach (string refBudget in refBudgetList)
                {
                    if (isFirst)
                    {
                        sb.AppendFormat("'{0}'", refBudget);
                        isFirst = false;
                    }
                    else
                        sb.AppendFormat(",'{0}'", refBudget);
                }
                sb.AppendLine(" ) ");
            }
            sb.AppendLine("ORDER BY ");
            sb.AppendLine("  L201.BUSINESS_PLAN_NO");
            // パラメータ設定
            var parameters = new OracleParameters();
            //会社コード："PEVE"固定
            parameters.Add("CCN", SystemConst.CCN_DEFAULT);
            if (!string.IsNullOrWhiteSpace(budget))
                parameters.Add("BUDGET", budget);
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            var model = new CodeMasterModel(table);
            model.KeyName = SystemConst.DIV_NO.BUSINESS_PLAN_NO;
            return model;
        }

        /// <summary>
        /// 事業計画番号に一致する計画名称を取得する。
        /// </summary>
        /// <param name="businessPlanNo">事業計画番号</param>
        /// <returns></returns>
        public CodeMasterModel GetPlanName(string businessPlanNo)
        {
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine("SELECT");
            sb.AppendLine("  BUSINESS_PLAN_NO AS VALUE");
            sb.AppendLine(" ,PLAN_NAME AS NAME");
            sb.AppendLine("FROM");
            sb.AppendLine("  C_L201D L201");
            sb.AppendLine("WHERE");
            sb.AppendLine("  L201.CCN = :CCN ");
            sb.AppendLine("  AND L201.BUSINESS_PLAN_NO = :BUSINESS_PLAN_NO ");
            // パラメータ設定
            var parameters = new OracleParameters();
            //会社コード："PEVE"固定
            parameters.Add("CCN", SystemConst.CCN_DEFAULT);
            parameters.Add("BUSINESS_PLAN_NO", (string.IsNullOrEmpty(businessPlanNo) ? " " : businessPlanNo));
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            var model = new CodeMasterModel(table) { KeyName = SystemConst.DIV_NO.BUSINESS_PLAN_NO };
            return model;
        }

        /// <summary>
        /// プロジェクト名称を取得する。
        /// </summary>
        /// <returns></returns>
        public CodeMasterModel GetProjectName()
        {
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine("SELECT C_X107D.CHARACTERS_SHORT1 AS VALUE ");
            sb.AppendLine("      ,C_X107D.CHARACTERS_LONG1  AS NAME ");
            sb.AppendLine("  FROM C_X107D ");
            sb.AppendLine(" WHERE C_X107D.CCN = :ccn ");
            sb.AppendLine("   AND C_X107D.MAS_LOC = 'ALL' ");
            sb.AppendLine("   AND C_X107D.CODE_KEY1 = 'PEVE_PROJECT' ");
            sb.AppendLine(" ORDER BY C_X107D.CODE_KEY2 ");
            var parameters = new OracleParameters();
            parameters.Add("ccn", SystemConst.CCN_DEFAULT);
            var table = dao.Select(sb.ToString(), parameters);
            var model = new CodeMasterModel(table) { KeyName = SystemConst.DIV_NO.PROJECT_CODE };
            return model;
        }

        /// <summary>
        /// 事業計画作成年月を取得する。
        /// </summary>
        /// <returns></returns>
        public CodeMasterModel GetPlanYM()
        {
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine("SELECT DISTINCT ");
            sb.AppendLine("  L202.PLAN_YM AS VALUE ");
            sb.AppendLine(" ,SUBSTR(L202.PLAN_YM,1,4) || '/' || SUBSTR(L202.PLAN_YM,5,2) AS NAME ");
            sb.AppendLine("  FROM C_L202D L202 ");
            sb.AppendLine(" WHERE L202.CCN = :ccn ");
            sb.AppendLine(" ORDER BY L202.PLAN_YM DESC ");
            var parameters = new OracleParameters();
            parameters.Add("ccn", SystemConst.CCN_DEFAULT);
            var table = dao.Select(sb.ToString(), parameters);
            var model = new CodeMasterModel(table) { KeyName = SystemConst.DIV_NO.BUSINESS_PLAN_YM };
            return model;
        }

        /// <summary>
        /// 稟議決裁番号に一致する稟議決裁名称を取得する。
        /// </summary>
        /// <param name="approvalNo">稟議決裁番号</param>
        /// <returns></returns>
        public CodeMasterModel GetApprovalName(string approvalNo)
        {
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine("SELECT");
            sb.AppendLine("  APPROVAL_NO AS VALUE");
            sb.AppendLine(" ,APPROVAL_NAME AS NAME");
            sb.AppendLine("FROM");
            sb.AppendLine("  C_L205D L205");
            sb.AppendLine("WHERE");
            sb.AppendLine("  L205.CCN = :CCN ");
            sb.AppendLine("  AND L205.APPROVAL_NO = :APPROVAL_NO ");
            // パラメータ設定
            var parameters = new OracleParameters();
            //会社コード："PEVE"固定
            parameters.Add("CCN", SystemConst.CCN_DEFAULT);
            parameters.Add("APPROVAL_NO", (string.IsNullOrEmpty(approvalNo) ? " " : approvalNo));
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            var model = new CodeMasterModel(table) { KeyName = SystemConst.DIV_NO.APPROVAL_NO };
            return model;
        }

        ///<summary>
        ///メッセージリソースを取得
        ///</summary>
        ///<returns></returns>
        public IDictionary<string, MessageModel> GetMessages()
        {
            LogUtil.MethodStart();
            // 変数初期化
            IDictionary<string, MessageModel> ret = new Dictionary<string, MessageModel>();
            // SQL作成
            string sql = "select * from C_X108D";
            // パラメータ設定
            var parameters = new OracleParameter[0];
            // SQL発行
            var table = dao.Select(sql, parameters);
            foreach (DataRow row in table.Rows)
                ret.Add(row["MESSAGE_CD"].ToString(), new MessageModel { CD = row["MESSAGE_CD"].ToString(), LEVEL = row["MESSAGE_LEVEL"].ToString(), TEXT = row["MESSAGE"].ToString() });
            LogUtil.MethodExit();
            return ret;
        }

        /// <summary>
        /// メッセージ取得
        /// </summary>
        /// <param name="messageId">メッセージID</param>
        /// <param name="msgParams">メッセージパラメータ</param>
        /// <returns></returns>
        public MessageModel GetMessage(string messageId, params string[] msgParams)
        {
            MessageModel msgmdl = new MessageModel();
            string sqlText = " SELECT MESSAGE_CD, MESSAGE_LEVEL, MESSAGE FROM C_X108D WHERE MESSAGE_CD = :message_id ";
            // パラメータ設定
            OracleParameters parameters = new OracleParameters();
            //会社コード："PEVE"固定
            parameters.Add("message_id", messageId);
            DataTable result = dao.Select(sqlText, parameters.ToArray());
            if (result.Rows.Count > 0)
            {
                msgmdl.CD = result.Rows[0]["MESSAGE_CD"].ToString();
                msgmdl.LEVEL = result.Rows[0]["MESSAGE_LEVEL"].ToString();
                msgmdl.TEXT = result.Rows[0]["MESSAGE"].ToString();
                if (msgParams != null)
                    msgmdl.TEXT = string.Format(msgmdl.TEXT, msgParams);
            }
            else
            {
                msgmdl.CD = "X999E";
                msgmdl.LEVEL = SystemConst.MESSAGE_LEVEL.ERR;
                msgmdl.TEXT = string.Format("メッセージが見つかりませんでした。[{0}]", messageId);
            }
            return msgmdl;
        }


        /// <summary>
        /// 外部ファイルからSQL文字列を読み込む
        /// </summary>
        /// <param name="fileName"></param>
        /// <returns></returns>
        protected StringBuilder ReadSqlFile(string fileName = null)
        {
            //ディレクトリ名をクラス名から判別
            var folder = this.GetType().Name.Replace("Transaction" , string.Empty);
            //ファイル名をメソッド名から判別
            if (fileName == null)
            {
                StackFrame caller = new StackFrame(1);
                fileName = caller.GetMethod().Name;
            }
            string templatePath = HttpContext.Current.Server.MapPath(string.Format("/App_Data/sql/{0}/{1}.sql", folder, fileName));
            using (var reader = new System.IO.StreamReader(templatePath))
                return new StringBuilder(reader.ReadToEnd());
        }

        /// <summary>
        /// 外部ファイルからSQL文字列を読み込む
        /// </summary>
        /// <param name="fileName"></param>
        /// <returns></returns>
        protected StringBuilder ReadSharedSqlFile(string fileName )
        {
            //ディレクトリ名をShared
            var folder = "Shared";
            //ファイル名をメソッド名から判別
            if (fileName == null)
            {
                StackFrame caller = new StackFrame(1);
                fileName = caller.GetMethod().Name;
            }
            string templatePath = HttpContext.Current.Server.MapPath(string.Format("/App_Data/sql/{0}/{1}.sql", folder, fileName));
            using (var reader = new System.IO.StreamReader(templatePath))
                return new StringBuilder(reader.ReadToEnd());
        }

        /// <summary>
        /// システム日付(SYSDATE)取得
        /// </summary>
        /// <returns></returns>
        public DateTime? GetSysdate()
        {
            DataTable dt = dao.Select("SELECT SYSDATE FROM DUAL");
            return (dt != null && 0 < dt.Rows.Count) ? (DateTime?)dt.Rows[0][0] : null;
        }

        /// <summary>
        /// DataTableをQueryModelのソート条件でソートした結果を返す。
        /// </summary>
        /// <param name="query">QueryModel</param>
        /// <param name="table">DataTable</param>
        /// <returns>ソート後のDataTable</returns>
        protected DataTable Sort(QueryModel query, DataTable table)
        {
            //ソート条件を取得
            string sort = string.Format("{0} {1}", query.SortKey, query.SortType);
            //ソート後のレコードを取得
            DataRow[] sortedRows;
            if (string.IsNullOrWhiteSpace(sort))
                sortedRows = table.Select();
            else
                sortedRows = table.Select(string.Empty, sort);
            //ソート対象のテーブル構成を複製
            DataTable result = table.Clone();
            //ソート後のレコードを結果テーブルに追加
            foreach (DataRow row in sortedRows)
                result.ImportRow(row);
            return result;
        }

        /// <summary>
        /// 現在ページのDataTableを返す。
        /// </summary>
        /// <param name="query">QueryModel</param>
        /// <param name="table">DataTable</param>
        /// <param name="sort">ソートする・しない(デフォルト：する)</param>
        /// <returns>現在ページのレコードのみが格納されたDataTable</returns>
        protected DataTable GetCurrentPage(QueryModel query, DataTable table, bool sort = true)
        {
            DataTable result = table.Clone();
            if (sort) table = Sort(query, table);
            PageCalculator pageCalc = new PageCalculator(query);
            if (0 < query.TotalCount)
                for (int rowIndex = pageCalc.TopRow - 1; rowIndex < pageCalc.BottomRow; rowIndex++)
                    result.ImportRow(table.Rows[rowIndex]);
            return result;
        }

        /// <summary>
        /// プロジェクト名称取得
        /// </summary>
        /// <param name="projectCode">プロジェクトコード</param>
        /// <returns>プロジェクト名称</returns>
        public string GetProjectName(string projectCode)
        {
            string projectName = string.Empty;
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine(" SELECT ");
            sb.AppendLine("     C_X107D.CHARACTERS_LONG1 ");
            sb.AppendLine(" FROM ");
            sb.AppendLine("     C_X107D ");
            sb.AppendLine(" WHERE ");
            sb.AppendLine("     C_X107D.CCN       = :CCN ");
            sb.AppendLine(" AND C_X107D.MAS_LOC   = :MAS_LOC ");
            sb.AppendLine(" AND C_X107D.CODE_KEY1 = :CODE_KEY1 ");
            sb.AppendLine(" AND C_X107D.CODE_KEY2 = :CODE_KEY2 ");
            // パラメータ設定
            var parameters = new OracleParameters();
            parameters.Add("CCN", SystemConst.CCN_DEFAULT);
            parameters.Add("MAS_LOC", SystemConst.MAS_LOC_ALL);
            parameters.Add("CODE_KEY1", SystemConst.CODE_KEY1.PEVE_PROJECT);
            parameters.Add("CODE_KEY2", projectCode);
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            if (table != null && table.Rows.Count > 0)
                projectName = table.Rows[0]["CHARACTERS_LONG1"].ToString();
            return projectName;
        }

        /// <summary>
        /// 稟議決裁案件名称取得
        /// </summary>
        /// <param name="approval_no">稟議決裁番号</param>
        /// <param name="approval_bno">稟議枝番</param>
        /// <returns>稟議決裁案件名称</returns>
        public string GetSubjectName(string approval_no, string approval_bno)
        {
            string subjectName = string.Empty;
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine(" SELECT ");
            sb.AppendLine("     C_L206D.SUBJECT_NAME ");
            sb.AppendLine(" FROM ");
            sb.AppendLine("     C_L206D ");
            sb.AppendLine(" WHERE ");
            sb.AppendLine("     C_L206D.CCN          = :CCN ");
            sb.AppendLine(" AND C_L206D.APPROVAL_NO  = :APPROVAL_NO ");
            sb.AppendLine(" AND C_L206D.APPROVAL_BNO = :APPROVAL_BNO ");
            // パラメータ設定
            var parameters = new OracleParameters();
            parameters.Add("CCN", SystemConst.CCN_DEFAULT);
            parameters.Add("APPROVAL_NO", approval_no);
            parameters.Add("APPROVAL_BNO", approval_bno);
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            if (table != null && table.Rows.Count > 0)
                subjectName = table.Rows[0]["SUBJECT_NAME"].ToString();
            return subjectName;
        }

        /// <summary>
        /// 発注予算単位名称取得
        /// </summary>
        /// <param name="code">発注予算単位</param>
        /// <returns>発注予算単位名称</returns>
        public string GetContractBudgetName(string code)
        {
            string contractBudgetName = string.Empty;
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine(" SELECT ");
            sb.AppendLine("     NAME ");
            sb.AppendLine(" FROM ");
            sb.AppendLine("     USE_MST_CHARGE_01_A ");
            sb.AppendLine(" WHERE ");
            sb.AppendLine("     CODE = :CODE ");
            // パラメータ設定
            var parameters = new OracleParameters();
            parameters.Add("CODE", code);
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            if (table != null && table.Rows.Count > 0)
                contractBudgetName = table.Rows[0]["NAME"].ToString();
            return contractBudgetName;
        }
        
        /// <summary>
        /// ユーザ名称取得
        /// 返却する値：Item1 = ユーザID、Item2 = ユーザ名
        /// </summary>
        /// <param name="mbrCode">ユーザコード</param>
        /// <returns>Item1 = ユーザID、Item2 = ユーザ名</returns>
        public Tuple<string, string> GetUserName(string mbrCode)
        {
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine(" SELECT ");
            sb.AppendLine("      V_US_MEMBER_M_A.MBR_UID ");
            sb.AppendLine("     ,V_US_MEMBER_M_A.MBR_NAME ");
            sb.AppendLine(" FROM ");
            sb.AppendLine("     V_US_MEMBER_M_A ");
            sb.AppendLine(" WHERE ");
            sb.AppendLine("     V_US_MEMBER_M_A.MBR_CODE = :MBR_CODE ");
            // パラメータ設定
            var parameters = new OracleParameters();
            parameters.Add("MBR_CODE", mbrCode);
            string userId = string.Empty;
            string userName = string.Empty;
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            if (table != null && table.Rows.Count > 0)
            {
                userId = table.Rows[0]["MBR_UID"].ToString();
                userName = table.Rows[0]["MBR_NAME"].ToString();
            }
            return new Tuple<string,string>(userId, userName);
        }
        
        /// <summary>
        /// 部門名称取得
        /// </summary>
        /// <param name="depCode">部門コード</param>
        /// <returns>部門名称</returns>
        public string GetDepName(string depCode)
        {
           string depName = string.Empty;
           StringBuilder sb = new StringBuilder();
           sb.AppendLine("  ");
           sb.AppendLine(" SELECT ");
           sb.AppendLine("     V_US_DEPARTMENT_M_A.DEP_NAME ");
           sb.AppendLine(" FROM ");
           sb.AppendLine("     V_US_DEPARTMENT_M_A ");
           sb.AppendLine(" WHERE ");
           sb.AppendLine("     V_US_DEPARTMENT_M_A.DEP_CODE = :DEP_CODE ");
            // パラメータ設定
            var parameters = new OracleParameters();
            parameters.Add("DEP_CODE", depCode);
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            if (table != null && table.Rows.Count > 0)
                depName = table.Rows[0]["DEP_NAME"].ToString();
            return depName;
        }

        /// <summary>
        /// 区分明細マスタの区分明細名を取得する
        /// </summary>
        /// <param name="divNo"></param>
        /// <param name="divDtlNo"></param>
        /// <returns></returns>
        public string GetDivDtlNoName(string divNo, string divDtlNo)
        {
            // SQL作成
            string name = string.Empty;
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine("SELECT");
            sb.AppendLine("  A120D.DIV_DTL_NO_NAME ");
            sb.AppendLine("FROM");
            sb.AppendLine("  C_A120D A120D");
            sb.AppendLine("WHERE");
            sb.AppendLine("      A120D.CCN = :CCN ");
            sb.AppendLine("  AND A120D.DIV_NO = :DIV_NO ");
            sb.AppendLine("  AND A120D.DIV_DTL_NO = :DIV_DTL_NO ");
            // パラメータ設定
            var parameters = new OracleParameters();
            parameters.Add("CCN", SystemConst.CCN_DEFAULT);
            parameters.Add("DIV_NO", divNo);
            parameters.Add("DIV_DTL_NO", divDtlNo);
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            if (table != null && table.Rows.Count > 0)
                name = table.Rows[0]["DIV_DTL_NO_NAME"].ToString();
            return name;
        }

        /// <summary>
        /// 仕入先名称取得
        /// </summary>
        /// <param name="vendor">仕入先コード</param>
        /// <returns>仕入先名称</returns>
        public string GetVendorName(string vendor)
        {
            string vendorName = string.Empty;
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine(" SELECT ");
            sb.AppendLine("     NAME ");
            sb.AppendLine(" FROM ");
            sb.AppendLine("     VEN_LOC ");
            sb.AppendLine(" WHERE ");
            sb.AppendLine("     VENDOR          = :VENDOR ");
            // パラメータ設定
            var parameters = new OracleParameters();
            parameters.Add("VENDOR", vendor);
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            if (table != null && table.Rows.Count > 0)
                vendorName = table.Rows[0]["NAME"].ToString();
            return vendorName;
        }

        /// <summary>
        /// 固定資産情報取得
        /// </summary>
        /// <param name="ccn">会社コード</param>
        /// <param name="assetsNo">固定資産番号</param>
        /// <param name="revision">版数</param>
        /// <returns>検索結果(DataTable)</returns>
        public DataTable GetAssetsInfo(string ccn, string assetsNo, string revision)
        {
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine(" SELECT ");
            sb.AppendLine("  ASSETS_NAME ");
            sb.AppendLine(" ,BUMON_CODE ");
            sb.AppendLine(" ,PLAN_BUMON_CODE ");
            sb.AppendLine(" ,STATUS ");
            sb.AppendLine(" ,FILE_OUT_DATE ");
            sb.AppendLine(" ,EXPENSES_FLAG ");
            sb.AppendLine(" FROM C_L210D ");
            sb.AppendLine(" WHERE CCN = :ccn ");
            sb.AppendLine("   AND ASSETS_NO = :assets_no ");
            sb.AppendLine("   AND REVISION = :revision ");
            //パラメータ設定
            var parameters = new OracleParameters();
            parameters.Add("ccn", ccn);
            parameters.Add("assets_no", assetsNo);
            parameters.Add("revision", revision);
            return dao.Select(sb.ToString(), parameters.ToArray());
        }

        /// <summary>
        /// 投資予算発注情報ワークの伝票番号の存在チェックをします
        /// </summary>
        /// <param name="orderNum">伝票番号</param>
        /// <returns>真偽値</returns>
        public bool ExistsOrderNum(string orderNum)
        {
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine(" SELECT ");
            sb.AppendLine("     ORDER_NUM ");
            sb.AppendLine(" FROM ");
            sb.AppendLine("     C_L302D ");
            sb.AppendLine(" WHERE CCN = :ccn ");
            sb.AppendLine("   AND ORDER_NUM = :order_num ");
            // パラメータ設定
            var parameters = new OracleParameters();
            parameters.Add("ccn", SystemConst.CCN_DEFAULT);
            parameters.Add("order_num", orderNum);
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            return (table != null && table.Rows.Count > 0);
        }

        /// <summary>
        /// システム日付取得(ストアド呼び出しサンプル)
        /// </summary>
        /// <param name="format"></param>
        /// <returns></returns>
        public string GetSysdate(string format)
        {
            var parameters = new OracleParameters();
            parameters.Add(new OracleParameter("p_format", format));
            parameters.Add(new OracleParameter {
                ParameterName = "p_result",
                Direction = ParameterDirection.Output,
                Size = 20 } );
            dao.Execute("CALL GET_SYSDATE(:p_format, :p_result)", parameters.ToArray());
            return parameters[1].Value.ToString();
        }

        /// <summary>
        /// ログファイル格納ディレクトリ(DBサーバ上)取得
        /// </summary>
        public string GetLogDirectoryPath()
        {
            string logDirectoryPath = string.Empty;
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine(" SELECT ");
            sb.AppendLine("     C_X107D.CHARACTERS_LONG1 ");
            sb.AppendLine(" FROM ");
            sb.AppendLine("     C_X107D ");
            sb.AppendLine(" WHERE ");
            sb.AppendLine("     C_X107D.CCN       = :CCN ");
            sb.AppendLine(" AND C_X107D.MAS_LOC   = :MAS_LOC ");
            sb.AppendLine(" AND C_X107D.CODE_KEY1 = :CODE_KEY1 ");
            sb.AppendLine(" AND C_X107D.CODE_KEY2 = :CODE_KEY2 ");
            // パラメータ設定
            var parameters = new OracleParameters();
            parameters.Add("CCN", SystemConst.CCN_DEFAULT);
            parameters.Add("MAS_LOC", SystemConst.MAS_LOC_ALL);
            parameters.Add("CODE_KEY1", SystemConst.CODE_KEY1.LOG_PATH_KEY1);
            parameters.Add("CODE_KEY2", SystemConst.CODE_KEY1.LOG_PATH_KEY2);
            var table = dao.Select(sb.ToString(), parameters.ToArray());
            if (table != null && table.Rows.Count > 0)
                logDirectoryPath = table.Rows[0]["CHARACTERS_LONG1"].ToString();
            return logDirectoryPath;
        }

        /// <summary>
        /// 監査ログレコード追加
        /// </summary>
        public void InsertAuditLog(string clientIp, string userCode, string screenId, string message)
        {
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("  ");
            sb.AppendLine(" INSERT INTO C_L901D ");
            sb.AppendLine(" ( ");
            sb.AppendLine("  LOG_DATE ");
            sb.AppendLine(" ,LOG_TIME ");
            sb.AppendLine(" ,USER_ID ");
            sb.AppendLine(" ,CLIENT_IP ");
            sb.AppendLine(" ,SUBSYSTEM ");
            sb.AppendLine(" ,SCREEN ");
            sb.AppendLine(" ,MESSAGE ");
            sb.AppendLine(" ) ");
            sb.AppendLine(" VALUES ");
            sb.AppendLine(" ( ");
            sb.AppendLine("  TRUNC(SYSDATE) ");
            sb.AppendLine(" ,TO_CHAR(SYSTIMESTAMP,'hh24:mi:ss.ff3') ");
            sb.AppendLine(" ,:user_id ");
            sb.AppendLine(" ,:client_ip ");
            sb.AppendLine(" ,:subsystem ");
            sb.AppendLine(" ,:screen ");
            sb.AppendLine(" ,:message ");
            sb.AppendLine(" ) ");
            // パラメータ設定
            var parameters = new OracleParameters();
            parameters.Add("user_id", userCode);
            parameters.Add("client_ip", clientIp);
            parameters.Add("subsystem", SystemConst.SYSTEM_NAME);
            parameters.Add("screen", screenId);
            parameters.Add("message", message);
            dao.Execute(sb.ToString(), parameters);
        }

        #endregion

    }
}