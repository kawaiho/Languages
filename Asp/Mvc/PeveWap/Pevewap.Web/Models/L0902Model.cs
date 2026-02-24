using Pevewap.Core.Const;
using Pevewap.Core.Models;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// 予算単位検索画面モデル
    /// </summary>
    public class L0902Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件
        /// </summary>
        public L0902Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0902Result Result { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0902Model()
        {
            this.Query = new L0902Query();
            this.Result = new L0902Result();
            base.HeaderType = Core.Models.BaseModel.HEADER_TYPE.DialogList;
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件・登録項目
        /// </summary>
        public class L0902Query : QueryModel
        {

            #region プロパティ

            /// <summary>
            /// 返却選択予算単位
            /// </summary>
            public string O_BUDGET_UM { get; set; }

            /// <summary>
            /// 絞りこみ区分
            /// </summary>
            public string SELECT_KB { get; set; }

            /// <summary>
            /// 今年度
            /// </summary>
            public string CurrentYear { get; set; }

            // 画面条件
            /// <summary>
            /// 予算単位
            /// </summary>
            public string BUDGET_UM { get; set; }

            /// <summary>
            /// 予算単位検索方法
            /// </summary>
            public string BUDGET_UM_SRCH_METHOD { get; set; }

            /// <summary>
            /// 予算単位名称
            /// </summary>
            public string BUDGET_NAME { get; set; }

            /// <summary>
            /// 予算単位名称検索方法
            /// </summary>
            public string BUDGET_NAME_SRCH_METHOD { get; set; }

            /// <summary>
            /// 適用開始期間開始
            /// </summary>
            public string APPLY_PERIOD_FROM { get; set; }

            /// <summary>
            /// 適用開始期間終了
            /// </summary>
            public string APPLY_PERIOD_TO { get; set; }

            /// <summary>
            /// 集約予算単位
            /// </summary>
            public string TOP_BUDGET { get; set; }

            /// <summary>
            /// 集約予算単位検索方法
            /// </summary>
            public string TOP_BUDGET_SRCH_METHOD { get; set; }

            /// <summary>
            /// 集約予算単位名称
            /// </summary>
            public string TOP_BUDGET_NAME { get; set; }

            /// <summary>
            /// 集約予算単位名称検索方法
            /// </summary>
            public string TOP_BUDGET_NAME_SRCH_METHOD { get; set; }

            /// <summary>
            /// 適用開始期間開始（集約）
            /// </summary>
            public string TOP_BUDGET_APPLY_PERIOD_FROM { get; set; }

            /// <summary>
            /// 適用開始期間終了（集約）
            /// </summary>
            public string TOP_BUDGET_APPLY_PERIOD_TO { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0902Query()
            {
                this.SELECT_KB = SystemConst.BUDGET_SELECT_KB.NO_LIMIT;
            }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0902Result : GridModel
        {

            #region プロパティ

            /// <summary>
            /// 予算単位
            /// </summary>
            public ResultColumn ROWKEY { get; set; }

            /// <summary>
            /// 親予算単位 
            /// </summary>
            public ResultColumn P_DEP_CODE { get; set; }

            /// <summary>
            /// 集約予算単位
            /// </summary>
            public ResultColumn S_DEP_CODE { get; set; }

            /// <summary>
            /// 予算単位名称
            /// </summary>
            public ResultColumn DEP_NAME { get; set; }

            /// <summary>
            /// 適用開始日
            /// </summary>
            public ResultColumn START_DATE { get; set; }

            /// <summary>
            /// 適用終了日
            /// </summary>
            public ResultColumn END_DATE { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0902Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
                //カラムリストを初期化
                initResultColumns();
                this.ROWKEY.Title = "予算単位";
                this.P_DEP_CODE.Title = "親";
                this.S_DEP_CODE.Title = "集約（予算単位）";
                this.DEP_NAME.Title = "予算単位名称";
                this.START_DATE.Title = "適用開始日";
                this.END_DATE.Title = "適用終了日";
                this.START_DATE.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                this.END_DATE.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                // 列幅を拡げる。
                this.ROWKEY.Width = 60;
                this.P_DEP_CODE.Width = 60;
                this.S_DEP_CODE.Width = 60;
                this.DEP_NAME.Width = 340;
                // 横位置
                this.ROWKEY.Align = ResultColumn.ALIGN.CENTER;
                this.P_DEP_CODE.Align = ResultColumn.ALIGN.CENTER;
                this.S_DEP_CODE.Align = ResultColumn.ALIGN.CENTER;
                this.START_DATE.Align = ResultColumn.ALIGN.CENTER; // 適用開始日
                this.END_DATE.Align = ResultColumn.ALIGN.CENTER;   // 適用終了日
                this.ROWKEY.SorkKey = "ROWKEY";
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