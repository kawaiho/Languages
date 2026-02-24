using Pevewap.Core.Models;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// 固定資産メンテナンス画面モデル
    /// </summary>
    public class L0406Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件・登録項目
        /// </summary>
        public L0406Query Query { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0406Model()
        {
            this.Query = new L0406Query();
            base.HeaderType = Core.Models.BaseModel.HEADER_TYPE.Dialog;
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件・登録項目
        /// </summary>
        public class L0406Query : QueryModel
        {

            #region プロパティ

            #region DB項目以外

            /// <summary>
            /// 更新件数
            /// </summary>
            public int UpdateCount { get; set; }

            /// <summary>
            /// 取得データ
            /// </summary>
            public DataTable SelectResult { get; set; }

            /// <summary>
            /// 遷移先画面ID
            /// </summary>
            public string REDIRECT_SCREEN_ID { get; set; }

            /// <summary>
            /// 遷移元コントロール
            /// </summary>
            public string REDIRECT_SRC { get; set; }

            /// <summary>
            /// タイムスタンプ日付
            /// </summary>
            public string LOAD_LOCK_DATE { get; set; }

            /// <summary>
            /// タイムスタンプ時刻
            /// </summary>
            public string LOAD_LOCK_TIME { get; set; }

            /// <summary>
            /// 画面ロード時の計画部門コード
            /// </summary>
            public string LOAD_PLAN_BUMON_CODE { get; set; }

            /// <summary>
            /// 画面ロード時の計画部門名称
            /// </summary>
            public string LOAD_PLAN_BUMON_NAME { get; set; }

            /// <summary>
            /// 画面ロード時の管理部門コード
            /// </summary>
            public string LOAD_BUMON_CODE { get; set; }

            /// <summary>
            /// 画面ロード時の管理部門名称
            /// </summary>
            public string LOAD_BUMON_NAME { get; set; }

            /// <summary>
            /// 管理者権限
            /// </summary>
            public bool IsAdmin { get; set; }

            /// <summary>
            /// 更新可能予算単位
            /// </summary>
            public string[] UpdBudget { get; set; }

            /// <summary>
            /// 更新可能発注予算単位
            /// </summary>
            public string[] UpdIssueBudget { get; set; }

            #endregion

            #region 検索項目など

            /// <summary>
            /// 会社コード
            /// </summary>
            public string CCN { get; set; }

            /// <summary>
            /// 固定資産番号
            /// </summary>
            public string ASSETS_NO { get; set; }

            /// <summary>
            /// 版数
            /// </summary>
            public string REVISION { get; set; }

            /// <summary>
            /// ステータス
            /// </summary>
            public string STATUS { get; set; }

            /// <summary>
            /// ステータス
            /// </summary>
            public string STATUS_NAME { get; set; }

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
            /// 固定資産名
            /// </summary>
            public string ASSETS_NAME { get; set; }

            /// <summary>
            /// 固定資産短名
            /// </summary>
            public string ASSETS_SHORT_NAME { get; set; }

            /// <summary>
            /// 経費
            /// </summary>
            public bool EXPENSES_FLAG { get; set; }

            /// <summary>
            /// 連携ファイル出力日時
            /// </summary>
            public string FILE_OUT_DATE { get; set; }

            /// <summary>
            /// 機番
            /// </summary>
            public string MODEL_NUMBER { get; set; }

            /// <summary>
            /// 計画部門
            /// </summary>
            public string PLAN_BUMON_CODE { get; set; }

            /// <summary>
            /// 計画部門名
            /// </summary>
            public string PLAN_BUMON_NAME { get; set; }

            /// <summary>
            /// 管理部門
            /// </summary>
            public string BUMON_CODE { get; set; }

            /// <summary>
            /// 管理部門名
            /// </summary>
            public string BUMON_NAME { get; set; }

            /// <summary>
            /// 事業所
            /// </summary>
            public string OFFICE_CODE { get; set; }

            /// <summary>
            /// 事業所名
            /// </summary>
            public string OFFICE_NAME { get; set; }

            /// <summary>
            /// 金額
            /// </summary>
            public string AMOUNT { get; set; }

            /// <summary>
            /// 補助金区分
            /// </summary>
            public string SUBSIDY_CODE { get; set; }

            /// <summary>
            /// 補助金区分
            /// </summary>
            public string SUBSIDY_NAME { get; set; }

            /// <summary>
            /// 備考
            /// </summary>
            public string REMARKS { get; set; }

            /// <summary>
            /// 償却予定日
            /// </summary>
            public string REPAY_EXPECTED_DATE { get; set; }

            /// <summary>
            /// 償却開始日
            /// </summary>
            public string REPAY_DATE { get; set; }

            /// <summary>
            /// 用途種類大分類
            /// </summary>
            public string LARGE_CLASS_CODE { get; set; }

            /// <summary>
            /// 用途種類大分類名
            /// </summary>
            public string LARGE_CLASS_NAME { get; set; }

            /// <summary>
            /// 用途種類中分類
            /// </summary>
            public string MIDDLE_CLASS_CODE { get; set; }

            /// <summary>
            /// 用途種類中分類名
            /// </summary>
            public string MIDDLE_CLASS_NAME { get; set; }

            /// <summary>
            /// 用途種類小分類
            /// </summary>
            public string SMALL_CLASS_CODE { get; set; }

            /// <summary>
            /// 用途種類小分類名
            /// </summary>
            public string SMALL_CLASS_NAME { get; set; }

            /// <summary>
            /// 用途内訳
            /// </summary>
            public string ASSETS_USE_DTL_CODE { get; set; }

            /// <summary>
            /// 用途内訳名
            /// </summary>
            public string ASSETS_USE_DTL_NAME { get; set; }

            /// <summary>
            /// 固定資産勘定科目
            /// </summary>
            public string ASSETS_ACCOUNT_CODE { get; set; }

            /// <summary>
            /// 固定資産勘定科目名
            /// </summary>
            public string ASSETS_ACCOUNT_NAME { get; set; }

            /// <summary>
            /// 代表取引先
            /// </summary>
            public string MAIN_VENDOR_CODE { get; set; }

            /// <summary>
            /// 代表取引先名
            /// </summary>
            public string MAIN_VENDOR_NAME { get; set; }

            /// <summary>
            /// 会計連携有無
            /// </summary>
            public bool REFLECTED { get; set; }

            /// <summary>
            /// タイムスタンプ日付
            /// </summary>
            public string LOCK_DATE { get; set; }

            /// <summary>
            /// タイムスタンプ時刻
            /// </summary>
            public string LOCK_TIME { get; set; }

            /// <summary>
            /// データ更新日時
            /// </summary>
            public string UPDATE_DTM { get; set; }

            /// <summary>
            /// データ更新元プログラム
            /// </summary>
            public string UPDATE_PROGRAM { get; set; }

            /// <summary>
            /// データ更新元リソース
            /// </summary>
            public string UPDATE_ID { get; set; }

            #endregion

            #endregion

        }

        #endregion

    }
}