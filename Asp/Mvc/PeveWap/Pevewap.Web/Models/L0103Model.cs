using Pevewap.Core.Const;
using Pevewap.Core.Models;
using System;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// L0103Model
    /// </summary>
    public class L0103Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件
        /// </summary>
        public L0103Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0103Result Result { get; set; }

        /// <summary>
        /// 選択（チェックボックス）
        /// </summary>
        public List<string> SelectedKeys { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0103Model()
        {
            this.Query = new L0103Query();
            this.Result = new L0103Result();
            this.SelectedKeys = new List<string>();
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件
        /// </summary>
        public class L0103Query : QueryModel
        {

            #region プロパティ

            /// <summary>
            /// 検索画面処理対象項目
            /// </summary>
            public string TARGET { get; set; }

            /// <summary>
            /// 検索画面処理対象値
            /// </summary>
            public string VALUE { get; set; }

            /// <summary>
            /// 遷移先画面ID
            /// </summary>
            public string REDIRECT_SCREEN_ID { get; set; }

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
            /// 参照権限
            /// </summary>
            public bool RefAuth { get; set; }

            /// <summary>
            /// 参照可能予算単位
            /// </summary>
            public string[] RefBudget { get; set; }

            /// <summary>
            /// 今年度
            /// </summary>
            public string CurrentYear { get; set; }

            /// <summary>
            /// 予算単位
            /// </summary>
            public string BUDGET_UM { get; set; }

            /// <summary>
            /// 予算単位名
            /// </summary>
            public string BUDGET_NAME { get; set; }

            /// <summary>
            /// プロジェクトコード
            /// </summary>
            public string PROJECT_CODE { get; set; }

            /// <summary>
            /// プロジェクト名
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
            /// 事業計画総合計
            /// </summary>
            public string BusinessPlanTotal { get; set; }

            /// <summary>
            /// 内経費
            /// </summary>
            public string InternalExpenses { get; set; }

            /// <summary>
            /// 当年度合計
            /// </summary>
            public string CurrTotal { get; set; }
            // OT-57
            /// <summary>
            /// 表示金額
            /// </summary>
            public string DISPLAY_AMT { get; set; }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0103Result : GridModel
        {

            #region プロパティ

            /// <summary>
            /// 予算単位
            /// [ROWKEY]
            /// </summary>
            public ResultColumn ROWKEY { get; set; }

            /// <summary>予算単位名称 </summary>
            public ResultColumn L201_BUDGET_NAME { get; set; }

            /// <summary>ステータス </summary>
            public ResultColumn L201_STATUS { get; set; }

            /// <summary>ステータス名称 </summary>
            public ResultColumn A120_STATUS_NAME { get; set; }

            /// <summary>事業計画総合計 </summary>
            public ResultColumn L202D_BUSINESS_PLAN_SUM { get; set; }

            /// <summary>内経費 </summary>
            public ResultColumn L202D_INTERNAL_EXPENSES_SUM { get; set; }

            /// <summary>表示金額総合計（稟議、発注、検収）</summary>
            public ResultColumn DISPLAY_SUM { get; set; }

            /// <summary>当年度計画金額合計 </summary>
            public ResultColumn CURR_SUM { get; set; }

            /// <summary>当年度4月 </summary>
            public ResultColumn CURR_4M_SUM { get; set; }

            /// <summary>当年度5月 </summary>
            public ResultColumn CURR_5M_SUM { get; set; }

            /// <summary>当年度6月 </summary>
            public ResultColumn CURR_6M_SUM { get; set; }

            /// <summary>当年度7月 </summary>
            public ResultColumn CURR_7M_SUM { get; set; }

            /// <summary>当年度8月 </summary>
            public ResultColumn CURR_8M_SUM { get; set; }

            /// <summary>当年度9月 </summary>
            public ResultColumn CURR_9M_SUM { get; set; }

            /// <summary>当年度10月 </summary>
            public ResultColumn CURR_10M_SUM { get; set; }

            /// <summary>当年度11月 </summary>
            public ResultColumn CURR_11M_SUM { get; set; }

            /// <summary>当年度12月 </summary>
            public ResultColumn CURR_12M_SUM { get; set; }

            /// <summary>当年度1月 </summary>
            public ResultColumn CURR_13M_SUM { get; set; }

            /// <summary>当年度2月 </summary>
            public ResultColumn CURR_14M_SUM { get; set; }

            /// <summary>当年度3月 </summary>
            public ResultColumn CURR_15M_SUM { get; set; }

            /// <summary>第1四半期合計 </summary>
            public ResultColumn CURR_Q1_SUM { get; set; }

            /// <summary>第2四半期合計 </summary>
            public ResultColumn CURR_Q2_SUM { get; set; }

            /// <summary>第3四半期合計 </summary>
            public ResultColumn CURR_Q3_SUM { get; set; }

            /// <summary>第4四半期合計 </summary>
            public ResultColumn CURR_Q4_SUM { get; set; }

            /// <summary>翌年度計画金額合計 </summary>
            public ResultColumn NEXT_SUM { get; set; }

            /// <summary>翌年度4月 </summary>
            public ResultColumn NEXT_4M_SUM { get; set; }

            /// <summary>翌年度5月 </summary>
            public ResultColumn NEXT_5M_SUM { get; set; }

            /// <summary>翌年度6月 </summary>
            public ResultColumn NEXT_6M_SUM { get; set; }

            /// <summary>翌年度7月 </summary>
            public ResultColumn NEXT_7M_SUM { get; set; }

            /// <summary>翌年度8月 </summary>
            public ResultColumn NEXT_8M_SUM { get; set; }

            /// <summary>翌年度9月 </summary>
            public ResultColumn NEXT_9M_SUM { get; set; }

            /// <summary>翌年度10月 </summary>
            public ResultColumn NEXT_10M_SUM { get; set; }

            /// <summary>翌年度11月 </summary>
            public ResultColumn NEXT_11M_SUM { get; set; }

            /// <summary>翌年度12月 </summary>
            public ResultColumn NEXT_12M_SUM { get; set; }

            /// <summary>翌年度1月 </summary>
            public ResultColumn NEXT_13M_SUM { get; set; }

            /// <summary>翌年度2月 </summary>
            public ResultColumn NEXT_14M_SUM { get; set; }

            /// <summary>翌年度3月 </summary>
            public ResultColumn NEXT_15M_SUM { get; set; }

            /// <summary>翌々年度計画金額合計 </summary>
            public ResultColumn NEX2_SUM { get; set; }

            /// <summary>翌々年度4月 </summary>
            public ResultColumn NEX2_4M_SUM { get; set; }

            /// <summary>翌々年度5月 </summary>
            public ResultColumn NEX2_5M_SUM { get; set; }

            /// <summary>翌々年度6月 </summary>
            public ResultColumn NEX2_6M_SUM { get; set; }

            /// <summary>翌々年度7月 </summary>
            public ResultColumn NEX2_7M_SUM { get; set; }

            /// <summary>翌々年度8月 </summary>
            public ResultColumn NEX2_8M_SUM { get; set; }

            /// <summary>翌々年度9月 </summary>
            public ResultColumn NEX2_9M_SUM { get; set; }

            /// <summary>翌々年度10月 </summary>
            public ResultColumn NEX2_10M_SUM { get; set; }

            /// <summary>翌々年度11月 </summary>
            public ResultColumn NEX2_11M_SUM { get; set; }

            /// <summary>翌々年度12月 </summary>
            public ResultColumn NEX2_12M_SUM { get; set; }

            /// <summary>翌々年度1月 </summary>
            public ResultColumn NEX2_13M_SUM { get; set; }

            /// <summary>翌々年度2月 </summary>
            public ResultColumn NEX2_14M_SUM { get; set; }

            /// <summary>翌々年度3月 </summary>
            public ResultColumn NEX2_15M_SUM { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0103Result()
            {
                // データテーブルを初期化
                Table = new DataTable();
                initResultColumns();
                // 非表示項目
                this.L201_STATUS.Visible = false;
                // 項目名を設定
                this.ROWKEY.Title = "予算単位";
                this.L201_BUDGET_NAME.Title = "予算単位名称";
                this.L201_STATUS.Title = "ステータスコード";
                this.A120_STATUS_NAME.Title = "ステータス";
                this.L202D_BUSINESS_PLAN_SUM.Title = "事業計画金額総合計";
                this.L202D_INTERNAL_EXPENSES_SUM.Title = "内経費";
                this.DISPLAY_SUM.Title = "総合計";
                this.CURR_SUM.Title = "当年度合計";
                this.CURR_4M_SUM.Title = "当年度4月";
                this.CURR_5M_SUM.Title = "当年度5月";
                this.CURR_6M_SUM.Title = "当年度6月";
                this.CURR_7M_SUM.Title = "当年度7月";
                this.CURR_8M_SUM.Title = "当年度8月";
                this.CURR_9M_SUM.Title = "当年度9月";
                this.CURR_10M_SUM.Title = "当年度10月";
                this.CURR_11M_SUM.Title = "当年度11月";
                this.CURR_12M_SUM.Title = "当年度12月";
                this.CURR_13M_SUM.Title = "当年度1月";
                this.CURR_14M_SUM.Title = "当年度2月";
                this.CURR_15M_SUM.Title = "当年度3月";
                this.CURR_Q1_SUM.Title = "第1四半期合計";
                this.CURR_Q2_SUM.Title = "第2四半期合計";
                this.CURR_Q3_SUM.Title = "第3四半期合計";
                this.CURR_Q4_SUM.Title = "第4四半期合計";
                this.NEXT_SUM.Title = "翌年度合計";
                this.NEXT_4M_SUM.Title = "翌年度4月";
                this.NEXT_5M_SUM.Title = "翌年度5月";
                this.NEXT_6M_SUM.Title = "翌年度6月";
                this.NEXT_7M_SUM.Title = "翌年度7月";
                this.NEXT_8M_SUM.Title = "翌年度8月";
                this.NEXT_9M_SUM.Title = "翌年度9月";
                this.NEXT_10M_SUM.Title = "翌年度10月";
                this.NEXT_11M_SUM.Title = "翌年度11月";
                this.NEXT_12M_SUM.Title = "翌年度12月";
                this.NEXT_13M_SUM.Title = "翌年度1月";
                this.NEXT_14M_SUM.Title = "翌年度2月";
                this.NEXT_15M_SUM.Title = "翌年度3月";
                this.NEX2_SUM.Title = "翌々年度合計";
                this.NEX2_4M_SUM.Title = "翌々年度4月";
                this.NEX2_5M_SUM.Title = "翌々年度5月";
                this.NEX2_6M_SUM.Title = "翌々年度6月";
                this.NEX2_7M_SUM.Title = "翌々年度7月";
                this.NEX2_8M_SUM.Title = "翌々年度8月";
                this.NEX2_9M_SUM.Title = "翌々年度9月";
                this.NEX2_10M_SUM.Title = "翌々年度10月";
                this.NEX2_11M_SUM.Title = "翌々年度11月";
                this.NEX2_12M_SUM.Title = "翌々年度12月";
                this.NEX2_13M_SUM.Title = "翌々年度1月";
                this.NEX2_14M_SUM.Title = "翌々年度2月";
                this.NEX2_15M_SUM.Title = "翌々年度3月";
                // 列タイプを設定
                this.L202D_BUSINESS_PLAN_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.L202D_INTERNAL_EXPENSES_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.DISPLAY_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_4M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_5M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_6M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_7M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_8M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_9M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_10M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_11M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_12M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_13M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_14M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_15M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_Q1_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_Q2_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_Q3_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_Q4_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_4M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_5M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_6M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_7M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_8M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_9M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_10M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_11M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_12M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_13M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_14M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_15M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_4M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_5M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_6M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_7M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_8M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_9M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_10M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_11M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_12M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_13M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_14M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_15M_SUM.Type = ResultColumn.TYPE.CURRENCY;
                // 設定非表示
                this.L201_STATUS.VisibleForSetUp = false;
                //テキスト位置の設定
                this.ROWKEY.Align = ResultColumn.ALIGN.CENTER;
                //ソートキーの設定
                this.ROWKEY.SorkKey = "ROWKEY";
                //リンクキーの設定
                this.ROWKEY.LinkKey = this.ROWKEY.Name;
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
