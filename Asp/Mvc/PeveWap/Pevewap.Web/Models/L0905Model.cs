using Pevewap.Core.Models;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// 固定資産検索画面モデル
    /// </summary>
    public class L0905Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件
        /// </summary>
        public L0905Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0905Result Result { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0905Model()
        {
            this.Query = new L0905Query();
            this.Result = new L0905Result();
            base.HeaderType = Core.Models.BaseModel.HEADER_TYPE.DialogList;
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件・登録項目
        /// </summary>
        public class L0905Query : QueryModel
        {

            #region プロパティ

            /// <summary>
            /// 選択項目：固定資産番号
            /// </summary>
            public string O_ASSETS_NO { get; set; }

            /// <summary>
            /// 選択項目：版数
            /// </summary>
            public string O_REVISION { get; set; }

            /// <summary>
            /// 選択項目：固定資産名
            /// </summary>
            public string O_ASSETS_NAME { get; set; }

            /// <summary>
            /// 選択項目：機番
            /// </summary>
            public string O_MODEL_NUMBER { get; set; }

            /// <summary>
            /// 選択項目：金額
            /// </summary>
            public string O_AMOUNT { get; set; }

            /// <summary>
            /// 選択項目：稟議決済番号
            /// </summary>
            public string O_APPROVAL_NO { get; set; }

            /// <summary>
            /// 選択項目：稟議決済枝番
            /// </summary>
            public string O_APPROVAL_BNO { get; set; }

            /// <summary>
            /// リクエスト保持:ステータス
            /// </summary>
            public string R_STATUS { get; set; }

            /// <summary>
            /// 遷移先画面ID
            /// </summary>
            public string REDIRECT_SCREEN_ID { get; set; }

            /// <summary>
            /// 遷移元コントロール
            /// </summary>
            public string REDIRECT_SRC { get; set; }

            /// <summary>
            /// 固定資産番号
            /// </summary>
            public string ASSETS_NO { get; set; }

            /// <summary>
            /// 固定資産番号検索方法
            /// </summary>
            public string ASSETS_NO_SRCH_METHOD { get; set; }

            /// <summary>
            /// 版数
            /// </summary>
            public string REVISION { get; set; }

            /// <summary>
            /// ステータス
            /// </summary>
            public string STATUS { get; set; }

            /// <summary>
            /// 作成元
            /// </summary>
            public string ASSETS_SRC { get; set; }

            /// <summary>
            /// 固定資産名
            /// </summary>
            public string ASSETS_NAME { get; set; }

            /// <summary>
            /// 固定資産名検索方法
            /// </summary>
            public string ASSETS_NAME_SRCH_METHOD { get; set; }

            /// <summary>
            /// 備考
            /// </summary>
            public string REMARKS { get; set; }

            /// <summary>
            /// 備考検索方法
            /// </summary>
            public string REMARKS_SRCH_METHOD { get; set; }

            /// <summary>
            /// 償却予定期間開始
            /// </summary>
            public string REPAY_EXPECTED_FROM { get; set; }

            /// <summary>
            /// 償却予定期間終了
            /// </summary>
            public string REPAY_EXPECTED_TO { get; set; }

            /// <summary>
            /// 償却期間開始
            /// </summary>
            public string REPAY_FROM { get; set; }

            /// <summary>
            /// 償却期間終了
            /// </summary>
            public string REPAY_TO { get; set; }

            /// <summary>
            /// 計画部門
            /// </summary>
            public string PLAN_BUMON_CODE { get; set; }

            /// <summary>
            /// 計画部門名称
            /// </summary>
            public string PLAN_BUMON_NAME { get; set; }

            /// <summary>
            /// 管理部門
            /// </summary>
            public string BUMON_CODE { get; set; }

            /// <summary>
            /// 管理部門名称
            /// </summary>
            public string BUMON_NAME { get; set; }

            /// <summary>
            /// 機番
            /// </summary>
            public string MODEL_NUMBER { get; set; }

            /// <summary>
            /// 機番検索方法
            /// </summary>
            public string MODEL_NUMBER_SRCH_METHOD { get; set; }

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
            /// 伝票番号
            /// </summary>
            public string PO_NUM { get; set; }

            /// <summary>
            /// 予算単位
            /// </summary>
            public string BUDGET_UM { get; set; }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0905Result : GridModel
        {

            #region プロパティ

            /// <summary>
            /// ステータス名
            /// [STATUS_NAME]
            /// </summary>
            public ResultColumn STATUS_NAME { get; set; }

            /// <summary>
            /// 連携ファイル出力日時
            /// [C_L210D.FILE_OUT_DATE]
            /// </summary>
            public ResultColumn L201_FILE_OUT_DATE { get; set; }

            /// <summary>
            /// 固定資産作成元
            /// [ASSETS_SRC_NAME]
            /// </summary>
            public ResultColumn ASSETS_SRC_NAME { get; set; }

            /// <summary>
            /// 固定資産番号
            /// [C_L210D.ASSETS_NO]
            /// </summary>
            public ResultColumn L210_ASSETS_NO { get; set; }

            /// <summary>
            /// 版数
            /// [C_L210D.REVISION]
            /// </summary>
            public ResultColumn L210_REVISION { get; set; }

            /// <summary>
            /// 固定資産名称
            /// [C_L210D.ASSETS_NAME]
            /// </summary>
            public ResultColumn L210_ASSETS_NAME { get; set; }

            /// <summary>
            /// 金額
            /// [C_L210D.AMOUNT]
            /// </summary>
            public ResultColumn L210_AMOUNT { get; set; }

            /// <summary>
            /// 稟議決裁番号
            /// [C_L210D.APPROVAL_NO]
            /// </summary>
            public ResultColumn L210_APPROVAL_NO { get; set; }

            /// <summary>
            /// 稟議枝番
            /// [C_L210D.APPROVAL_BNO]
            /// </summary>
            public ResultColumn L210_APPROVAL_BNO { get; set; }

            /// <summary>
            /// 稟議決裁名称
            /// [C_L206D.SUBJECT_NAME]
            /// </summary>
            public ResultColumn L206_SUBJECT_NAME { get; set; }

            /// <summary>
            /// 機番
            /// [C_L210D.MODEL_NUMBER]
            /// </summary>
            public ResultColumn L210_MODEL_NUMBER { get; set; }

            /// <summary>
            /// 計画部門コード
            /// [C_L210D.PLAN_BUMON_CODE]
            /// </summary>
            public ResultColumn L210_PLAN_BUMON_CODE { get; set; }

            /// <summary>
            /// 計画部門名称
            /// [C_L210D.PLAN_BUMON_NAME]
            /// </summary>
            public ResultColumn L210_PLAN_BUMON_NAME { get; set; }

            /// <summary>
            /// 管理部門コード
            /// [C_L210D.BUMON_CODE]
            /// </summary>
            public ResultColumn L210_BUMON_CODE { get; set; }

            /// <summary>
            /// 管理部門名称
            /// [C_L210D.BUMON_NAME]
            /// </summary>
            public ResultColumn L210_BUMON_NAME { get; set; }

            /// <summary>
            /// 事務所名
            /// [L00023.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn OFFICE_NAME { get; set; }

            /// <summary>
            /// 補助金区分名
            /// [L00024.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn SUBSIDY_NAME { get; set; }

            /// <summary>
            /// 償却開始予定日
            /// [C_L210D.REPAY_EXPECTED_DATE]
            /// </summary>
            public ResultColumn L210_REPAY_EXPECTED_DATE { get; set; }

            /// <summary>
            /// 償却開始日
            /// [C_L210D.REPAY_DATE]
            /// </summary>
            public ResultColumn L210_REPAY_DATE { get; set; }

            /// <summary>
            /// 用途種類大分類名
            /// [L00027.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn LARGE_CLASS_NAME { get; set; }

            /// <summary>
            /// 用途種類中分類名
            /// [L00028.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn MIDDLE_CLASS_NAME { get; set; }

            /// <summary>
            /// 用途種類小分類名
            /// [L00029.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn SMALL_CLASS_NAME { get; set; }

            /// <summary>
            /// 用途内訳名
            /// [L00025.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn ASSETS_USE_DTL_NAME { get; set; }

            /// <summary>
            /// 固定資産勘定科目名
            /// [L00026.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn ASSETS_ACCOUNT_NAME { get; set; }

            /// <summary>
            /// 仕入先名
            /// [VEN_LOC.NAME]
            /// </summary>
            public ResultColumn VENDOR_NAME { get; set; }

            /// <summary>
            /// 備考
            /// [C_L210D.REMARKS]
            /// </summary>
            public ResultColumn L210_REMARKS { get; set; }

            /// <summary>
            /// ステータス
            /// [C_L210D.STATUS]
            /// </summary>
            public ResultColumn L201_STATUS { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0905Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
                //カラムリストを初期化
                initResultColumns();
                //リストの列ヘッダータイトルを設定する。
                this.STATUS_NAME.Title = "ステータス";
                this.L201_FILE_OUT_DATE.Title = "連携ファイル出力日時";
                this.ASSETS_SRC_NAME.Title = "作成元";
                this.L210_ASSETS_NO.Title = "固定資産番号";
                this.L210_REVISION.Title = "版数";
                this.L210_ASSETS_NAME.Title = "固定資産名";
                this.L210_AMOUNT.Title = "金額";
                this.L210_APPROVAL_NO.Title = "稟議決裁番号";
                this.L210_APPROVAL_BNO.Title = "枝番";
                this.L206_SUBJECT_NAME.Title = "稟議決裁名";
                this.L210_MODEL_NUMBER.Title = "機番";
                this.L210_PLAN_BUMON_CODE.Title = "計画部門";
                this.L210_PLAN_BUMON_NAME.Title = "計画部門名";
                this.L210_BUMON_CODE.Title = "管理部門";
                this.L210_BUMON_NAME.Title = "管理部門名";
                this.OFFICE_NAME.Title = "事務所名";
                this.SUBSIDY_NAME.Title = "補助金区分名";
                this.L210_REPAY_EXPECTED_DATE.Title = "償却予定日";
                this.L210_REPAY_DATE.Title = "償却開始日";
                this.LARGE_CLASS_NAME.Title = "用途種類大分類";
                this.MIDDLE_CLASS_NAME.Title = "用途種類中分類";
                this.SMALL_CLASS_NAME.Title = "用途種類小分類";
                this.ASSETS_USE_DTL_NAME.Title = "用途内訳名";
                this.ASSETS_ACCOUNT_NAME.Title = "固定資産勘定科目";
                this.VENDOR_NAME.Title = "代表取引先";
                this.L210_REMARKS.Title = "備考";
                // 列の非表示
                this.L201_STATUS.Visible = false;
                //項目選択対象外
                this.L201_STATUS.VisibleForSetUp = false;
                //表示位置
                this.L201_FILE_OUT_DATE.Align = ResultColumn.ALIGN.CENTER;
                this.ASSETS_SRC_NAME.Align = ResultColumn.ALIGN.CENTER;
                this.L210_ASSETS_NO.Align = ResultColumn.ALIGN.CENTER;
                this.L210_REVISION.Align = ResultColumn.ALIGN.CENTER;
                this.L210_APPROVAL_NO.Align = ResultColumn.ALIGN.CENTER;
                this.L210_APPROVAL_BNO.Align = ResultColumn.ALIGN.CENTER;
                this.L210_MODEL_NUMBER.Align = ResultColumn.ALIGN.CENTER;
                this.L210_PLAN_BUMON_CODE.Align = ResultColumn.ALIGN.CENTER;
                this.L210_BUMON_CODE.Align = ResultColumn.ALIGN.CENTER;
                this.L210_REPAY_EXPECTED_DATE.Align = ResultColumn.ALIGN.CENTER;
                this.L210_REPAY_DATE.Align = ResultColumn.ALIGN.CENTER;
                //列タイプを設定
                this.L210_AMOUNT.Type = ResultColumn.TYPE.CURRENCY;
                this.L210_REPAY_EXPECTED_DATE.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                this.L210_REPAY_DATE.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                //ソートキーの設定
                this.STATUS_NAME.SorkKey = "STATUS_NAME";
                this.L210_ASSETS_NO.SorkKey = "L210_ASSETS_NO";
                this.L210_APPROVAL_NO.SorkKey = "L210_APPROVAL_NO";
                this.L210_BUMON_CODE.SorkKey = "L210_BUMON_CODE";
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