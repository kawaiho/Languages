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
    /// 固定資産メンテナンス画面トランザクション
    /// </summary>
    public class L0406Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0406Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 登録された固定資産管理台帳を取得
        /// </summary>
        /// <param name="model">モデル</param>
        public void Search(L0406Model model)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0406_S01");
            OracleParameters oraParams = new OracleParameters();
            //検索条件の指定
            oraParams.Add("div_no_status", SystemConst.DIV_NO.ASSETS_STATUS);
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParams.Add("assets_no", model.Query.ASSETS_NO);
            oraParams.Add("revision", model.Query.REVISION);
            model.Query.SelectResult = dao.Select(sqlCommand.ToString(), oraParams);
        }

        /// <summary>
        /// 固定資産管理台帳を登録します
        /// </summary>
        /// <param name="model">モデル</param>
        public void Register(L0406Model model)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0406_U01");
            DateTime? sysdate = GetSysdate();
            var trans = dao.BeginTrans();
            try
            {
                OracleParameters oraParam = new OracleParameters();
                // 更新値のセット
                oraParam.Add("approval_no", model.Query.APPROVAL_NO);
                oraParam.Add("approval_bno", model.Query.APPROVAL_BNO);
                oraParam.Add("assets_name", model.Query.ASSETS_NAME);
                oraParam.Add("assets_short_name", model.Query.ASSETS_SHORT_NAME);
                oraParam.Add("expenses_flag", StringUtil.ToDbFlagVal(model.Query.EXPENSES_FLAG));
                oraParam.Add("model_number", StringUtil.ToDbStrVal(model.Query.MODEL_NUMBER));
                oraParam.Add("plan_bumon_code", StringUtil.ToDbStrVal(model.Query.PLAN_BUMON_CODE));
                oraParam.Add("plan_bumon_name", StringUtil.ToDbStrVal(model.Query.PLAN_BUMON_NAME));
                oraParam.Add("bumon_code", StringUtil.ToDbStrVal(model.Query.BUMON_CODE));
                oraParam.Add("bumon_name", StringUtil.ToDbStrVal(model.Query.BUMON_NAME));
                oraParam.Add("office_code", StringUtil.ToDbStrVal(model.Query.OFFICE_CODE));
                oraParam.Add("subsidy_code", StringUtil.ToDbStrVal(model.Query.SUBSIDY_CODE));
                oraParam.Add("remarks", StringUtil.ToDbStrVal(model.Query.REMARKS));
                oraParam.Add("repay_expected_date", model.Query.REPAY_EXPECTED_DATE);
                oraParam.Add("repay_date", model.Query.REPAY_DATE);
                oraParam.Add("large_class_code", StringUtil.ToDbStrVal(model.Query.LARGE_CLASS_CODE));
                oraParam.Add("middle_class_code", StringUtil.ToDbStrVal(model.Query.MIDDLE_CLASS_CODE));
                oraParam.Add("small_class_code", StringUtil.ToDbStrVal(model.Query.SMALL_CLASS_CODE));
                oraParam.Add("assets_use_dtl_code", StringUtil.ToDbStrVal(model.Query.ASSETS_USE_DTL_CODE));
                oraParam.Add("assets_account_code", StringUtil.ToDbStrVal(model.Query.ASSETS_ACCOUNT_CODE));
                oraParam.Add("main_vendor_code", StringUtil.ToDbStrVal(model.Query.MAIN_VENDOR_CODE));
                oraParam.Add("lock_date", sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_DATE));
                oraParam.Add("lock_time", StringUtil.ToDbStrVal(sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_TIME)));
                oraParam.Add("update_dtm", StringUtil.ToDbStrVal(sysdate.Value.ToString()));
                oraParam.Add("update_program", StringUtil.ToDbStrVal(model.ScreenId));
                oraParam.Add("update_id", StringUtil.ToDbStrVal(model.Query.UPDATE_ID));
                // 更新条件のセット
                oraParam.Add("ccn", SystemConst.CCN_DEFAULT);
                oraParam.Add("assets_no", model.Query.ASSETS_NO);
                oraParam.Add("revision", model.Query.REVISION);
                oraParam.Add("load_lock_date", model.Query.LOAD_LOCK_DATE);
                oraParam.Add("load_lock_time", model.Query.LOAD_LOCK_TIME);
                model.Query.UpdateCount = dao.Execute(sqlCommand.ToString(), oraParam);
                if (model.Query.UpdateCount == 1)
                    dao.CommitTrans(trans);
                else
                    dao.RollbackTrans(trans);
            }
            catch (Exception)
            {
                dao.RollbackTrans(trans);
                throw;
            }
        }

        /// <summary>
        /// 代表取引先のリストを返します
        /// </summary>
        /// <param name="assetsNo">固定資産番号</param>
        /// <param name="revision">版数</param>
        /// <returns>代表取引先のコードモデル</returns>
        public CodeMasterModel GetVendorList(string assetsNo, string revision)
        {
            StringBuilder sb = ReadSqlFile("SQL_L0406_S02");
            OracleParameters oraParams = new OracleParameters();
            //検索条件の指定
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParams.Add("assets_no", assetsNo);
            oraParams.Add("revision", revision);
            var table = dao.Select(sb.ToString(), oraParams.ToArray());
            var cdModel = new CodeMasterModel(table);
            cdModel.KeyName = "vendor";
            return cdModel;
        }

        /// <summary>
        /// 固定資産勘定科目を取得する
        /// </summary>
        /// <param name="largeClassCode">用途種類大分類コード</param>
        /// <param name="middleClassCode">用途種類中分類コード</param>
        /// <returns>CodeNameModel</returns>
        public CodeNameModel GetAssetsAccount(string largeClassCode, string middleClassCode)
        {
            CodeNameModel cnm = new CodeNameModel();
            string code = string.Empty;
            string name = string.Empty;
            if (middleClassCode.Length >= 4)
            {
                StringBuilder sb = ReadSqlFile("SQL_L0406_S03");
                OracleParameters oraParams = new OracleParameters();
                //検索条件の指定
                oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
                oraParams.Add("div_no1", SystemConst.DIV_NO.ASSETS_USE_DTL_LINK);
                oraParams.Add("free_alpha3", largeClassCode);
                oraParams.Add("free_alpha4", middleClassCode.Substring(2, 2));
                oraParams.Add("div_no2", SystemConst.DIV_NO.ASSETS_ACCOUNT);
                var dt = dao.Select(sb.ToString(), oraParams.ToArray());
                if (dt != null && dt.Rows.Count > 0)
                {
                    code = StringUtil.ToFormVal(dt.Rows[0]["ASSETS_ACCOUNT_CODE"]);
                    name = StringUtil.ToFormVal(dt.Rows[0]["ASSETS_ACCOUNT_NAME"]);
                }
            }
            cnm.Code = code;
            cnm.Name = name;
            return cnm;
        }

        /// <summary>
        /// 用途種類大分類のコードモデルを返します
        /// </summary>
        /// <returns>用途種類大分類のコードモデル</returns>
        public CodeMasterModel GetLargeClassList()
        {
            StringBuilder sb = ReadSqlFile("SQL_L0406_S04");
            OracleParameters oraParams = new OracleParameters();
            //検索条件の指定
            oraParams.Add("div_no1", SystemConst.DIV_NO.LARGE_CLASS_CODE);
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParams.Add("div_no2", SystemConst.DIV_NO.ASSETS_USE_DTL_LINK);
            var table = dao.Select(sb.ToString(), oraParams.ToArray());
            var cdModel = new CodeMasterModel(table);
            cdModel.KeyName = SystemConst.DIV_NO.LARGE_CLASS_CODE;
            return cdModel;
        }

        /// <summary>
        /// 用途種類中分類のコードモデルを返します
        /// </summary>
        /// <param name="largeClassCode">用途種類大分類コード</param>
        /// <returns>用途種類中分類のコードモデル</returns>
        public CodeMasterModel GetMiddleClassList(string largeClassCode)
        {
            StringBuilder sb = ReadSqlFile("SQL_L0406_S05");
            OracleParameters oraParams = new OracleParameters();
            var table = new DataTable();
            if (!string.IsNullOrEmpty(largeClassCode))
            {
                //検索条件の指定
                oraParams.Add("div_no1", SystemConst.DIV_NO.MIDDLE_CLASS_CODE);
                oraParams.Add("l_code", largeClassCode);
                oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
                oraParams.Add("div_no2", SystemConst.DIV_NO.ASSETS_USE_DTL_LINK);
                oraParams.Add("free_alpha3", largeClassCode);
                table = dao.Select(sb.ToString(), oraParams.ToArray());
            }
            var cdModel = new CodeMasterModel(table);
            cdModel.KeyName = SystemConst.DIV_NO.MIDDLE_CLASS_CODE;
            return cdModel;
        }

        /// <summary>
        /// 用途種類小分類のコードモデルを返します
        /// </summary>
        /// <param name="largeClassCode">用途種類大分類コード</param>
        /// <param name="middleClassCode">用途種類中分類コード</param>
        /// <returns>用途種類小分類のコードモデル</returns>
        public CodeMasterModel GetSmallClassList(string largeClassCode, string middleClassCode)
        {
            DataTable table;
            if (!string.IsNullOrWhiteSpace(middleClassCode) && (middleClassCode.Length >= 4))
            {
                StringBuilder sb = ReadSqlFile("SQL_L0406_S06");
                OracleParameters oraParams = new OracleParameters();
                //検索条件の指定
                oraParams.Add("div_no1", SystemConst.DIV_NO.SMALL_CLASS_CODE);
                oraParams.Add("m_code", middleClassCode);
                oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
                oraParams.Add("div_no2", SystemConst.DIV_NO.ASSETS_USE_DTL_LINK);
                oraParams.Add("free_alpha3", largeClassCode);
                oraParams.Add("free_alpha4", middleClassCode.Substring(2, 2));
                table = dao.Select(sb.ToString(), oraParams.ToArray());
            }
            else
                table = new DataTable();
            var cdModel = new CodeMasterModel(table);
            cdModel.KeyName = SystemConst.DIV_NO.SMALL_CLASS_CODE;
            return cdModel;
        }

        /// <summary>
        /// 用途内訳のコードモデルを返します
        /// </summary>
        /// <param name="largeClassCode">用途種類大分類コード</param>
        /// <param name="middleClassCode">用途種類中分類コード</param>
        /// <param name="smallClassCode">用途種類小分類コード</param>
        /// <returns>用途内訳のコードモデル</returns>
        public CodeMasterModel GetAssetsUseDtlList(string largeClassCode, string middleClassCode, string smallClassCode)
        {
            DataTable table;
            if (!string.IsNullOrWhiteSpace(middleClassCode) && !string.IsNullOrWhiteSpace(smallClassCode) && (middleClassCode.Length >= 4) && (smallClassCode.Length >= 6))
            {
                StringBuilder sb = ReadSqlFile("SQL_L0406_S07");
                OracleParameters oraParams = new OracleParameters();
                //検索条件の指定
                oraParams.Add("div_no1", SystemConst.DIV_NO.ASSETS_USE_DTL_CODE);
                oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
                oraParams.Add("div_no2", SystemConst.DIV_NO.ASSETS_USE_DTL_LINK);
                oraParams.Add("free_alpha3", largeClassCode);
                oraParams.Add("free_alpha4", middleClassCode.Substring(2, 2));
                oraParams.Add("free_alpha5", smallClassCode.Substring(4, 2));
                table = dao.Select(sb.ToString(), oraParams.ToArray());
            }
            else
                table = new DataTable();
            var cdModel = new CodeMasterModel(table);
            cdModel.KeyName = SystemConst.DIV_NO.ASSETS_USE_DTL_CODE;
            return cdModel;
        }

        /// <summary>
        /// 用途種類中分類名称を返します
        /// </summary>
        /// <param name="largeClassCode">用途種類大分類コード</param>
        /// <param name="middleClassCode">用途種類中分類コード</param>
        /// <returns>用途種類中分類名称</returns>
        public string GetMiddleClassName(string largeClassCode, string middleClassCode)
        {
            if (string.IsNullOrWhiteSpace(largeClassCode) || string.IsNullOrWhiteSpace(middleClassCode) || (largeClassCode.Length < 2) || (middleClassCode.Length < 4))
                return string.Empty;
            string name = string.Empty;
            StringBuilder sb = ReadSqlFile("SQL_L0406_S08");
            OracleParameters oraParams = new OracleParameters();
            //検索条件の指定
            oraParams.Add("div_no1", SystemConst.DIV_NO.MIDDLE_CLASS_CODE);
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParams.Add("div_no2", SystemConst.DIV_NO.ASSETS_USE_DTL_LINK);
            oraParams.Add("free_alpha3", largeClassCode);
            oraParams.Add("free_alpha4", middleClassCode.Substring(2, 2));
            var table = dao.Select(sb.ToString(), oraParams.ToArray());
            if (table != null && table.Rows.Count > 0)
                name = table.Rows[0]["NAME"].ToString();
            return name;
        }

        /// <summary>
        /// 用途種類小分類名称を返します
        /// </summary>
        /// <param name="largeClassCode">用途種類大分類コード</param>
        /// <param name="middleClassCode">用途種類中分類コード</param>
        /// <param name="smallClassCode">用途種類小分類コード</param>
        /// <returns>用途種類小分類名称</returns>
        public string GetSmallClassName(string largeClassCode, string middleClassCode, string smallClassCode)
        {
            if (string.IsNullOrWhiteSpace(largeClassCode) || string.IsNullOrWhiteSpace(middleClassCode) || string.IsNullOrWhiteSpace(smallClassCode) || (largeClassCode.Length < 2) || (middleClassCode.Length < 4) || (smallClassCode.Length < 6))
                return string.Empty;
            string name = string.Empty;
            StringBuilder sb = ReadSqlFile("SQL_L0406_S09");
            OracleParameters oraParams = new OracleParameters();
            //検索条件の指定
            oraParams.Add("div_no1", SystemConst.DIV_NO.SMALL_CLASS_CODE);
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParams.Add("div_no2", SystemConst.DIV_NO.ASSETS_USE_DTL_LINK);
            oraParams.Add("free_alpha3", largeClassCode);
            oraParams.Add("free_alpha4", middleClassCode.Substring(2, 2));
            oraParams.Add("free_alpha5", smallClassCode.Substring(4, 2));
            var table = dao.Select(sb.ToString(), oraParams.ToArray());
            if (table != null && table.Rows.Count > 0)
                name = table.Rows[0]["NAME"].ToString();
            return name;
        }

        /// <summary>
        /// 用途内訳名称を返します
        /// </summary>
        /// <param name="largeClassCode">用途種類大分類コード</param>
        /// <param name="middleClassCode">用途種類中分類コード</param>
        /// <param name="smallClassCode">用途種類小分類コード</param>
        /// <param name="assetsUseDtlCode">用途内訳コード</param>
        /// <returns>用途内訳名称</returns>
        public string GetAssetsUseDtlName(string largeClassCode, string middleClassCode, string smallClassCode, string assetsUseDtlCode)
        {
            if (string.IsNullOrWhiteSpace(largeClassCode) || string.IsNullOrWhiteSpace(middleClassCode) || string.IsNullOrWhiteSpace(smallClassCode) || string.IsNullOrWhiteSpace(assetsUseDtlCode) || (largeClassCode.Length < 2) || (middleClassCode.Length < 4) || (smallClassCode.Length < 6) || (assetsUseDtlCode.Length < 4))
                return string.Empty;
            string name = string.Empty;
            StringBuilder sb = ReadSqlFile("SQL_L0406_S10");
            OracleParameters oraParams = new OracleParameters();
            //検索条件の指定
            oraParams.Add("div_no1", SystemConst.DIV_NO.ASSETS_USE_DTL_CODE);
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParams.Add("div_no2", SystemConst.DIV_NO.ASSETS_USE_DTL_LINK);
            oraParams.Add("free_alpha3", largeClassCode);
            oraParams.Add("free_alpha4", middleClassCode.Substring(2, 2));
            oraParams.Add("free_alpha5", smallClassCode.Substring(4, 2));
            oraParams.Add("free_alpha6", assetsUseDtlCode);
            var table = dao.Select(sb.ToString(), oraParams.ToArray());
            if (table != null && table.Rows.Count > 0)
                name = table.Rows[0]["NAME"].ToString();
            return name;
        }

        #endregion

    }
}