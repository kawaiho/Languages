using Pevewap.Core.Const;
using Pevewap.Core.Models;
using System;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// L0301Model
    /// </summary>
    public class L0301Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件
        /// </summary>
        public L0301Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0301Result Result { get; set; }

        /// <summary>
        /// 選択（チェックボックス）
        /// </summary>
        public List<string> SelectedKeys { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0301Model()
        {
            this.Query = new L0301Query();
            this.Result = new L0301Result();
            this.SelectedKeys = new List<string>();
        }

        #endregion

        #region 検索条件クラス

        /// <summary>
        /// 検索条件
        /// </summary>
        public class L0301Query : QueryModel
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
            /// 参照可能発注予算単位
            /// </summary>
            public string[] RefIssueBudget { get; set; }

            /// <summary>
            /// 今年度
            /// </summary>
            public string CurrentYear { get; set; }

            /// <summary>
            /// ステータスコード
            /// </summary>
            public CodeMasterModel StatusCode { get; set; }

            /// <summary>
            /// 見積添付ファイルパス
            /// </summary>
            public string AttachedFilePath { get; set; }

            /// <summary>
            /// PDFファイル名
            /// </summary>
            public string PDF_FILENAME { get; set; }

            /// <summary>
            /// 予算単位(パラメータ受取り用)
            /// </summary>
            public string BUDGET_UM { get; set; }

            /// <summary>
            /// 起案予算単位
            /// </summary>
            public string DRAFT_BUDGET { get; set; }

            /// <summary>
            /// 起案予算単位名
            /// </summary>
            public string DRAFT_BUDGET_NAME { get; set; }

            /// <summary>
            /// 発注予算単位
            /// </summary>
            public string CONTRACT_BUDGET { get; set; }

            /// <summary>
            /// 発注予算単位名
            /// </summary>
            public string CONTRACT_BUDGET_NAME { get; set; }

            /// <summary>
            /// 事業計画番号
            /// </summary>
            public string BUSINESS_PLAN_NO { get; set; }

            /// <summary>
            /// 計画名称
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
            /// 稟議名称
            /// </summary>
            public string APPROVAL_NAME { get; set; }

            /// <summary>
            /// 検収基準
            /// </summary>
            public string VCH_BASIS_FLAG { get; set; }

            /// <summary>
            /// 検収状況 未検収
            /// </summary>
            public bool CHECKED_FLAG_NOT_ACCEPTANCE { get; set; }

            /// <summary>
            /// 検収状況 一部検収済
            /// </summary>
            public bool CHECKED_FLAG_SOME_ACCEPTANCE { get; set; }

            /// <summary>
            /// 検収状況 検収完了
            /// </summary>
            public bool CHECKED_FLAG_ACCEPTANCE { get; set; }

            /// <summary>
            /// 検収状況
            /// </summary>
            public string CHECKED_FLAG { get; set; }

            /// <summary>
            /// 検収月
            /// </summary>
            public string CHECKED_DATE_FROM { get; set; }

            /// <summary>
            /// 検収月
            /// </summary>
            public string CHECKED_DATE_FROM_DISPLAY
            {
                get
                {
                    return (string.IsNullOrWhiteSpace(CHECKED_DATE_FROM) || CHECKED_DATE_FROM.Length < 6) ? string.Empty : CHECKED_DATE_FROM.Substring(0, 4) + "/" + CHECKED_DATE_FROM.Substring(4, 2);
                }
                set
                {
                    if (string.IsNullOrWhiteSpace(value))
                        CHECKED_DATE_FROM = string.Empty;
                    else
                        CHECKED_DATE_FROM = value.Replace("/", "");
                }
            }

            /// <summary>
            /// 検収月
            /// </summary>
            public string CHECKED_DATE_TO { get; set; }

            /// <summary>
            /// 検収月
            /// </summary>
            public string CHECKED_DATE_TO_DISPLAY
            {
                get
                {
                    return (string.IsNullOrWhiteSpace(CHECKED_DATE_TO) || CHECKED_DATE_TO.Length < 6) ? string.Empty : CHECKED_DATE_TO.Substring(0, 4) + "/" + CHECKED_DATE_TO.Substring(4, 2);
                }
                set
                {
                    if (string.IsNullOrWhiteSpace(value))
                        CHECKED_DATE_TO = string.Empty;
                    else
                        CHECKED_DATE_TO = value.Replace("/", "");
                }
            }

            /// <summary>
            /// 振分状況 未振分
            /// </summary>
            public bool DIVIDED_STATUS_UNDIVIDED { get; set; }

            /// <summary>
            /// 振分状況 一部振分済
            /// </summary>
            public bool DIVIDED_STATUS_SOME_DIVIDED { get; set; }

            /// <summary>
            /// 振分状況 振分完了
            /// </summary>
            public bool DIVIDED_STATUS_DIVIDED { get; set; }

            /// <summary>
            /// 振分状況
            /// </summary>
            public string DIVIDED_STATUS { get; set; }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0301Result : GridModel
        {

            #region プロパティ

            /// <summary>稟議決済番号 </summary>
            public ResultColumn L302_APPROVAL_NO { get; set; }

            /// <summary>枝番 </summary>
            public ResultColumn L302_APPROVAL_BNO { get; set; }

            /// <summary>稟議種別 </summary>
            public ResultColumn L302_APPROVAL_TYPE { get; set; }

            /// <summary>稟議種別名称 </summary>
            public ResultColumn L302_APPROVAL_TYPE_NAME { get; set; }

            /// <summary>案件名称 </summary>
            public ResultColumn L302_SUBJECT_NAME { get; set; }

            /// <summary>発注予算単位 </summary>
            public ResultColumn L302_CONTRACT_BUDGET { get; set; }

            /// <summary>発注予算単位名称</summary>
            public ResultColumn L302_CONTRACT_BUDGET_NAME { get; set; }

            /// <summary>伝票種別 </summary>
            public ResultColumn L302_ORDER_TYPE { get; set; }

            /// <summary>伝票番号 </summary>
            public ResultColumn L302_ORDER_NUM { get; set; }

            /// <summary>伝票番号（検収状況リンク用） </summary>
            public ResultColumn ORDER_NUM_LINK_CHECKED_FLAG { get; set; }

            /// <summary>伝票番号（振分状況用） </summary>
            public ResultColumn ORDER_NUM_LINK_DIVIDED_STATUS { get; set; }

            /// <summary>品番 </summary>
            public ResultColumn L302_ITEM { get; set; }

            /// <summary>版数 </summary>
            public ResultColumn L302_REVISION { get; set; }

            /// <summary>品名/備考 </summary>
            public ResultColumn L302_ITEM_DESCRIPTION { get; set; }

            /// <summary>経費 </summary>
            public ResultColumn L302_EXPENSES_CNT { get; set; }

            /// <summary>納期 </summary>
            public ResultColumn L302_REQD_DATE { get; set; }

            /// <summary>検収状況 </summary>
            public ResultColumn L302_CHECKED_FLAG { get; set; }

            /// <summary>検収状況名称 </summary>
            public ResultColumn L302_CHECKED_FLAG_NAME { get; set; }

            /// <summary>受入日 </summary>
            public ResultColumn L302_REC_DATE { get; set; }

            /// <summary>振分 </summary>
            public ResultColumn A120_DIVIDED_STATUS { get; set; }

            /// <summary>振分 </summary>
            public ResultColumn A120_DIVIDED_STATUS_NAME { get; set; }

            /// <summary>振分実績日 </summary>
            public ResultColumn L209_DIVIDED_DATE { get; set; }

            /// <summary>伝票金額</summary>
            public ResultColumn L302_ORD_AMT { get; set; }

            /// <summary>受入金額 </summary>
            public ResultColumn L302_BUY_AMT { get; set; }

            /// <summary>振分金額 </summary>
            public ResultColumn L302_DIVIDED_AMT { get; set; }

            /// <summary>検収基準</summary>
            public ResultColumn L302_VCH_BASIS_FLAG { get; set; }

            /// <summary>検収基準名称</summary>
            public ResultColumn L302_VCH_BASIS_FLAG_NAME { get; set; }

            /// <summary>仕入先コード</summary>
            public ResultColumn L302_VENDOR { get; set; }

            /// <summary>仕入先名称</summary>
            public ResultColumn L302_VENDOR_NAME { get; set; }

            /// <summary> 見積番号</summary>
            public ResultColumn L302_RQT_NO { get; set; }

            /// <summary>見積添付ファイル</summary>
            public ResultColumn L302_RQT_FILE { get; set; }

            /// <summary>見積添付ファイル</summary>
            public ResultColumn RQT_FILE_OPEN { get; set; }

            /// <summary>特記事項</summary>
            public ResultColumn L302_REMARKS { get; set; }

            /// <summary>見積添付ファイルオープン(オープン可／不可)/// </summary>
            public ResultColumn DISABLED { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0301Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
                initResultColumns();
                // 項目名を設定
                this.L302_APPROVAL_NO.Title = "稟議決済番号";
                this.L302_APPROVAL_BNO.Title = "稟議枝番";
                this.L302_APPROVAL_TYPE_NAME.Title = "稟議種別";
                this.L302_SUBJECT_NAME.Title = "案件名称";
                this.L302_CONTRACT_BUDGET.Title = "発注予算単位";
                this.L302_CONTRACT_BUDGET_NAME.Title = "発注予算単位名称";
                this.L302_ORDER_TYPE.Title = "伝票種別";
                this.L302_ORDER_NUM.Title = "伝票番号";
                this.L302_ITEM.Title = "品番";
                this.L302_REVISION.Title = "版数";
                this.L302_ITEM_DESCRIPTION.Title = "品名/備考";
                this.L302_EXPENSES_CNT.Title = "経費";
                this.L302_REQD_DATE.Title = "納期";
                this.L302_CHECKED_FLAG_NAME.Title = "検収／受入状況";
                this.L302_REC_DATE.Title = "検収／受入実績日（最終）";
                this.A120_DIVIDED_STATUS_NAME.Title = "振分状況";
                this.L209_DIVIDED_DATE.Title = "振分実績日（最終）";
                this.L302_ORD_AMT.Title = "伝票金額";
                this.L302_BUY_AMT.Title = "検収／受入金額";
                this.L302_DIVIDED_AMT.Title = "振分金額";
                this.L302_VCH_BASIS_FLAG_NAME.Title = "検収基準";
                this.L302_VENDOR.Title = "仕入先コード";
                this.L302_VENDOR_NAME.Title = "仕入先";
                this.L302_RQT_NO.Title = "見積番号";
                this.L302_RQT_FILE.Title = "見積添付ファイル";
                this.L302_REMARKS.Title = "特記事項";
                //列タイプを設定
                this.L302_ORD_AMT.Type = ResultColumn.TYPE.CURRENCY;
                this.L302_BUY_AMT.Type = ResultColumn.TYPE.CURRENCY;
                this.L302_DIVIDED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                this.RQT_FILE_OPEN.Type = ResultColumn.TYPE.BUTTON;
                // 列幅
                // 稟議決済番号
                this.L302_APPROVAL_NO.Width = 40;
                // 稟議枝番
                this.L302_APPROVAL_BNO.Width = 20;
                // 稟議種別名称
                this.L302_APPROVAL_TYPE_NAME.Width = 40;
                // 案件名称
                this.L302_SUBJECT_NAME.Width = 100;
                // 発注予算単位
                this.L302_CONTRACT_BUDGET.Width = 40;
                // 伝票番号
                this.L302_ORDER_NUM.Width = 100;
                // 品名/備考 
                this.L302_ITEM_DESCRIPTION.Width = 200;
                // 経費
                this.L302_EXPENSES_CNT.Width = 10;
                // 納期
                this.L302_REQD_DATE.Width = 100;
                // 検収状況名称
                this.L302_CHECKED_FLAG_NAME.Width = 10;
                // 検収実績日（最終）
                this.L302_REC_DATE.Width = 60;
                // 振分状況名称
                this.A120_DIVIDED_STATUS_NAME.Width = 10;
                // 振分実績日（最終）
                this.L209_DIVIDED_DATE.Width = 60;
                // 伝票金額
                this.L302_ORD_AMT.Width = 50;
                // 検収／受入金額
                this.L302_BUY_AMT.Width = 50;
                // 振分金額
                this.L302_DIVIDED_AMT.Width = 50;
                // 検収基準
                this.L302_VCH_BASIS_FLAG_NAME.Width = 30;
                // 仕入先コード
                this.L302_VENDOR.Width = 50;
                // 仕入先
                this.L302_VENDOR_NAME.Width = 100;
                // 見積番号
                this.L302_RQT_NO.Width = 50;
                // 見積添付ファイル
                this.L302_RQT_FILE.Width = 100;
                // 見積添付ファイルOpen
                this.RQT_FILE_OPEN.Width = 30;
                // 特記事項
                this.L302_REMARKS.Width = 200;
                // 横位置
                this.L302_APPROVAL_NO.Align = ResultColumn.ALIGN.CENTER;            // 稟議決裁番号
                this.L302_APPROVAL_BNO.Align = ResultColumn.ALIGN.CENTER;           // 稟議枝番
                this.L302_CONTRACT_BUDGET.Align = ResultColumn.ALIGN.CENTER;        // 発注予算単位
                this.L302_ORDER_NUM.Align = ResultColumn.ALIGN.CENTER;              // 伝票番号
                this.L302_EXPENSES_CNT.Align = ResultColumn.ALIGN.CENTER;           // 経費
                this.L302_REQD_DATE.Align = ResultColumn.ALIGN.CENTER;              // 納期
                this.L302_CHECKED_FLAG_NAME.Align = ResultColumn.ALIGN.CENTER;      // 検収状況名称
                this.L302_REC_DATE.Align = ResultColumn.ALIGN.CENTER;               // 検収実績日（最終）
                this.A120_DIVIDED_STATUS_NAME.Align = ResultColumn.ALIGN.CENTER;    // 振分状況名称
                this.L209_DIVIDED_DATE.Align = ResultColumn.ALIGN.CENTER;           // 振分実績日（最終）
                this.L302_VCH_BASIS_FLAG_NAME.Align = ResultColumn.ALIGN.CENTER;    // 検収基準
                this.L302_VENDOR.Align = ResultColumn.ALIGN.CENTER;                 // 仕入先コード
                this.L302_RQT_NO.Align = ResultColumn.ALIGN.CENTER;                 // 見積番号
                this.RQT_FILE_OPEN.Align = ResultColumn.ALIGN.CENTER;               // 見積添付ファイルOpenボタン
                //リンクキーの設定
                // 検収状況(検収状況照会画面)
                this.L302_CHECKED_FLAG_NAME.LinkKey = this.ORDER_NUM_LINK_CHECKED_FLAG.Name;
                // 振分状況(稟議決裁固定資産設定画面)
                this.A120_DIVIDED_STATUS_NAME.LinkKey = this.ORDER_NUM_LINK_DIVIDED_STATUS.Name;
                // 非表示項目を設定
                this.L302_APPROVAL_TYPE.Visible = false;            // 稟議種別
                this.L302_CONTRACT_BUDGET_NAME.Visible = false;     // 発注予算名称
                this.L302_ORDER_TYPE.Visible = false;               // 伝票種別
                this.L302_ITEM.Visible = false;                     // 品番
                this.L302_REVISION.Visible = false;                 // 版数
                this.L302_VCH_BASIS_FLAG.Visible = false;           // 検収基準
                this.L302_CHECKED_FLAG.Visible = false;             // 検収状況
                this.A120_DIVIDED_STATUS.Visible = false;           // 振分状況
                this.DISABLED.Visible = false;                      // 非活性フラグ
                this.ORDER_NUM_LINK_CHECKED_FLAG.Visible = false;   // 検収状況リンク用伝票番号
                this.ORDER_NUM_LINK_DIVIDED_STATUS.Visible = false; // 振分状況リンク用伝票番号
                // 出力設定非表示項目
                this.L302_APPROVAL_TYPE.VisibleForSetUp = false;            // 稟議種別
                this.L302_CONTRACT_BUDGET_NAME.VisibleForSetUp = false;     // 発注予算名称
                this.L302_ORDER_TYPE.VisibleForSetUp = false;               // 伝票種別
                this.L302_ITEM.VisibleForSetUp = false;                     // 品番
                this.L302_REVISION.VisibleForSetUp = false;                 // 版数
                this.L302_VCH_BASIS_FLAG.VisibleForSetUp = false;           // 検収基準
                this.L302_CHECKED_FLAG.VisibleForSetUp = false;             // 検収状況
                this.A120_DIVIDED_STATUS.VisibleForSetUp = false;           // 振分状況
                this.DISABLED.VisibleForSetUp = false;                      // 非活性フラグ
                this.RQT_FILE_OPEN.VisibleForSetUp = false;                 // ファイルオープンボタン
                this.ORDER_NUM_LINK_CHECKED_FLAG.VisibleForSetUp = false;   // 検収状況リンク用伝票番号
                this.ORDER_NUM_LINK_DIVIDED_STATUS.VisibleForSetUp = false; // 振分状況リンク用伝票番号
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