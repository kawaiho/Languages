namespace Pevewap.Core.Models
{
    /// <summary>
    /// メッセージMODEL
    /// </summary>
    public class MessageModel
    {

        #region プロパティ

        /// <summary>
        /// メッセージID
        /// </summary>
        public string CD { get; set; }

        /// <summary>
        /// メッセージ区分
        /// </summary>
        public string LEVEL { get; set; }

        /// <summary>
        /// メッセージ
        /// </summary>
        public string TEXT { get; set; }

        #endregion

        #region メソッド

        /// <summary>
        /// 表示用メッセージ取得
        /// </summary>
        /// <param name="appendMsg">追加メッセージ</param>
        /// <returns></returns>
        public string GetDisplayMessage(string appendMsg = null)
        {
            return string.Format("[{0}]{1}{2}" , CD , TEXT , (appendMsg ?? string.Empty));
        }

        #endregion

    }
}