using Pevewap.Core.Models;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// 固定資産設定一括アップロードモデル
    /// </summary>
    public class L0404Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件・登録項目
        /// </summary>
        public L0404Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0404Result Result { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0404Model()
        {
            this.Query = new L0404Query();
            this.Result = new L0404Result();
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件・登録項目
        /// </summary>
        public class L0404Query : QueryModel
        {

            #region プロパティ

            /// <summary>
            /// 遷移先画面ID
            /// </summary>
            public string REDIRECT_SCREEN_ID { get; set; }

            /// <summary>
            /// "U":アップロード、"D":ダウンロード
            /// </summary>
            public string UPDOWN_VALUE { get; set; }

            /// <summary>
            /// アップロードファイル名
            /// </summary>
            public string UPLOAD_FILE { get; set; }

            /// <summary>
            /// 一覧件数
            /// </summary>
            public int RESULT_COUNT { get; set; }

            /// <summary>
            /// エクセルエラー有無
            /// </summary>
            public bool IS_EXCEL_ERR { get; set; }

            /// <summary>
            /// 固定資産番号（引数）
            /// </summary>
            public string ASSETS_NO { get; set; }
            /// <summary>
            /// 版数（引数）
            /// </summary>
            public string REVISION { get; set; }

            /// <summary>
            /// 会社コード
            /// </summary>
            public string CCN { get; set; }

            /// <summary>
            /// 発注予算単位
            /// </summary>
            public string CONTRACT_BUDGET { get; set; }

            /// <summary>
            /// 発注予算単位名称
            /// </summary>
            public string CONTRACT_BUDGET_NAME { get; set; }

            /// <summary>
            /// 伝票番号
            /// </summary>
            public string ORDER_NUM { get; set; }

            /// <summary>
            /// 稟議決裁番号
            /// </summary>
            public string APPROVAL_NO { get; set; }

            /// <summary>
            /// 稟議枝番
            /// </summary>
            public string APPROVAL_BNO { get; set; }

            /// <summary>
            /// 案件名称
            /// </summary>
            public string SUBJECT_NAME { get; set; }

            /// <summary>
            /// 振分状況
            /// </summary>
            public string DIVIDED_STATUS { get; set; }

            /// <summary>
            /// 固定資産状況
            /// </summary>
            public string ASSETS_STATUS { get; set; }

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
            /// 固定資産 未振分
            /// </summary>
            public bool ASSETS_STATUS_UNDIVIDED { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0404Query()
            {
                this.UPDOWN_VALUE = "U";
            }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0404Result : GridModel
        {

            #region プロパティ

            public ResultColumn CONTRACT_BUDGET { get; set; }

            public ResultColumn CONTRACT_BUDGET_NAME { get; set; }

            public ResultColumn APPROVAL_NO { get; set; }

            public ResultColumn APPROVAL_BNO { get; set; }

            public ResultColumn ORDER_NUM { get; set; }

            public ResultColumn ITEM { get; set; }

            public ResultColumn ITEM_DESCRIPTION { get; set; }

            public ResultColumn QTY_ORD { get; set; }

            public ResultColumn ORD_AMT { get; set; }

            public ResultColumn CHECKED_AMT { get; set; }

            public ResultColumn DIVIDED_AMT_SUM { get; set; }

            public ResultColumn UN_DIVIDED_AMT { get; set; }

            public ResultColumn CHECKED_DATE { get; set; }

            public ResultColumn VENDOR { get; set; }

            public ResultColumn VENDOR_NAME { get; set; }

            public ResultColumn ASSETS_NO_LIST { get; set; }

            public ResultColumn ASSETS_NO { get; set; }

            public ResultColumn REVISION { get; set; }

            public ResultColumn ASSETS_NAME { get; set; }

            public ResultColumn STATUS { get; set; }

            public ResultColumn STATUS_NAME { get; set; }

            public ResultColumn EXPENSES_FLAG { get; set; }

            public ResultColumn MODEL_NUMBER { get; set; }

            public ResultColumn LARGE_CLASS_CODE { get; set; }

            public ResultColumn LARGE_CLASS_NAME { get; set; }

            public ResultColumn MIDDLE_CLASS_CODE { get; set; }

            public ResultColumn MIDDLE_CLASS_NAME { get; set; }

            public ResultColumn SMALL_CLASS_CODE { get; set; }

            public ResultColumn SMALL_CLASS_NAME { get; set; }

            public ResultColumn ASSETS_USE_DTL_CODE { get; set; }

            public ResultColumn ASSETS_USE_DTL_NAME { get; set; }

            public ResultColumn ASSETS_ACCOUNT_CODE { get; set; }

            public ResultColumn ASSETS_ACCOUNT_NAME { get; set; }

            public ResultColumn MAIN_VENDOR_CODE { get; set; }

            public ResultColumn MAIN_VENDOR_NAME { get; set; }

            public ResultColumn DIVIDED_AMT { get; set; }

            public ResultColumn REMARKS { get; set; }

            public ResultColumn ASSETS_NO_LINK { get; set; }

            public ResultColumn ERR_INFO { get; set; }

            public int UpdateCount { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0404Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
                initResultColumns();
                //リストの列ヘッダータイトルを設定する。
                this.ORDER_NUM.Title = "伝票番号";
                this.ITEM_DESCRIPTION.Title = "品名";
                this.QTY_ORD.Title = "数量";
                this.ORD_AMT.Title = "伝票金額";
                this.CHECKED_AMT.Title = "検収金額";
                this.DIVIDED_AMT_SUM.Title = "振分金額合計";
                this.UN_DIVIDED_AMT.Title = "未振分金額";
                this.CHECKED_DATE.Title = "最終検収日";
                this.VENDOR_NAME.Title = "仕入先名";
                this.ASSETS_NO_LIST.Title = "固定資産番号（W/F連携）";
                this.ASSETS_NO.Title = "固定資産番号";
                this.REVISION.Title = "版数";
                this.ASSETS_NAME.Title = "固定資産名";
                this.STATUS_NAME.Title = "ステータス名";
                this.EXPENSES_FLAG.Title = "経費";
                this.MODEL_NUMBER.Title = "機番";
                this.LARGE_CLASS_NAME.Title = "用途種類大分類名";
                this.MIDDLE_CLASS_NAME.Title = "用途種類中分類名";
                this.SMALL_CLASS_NAME.Title = "用途種類小分類名";
                this.ASSETS_USE_DTL_NAME.Title = "用途内訳名";
                this.ASSETS_ACCOUNT_NAME.Title = "固定資産勘定科目名";
                this.MAIN_VENDOR_NAME.Title = "代表取引先名";
                this.DIVIDED_AMT.Title = "振分金額";
                this.REMARKS.Title = "振分備考";
                this.ERR_INFO.Title = "エラー情報";
                //列の位置
                this.ORDER_NUM.Align = ResultColumn.ALIGN.CENTER;
                this.CHECKED_DATE.Align = ResultColumn.ALIGN.CENTER;
                this.ASSETS_NO.Align = ResultColumn.ALIGN.CENTER;
                this.REVISION.Align = ResultColumn.ALIGN.CENTER;
                this.STATUS_NAME.Align = ResultColumn.ALIGN.CENTER;
                this.EXPENSES_FLAG.Align = ResultColumn.ALIGN.CENTER;
                // 列の非表示
                this.CONTRACT_BUDGET.Visible = false;
                this.CONTRACT_BUDGET_NAME.Visible = false;
                this.APPROVAL_NO.Visible = false;
                this.APPROVAL_BNO.Visible = false;
                this.ITEM.Visible = false;
                this.VENDOR.Visible = false;
                this.STATUS.Visible = false;
                this.LARGE_CLASS_CODE.Visible = false;
                this.MIDDLE_CLASS_CODE.Visible = false;
                this.SMALL_CLASS_CODE.Visible = false;
                this.ASSETS_USE_DTL_CODE.Visible = false;
                this.ASSETS_ACCOUNT_CODE.Visible = false;
                this.MAIN_VENDOR_CODE.Visible = false;
                this.ASSETS_NO_LINK.Visible = false;
                this.ERR_INFO.Visible = false;
                // 列のタイプを指定
                this.QTY_ORD.Type = ResultColumn.TYPE.CURRENCY;
                this.ORD_AMT.Type = ResultColumn.TYPE.CURRENCY;
                this.CHECKED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                this.DIVIDED_AMT_SUM.Type = ResultColumn.TYPE.CURRENCY;
                this.UN_DIVIDED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                this.DIVIDED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                //リンクキーの設定
                this.ASSETS_NO.LinkKey = this.ASSETS_NO_LINK.Name;
                //EXCELで編集可能かどうか
                this.ORDER_NUM.CanEditForExcel = true;
                this.ASSETS_NO.CanEditForExcel = true;
                this.REVISION.CanEditForExcel = true;
                this.DIVIDED_AMT.CanEditForExcel = true;
                this.REMARKS.CanEditForExcel = true;
                this.CONTRACT_BUDGET.VisibleForSetUp = false;
                this.CONTRACT_BUDGET_NAME.VisibleForSetUp = false;
                this.APPROVAL_NO.VisibleForSetUp = false;
                this.APPROVAL_BNO.VisibleForSetUp = false;
                this.ITEM.VisibleForSetUp = false;
                this.VENDOR.VisibleForSetUp = false;
                this.STATUS.VisibleForSetUp = false;
                this.LARGE_CLASS_CODE.VisibleForSetUp = false;
                this.MIDDLE_CLASS_CODE.VisibleForSetUp = false;
                this.SMALL_CLASS_CODE.VisibleForSetUp = false;
                this.ASSETS_USE_DTL_CODE.VisibleForSetUp = false;
                this.ASSETS_ACCOUNT_CODE.VisibleForSetUp = false;
                this.MAIN_VENDOR_CODE.VisibleForSetUp = false;
                this.ASSETS_NO_LINK.VisibleForSetUp = false;
                this.ERR_INFO.VisibleForSetUp = false;
            }

            #endregion

        }

        /// <summary>
        /// 画面受け渡しパラメータ
        /// </summary>
        public class L0404Param
        {

            #region プロパティ

            /// <summary>
            /// 予算単位
            /// </summary>
            public string BUDGET_UM { get; set; }

            /// <summary>
            /// 稟議決裁番号
            /// </summary>
            public string APPROVAL_NO { get; set; }

            /// <summary>
            /// 稟議枝番
            /// </summary>
            public string APPROVAL_BNO { get; set; }

            #endregion

        }

        #endregion

    }
}