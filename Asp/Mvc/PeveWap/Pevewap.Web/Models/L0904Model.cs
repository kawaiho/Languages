using Pevewap.Core.Models;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// 稟議決裁検索画面モデル
    /// </summary>
    public class L0904Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件
        /// </summary>
        public L0904Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0904Result Result { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0904Model()
        {
            this.Query = new L0904Query();
            this.Result = new L0904Result();
            base.HeaderType = Core.Models.BaseModel.HEADER_TYPE.DialogList;
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件・登録項目
        /// </summary>
        public class L0904Query : QueryModel
        {

            #region プロパティ

            /// <summary>
            /// 選択項目：稟議決裁番号
            /// </summary>
            public string O_APPROVAL_NO { get; set; }

            /// <summary>
            /// 選択項目：稟議枝番
            /// </summary>
            public string O_APPROVAL_BNO { get; set; }

            /// <summary>
            /// 遷移先画面ID
            /// </summary>
            public string REDIRECT_SCREEN_ID { get; set; }

            /// <summary>
            /// 遷移元コントロール
            /// </summary>
            public string REDIRECT_SRC { get; set; }

            /// <summary>
            /// 稟議決裁番号
            /// </summary>
            public string APPROVAL_NO { get; set; }

            /// <summary>
            /// 稟議決裁番号検索方法
            /// </summary>
            public string APPROVAL_NO_SRCH_METHOD { get; set; }

            /// <summary>
            /// 稟議枝番
            /// </summary>
            public string APPROVAL_BNO { get; set; }

            /// <summary>
            /// 稟議種別
            /// </summary>
            public string APPROVAL_TYPE { get; set; }

            /// <summary>
            /// 稟議名称
            /// </summary>
            public string APPROVAL_NAME { get; set; }

            /// <summary>
            /// 稟議名称検索方法
            /// </summary>
            public string APPROVAL_NAME_SRCH_METHOD { get; set; }

            /// <summary>
            /// 案件名称
            /// </summary>
            public string SUBJECT_NAME { get; set; }

            /// <summary>
            /// 案件名称検索方法
            /// </summary>
            public string SUBJECT_NAME_SRCH_METHOD { get; set; }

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
            public string PURPOSE_OTHER { get; set; }

            /// <summary>
            /// 投資目的検索方法
            /// </summary>
            public string PURPOSE_OTHER_SRCH_METHOD { get; set; }

            /// <summary>
            /// 期間延長有無
            /// </summary>
            public string EXTEND_FLAG { get; set; }

            /// <summary>
            /// 完了フラグ
            /// </summary>
            public string COMP_FLAG { get; set; }

            /// <summary>
            /// 発注状況 発注なし
            /// </summary>
            public bool CHECKED_FLAG_NO_ORDERED { get; set; }

            /// <summary>
            /// 発注状況 発注あり
            /// </summary>
            public bool CHECKED_FLAG_ORDERED { get; set; }

            /// <summary>
            /// 検収状況 検収なし
            /// </summary>
            public bool CHECKED_FLAG_NO_CHECKED { get; set; }

            /// <summary>
            /// 検収状況 検収あり
            /// </summary>
            public bool CHECKED_FLAG_CHECKED { get; set; }

            /// <summary>
            /// 予算単位（引数受取用）
            /// </summary>
            public string BUDGET_UM { get; set; }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0904Result : GridModel
        {

            #region プロパティ

            /// <summary>
            /// 稟議決裁番号 [C_L206D.APPROVAL_NO]
            /// </summary>
            public ResultColumn L206_APPROVAL_NO { get; set; }

            /// <summary>
            /// 稟議枝番 [C_L206D.APPROVAL_BNO]
            /// </summary>
            public ResultColumn L206_APPROVAL_BNO { get; set; }

            /// <summary>
            /// 稟議種別 [C_L205D.APPROVAL_TYPE]
            /// </summary>
            public ResultColumn L205_APPROVAL_TYPE { get; set; }

            /// <summary>
            /// 稟議種別名称 [C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn A120_APPROVAL_TYPE_NAME { get; set; }

            /// <summary>
            /// 案件名称 [C_L206D.SUBJECT_NAME]
            /// </summary>
            public ResultColumn L206_SUBJECT_NAME { get; set; }

            /// <summary>
            /// 発注予算単位 [C_L206D.CONTRACT_BUDGET]
            /// </summary>
            public ResultColumn L206_CONTRACT_BUDGET { get; set; }

            /// <summary>
            /// 費目 [C_L205D.APPROVAL_ITEM]
            /// </summary>
            public ResultColumn L205_APPROVAL_ITEM { get; set; }

            /// <summary>
            /// 費目名称 [C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn A120_APPROVAL_ITEM_NAME { get; set; }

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

            /// <summary>
            /// 投資目的大分類 [C_A120D_12.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn A120_PURPOSE_L_CLASS_NAME { get; set; }

            /// <summary>
            /// 投資目的小分類 [C_A120D_13.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn A120_PURPOSE_S_CLASS_NAME { get; set; }

            /// <summary>
            /// 投資目的その他 [C_L205D.PURPOSE_NOTE]
            /// </summary>
            public ResultColumn L205_PURPOSE_NOTE { get; set; }

            /// <summary>
            /// 前年度稟議発注済合計 [C_L206D.PREV_ORDERED_SUM]
            /// </summary>
            public ResultColumn L206_PREV_ORDERED_SUM { get; set; }

            /// <summary>
            /// 当年度稟議発注済合計 [C_L206D.CURR_ORDERED_SUM]
            /// </summary>
            public ResultColumn L206_CURR_ORDERED_SUM { get; set; }

            /// <summary>
            /// 翌年度稟議発注済合計 [C_L206D.NEXT_ORDERED_SUM]
            /// </summary>
            public ResultColumn L206_NEXT_ORDERED_SUM { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0904Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
                //カラムリストを初期化
                initResultColumns();
                //リストの列ヘッダータイトルを設定する。
                this.L206_APPROVAL_NO.Title = "稟議決裁番号";
                this.L206_APPROVAL_BNO.Title = "稟議枝番";
                this.L205_APPROVAL_TYPE.Title = "稟議種別";
                this.A120_APPROVAL_TYPE_NAME.Title = "稟議種別";//名称
                this.L206_SUBJECT_NAME.Title = "案件名称";
                this.L206_CONTRACT_BUDGET.Title = "発注予算単位";
                this.L205_APPROVAL_ITEM.Title = "費目";
                this.A120_APPROVAL_ITEM_NAME.Title = "費目";//名称
                this.L206_APPROVED_AMT.Title = "稟議決裁金額";
                this.L206_ORDERED_AMT.Title = "発注済金額";
                this.L206_CHECKED_AMT.Title = "検収済金額";
                this.L205_PERIOD_BEG.Title = "期間開始";
                this.L205_PERIOD_END.Title = "期間終了";
                this.A120_PURPOSE_L_CLASS_NAME.Title = "投資目的大分類";
                this.A120_PURPOSE_S_CLASS_NAME.Title = "投資目的小分類";
                this.L205_PURPOSE_NOTE.Title = "投資目的その他";
                this.L206_PREV_ORDERED_SUM.Title = "前年度稟議発注済合計";
                this.L206_CURR_ORDERED_SUM.Title = "当年度稟議発注済合計";
                this.L206_NEXT_ORDERED_SUM.Title = "翌年度稟議発注済合計";
                //非表示設定
                this.L205_APPROVAL_TYPE.Visible = false;
                this.L205_APPROVAL_ITEM.Visible = false;
                //項目選択対象外
                this.L205_APPROVAL_TYPE.VisibleForSetUp = false;
                this.L205_APPROVAL_ITEM.VisibleForSetUp = false;
                //列タイプを設定
                L206_APPROVED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                L206_ORDERED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                L206_CHECKED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                L206_PREV_ORDERED_SUM.Type = ResultColumn.TYPE.CURRENCY;
                L206_CURR_ORDERED_SUM.Type = ResultColumn.TYPE.CURRENCY;
                L206_NEXT_ORDERED_SUM.Type = ResultColumn.TYPE.CURRENCY;
                L205_PERIOD_BEG.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                L205_PERIOD_END.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                //テキスト位置の設定
                this.L206_APPROVAL_NO.Align = ResultColumn.ALIGN.CENTER;
                this.L206_APPROVAL_BNO.Align = ResultColumn.ALIGN.CENTER;
                this.L206_CONTRACT_BUDGET.Align = ResultColumn.ALIGN.CENTER;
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
                // ※プロパティの定義したResultColumnをリスト化する。
                //明示的に配列順序を設定する場合は独自のリストを返却してください。
                return base.GetColumnList();
            }

            #endregion

        }

        #endregion

    }
}