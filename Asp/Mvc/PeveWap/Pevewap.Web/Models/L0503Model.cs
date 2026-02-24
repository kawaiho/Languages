using Pevewap.Core.Const;
using Pevewap.Core.Models;
using System;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// L0503Model
    /// </summary>
    public class L0503Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件
        /// </summary>
        public L0503Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0503Result Result { get; set; }

        /// <summary>
        /// 選択（チェックボックス）
        /// </summary>
        public List<string> SelectedKeys { get; set; }

        /// <summary>
        /// 登録/更新件数
        /// </summary>
        public int UpdateCount { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0503Model()
        {
            this.Query = new L0503Query();
            this.Result = new L0503Result();
            this.SelectedKeys = new List<string>();
            base.HeaderType = Core.Models.BaseModel.HEADER_TYPE.Default;
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件
        /// </summary>
        public class L0503Query : QueryModel
        {

            #region プロパティ

            /// <summary>
            /// 検索画面処理対象項目
            /// </summary>
            public string TARGET { get; set; }

            /// <summary>
            /// 遷移先画面ID
            /// </summary>
            public string REDIRECT_SCREEN_ID { get; set; }

            /// <summary>
            /// 遷移パラメータ
            /// </summary>
            public string REDIRECT_PARAM { get; set; }

            /// <summary>
            /// タイムスタンプ
            /// </summary>
            public DateTime? TimeStamp { get; set; }
            /// <summary>
            /// タイムスタンプ日付
            /// </summary>
            public string TimeStampDate
            {
                get
                {
                    if (TimeStamp.HasValue)
                        return TimeStamp.Value.ToString(SystemConst.MS_FORMAT.LOCK_DATE);
                    else
                        return string.Empty;
                }
            }

            /// <summary>
            /// タイムスタンプ時刻
            /// </summary>
            public string TimeStampTime
            {
                get
                {
                    if (TimeStamp.HasValue)
                        return TimeStamp.Value.ToString(SystemConst.MS_FORMAT.LOCK_TIME);
                    else
                        return string.Empty;
                }
            }

            /// <summary>
            /// 今年度
            /// </summary>
            public string CurrentYear { get; set; }

            /// <summary>
            /// 参照権限
            /// </summary>
            public bool RefAuth { get; set; }

            /// <summary>
            /// 参照可能予算単位
            /// </summary>
            public string[] RefBudget { get; set; }

            /// <summary>
            /// 予算単位変更判定フラグ
            /// 1:起案予算単位
            /// 2:発注予算単位
            /// 3:発注予算単位(変更後)
            /// </summary>
            public int BUDGET_CHANGED_FLG { get; set; }

            /// <summary>
            /// 変更後の予算単位 
            /// </summary>
            public string BUDGET_UM_CHANGED { get; set; }

            /// <summary>
            /// 変更後の予算単位名称
            /// </summary>
            public string BUDGET_NAME_CHANGED { get; set; }

            /// <summary>
            /// 予算単位(検索ダイアログとのインターフェース用)
            /// </summary>
            public string BUDGET_UM { get; set; }

            /// <summary>
            /// 予算単位名称(検索ダイアログとのインターフェース用)
            /// </summary>
            public string BUDGET_NAME { get; set; }

            /// <summary>
            /// 起案予算単位
            /// </summary>
            public string DRAFT_BUDGET { get; set; }

            /// <summary>
            /// 起案予算単位名称
            /// </summary>
            public string DRAFT_BUDGET_NAME { get; set; }

            /// <summary>
            /// 発注予算単位
            /// </summary>
            public string CONTRACT_BUDGET { get; set; }

            /// <summary>
            /// 発注予算単位名称
            /// </summary>
            public string CONTRACT_BUDGET_NAME { get; set; }

            /// <summary>
            /// 事業計画番号
            /// </summary>
            public string BUSINESS_PLAN_NO { get; set; }

            /// <summary>
            /// 事業計画名称
            /// </summary>
            public string PLAN_NAME { get; set; }

            /// <summary>
            /// 稟議決裁番号
            /// </summary>
            public string APPROVAL_BNO { get; set; }

            /// <summary>
            /// 稟議枝番
            /// </summary>
            public string APPROVAL_NO { get; set; }

            /// <summary>
            /// 稟議決裁名称
            /// </summary>
            public string APPROVAL_NAME { get; set; }

            /// <summary>
            /// 期間開始
            /// </summary>
            public string PERIOD_BEG { get; set; }

            /// <summary>
            /// 期間終了
            /// </summary>
            public string PERIOD_END { get; set; }


            /// <summary>
            /// 更新ID
            /// </summary>
            public string UPDATE_ID { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0503Query()
            {
                this.BUDGET_CHANGED_FLG = 0;
            }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0503Result : GridModel
        {

            #region プロパティ

            /// <summary>
            /// 行キー
            /// </summary>
            public ResultColumn ROWKEY { get; set; }

            /// <summary>
            /// 選択チェックボックス
            /// [CHECKED]
            /// </summary>
            public ResultColumn CHECKED { get; set; }

            /// <summary>
            /// 稟議決裁番号
            /// [L206D.APPROVAL_NO ]
            /// </summary>
            public ResultColumn L206_APPROVAL_NO { get; set; }

            /// <summary>
            /// 稟議枝番
            /// [L206D.APPROVAL_BNO ]
            /// </summary>
            public ResultColumn L206_APPROVAL_BNO { get; set; }

            /// <summary>
            /// 案件名称
            /// [L206D.SUBJECT_NAME ]
            /// </summary>
            public ResultColumn L206_SUBJECT_NAME { get; set; }

            /// <summary>
            /// 発注予算単位 
            /// [L206D.CONTRACT_BUDGET]
            /// </summary>
            public ResultColumn L206_CONTRACT_BUDGET { get; set; }

            /// <summary>
            /// 発注予算単位名称
            /// [L206D.CONTRACT_BUDGET_NAME]
            /// </summary>
            public ResultColumn L206_CONTRACT_BUDGET_NAME { get; set; }

            /// <summary>
            /// 廃止
            /// [OCM1.DEP_CODE]
            /// </summary>
            public ResultColumn L206_DISUSE { get; set; }

            /// <summary>
            /// 稟議決裁金額 [C_L206D.APPROVED_AMT]
            /// </summary>
            public ResultColumn L206_APPROVED_AMT { get; set; }

            /// <summary>
            /// 発注済金額 [C_L206D.ORDERED_AMT]
            /// </summary>
            public ResultColumn L206_ORDERED_AMT { get; set; }

            /// <summary>
            /// 検収済金額 [C_L206D.CHECKED_AMT]
            /// </summary>
            public ResultColumn L206_CHECKED_AMT { get; set; }

            /// <summary>
            /// 期間開始 [C_L205D.PERIOD_BEG]
            /// </summary>
            public ResultColumn L205_PERIOD_BEG { get; set; }

            /// <summary>
            /// 期間終了 [C_L205D.PERIOD_END]
            /// </summary>
            public ResultColumn L205_PERIOD_END { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0503Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
                initResultColumns();
                //リストの列ヘッダータイトルを設定する。
                this.L206_APPROVAL_NO.Title = "稟議決裁番号";
                this.L206_APPROVAL_BNO.Title = "枝番";
                this.L206_SUBJECT_NAME.Title = "案件名称";
                this.L206_CONTRACT_BUDGET.Title = "発注予算単位";
                this.L206_CONTRACT_BUDGET_NAME.Title = "発注予算単位名称";
                this.L206_DISUSE.Title = "有効";
                this.L206_APPROVED_AMT.Title = "稟議決裁金額";
                this.L206_ORDERED_AMT.Title = "発注済金額";
                this.L206_CHECKED_AMT.Title = "検収済金額";
                this.L205_PERIOD_BEG.Title = "期間開始";
                this.L205_PERIOD_END.Title = "期間終了";
                //項目非表示設定
                this.ROWKEY.Visible = false;
                this.CHECKED.Visible = false;
                this.ROWKEY.VisibleForSetUp = false;
                this.CHECKED.VisibleForSetUp = false;
                //列タイプを設定
                this.L205_PERIOD_BEG.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                this.L205_PERIOD_END.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                this.L206_APPROVED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                this.L206_ORDERED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                this.L206_CHECKED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                //列の表示位置を設定
                this.L206_APPROVAL_NO.Align = ResultColumn.ALIGN.CENTER;
                this.L206_APPROVAL_BNO.Align = ResultColumn.ALIGN.CENTER;
                this.L206_SUBJECT_NAME.Align = ResultColumn.ALIGN.LEFT;
                this.L206_CONTRACT_BUDGET.Align = ResultColumn.ALIGN.CENTER;
                this.L206_CONTRACT_BUDGET_NAME.Align = ResultColumn.ALIGN.LEFT;
                this.L206_DISUSE.Align = ResultColumn.ALIGN.CENTER;
                this.L205_PERIOD_BEG.Align = ResultColumn.ALIGN.CENTER;
                this.L205_PERIOD_END.Align = ResultColumn.ALIGN.CENTER;
                this.L206_APPROVED_AMT.Align = ResultColumn.ALIGN.RIGHT;
                this.L206_ORDERED_AMT.Align = ResultColumn.ALIGN.RIGHT;
                this.L206_CHECKED_AMT.Align = ResultColumn.ALIGN.RIGHT;
                //ソートキーの設定
                this.L206_APPROVAL_NO.SorkKey = "L206_APPROVAL_NO";
                this.L206_SUBJECT_NAME.SorkKey = "L206_SUBJECT_NAME";
                this.L206_CONTRACT_BUDGET.SorkKey = "L206_CONTRACT_BUDGET";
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
