using Pevewap.Core.Const;
using Pevewap.Core.Models;
using System;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// L0204Model
    /// </summary>
    public class L0204Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件
        /// </summary>
        public L0204Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0204Result Result { get; set; }

        /// <summary>
        /// 選択（チェックボックス）
        /// </summary>
        public List<string> SelectedKeys { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0204Model()
        {
            this.Query = new L0204Query();
            this.Result = new L0204Result();
            this.SelectedKeys = new List<string>();
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件
        /// </summary>
        public class L0204Query : QueryModel
        {

            #region プロパティ

            /// <summary>
            /// 検索画面処理対象項目
            /// </summary>
            public string TARGET { get; set; }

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
            /// 稟議枝番
            /// </summary>
            public string APPROVAL_BNO { get; set; }

            /// <summary>
            /// 稟議決裁名称
            /// </summary>
            public string SUBJECT_NAME { get; set; }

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
        public class L0204Result : GridModel
        {

            #region プロパティ

            /// <summary>
            /// リンクの値
            /// </summary>
            public ResultColumn L206_ORDERED_AMT_LINK { get; set; }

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
            /// 期間延長有無フラグ [C_L205D.EXTEND_FLAG]
            /// </summary>
            public ResultColumn L205_EXTEND_FLAG { get; set; }

            /// <summary>
            /// 期間延長有無フラグ名称 [C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn A120_EXTEND_FLAG_NAME { get; set; }

            /// <summary>
            /// 完了フラグ [C_L205D.COMP_FLAG]
            /// </summary>
            public ResultColumn L205_COMP_FLAG { get; set; }

            /// <summary>
            /// 完了フラグ名称 [C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn A120_COMP_FLAG_NAME { get; set; }

            /// <summary>
            /// 前年度稟議発注済合計 [C_L206D.PREV_ORDERED_SUM]
            /// </summary>
            public ResultColumn L206_PREV_ORDERED_SUM { get; set; }

            /// <summary>
            /// 前年度発注済金額4月 [C_L206D.PREV_ORDERED_04M]
            /// </summary>
            public ResultColumn L206_PREV_ORDERED_04M { get; set; }

            /// <summary>
            /// 前年度発注済金額5月 [C_L206D.PREV_ORDERED_05M]
            /// </summary>
            public ResultColumn L206_PREV_ORDERED_05M { get; set; }

            /// <summary>
            /// 前年度発注済金額6月 [C_L206D.PREV_ORDERED_06M]
            /// </summary>
            public ResultColumn L206_PREV_ORDERED_06M { get; set; }

            /// <summary>
            /// 前年度発注済金額7月 [C_L206D.PREV_ORDERED_07M]
            /// </summary>
            public ResultColumn L206_PREV_ORDERED_07M { get; set; }

            /// <summary>
            /// 前年度発注済金額8月 [C_L206D.PREV_ORDERED_08M]
            /// </summary>
            public ResultColumn L206_PREV_ORDERED_08M { get; set; }

            /// <summary>
            /// 前年度発注済金額9月 [C_L206D.PREV_ORDERED_09M]
            /// </summary>
            public ResultColumn L206_PREV_ORDERED_09M { get; set; }

            /// <summary>
            /// 前年度発注済金額10月 [C_L206D.PREV_ORDERED_10M]
            /// </summary>
            public ResultColumn L206_PREV_ORDERED_10M { get; set; }

            /// <summary>
            /// 前年度発注済金額11月 [C_L206D.PREV_ORDERED_11M]
            /// </summary>
            public ResultColumn L206_PREV_ORDERED_11M { get; set; }

            /// <summary>
            /// 前年度発注済金額12月 [C_L206D.PREV_ORDERED_12M]
            /// </summary>
            public ResultColumn L206_PREV_ORDERED_12M { get; set; }

            /// <summary>
            /// 前年度発注済金額1月 [C_L206D.PREV_ORDERED_13M]
            /// </summary>
            public ResultColumn L206_PREV_ORDERED_13M { get; set; }

            /// <summary>
            /// 前年度発注済金額2月 [C_L206D.PREV_ORDERED_14M]
            /// </summary>
            public ResultColumn L206_PREV_ORDERED_14M { get; set; }

            /// <summary>
            /// 前年度発注済金額3月 [C_L206D.PREV_ORDERED_15M]
            /// </summary>
            public ResultColumn L206_PREV_ORDERED_15M { get; set; }

            /// <summary>
            /// 当年度稟議発注済合計 [C_L206D.CURR_ORDERED_SUM]
            /// </summary>
            public ResultColumn L206_CURR_ORDERED_SUM { get; set; }

            /// <summary>
            /// 当年度発注済金額4月 [C_L206D.CURR_ORDERED_04M]
            /// </summary>
            public ResultColumn L206_CURR_ORDERED_04M { get; set; }

            /// <summary>
            /// 当年度発注済金額5月 [C_L206D.CURR_ORDERED_05M]
            /// </summary>
            public ResultColumn L206_CURR_ORDERED_05M { get; set; }

            /// <summary>
            /// 当年度発注済金額6月 [C_L206D.CURR_ORDERED_06M]
            /// </summary>
            public ResultColumn L206_CURR_ORDERED_06M { get; set; }

            /// <summary>
            /// 当年度発注済金額7月 [C_L206D.CURR_ORDERED_07M]
            /// </summary>
            public ResultColumn L206_CURR_ORDERED_07M { get; set; }

            /// <summary>
            /// 当年度発注済金額8月 [C_L206D.CURR_ORDERED_08M]
            /// </summary>
            public ResultColumn L206_CURR_ORDERED_08M { get; set; }

            /// <summary>
            /// 当年度発注済金額9月 [C_L206D.CURR_ORDERED_09M]
            /// </summary>
            public ResultColumn L206_CURR_ORDERED_09M { get; set; }

            /// <summary>
            /// 当年度発注済金額10月 [C_L206D.CURR_ORDERED_10M]
            /// </summary>
            public ResultColumn L206_CURR_ORDERED_10M { get; set; }

            /// <summary>
            /// 当年度発注済金額11月 [C_L206D.CURR_ORDERED_11M]
            /// </summary>
            public ResultColumn L206_CURR_ORDERED_11M { get; set; }

            /// <summary>
            /// 当年度発注済金額12月 [C_L206D.CURR_ORDERED_12M]
            /// </summary>
            public ResultColumn L206_CURR_ORDERED_12M { get; set; }

            /// <summary>
            /// 当年度発注済金額1月 [C_L206D.CURR_ORDERED_13M]
            /// </summary>
            public ResultColumn L206_CURR_ORDERED_13M { get; set; }

            /// <summary>
            /// 当年度発注済金額2月 [C_L206D.CURR_ORDERED_14M]
            /// </summary>
            public ResultColumn L206_CURR_ORDERED_14M { get; set; }

            /// <summary>
            /// 当年度発注済金額3月 [C_L206D.CURR_ORDERED_15M]
            /// </summary>
            public ResultColumn L206_CURR_ORDERED_15M { get; set; }

            /// <summary>
            /// 翌年度稟議発注済合計 [C_L206D.NEXT_ORDERED_SUM]
            /// </summary>
            public ResultColumn L206_NEXT_ORDERED_SUM { get; set; }

            /// <summary>
            /// 翌年度発注済金額4月 [C_L206D.NEXT_ORDERED_04M]
            /// </summary>
            public ResultColumn L206_NEXT_ORDERED_04M { get; set; }

            /// <summary>
            /// 翌年度発注済金額5月 [C_L206D.NEXT_ORDERED_05M]
            /// </summary>
            public ResultColumn L206_NEXT_ORDERED_05M { get; set; }

            /// <summary>
            /// 翌年度発注済金額6月 [C_L206D.NEXT_ORDERED_06M]
            /// </summary>
            public ResultColumn L206_NEXT_ORDERED_06M { get; set; }

            /// <summary>
            /// 翌年度発注済金額7月 [C_L206D.NEXT_ORDERED_07M]
            /// </summary>
            public ResultColumn L206_NEXT_ORDERED_07M { get; set; }

            /// <summary>
            /// 翌年度発注済金額8月 [C_L206D.NEXT_ORDERED_08M]
            /// </summary>
            public ResultColumn L206_NEXT_ORDERED_08M { get; set; }

            /// <summary>
            /// 翌年度発注済金額9月 [C_L206D.NEXT_ORDERED_09M]
            /// </summary>
            public ResultColumn L206_NEXT_ORDERED_09M { get; set; }

            /// <summary>
            /// 翌年度発注済金額10月 [C_L206D.NEXT_ORDERED_10M]
            /// </summary>
            public ResultColumn L206_NEXT_ORDERED_10M { get; set; }

            /// <summary>
            /// 翌年度発注済金額11月 [C_L206D.NEXT_ORDERED_11M]
            /// </summary>
            public ResultColumn L206_NEXT_ORDERED_11M { get; set; }

            /// <summary>
            /// 翌年度発注済金額12月 [C_L206D.NEXT_ORDERED_12M]
            /// </summary>
            public ResultColumn L206_NEXT_ORDERED_12M { get; set; }

            /// <summary>
            /// 翌年度発注済金額1月 [C_L206D.NEXT_ORDERED_13M]
            /// </summary>
            public ResultColumn L206_NEXT_ORDERED_13M { get; set; }

            /// <summary>
            /// 翌年度発注済金額2月 [C_L206D.NEXT_ORDERED_14M]
            /// </summary>
            public ResultColumn L206_NEXT_ORDERED_14M { get; set; }

            /// <summary>
            /// 翌年度発注済金額3月 [C_L206D.NEXT_ORDERED_15M]
            /// </summary>
            public ResultColumn L206_NEXT_ORDERED_15M { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0204Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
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
                this.L205_EXTEND_FLAG.Title = "期間延長有無";
                this.A120_EXTEND_FLAG_NAME.Title = "期間延長有無";//名称
                this.L205_COMP_FLAG.Title = "完了フラグ";
                this.A120_COMP_FLAG_NAME.Title = "完了フラグ";//名称
                this.L206_PREV_ORDERED_SUM.Title = "前年度発注済合計";
                this.L206_PREV_ORDERED_04M.Title = "前年度発注済金額4月";
                this.L206_PREV_ORDERED_05M.Title = "前年度発注済金額5月";
                this.L206_PREV_ORDERED_06M.Title = "前年度発注済金額6月";
                this.L206_PREV_ORDERED_07M.Title = "前年度発注済金額7月";
                this.L206_PREV_ORDERED_08M.Title = "前年度発注済金額8月";
                this.L206_PREV_ORDERED_09M.Title = "前年度発注済金額9月";
                this.L206_PREV_ORDERED_10M.Title = "前年度発注済金額10月";
                this.L206_PREV_ORDERED_11M.Title = "前年度発注済金額11月";
                this.L206_PREV_ORDERED_12M.Title = "前年度発注済金額12月";
                this.L206_PREV_ORDERED_13M.Title = "前年度発注済金額1月";
                this.L206_PREV_ORDERED_14M.Title = "前年度発注済金額2月";
                this.L206_PREV_ORDERED_15M.Title = "前年度発注済金額3月";
                this.L206_CURR_ORDERED_SUM.Title = "当年度発注済合計";
                this.L206_CURR_ORDERED_04M.Title = "当年度発注済金額4月";
                this.L206_CURR_ORDERED_05M.Title = "当年度発注済金額5月";
                this.L206_CURR_ORDERED_06M.Title = "当年度発注済金額6月";
                this.L206_CURR_ORDERED_07M.Title = "当年度発注済金額7月";
                this.L206_CURR_ORDERED_08M.Title = "当年度発注済金額8月";
                this.L206_CURR_ORDERED_09M.Title = "当年度発注済金額9月";
                this.L206_CURR_ORDERED_10M.Title = "当年度発注済金額10月";
                this.L206_CURR_ORDERED_11M.Title = "当年度発注済金額11月";
                this.L206_CURR_ORDERED_12M.Title = "当年度発注済金額12月";
                this.L206_CURR_ORDERED_13M.Title = "当年度発注済金額1月";
                this.L206_CURR_ORDERED_14M.Title = "当年度発注済金額2月";
                this.L206_CURR_ORDERED_15M.Title = "当年度発注済金額3月";
                this.L206_NEXT_ORDERED_SUM.Title = "翌年度発注済合計";
                this.L206_NEXT_ORDERED_04M.Title = "翌年度発注済金額4月";
                this.L206_NEXT_ORDERED_05M.Title = "翌年度発注済金額5月";
                this.L206_NEXT_ORDERED_06M.Title = "翌年度発注済金額6月";
                this.L206_NEXT_ORDERED_07M.Title = "翌年度発注済金額7月";
                this.L206_NEXT_ORDERED_08M.Title = "翌年度発注済金額8月";
                this.L206_NEXT_ORDERED_09M.Title = "翌年度発注済金額9月";
                this.L206_NEXT_ORDERED_10M.Title = "翌年度発注済金額10月";
                this.L206_NEXT_ORDERED_11M.Title = "翌年度発注済金額11月";
                this.L206_NEXT_ORDERED_12M.Title = "翌年度発注済金額12月";
                this.L206_NEXT_ORDERED_13M.Title = "翌年度発注済金額1月";
                this.L206_NEXT_ORDERED_14M.Title = "翌年度発注済金額2月";
                this.L206_NEXT_ORDERED_15M.Title = "翌年度発注済金額3月";
                //非表示設定
                this.L205_APPROVAL_TYPE.Visible = false;
                this.L205_APPROVAL_ITEM.Visible = false;
                this.L205_EXTEND_FLAG.Visible = false;
                this.A120_EXTEND_FLAG_NAME.Visible = false;
                this.L205_COMP_FLAG.Visible = false;
                this.A120_COMP_FLAG_NAME.Visible = false;
                this.L206_ORDERED_AMT_LINK.Visible = false;
                //項目選択対象外
                this.L205_APPROVAL_TYPE.VisibleForSetUp = false;
                this.L205_APPROVAL_ITEM.VisibleForSetUp = false;
                this.L205_EXTEND_FLAG.VisibleForSetUp = false;
                this.L205_COMP_FLAG.VisibleForSetUp = false;
                this.L206_ORDERED_AMT_LINK.VisibleForSetUp = false;
                //列タイプを設定
                L206_APPROVED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                L206_ORDERED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                L206_CHECKED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                L206_PREV_ORDERED_SUM.Type = ResultColumn.TYPE.CURRENCY;
                L206_PREV_ORDERED_04M.Type = ResultColumn.TYPE.CURRENCY;
                L206_PREV_ORDERED_05M.Type = ResultColumn.TYPE.CURRENCY;
                L206_PREV_ORDERED_06M.Type = ResultColumn.TYPE.CURRENCY;
                L206_PREV_ORDERED_07M.Type = ResultColumn.TYPE.CURRENCY;
                L206_PREV_ORDERED_08M.Type = ResultColumn.TYPE.CURRENCY;
                L206_PREV_ORDERED_09M.Type = ResultColumn.TYPE.CURRENCY;
                L206_PREV_ORDERED_10M.Type = ResultColumn.TYPE.CURRENCY;
                L206_PREV_ORDERED_11M.Type = ResultColumn.TYPE.CURRENCY;
                L206_PREV_ORDERED_12M.Type = ResultColumn.TYPE.CURRENCY;
                L206_PREV_ORDERED_13M.Type = ResultColumn.TYPE.CURRENCY;
                L206_PREV_ORDERED_14M.Type = ResultColumn.TYPE.CURRENCY;
                L206_PREV_ORDERED_15M.Type = ResultColumn.TYPE.CURRENCY;
                L206_CURR_ORDERED_SUM.Type = ResultColumn.TYPE.CURRENCY;
                L206_CURR_ORDERED_04M.Type = ResultColumn.TYPE.CURRENCY;
                L206_CURR_ORDERED_05M.Type = ResultColumn.TYPE.CURRENCY;
                L206_CURR_ORDERED_06M.Type = ResultColumn.TYPE.CURRENCY;
                L206_CURR_ORDERED_07M.Type = ResultColumn.TYPE.CURRENCY;
                L206_CURR_ORDERED_08M.Type = ResultColumn.TYPE.CURRENCY;
                L206_CURR_ORDERED_09M.Type = ResultColumn.TYPE.CURRENCY;
                L206_CURR_ORDERED_10M.Type = ResultColumn.TYPE.CURRENCY;
                L206_CURR_ORDERED_11M.Type = ResultColumn.TYPE.CURRENCY;
                L206_CURR_ORDERED_12M.Type = ResultColumn.TYPE.CURRENCY;
                L206_CURR_ORDERED_13M.Type = ResultColumn.TYPE.CURRENCY;
                L206_CURR_ORDERED_14M.Type = ResultColumn.TYPE.CURRENCY;
                L206_CURR_ORDERED_15M.Type = ResultColumn.TYPE.CURRENCY;
                L206_NEXT_ORDERED_SUM.Type = ResultColumn.TYPE.CURRENCY;
                L206_NEXT_ORDERED_04M.Type = ResultColumn.TYPE.CURRENCY;
                L206_NEXT_ORDERED_05M.Type = ResultColumn.TYPE.CURRENCY;
                L206_NEXT_ORDERED_06M.Type = ResultColumn.TYPE.CURRENCY;
                L206_NEXT_ORDERED_07M.Type = ResultColumn.TYPE.CURRENCY;
                L206_NEXT_ORDERED_08M.Type = ResultColumn.TYPE.CURRENCY;
                L206_NEXT_ORDERED_09M.Type = ResultColumn.TYPE.CURRENCY;
                L206_NEXT_ORDERED_10M.Type = ResultColumn.TYPE.CURRENCY;
                L206_NEXT_ORDERED_11M.Type = ResultColumn.TYPE.CURRENCY;
                L206_NEXT_ORDERED_12M.Type = ResultColumn.TYPE.CURRENCY;
                L206_NEXT_ORDERED_13M.Type = ResultColumn.TYPE.CURRENCY;
                L206_NEXT_ORDERED_14M.Type = ResultColumn.TYPE.CURRENCY;
                L206_NEXT_ORDERED_15M.Type = ResultColumn.TYPE.CURRENCY;
                L205_PERIOD_BEG.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                L205_PERIOD_END.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                //テキスト位置の設定
                this.L206_APPROVAL_NO.Align = ResultColumn.ALIGN.CENTER;
                this.L206_APPROVAL_BNO.Align = ResultColumn.ALIGN.CENTER;
                this.L206_CONTRACT_BUDGET.Align = ResultColumn.ALIGN.CENTER;
                //ソートキーの設定
                this.L206_APPROVAL_NO.SorkKey = "L206_APPROVAL_NO";
                //リンクキーの設定
                this.L206_ORDERED_AMT.LinkKey = this.L206_ORDERED_AMT_LINK.Name;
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