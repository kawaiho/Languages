using Pevewap.Core.Models;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// 検収状況照会モデル
    /// </summary>
    public class L0302Model : BaseModel
    {

        #region 定数

        /// <summary>
        /// 明細番号固定値
        /// </summary>
        private const string ITEM_NUMBER = "0001";

        #endregion

        #region プロパティ

        /// <summary>
        /// 検索条件・登録項目
        /// </summary>
        public L0302Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0302Result Result { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0302Model()
        {
            this.Query = new L0302Query();
            this.Result = new L0302Result();
            base.HeaderType = Core.Models.BaseModel.HEADER_TYPE.DialogList;
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件項目
        /// </summary>
        public class L0302Query : QueryModel
        {

            #region プロパティ

            /// <summary>
            /// 伝票番号
            /// </summary>
            public string ORDER_NUM { get; set; }

            /// <summary>
            /// 伝票番号(表示用 ※前後のブランクを削除して表示)
            /// </summary>
            public string ORDER_NUM_DISP
            {
                get
                {
                    return string.IsNullOrWhiteSpace(ORDER_NUM) ? string.Empty : ORDER_NUM.Trim();
                }
                set
                {
                    ORDER_NUM = value;
                }
            }

            /// <summary>
            /// 明細番号（パラメータ受取り用）
            /// </summary>
            public string ITEM_NUM
            {
                get
                {
                    return ITEM_NUMBER;
                }
            }

            /// <summary>
            /// 品名／備考
            /// </summary>
            public string ITEM_DESCRIPTION { get; set; }

            /// <summary>
            /// 伝票金額
            /// </summary>
            private long _ORD_AMT;

            /// <summary>
            /// 伝票金額
            /// </summary>
            public string ORD_AMT
            {
                get
                {
                    return _ORD_AMT.ToString("#,0");
                }
                set
                {
                    _ORD_AMT = long.Parse(value.Replace(",", ""));
                }
            }

            /// <summary>
            /// 検収状況名称
            /// </summary>
            public string CHECKED_FLAG_NAME { get; set; }

            /// <summary>
            /// 伝票金額
            /// </summary>
            private long _CHECKED_AMT_SUM;

            /// <summary>
            /// 検収済金額
            /// </summary>
            public string CHECKED_AMT_SUM
            {
                get
                {
                    return _CHECKED_AMT_SUM.ToString("#,0");
                }
                set
                {
                    _CHECKED_AMT_SUM = long.Parse(value.Replace(",", ""));
                }
            }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0302Query()
            {
            }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0302Result : GridModel
        {

            #region プロパティ

            /// <summary>
            /// 伝票番号
            /// </summary>
            public ResultColumn ORDER_NUM { get; set; }

            /// <summary>
            /// 明細番号（パラメータ受取り用）
            /// </summary>
            public ResultColumn ITEM_NUM { get; set; }

            /// <summary>
            /// 品名／備考
            /// </summary>
            public ResultColumn ITEM_DESCRIPTION { get; set; }

            /// <summary>
            /// 伝票金額
            /// </summary>
            public ResultColumn ORD_AMT { get; set; }

            /// <summary>
            /// 検収状況名称
            /// </summary>
            public ResultColumn CHECKED_FLAG_NAME { get; set; }

            /// <summary>
            /// 検収金額
            /// </summary>
            public ResultColumn CHECKED_AMT_SUM { get; set; }

            /// <summary>
            /// 検収依頼番号
            /// </summary>
            public ResultColumn CHECKED_NUM { get; set; }

            /// <summary>
            /// 検収依頼明細番号
            /// </summary>
            public ResultColumn CHECKED_LINE { get; set; }

            /// <summary>
            /// 検収日
            /// </summary>
            public ResultColumn CHECKED_DATE { get; set; }

            /// <summary>
            /// 検収金額
            /// </summary>
            public ResultColumn CHECKED_AMT { get; set; }

            /// <summary>
            /// 備考
            /// </summary>
            public ResultColumn REMARKS { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0302Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
                //カラムリストを初期化
                initResultColumns();
                this.ORDER_NUM.Title = "伝票番号";
                this.ITEM_NUM.Title = "明細番号";
                this.ITEM_DESCRIPTION.Title = "品名／備考";
                this.ORD_AMT.Title = "伝票金額";
                this.CHECKED_FLAG_NAME.Title = "検収状況";
                this.CHECKED_AMT_SUM.Title = "検収済金額";
                this.CHECKED_NUM.Title = "検収依頼番号";
                this.CHECKED_LINE.Title = "明細番号";
                this.CHECKED_DATE.Title = "検収日";
                this.CHECKED_AMT.Title = "検収金額";
                this.REMARKS.Title = "備考";
                // 列幅
                this.CHECKED_NUM.Width = 110;
                this.CHECKED_LINE.Width = 40;
                this.CHECKED_DATE.Width = 100;
                this.CHECKED_AMT.Width = 100;
                this.REMARKS.Width = 340;
                // 列の位置
                this.CHECKED_NUM.Align = ResultColumn.ALIGN.CENTER;
                this.CHECKED_LINE.Align = ResultColumn.ALIGN.CENTER;
                this.CHECKED_DATE.Align = ResultColumn.ALIGN.CENTER;
                this.CHECKED_AMT.Align = ResultColumn.ALIGN.RIGHT;
                this.REMARKS.Align = ResultColumn.ALIGN.LEFT;
                // 列タイプ
                this.CHECKED_DATE.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                this.CHECKED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                // 非表示列
                this.ORDER_NUM.Visible = false;
                this.ITEM_NUM.Visible = false;
                this.ITEM_DESCRIPTION.Visible = false;
                this.ORD_AMT.Visible = false;
                this.CHECKED_FLAG_NAME.Visible = false;
                this.CHECKED_AMT_SUM.Visible = false;
                // 項目選択
                this.ORDER_NUM.VisibleForSetUp = true;
                this.ITEM_NUM.VisibleForSetUp = true;
                this.ITEM_DESCRIPTION.VisibleForSetUp = true;
                this.ORD_AMT.VisibleForSetUp = true;
                this.CHECKED_FLAG_NAME.VisibleForSetUp = true;
                this.CHECKED_AMT_SUM.VisibleForSetUp = true;
                this.CHECKED_NUM.VisibleForSetUp = true;
                this.CHECKED_LINE.VisibleForSetUp = true;
                this.CHECKED_DATE.VisibleForSetUp = true;
                this.CHECKED_AMT.VisibleForSetUp = true;
                this.REMARKS.VisibleForSetUp = true;
            }

            #endregion

            #region メソッド

            /// <summary>
            /// カラムモデルをリストで返却する
            /// </summary>
            /// <returns></returns>
            public override List<ResultColumn> GetColumnList()
            {
                // ※プロパティの定義したResultColumnをリスト化する。明示的に配列順序を設定する場合は独自のリストを返却してください。
                return base.GetColumnList();
            }

            #endregion

        }

        #endregion

    }
}