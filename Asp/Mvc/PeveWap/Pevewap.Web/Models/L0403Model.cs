using Pevewap.Core.Models;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// 固定資産金額内訳モデル
    /// </summary>
    public class L0403Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件・登録項目
        /// </summary>
        public L0403Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0403Result Result { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0403Model()
        {
            this.Query = new L0403Query();
            this.Result = new L0403Result();
            base.HeaderType = Core.Models.BaseModel.HEADER_TYPE.DialogList;
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件項目
        /// </summary>
        public class L0403Query : QueryModel
        {

            #region プロパティ

            /// <summary>
            /// 固定資産番号
            /// </summary>
            public string ASSETS_NO { get; set; }

            /// <summary>
            /// 版数
            /// </summary>
            public string REVISION { get; set; }

            /// <summary>
            /// 経費フラグ
            /// </summary>
            public bool EXPENSES_FLAG { get; set; }

            /// <summary>
            /// 固定資産名
            /// </summary>
            public string ASSETS_NAME { get; set; }

            /// <summary>
            /// 備考
            /// </summary>
            public string REMARKS { get; set; }

            /// <summary>
            /// 固定資産金額
            /// </summary>
            private long _AMOUNT;

            /// <summary>
            /// 固定資産金額
            /// </summary>
            public string AMOUNT{
                get
                {
                    return _AMOUNT.ToString("#,0");
                }
                set 
                {
                    long result;
                    if (!long.TryParse(value, out result))
                        result = 0;
                    _AMOUNT = result;
                }
            }

            /// <summary>
            /// 償却開始日
            /// </summary>
            public string REPAY_DATE { get; set; }

            /// <summary>
            /// 機番
            /// </summary>
            public string MODEL_NUMBER { get; set; }

            /// <summary>
            /// 管理部門コード
            /// </summary>
            public string BUMON_CODE { get; set; }

            /// <summary>
            /// 管理部門名称
            /// </summary>
            public string BUMON_NAME { get; set; }

            /// <summary>
            /// 固定資産管理台帳の件数
            /// </summary>
            public int HEADER_COUNT { get; set; }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0403Result : GridModel
        {

            #region プロパティ

            /// <summary>
            /// 稟議決裁番号
            /// </summary>
            public ResultColumn APPROVAL_NO { get; set; }

            /// <summary>
            /// 枝番
            /// </summary>
            public ResultColumn APPROVAL_BNO { get; set; }

            /// <summary>
            /// 案件名称
            /// </summary>
            public ResultColumn SUBJECT_NAME { get; set; }

            /// <summary>
            /// 発注予算単位
            /// </summary>
            public ResultColumn CONTRACT_BUDGET { get; set; }
            
            /// <summary>
            /// 伝票番号
            /// </summary>
            public ResultColumn ORDER_NUM { get; set; }

            /// <summary>
            /// 品名/備考
            /// </summary>
            public ResultColumn ITEM_DESCRIPTION { get; set; }

            /// <summary>
            /// 伝票金額
            /// </summary>
            public ResultColumn ORD_AMT { get; set; }

            /// <summary>
            /// 振分金額
            /// </summary>
            public ResultColumn DIVIDED_AMT { get; set; }

            /// <summary>
            /// 振分実績日
            /// </summary>
            public ResultColumn DIVIDED_DATE { get; set; }

            /// <summary>
            /// 備考
            /// </summary>
            public ResultColumn REMARKS { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0403Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
                //カラムリストを初期化
                initResultColumns();
                // リストの列ヘッダータイトルを設定する。
                this.APPROVAL_NO.Title = "稟議決裁番号";
                this.APPROVAL_BNO.Title = "枝番";
                this.SUBJECT_NAME.Title = "案件名称";
                this.CONTRACT_BUDGET.Title = "予算単位";
                this.ORDER_NUM.Title = "伝票番号";
                this.ITEM_DESCRIPTION.Title = "品名";
                this.ORD_AMT.Title = "伝票金額";
                this.DIVIDED_AMT.Title = "振分金額";
                this.DIVIDED_DATE.Title = "振分実績日";
                this.REMARKS.Title = "振分備考";
                // 列幅
                this.APPROVAL_NO.Width = 80;
                this.APPROVAL_BNO.Width = 40;
                this.SUBJECT_NAME.Width = 200;
                this.CONTRACT_BUDGET.Width = 60;
                this.ITEM_DESCRIPTION.Width = 160;
                this.ORD_AMT.Width = 80;
                this.DIVIDED_AMT.Width = 80;
                this.DIVIDED_DATE.Width = 80;
                this.REMARKS.Width = 200;
                // 列の位置
                this.APPROVAL_NO.Align = ResultColumn.ALIGN.CENTER;
                this.APPROVAL_BNO.Align = ResultColumn.ALIGN.CENTER;
                this.CONTRACT_BUDGET.Align = ResultColumn.ALIGN.CENTER;
                this.ORDER_NUM.Align = ResultColumn.ALIGN.CENTER;
                this.DIVIDED_DATE.Align = ResultColumn.ALIGN.CENTER;
                // 列タイプ
                this.ORD_AMT.Type = ResultColumn.TYPE.CURRENCY;
                this.DIVIDED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                this.DIVIDED_DATE.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                this.APPROVAL_NO.VisibleForSetUp = true;
            }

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