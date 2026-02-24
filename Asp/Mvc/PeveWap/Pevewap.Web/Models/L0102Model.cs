using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Util;
using System;
using System.Collections.Generic;
using System.Collections.ObjectModel;
using System.ComponentModel;
using System.Data;
using System.Linq;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// L0102Model
    /// </summary>
    public class L0102Model : BaseModel
    {

        #region フィールド

        /// <summary>
        /// 行タイトル
        /// </summary>
        public static readonly ReadOnlyCollection<string> RowTitle = Array.AsReadOnly(new string[] { "", "当初計画{0}", "比較計画{0}", "現在計画{0}", "実績（検収金額）", "現在計画と実績との差" });

        /// <summary>
        /// 年度開始月からの月数を返します。
        /// </summary>
        /// <param name="tagetDate"></param>
        /// <returns></returns>
        public static int GetMonthFromBeginMonth(DateTime? nendoBeg, DateTime? tagetDate)
        {
            if (nendoBeg == null || tagetDate == null) return 0;
            int diffMonth = 0;
            DateTime dtFrom;
            DateTime dtTo;
            if (nendoBeg < tagetDate)
            {
                dtFrom = (DateTime)nendoBeg;
                dtTo = (DateTime)tagetDate;
                diffMonth = (dtTo.Month + (dtTo.Year - dtFrom.Year) * 12) - dtFrom.Month;
            }
            else
            {
                diffMonth = 0;
            }
            return diffMonth;
        }

        /// <summary>
        /// 当年度の開始月を算出
        /// </summary>
        /// <param name="system"></param>
        /// <returns></returns>
        public static DateTime? GetCurrentBeginYM(string current)
        {
            string nendoBegYM = string.Format("{0}/04/01", current);
            DateTime nendoBeg;
            if (!DateTime.TryParse(nendoBegYM, out nendoBeg)) return null;
            return nendoBeg;
        }

        /// <summary>
        /// 桁区切りを削除して返します。
        /// </summary>
        /// <param name="value"></param>
        /// <returns></returns>
        public static string RemoveDelimiter(object value)
        {
            if (value == null || value == DBNull.Value) return string.Empty;
            return ((string)value).Replace(",", string.Empty);
        }

        /// <summary>
        /// 現在計画レコード番号
        /// </summary>
        public static readonly int CURRENT_PLAN_REC_NO = 3;

        #endregion

        #region プロパティ

        /// <summary>
        /// クエリ
        /// </summary>
        public L0102Query Query { get; set; }

        /// <summary>
        /// 事業計画月別金額抽出列情報
        /// </summary>
        public L0102MonthlyList MonthlyAmountList { get; set; }

        /// <summary>
        /// 事業計画金額合計情報列情報
        /// </summary>
        public List<L0102TotalAmount> TotalAmountList { get; set; }

        /// <summary>
        /// グリッド編集
        /// </summary>
        public List<L0102GridEdit> GridEdit { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0102Model()
        {
            this.Query = new L0102Query();
            this.MonthlyAmountList = new L0102MonthlyList();
            this.TotalAmountList = new List<L0102TotalAmount>();
            this.GridEdit = new List<L0102GridEdit>();
            base.HeaderType = Core.Models.BaseModel.HEADER_TYPE.Dialog;
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件
        /// </summary>
        public class L0102Query : QueryModel
        {

            #region プロパティ

            /// <summary>
            /// 月別比較リストの現在計画行の入力可列を配列で保持
            /// </summary>
            public int[] INPUT_COL_NO
            {
                get
                {
                    return CreateInputColumns();
                }
            }

            /// <summary>
            /// 事業計画月別金額抽出情報
            /// </summary>
            public DataTable MONTHLY_AMOUNT_DATATABLE { get; set; }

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
            /// 管理者権限
            /// </summary>
            public bool AdminAuth { get; set; }

            /// <summary>
            /// 更新可能予算単位
            /// </summary>
            public string[] UpdBudget { get; set; }

            /// <summary>
            /// 今年度
            /// </summary>
            public string CurrentYear { get; set; }

            /// <summary>
            /// 当年月日
            /// </summary>
            public string CurrentYearMonth { get; set; }

            /// <summary>
            /// 周期
            /// </summary>
            public string Cycle { get; set; }

            /// <summary>
            /// 作成終了年月
            /// </summary>
            public string PLAN_END_YM
            {
                get
                {
                    if (string.IsNullOrWhiteSpace(CurrentYearMonth) || string.IsNullOrWhiteSpace(Cycle))
                        return string.Empty;
                    else
                        return DateUtil.GetPlanEnd(CurrentYearMonth, Cycle);
                }
            }

            /// <summary>
            /// 新規モード（true:新規モード / false:編集モード）
            /// </summary>
            public bool IS_CREATE_MODE
            {
                get
                {
                    return string.IsNullOrWhiteSpace(BUSINESS_PLAN_NO);
                }
            }

            /// <summary>
            /// 期間終了の更新前の値を保持(更新のみ)
            /// </summary>
            public string DEFAULT_PERIOD_END { get; set; }

            /// <summary>
            /// 期間延長有無フラグ(更新のみ)
            /// 内部．修正前．期間終了 ＜ 画面．期間終了の場合'1'、それ以外は'0'
            /// </summary>
            public string EXTEND_FLAG
            {
                get
                {
                    if (string.IsNullOrWhiteSpace(DEFAULT_PERIOD_END) || string.IsNullOrWhiteSpace(PERIOD_END))
                        return "0";
                    var defaultPeriodEnd = this.DEFAULT_PERIOD_END.Replace("/", string.Empty);
                    var periodEnd = this.PERIOD_END.Replace("/", string.Empty);
                    string ret = "0";
                    int resultDefault;
                    if (!int.TryParse(defaultPeriodEnd, out resultDefault))
                        return ret;
                    int resultPeriodEnd;
                    if (int.TryParse(defaultPeriodEnd, out resultPeriodEnd))
                        return ret;
                    if (resultDefault < resultPeriodEnd)
                        ret = "1";
                    return ret;
                }
            }

            /// <summary>
            ///  臨時作成フラグ（新規／更新）
            ///  画面．期間開始が4月の場合'0'、4月でない場合'1'
            /// </summary>
            public string EXTRA_FLG
            {
                get
                {
                    if (string.IsNullOrWhiteSpace(PERIOD_BEG)) return string.Empty;
                    var periodBeg = this.PERIOD_BEG.Replace("/", string.Empty);
                    var month = string.Empty;
                    var ret = "1";
                    if (periodBeg.Length == 6)
                    {
                        month = periodBeg.Substring(periodBeg.Length - 2);
                        if (month == "04") ret = "0";
                    }
                    return ret;
                }
            }

            /// <summary>
            /// 企画区分 
            /// </summary>
            public string PLAN_KB { get; set; }

            /// <summary>
            /// 投資区分 
            /// </summary>
            public string INVEST_KB { get; set; }

            /// <summary>
            /// 部門
            /// </summary>
            public string DEPARTMENT { get; set; }

            /// <summary>
            /// 任意欄
            /// </summary>
            public string FREE_PART { get; set; }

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
            /// 予算外(予算種別 false:予算内/ true:予算外)
            /// </summary>
            public bool CHECKED_BUDGET_TYPE { get; set; }

            /// <summary>
            /// 予算外(予算種別 1:予算内/2:予算外)
            /// </summary>
            public string BUDGET_TYPE
            {
                get
                {
                    return CHECKED_BUDGET_TYPE ? SystemConst.BUDGET_TYPE.OUTSIDE : SystemConst.BUDGET_TYPE.WITHIN;
                }
                set
                {
                    CHECKED_BUDGET_TYPE = (value == SystemConst.BUDGET_TYPE.OUTSIDE);
                }
            }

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
            public string BUSINESS_PLAN_TYPE { get; set; }

            /// <summary>
            /// 期間（開始）
            /// </summary>
            public string _PERIOD_BEG;

            /// <summary>
            /// 期間（開始）
            /// </summary>
            public string PERIOD_BEG
            {
                get
                {

                    return (string.IsNullOrWhiteSpace(_PERIOD_BEG) || _PERIOD_BEG.Length < 6) ? string.Empty : _PERIOD_BEG.Substring(0, 4) + "/" + _PERIOD_BEG.Substring(4, 2);
                }
                set
                {
                    if (string.IsNullOrWhiteSpace(value))
                        _PERIOD_BEG = string.Empty;
                    else
                        _PERIOD_BEG = value.Replace("/", string.Empty);
                }
            }

            /// <summary>
            /// 期間（終了）
            /// </summary>
            public string _PERIOD_END;

            /// <summary>
            /// 期間（終了））
            /// </summary>
            public string PERIOD_END
            {
                get
                {
                    return (string.IsNullOrWhiteSpace(_PERIOD_END) || _PERIOD_END.Length < 6) ? string.Empty : _PERIOD_END.Substring(0, 4) + "/" + _PERIOD_END.Substring(4, 2);
                }
                set
                {
                    if (string.IsNullOrWhiteSpace(value))
                        _PERIOD_END = string.Empty;
                    else
                        _PERIOD_END = value.Replace("/", string.Empty);
                }
            }

            /// <summary>
            /// 初回経理承認日付
            /// </summary>
            public string FIRST_KEIRI_APPR_DATE { get; set; }

            /// <summary>
            /// 初回経理承認 承認済:true/ 未承認:false
            /// </summary>
            public bool IS_KEIRI_APPR
            {
                get
                {
                    return !string.IsNullOrWhiteSpace(FIRST_KEIRI_APPR_DATE);
                }
            }

            /// <summary>
            /// ステータス
            /// </summary>
            public string STATUS { get; set; }

            /// <summary>
            /// 投資目的（大分類）
            /// </summary>
            public string PURPOSE_L_CLASS { get; set; }

            /// <summary>
            /// 投資目的（小分類）
            /// </summary>
            public string PURPOSE_S_CLASS { get; set; }

            /// <summary>
            /// 投資目的（その他）
            /// </summary>
            public string PURPOSE_OTHER { get; set; }

            /// <summary>
            /// 任意入力欄１
            /// </summary>
            public string FREE_NOTE1 { get; set; }

            /// <summary>
            /// 任意入力欄２
            /// </summary>
            public string FREE_NOTE2 { get; set; }

            /// <summary>
            /// 比較計画年月(YYYYMM)
            /// </summary>
            public string COMPARE_PLAN_YM { get; set; }

            // OT-58 
            /// <summary>
            /// 年度を上下そろえるかどうか 揃える:true/ 揃えない:false
            /// </summary>
            public bool ARRANGE_FLAG { get; set; }

            // OT-58 
            /// <summary>
            /// 当初計画年月(YYYYMM)
            /// </summary>
            public string FIRST_PLAN_YM { get; set; }

            /// <summary>
            /// ログインユーザID
            /// </summary>
            public string UPDATE_ID { get; set; }

            /// <summary>
            /// タイムスタンプ日付
            /// </summary>
            public string LOCK_DATE { get; set; }
            /// <summary>
            /// タイムスタンプ時刻
            /// </summary>
            public string LOCK_TIME { get; set; }

            /// <summary>
            /// 完了フラグ
            /// </summary>
            public string COMP_FLAG { get; set; }

            /// <summary>
            /// 完了済
            /// </summary>
            public bool IS_COMP
            {
                get
                {
                    return COMP_FLAG == SystemConst.COMP_FLG.C;
                }
            }

            /// <summary>
            /// タイムスタンプ日付
            /// </summary>
            public string LOAD_LOCK_DATE { get; set; }
            /// <summary>
            /// タイムスタンプ時刻
            /// </summary>
            public string LOAD_LOCK_TIME { get; set; }
            /// <summary>
            /// ファイル名
            /// </summary>
            public string DOWNLOAD_FILENAME { get; set; }

            /// <summary>
            /// システム日付
            /// </summary>
            public DateTime? SYSTEM_DATE { get; set; }

            /// <summary>
            /// ファイル名
            /// </summary>
            public string FILE_NAME { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0102Query()
            {
                MONTHLY_AMOUNT_DATATABLE = new DataTable();
            }

            #endregion

            #region メソッド

            /// <summary>
            /// 月別比較リストの現在計画行の入力可列を配列に格納
            /// </summary>
            /// <returns></returns>
            private int[] CreateInputColumns()
            {
                List<int> data = new List<int>();
                if (string.IsNullOrWhiteSpace(PERIOD_BEG) || string.IsNullOrWhiteSpace(PERIOD_END))
                    return data.ToArray();
                if (this.SYSTEM_DATE != null)
                {
                    DateTime resultStartDat;
                    DateTime resultEndDat;
                    string begYm = string.Format("{0}/{1}", this.PERIOD_BEG, "01");
                    string endYm = string.Format("{0}/{1}", this.PERIOD_END, "01");
                    if (!DateTime.TryParse(begYm, out resultStartDat))
                        return data.ToArray();
                    if (!DateTime.TryParse(endYm, out resultEndDat))
                        return data.ToArray();
                    DateTime? begYM;
                    // 現在日（SYSDATE）以前も編集可能にする
                    begYM = resultStartDat;
                    // 年度開始月
                    DateTime? nendoBeg = GetCurrentBeginYM((Convert.ToInt16(this.CurrentYear) - 1).ToString());
                    int monthFromBeginMonth_Start = L0102Model.GetMonthFromBeginMonth(nendoBeg, begYM);
                    int monthFromBeginMonth_End = L0102Model.GetMonthFromBeginMonth(nendoBeg, resultEndDat);
                    int startCol = 5 + monthFromBeginMonth_Start;
                    // 内経費を入力可
                    data.Add(4);
                    if (monthFromBeginMonth_Start <= monthFromBeginMonth_End)
                        Enumerable.Range(startCol, (monthFromBeginMonth_End - monthFromBeginMonth_Start) + 1).ToList().ForEach(i => data.Add(i));
                }
                return data.ToArray();
            }

            #endregion

        }

        /// <summary>
        /// 事業計画金額合計情報クラス
        /// </summary>
        public class L0102TotalAmount
        {

            /// <summary>
            /// 行番号
            /// </summary>
            [DisplayName("行番号")]
            public string ROWNUM { get; set; }

            /// <summary>
            /// レコード番号
            /// </summary>
            [DisplayName("レコード番号")]
            public string REC_NO { get; set; }

            /// <summary>
            /// 作成年月日
            /// </summary>
            [DisplayName("作成年月")]
            public string ROW_TITLE
            {
                get
                {
                    string val = !string.IsNullOrWhiteSpace(PLAN_YM) ? string.Format("({0})", PLAN_YM) : string.Empty;
                    return string.Format(RowTitle[int.Parse(ROWNUM)], val);
                }
            }

            /// <summary>
            /// 作成年月日
            /// </summary>
            [DisplayName("作成年月")]
            public string PLAN_YM { get; set; }

            /// <summary>
            /// 全体枠
            /// </summary>
            private string _BUSINESS_PLAN_SUM;

            /// <summary>
            /// 全体枠
            /// </summary>
            [DisplayName("全体枠")]
            public string BUSINESS_PLAN_SUM
            {
                get { return RemoveDelimiter(_BUSINESS_PLAN_SUM); }
                set { _BUSINESS_PLAN_SUM = value; }
            }

            /// <summary>
            /// 内経費
            /// </summary>
            private string _INTERNAL_EXPENSES;
            /// <summary>
            /// 内経費
            /// </summary>
            [DisplayName("内経費")]
            public string INTERNAL_EXPENSES
            {
                get { return RemoveDelimiter(_INTERNAL_EXPENSES); }
                set { _INTERNAL_EXPENSES = value; }
            }

            /// <summary>
            /// 以前
            /// </summary>
            private string _PAST_PLAN_SUM;

            /// <summary>
            /// 以前
            /// </summary>
            [DisplayName("以前")]
            public string PAST_PLAN_SUM
            {
                get { return RemoveDelimiter(_PAST_PLAN_SUM); }
                set { _PAST_PLAN_SUM = value; }
            }

            /// <summary>
            /// 前年
            /// </summary>
            private string _PREV_PLAN_SUM;

            /// <summary>
            /// 前年
            /// </summary>
            [DisplayName("前年")]
            public string PREV_PLAN_SUM
            {
                get { return RemoveDelimiter(_PREV_PLAN_SUM); }
                set { _PREV_PLAN_SUM = value; }
            }

            /// <summary>
            /// 当年
            /// </summary>
            private string _CURR_PLAN_SUM;

            /// <summary>
            /// 当年
            /// </summary>
            [DisplayName("当年")]
            public string CURR_PLAN_SUM
            {
                get { return RemoveDelimiter(_CURR_PLAN_SUM); }
                set { _CURR_PLAN_SUM = value; }
            }

            /// <summary>
            /// 翌年
            /// </summary>
            private string _NEXT_PLAN_SUM;

            /// <summary>
            /// 翌年
            /// </summary>
            [DisplayName("翌年")]
            public string NEXT_PLAN_SUM
            {
                get { return RemoveDelimiter(_NEXT_PLAN_SUM); }
                set { _NEXT_PLAN_SUM = value; }
            }

            /// <summary>
            /// 翌々年
            /// </summary>
            private string _NEX2_PLAN_SUM;

            /// <summary>
            /// 翌々年
            /// </summary>
            [DisplayName("翌々年")]
            public string NEX2_PLAN_SUM
            {
                get { return RemoveDelimiter(_NEX2_PLAN_SUM); }
                set { _NEX2_PLAN_SUM = value; }
            }

            /// <summary>
            /// アップロードファイル
            /// </summary>
            [DisplayName("事業計画内訳ファイル")]
            public string FILE_NAME { get; set; }

            /// <summary>
            /// ファイル
            /// </summary>
            [DisplayName("ファイル")]
            public byte[] FILE_CONTENT { get; set; }

            /// <summary>
            /// タイムスタンプ日付
            /// </summary>
            public string LOCK_DATE { get; set; }

            /// <summary>
            /// タイムスタンプ時刻
            /// </summary>
            public string LOCK_TIME { get; set; }

        }

        /// <summary>
        /// 事業計画月別金額抽出情報(L0102CmpList)
        /// </summary>
        public class L0102MonthlyList : GridModel
        {

            #region プロパティ

            /// <summary>
            /// レコード番号
            /// </summary>
            public ResultColumn ROWNUM { get; set; }

            /// <summary>
            /// レコード番号
            /// </summary>
            public ResultColumn REC_NO { get; set; }

            /// <summary>
            /// 作成年月日
            /// </summary>
            public ResultColumn PLAN_YM { get; set; }

            /// <summary>
            /// 作成年月日
            /// </summary>
            public ResultColumn ROW_TITLE { get; set; }

            /// <summary>
            /// 内経費
            /// </summary>
            public ResultColumn INTERNAL_EXPENSES { get; set; }

            /// <summary>
            /// 前年年度4月
            /// </summary>
            public ResultColumn PREV_PLAN_04M { get; set; }

            /// <summary>
            /// 前年年度5月
            /// </summary>
            public ResultColumn PREV_PLAN_05M { get; set; }

            /// <summary>
            /// 前年年度6月
            /// </summary>
            public ResultColumn PREV_PLAN_06M { get; set; }

            /// <summary>
            /// 前年年度7月
            /// </summary>
            public ResultColumn PREV_PLAN_07M { get; set; }

            /// <summary>
            /// 前年年度8月
            /// </summary>
            public ResultColumn PREV_PLAN_08M { get; set; }

            /// <summary>
            /// 前年年度9月
            /// </summary>
            public ResultColumn PREV_PLAN_09M { get; set; }

            /// <summary>
            /// 前年年度10月
            /// </summary>
            public ResultColumn PREV_PLAN_10M { get; set; }

            /// <summary>
            /// 前年年度11月
            /// </summary>
            public ResultColumn PREV_PLAN_11M { get; set; }

            /// <summary>
            /// 前年年度12月
            /// </summary>
            public ResultColumn PREV_PLAN_12M { get; set; }

            /// <summary>
            /// 前年年度1月
            /// </summary>
            public ResultColumn PREV_PLAN_13M { get; set; }

            /// <summary>
            /// 前年年度2月
            /// </summary>
            public ResultColumn PREV_PLAN_14M { get; set; }

            /// <summary>
            /// 前年年度3月
            /// </summary>
            public ResultColumn PREV_PLAN_15M { get; set; }

            /// <summary>
            /// 当年度4月
            /// </summary>
            public ResultColumn CURR_PLAN_04M { get; set; }

            /// <summary>
            /// 当年度5月
            /// </summary>
            public ResultColumn CURR_PLAN_05M { get; set; }

            /// <summary>
            /// 当年度6月
            /// </summary>
            public ResultColumn CURR_PLAN_06M { get; set; }

            /// <summary>
            /// 当年度7月
            /// </summary>
            public ResultColumn CURR_PLAN_07M { get; set; }

            /// <summary>
            /// 当年度8月
            /// </summary>
            public ResultColumn CURR_PLAN_08M { get; set; }

            /// <summary>
            /// 当年度9月
            /// </summary>
            public ResultColumn CURR_PLAN_09M { get; set; }

            /// <summary>
            /// 当年度10月
            /// </summary>
            public ResultColumn CURR_PLAN_10M { get; set; }

            /// <summary>
            /// 当年度11月
            /// </summary>
            public ResultColumn CURR_PLAN_11M { get; set; }

            /// <summary>
            /// 当年度12月
            /// </summary>
            public ResultColumn CURR_PLAN_12M { get; set; }

            /// <summary>
            /// 当年度1月
            /// </summary>
            public ResultColumn CURR_PLAN_13M { get; set; }

            /// <summary>
            /// 当年度2月
            /// </summary>
            public ResultColumn CURR_PLAN_14M { get; set; }

            /// <summary>
            /// 当年度3月
            /// </summary>
            public ResultColumn CURR_PLAN_15M { get; set; }

            /// <summary>
            /// 翌年度4月
            /// </summary>
            public ResultColumn NEXT_PLAN_04M { get; set; }

            /// <summary>
            /// 翌年度5月
            /// </summary>
            public ResultColumn NEXT_PLAN_05M { get; set; }

            /// <summary>
            /// 翌年度6月
            /// </summary>
            public ResultColumn NEXT_PLAN_06M { get; set; }

            /// <summary>
            /// 翌年度7月
            /// </summary>
            public ResultColumn NEXT_PLAN_07M { get; set; }

            /// <summary>
            /// 翌年度8月
            /// </summary>
            public ResultColumn NEXT_PLAN_08M { get; set; }

            /// <summary>
            /// 翌年度9月
            /// </summary>
            public ResultColumn NEXT_PLAN_09M { get; set; }

            /// <summary>
            /// 翌年度10月
            /// </summary>
            public ResultColumn NEXT_PLAN_10M { get; set; }

            /// <summary>
            /// 翌年度11月
            /// </summary>
            public ResultColumn NEXT_PLAN_11M { get; set; }

            /// <summary>
            /// 翌年度12月
            /// </summary>
            public ResultColumn NEXT_PLAN_12M { get; set; }

            /// <summary>
            /// 翌年度1月
            /// </summary>
            public ResultColumn NEXT_PLAN_13M { get; set; }

            /// <summary>
            /// 翌年度2月
            /// </summary>
            public ResultColumn NEXT_PLAN_14M { get; set; }

            /// <summary>
            /// 翌年度3月
            /// </summary>
            public ResultColumn NEXT_PLAN_15M { get; set; }

            /// <summary>
            /// 翌々年度4月
            /// </summary>
            public ResultColumn NEX2_PLAN_04M { get; set; }

            /// <summary>
            /// 翌々年度5月
            /// </summary>
            public ResultColumn NEX2_PLAN_05M { get; set; }

            /// <summary>
            /// 翌々年度6月
            /// </summary>
            public ResultColumn NEX2_PLAN_06M { get; set; }

            /// <summary>
            /// 翌々年度7月
            /// </summary>
            public ResultColumn NEX2_PLAN_07M { get; set; }

            /// <summary>
            /// 翌々年度8月
            /// </summary>
            public ResultColumn NEX2_PLAN_08M { get; set; }

            /// <summary>
            /// 翌々年度9月
            /// </summary>
            public ResultColumn NEX2_PLAN_09M { get; set; }

            /// <summary>
            /// 翌々年度10月
            /// </summary>
            public ResultColumn NEX2_PLAN_10M { get; set; }

            /// <summary>
            /// 翌々年度11月
            /// </summary>
            public ResultColumn NEX2_PLAN_11M { get; set; }

            /// <summary>
            /// 翌々年度12月
            /// </summary>
            public ResultColumn NEX2_PLAN_12M { get; set; }

            /// <summary>
            /// 翌々年度1月
            /// </summary>
            public ResultColumn NEX2_PLAN_13M { get; set; }

            /// <summary>
            /// 翌々年度2月
            /// </summary>
            public ResultColumn NEX2_PLAN_14M { get; set; }

            /// <summary>
            /// 翌々年度3月
            /// </summary>
            public ResultColumn NEX2_PLAN_15M { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0102MonthlyList()
            {
                // データテーブルを初期化
                Table = new DataTable();
                initResultColumns();
                // 非表示項目
                this.ROWNUM.Visible = false;
                this.REC_NO.Visible = false;
                this.PLAN_YM.Visible = false;
                // 横位置
                this.INTERNAL_EXPENSES.Align = ResultColumn.ALIGN.RIGHT;
                this.PREV_PLAN_04M.Align = ResultColumn.ALIGN.RIGHT;
                this.PREV_PLAN_05M.Align = ResultColumn.ALIGN.RIGHT;
                this.PREV_PLAN_06M.Align = ResultColumn.ALIGN.RIGHT;
                this.PREV_PLAN_07M.Align = ResultColumn.ALIGN.RIGHT;
                this.PREV_PLAN_08M.Align = ResultColumn.ALIGN.RIGHT;
                this.PREV_PLAN_09M.Align = ResultColumn.ALIGN.RIGHT;
                this.PREV_PLAN_10M.Align = ResultColumn.ALIGN.RIGHT;
                this.PREV_PLAN_11M.Align = ResultColumn.ALIGN.RIGHT;
                this.PREV_PLAN_12M.Align = ResultColumn.ALIGN.RIGHT;
                this.PREV_PLAN_13M.Align = ResultColumn.ALIGN.RIGHT;
                this.PREV_PLAN_14M.Align = ResultColumn.ALIGN.RIGHT;
                this.PREV_PLAN_15M.Align = ResultColumn.ALIGN.RIGHT;
                this.CURR_PLAN_04M.Align = ResultColumn.ALIGN.RIGHT;
                this.CURR_PLAN_05M.Align = ResultColumn.ALIGN.RIGHT;
                this.CURR_PLAN_06M.Align = ResultColumn.ALIGN.RIGHT;
                this.CURR_PLAN_07M.Align = ResultColumn.ALIGN.RIGHT;
                this.CURR_PLAN_08M.Align = ResultColumn.ALIGN.RIGHT;
                this.CURR_PLAN_09M.Align = ResultColumn.ALIGN.RIGHT;
                this.CURR_PLAN_10M.Align = ResultColumn.ALIGN.RIGHT;
                this.CURR_PLAN_11M.Align = ResultColumn.ALIGN.RIGHT;
                this.CURR_PLAN_12M.Align = ResultColumn.ALIGN.RIGHT;
                this.CURR_PLAN_13M.Align = ResultColumn.ALIGN.RIGHT;
                this.CURR_PLAN_14M.Align = ResultColumn.ALIGN.RIGHT;
                this.CURR_PLAN_15M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEXT_PLAN_04M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEXT_PLAN_05M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEXT_PLAN_06M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEXT_PLAN_07M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEXT_PLAN_08M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEXT_PLAN_09M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEXT_PLAN_10M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEXT_PLAN_11M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEXT_PLAN_12M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEXT_PLAN_13M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEXT_PLAN_14M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEXT_PLAN_15M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEX2_PLAN_04M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEX2_PLAN_05M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEX2_PLAN_06M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEX2_PLAN_07M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEX2_PLAN_08M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEX2_PLAN_09M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEX2_PLAN_10M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEX2_PLAN_11M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEX2_PLAN_12M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEX2_PLAN_13M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEX2_PLAN_14M.Align = ResultColumn.ALIGN.RIGHT;
                this.NEX2_PLAN_15M.Align = ResultColumn.ALIGN.RIGHT;
                // 項目名を設定            
                // 作成年月日
                this.ROW_TITLE.Title = "作成年月";
                this.INTERNAL_EXPENSES.Title = "内経費";
                this.PREV_PLAN_04M.Title = "前年度4月";
                this.PREV_PLAN_05M.Title = "前年度5月";
                this.PREV_PLAN_06M.Title = "前年度6月";
                this.PREV_PLAN_07M.Title = "前年度7月";
                this.PREV_PLAN_08M.Title = "前年度8月";
                this.PREV_PLAN_09M.Title = "前年度9月";
                this.PREV_PLAN_10M.Title = "前年度10月";
                this.PREV_PLAN_11M.Title = "前年度11月";
                this.PREV_PLAN_12M.Title = "前年度12月";
                this.PREV_PLAN_13M.Title = "前年度1月";
                this.PREV_PLAN_14M.Title = "前年度2月";
                this.PREV_PLAN_15M.Title = "前年度3月";
                this.CURR_PLAN_04M.Title = "当年度4月";
                this.CURR_PLAN_05M.Title = "当年度5月";
                this.CURR_PLAN_06M.Title = "当年度6月";
                this.CURR_PLAN_07M.Title = "当年度7月";
                this.CURR_PLAN_08M.Title = "当年度8月";
                this.CURR_PLAN_09M.Title = "当年度9月";
                this.CURR_PLAN_10M.Title = "当年度10月";
                this.CURR_PLAN_11M.Title = "当年度11月";
                this.CURR_PLAN_12M.Title = "当年度12月";
                this.CURR_PLAN_13M.Title = "当年度1月";
                this.CURR_PLAN_14M.Title = "当年度2月";
                this.CURR_PLAN_15M.Title = "当年度3月";
                this.NEXT_PLAN_04M.Title = "翌年度4月";
                this.NEXT_PLAN_05M.Title = "翌年度5月";
                this.NEXT_PLAN_06M.Title = "翌年度6月";
                this.NEXT_PLAN_07M.Title = "翌年度7月";
                this.NEXT_PLAN_08M.Title = "翌年度8月";
                this.NEXT_PLAN_09M.Title = "翌年度9月";
                this.NEXT_PLAN_10M.Title = "翌年度10月";
                this.NEXT_PLAN_11M.Title = "翌年度11月";
                this.NEXT_PLAN_12M.Title = "翌年度12月";
                this.NEXT_PLAN_13M.Title = "翌年度1月";
                this.NEXT_PLAN_14M.Title = "翌年度2月";
                this.NEXT_PLAN_15M.Title = "翌年度3月";
                this.NEX2_PLAN_04M.Title = "翌々年度4月";
                this.NEX2_PLAN_05M.Title = "翌々年度5月";
                this.NEX2_PLAN_06M.Title = "翌々年度6月";
                this.NEX2_PLAN_07M.Title = "翌々年度7月";
                this.NEX2_PLAN_08M.Title = "翌々年度8月";
                this.NEX2_PLAN_09M.Title = "翌々年度9月";
                this.NEX2_PLAN_10M.Title = "翌々年度10月";
                this.NEX2_PLAN_11M.Title = "翌々年度11月";
                this.NEX2_PLAN_12M.Title = "翌々年度12月";
                this.NEX2_PLAN_13M.Title = "翌々年度1月";
                this.NEX2_PLAN_14M.Title = "翌々年度2月";
                this.NEX2_PLAN_15M.Title = "翌々年度3月";
                // 列タイプを設定
                this.INTERNAL_EXPENSES.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_PLAN_04M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_PLAN_05M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_PLAN_06M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_PLAN_07M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_PLAN_08M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_PLAN_09M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_PLAN_10M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_PLAN_11M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_PLAN_12M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_PLAN_13M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_PLAN_14M.Type = ResultColumn.TYPE.CURRENCY;
                this.PREV_PLAN_15M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_PLAN_04M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_PLAN_05M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_PLAN_06M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_PLAN_07M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_PLAN_08M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_PLAN_09M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_PLAN_10M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_PLAN_11M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_PLAN_12M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_PLAN_13M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_PLAN_14M.Type = ResultColumn.TYPE.CURRENCY;
                this.CURR_PLAN_15M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_PLAN_04M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_PLAN_05M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_PLAN_06M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_PLAN_07M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_PLAN_08M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_PLAN_09M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_PLAN_10M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_PLAN_11M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_PLAN_12M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_PLAN_13M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_PLAN_14M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEXT_PLAN_15M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_PLAN_04M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_PLAN_05M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_PLAN_06M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_PLAN_07M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_PLAN_08M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_PLAN_09M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_PLAN_10M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_PLAN_11M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_PLAN_12M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_PLAN_13M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_PLAN_14M.Type = ResultColumn.TYPE.CURRENCY;
                this.NEX2_PLAN_15M.Type = ResultColumn.TYPE.CURRENCY;
                // 幅指定
                this.ROW_TITLE.Width = 100;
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
        public class L0102GridEdit : GridEditModel
        {

            #region プロパティ

            /// <summary>
            /// レコード番号
            /// </summary>
            public string ROWNUM { get; set; }

            /// <summary>
            /// レコード番号
            /// </summary>
            public string REC_NO { get; set; }

            /// <summary>
            /// 作成年月日
            /// </summary>
            public string PLAN_YM { get; set; }

            /// <summary>
            /// 作成年月日
            /// </summary>
            private string _ROW_TITLE;

            /// <summary>
            ///  作成年月日
            /// </summary>
            public string ROW_TITLE
            {
                get
                {
                    string val = !string.IsNullOrWhiteSpace(PLAN_YM) ? string.Format("({0})", PLAN_YM) : string.Empty;
                    return string.Format(RowTitle[int.Parse(ROWNUM)], val);
                }
                set { _ROW_TITLE = value; }
            }

            /// <summary>
            /// 内経費
            /// </summary>
            public string INTERNAL_EXPENSES { get; set; }

            /// <summary>
            /// 前年年度4月
            /// </summary>
            public string PREV_PLAN_04M { get; set; }

            /// <summary>
            /// 前年年度5月
            /// </summary>
            public string PREV_PLAN_05M { get; set; }

            /// <summary>
            /// 前年年度6月
            /// </summary>
            public string PREV_PLAN_06M { get; set; }

            /// <summary>
            /// 前年年度7月
            /// </summary>
            public string PREV_PLAN_07M { get; set; }

            /// <summary>
            /// 前年年度8月
            /// </summary>
            public string PREV_PLAN_08M { get; set; }

            /// <summary>
            /// 前年年度9月
            /// </summary>
            public string PREV_PLAN_09M { get; set; }

            /// <summary>
            /// 前年年度10月
            /// </summary>
            public string PREV_PLAN_10M { get; set; }

            /// <summary>
            /// 前年年度11月
            /// </summary>
            public string PREV_PLAN_11M { get; set; }

            /// <summary>
            /// 前年年度12月
            /// </summary>
            public string PREV_PLAN_12M { get; set; }

            /// <summary>
            /// 前年年度1月
            /// </summary>
            public string PREV_PLAN_13M { get; set; }

            /// <summary>
            /// 前年年度2月
            /// </summary>
            public string PREV_PLAN_14M { get; set; }

            /// <summary>
            /// 前年年度3月
            /// </summary>
            public string PREV_PLAN_15M { get; set; }

            /// <summary>
            /// 当年度4月
            /// </summary>
            public string CURR_PLAN_04M { get; set; }

            /// <summary>
            /// 当年度5月
            /// </summary>
            public string CURR_PLAN_05M { get; set; }

            /// <summary>
            /// 当年度6月
            /// </summary>
            public string CURR_PLAN_06M { get; set; }

            /// <summary>
            /// 当年度7月
            /// </summary>
            public string CURR_PLAN_07M { get; set; }

            /// <summary>
            /// 当年度8月
            /// </summary>
            public string CURR_PLAN_08M { get; set; }

            /// <summary>
            /// 当年度9月
            /// </summary>
            public string CURR_PLAN_09M { get; set; }

            /// <summary>
            /// 当年度10月
            /// </summary>
            public string CURR_PLAN_10M { get; set; }

            /// <summary>
            /// 当年度11月
            /// </summary>
            public string CURR_PLAN_11M { get; set; }

            /// <summary>
            /// 当年度12月
            /// </summary>
            public string CURR_PLAN_12M { get; set; }

            /// <summary>
            /// 当年度1月
            /// </summary>
            public string CURR_PLAN_13M { get; set; }

            /// <summary>
            /// 当年度2月
            /// </summary>
            public string CURR_PLAN_14M { get; set; }

            /// <summary>
            /// 当年度3月
            /// </summary>
            public string CURR_PLAN_15M { get; set; }

            /// <summary>
            /// 翌年度4月
            /// </summary>
            public string NEXT_PLAN_04M { get; set; }

            /// <summary>
            /// 翌年度5月
            /// </summary>
            public string NEXT_PLAN_05M { get; set; }

            /// <summary>
            /// 翌年度6月
            /// </summary>
            public string NEXT_PLAN_06M { get; set; }

            /// <summary>
            /// 翌年度7月
            /// </summary>
            public string NEXT_PLAN_07M { get; set; }

            /// <summary>
            /// 翌年度8月
            /// </summary>
            public string NEXT_PLAN_08M { get; set; }

            /// <summary>
            /// 翌年度9月
            /// </summary>
            public string NEXT_PLAN_09M { get; set; }

            /// <summary>
            /// 翌年度10月
            /// </summary>
            public string NEXT_PLAN_10M { get; set; }

            /// <summary>
            /// 翌年度11月
            /// </summary>
            public string NEXT_PLAN_11M { get; set; }

            /// <summary>
            /// 翌年度12月
            /// </summary>
            public string NEXT_PLAN_12M { get; set; }

            /// <summary>
            /// 翌年度1月
            /// </summary>
            public string NEXT_PLAN_13M { get; set; }

            /// <summary>
            /// 翌年度2月
            /// </summary>
            public string NEXT_PLAN_14M { get; set; }

            /// <summary>
            /// 翌年度3月
            /// </summary>
            public string NEXT_PLAN_15M { get; set; }

            /// <summary>
            /// 翌々年度4月
            /// </summary>
            public string NEX2_PLAN_04M { get; set; }

            /// <summary>
            /// 翌々年度5月
            /// </summary>
            public string NEX2_PLAN_05M { get; set; }

            /// <summary>
            /// 翌々年度6月
            /// </summary>
            public string NEX2_PLAN_06M { get; set; }

            /// <summary>
            /// 翌々年度7月
            /// </summary>
            public string NEX2_PLAN_07M { get; set; }

            /// <summary>
            /// 翌々年度8月
            /// </summary>
            public string NEX2_PLAN_08M { get; set; }

            /// <summary>
            /// 翌々年度9月
            /// </summary>
            public string NEX2_PLAN_09M { get; set; }

            /// <summary>
            /// 翌々年度10月
            /// </summary>
            public string NEX2_PLAN_10M { get; set; }

            /// <summary>
            /// 翌々年度11月
            /// </summary>
            public string NEX2_PLAN_11M { get; set; }

            /// <summary>
            /// 翌々年度12月
            /// </summary>
            public string NEX2_PLAN_12M { get; set; }

            /// <summary>
            /// 翌々年度1月
            /// </summary>
            public string NEX2_PLAN_13M { get; set; }

            /// <summary>
            /// 翌々年度2月
            /// </summary>
            public string NEX2_PLAN_14M { get; set; }

            /// <summary>
            /// 翌々年度3月
            /// </summary>
            public string NEX2_PLAN_15M { get; set; }

            #endregion

        }

        #endregion

    }
}
