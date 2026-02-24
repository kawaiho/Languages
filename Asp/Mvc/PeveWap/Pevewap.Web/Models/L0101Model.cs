using Pevewap.Core.Const;
using Pevewap.Core.Models;
using System;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// K0002Model
    /// </summary>
    public class L0101Model : BaseModel
    {

        #region クラス

        /// <summary>
        /// 検索条件
        /// </summary>
        public class L0101Query : QueryModel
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
            /// 当年月
            /// </summary>
            public string CurrentYM { get; set; }

            /// <summary>
            /// 参照権限
            /// </summary>
            public bool RefAuth { get; set; }

            /// <summary>
            /// 参照可能予算単位
            /// </summary>
            public string[] RefBudget { get; set; }

            /// <summary>
            /// 事業計画周期
            /// </summary>
            public string BP_CYCLE { get; set; }

            /// <summary>
            /// 期間指定
            /// </summary>
            public string PERIOD_SPECIFIED { get; set; }

            /// <summary>
            /// 期間開始
            /// </summary>
            public string PERIOD_FROM { get; set; }

            /// <summary>
            /// 期間終了
            /// </summary>
            public string PERIOD_TO { get; set; }

            /// <summary>
            /// 期間開始(表示用)
            /// </summary>
            public string PERIOD_FROM_DISPLAY
            {
                get
                {
                    return (string.IsNullOrWhiteSpace(PERIOD_FROM) || PERIOD_FROM.Length < 6) ? string.Empty : PERIOD_FROM.Substring(0, 4) + "/" + PERIOD_FROM.Substring(4, 2);
                }
                set
                {
                    if (string.IsNullOrWhiteSpace(value))
                        PERIOD_FROM = string.Empty;
                    else
                        PERIOD_FROM = value.Replace("/", string.Empty);
                }
            }

            /// <summary>
            /// 期間終了(表示用)
            /// </summary>
            public string PERIOD_TO_DISPLAY
            {
                get
                {
                    return (string.IsNullOrWhiteSpace(PERIOD_TO) || PERIOD_TO.Length < 6) ? string.Empty : PERIOD_TO.Substring(0, 4) + "/" + PERIOD_TO.Substring(4, 2);
                }
                set
                {
                    if (string.IsNullOrWhiteSpace(value))
                        PERIOD_TO = string.Empty;
                    else
                        PERIOD_TO = value.Replace("/", string.Empty);
                }
            }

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
            /// 完了フラグ
            /// </summary>
            public string COMP_FLAG { get; set; }

            /// <summary>
            /// 期間延長有無
            /// </summary>
            public string EXTEND_FLAG { get; set; }

            /// <summary>
            /// 臨時作成フラグ
            /// </summary>
            public string EXTRA_FLAG { get; set; }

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
            public string PURPOSE_SRCH_METHOD { get; set; }

            /// <summary>
            /// 任意入力欄１
            /// </summary>
            public string FREE_NOTE1 { get; set; }

            /// <summary>
            /// 任意入力欄１検索方法
            /// </summary>
            public string FREE_NOTE1_SRCH_METHOD { get; set; }

            /// <summary>
            /// 任意入力欄２
            /// </summary>
            public string FREE_NOTE2 { get; set; }

            /// <summary>
            /// 任意入力欄２検索方法
            /// </summary>
            public string FREE_NOTE2_SRCH_METHOD { get; set; }

            /// <summary>
            /// 表示金額
            /// </summary>
            public string DISPLAY_AMT { get; set; }

            /// <summary>
            /// 比較対象事業計画
            /// </summary>
            public string COMP_PERIOD { get; set; }

            /// <summary>
            /// 年度を上下そろえるかどうか 揃える:true/ 揃えない:false
            /// </summary>
            public bool ARRANGE_FLAG { get; set; }

            #region サンプル用

            /// <summary>
            /// アップロードファイル
            /// </summary>
            public string FILE_NAME { get; set; }
            #endregion

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0101Query()
            {
                BP_CYCLE = SystemConst.BP_CYCLE.QUARTER;
                ARRANGE_FLAG = true;
            }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0101Result : GridModel
        {

            #region プロパティ

            /// <summary>
            /// 事業計画番号
            /// [C_L201D.BUSINESS_PLAN_NO]
            /// </summary>
            public ResultColumn L201_BUSINESS_PLAN_NO { get; set; }

            /// <summary>
            /// 作成年月
            /// [C_L202D.PLAN_YM]
            /// </summary>
            public ResultColumn L202_PLAN_YM { get; set; }

            /// <summary>
            /// 予算単位
            /// [C_L201D.BUDGET]
            /// </summary>
            public ResultColumn L201_BUDGET { get; set; }

            /// <summary>
            /// ﾌﾟﾛｼﾞｪｸﾄｺｰﾄﾞ
            /// [C_L201D.PROJECT_CODE]
            /// </summary>
            public ResultColumn L201_PROJECT_CODE { get; set; }

            /// <summary>
            /// ﾌﾟﾛｼﾞｪｸﾄ種別
            /// [C_L201D.L201_BUSINESS_PLAN_TYPE -> C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn L201_BUSINESS_PLAN_TYPE_NAME { get; set; }

            /// <summary>
            /// 計画名称
            /// [C_L201D.PLAN_NAME]
            /// </summary>
            public ResultColumn L201_PLAN_NAME { get; set; }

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
            public ResultColumn L201_STATUS_NAME { get; set; }

            /// <summary>
            /// 当初計画
            /// [C_L201D.FIRST_YM]
            /// </summary>
            public ResultColumn L201_FIRST_YM { get; set; }

            /// <summary>
            /// 現在計画
            /// [C_L201D.CURRENT_YM]
            /// </summary>
            public ResultColumn L201_CURRENT_YM { get; set; }

            /// <summary>
            /// 期間延長フラグ
            /// [C_L201D.EXTEND_FLAG -> C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn L201_EXTEND_FLAG_NAME { get; set; }

            /// <summary>
            /// 臨時作成フラグ
            /// [C_L201D.EXTRA_FLAG -> C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn L201_EXTRA_FLAG_NAME { get; set; }

            /// <summary>
            /// 予算種別
            /// [C_L201D.BUDGET_TYPE -> C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn L201_BUDGET_TYPE_NAME { get; set; }

            /// <summary>
            /// 完了フラグ
            /// [C_L201D.COMP_FLAG -> C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn L201_COMP_FLAG_NAME { get; set; }

            /// <summary>
            /// 投資目的大分類
            /// [C_L201D.PURPOSE_L_CLASS -> C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn L201_PURPOSE_L_CLASS_NAME { get; set; }

            /// <summary>
            /// 投資目的小分類
            /// [C_L201D.PURPOSE_S_CLASS -> C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn L201_PURPOSE_S_CLASS_NAME { get; set; }

            /// <summary>
            /// 投資目的その他
            /// [C_L201D.PURPOSE_OTHER]
            /// </summary>
            public ResultColumn L201_PURPOSE_OTHER { get; set; }

            /// <summary>
            /// 任意入力欄１
            /// [C_L201D.FREE_NOTE1]
            /// </summary>
            public ResultColumn L201_FREE_NOTE1 { get; set; }

            /// <summary>
            /// 任意入力欄２
            /// [C_L201D.FREE_NOTE2]
            /// </summary>
            public ResultColumn L201_FREE_NOTE2 { get; set; }

            /// <summary>
            /// 事業計画総合計
            /// [C_L202D.BUSINESS_PLAN_SUM]
            /// </summary>
            public ResultColumn L202_BUSINESS_PLAN_SUM { get; set; }

            /// <summary>
            /// 内経費
            /// [C_L202D.INTERNAL_EXPENSES]
            /// </summary>
            public ResultColumn L202_INTERNAL_EXPENSES { get; set; }

            /// <summary>
            /// 表示金額総合計（稟議、発注、検収）
            /// </summary>
            public ResultColumn DISPLAY_SUM { get; set; }

            /// <summary>
            /// 各月の金額
            /// </summary>
            public ResultColumn PAST_SUM { get; set; }

            public ResultColumn PREV_SUM { get; set; }

            public ResultColumn PREV_04M { get; set; }

            public ResultColumn PREV_05M { get; set; }

            public ResultColumn PREV_06M { get; set; }

            public ResultColumn PREV_07M { get; set; }

            public ResultColumn PREV_08M { get; set; }

            public ResultColumn PREV_09M { get; set; }

            public ResultColumn PREV_10M { get; set; }

            public ResultColumn PREV_11M { get; set; }

            public ResultColumn PREV_12M { get; set; }

            public ResultColumn PREV_13M { get; set; }

            public ResultColumn PREV_14M { get; set; }

            public ResultColumn PREV_15M { get; set; }

            public ResultColumn CURR_SUM { get; set; }

            public ResultColumn CURR_04M { get; set; }

            public ResultColumn CURR_05M { get; set; }

            public ResultColumn CURR_06M { get; set; }

            public ResultColumn CURR_07M { get; set; }

            public ResultColumn CURR_08M { get; set; }

            public ResultColumn CURR_09M { get; set; }

            public ResultColumn CURR_10M { get; set; }

            public ResultColumn CURR_11M { get; set; }

            public ResultColumn CURR_12M { get; set; }

            public ResultColumn CURR_13M { get; set; }

            public ResultColumn CURR_14M { get; set; }

            public ResultColumn CURR_15M { get; set; }

            public ResultColumn NEXT_SUM { get; set; }

            public ResultColumn NEXT_04M { get; set; }

            public ResultColumn NEXT_05M { get; set; }

            public ResultColumn NEXT_06M { get; set; }

            public ResultColumn NEXT_07M { get; set; }

            public ResultColumn NEXT_08M { get; set; }

            public ResultColumn NEXT_09M { get; set; }

            public ResultColumn NEXT_10M { get; set; }

            public ResultColumn NEXT_11M { get; set; }

            public ResultColumn NEXT_12M { get; set; }

            public ResultColumn NEXT_13M { get; set; }

            public ResultColumn NEXT_14M { get; set; }

            public ResultColumn NEXT_15M { get; set; }

            public ResultColumn NEX2_SUM { get; set; }

            public ResultColumn NEX2_04M { get; set; }

            public ResultColumn NEX2_05M { get; set; }

            public ResultColumn NEX2_06M { get; set; }

            public ResultColumn NEX2_07M { get; set; }

            public ResultColumn NEX2_08M { get; set; }

            public ResultColumn NEX2_09M { get; set; }

            public ResultColumn NEX2_10M { get; set; }

            public ResultColumn NEX2_11M { get; set; }

            public ResultColumn NEX2_12M { get; set; }

            public ResultColumn NEX2_13M { get; set; }

            public ResultColumn NEX2_14M { get; set; }

            public ResultColumn NEX2_15M { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0101Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
                initResultColumns();
                //リストの列ヘッダータイトルを設定する。
                this.L201_BUSINESS_PLAN_NO.Title = "事業計画番号";
                this.L202_PLAN_YM.Title = "作成年月";
                this.L201_BUDGET.Title = "予算単位";
                this.L201_PROJECT_CODE.Title = "ﾌﾟﾛｼﾞｪｸﾄｺｰﾄﾞ";
                this.L201_BUSINESS_PLAN_TYPE_NAME.Title = "ﾌﾟﾛｼﾞｪｸﾄ種別";
                this.L201_PLAN_NAME.Title = "計画名称";
                this.L201_PERIOD_BEG.Title = "開始";
                this.L201_PERIOD_END.Title = "終了";
                this.L201_STATUS_NAME.Title = "ステータス";
                this.L201_FIRST_YM.Title = "当初計画";
                this.L201_CURRENT_YM.Title = "現在計画";
                this.L201_EXTEND_FLAG_NAME.Title = "期間延長フラグ";
                this.L201_EXTRA_FLAG_NAME.Title = "臨時作成フラグ";
                this.L201_BUDGET_TYPE_NAME.Title = "予算種別";
                this.L201_COMP_FLAG_NAME.Title = "完了フラグ";
                this.L201_PURPOSE_L_CLASS_NAME.Title = "投資目的大分類";
                this.L201_PURPOSE_S_CLASS_NAME.Title = "投資目的小分類";
                this.L201_PURPOSE_OTHER.Title = "投資目的その他";
                this.L201_FREE_NOTE1.Title = "任意入力欄１";
                this.L201_FREE_NOTE2.Title = "任意入力欄２";
                this.L202_BUSINESS_PLAN_SUM.Title = "事業計画総合計";
                this.L202_INTERNAL_EXPENSES.Title = "内経費";
                this.DISPLAY_SUM.Title = "総合計";
                this.PAST_SUM.Title = "以前合計";
                this.PREV_SUM.Title = "前年度合計";
                this.PREV_04M.Title = "前年度４月";
                this.PREV_05M.Title = "前年度５月";
                this.PREV_06M.Title = "前年度６月";
                this.PREV_07M.Title = "前年度７月";
                this.PREV_08M.Title = "前年度８月";
                this.PREV_09M.Title = "前年度９月";
                this.PREV_10M.Title = "前年度１０月";
                this.PREV_11M.Title = "前年度１１月";
                this.PREV_12M.Title = "前年度１２月";
                this.PREV_13M.Title = "前年度１月";
                this.PREV_14M.Title = "前年度２月";
                this.PREV_15M.Title = "前年度３月";
                this.CURR_SUM.Title = "当年度合計";
                this.CURR_04M.Title = "当年度４月";
                this.CURR_05M.Title = "当年度５月";
                this.CURR_06M.Title = "当年度６月";
                this.CURR_07M.Title = "当年度７月";
                this.CURR_08M.Title = "当年度８月";
                this.CURR_09M.Title = "当年度９月";
                this.CURR_10M.Title = "当年度１０月";
                this.CURR_11M.Title = "当年度１１月";
                this.CURR_12M.Title = "当年度１２月";
                this.CURR_13M.Title = "当年度１月";
                this.CURR_14M.Title = "当年度２月";
                this.CURR_15M.Title = "当年度３月";
                this.NEXT_SUM.Title = "翌年度合計";
                this.NEXT_04M.Title = "翌年度４月";
                this.NEXT_05M.Title = "翌年度５月";
                this.NEXT_06M.Title = "翌年度６月";
                this.NEXT_07M.Title = "翌年度７月";
                this.NEXT_08M.Title = "翌年度８月";
                this.NEXT_09M.Title = "翌年度９月";
                this.NEXT_10M.Title = "翌年度１０月";
                this.NEXT_11M.Title = "翌年度１１月";
                this.NEXT_12M.Title = "翌年度１２月";
                this.NEXT_13M.Title = "翌年度１月";
                this.NEXT_14M.Title = "翌年度２月";
                this.NEXT_15M.Title = "翌年度３月";
                this.NEX2_SUM.Title = "翌々年度合計";
                this.NEX2_04M.Title = "翌々年度４月";
                this.NEX2_05M.Title = "翌々年度５月";
                this.NEX2_06M.Title = "翌々年度６月";
                this.NEX2_07M.Title = "翌々年度７月";
                this.NEX2_08M.Title = "翌々年度８月";
                this.NEX2_09M.Title = "翌々年度９月";
                this.NEX2_10M.Title = "翌々年度１０月";
                this.NEX2_11M.Title = "翌々年度１１月";
                this.NEX2_12M.Title = "翌々年度１２月";
                this.NEX2_13M.Title = "翌々年度１月";
                this.NEX2_14M.Title = "翌々年度２月";
                this.NEX2_15M.Title = "翌々年度３月";
                //列タイプを設定
                this.L201_PERIOD_BEG.Type = ResultColumn.TYPE.YEAR_MONTH;
                this.L201_PERIOD_END.Type = ResultColumn.TYPE.YEAR_MONTH;
                this.L201_FIRST_YM.Type = ResultColumn.TYPE.YEAR_MONTH;
                this.L201_CURRENT_YM.Type = ResultColumn.TYPE.YEAR_MONTH;
                this.L202_PLAN_YM.Type = ResultColumn.TYPE.YEAR_MONTH;
                this.L202_BUSINESS_PLAN_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_INTERNAL_EXPENSES.Type = ResultColumn.TYPE.CURRENCY;
                this.DISPLAY_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.PAST_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_04M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_05M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_06M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_07M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_08M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_09M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_10M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_11M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_12M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_13M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_14M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_15M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_04M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_05M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_06M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_07M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_08M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_09M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_10M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_11M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_12M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_13M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_14M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_15M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_04M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_05M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_06M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_07M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_08M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_09M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_10M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_11M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_12M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_13M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_14M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_15M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_04M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_05M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_06M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_07M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_08M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_09M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_10M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_11M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_12M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_13M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_14M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_15M.Type = ResultColumn.TYPE.CURRENCY;
                //列の表示位置を設定
                this.L201_BUSINESS_PLAN_NO.Align = ResultColumn.ALIGN.CENTER;
                this.L201_BUDGET.Align = ResultColumn.ALIGN.CENTER;
                this.L201_PROJECT_CODE.Align = ResultColumn.ALIGN.CENTER;
                //リンクキーの設定
                this.L201_BUSINESS_PLAN_NO.LinkKey = this.L201_BUSINESS_PLAN_NO.Name;
                this.L201_BUDGET.LinkKey = this.L201_BUDGET.Name;
                //ソートキーの設定
                this.L201_BUSINESS_PLAN_NO.SorkKey = "L201_BUSINESS_PLAN_NO";
                this.L201_PLAN_NAME.SorkKey = "L201_PLAN_NAME";
                this.L201_STATUS_NAME.SorkKey = "L201_STATUS_NAME";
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

        /// <summary>
        /// グリッド編集モデル
        /// </summary>
        public class L0101GridEdit : GridEditModel
        {

            #region プロパティ
            
            /// <summary>
            /// 内経費
            /// </summary>
            public string L202_INTERNAL_EXPENSES { get; set; }
            
            /// <summary>
            /// プロジェクトコード
            /// </summary>
            public string L201_PROJECT_CODE { get; set; }
            
            #endregion

        }

        #endregion

        #region プロパティ

        /// <summary>
        /// 検索条件
        /// </summary>
        public L0101Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0101Result Result { get; set; }

        /// <summary>
        /// グリッド編集
        /// </summary>
        public List<L0101GridEdit> GridEdit { get; set; }

        /// <summary>
        /// 選択（チェックボックス）
        /// </summary>
        public List<string> SelectedKeys { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0101Model()
        {
            this.Query = new L0101Query();
            this.Result = new L0101Result();
            this.SelectedKeys = new List<string>();
        }

        #endregion

    }
}
