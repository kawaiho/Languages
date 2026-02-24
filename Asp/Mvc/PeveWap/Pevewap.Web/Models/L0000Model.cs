using Pevewap.Core.Models;
using Pevewap.Core.Util;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// ログイン画面MODEL
    /// </summary>
    public class L0000Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 所属組織リスト
        /// </summary>
        public DataTable UserOrganizations { get; set; }

        /// <summary>
        /// 組織名称リスト
        /// </summary>
        public DataTable OrganizationMaster { get; set; }

        /// <summary>
        /// ユーザID
        /// </summary>
        public string MBR_CODE { get; set; }

        /// <summary>
        /// 組織コード
        /// </summary>
        public string DEP_CODE { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0000Model()
        {
            UserOrganizations = new DataTable();
            OrganizationMaster = new DataTable();
        }

        #endregion

    }
}