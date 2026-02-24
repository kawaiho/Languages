using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Web.Models;
using System.Data;
using System.Text;

namespace Pevewap.Web.Transaction
{
    /// <summary>
    /// テスト用画面トランザクション
    /// </summary>
    public class T0001Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public T0001Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>検索結果</returns>
        public void Search(T0001Model model) { }

        /// <summary>
        /// 用途種類大分類のリストを取得する
        /// </summary>
        /// <param name="model"></param>
        /// <returns>CodeMasterModel</returns>
        public CodeMasterModel GetLargeClassList()
        {
            StringBuilder sb = ReadSqlFile("SQL_T0001_S04");
            OracleParameters oraParams = new OracleParameters();
            //検索条件の指定
            oraParams.Add("div_no1", SystemConst.DIV_NO.LARGE_CLASS_CODE);
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParams.Add("div_no2", SystemConst.DIV_NO.ASSETS_USE_DTL_LINK);
            var table = dao.Select(sb.ToString(), oraParams.ToArray());
            var cdModel = new CodeMasterModel(table);
            cdModel.KeyName = "largeClass";
            return cdModel;
        }

        /// <summary>
        /// 用途種類中分類のリストを取得する
        /// </summary>
        /// <param name="model"></param>
        /// <returns>CodeMasterModel</returns>
        public CodeMasterModel GetMiddleClassList(string largeClassCode)
        {
            StringBuilder sb = ReadSqlFile("SQL_T0001_S05");
            OracleParameters oraParams = new OracleParameters();
            var table = new DataTable();
            if(!string.IsNullOrEmpty(largeClassCode))
            {
                //検索条件の指定
                oraParams.Add("div_no1", SystemConst.DIV_NO.MIDDLE_CLASS_CODE);
                oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
                oraParams.Add("div_no2", SystemConst.DIV_NO.ASSETS_USE_DTL_LINK);
                oraParams.Add("free_alpha2", largeClassCode);
                table = dao.Select(sb.ToString(), oraParams.ToArray());
            }
            var cdModel = new CodeMasterModel(table);
            cdModel.KeyName = "middleClass";
            return cdModel;
        }

        /// <summary>
        /// 用途種類中分類の名称を取得する
        /// </summary>
        /// <param name="divNo"></param>
        /// <param name="divDtlNo"></param>
        /// <returns></returns>
        public string GetMiddleClassName(string largeClassCode, string divDtlNo)
        {
            string name = string.Empty;
            StringBuilder sb = ReadSqlFile("SQL_T0001_S08");
            OracleParameters oraParams = new OracleParameters();
            //検索条件の指定
            oraParams.Add("div_no1", SystemConst.DIV_NO.MIDDLE_CLASS_CODE);
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParams.Add("div_no2", SystemConst.DIV_NO.ASSETS_USE_DTL_LINK);
            oraParams.Add("free_alpha2", largeClassCode);
            oraParams.Add("div_dtl_no", divDtlNo);
            var table = dao.Select(sb.ToString(), oraParams.ToArray());
            if (table != null && table.Rows.Count > 0)
                name = table.Rows[0]["NAME"].ToString();
            return name;
        }

        #endregion

    }
}