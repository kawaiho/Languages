namespace Pevewap.Core.Models
{
    /// <summary>
    /// モデル基底
    /// </summary>
    public class BaseModel
    {

        #region 定数

        /// <summary>
        /// ヘッダータイプ
        /// </summary>
        public enum HEADER_TYPE
        {
            /// <summary>
            /// デフォルト(履歴表示あり、共通ボタンあり)
            /// </summary>
            Default,
            /// <summary>
            /// ダイアログ(履歴表示なし、共通ボタンなし)
            /// </summary>
            Dialog,
            /// <summary>
            /// ダイアログリスト（履歴表示なし、共通ボタンあり）
            /// </summary>
            DialogList
        }

        #endregion

        #region フィールド

        /// <summary>
        /// 画面ID
        /// </summary>
        public string ScreenId = string.Empty;

        /// <summary>
        /// ヘッダータイプ
        /// </summary>
        public HEADER_TYPE HeaderType = HEADER_TYPE.Default;

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public BaseModel() 
        {
            return;
        }

        #endregion

    }
}