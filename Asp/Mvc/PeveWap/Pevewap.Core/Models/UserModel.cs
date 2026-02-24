namespace Pevewap.Core.Models
{
    /// <summary>
    /// ユーザモデル
    /// </summary>
    public class UserModel
    {

        #region プロパティ

        /// <summary>
        /// ユーザUID
        /// </summary>
        public string UserUid { get; set; }

        /// <summary>
        /// ユーザコード
        /// </summary>
        public string UserCode { get; set; }

        /// <summary>
        /// ユーザ名
        /// </summary>
        public string UserName { get; set; }

        /// <summary>
        /// 部署UID
        /// </summary>
        public string OrganizationUid { get; set; }

        /// <summary>
        /// 部署コード
        /// </summary>
        public string OrganizationCode { get; set; }

        /// <summary>
        /// 部署名
        /// </summary>
        public string OrganizationName { get; set; }
   
        /// <summary>
        /// 役職UID
        /// </summary>
        public string PostUid { get; set; }

        /// <summary>
        /// 役職コード
        /// </summary>
        public string PostCode { get; set; }

        /// <summary>
        /// 役職名
        /// </summary>
        public string PostName { get; set; }

        /// <summary>
        /// 承認権限
        /// </summary>
        public bool AuthFlag { get; set; }

        #endregion

    }
}