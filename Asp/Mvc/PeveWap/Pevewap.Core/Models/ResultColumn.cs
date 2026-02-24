namespace Pevewap.Core.Models
{
    /// <summary>
    /// 検索結果の列
    /// </summary>
    public class ResultColumn
    {

        #region クラス

        /// <summary>
        /// 列タイプ
        /// </summary>
        public static class TYPE
        {
         
            /// <summary>
            /// ボタン
            /// </summary>
            public const string BUTTON = "button";
            
            /// <summary>
            /// チェックボックス
            /// </summary>
            public const string CHECKBOX = "checkbox";
            
            /// <summary>
            /// 金額
            /// </summary>
            public const string CURRENCY = "currency";
            
            /// <summary>
            /// 年月
            /// </summary>
            public const string YEAR_MONTH = "year_month";
            
            /// <summary>
            /// 年月日
            /// </summary>
            public const string YEAR_MONTH_DAY = "year_month_day";
            
            /// <summary>
            /// テキスト(デフォルト)
            /// </summary>
            public const string TEXT = "text";

        }
  
        /// <summary>
        /// 配置
        /// </summary>
        public static class ALIGN
        {
     
            /// <summary>
            /// 左寄せ(デフォルト)
            /// </summary>
            public const string LEFT = "left";
            
            /// <summary>
            /// 右寄せ
            /// </summary>
            public const string RIGHT = "right";
            
            /// <summary>
            /// 中央寄せ
            /// </summary>
            public const string CENTER = "center";

        }

        /// <summary>
        /// 表示書式
        /// </summary>
        public static class DISPLAY_FORMAT
        {
       
            /// <summary>
            /// 金額
            /// </summary>
            public const string CURRENCY = "#,0";

        }

        #endregion

        #region プロパティ

        /// <summary>
        /// 英名 
        /// </summary>
        public string Name { get; set; }

        /// <summary>
        /// 表示／非表示
        /// </summary>
        public bool Visible { get; set; }

        /// <summary>
        /// 日本語名
        /// </summary>
        public string Title { get; set; }

        /// <summary>
        /// 列幅
        /// </summary>
        public int Width { get; set; }

        /// <summary>
        /// 配置場所
        /// </summary>
        public string Align { get; set; }

        /// <summary>
        /// ソートキー名称
        /// </summary>
        public string SorkKey { get; set; }

        /// <summary>
        /// ソートアイコン
        /// </summary>
        public string SortIcon { get; set; }

        /// <summary>
        /// 別画面遷移先
        /// </summary>
        public string LinkKey { get; set; }

        /// <summary>
        /// カラム種別
        /// </summary>
        public string Type { get; set; }

        /// <summary>
        /// 編集可能
        /// </summary>
        public bool CanEdit { get; set; }

        /// <summary>
        /// EXCELで編集可能
        /// </summary>
        public bool CanEditForExcel { get; set; }

        /// <summary>
        /// 入力無効 (CanEdit == trueの場合のみ有効です)
        /// </summary>
        /// <remarks>
        /// CanEdit == true 且つ Disabled == true の設定で入力無効なInputを表示します。
        /// </remarks>
        public bool ReadOnly { get; set; }

        /// <summary>
        /// 項目選択画面の表示／非表示
        /// </summary>
        public bool VisibleForSetUp { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public ResultColumn()
        {
            //初期値設定
            Align = ALIGN.LEFT;
            Type = TYPE.TEXT;
            CanEdit = false;
            CanEditForExcel = false;
            VisibleForSetUp = true;
        }

        #endregion

    }
}