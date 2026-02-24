using Pevewap.Core.Models;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// 事業計画検索画面モデル
    /// </summary>
    public class L0901Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件
        /// </summary>
        public L0901Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0901Result Result { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0901Model()
        {
            this.Query = new L0901Query();
            this.Result = new L0901Result();
            base.HeaderType = Core.Models.BaseModel.HEADER_TYPE.DialogList;
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件・登録項目
        /// </summary>
        public class L0901Query : QueryModel
        {

            #region プロパティ

            /// <summary>
            /// 遷移先画面ID
            /// </summary>
            public string REDIRECT_SCREEN_ID { get; set; }

            /// <summary>
            /// 遷移元コントロール
            /// </summary>
            public string REDIRECT_SRC { get; set; }

            /// <summary>
            /// 選択値
            /// </summary>
            public string VALUE { get; set; }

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
            /// 事業計画番号
            /// </summary>
            public string BUSINESS_PLAN_NO { get; set; }
            /// <summary>
            /// 事業計画番号検索方法
            /// </summary>
            public string BUSINESS_PLAN_NO_SRCH_METHOD { get; set; }
            /// <summary>
            /// 期間開始
            /// </summary>
            public string PERIOD { get; set; }
            /// <summary>
            /// 期間開始(表示用)
            /// </summary>
            public string PERIOD_DISPLAY
            {
                get
                {
                    return (string.IsNullOrWhiteSpace(PERIOD) || PERIOD.Length < 6) ? string.Empty : PERIOD.Substring(0, 4) + "/" + PERIOD.Substring(4, 2);
                }
                set
                {
                    if (string.IsNullOrWhiteSpace(value))
                    {
                        PERIOD = string.Empty;
                    }
                    else
                    {
                        PERIOD = value.Replace("/", "");
                    }
                }
            }
            /// <summary>
            /// 計画名称
            /// </summary>
            public string PLAN_NAME { get; set; }
            /// <summary>
            /// 計画名称検索方法
            /// </summary>
            public string PLAN_NAME_SRCH_METHOD { get; set; }
            /// <summary>
            /// プロジェクトコード
            /// </summary>
            public string PROJECT_CODE { get; set; }
            /// <summary>
            /// プロジェクト名称
            /// </summary>
            public string PROJECT_NAME { get; set; }
            /// <summary>
            /// 事業計画種別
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
            public string PURPOSE_OTHER_SRCH_METHOD { get; set; }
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


            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0901Result : GridModel
        {

            #region プロパティ

            /// <summary>
            /// 事業計画番号
            /// [C_L201D.BUSINESS_PLAN_NO]
            /// </summary>
            public ResultColumn L201_BUSINESS_PLAN_NO { get; set; }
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
            /// 期間開始
            /// [C_L201D.PERIOD_BEG]
            /// </summary>
            public ResultColumn L201_PERIOD_BEG { get; set; }
            /// <summary>
            /// 期間終了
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
            /// 期間延長フラグ名
            /// [C_L201D.EXTEND_FLAG -> C_A120D.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn L201_EXTEND_FLAG_NAME { get; set; }
            /// <summary>
            /// 臨時作成フラグ名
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

            public ResultColumn L202_PREV_PLAN_SUM { get; set; }
            public ResultColumn L202_PREV_PLAN_04M { get; set; }
            public ResultColumn L202_PREV_PLAN_05M { get; set; }
            public ResultColumn L202_PREV_PLAN_06M { get; set; }
            public ResultColumn L202_PREV_PLAN_07M { get; set; }
            public ResultColumn L202_PREV_PLAN_08M { get; set; }
            public ResultColumn L202_PREV_PLAN_09M { get; set; }
            public ResultColumn L202_PREV_PLAN_10M { get; set; }
            public ResultColumn L202_PREV_PLAN_11M { get; set; }
            public ResultColumn L202_PREV_PLAN_12M { get; set; }
            public ResultColumn L202_PREV_PLAN_13M { get; set; }
            public ResultColumn L202_PREV_PLAN_14M { get; set; }
            public ResultColumn L202_PREV_PLAN_15M { get; set; }
            public ResultColumn L202_CURR_PLAN_SUM { get; set; }
            public ResultColumn L202_CURR_PLAN_04M { get; set; }
            public ResultColumn L202_CURR_PLAN_05M { get; set; }
            public ResultColumn L202_CURR_PLAN_06M { get; set; }
            public ResultColumn L202_CURR_PLAN_07M { get; set; }
            public ResultColumn L202_CURR_PLAN_08M { get; set; }
            public ResultColumn L202_CURR_PLAN_09M { get; set; }
            public ResultColumn L202_CURR_PLAN_10M { get; set; }
            public ResultColumn L202_CURR_PLAN_11M { get; set; }
            public ResultColumn L202_CURR_PLAN_12M { get; set; }
            public ResultColumn L202_CURR_PLAN_13M { get; set; }
            public ResultColumn L202_CURR_PLAN_14M { get; set; }
            public ResultColumn L202_CURR_PLAN_15M { get; set; }
            public ResultColumn L202_NEXT_PLAN_SUM { get; set; }
            public ResultColumn L202_NEXT_PLAN_04M { get; set; }
            public ResultColumn L202_NEXT_PLAN_05M { get; set; }
            public ResultColumn L202_NEXT_PLAN_06M { get; set; }
            public ResultColumn L202_NEXT_PLAN_07M { get; set; }
            public ResultColumn L202_NEXT_PLAN_08M { get; set; }
            public ResultColumn L202_NEXT_PLAN_09M { get; set; }
            public ResultColumn L202_NEXT_PLAN_10M { get; set; }
            public ResultColumn L202_NEXT_PLAN_11M { get; set; }
            public ResultColumn L202_NEXT_PLAN_12M { get; set; }
            public ResultColumn L202_NEXT_PLAN_13M { get; set; }
            public ResultColumn L202_NEXT_PLAN_14M { get; set; }
            public ResultColumn L202_NEXT_PLAN_15M { get; set; }
            public ResultColumn L202_NEX2_PLAN_SUM { get; set; }
            public ResultColumn L202_NEX2_PLAN_04M { get; set; }
            public ResultColumn L202_NEX2_PLAN_05M { get; set; }
            public ResultColumn L202_NEX2_PLAN_06M { get; set; }
            public ResultColumn L202_NEX2_PLAN_07M { get; set; }
            public ResultColumn L202_NEX2_PLAN_08M { get; set; }
            public ResultColumn L202_NEX2_PLAN_09M { get; set; }
            public ResultColumn L202_NEX2_PLAN_10M { get; set; }
            public ResultColumn L202_NEX2_PLAN_11M { get; set; }
            public ResultColumn L202_NEX2_PLAN_12M { get; set; }
            public ResultColumn L202_NEX2_PLAN_13M { get; set; }
            public ResultColumn L202_NEX2_PLAN_14M { get; set; }
            public ResultColumn L202_NEX2_PLAN_15M { get; set; }


            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0901Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
                //カラムリストを初期化
                initResultColumns();
                //リストの列ヘッダータイトルを設定する。
                this.L201_BUSINESS_PLAN_NO.Title = "事業計画番号";
                this.L201_BUDGET.Title = "予算単位";
                this.L201_PROJECT_CODE.Title = "ﾌﾟﾛｼﾞｪｸﾄｺｰﾄﾞ";
                this.L201_BUSINESS_PLAN_TYPE_NAME.Title = "ﾌﾟﾛｼﾞｪｸﾄ種別";
                this.L201_PLAN_NAME.Title = "計画名称";
                this.L201_PERIOD_BEG.Title = "期間開始";
                this.L201_PERIOD_END.Title = "期間終了";
                this.L201_STATUS_NAME.Title = "ステータス";
                this.L201_FIRST_YM.Title = "当初計画";
                this.L201_CURRENT_YM.Title = "現在計画";
                this.L201_EXTEND_FLAG_NAME.Title = "期間延長";
                this.L201_EXTRA_FLAG_NAME.Title = "臨時作成";
                this.L201_BUDGET_TYPE_NAME.Title = "予算種別";
                this.L201_COMP_FLAG_NAME.Title = "完了フラグ";
                this.L201_PURPOSE_L_CLASS_NAME.Title = "投資目的大分類";
                this.L201_PURPOSE_S_CLASS_NAME.Title = "投資目的小分類";
                this.L201_PURPOSE_OTHER.Title = "投資目的その他";
                this.L201_FREE_NOTE1.Title = "任意入力欄１";
                this.L201_FREE_NOTE2.Title = "任意入力欄２";
                this.L202_BUSINESS_PLAN_SUM.Title = "事業計画総合計";
                this.L202_PREV_PLAN_SUM.Title = "前年度計画金額合計";
                this.L202_PREV_PLAN_04M.Title = "前年度４月";
                this.L202_PREV_PLAN_05M.Title = "前年度５月";
                this.L202_PREV_PLAN_06M.Title = "前年度６月";
                this.L202_PREV_PLAN_07M.Title = "前年度７月";
                this.L202_PREV_PLAN_08M.Title = "前年度８月";
                this.L202_PREV_PLAN_09M.Title = "前年度９月";
                this.L202_PREV_PLAN_10M.Title = "前年度１０月";
                this.L202_PREV_PLAN_11M.Title = "前年度１１月";
                this.L202_PREV_PLAN_12M.Title = "前年度１２月";
                this.L202_PREV_PLAN_13M.Title = "前年度１月";
                this.L202_PREV_PLAN_14M.Title = "前年度２月";
                this.L202_PREV_PLAN_15M.Title = "前年度３月";
                this.L202_CURR_PLAN_SUM.Title = "当年度計画金額合計";
                this.L202_CURR_PLAN_04M.Title = "当年度４月";
                this.L202_CURR_PLAN_05M.Title = "当年度５月";
                this.L202_CURR_PLAN_06M.Title = "当年度６月";
                this.L202_CURR_PLAN_07M.Title = "当年度７月";
                this.L202_CURR_PLAN_08M.Title = "当年度８月";
                this.L202_CURR_PLAN_09M.Title = "当年度９月";
                this.L202_CURR_PLAN_10M.Title = "当年度１０月";
                this.L202_CURR_PLAN_11M.Title = "当年度１１月";
                this.L202_CURR_PLAN_12M.Title = "当年度１２月";
                this.L202_CURR_PLAN_13M.Title = "当年度１月";
                this.L202_CURR_PLAN_14M.Title = "当年度２月";
                this.L202_CURR_PLAN_15M.Title = "当年度３月";
                this.L202_NEXT_PLAN_SUM.Title = "翌年度計画金額合計";
                this.L202_NEXT_PLAN_04M.Title = "翌年度４月";
                this.L202_NEXT_PLAN_05M.Title = "翌年度５月";
                this.L202_NEXT_PLAN_06M.Title = "翌年度６月";
                this.L202_NEXT_PLAN_07M.Title = "翌年度７月";
                this.L202_NEXT_PLAN_08M.Title = "翌年度８月";
                this.L202_NEXT_PLAN_09M.Title = "翌年度９月";
                this.L202_NEXT_PLAN_10M.Title = "翌年度１０月";
                this.L202_NEXT_PLAN_11M.Title = "翌年度１１月";
                this.L202_NEXT_PLAN_12M.Title = "翌年度１２月";
                this.L202_NEXT_PLAN_13M.Title = "翌年度１月";
                this.L202_NEXT_PLAN_14M.Title = "翌年度２月";
                this.L202_NEXT_PLAN_15M.Title = "翌年度３月";
                this.L202_NEX2_PLAN_SUM.Title = "翌々年度計画金額合計";
                this.L202_NEX2_PLAN_04M.Title = "翌々年度４月";
                this.L202_NEX2_PLAN_05M.Title = "翌々年度５月";
                this.L202_NEX2_PLAN_06M.Title = "翌々年度６月";
                this.L202_NEX2_PLAN_07M.Title = "翌々年度７月";
                this.L202_NEX2_PLAN_08M.Title = "翌々年度８月";
                this.L202_NEX2_PLAN_09M.Title = "翌々年度９月";
                this.L202_NEX2_PLAN_10M.Title = "翌々年度１０月";
                this.L202_NEX2_PLAN_11M.Title = "翌々年度１１月";
                this.L202_NEX2_PLAN_12M.Title = "翌々年度１２月";
                this.L202_NEX2_PLAN_13M.Title = "翌々年度１月";
                this.L202_NEX2_PLAN_14M.Title = "翌々年度２月";
                this.L202_NEX2_PLAN_15M.Title = "翌々年度３月";
                //列タイプを設定
                this.L201_PERIOD_BEG.Type = ResultColumn.TYPE.YEAR_MONTH;
                this.L201_PERIOD_END.Type = ResultColumn.TYPE.YEAR_MONTH;
                this.L201_FIRST_YM.Type = ResultColumn.TYPE.YEAR_MONTH;
                this.L201_CURRENT_YM.Type = ResultColumn.TYPE.YEAR_MONTH;
                this.L202_BUSINESS_PLAN_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_PREV_PLAN_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_PREV_PLAN_04M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_PREV_PLAN_05M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_PREV_PLAN_06M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_PREV_PLAN_07M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_PREV_PLAN_08M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_PREV_PLAN_09M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_PREV_PLAN_10M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_PREV_PLAN_11M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_PREV_PLAN_12M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_PREV_PLAN_13M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_PREV_PLAN_14M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_PREV_PLAN_15M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_CURR_PLAN_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_CURR_PLAN_04M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_CURR_PLAN_05M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_CURR_PLAN_06M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_CURR_PLAN_07M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_CURR_PLAN_08M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_CURR_PLAN_09M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_CURR_PLAN_10M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_CURR_PLAN_11M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_CURR_PLAN_12M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_CURR_PLAN_13M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_CURR_PLAN_14M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_CURR_PLAN_15M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEXT_PLAN_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEXT_PLAN_04M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEXT_PLAN_05M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEXT_PLAN_06M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEXT_PLAN_07M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEXT_PLAN_08M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEXT_PLAN_09M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEXT_PLAN_10M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEXT_PLAN_11M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEXT_PLAN_12M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEXT_PLAN_13M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEXT_PLAN_14M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEXT_PLAN_15M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEX2_PLAN_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEX2_PLAN_04M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEX2_PLAN_05M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEX2_PLAN_06M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEX2_PLAN_07M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEX2_PLAN_08M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEX2_PLAN_09M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEX2_PLAN_10M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEX2_PLAN_11M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEX2_PLAN_12M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEX2_PLAN_13M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEX2_PLAN_14M.Type = ResultColumn.TYPE.CURRENCY;
                this.L202_NEX2_PLAN_15M.Type = ResultColumn.TYPE.CURRENCY;
                //列の表示位置を設定
                this.L201_BUSINESS_PLAN_NO.Align = ResultColumn.ALIGN.CENTER;
                this.L201_BUDGET.Align = ResultColumn.ALIGN.CENTER;
                this.L201_PROJECT_CODE.Align = ResultColumn.ALIGN.CENTER;
                //ソートキーの設定
                this.L201_BUSINESS_PLAN_NO.SorkKey = "L201_BUSINESS_PLAN_NO";
                this.L201_BUDGET.SorkKey = "L201_BUDGET";
                this.L201_PROJECT_CODE.SorkKey = "L201_PROJECT_CODE";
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

        #endregion

    }
}