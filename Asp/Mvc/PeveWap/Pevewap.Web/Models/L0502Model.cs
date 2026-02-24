using Pevewap.Core.Const;
using Pevewap.Core.Models;
using System;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// L0502Model
    /// </summary>
    public class L0502Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件
        /// </summary>
        public L0502Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0502Result Result { get; set; }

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
        public L0502Model()
        {
            this.Query = new L0502Query();
            this.Result = new L0502Result();
            this.SelectedKeys = new List<string>();
            base.HeaderType = Core.Models.BaseModel.HEADER_TYPE.Default;
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件
        /// </summary>
        public class L0502Query : QueryModel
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
            /// 変更後の予算単位 
            /// </summary>
            public string BUDGET_UM_CHANGED { get; set; }

            /// <summary>
            /// 変更後の予算単位名称
            /// </summary>
            public string BUDGET_NAME_CHANGED { get; set; }

            /// <summary>
            /// 期間終了
            /// </summary>
            public string PERIOD_END { get; set; }

            /// <summary>
            /// 事業計画番号
            /// </summary>
            public string BUSINESS_PLAN_NO { get; set; }

            /// <summary>
            /// 計画名称
            /// </summary>
            public string PLAN_NAME { get; set; }

            /// <summary>
            /// 予算単位
            /// </summary>
            public string BUDGET_UM { get; set; }

            /// <summary>
            /// 予算単位名称
            /// </summary>
            public string BUDGET_NAME { get; set; }

            /// <summary>
            /// 予算種別
            /// </summary>
            public string BUDGET_TYPE { get; set; }

            /// <summary>
            /// プロジェクトコード
            /// </summary>
            public string PROJECT_CODE { get; set; }

            /// <summary>
            /// プロジェクト種別
            /// </summary>
            public string PROJECT_KB { get; set; }

            /// <summary>
            /// ステータス
            /// </summary>
            public string STATUS { get; set; }

            /// <summary>
            /// 更新ID
            /// </summary>
            public string UPDATE_ID { get; set; }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0502Result : GridModel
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
            /// 事業計画番号
            /// [C_L201D.BUSINESS_PLAN_NO]
            /// </summary>
            public ResultColumn L201_BUSINESS_PLAN_NO { get; set; }

            /// <summary>
            /// 計画名称
            /// [C_L201D.PLAN_NAME]
            /// </summary>
            public ResultColumn L201_PLAN_NAME { get; set; }

            /// <summary>
            /// 予算単位
            /// [C_L201D.BUDGET]
            /// </summary>
            public ResultColumn L201_BUDGET { get; set; }

            /// <summary>
            /// 予算単位名称
            /// [C_L201D.BUDGET_NAME]
            /// </summary>
            public ResultColumn L201_BUDGET_NAME { get; set; }

            /// <summary>
            /// 廃止
            /// [C_L201D.DEP_CODE]
            /// </summary>
            public ResultColumn L201_DISUSE { get; set; }

            /// <summary>
            /// ﾌﾟﾛｼﾞｪｸﾄｺｰﾄﾞ
            /// [C_L201D.PROJECT_CODE]
            /// </summary>
            public ResultColumn L201_PROJECT_CODE { get; set; }

            /// <summary>
            /// 事業計画種別
            /// [C_L201D.BUSINESS_PLAN_TYPE]
            /// </summary>
            public ResultColumn L201_BUSINESS_PLAN_TYPE { get; set; }

            /// <summary>
            /// 事業計画種別名称
            /// [A120_BUSINESS_PLAN_TYPE_NAME -> A120D2.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn A120_BUSINESS_PLAN_TYPE_NAME { get; set; }

            /// <summary>
            /// 開始
            /// [C_L201D.PERIOD_BEG]
            /// </summary>
            public ResultColumn L201_PERIOD_BEG { get; set; }

            /// <summary>
            /// 終了
            /// [C_L201D.PERIOD_END]
            /// </summary>
            public ResultColumn L201_PERIOD_END { get; set; }

            /// <summary>
            /// ステータス
            /// [C_L201D.STATUS -> C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn L201_STATUS { get; set; }

            /// <summary>
            /// ステータス名
            /// [C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn A120_STATUS_NAME { get; set; }

            /// <summary>
            /// 事業計画金額総合計
            /// [L202D.BUSINESS_PLAN_SUM]
            /// </summary>
            public ResultColumn L202_BUSINESS_PLAN_SUM { get; set; }

            /// <summary>
            /// 稟議決裁金額総合計
            /// [L203D.APPROVED_SUM]
            /// </summary>
            public ResultColumn L203_APPROVED_SUM { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0502Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
                initResultColumns();
                //リストの列ヘッダータイトルを設定する。
                this.L201_BUSINESS_PLAN_NO.Title = "事業計画番号";
                this.L201_PLAN_NAME.Title = "計画名称";
                this.L201_BUDGET.Title = "予算単位";
                this.L201_BUDGET_NAME.Title = "予算単位名称";
                this.L201_DISUSE.Title = "有効";
                this.L201_PROJECT_CODE.Title = "ﾌﾟﾛｼﾞｪｸﾄｺｰﾄﾞ";
                this.L201_BUSINESS_PLAN_TYPE.Title = "種別";
                this.A120_BUSINESS_PLAN_TYPE_NAME.Title = "種別";
                this.L201_PERIOD_BEG.Title = "開始";
                this.L201_PERIOD_END.Title = "終了";
                this.A120_STATUS_NAME.Title = "ステータス";
                this.L202_BUSINESS_PLAN_SUM.Title = "事業計画金額総合計";
                this.L203_APPROVED_SUM.Title = "稟議決裁金額総合計";
                //項目非表示設定
                this.ROWKEY.Visible = false;
                this.CHECKED.Visible = false;
                this.L201_BUSINESS_PLAN_TYPE.Visible = false;
                this.L201_STATUS.Visible = false;
                this.ROWKEY.VisibleForSetUp = false;
                this.CHECKED.VisibleForSetUp = false;
                this.L201_BUSINESS_PLAN_TYPE.VisibleForSetUp = false;
                this.L201_STATUS.VisibleForSetUp = false;
                //列タイプを設定
                this.L201_PERIOD_BEG.Type = ResultColumn.TYPE.YEAR_MONTH;
                this.L201_PERIOD_END.Type = ResultColumn.TYPE.YEAR_MONTH;
                this.L202_BUSINESS_PLAN_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.L203_APPROVED_SUM.Type = ResultColumn.TYPE.CURRENCY;
                //列の表示位置を設定
                this.L201_BUSINESS_PLAN_NO.Align = ResultColumn.ALIGN.CENTER;
                this.L201_PLAN_NAME.Align = ResultColumn.ALIGN.LEFT;
                this.L201_BUDGET.Align = ResultColumn.ALIGN.CENTER;
                this.L201_BUDGET_NAME.Align = ResultColumn.ALIGN.LEFT;
                this.L201_DISUSE.Align = ResultColumn.ALIGN.CENTER;
                this.L201_PROJECT_CODE.Align = ResultColumn.ALIGN.CENTER;
                this.L201_BUSINESS_PLAN_TYPE.Align = ResultColumn.ALIGN.CENTER;
                this.A120_BUSINESS_PLAN_TYPE_NAME.Align = ResultColumn.ALIGN.CENTER;
                this.L201_PERIOD_BEG.Align = ResultColumn.ALIGN.CENTER;
                this.L201_PERIOD_END.Align = ResultColumn.ALIGN.CENTER;
                this.L202_BUSINESS_PLAN_SUM.Align = ResultColumn.ALIGN.RIGHT;
                this.L203_APPROVED_SUM.Align = ResultColumn.ALIGN.RIGHT;
                //ソートキーの設定
                this.L201_BUSINESS_PLAN_NO.SorkKey = "L201_BUSINESS_PLAN_NO";
                this.L201_PLAN_NAME.SorkKey = "L201_PLAN_NAME";
                this.L201_BUDGET.SorkKey = "L201_BUDGET";
                this.ROWKEY.VisibleForSetUp = false;
                this.CHECKED.VisibleForSetUp = false;
                this.L201_STATUS.VisibleForSetUp = false;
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
