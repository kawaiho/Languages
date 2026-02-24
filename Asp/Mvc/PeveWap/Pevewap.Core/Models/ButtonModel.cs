using System.Collections.Generic;

namespace Pevewap.Core.Models
{
    /// <summary>
    /// ボタンモデル
    /// </summary>
    public class ButtonModel
    {

        #region プロパティ

        /// <summary>
        /// ID
        /// </summary>
        public string Id { get; set; }

        /// <summary>
        /// タイトル
        /// </summary>
        public string Title { get; set; }

        /// <summary>
        /// 横固定用幅（指定なしは0）
        /// </summary>
        public int FixedWidth { get; set; }


        /// <summary>
        /// 活性・日活性
        /// </summary>
        public bool Disabled { get; set; }


        /// <summary>
        /// 
        /// </summary>
        public Dictionary<string, string> Data { get; set; }

        /// <summary>
        /// CSSクラス
        /// </summary>
        public CssClassModel CssClass { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public ButtonModel()
        {
            this.Init();
        }

        /// <summary>
        /// 初期化
        /// </summary>
        private void Init()
        {
            CssClass = new CssClassModel();
            Data = new Dictionary<string, string>();
        }

        #endregion

        #region クラス

        /// <summary>
        /// CSSクラスモデル
        /// </summary>
        public class CssClassModel
        {
        
            /// <summary>
            /// ボタン外観用スタイルシートクラス
            /// </summary>
            public string Theme { get; set; }

            /// <summary>
            /// 任意指定用スタイルシートクラス
            /// </summary>
            public string Option { get; set; }

        }

        #endregion

    }
}