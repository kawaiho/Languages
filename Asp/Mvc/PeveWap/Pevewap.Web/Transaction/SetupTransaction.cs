using Pevewap.Core.Transaction;

namespace Pevewap.Web.Transaction
{
    public class SetupTransaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public SetupTransaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 実行
        /// </summary>
        /// <param name="userId">ユーザID</param>
        /// <param name="screenID">画面ID</param>
        /// <param name="CUSVAL">カスタム値</param>
        /// <param name="TimeStamp">タイムスタンプ</param>
        /// <returns>実行結果</returns>
        private bool Execute(string userId, string screenID, string CUSVAL, string TimeStamp)
        {
            return true;
        }

        #endregion

    }
}