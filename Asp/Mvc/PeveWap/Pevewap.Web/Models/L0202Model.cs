using Pevewap.Core.Const;
using Pevewap.Core.Models;
using System;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// L0202Model
    /// </summary>
    public class L0202Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件
        /// </summary>
        public L0202Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0202Result Result { get; set; }

        /// <summary>
        /// 選択（チェックボックス）
        /// </summary>
        public List<string> SelectedKeys { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0202Model()
        {
            this.Query = new L0202Query();
            this.Result = new L0202Result();
            this.SelectedKeys = new List<string>();
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件
        /// </summary>
        public class L0202Query : QueryModel
        {

            #region プロパティ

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
            /// 遷移先画面ID
            /// </summary>
            public string REDIRECT_SCREEN_ID { get; set; }

            /// <summary>
            /// 遷移元コントロール
            /// </summary>
            public string REDIRECT_SRC { get; set; }

            /// <summary>
            /// リンクの値
            /// </summary>
            public string LINK_VALUE { get; set; }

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
            public string APPROVAL_NO { get; set; }

            /// <summary>
            /// 稟議決裁名称
            /// </summary>
            public string APPROVAL_NAME { get; set; }

            /// <summary>
            /// 稟議種別
            /// </summary>
            public string APPROVAL_TYPE { get; set; }

            /// <summary>
            /// 稟議種別名称
            /// </summary>
            public string DIV_DTL_NO_NAME { get; set; }

            /// <summary>
            /// 期間開始
            /// </summary>
            public string PERIOD_BEG { get; set; }

            /// <summary>
            /// 期間終了
            /// </summary>
            public string PERIOD_END { get; set; }

            /// <summary>
            /// 費目
            /// </summary>
            public string APPROVAL_ITEM { get; set; }

            /// <summary>
            /// 投資目的大分類
            /// </summary>
            public string PURPOSE_L_CLASS { get; set; }

            /// <summary>
            /// 投資目的小分類
            /// </summary>
            public string PURPOSE_S_CLASS { get; set; }

            /// <summary>
            /// 投資目的その他
            /// </summary>
            public string PURPOSE_NOTE { get; set; }

            /// <summary>
            /// 期間延長有無
            /// </summary>
            public string EXTEND_FLAG { get; set; }

            /// <summary>
            /// 完了フラグ
            /// </summary>
            public string COMP_FLAG { get; set; }

            /// <summary>
            /// 投資目的検索方法
            /// </summary>
            public string PURPOSE_SRCH_METHOD { get; set; }

            /// <summary>
            /// 参照権限
            /// </summary>
            public bool RefAuth { get; set; }
            /// <summary>
            /// 参照可能予算単位
            /// </summary>
            public string[] RefBudget { get; set; }
            /// <summary>
            /// 参照可能発注予算単位
            /// </summary>
            public string[] RefIssueBudget { get; set; }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0202Result : GridModel
        {

            #region プロパティ

            /// <summary>
            /// 稟議決裁金額のリンク
            /// </summary>
            public ResultColumn L205_APPROVED_AMT_LINK { get; set; }

            /// <summary>
            /// 稟議決裁番号 [C_L205D.APPROVAL_NO]
            /// </summary>
            public ResultColumn L205_APPROVAL_NO { get; set; }

            /// <summary>
            /// 稟議種別 [C_L205D.APPROVAL_TYPE]
            /// </summary>
            public ResultColumn L205_APPROVAL_TYPE { get; set; }

            /// <summary>
            /// 稟議種別名称 [C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn A120_APPROVAL_TYPE_NAME { get; set; }

            /// <summary>
            /// 稟議名称 [C_L205D.APPROVAL_NAME]
            /// </summary>
            public ResultColumn L205_APPROVAL_NAME { get; set; }

            /// <summary>
            /// 起案予算単位 [C_L205D.DRAFT_BUDGET]
            /// </summary>
            public ResultColumn L205_DRAFT_BUDGET { get; set; }

            /// <summary>
            /// 費目 [C_L205D.APPROVAL_ITEM]
            /// </summary>
            public ResultColumn L205_APPROVAL_ITEM { get; set; }

            /// <summary>
            /// 費目名称 [C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn A120_APPROVAL_ITEM_NAME { get; set; }

            /// <summary>
            /// 稟議決裁金額 [C_L205D.APPROVED_AMT]
            /// </summary>
            public ResultColumn L205_APPROVED_AMT { get; set; }

            /// <summary>
            /// 発注済金額 [C_L205D.ORDERED_AMT]
            /// </summary>
            public ResultColumn L205_ORDERED_AMT { get; set; }

            /// <summary>
            /// 検収済金額 [C_L205D.CHECKED_AMT]
            /// </summary>
            public ResultColumn L205_CHECKED_AMT { get; set; }

            /// <summary>
            /// 期間開始 [C_L205D.PERIOD_BEG]
            /// </summary>
            public ResultColumn L205_PERIOD_BEG { get; set; }

            /// <summary>
            /// 期間終了 [C_L205D.PERIOD_END]
            /// </summary>
            public ResultColumn L205_PERIOD_END { get; set; }

            /// <summary>
            /// 期間延長フラグ [C_L205D.EXTEND_FLAG]
            /// </summary>
            public ResultColumn L205_EXTEND_FLAG { get; set; }

            /// <summary>
            /// 期間延長フラグ名称 [C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn A120_EXTEND_FLAG_NAME { get; set; }

            /// <summary>
            /// 起案日 [C_L205D.DRAFTED_DATE]
            /// </summary>
            public ResultColumn L205_DRAFTED_DATE { get; set; }

            /// <summary>
            /// 決裁日 [C_L205D.APPROVAL_DATE]
            /// </summary>
            public ResultColumn L205_APPROVAL_DATE { get; set; }

            /// <summary>
            /// 事業計画番号 [C_L205D.BUSINESS_PLAN_NO]
            /// </summary>
            public ResultColumn L205_BUSINESS_PLAN_NO { get; set; }

            /// <summary>
            /// 担当者 [C_L205D.REPRESENTATIVE_USER_NAME]
            /// </summary>
            public ResultColumn L205_REPRESENTATIVE_USER_NAME { get; set; }

            /// <summary>
            /// 投資目的大分類 [C_L205D.PURPOSE_L_CLASS]
            /// </summary>
            public ResultColumn L205_PURPOSE_L_CLASS { get; set; }

            /// <summary>
            /// 投資目的大分類名称 [C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn A120_PURPOSE_L_CLASS_NAME { get; set; }

            /// <summary>
            /// 投資目的小分類 [C_L205D.PURPOSE_S_CLASS]
            /// </summary>
            public ResultColumn L205_PURPOSE_S_CLASS { get; set; }

            /// <summary>
            /// 投資目的小分類名称 [C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn A120_PURPOSE_S_CLASS_NAME { get; set; }

            /// <summary>
            /// 投資目的その他 [C_L205D.PURPOSE_NOTE]
            /// </summary>
            public ResultColumn L205_PURPOSE_NOTE { get; set; }

            /// <summary>
            /// 備考 [C_L205D.REMARKS]
            /// </summary>
            public ResultColumn L205_REMARKS { get; set; }

            /// <summary>
            /// 完了フラグ [C_L205D.COMP_FLAG]
            /// </summary>
            public ResultColumn L205_COMP_FLAG { get; set; }

            /// <summary>
            /// 完了フラグ名称 [C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn A120_COMP_FLAG_NAME { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0202Result()
            {
                // データテーブルを初期化
                Table = new DataTable();
                initResultColumns();
                // リストの列ヘッダータイトルを設定する。
                this.L205_APPROVAL_NO.Title = "稟議決裁番号";
                this.L205_APPROVAL_TYPE.Title = "稟議種別";
                this.A120_APPROVAL_TYPE_NAME.Title = "稟議種別"; // 名称
                this.L205_APPROVAL_NAME.Title = "稟議名称";
                this.L205_DRAFT_BUDGET.Title = "起案予算単位";
                this.L205_APPROVAL_ITEM.Title = "費目";
                this.A120_APPROVAL_ITEM_NAME.Title = "費目"; // 名称
                this.L205_APPROVED_AMT.Title = "稟議決裁金額";
                this.L205_ORDERED_AMT.Title = "発注済金額";
                this.L205_CHECKED_AMT.Title = "検収済金額";
                this.L205_PERIOD_BEG.Title = "期間開始";
                this.L205_PERIOD_END.Title = "期間終了";
                this.L205_EXTEND_FLAG.Title = "期間延長";
                this.A120_EXTEND_FLAG_NAME.Title = "期間延長"; // 名称
                this.L205_DRAFTED_DATE.Title = "起案日";
                this.L205_APPROVAL_DATE.Title = "決裁日";
                this.L205_BUSINESS_PLAN_NO.Title = "事業計画番号";
                this.L205_REPRESENTATIVE_USER_NAME.Title = "担当者";
                this.L205_PURPOSE_L_CLASS.Title = "投資目的大分類";
                this.A120_PURPOSE_L_CLASS_NAME.Title = "投資目的大分類"; // 名称
                this.L205_PURPOSE_S_CLASS.Title = "投資目的小分類";
                this.A120_PURPOSE_S_CLASS_NAME.Title = "投資目的小分類"; // 名称
                this.L205_PURPOSE_NOTE.Title = "投資目的その他";
                this.L205_REMARKS.Title = "備考";
                this.L205_COMP_FLAG.Title = "完了フラグ";
                this.A120_COMP_FLAG_NAME.Title = "完了フラグ"; // 名称
                //非表示設定
                this.L205_APPROVAL_ITEM.Visible = false;
                this.L205_APPROVAL_TYPE.Visible = false;
                this.L205_EXTEND_FLAG.Visible = false;
                this.L205_PURPOSE_L_CLASS.Visible = false;
                this.L205_PURPOSE_S_CLASS.Visible = false;
                this.L205_COMP_FLAG.Visible = false;
                this.L205_APPROVED_AMT_LINK.Visible = false;
                //項目選択対象外
                this.L205_APPROVAL_ITEM.VisibleForSetUp = false;
                this.L205_APPROVAL_TYPE.VisibleForSetUp = false;
                this.L205_EXTEND_FLAG.VisibleForSetUp = false;
                this.L205_PURPOSE_L_CLASS.VisibleForSetUp = false;
                this.L205_PURPOSE_S_CLASS.VisibleForSetUp = false;
                this.L205_COMP_FLAG.VisibleForSetUp = false;
                this.L205_APPROVED_AMT_LINK.VisibleForSetUp = false;
                //列タイプを設定
                L205_APPROVED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                L205_ORDERED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                L205_CHECKED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                L205_PERIOD_BEG.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                L205_PERIOD_END.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                L205_DRAFTED_DATE.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                L205_APPROVAL_DATE.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                //テキスト位置の設定
                this.L205_APPROVAL_NO.Align = ResultColumn.ALIGN.CENTER;
                this.A120_APPROVAL_TYPE_NAME.Align = ResultColumn.ALIGN.CENTER;
                this.L205_DRAFT_BUDGET.Align = ResultColumn.ALIGN.CENTER;
                this.L205_PERIOD_BEG.Align = ResultColumn.ALIGN.CENTER;
                this.L205_PERIOD_END.Align = ResultColumn.ALIGN.CENTER;
                this.L205_DRAFTED_DATE.Align = ResultColumn.ALIGN.CENTER;
                this.L205_APPROVAL_DATE.Align = ResultColumn.ALIGN.CENTER;
                this.L205_BUSINESS_PLAN_NO.Align = ResultColumn.ALIGN.CENTER;
                //ソートキーの設定
                this.L205_APPROVAL_NO.SorkKey = "L205_APPROVAL_NO";
                //リンクキーの設定
                this.L205_APPROVAL_NO.LinkKey = this.L205_APPROVAL_NO.Name;
                this.L205_APPROVED_AMT.LinkKey = this.L205_APPROVED_AMT_LINK.Name;
                this.L205_BUSINESS_PLAN_NO.LinkKey = this.L205_BUSINESS_PLAN_NO.Name;
            }

            /// <summary>
            /// カラムモデルをリストで返却する
            /// </summary>
            /// <returns></returns>
            public override List<ResultColumn> GetColumnList()
            {
                // ※プロパティの定義したResultColumnをリスト化する。
                //明示的に配列順序を設定する場合は独自のリストを返却してください。
                return base.GetColumnList();
            }

            #endregion

        }

        #endregion

    }
}
